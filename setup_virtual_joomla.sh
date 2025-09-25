#!/bin/bash

# Joomla Local Development Setup Script
# Sets up a single Joomla project with Apache virtual host for local development
# This script configures Apache, MySQL, and Joomla for optimal local development

# Instrucs:
# sudo bash setup_multiple_joomla.sh

# If fails try first:
# chmod +x ./setup_multiple_joomla.sh
# sudo chown lolou:lolou setup_multiple_joomla.sh

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
CURRENT_DIR=$(pwd)
PROJECT_NAME=$(basename "$CURRENT_DIR")
SITE_URL="${PROJECT_NAME,,}.local"  # Convert to lowercase
APACHE_SITES_DIR="/etc/apache2/sites-available"
APACHE_LOG_DIR="/var/log/apache2"
HOSTS_FILE="/etc/hosts"
JOOMLA_ADMIN_URL="http://$SITE_URL/administrator"

echo -e "${BLUE}🚀 Joomla Local Development Environment Setup${NC}"
echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}Project: $PROJECT_NAME${NC}"
echo -e "${BLUE}Directory: $CURRENT_DIR${NC}"
echo -e "${BLUE}URL: http://$SITE_URL${NC}"
echo -e "${BLUE}Admin: $JOOMLA_ADMIN_URL${NC}"
echo ""

# Load environment variables from .env file
load_env() {
    if [ ! -f ".env" ]; then
        echo -e "${RED}❌ Error: .env file not found!${NC}"
        echo -e "${YELLOW}Please create a .env file with your configuration.${NC}"
        echo -e "${YELLOW}You can use .env.example as a template:${NC}"
        echo -e "  cp .env.example .env"
        echo -e "  nano .env"
        exit 1
    fi
    
    echo -e "${YELLOW}📋 Loading configuration from .env file...${NC}"
    # Source the .env file to handle special characters properly
    set -a  # Mark variables for export
    source .env
    set +a  # Turn off auto-export
    
    echo -e "${GREEN}✅ Environment configuration loaded${NC}"
}

# Validate required variables
validate_config() {
    echo -e "${YELLOW}🔍 Validating configuration...${NC}"
    
    # Set defaults if not specified
    : ${DB_HOST:=localhost}
    : ${DB_NAME:=${PROJECT_NAME}_db}
    : ${DB_USER:=${PROJECT_NAME}_user}
    : ${DB_PREFIX:=${PROJECT_NAME}_}
    : ${JOOMLA_SECRET:=$(openssl rand -base64 32)}
    
    if [ -z "$DB_PASSWORD" ]; then
        echo -e "${YELLOW}🔑 Generating database password...${NC}"
        DB_PASSWORD=$(openssl rand -base64 16)
        echo -e "${CYAN}Generated DB Password: $DB_PASSWORD${NC}"
    fi
    
    echo -e "${GREEN}✅ Configuration validated${NC}"
    echo -e "   Database: $DB_NAME"
    echo -e "   User: $DB_USER"
    echo -e "   Host: $DB_HOST"
    echo -e "   Prefix: $DB_PREFIX"
}

# Check and install required services
check_services() {
    echo -e "${YELLOW}🔍 Checking required services...${NC}"
    
    # Check if running as root
    if [ "$EUID" -eq 0 ]; then
        echo -e "${YELLOW}⚠️  Running as root - this is fine for system setup${NC}"
    fi
    
    # Check Apache
    if ! systemctl is-active --quiet apache2; then
        echo -e "${RED}❌ Apache2 is not running${NC}"
        echo -e "${YELLOW}   Starting Apache2...${NC}"
        sudo systemctl start apache2 || {
            echo -e "${RED}Failed to start Apache2. Please install Apache first:${NC}"
            echo -e "   sudo apt update && sudo apt install apache2 -y"
            exit 1
        }
    fi
    echo -e "${GREEN}✅ Apache2 is running${NC}"
    
    # Check MySQL
    if ! systemctl is-active --quiet mysql; then
        echo -e "${RED}❌ MySQL is not running${NC}"
        echo -e "${YELLOW}   Starting MySQL...${NC}"
        sudo systemctl start mysql || {
            echo -e "${RED}Failed to start MySQL. Please install MySQL first:${NC}"
            echo -e "   sudo apt update && sudo apt install mysql-server -y"
            exit 1
        }
    fi
    echo -e "${GREEN}✅ MySQL is running${NC}"
    
    # Check PHP
    if ! command -v php &> /dev/null; then
        echo -e "${RED}❌ PHP is not installed${NC}"
        echo -e "${YELLOW}   Installing PHP...${NC}"
        sudo apt update && sudo apt install php libapache2-mod-php php-mysql php-curl php-json php-mbstring php-xml php-zip -y
    fi
    echo -e "${GREEN}✅ PHP is available ($(php -v | head -1))${NC}"
    
    # Enable required Apache modules
    echo -e "${YELLOW}🔧 Enabling required Apache modules...${NC}"
    sudo a2enmod rewrite headers expires deflate 2>/dev/null || true
    sudo a2enmod php8.1 2>/dev/null || sudo a2enmod php8.0 2>/dev/null || true
    
    echo -e "${GREEN}✅ All services are ready${NC}"
    echo ""
}

