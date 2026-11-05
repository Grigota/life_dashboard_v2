# Pipeline image: Python + pinned packages + the project code.
# Personal data (data/) and secrets (.env) are NOT in the image:
# docker-compose mounts data/ and passes the variables when the container runs.
FROM python:3.12-slim

# No .pyc files inside the container; print() output appears immediately.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Packages first: this layer is rebuilt only when requirements.txt changes,
# not on every code change, so rebuilds stay fast.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY src/ src/
COPY scripts/ scripts/
COPY sql/ sql/

# Default command: build/update the database structure.
# Pipeline steps are run with: docker compose run --rm app python -m src.<...>
CMD ["python", "-m", "scripts.init_db"]
