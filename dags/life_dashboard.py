"""
life_dashboard: the full pipeline for all four pillars.

  finance  : transactions, snapshots, fx_rates   (ingest -> stage;
                                                  stage_fx_rates -> stage_snapshots)
  mental   : mental                              (ingest -> stage)
  social   : social                              (ingest -> stage)
  physical : health                              (ingest -> stage)
                              |
                          dwh_load   (runs even if a pillar failed)
                              |
                           watcher   (fails the run if any task failed)

Each task = one container from the app image running one module, the same
command as by hand or in run_pipeline.py. Validation happens inside each
staging step (whole-file rejection). MART views read DWH directly, so there
is no MART task.
"""
import os
from datetime import datetime, timedelta

from docker.types import Mount
from airflow.sdk import DAG, TaskGroup, task
from airflow.exceptions import AirflowException
from airflow.providers.docker.operators.docker import DockerOperator

DB_ENV = {
    "DB_HOST": "db",
    "DB_PORT": "5432",
    "DB_NAME": os.environ["DB_NAME"],
    "DB_USER": os.environ["DB_USER"],
    "DB_PASSWORD": os.environ["DB_PASSWORD"],
}

# Pillar -> its sources. Each source has ingestion_<source> and staging_<source>.
PILLARS = {
    "finance": ["transactions", "snapshots", "fx_rates"],
    "mental": ["mental"],
    "social": ["social"],
    "physical": ["health"],
}


def pipeline_step(task_id, module, extra_env=None, **kwargs):
    """One task = one new container from the app image, running one module."""
    return DockerOperator(
        task_id=task_id,
        image="life_dashboard_app:latest",
        command=f"python -m {module}",
        docker_url="unix://var/run/docker.sock",
        network_mode="life_dashboard_v2_default",
        environment={**DB_ENV, **(extra_env or {})},
        mounts=[Mount(
            source=os.environ["HOST_DATA_DIR"],
            target="/app/data",
            type="bind",
            read_only=True,
        )],
        mount_tmp_dir=False,
        auto_remove="success",
        **kwargs,
    )


with DAG(
    dag_id="life_dashboard",
    start_date=datetime(2026, 11, 1),
    schedule="0 14 2 * *",   # 2nd of each month, 14:00 UTC; manual trigger still works
    catchup=False,
    max_active_runs=1,      # never two pipeline runs at the same time
) as dag:
    pillar_groups = []

    for pillar, sources in PILLARS.items():
        with TaskGroup(group_id=pillar) as group:
            stage_tasks = {}
            for source in sources:
                if source == "fx_rates":
                    # API: can fail for a moment, so retry. Only this task gets the key.
                    ingest = pipeline_step(
                        f"ingest_{source}", f"src.ingestion.ingestion_{source}",
                        extra_env={"FX_API_KEY": os.environ["FX_API_KEY"]},
                        retries=2, retry_delay=timedelta(minutes=5),
                    )
                else:
                    ingest = pipeline_step(f"ingest_{source}", f"src.ingestion.ingestion_{source}")

                stage = pipeline_step(f"stage_{source}", f"src.staging.staging_{source}")
                ingest >> stage
                stage_tasks[source] = stage

            if pillar == "finance":
                # Snapshot validation needs the FX rate for the snapshot date in
                # stg.fx_rates, so FX rates are staged first (same order as run_pipeline.py).
                stage_tasks["fx_rates"] >> stage_tasks["snapshots"]
        pillar_groups.append(group)

    # all_done: run when every task has finished, success or not.
    # Safe because a failed STG load keeps the last good rows.
    dwh_load = pipeline_step("dwh_load", "src.dwh.dwh_load", trigger_rule="all_done")

    pillar_groups >> dwh_load

    @task(trigger_rule="one_failed", retries=0)
    def watcher():
        """Runs only if some task failed, and fails too, so the whole run is marked failed."""
        raise AirflowException("At least one task failed. Check the red tasks in this run.")

    # Every task points to the watcher. Without it, the run state depends
    # only on dwh_load, which succeeds even when a pillar failed.
    list(dag.tasks) >> watcher()