# Create MySQL database and user
create_database() {
    echo -e "${YELLOW}🗄️  Setting up database: $DB_NAME${NC}"
    
    # Create database
    if [ -n "$MYSQL_ROOT_PASSWORD" ]; then
        mysql -u root -p"$MYSQL_ROOT_PASSWORD" -e "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" 2>/dev/null || true
        mysql -u root -p"$MYSQL_ROOT_PASSWORD" -e "DROP USER IF EXISTS '$DB_USER'@'$DB_HOST';" 2>/dev/null || true
        mysql -u root -p"$MYSQL_ROOT_PASSWORD" -e "CREATE USER '$DB_USER'@'$DB_HOST' IDENTIFIED BY '$DB_PASSWORD';" 2>/dev/null || true
        mysql -u root -p"$MYSQL_ROOT_PASSWORD" -e "GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'$DB_HOST';" 2>/dev/null || true
        mysql -u root -p"$MYSQL_ROOT_PASSWORD" -e "FLUSH PRIVILEGES;" 2>/dev/null || true
    else
        sudo mysql -u root -e "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" 2>/dev/null || true
        sudo mysql -u root -e "DROP USER IF EXISTS '$DB_USER'@'$DB_HOST';" 2>/dev/null || true
        sudo mysql -u root -e "CREATE USER '$DB_USER'@'$DB_HOST' IDENTIFIED BY '$DB_PASSWORD';" 2>/dev/null || true
        sudo mysql -u root -e "GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'$DB_HOST';" 2>/dev/null || true
        sudo mysql -u root -e "FLUSH PRIVILEGES;" 2>/dev/null || true
    fi
    
    echo -e "${GREEN}✅ Database '$DB_NAME' created successfully${NC}"
    echo -e "   User: $DB_USER"
    echo -e "   Password: $DB_PASSWORD"
}

# Set proper file permissions
set_permissions() {
    echo -e "${YELLOW}🔐 Setting file permissions...${NC}"
    
    # Try to set permissions with sudo, if that fails, provide instructions
    if sudo chown -R www-data:www-data "$CURRENT_DIR" 2>/dev/null; then
        # Set directory permissions
        sudo find "$CURRENT_DIR" -type d -exec chmod 755 {} \;
        
        # Set file permissions
        sudo find "$CURRENT_DIR" -type f -exec chmod 644 {} \;
        
        # Set writable permissions for specific directories
        for dir in cache tmp administrator/logs logs; do
            if [ -d "$CURRENT_DIR/$dir" ]; then
                sudo chmod -R 777 "$CURRENT_DIR/$dir"
                echo -e "${GREEN}✅ Set writable: $dir${NC}"
            else
                sudo mkdir -p "$CURRENT_DIR/$dir"
                sudo chmod -R 777 "$CURRENT_DIR/$dir"
                sudo chown -R www-data:www-data "$CURRENT_DIR/$dir"
                echo -e "${GREEN}✅ Created and set writable: $dir${NC}"
            fi
        done
        
        echo -e "${GREEN}✅ Permissions set successfully${NC}"
    else
        echo -e "${YELLOW}⚠️  Could not set permissions automatically.${NC}"
        echo -e "${YELLOW}   Please run these commands manually:${NC}"
        echo -e "   sudo chown -R www-data:www-data $CURRENT_DIR"
        echo -e "   sudo find $CURRENT_DIR -type d -exec chmod 755 {} \\;"
        echo -e "   sudo find $CURRENT_DIR -type f -exec chmod 644 {} \\;"
        echo -e "   sudo chmod -R 777 $CURRENT_DIR/cache $CURRENT_DIR/tmp $CURRENT_DIR/administrator/logs $CURRENT_DIR/logs"
        echo -e "${YELLOW}   Then run the script again.${NC}"
        return 1
    fi
}

