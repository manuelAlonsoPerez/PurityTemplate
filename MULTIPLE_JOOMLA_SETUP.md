# Multiple Joomla Projects Setup with Virtual Hosts

The `setup_multiple_joomla.sh` script has been rewritten to provide a robust solution for running multiple Joomla applications locally using Apache virtual hosts.

## Features

✅ **Virtual Apache Environment**: Creates proper virtual hosts for each project  
✅ **Automated Database Setup**: Creates separate databases for each project  
✅ **Configuration Management**: Generates proper Joomla configuration files  
✅ **Hosts File Management**: Automatically updates `/etc/hosts` for local domains  
✅ **Permission Handling**: Sets correct file and directory permissions  
✅ **Service Validation**: Checks and starts required services  
✅ **Environment-based Configuration**: Uses `.env` file for flexible configuration  

## Requirements

- **Ubuntu/WSL2** with Apache2, MySQL, and PHP installed
- **Current directory** should contain a working Joomla installation
- **Root/sudo access** for Apache configuration and service management

### Quick Install Requirements

```bash
# Install required packages
sudo apt update
sudo apt install apache2 mysql-server php libapache2-mod-php php-mysql -y

# Start services
sudo systemctl start apache2
sudo systemctl start mysql

# Enable services to start on boot
sudo systemctl enable apache2
sudo systemctl enable mysql
```

## Configuration

### 1. Environment Setup

Copy the environment template:
```bash
cp .env.example .env
```

### 2. Edit Configuration

Edit `.env` and configure the `PROJECTS` variable:

```bash
nano .env
```

**Key Configuration Variables:**

```bash
# Multiple Projects Configuration
PROJECTS="site1:My Site 1,blog:My Blog,shop:My Shop"

# MySQL Configuration
MYSQL_ROOT_USER=root
# MYSQL_ROOT_PASSWORD=your_password  # Only if MySQL root has password

# Database Configuration (inherited by all projects)
DB_HOST=localhost
```

### 3. Projects Format

The `PROJECTS` variable uses this format:
```
PROJECTS="project_name:Display Name,project2:Display Name 2"
```

**Examples:**
```bash
# Business sites
PROJECTS="company:Company Site,blog:Company Blog,shop:Online Shop"

# Development projects  
PROJECTS="dev:Development Site,staging:Staging Site,demo:Demo Site"

# Portfolio sites
PROJECTS="portfolio:My Portfolio,blog:Personal Blog,gallery:Photo Gallery"
```

## Usage

### Basic Usage

```bash
# Make sure you're in a directory containing Joomla files
cd /home/lolou/PurityTemplate

# Run the setup script
./setup_multiple_joomla.sh
```

### Help

```bash
./setup_multiple_joomla.sh --help
```

## What the Script Does

### 1. **Service Validation**
- Checks Apache2, MySQL, and PHP availability
- Starts services if they're not running
- Validates configuration

### 2. **Project Creation**
For each project in the `PROJECTS` list:
- Creates project directory in `/home/lolou/joomla-projects/`
- Copies all Joomla files from current directory
- Creates dedicated MySQL database and user
- Generates `configuration.php` with proper settings
- Sets correct file/directory permissions

### 3. **Virtual Host Configuration**
- Creates Apache virtual host files in `/etc/apache2/sites-available/`
- Enables each virtual host
- Enables required Apache modules (rewrite, headers, expires)

### 4. **DNS Configuration**
- Updates `/etc/hosts` with local domain entries
- Each project accessible at `projectname.local`

### 5. **Service Management**
- Reloads Apache configuration
- Validates Apache configuration syntax

## Generated Structure

After running the script, you'll have:

```
/home/lolou/joomla-projects/
├── site1/                    # Full Joomla installation
│   ├── configuration.php     # Configured for site1_db
│   ├── index.php
│   └── [all Joomla files]
├── blog/                     # Full Joomla installation  
│   ├── configuration.php     # Configured for blog_db
│   ├── index.php
│   └── [all Joomla files]
└── shop/                     # Full Joomla installation
    ├── configuration.php     # Configured for shop_db
    ├── index.php
    └── [all Joomla files]
```

