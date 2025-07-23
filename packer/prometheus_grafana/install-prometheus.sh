#!/bin/bash

set -e

echo "Installing Prometheus from local backup..."

# Variables
PROMETHEUS_USER="prometheus"

# Create prometheus user
sudo useradd --no-create-home --shell /bin/false $PROMETHEUS_USER

# Create directories
sudo mkdir -p /etc/prometheus
sudo mkdir -p /var/lib/prometheus
sudo mkdir -p /etc/prometheus/consoles
sudo mkdir -p /etc/prometheus/console_libraries

# Extract Prometheus binaries from backup
cd /tmp
echo "Extracting Prometheus binaries from backup..."
tar -xzf prometheus-backup.tar.gz

# Install binaries
echo "Installing Prometheus binaries..."
sudo cp prometheus /usr/local/bin/
sudo cp promtool /usr/local/bin/
sudo chown $PROMETHEUS_USER:$PROMETHEUS_USER /usr/local/bin/prometheus
sudo chown $PROMETHEUS_USER:$PROMETHEUS_USER /usr/local/bin/promtool
sudo chmod +x /usr/local/bin/prometheus
sudo chmod +x /usr/local/bin/promtool

# Create basic console files (minimal setup)
sudo mkdir -p /etc/prometheus/consoles /etc/prometheus/console_libraries
echo "Prometheus Console" | sudo tee /etc/prometheus/consoles/index.html > /dev/null

# Create basic console libraries structure
sudo tee /etc/prometheus/console_libraries/prom.lib > /dev/null <<'EOF'
{{/* Basic console library */}}
{{- define "prom_query_drilldown" -}}
{{- end -}}
EOF

# Set ownership
sudo chown -R $PROMETHEUS_USER:$PROMETHEUS_USER /etc/prometheus
sudo chown -R $PROMETHEUS_USER:$PROMETHEUS_USER /var/lib/prometheus

# Verify installation
echo "Verifying Prometheus installation..."
/usr/local/bin/prometheus --version

# Cleanup
rm -f prometheus promtool prometheus-backup.tar.gz

echo "Prometheus installation completed successfully!"
echo "Prometheus version installed: $(/usr/local/bin/prometheus --version | head -1)"