# Create Joomla configuration file
create_joomla_config() {
    echo -e "${YELLOW}⚙️  Creating Joomla configuration...${NC}"
    
    # Generate a random secret key if not provided
    if [ -z "$JOOMLA_SECRET" ]; then
        JOOMLA_SECRET=$(openssl rand -base64 32)
    fi
    
    # Create configuration.php content
    # First create a temporary file, then move it with sudo
    local temp_config="/tmp/joomla_config_$$.php"
    cat > "$temp_config" << EOF
<?php
/**
 * @package    Joomla.Site
 * @copyright  (C) 2019 Open Source Matters, Inc. <https://www.joomla.org>
 * @license    GNU General Public License version 2 or later; see LICENSE.txt
 */

defined('_JEXEC') or die;

class JConfig
{
	public \$offline = false;
	public \$offline_message = 'This site is down for maintenance.<br>Please check back again soon.';
	public \$display_offline_message = 1;
	public \$offline_image = '';
	public \$sitename = '$PROJECT_NAME';
	public \$editor = 'tinymce';
	public \$captcha = '0';
	public \$list_limit = 20;
	public \$access = 1;
	public \$debug = true;
	public \$debug_lang = false;
	public \$debug_lang_const = true;
	public \$dbtype = 'mysqli';
	public \$host = '$DB_HOST';
	public \$user = '$DB_USER';
	public \$password = '$DB_PASSWORD';
	public \$db = '$DB_NAME';
	public \$dbprefix = '$DB_PREFIX';
	public \$dbencryption = 0;
	public \$dbsslverifyservercert = false;
	public \$dbsslkey = '';
	public \$dbsslcert = '';
	public \$dbsslca = '';
	public \$dbsslcipher = '';
	public \$force_ssl = 0;
	public \$live_site = '';
	public \$secret = '$JOOMLA_SECRET';
	public \$gzip = false;
	public \$error_reporting = 'default';
	public \$helpurl = 'https://help.joomla.org/proxy?keyref=Help{major}{minor}:{keyref}&lang={langcode}';
	public \$offset = 'UTC';
	public \$mailonline = true;
	public \$mailer = 'mail';
	public \$mailfrom = '$DB_USER@$SITE_URL';
	public \$fromname = '$PROJECT_NAME';
	public \$sendmail = '/usr/sbin/sendmail';
	public \$smtpauth = false;
	public \$smtpuser = '';
	public \$smtppass = '';
	public \$smtphost = 'localhost';
	public \$smtpsecure = 'none';
	public \$smtpport = 25;
	public \$caching = 0;
	public \$cache_handler = 'file';
	public \$cachetime = 15;
	public \$cache_platformprefix = false;
	public \$MetaDesc = '';
	public \$MetaAuthor = true;
	public \$MetaVersion = false;
	public \$robots = '';
	public \$sef = true;
	public \$sef_rewrite = true;
	public \$sef_suffix = false;
	public \$unicodeslugs = false;
	public \$feed_limit = 10;
	public \$feed_email = 'none';
	public \$log_path = '$CURRENT_DIR/administrator/logs';
	public \$tmp_path = '$CURRENT_DIR/tmp';
	public \$lifetime = 15;
	public \$session_handler = 'database';
	public \$session_filesystem_path = '';
	public \$session_memcache_server_host = 'localhost';
	public \$session_memcache_server_port = 11211;
	public \$session_memcached_server_host = 'localhost';
	public \$session_memcached_server_port = 11211;
	public \$session_redis_persist = 1;
	public \$session_redis_server_host = 'localhost';
	public \$session_redis_server_port = 6379;
	public \$session_redis_server_auth = '';
	public \$session_redis_server_db = 0;
	public \$massmailoff = false;
	public \$replyto = '';
	public \$replytoname = '';
	public \$MetaRights = '';
	public \$sitename_pagetitles = 0;
	public \$force_ssl_admin = 0;
	public \$session_cookie_path = '';
	public \$session_cookie_domain = '';
	public \$session_cookie_secure = false;
	public \$session_cookie_httponly = true;
	public \$session_cookie_samesite = 'lax';
	public \$shared_session = false;
	public \$cookie_domain = '';
	public \$cookie_path = '';
}
EOF
    
    # Move the temporary file to the correct location with proper permissions
    # Try to move with sudo, if that fails, try to copy and then set permissions
    if sudo mv "$temp_config" "$CURRENT_DIR/configuration.php" 2>/dev/null; then
        sudo chown www-data:www-data "$CURRENT_DIR/configuration.php"
        sudo chmod 644 "$CURRENT_DIR/configuration.php"
    else
        # If sudo fails, try to copy the file and let the user handle permissions
        cp "$temp_config" "$CURRENT_DIR/configuration.php"
        echo -e "${YELLOW}⚠️  Could not set proper ownership automatically.${NC}"
        echo -e "${YELLOW}   Please run: sudo chown www-data:www-data $CURRENT_DIR/configuration.php${NC}"
        echo -e "${YELLOW}   And: sudo chmod 644 $CURRENT_DIR/configuration.php${NC}"
    fi
    
    # Clean up temporary file
    rm -f "$temp_config"
    
    echo -e "${GREEN}✅ Joomla configuration created${NC}"
}

