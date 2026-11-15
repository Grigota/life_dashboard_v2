-- Runs once, when the Postgres container starts with an empty volume.
-- Airflow keeps its own records (runs, task states) here, apart from the project data.
CREATE DATABASE airflow;