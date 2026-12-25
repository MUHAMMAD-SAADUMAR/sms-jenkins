#!/bin/bash
# Runs Prometheus, Alertmanager, the Blackbox exporter and Grafana as Docker containers on the K3s master.
set -e
cd "$(dirname "$0")"
docker network inspect monitoring >/dev/null 2>&1 || docker network create monitoring
docker volume create prometheus-data >/dev/null
docker volume create grafana-data >/dev/null

# host network: probes leave from the master itself, exactly like an outside visitor
docker run -d --name blackbox --network host --restart unless-stopped \
  quay.io/prometheus/blackbox-exporter:latest

docker run -d --name prometheus --network monitoring --restart unless-stopped \
  -p 9090:9090 \
  -v "$PWD/prometheus.yml":/etc/prometheus/prometheus.yml:ro \
  -v "$PWD/alerts.yml":/etc/prometheus/alerts.yml:ro \
  -v prometheus-data:/prometheus \
  prom/prometheus:latest \
  --config.file=/etc/prometheus/prometheus.yml --storage.tsdb.path=/prometheus \
  --storage.tsdb.retention.time=15d --web.enable-lifecycle

docker run -d --name alertmanager --network monitoring --restart unless-stopped \
  -p 9093:9093 \
  -v "$PWD/alertmanager.yml":/etc/alertmanager/alertmanager.yml:ro \
  -v "$PWD/gmail_app_password":/etc/alertmanager/gmail_app_password:ro \
  quay.io/prometheus/alertmanager:latest

docker run -d --name grafana --network monitoring --restart unless-stopped \
  -p 3000:3000 \
  -v grafana-data:/var/lib/grafana \
  -v "$PWD/grafana/datasource.yml":/etc/grafana/provisioning/datasources/datasource.yml:ro \
  -v "$PWD/grafana/dashboards.yml":/etc/grafana/provisioning/dashboards/dashboards.yml:ro \
  -v "$PWD/grafana/dashboard-fa23-bds-054.json":/var/lib/grafana/dashboards/dashboard-fa23-bds-054.json:ro \
  -v "$PWD/grafana_admin_password":/run/secrets/grafana_admin_password:ro \
  -e GF_SECURITY_ADMIN_PASSWORD__FILE=/run/secrets/grafana_admin_password \
  -e GF_ANALYTICS_REPORTING_ENABLED=false -e GF_ANALYTICS_CHECK_FOR_UPDATES=false \
  grafana/grafana:latest