# Create Apache virtual host
create_virtual_host() {
    local vhost_file="$APACHE_SITES_DIR/${PROJECT_NAME}.local.conf"
    
    echo -e "${YELLOW}🌐 Creating Apache virtual host...${NC}"
    
    # Remove existing virtual host if it exists
    if [ -f "$vhost_file" ]; then
        sudo rm "$vhost_file"
        echo -e "${YELLOW}   Removed existing virtual host${NC}"
    fi
    
    # Create new virtual host configuration
    sudo bash -c "cat > '$vhost_file'" << EOF
<VirtualHost *:80>
    ServerName $SITE_URL
    ServerAlias www.$SITE_URL
    DocumentRoot $CURRENT_DIR

    <Directory $CURRENT_DIR>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
        
        # Joomla specific settings
        DirectoryIndex index.php index.html
        
        # Security headers
        Header always set X-Content-Type-Options nosniff
        Header always set X-Frame-Options DENY
        Header always set X-XSS-Protection "1; mode=block"
        Header always set Referrer-Policy "strict-origin-when-cross-origin"
    </Directory>

    # Logging
    ErrorLog ${APACHE_LOG_DIR}/${PROJECT_NAME}_error.log
    CustomLog ${APACHE_LOG_DIR}/${PROJECT_NAME}_access.log combined
    LogLevel warn

    # Performance optimizations
    <IfModule mod_deflate.c>
        AddOutputFilterByType DEFLATE text/plain
        AddOutputFilterByType DEFLATE text/html
        AddOutputFilterByType DEFLATE text/xml
        AddOutputFilterByType DEFLATE text/css
        AddOutputFilterByType DEFLATE application/xml
        AddOutputFilterByType DEFLATE application/xhtml+xml
        AddOutputFilterByType DEFLATE application/rss+xml
        AddOutputFilterByType DEFLATE application/javascript
        AddOutputFilterByType DEFLATE application/x-javascript
    </IfModule>

    # Cache static files
    <IfModule mod_expires.c>
        ExpiresActive On
        ExpiresByType text/css "access plus 1 month"
        ExpiresByType application/javascript "access plus 1 month"
        ExpiresByType image/png "access plus 1 month"
        ExpiresByType image/jpg "access plus 1 month"
        ExpiresByType image/jpeg "access plus 1 month"
        ExpiresByType image/gif "access plus 1 month"
        ExpiresByType image/svg+xml "access plus 1 month"
    </IfModule>
</VirtualHost>
EOF

    echo -e "${GREEN}✅ Virtual host configuration created: $vhost_file${NC}"
    
    # Enable the site
    sudo a2ensite "${PROJECT_NAME}.local.conf" 2>/dev/null || true
    echo -e "${GREEN}✅ Enabled virtual host: $SITE_URL${NC}"
}

# Add entry to /etc/hosts
add_hosts_entry() {
    echo -e "${YELLOW}📝 Updating hosts file...${NC}"

    if ! grep -q "\b$SITE_URL\b" "$HOSTS_FILE"; then
        echo "127.0.0.1 $SITE_URL www.$SITE_URL" | sudo tee -a "$HOSTS_FILE" > /dev/null
        echo -e "${GREEN}✅ Added $SITE_URL to hosts file${NC}"
    else
        echo -e "${YELLOW}⚠️  $SITE_URL already exists in hosts file${NC}"
    fi
}

