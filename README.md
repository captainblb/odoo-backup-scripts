# Odoo 19 Backup Solution

Automated backup solution for Odoo 19 running on Ubuntu VM with NFS storage on TrueNAS. Includes database and filestore backups, flexible notifications (Slack, Discord, Telegram, Email, ntfy), and automatic cleanup of old backups.

## Features

- **Automated daily backups** of PostgreSQL database and filestore
- **NFS storage** to TrueNAS for reliable, centralized backup storage
- **Multiple notification methods** - Slack, Discord, Telegram, Email, or ntfy
- **Automatic cleanup** of old backups with configurable retention period
- **Comprehensive logging** for audit and troubleshooting
- **Error handling** with automatic cleanup of incomplete backups
- **Cron integration** for hands-off operation

## Repository Contents

- `odoo-backup.sh` - Main backup script
- `cleanup-old-backups.sh` - Cleanup script for old backups
- `send-notification.sh` - Notification handler (supports multiple methods)
- `odoo-backup.cron` - Crontab configuration file
- `backup.conf.example` - Configuration file template
- `TRUENAS_NFS_SETUP.md` - TrueNAS NFS share setup guide
- `UBUNTU_NFS_MOUNT.md` - Ubuntu VM NFS mount setup guide
- `NOTIFICATIONS.md` - Notification setup guide (Slack, Discord, Telegram, etc.)
- `README.md` - This file

## Quick Start

### 1. Setup TrueNAS NFS Share

Follow the detailed instructions in `TRUENAS_NFS_SETUP.md` to:
- Create a dataset for backups
- Configure NFS share
- Set appropriate permissions
- Enable NFS service

### 2. Mount NFS Share on Ubuntu VM

Follow the detailed instructions in `UBUNTU_NFS_MOUNT.md` to:
- Install NFS client
- Create mount point
- Configure automatic mounting via fstab
- Verify persistent mount

### 3. Install Backup Scripts

```bash
# Copy scripts to Ubuntu VM
scp odoo-backup.sh cleanup-old-backups.sh send-notification.sh user@ubuntu-vm:~

# On Ubuntu VM, install scripts
sudo cp odoo-backup.sh /usr/local/bin/
sudo cp cleanup-old-backups.sh /usr/local/bin/
sudo cp send-notification.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/odoo-backup.sh
sudo chmod +x /usr/local/bin/cleanup-old-backups.sh
sudo chmod +x /usr/local/bin/send-notification.sh
```

### 4. Configure Backup Settings

```bash
# Create configuration directory
sudo mkdir -p /etc/odoo-backups

# Copy and edit configuration file
sudo cp backup.conf.example /etc/odoo-backups/backup.conf
sudo nano /etc/odoo-backups/backup.conf
```

Edit the following settings in `/etc/odoo-backup/backup.conf`:

```bash
# Odoo Database Configuration
ODOO_DB="odoo"                    # Your Odoo database name
ODOO_USER="odoo"                  # Odoo system user

# Backup Storage Configuration
BACKUP_DIR="/mnt/odoo-backup"     # NFS mount point
FILESTORE_PATH="/var/lib/odoo/.local/share/Odoo/filestore/odoo"

# Retention Policy (in days)
RETENTION_DAYS="7"                # Keep 7 days of backups

# Notification Configuration
NOTIFICATION_METHOD="slack"       # Options: email, slack, discord, telegram, ntfy, all

# Slack Configuration (if using slack)
SLACK_WEBHOOK_URL="https://hooks.slack.com/services/YOUR/WEBHOOK/URL"

# See NOTIFICATIONS.md for other notification methods
```

### 5. Setup Notifications

**Recommended: Use Slack** (easier and more reliable than email)

See `NOTIFICATIONS.md` for detailed setup instructions for:
- **Slack** (recommended - easiest setup)
- **Discord**
- **Telegram**
- **ntfy** (simple push notifications)
- **Email** (traditional, requires SMTP)

#### Quick Slack Setup:

1. Create webhook at https://api.slack.com/messaging/webhooks
2. Add to config:
   ```bash
   NOTIFICATION_METHOD="slack"
   SLACK_WEBHOOK_URL="https://hooks.slack.com/services/YOUR/WEBHOOK/URL"
   ```
3. Test:
   ```bash
   sudo /usr/local/bin/send-notification.sh "Test" "Backup system ready"
   ```

#### Alternative: Email Setup

If you prefer email, install and configure a mail transfer agent (MTA):

#### Option A: Using Postfix (Recommended)

```bash
# Install Postfix
sudo apt update
sudo apt install postfix mailutils -y

# During installation, select "Internet Site"
# Enter your domain name when prompted

# Test email
echo "Test email from Odoo backup system" | mail -s "Test" admin@example.com
```

