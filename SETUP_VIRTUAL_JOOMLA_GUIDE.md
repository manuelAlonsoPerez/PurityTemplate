# 🚀 Multiple Joomla Projects Setup Guide

This guide explains how to use the rewritten `setup_virtual_joomla.sh` script to create and manage multiple Joomla projects locally using .env configuration and virtual Apache environments.

## ✨ What's New

The script has been completely rewritten to:

- **Use .env configuration** for all settings
- **Create virtual Apache environments** automatically
- **Generate project-specific .env files** for each project
- **Manage Apache virtual hosts** and hosts file
- **Integrate with existing PHP setup system**
- **Provide comprehensive error checking** and colored output

## 📋 Prerequisites

Before running the script, ensure you have:

1. **Apache2** installed and running
2. **MySQL** installed and running
3. **PHP** installed (with PDO MySQL extension)
4. **Sudo privileges** for Apache and hosts file management
5. **WSL/Linux environment** (tested on WSL2)

## 🚀 Quick Start

### 1. First Time Setup

```bash
# Navigate to your PurityTemplate directory
cd /home/lolou/PurityTemplate

# The script will create .env from env.example if it doesn't exist
./setup_virtual_joomla.sh
```

### 2. Configure Your Environment

Edit the `.env` file that was created:

```bash
nano .env
```

Key configuration options:

```env
# Base Configuration
BASE_DIR=/home/lolou
PROJECTS_DIR=/home/lolou/joomla-projects
APACHE_SITES_DIR=/etc/apache2/sites-available
APACHE_LOG_DIR=/var/log/apache2
HOSTS_FILE=/etc/hosts

# Project List (comma-separated)
# Format: project_name:display_name:url_suffix
PROJECTS=joomla1:Joomla Project 1:joomla1.local,joomla2:Joomla Project 2:joomla2.local,joomla3:Joomla Project 3:joomla3.local

# MySQL Root Credentials
MYSQL_ROOT_USER=root
MYSQL_ROOT_PASSWORD=your_mysql_password
```

### 3. Run the Setup

```bash
./setup_virtual_joomla.sh
```

## 🔧 Configuration Options

### Environment Variables

| Variable           | Description                      | Default                        |
| ------------------ | -------------------------------- | ------------------------------ |
| `BASE_DIR`         | Base directory for projects      | `/home/lolou`                  |
| `PROJECTS_DIR`     | Directory for all projects       | `/home/lolou/joomla-projects`  |
| `APACHE_SITES_DIR` | Apache sites-available directory | `/etc/apache2/sites-available` |
| `APACHE_LOG_DIR`   | Apache log directory             | `/var/log/apache2`             |
| `HOSTS_FILE`       | System hosts file                | `/etc/hosts`                   |
| `PROJECTS`         | Comma-separated project list     | See env.example                |

### Project Configuration

Each project gets its own `.env` file with:

- **Database credentials** (unique per project)
- **Joomla configuration** settings
- **Mail settings**
- **Path configurations**
- **Apache logging** settings

### Apache Features

The script automatically configures:

- **Virtual hosts** for each project
- **mod_rewrite** for Joomla-friendly URLs
- **Security headers** (XSS protection, etc.)
- **Static file caching**
- **Separate logging** per project

## 📁 Project Structure

After running the script, you'll have:

```
/home/lolou/joomla-projects/
├── joomla1/
│   ├── .env                    # Project-specific configuration
│   ├── configuration.php       # Generated Joomla config
│   ├── index.php
│   ├── administrator/
│   ├── cache/
│   ├── tmp/
│   └── ... (all Joomla files)
├── joomla2/
│   ├── .env
│   ├── configuration.php
│   └── ... (all Joomla files)
└── joomla3/
    ├── .env
    ├── configuration.php
    └── ... (all Joomla files)
```

## 🌐 Virtual Hosts

The script creates Apache virtual hosts at:

- `/etc/apache2/sites-available/joomla1.local.conf`
- `/etc/apache2/sites-available/joomla2.local.conf`
- `/etc/apache2/sites-available/joomla3.local.conf`

Each virtual host includes:

- **PHP support** with proper handlers
- **URL rewriting** for Joomla
- **Security headers**
- **Static file caching**
- **Separate error/access logs**

## 🗄️ Database Setup

For each project, the script creates:

- **Database**: `{project_name}_db`
- **User**: `{project_name}_user`
- **Password**: `{project_name}_pass123`
- **Prefix**: `{project_name}_`

## 🎯 Usage Examples

### Create Custom Projects

Edit your `.env` file to add custom projects:

```env
PROJECTS=myblog:My Blog:myblog.local,eshop:E-Shop:ecommerce.local,portfolio:Portfolio:portfolio.local
```

### Run Setup Again

The script is idempotent - you can run it multiple times safely:

```bash
./setup_virtual_joomla.sh
```

### Check Project Status

```bash
# List all projects
php manage_projects.php list

# Show specific project details
php manage_projects.php show joomla1
```

## 🔍 Troubleshooting

### Common Issues

1. **Permission Denied**

   ```bash
   chmod +x setup_virtual_joomla.sh
   ```

2. **Apache Not Running**

   ```bash
   sudo systemctl start apache2
   ```

3. **MySQL Not Running**

   ```bash
   sudo systemctl start mysql
   ```

4. **Virtual Host Not Working**

   ```bash
   sudo a2ensite joomla1.local.conf
   sudo systemctl restart apache2
   ```

5. **Hosts File Issues**

   ```bash
   # Check if entries were added
   cat /etc/hosts | grep joomla

   # Manually add if needed
   echo "127.0.0.1 joomla1.local" | sudo tee -a /etc/hosts
   ```

### Debug Mode

Run with debug output:

```bash
bash -x setup_virtual_joomla.sh
```

### Check Logs

```bash
# Apache error logs
sudo tail -f /var/log/apache2/joomla1_error.log

# Apache access logs
sudo tail -f /var/log/apache2/joomla1_access.log

# Project-specific logs
tail -f /home/lolou/joomla-projects/joomla1/administrator/logs/error.php
```

## 🎉 Benefits

1. **Environment-Based**: All configuration in .env files
2. **Automated**: Handles database, virtual hosts, permissions
3. **Isolated**: Each project has its own database and configuration
4. **Scalable**: Easy to add new projects
5. **Professional**: Production-like development environment
6. **Secure**: Proper security headers and permissions
7. **Maintainable**: Centralized project management

## 🔄 Integration with Existing Tools

The script integrates seamlessly with:

- **`setup_joomla_env.php`** - For individual project setup
- **`create_project.php`** - For creating new projects
- **`manage_projects.php`** - For project management

## 📚 Next Steps

1. **Complete Joomla Installation**: Access each project URL and complete the web-based installation
2. **Customize Projects**: Edit individual `.env` files as needed
3. **Add Extensions**: Install Joomla extensions for each project
4. **Configure Templates**: Set up different templates for each project
5. **Set Up Development**: Configure your IDE for multi-project development

## 🆘 Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review the logs for error messages
3. Ensure all prerequisites are met
4. Verify your `.env` configuration
5. Check Apache and MySQL service status

---

**Happy Joomla Development! 🎉**
