#!/bin/bash

set -e

echo "Setting up Grafana configuration..."

# Create provisioning directories in the correct location for Grafana
sudo mkdir -p /usr/share/grafana/conf/provisioning/datasources
sudo mkdir -p /usr/share/grafana/conf/provisioning/dashboards

# Also create in /etc for backup
sudo mkdir -p /etc/grafana/provisioning/datasources
sudo mkdir -p /etc/grafana/provisioning/dashboards

# Create Prometheus data source configuration (in both locations)
sudo tee /usr/share/grafana/conf/provisioning/datasources/prometheus.yml > /dev/null <<'EOF'
apiVersion: 1

deleteDatasources:
  - name: Prometheus

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://localhost:9090
    isDefault: true
    editable: true
EOF

# Copy to backup location
sudo cp /usr/share/grafana/conf/provisioning/datasources/prometheus.yml /etc/grafana/provisioning/datasources/

# Create dashboard provider configuration (in both locations)
sudo tee /usr/share/grafana/conf/provisioning/dashboards/cloudprober.yml > /dev/null <<'EOF'
apiVersion: 1

providers:
  - name: 'CloudProber Dashboards'
    orgId: 1
    folder: 'CloudProber'
    type: file
    disableDeletion: false
    updateIntervalSeconds: 30
    allowUiUpdates: true
    options:
      path: /var/lib/grafana/dashboards
EOF

# Create dashboard directory
sudo mkdir -p /var/lib/grafana/dashboards

# Copy to backup location
sudo cp /usr/share/grafana/conf/provisioning/dashboards/cloudprober.yml /etc/grafana/provisioning/dashboards/

# Copy dashboard files
sudo cp /tmp/grafana-dashboards/*.json /var/lib/grafana/dashboards/

# Set ownership for both locations
sudo chown -R grafana:grafana /usr/share/grafana/conf/provisioning
sudo chown -R grafana:grafana /etc/grafana/provisioning
sudo chown -R grafana:grafana /var/lib/grafana/dashboards

echo "Grafana configuration setup completed!"
echo "- Prometheus data source configured"
echo "- CloudProber dashboard imported"