#### Option B: Using msmtp (Lightweight)

```bash
# Install msmtp
sudo apt install msmtp msmtp-mta -y

# Configure msmtp
sudo nano /etc/msmtprc
```

Example msmtp configuration for Gmail:
```
defaults
auth           on
tls            on
tls_trust_file /etc/ssl/certs/ca-certificates.crt
logfile        /var/log/msmtp.log

account        gmail
host           smtp.gmail.com
port           587
from           your-email@gmail.com
user           your-email@gmail.com
password       your-app-password

account default : gmail
```

Set permissions:
```bash
sudo chmod 600 /etc/msmtprc
```

Test:
```bash
echo "Test email" | msmtp admin@example.com
```

### 6. Create Log File

```bash
sudo touch /var/log/odoo-backup.log
sudo chmod 644 /var/log/odoo-backup.log
```

### 7. Test Backup Scripts

Test the backup script manually:

```bash
sudo /usr/local/bin/odoo-backup.sh
```

Check the log:
```bash
tail -f /var/log/odoo-backup.log
```

Verify backup was created:
```bash
ls -lh /mnt/nfs-backup/odoo/
```

Test the cleanup script:
```bash
sudo /usr/local/bin/cleanup-old-backups.sh
```

### 8. Install Cron Jobs

```bash
# Copy crontab file to Ubuntu VM
scp odoo-backup.cron user@ubuntu-vm:~

# On Ubuntu VM, install crontab
sudo crontab -u root odoo-backup.cron

# Verify crontab is installed
sudo crontab -l
```

Or manually add to root's crontab:
```bash
sudo crontab -e
```

Add these lines:
```
# Run Odoo backup daily at 2:00 AM
0 2 * * * /usr/local/bin/odoo-backup.sh >> /var/log/odoo-backup.log 2>&1

# Run cleanup of old backups daily at 3:00 AM
0 3 * * * /usr/local/bin/cleanup-old-backups.sh >> /var/log/odoo-backup.log 2>&1
```

## Configuration Options

### Backup Configuration (`/etc/odoo/backup.conf`)

| Variable | Description | Default |
|----------|-------------|---------|
| `ODOO_DB` | Odoo database name | `odoo` |
| `ODOO_USER` | Odoo system user | `odoo` |
| `BACKUP_DIR` | NFS backup directory | `/mnt/nfs-backup/odoo` |
| `FILESTORE_PATH` | Path to Odoo filestore | `/var/lib/odoo/.local/share/Odoo/filestore/odoo` |
| `RETENTION_DAYS` | Days to keep backups | `7` |
| `EMAIL_TO` | Email for notifications | `admin@example.com` |
| `EMAIL_FROM` | From address for emails | `odoo-backup@hostname` |
| `SMTP_SERVER` | SMTP server address | `localhost` |
| `LOG_FILE` | Log file path | `/var/log/odoo-backup.log` |

### Cron Schedule

The default schedule runs:
- **Backup**: Daily at 2:00 AM
- **Cleanup**: Daily at 3:00 AM (after backup)

To change the schedule, edit the crontab:
```bash
sudo crontab -e
```

Cron format: `minute hour day month weekday command`

Examples:
- `0 2 * * *` - Daily at 2:00 AM
- `0 2 * * 0` - Weekly on Sunday at 2:00 AM
- `0 2 1 * *` - Monthly on the 1st at 2:00 AM
- `0 */6 * * *` - Every 6 hours

## Backup Structure

Backups are organized in timestamped directories:

```
/mnt/nfs-backup/odoo/
├── odoo_backup_20250101_020000/
│   ├── odoo.sql.gz              # Compressed database dump
│   ├── filestore.tar.gz         # Compressed filestore
│   └── backup_info.txt          # Backup metadata
├── odoo_backup_20250102_020000/
│   ├── odoo.sql.gz
│   ├── filestore.tar.gz
│   └── backup_info.txt
└── ...
```

## Restoring from Backup

### Restore Database

```bash
# Extract and restore database
cd /mnt/nfs-backup/odoo/odoo_backup_YYYYMMDD_HHMMSS
gunzip -c odoo.sql.gz | sudo -u postgres psql odoo
```

Or create a new database:
```bash
# Create new database
sudo -u postgres createdb odoo_restored

# Restore to new database
gunzip -c odoo.sql.gz | sudo -u postgres psql odoo_restored
```

### Restore Filestore

