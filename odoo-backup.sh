#!/bin/bash

set -euo pipefail

CONFIG_FILE="${CONFIG_FILE:-/etc/odoo-backup/backup.conf}"

if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

ODOO_DB="${ODOO_DB:-odoo}"
ODOO_USER="${ODOO_USER:-odoo}"
BACKUP_DIR="${BACKUP_DIR:-/mnt/odoo-backup}"
FILESTORE_PATH="${FILESTORE_PATH:-/var/lib/odoo/.local/share/Odoo/filestore/$ODOO_DB}"
EMAIL_TO="${EMAIL_TO:-bryson.black@climbdev.com}"
EMAIL_FROM="${EMAIL_FROM:-odoo-backup@$(hostname)}"
SMTP_SERVER="${SMTP_SERVER:-localhost}"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="odoo_backup_${DATE}"
LOG_FILE="${LOG_FILE:-/var/log/odoo-backup.log}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

send_failure_notification() {
    local error_msg="$1"
    local subject="Odoo Backup Failed - $(hostname) - $(date '+%Y-%m-%d %H:%M:%S')"
    
    local message="Odoo Backup Failure Report
===========================

Host: $(hostname)
Date: $(date '+%Y-%m-%d %H:%M:%S')
Database: $ODOO_DB
Backup Directory: $BACKUP_DIR

Error Details:
--------------
$error_msg

Please investigate immediately.

Log file: $LOG_FILE"
    
    /usr/local/bin/send-notification.sh "$subject" "$message" 2>&1 | tee -a "$LOG_FILE" || true
}

cleanup_on_error() {
    local exit_code=$?
    local error_msg="Backup script failed with exit code $exit_code"
    
    if [ -n "${BASH_COMMAND:-}" ]; then
        error_msg="$error_msg
Failed command: $BASH_COMMAND"
    fi
    
    if [ -f "$LOG_FILE" ]; then
        error_msg="$error_msg

Last 20 log lines:
$(tail -n 20 "$LOG_FILE")"
    fi
    
    log "ERROR: $error_msg"
    send_failure_notification "$error_msg"
    
    if [ -d "$BACKUP_DIR/$BACKUP_NAME" ]; then
        log "Cleaning up incomplete backup: $BACKUP_DIR/$BACKUP_NAME"
        rm -rf "$BACKUP_DIR/$BACKUP_NAME"
    fi
    
    exit $exit_code
}

trap cleanup_on_error ERR

log "Starting Odoo backup process"

if [ ! -d "$BACKUP_DIR" ]; then
    log "ERROR: Backup directory does not exist: $BACKUP_DIR"
    exit 1
fi

if ! mountpoint -q "$BACKUP_DIR"; then
    log "WARNING: $BACKUP_DIR is not a mount point. Ensure NFS is mounted."
fi

mkdir -p "$BACKUP_DIR/$BACKUP_NAME"
log "Created backup directory: $BACKUP_DIR/$BACKUP_NAME"

log "Backing up PostgreSQL database: $ODOO_DB"
sudo -u postgres pg_dump "$ODOO_DB" | gzip > "$BACKUP_DIR/$BACKUP_NAME/${ODOO_DB}.sql.gz"
log "Database backup completed: ${ODOO_DB}.sql.gz"

if [ -d "$FILESTORE_PATH" ]; then
    log "Backing up filestore: $FILESTORE_PATH"
    tar -czf "$BACKUP_DIR/$BACKUP_NAME/filestore.tar.gz" -C "$(dirname "$FILESTORE_PATH")" "$(basename "$FILESTORE_PATH")"
    log "Filestore backup completed: filestore.tar.gz"
else
    log "WARNING: Filestore path does not exist: $FILESTORE_PATH"
fi

cat > "$BACKUP_DIR/$BACKUP_NAME/backup_info.txt" <<EOF
Backup Information
==================
Date: $(date '+%Y-%m-%d %H:%M:%S')
Host: $(hostname)
Database: $ODOO_DB
Odoo User: $ODOO_USER
Filestore Path: $FILESTORE_PATH
Backup Location: $BACKUP_DIR/$BACKUP_NAME
EOF

log "Backup completed successfully: $BACKUP_DIR/$BACKUP_NAME"

DB_SIZE=$(du -sh "$BACKUP_DIR/$BACKUP_NAME/${ODOO_DB}.sql.gz" | cut -f1)
if [ -f "$BACKUP_DIR/$BACKUP_NAME/filestore.tar.gz" ]; then
    FS_SIZE=$(du -sh "$BACKUP_DIR/$BACKUP_NAME/filestore.tar.gz" | cut -f1)
    log "Backup sizes - Database: $DB_SIZE, Filestore: $FS_SIZE"
else
    log "Backup sizes - Database: $DB_SIZE"
fi

TOTAL_SIZE=$(du -sh "$BACKUP_DIR/$BACKUP_NAME" | cut -f1)
log "Total backup size: $TOTAL_SIZE"

log "Backup process finished successfully"
exit 0
