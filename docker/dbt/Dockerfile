# Mulai dari komputer mini yang sudah berisi Python
FROM python:3.11-slim

# Pasang git (dibutuhkan dbt)
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

# Pasang dbt dan penghubungnya ke PostgreSQL
RUN pip install --no-cache-dir "dbt-core~=1.11.0" "dbt-postgres~=1.10.0"

# Folder kerja
WORKDIR /usr/app
