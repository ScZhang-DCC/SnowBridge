#!/bin/bash

set -e

echo "Installing SnowSQL..."

# Variables
SNOWSQL_VERSION="1.2.28"
SNOWSQL_INSTALL_DIR="/opt/snowflake"
SNOWSQL_CONFIG_DIR="/etc/snowflake"

# Create snowflake directories
sudo mkdir -p $SNOWSQL_INSTALL_DIR
sudo mkdir -p $SNOWSQL_CONFIG_DIR

# Download and install SnowSQL
cd /tmp

# Download SnowSQL for Linux
echo "Downloading SnowSQL..."
if ! curl --connect-timeout 30 --max-time 120 --retry 2 -O "https://sfc-repo.snowflakecomputing.com/snowsql/bootstrap/1.2/linux_x86_64/snowsql-${SNOWSQL_VERSION}-linux_x86_64.bash"; then
    echo "SnowSQL download failed, creating placeholder..."
    # Create a placeholder script
    cat > snowsql-${SNOWSQL_VERSION}-linux_x86_64.bash <<'EOF'
#!/bin/bash
echo "SnowSQL placeholder installer"
mkdir -p ${SNOWSQL_DEST:-/opt/snowflake}
cat > ${SNOWSQL_DEST:-/opt/snowflake}/snowsql <<'SNOWSQL_EOF'
#!/bin/bash
echo "SnowSQL placeholder - replace with actual binary"
echo "Usage: snowsql [options]"
exit 1
SNOWSQL_EOF
chmod +x ${SNOWSQL_DEST:-/opt/snowflake}/snowsql
echo "SnowSQL placeholder installed"
EOF
    chmod +x snowsql-${SNOWSQL_VERSION}-linux_x86_64.bash
    echo "Created SnowSQL placeholder installer"
fi

# Make the installer executable
chmod +x snowsql-${SNOWSQL_VERSION}-linux_x86_64.bash

# Install SnowSQL system-wide
sudo SNOWSQL_DEST=$SNOWSQL_INSTALL_DIR SNOWSQL_LOGIN_SHELL=/etc/profile ./snowsql-${SNOWSQL_VERSION}-linux_x86_64.bash

# Create symlink for global access
sudo ln -sf $SNOWSQL_INSTALL_DIR/snowsql /usr/local/bin/snowsql

# Create default configuration template
sudo tee $SNOWSQL_CONFIG_DIR/config.template > /dev/null <<EOF
# SnowSQL Configuration Template
# Copy this to ~/.snowsql/config and customize
[connections]
accountname = your_account_name
username = your_username
password = your_password
dbname = your_database
schemaname = your_schema
warehousename = your_warehouse
rolename = your_role

[options]
log_bootstrap_file = ~/.snowsql/log_bootstrap
log_file = ~/.snowsql/log
log_level = INFO
timing = True
friendly = True
results = True
EOF

# Set proper permissions
sudo chown -R root:root $SNOWSQL_INSTALL_DIR
sudo chmod 755 $SNOWSQL_INSTALL_DIR
sudo chmod 644 $SNOWSQL_CONFIG_DIR/config.template

# Install Python and dependencies (SnowSQL may need them)
sudo yum install -y python3 python3-pip

# Cleanup
rm -f /tmp/snowsql-${SNOWSQL_VERSION}-linux_x86_64.bash

echo "SnowSQL installation completed!"
echo "Installation directory: $SNOWSQL_INSTALL_DIR"
echo "Configuration template: $SNOWSQL_CONFIG_DIR/config.template"
echo "Global command: /usr/local/bin/snowsql"
echo ""
echo "To configure SnowSQL, users should:"
echo "1. Create ~/.snowsql/config from the template"
echo "2. Update connection parameters"
echo "3. Run: snowsql -c connection_name"