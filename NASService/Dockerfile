FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl openssl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY bridge_core.py server.py /app/

EXPOSE 8787
CMD ["python3", "/app/server.py"]