## Database Structure

Each project gets its own database:

| Project | Database | Username | Password Pattern |
|---------|----------|----------|------------------|
| site1   | site1_db | site1_user | site1_pass123!  |
| blog    | blog_db  | blog_user  | blog_pass123!   |
| shop    | shop_db  | shop_user  | shop_pass123!   |

## Access Your Sites

After successful setup:

| Project | Frontend URL | Admin URL |
|---------|-------------|-----------|
| site1 | http://site1.local | http://site1.local/administrator |
| blog | http://blog.local | http://blog.local/administrator |
| shop | http://shop.local | http://shop.local/administrator |

## Virtual Host Configuration

Each project gets an Apache virtual host like:

```apache
<VirtualHost *:80>
    ServerName projectname.local
    ServerAlias www.projectname.local
    DocumentRoot /home/lolou/joomla-projects/projectname

    <Directory /home/lolou/joomla-projects/projectname>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog /var/log/apache2/projectname_error.log
    CustomLog /var/log/apache2/projectname_access.log combined
</VirtualHost>
```

## Troubleshooting

### Permission Issues
```bash
# Fix ownership
sudo chown -R www-data:www-data /home/lolou/joomla-projects/

# Fix permissions
sudo find /home/lolou/joomla-projects/ -type d -exec chmod 755 {} \;
sudo find /home/lolou/joomla-projects/ -type f -exec chmod 644 {} \;
```

### Apache Issues
```bash
# Check Apache status
sudo systemctl status apache2

# Check Apache configuration
sudo apache2ctl configtest

# Restart Apache
sudo systemctl restart apache2

# Check Apache error logs
sudo tail -f /var/log/apache2/error.log
```

### Database Issues
```bash
# Check MySQL status
sudo systemctl status mysql

# Test database connection
mysql -u site1_user -p'site1_pass123!' site1_db

# Check MySQL error logs
sudo tail -f /var/log/mysql/error.log
```

### DNS/Hosts Issues
```bash
# Check hosts file entries
grep ".local" /etc/hosts

# Test DNS resolution
nslookup site1.local
```

## Advanced Configuration

### Custom Project Directory
Modify `PROJECTS_BASE_DIR` in the script:
```bash
PROJECTS_BASE_DIR="/var/www/joomla-sites"
```

### MySQL Root Password
If your MySQL root user has a password, add to `.env`:
```bash
MYSQL_ROOT_PASSWORD=your_mysql_root_password
```

### Custom Database Passwords
The script generates passwords using the pattern `{project_name}_pass123!`. You can modify this in the `create_project_database()` function.

## Security Considerations

- **File Permissions**: Script sets `www-data` ownership for Apache access
- **Database Access**: Each project has its own isolated database and user  
- **Local Development**: This setup is designed for local development only
- **Firewall**: Consider enabling UFW firewall for additional security

## Benefits

1. **Isolation**: Each project has separate database and configuration
2. **Professional URLs**: Use `project.local` instead of `localhost/project`
3. **Easy Development**: Work on multiple projects simultaneously
4. **Production-like**: Similar to production hosting environment
5. **Scalable**: Easy to add/remove projects

## Example Workflow

```bash
# 1. Setup your projects
echo 'PROJECTS="portfolio:My Portfolio,blog:Personal Blog"' >> .env

# 2. Run setup
./setup_multiple_joomla.sh

# 3. Access your sites
firefox http://portfolio.local &
firefox http://blog.local &

# 4. Access admin panels
firefox http://portfolio.local/administrator &
firefox http://blog.local/administrator &
```

This enhanced script provides a professional, scalable solution for running multiple Joomla projects locally with proper Apache virtual host configuration.
