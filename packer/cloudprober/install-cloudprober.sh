#!/bin/bash

set -e

echo "CloudProber installation script - Fallback installation method"

# Variables
CLOUDPROBER_USER="cloudprober"
CLOUDPROBER_HOME="/opt/cloudprober"
CLOUDPROBER_CONFIG_DIR="/etc/cloudprober"
CLOUDPROBER_LOG_DIR="/var/log/cloudprober"
CLOUDPROBER_VERSION="v0.14.0"

# Check if already installed by previous step
if [ -f /usr/local/bin/cloudprober ]; then
    echo "CloudProber already installed in previous step"
    /usr/local/bin/cloudprober --version
    exit 0
fi

echo "CloudProber not found, installing from uploaded binary..."

# Create cloudprober user if not exists
if ! id "$CLOUDPROBER_USER" &>/dev/null; then
    sudo useradd --system --shell /bin/false --home-dir ${CLOUDPROBER_HOME} --create-home ${CLOUDPROBER_USER}
fi

# Create directories
sudo mkdir -p ${CLOUDPROBER_CONFIG_DIR}
sudo mkdir -p ${CLOUDPROBER_LOG_DIR}
sudo chown ${CLOUDPROBER_USER}:${CLOUDPROBER_USER} ${CLOUDPROBER_HOME}
sudo chown ${CLOUDPROBER_USER}:${CLOUDPROBER_USER} ${CLOUDPROBER_LOG_DIR}

# Install CloudProber from uploaded binary
cd /tmp

# Check if the uploaded binary file exists
if [ -f /tmp/cloudprober-binary.zip ]; then
    echo "Found uploaded CloudProber binary, extracting..."
    unzip -o /tmp/cloudprober-binary.zip
    
    # Find the cloudprober binary in the extracted files
    CLOUDPROBER_BINARY=$(find . -name "cloudprober" -type f | head -1)
    if [ ! -z "$CLOUDPROBER_BINARY" ]; then
        echo "Installing CloudProber binary from: $CLOUDPROBER_BINARY"
        sudo cp "$CLOUDPROBER_BINARY" /usr/local/bin/cloudprober
        sudo chmod +x /usr/local/bin/cloudprober
        sudo chown root:root /usr/local/bin/cloudprober
        rm -rf cloudprober-binary.zip cloudprober-v*
        echo "CloudProber installed successfully from uploaded binary"
    else
        echo "ERROR: CloudProber binary not found in zip file"
        exit 1
    fi
else
    echo "ERROR: CloudProber binary zip file not found at /tmp/cloudprober-binary.zip"
    exit 1
fi

# Verify installation
if [ -f /usr/local/bin/cloudprober ]; then
    echo "CloudProber installation verified"
    /usr/local/bin/cloudprober --version
else
    echo "ERROR: CloudProber installation failed"
    exit 1
fi

echo "CloudProber installation script completed!"
echo "Configuration file will be: $CLOUDPROBER_CONFIG_DIR/cloudprober.cfg"
echo "Log directory: $CLOUDPROBER_LOG_DIR"
echo "Service: cloudprober.service"