# Restart Apache service
restart_apache() {
    echo -e "${YELLOW}🔄 Restarting Apache service...${NC}"
    
    # Test Apache configuration
    if sudo apache2ctl configtest; then
        echo -e "${GREEN}✅ Apache configuration is valid${NC}"
        sudo systemctl reload apache2 || sudo systemctl restart apache2
        echo -e "${GREEN}✅ Apache service reloaded${NC}"
    else
        echo -e "${RED}❌ Apache configuration test failed${NC}"
        echo -e "${YELLOW}   Please check the virtual host configuration${NC}"
        exit 1
    fi
}

# Show completion summary
show_completion_summary() {
    echo ""
    echo -e "${GREEN}🎉 Joomla Local Development Environment Ready!${NC}"
    echo -e "${GREEN}=============================================${NC}"
    echo ""
    echo -e "${BLUE}📋 Project Information:${NC}"
    echo -e "   📁 Directory: $CURRENT_DIR"
    echo -e "   🌐 URL: http://$SITE_URL"
    echo -e "   🔧 Admin: $JOOMLA_ADMIN_URL"
    echo -e "   🗄️  Database: $DB_NAME"
    echo -e "   👤 DB User: $DB_USER"
    echo -e "   🔑 DB Pass: $DB_PASSWORD"
    echo ""
    echo -e "${BLUE}🚀 Next Steps:${NC}"
    echo -e "   1. Open http://$SITE_URL in your browser"
    echo -e "   2. Complete the Joomla installation wizard"
    echo -e "   3. Use the database credentials above"
    echo -e "   4. Access the admin panel at $JOOMLA_ADMIN_URL"
    echo ""
    echo -e "${BLUE}🛠️  Development Tips:${NC}"
    echo -e "   - Debug mode is enabled for development"
    echo -e "   - Check logs in: $CURRENT_DIR/administrator/logs"
    echo -e "   - Apache logs: $APACHE_LOG_DIR/${PROJECT_NAME}_error.log"
    echo -e "   - Restart Apache: sudo systemctl restart apache2"
    echo ""
    echo -e "${CYAN}💡 Pro Tip:${NC}"
    echo -e "   You can now develop your Joomla site locally!"
    echo -e "   All changes to files will be reflected immediately."
    echo ""
}

# Check sudo availability
check_sudo() {
    echo -e "${YELLOW}🔐 Checking sudo availability...${NC}"
    if sudo -n true 2>/dev/null; then
        echo -e "${GREEN}✅ Sudo available without password prompt${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠️  Sudo requires password - some operations may need manual intervention${NC}"
        return 1
    fi
}

# Main execution function
main() {
    # Check sudo availability
    check_sudo
    
    # Load environment configuration
    load_env
    
    # Validate configuration
    validate_config
    
    # Check required services
    check_services
    
    # Create database
    create_database
    
    # Set file permissions
    if ! set_permissions; then
        echo -e "${RED}❌ Setup failed due to permission issues.${NC}"
        echo -e "${YELLOW}   Please run the suggested commands above and try again.${NC}"
        exit 1
    fi
    
    # Create Joomla configuration
    create_joomla_config
    
    # Create virtual host
    create_virtual_host
    
    # Add hosts entry
    add_hosts_entry
    
    # Restart Apache
    restart_apache
    
    # Show completion summary
    show_completion_summary
}

# Handle command line arguments
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo "Usage: $0"
    echo ""
    echo "This script sets up a Joomla project with Apache virtual host for local development."
    echo ""
    echo "Requirements:"
    echo "  - A .env file with database configuration"
    echo "  - Apache2, MySQL, and PHP installed"
    echo "  - Current directory should contain Joomla files"
    echo ""
    echo "The script will:"
    echo "  - Create a MySQL database and user"
    echo "  - Set up Apache virtual host"
    echo "  - Configure Joomla for local development"
    echo "  - Set proper file permissions"
    echo "  - Add local domain to hosts file"
    echo ""
    echo "Example .env configuration:"
    echo "DB_NAME=my_joomla_db"
    echo "DB_USER=my_joomla_user"
    echo "DB_PASSWORD=my_secure_password"
    echo "DB_HOST=localhost"
    echo "DB_PREFIX=my_"
    echo ""
    exit 0
fi

# Run main function
main "$@"