# Joomla Setup Script with Environment Configuration

This setup script now reads configuration from a `.env` file for better flexibility and security.

## Quick Start

1. **Copy the environment template (REQUIRED):**
   ```bash
   cp .env.example .env
   ```

2. **Edit your configuration (REQUIRED):**
   ```bash
   nano .env
   ```
   ⚠️ **Important**: Set secure values for `DB_PASSWORD` and other sensitive variables!

3. **Run the setup script:**
   ```bash
   ./setup_joomla.sh
   ```

## Environment Variables

### Required Variables
- `DB_NAME`: Database name (default: joomla_db)
- `DB_USER`: Database username (default: joomla_user) 
- `DB_PASSWORD`: Database password (must meet MySQL policy requirements)
- `DB_HOST`: Database host (default: localhost)
- `PROJECT_DIR`: Source directory path (default: /home/lolou/PurityTemplate)

### Optional Variables
- `DB_PREFIX`: Table prefix (default: jos_)
- `PROJECT_URL`: Site URL for final output (default: http://localhost)
- `JOOMLA_SECRET`: Joomla secret key (auto-generated if not provided)

## Features

- ✅ **Environment-based configuration**: All settings in `.env` file
- ✅ **Security-first**: No hardcoded credentials, fails without `.env`
- ✅ **Variable validation**: Checks for required variables before execution
- ✅ **Password security**: Handles special characters in passwords properly
- ✅ **Error handling**: Graceful handling of missing files/directories
- ✅ **Git-safe**: `.env` is in `.gitignore`, never committed to repository
- ✅ **Flexible paths**: Configurable source and destination paths

## Example .env Configuration

```bash
# Database Configuration
DB_HOST=localhost
DB_NAME=my_joomla_site
DB_USER=joomla_user
DB_PASSWORD=MySecurePassword123!
DB_PREFIX=jos_

# Project Settings
PROJECT_DIR=/home/user/my-joomla-project
PROJECT_URL=http://my-site.local
JOOMLA_SECRET=your-32-character-secret-key-here
```

## Troubleshooting

### MySQL Access Denied
If you get "Access denied for user 'root'", ensure MySQL is configured properly:
```bash
sudo mysql_secure_installation
```

### Permission Issues
If you encounter permission errors:
```bash
sudo chown -R www-data:www-data /var/www/html/
sudo chmod -R 755 /var/www/html/
```

### Missing .env File
**The script will fail if `.env` doesn't exist.** This is intentional for security:
```bash
# Copy the template and edit it
cp .env.example .env
nano .env
```

⚠️ **Security Note**: The `.env` file is in `.gitignore` and will never be committed to version control.

## Database Credentials

After successful setup, use these credentials in Joomla installer:
- **Database Type**: MySQL (MySQLi)
- **Host**: Value from `DB_HOST`
- **Database**: Value from `DB_NAME` 
- **Username**: Value from `DB_USER`
- **Password**: Value from `DB_PASSWORD`
- **Table Prefix**: Value from `DB_PREFIX`
