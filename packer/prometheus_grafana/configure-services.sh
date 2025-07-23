#!/bin/bash

set -e

echo "Configuring Prometheus and Grafana services..."

# Variables
PROMETHEUS_USER="prometheus"

# Create Prometheus systemd service
sudo tee /etc/systemd/system/prometheus.service > /dev/null <<EOF
[Unit]
Description=Prometheus Monitoring System
Wants=network-online.target
After=network-online.target

[Service]
User=$PROMETHEUS_USER
Group=$PROMETHEUS_USER
Type=simple
ExecStart=/usr/local/bin/prometheus --config.file=/etc/prometheus/prometheus.yml --storage.tsdb.path=/var/lib/prometheus --web.console.templates=/etc/prometheus/consoles --web.console.libraries=/etc/prometheus/console_libraries

[Install]
WantedBy=multi-user.target
EOF

# Copy Prometheus configuration
sudo cp /tmp/config/prometheus.yml /etc/prometheus/prometheus.yml
sudo chown $PROMETHEUS_USER:$PROMETHEUS_USER /etc/prometheus/prometheus.yml

# Create Grafana systemd service file
sudo tee /etc/systemd/system/grafana-server.service > /dev/null <<EOF
[Unit]
Description=Grafana server
Documentation=http://docs.grafana.org
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=grafana
Group=grafana
ExecStart=/usr/share/grafana/bin/grafana-server --config=/etc/grafana/grafana.ini
Restart=always
RestartSec=10
WorkingDirectory=/usr/share/grafana

[Install]
WantedBy=multi-user.target
EOF

# Enable services (but don't start them during build)
sudo systemctl enable prometheus
sudo systemctl enable grafana-server

# Reload systemd daemon
sudo systemctl daemon-reload

# Create startup script to configure CloudProber IP dynamically
sudo tee /usr/local/bin/configure-prometheus.sh > /dev/null <<'EOF'
#!/bin/bash

# Get CloudProber private IP from Terraform/user input
if [ -n "$1" ]; then
    CLOUDPROBER_IP="$1"
else
    # Try to get from metadata or environment variable
    CLOUDPROBER_IP="${CLOUDPROBER_PRIVATE_IP}"
fi

if [ -n "$CLOUDPROBER_IP" ]; then
    echo "Configuring Prometheus with CloudProber IP: $CLOUDPROBER_IP"
    sudo sed -i "s/CLOUDPROBER_PRIVATE_IP/${CLOUDPROBER_IP}/g" /etc/prometheus/prometheus.yml
    
    # Restart Prometheus to apply new configuration
    sudo systemctl restart prometheus
    echo "Prometheus configuration updated and service restarted"
else
    echo "Warning: CloudProber IP not provided. Please manually update /etc/prometheus/prometheus.yml"
fi
EOF

sudo chmod +x /usr/local/bin/configure-prometheus.sh

echo "Service configuration completed!"
echo "Use 'sudo /usr/local/bin/configure-prometheus.sh <cloudprober-ip>' to configure CloudProber IP"