```bash
# Stop Odoo service
sudo systemctl stop odoo

# Backup current filestore (optional)
sudo mv /var/lib/odoo/.local/share/Odoo/filestore/odoo \
        /var/lib/odoo/.local/share/Odoo/filestore/odoo.old

# Extract filestore backup
cd /mnt/nfs-backup/odoo/odoo_backup_YYYYMMDD_HHMMSS
sudo tar -xzf filestore.tar.gz -C /var/lib/odoo/.local/share/Odoo/filestore/

# Fix permissions
sudo chown -R odoo:odoo /var/lib/odoo/.local/share/Odoo/filestore/odoo

# Start Odoo service
sudo systemctl start odoo
```

## Monitoring and Maintenance

### Check Backup Status

```bash
# View recent backups
ls -lht /mnt/nfs-backup/odoo/ | head -10

# Check backup sizes
du -sh /mnt/nfs-backup/odoo/odoo_backup_*

# Total backup storage used
du -sh /mnt/nfs-backup/odoo/
```

### View Logs

```bash
# View entire log
cat /var/log/odoo-backup.log

# View recent log entries
tail -n 50 /var/log/odoo-backup.log

# Follow log in real-time
tail -f /var/log/odoo-backup.log

# Search for errors
grep ERROR /var/log/odoo-backup.log
```

### Log Rotation

Setup log rotation to prevent log file from growing too large:

```bash
sudo nano /etc/logrotate.d/odoo-backup
```

Add:
```
/var/log/odoo-backup.log {
    weekly
    rotate 12
    compress
    delaycompress
    missingok
    notifempty
    create 644 root root
}
```

Test log rotation:
```bash
sudo logrotate -f /etc/logrotate.d/odoo-backup
```

### Monitor NFS Mount

```bash
# Check if NFS is mounted
mountpoint /mnt/nfs-backup/odoo

# View mount details
mount | grep nfs

# Check NFS statistics
nfsstat -m
```

## Troubleshooting

### Backup Script Fails

**Check logs:**
```bash
tail -n 100 /var/log/odoo-backup.log
```

**Common issues:**
- NFS mount not available
- Insufficient disk space
- PostgreSQL connection issues
- Permission problems

**Test manually:**
```bash
sudo /usr/local/bin/odoo-backup.sh
```

### Email Notifications Not Received

**Test email system:**
```bash
echo "Test" | mail -s "Test Subject" admin@example.com
```

**Check mail logs:**
```bash
sudo tail -f /var/log/mail.log
```

**Verify SMTP configuration:**
```bash
sudo postconf | grep relay
```

### NFS Mount Issues

**Check mount status:**
```bash
df -h | grep nfs
mountpoint /mnt/nfs-backup/odoo
```

**Remount if needed:**
```bash
sudo umount /mnt/nfs-backup/odoo
sudo mount -a
```

**Check TrueNAS NFS service:**
- Verify NFS service is running
- Check export configuration
- Review TrueNAS logs

### Disk Space Issues

**Check available space:**
```bash
df -h /mnt/nfs-backup/odoo
```

**Reduce retention period:**
Edit `/etc/odoo/backup.conf` and decrease `RETENTION_DAYS`

**Manual cleanup:**
```bash
sudo /usr/local/bin/cleanup-old-backups.sh
```

## Security Considerations

1. **Protect configuration file:**
   ```bash
   sudo chmod 600 /etc/odoo/backup.conf
   ```

2. **Secure NFS traffic:**
   - Use dedicated VLAN for backup traffic
   - Restrict NFS access by IP address
   - Consider NFSv4 with Kerberos

3. **Encrypt backups:**
   - Consider encrypting database dumps
   - Use encrypted NFS or VPN tunnel

4. **Monitor access:**
   - Review backup logs regularly
   - Set up alerts for failures
   - Monitor TrueNAS access logs

5. **Test restores:**
   - Regularly test backup restoration
   - Verify backup integrity
   - Document restore procedures

## Performance Tuning

### For Large Databases

Adjust PostgreSQL dump options in `odoo-backup.sh`:
```bash
pg_dump -Fc "$ODOO_DB" | gzip > ...  # Use custom format
pg_dump -j 4 "$ODOO_DB" | gzip > ... # Parallel dump (4 jobs)
```

### For Large Filestores

Use parallel compression:
```bash
tar -cf - filestore | pigz > filestore.tar.gz  # Install pigz first
```

### NFS Performance

Adjust mount options in `/etc/fstab`:
```
192.168.1.50:/mnt/tank/odoo-backups  /mnt/nfs-backup/odoo  nfs  rw,hard,intr,rsize=32768,wsize=32768,_netdev,nofail  0  0
```

## Support and Contributions

For issues or improvements:
1. Check the troubleshooting section
2. Review log files
3. Verify configuration settings
4. Test components individually

## License

This backup solution is provided as-is for use with Odoo installations.

## Changelog

### Version 1.0
- Initial release
- Database and filestore backup
- Email notifications on failure
- Automatic cleanup of old backups
- NFS storage support
- Comprehensive documentation
