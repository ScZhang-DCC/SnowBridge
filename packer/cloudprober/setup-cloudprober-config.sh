#!/bin/bash

set -e

echo "Setting up CloudProber custom configuration..."

# Variables
CLOUDPROBER_USER="cloudprober"
CLOUDPROBER_CONFIG_DIR="/etc/cloudprober"
EC2_USER_HOME="/home/ec2-user"

# Create ec2-user home directory if it doesn't exist  
sudo mkdir -p $EC2_USER_HOME

# Copy the custom configuration file
echo "Installing custom CloudProber configuration..."
sudo cp /tmp/cloudprober-config/cloudprober.cfg $CLOUDPROBER_CONFIG_DIR/
sudo chown $CLOUDPROBER_USER:$CLOUDPROBER_USER $CLOUDPROBER_CONFIG_DIR/cloudprober.cfg

# Copy shell scripts to ec2-user home directory
echo "Installing CloudProber shell scripts..."
sudo cp -r /tmp/cloudprober-config/shellforcloudprober $EC2_USER_HOME/
sudo chown -R ec2-user:ec2-user $EC2_USER_HOME/shellforcloudprober
sudo chmod +x $EC2_USER_HOME/shellforcloudprober/*.sh
sudo chmod +x $EC2_USER_HOME/shellforcloudprober/*.py

# Create .snowflake/keys directory for RSA keys
echo "Setting up Snowflake key directory..."
sudo mkdir -p $EC2_USER_HOME/.snowflake/keys
sudo chown -R ec2-user:ec2-user $EC2_USER_HOME/.snowflake

# Copy RSA keys to organized directory structure if they exist
if [ -f $EC2_USER_HOME/shellforcloudprober/rsa_key.pem ]; then
    echo "Moving RSA private key to organized location..."
    sudo mv $EC2_USER_HOME/shellforcloudprober/rsa_key.pem $EC2_USER_HOME/.snowflake/keys/
    sudo chown ec2-user:ec2-user $EC2_USER_HOME/.snowflake/keys/rsa_key.pem
    sudo chmod 644 $EC2_USER_HOME/.snowflake/keys/rsa_key.pem
fi

if [ -f $EC2_USER_HOME/shellforcloudprober/rsa_key.pub ]; then
    echo "Moving RSA public key to organized location..."
    sudo mv $EC2_USER_HOME/shellforcloudprober/rsa_key.pub $EC2_USER_HOME/.snowflake/keys/
    sudo chown ec2-user:ec2-user $EC2_USER_HOME/.snowflake/keys/rsa_key.pub
    sudo chmod 644 $EC2_USER_HOME/.snowflake/keys/rsa_key.pub
fi

# Ensure ec2-user owns their home directory and set proper permissions
sudo chown -R ec2-user:ec2-user $EC2_USER_HOME
# Set proper permissions for ec2-user home directory (755) so cloudprober service can access it
sudo chmod 755 $EC2_USER_HOME

# Test JWT generation to ensure it works during build
echo "Testing JWT generation during AMI build..."
if python3 $EC2_USER_HOME/shellforcloudprober/generate_jwt.py > /dev/null 2>&1; then
    echo "JWT generation test successful during AMI build"
else
    echo "WARNING: JWT generation test failed during AMI build - this may cause runtime issues"
fi

# Create a wrapper script for CloudProber to set up environment
sudo tee /usr/local/bin/cloudprober-wrapper.sh > /dev/null <<'EOF'
#!/bin/bash
# CloudProber wrapper script to set up environment

# Set up environment for shell scripts
export PATH=$PATH:/usr/local/bin:/opt/snowflake:/home/ec2-user/shellforcloudprober
export HOME=/home/ec2-user
export SNOWSQL_PATH=/opt/snowflake/snowsql

# Change to ec2-user home directory
cd /home/ec2-user

# Ensure log directory exists with proper permissions
if [ ! -d /var/log/cloudprober ]; then
    sudo mkdir -p /var/log/cloudprober
    sudo chown cloudprober:cloudprober /var/log/cloudprober
fi

# Check if cloudprober binary exists
if [ ! -f /usr/local/bin/cloudprober ]; then
    echo "ERROR: CloudProber binary not found at /usr/local/bin/cloudprober"
    exit 1
fi

# Check if config file exists
if [ ! -f /etc/cloudprober/cloudprober.cfg ]; then
    echo "ERROR: CloudProber config file not found at /etc/cloudprober/cloudprober.cfg"
    exit 1
fi

# Run CloudProber with custom config
echo "Starting CloudProber with config: /etc/cloudprober/cloudprober.cfg"
exec /usr/local/bin/cloudprober --config_file=/etc/cloudprober/cloudprober.cfg --logtostderr
EOF

sudo chmod +x /usr/local/bin/cloudprober-wrapper.sh

# Add cloudprober user to ec2-user group for file access
sudo usermod -a -G ec2-user $CLOUDPROBER_USER

# Update systemd service to use the wrapper script
sudo tee /etc/systemd/system/cloudprober.service > /dev/null <<EOF
[Unit]
Description=CloudProber Network Prober with Custom Config
After=network.target

[Service]
Type=simple
User=$CLOUDPROBER_USER
Group=ec2-user
ExecStart=/usr/local/bin/cloudprober-wrapper.sh
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal
WorkingDirectory=/home/ec2-user

# Environment variables for CloudProber
Environment=PATH=/usr/local/bin:/usr/bin:/bin:/opt/snowflake:/home/ec2-user/shellforcloudprober
Environment=HOME=/home/ec2-user
Environment=SNOWSQL_PATH=/opt/snowflake/snowsql

[Install]
WantedBy=multi-user.target
EOF

# Reload systemd
sudo systemctl daemon-reload

# Create log directory with proper permissions
sudo mkdir -p /var/log/cloudprober
sudo chown $CLOUDPROBER_USER:$CLOUDPROBER_USER /var/log/cloudprober

echo "CloudProber custom configuration setup completed!"
echo "Configuration file: $CLOUDPROBER_CONFIG_DIR/cloudprober.cfg"
echo "Shell scripts directory: $EC2_USER_HOME/shellforcloudprober"
echo "Service will start automatically with: cloudprober-wrapper.sh"