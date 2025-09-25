#!/bin/bash

# Joomla Local Setup Script for WSL
echo "Setting up Joomla locally..."

# Load environment variables from .env file
if [ ! -f ".env" ]; then
    echo "Error: .env file not found!"
    echo "Please create a .env file with your configuration."
    echo "You can use .env.example as a template:"
    echo "  cp .env.example .env"
    echo "  nano .env"
    exit 1
fi

echo "Loading configuration from .env file..."
# Source the .env file to handle special characters properly
set -a  # Mark variables for export
source .env
set +a  # Turn off auto-export

# Validate required variables
echo "Validating configuration..."
required_vars=("DB_NAME" "DB_USER" "DB_PASSWORD" "DB_HOST" "PROJECT_DIR")
missing_vars=()

for var in "${required_vars[@]}"; do
    if [ -z "${!var}" ]; then
        missing_vars+=("$var")
    fi
done

if [ ${#missing_vars[@]} -ne 0 ]; then
    echo "Error: Missing required environment variables: ${missing_vars[*]}"
    echo "Please check your .env file and ensure all required variables are set."
    exit 1
fi

echo "Configuration loaded:"
echo "  Database: $DB_NAME"
echo "  User: $DB_USER"
echo "  Host: $DB_HOST"
echo "  Project Dir: $PROJECT_DIR"

# Create MySQL database
echo "Creating MySQL database..."
sudo mysql -u root -e "CREATE DATABASE IF NOT EXISTS $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
sudo mysql -u root -e "DROP USER IF EXISTS '$DB_USER'@'$DB_HOST';"
sudo mysql -u root -e "CREATE USER '$DB_USER'@'$DB_HOST' IDENTIFIED BY '$DB_PASSWORD';"
sudo mysql -u root -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'$DB_HOST';"
sudo mysql -u root -e "FLUSH PRIVILEGES;"

# Copy Joomla files to web directory
echo "Copying Joomla files to web directory..."
sudo cp -r $PROJECT_DIR/* /var/www/html/

# Set proper permissions
echo "Setting file permissions..."
sudo chown -R www-data:www-data /var/www/html/
sudo chmod -R 755 /var/www/html/
sudo chmod -R 777 /var/www/html/cache/
sudo chmod -R 777 /var/www/html/tmp/
# Create and set permissions for logs directory if it doesn't exist
if [ ! -d "/var/www/html/logs" ]; then
    sudo mkdir -p /var/www/html/logs
fi
sudo chmod -R 777 /var/www/html/logs/

# Create configuration file
echo "Creating Joomla configuration..."
if [ -f "/var/www/html/installation/configuration.php-dist" ]; then
    sudo cp /var/www/html/installation/configuration.php-dist /var/www/html/configuration.php
else
    echo "Warning: configuration.php-dist not found, skipping configuration file creation"
    echo "You may need to run the web installer instead"
fi

# Update configuration with database settings (only if config file exists)
if [ -f "/var/www/html/configuration.php" ]; then
    echo "Updating configuration with database settings..."
    sudo sed -i "s/public \$host = 'localhost';/public \$host = '$DB_HOST';/" /var/www/html/configuration.php
    sudo sed -i "s/public \$user = '';/public \$user = '$DB_USER';/" /var/www/html/configuration.php
    sudo sed -i "s/public \$password = '';/public \$password = '$DB_PASSWORD';/" /var/www/html/configuration.php
    sudo sed -i "s/public \$db = '';/public \$db = '$DB_NAME';/" /var/www/html/configuration.php
    sudo sed -i "s/public \$dbprefix = 'jos_';/public \$dbprefix = '$DB_PREFIX';/" /var/www/html/configuration.php
    
    # Use secret from .env or generate a new one
    if [ -n "$JOOMLA_SECRET" ]; then
        SECRET="$JOOMLA_SECRET"
    else
        SECRET=$(openssl rand -base64 32)
    fi
    sudo sed -i "s/public \$secret = '';/public \$secret = '$SECRET';/" /var/www/html/configuration.php
else
    echo "Configuration file not created, skipping database settings update"
fi

echo "Setup complete!"
echo "You can now access Joomla at: ${PROJECT_URL:-http://localhost}"
echo "Database: $DB_NAME"
echo "Username: $DB_USER"
echo "Password: $DB_PASSWORD"
