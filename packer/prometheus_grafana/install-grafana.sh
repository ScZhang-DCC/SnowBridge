#!/bin/bash

set -e

echo "Installing real Grafana from production backup..."

# Install basic dependencies
sudo yum install -y fontconfig freetype urw-fonts

# Create grafana user and group
sudo groupadd -r grafana
sudo useradd -r -g grafana -d /usr/share/grafana -s /sbin/nologin \
    -c "Grafana server" grafana

# Create necessary directories
sudo mkdir -p /var/lib/grafana
sudo mkdir -p /var/log/grafana
sudo mkdir -p /etc/grafana
sudo mkdir -p /usr/share/grafana

# Extract full Grafana installation from backup
cd /tmp
echo "Extracting Grafana binaries and assets..."
sudo tar -xzf grafana-full-backup.tar.gz -C /usr/share/

# Extract Grafana configuration
echo "Extracting Grafana configuration..."
sudo tar -xzf grafana-config-backup.tar.gz -C /etc/

# Create Grafana CLI symlinks for compatibility
sudo ln -sf /usr/share/grafana/bin/grafana-cli /usr/sbin/grafana-cli
sudo ln -sf /usr/share/grafana/bin/grafana-server /usr/sbin/grafana-server

# Set proper ownership
sudo chown -R grafana:grafana /var/lib/grafana
sudo chown -R grafana:grafana /var/log/grafana
sudo chown -R root:grafana /etc/grafana
sudo chown -R grafana:grafana /usr/share/grafana

# Ensure grafana binaries are executable
sudo chmod +x /usr/share/grafana/bin/grafana*

# Create basic database file if it doesn't exist
sudo touch /var/lib/grafana/grafana.db
sudo chown grafana:grafana /var/lib/grafana/grafana.db

# Cleanup backup files
rm -f grafana-full-backup.tar.gz grafana-config-backup.tar.gz

echo "Real Grafana installation completed successfully!"
echo "Web interface will be available on port 3000"
echo "Default credentials: admin/admin"
echo "Grafana version: $(sudo -u grafana /usr/share/grafana/bin/grafana-server --version | head -1 || echo 'Production version')"