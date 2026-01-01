#!/bin/bash

set -euo pipefail

CONFIG_FILE="${CONFIG_FILE:-/etc/odoo-backup/backup.conf}"

if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

BACKUP_DIR="${BACKUP_DIR:-/mnt/odoo-backup}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
LOG_FILE="${LOG_FILE:-/var/log/odoo-backup.log}"
EMAIL_TO="${EMAIL_TO:-bryson.black@climbdev.com}"
EMAIL_FROM="${EMAIL_FROM:-odoo-backup@$(hostname)}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

send_failure_notification() {
    local error_msg="$1"
    local subject="Odoo Backup Cleanup Failed - $(hostname) - $(date '+%Y-%m-%d %H:%M:%S')"
    
    local message="Odoo Backup Cleanup Failure Report
===================================

Host: $(hostname)
Date: $(date '+%Y-%m-%d %H:%M:%S')
Backup Directory: $BACKUP_DIR
Retention Days: $RETENTION_DAYS

Error Details:
--------------
$error_msg

Please investigate immediately.

Log file: $LOG_FILE"
    
    /usr/local/bin/send-notification.sh "$subject" "$message" 2>&1 | tee -a "$LOG_FILE" || true
}

cleanup_on_error() {
    local exit_code=$?
    local error_msg="Cleanup script failed with exit code $exit_code"
    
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
    
    exit $exit_code
}

trap cleanup_on_error ERR

log "Starting backup cleanup process"
log "Retention policy: Delete backups older than $RETENTION_DAYS days"

if [ ! -d "$BACKUP_DIR" ]; then
    log "ERROR: Backup directory does not exist: $BACKUP_DIR"
    exit 1
fi

BACKUP_COUNT_BEFORE=$(find "$BACKUP_DIR" -maxdepth 1 -type d -name "odoo_backup_*" | wc -l)
log "Current backup count: $BACKUP_COUNT_BEFORE"

if [ "$BACKUP_COUNT_BEFORE" -eq 0 ]; then
    log "No backups found in $BACKUP_DIR"
    exit 0
fi

DELETED_COUNT=0
DELETED_SIZE=0

while IFS= read -r backup_dir; do
    if [ -n "$backup_dir" ]; then
        backup_name=$(basename "$backup_dir")
        backup_size=$(du -sb "$backup_dir" | cut -f1)
        
        log "Deleting old backup: $backup_name ($(numfmt --to=iec-i --suffix=B $backup_size))"
        rm -rf "$backup_dir"
        
        DELETED_COUNT=$((DELETED_COUNT + 1))
        DELETED_SIZE=$((DELETED_SIZE + backup_size))
    fi
done < <(find "$BACKUP_DIR" -maxdepth 1 -type d -name "odoo_backup_*" -mtime +$RETENTION_DAYS)

BACKUP_COUNT_AFTER=$(find "$BACKUP_DIR" -maxdepth 1 -type d -name "odoo_backup_*" | wc -l)

if [ "$DELETED_COUNT" -gt 0 ]; then
    DELETED_SIZE_HUMAN=$(numfmt --to=iec-i --suffix=B $DELETED_SIZE)
    log "Cleanup completed: Deleted $DELETED_COUNT backup(s), freed $DELETED_SIZE_HUMAN"
else
    log "Cleanup completed: No backups older than $RETENTION_DAYS days found"
fi

log "Remaining backups: $BACKUP_COUNT_AFTER"

TOTAL_BACKUP_SIZE=$(du -sh "$BACKUP_DIR" 2>/dev/null | cut -f1 || echo "0")
log "Total backup storage used: $TOTAL_BACKUP_SIZE"

log "Backup cleanup process finished successfully"
exit 0
