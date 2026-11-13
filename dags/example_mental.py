"""
Example DAG: the mental pillar only (ingestion -> staging).

Each task starts a new container from the app image (built in Phase 8),
runs one module, and exits. Airflow only decides WHEN and IN WHAT ORDER
steps run; all data logic stays in src/.

A task fails when its container exits non-zero (the exit codes in src/).

Needs (in the Airflow container's environment):
  DB_NAME, DB_USER, DB_PASSWORD  - same values as .env
  HOST_DATA_DIR                  - full path of data/ on the Mac (not inside Airflow),
                                   because Docker on the Mac starts the task container
"""
import os
from datetime import datetime

from docker.types import Mount
from airflow.sdk import DAG
from airflow.providers.docker.operators.docker import DockerOperator


def pipeline_step(task_id, module):
    """One task = one new container from the app image, running one module."""
    return DockerOperator(
        task_id=task_id,
        image="life_dashboard_app:latest",
        command=f"python -m {module}",
        docker_url="unix://var/run/docker.sock",   # Airflow talks to Docker on the Mac
        network_mode="life_dashboard_v2_default",  # Compose network, so "db" resolves
        environment={
            "DB_HOST": "db",
            "DB_PORT": "5432",
            "DB_NAME": os.environ["DB_NAME"],
            "DB_USER": os.environ["DB_USER"],
            "DB_PASSWORD": os.environ["DB_PASSWORD"],
        },
        mounts=[Mount(
            source=os.environ["HOST_DATA_DIR"],
            target="/app/data",
            type="bind",
            read_only=True,
        )],
        mount_tmp_dir=False,
        auto_remove="success",  # delete after success, keep after failure to debug
    )


with DAG(
    dag_id="example_mental",
    start_date=datetime(2026, 11, 1),
    schedule=None,   # manual runs only while testing
    catchup=False,
):
    ingest = pipeline_step("ingest_mental", "src.ingestion.ingestion_mental")
    stage = pipeline_step("stage_mental", "src.staging.staging_mental")

    ingest >> stage   # staging starts only after ingestion succeeds
