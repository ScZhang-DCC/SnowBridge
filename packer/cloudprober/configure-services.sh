#!/bin/bash

set -e

echo "Configuring services..."

# Configure firewall for CloudProber metrics port (skip if firewalld not available)
if command -v firewall-cmd &> /dev/null; then
    echo "Configuring firewall for CloudProber..."
    sudo systemctl enable firewalld 2>/dev/null || true
    sudo systemctl start firewalld 2>/dev/null || true
    sudo firewall-cmd --permanent --add-port=9313/tcp 2>/dev/null || true
    sudo firewall-cmd --reload 2>/dev/null || true
else
    echo "firewalld not available, skipping firewall configuration"
fi

# Create directories for custom scripts (for future use)
sudo mkdir -p /opt/custom-scripts
sudo chmod 755 /opt/custom-scripts

# Create log rotation for CloudProber
sudo tee /etc/logrotate.d/cloudprober > /dev/null <<EOF
/var/log/cloudprober/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 cloudprober cloudprober
    postrotate
        /bin/systemctl reload cloudprober >/dev/null 2>&1 || true
    endscript
}
EOF

# Set up basic monitoring script for CloudProber health
sudo tee /opt/custom-scripts/check-cloudprober-health.sh > /dev/null <<EOF
#!/bin/bash
# Basic health check for CloudProber service
# This can be extended with custom monitoring logic

SERVICE_NAME="cloudprober"
METRICS_PORT="9313"
LOG_FILE="/var/log/cloudprober/health-check.log"

# Create log directory if it doesn't exist
sudo mkdir -p /var/log/cloudprober

# Check if service is running
if systemctl is-active --quiet \$SERVICE_NAME; then
    echo "\$(date): CloudProber service is running" | sudo tee -a \$LOG_FILE
else
    echo "\$(date): CloudProber service is NOT running" | sudo tee -a \$LOG_FILE
    exit 1
fi

# Check if metrics endpoint is responding
if curl -s --max-time 5 "http://localhost:\$METRICS_PORT/metrics" > /dev/null; then
    echo "\$(date): CloudProber metrics endpoint is responding" | sudo tee -a \$LOG_FILE
else
    echo "\$(date): CloudProber metrics endpoint is NOT responding" | sudo tee -a \$LOG_FILE
    exit 1
fi

echo "\$(date): CloudProber health check passed" | sudo tee -a \$LOG_FILE
EOF

sudo chmod +x /opt/custom-scripts/check-cloudprober-health.sh

# Create cron job for health check (optional)
sudo mkdir -p /etc/cron.d
sudo tee /etc/cron.d/cloudprober-health > /dev/null <<EOF
# CloudProber health check every 5 minutes
*/5 * * * * root /opt/custom-scripts/check-cloudprober-health.sh > /dev/null 2>&1
EOF

# Ensure services are properly configured to start on boot
sudo systemctl daemon-reload
sudo systemctl enable cloudprober

# Final system cleanup
sudo dnf clean all
sudo rm -rf /tmp/* /var/tmp/*

echo "Service configuration completed!"
echo "CloudProber will start automatically on boot"
echo "Metrics available on port 9313"
echo "Health check script: /opt/custom-scripts/check-cloudprober-health.sh"