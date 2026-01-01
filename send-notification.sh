#!/bin/bash

set -euo pipefail

CONFIG_FILE="${CONFIG_FILE:-/etc/odoo-backup/backup.conf}"

if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

NOTIFICATION_METHOD="${NOTIFICATION_METHOD:-email}"
SLACK_WEBHOOK_URL="${SLACK_WEBHOOK_URL:-}"
DISCORD_WEBHOOK_URL="${DISCORD_WEBHOOK_URL:-}"
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"
EMAIL_TO="${EMAIL_TO:-admin@example.com}"
EMAIL_FROM="${EMAIL_FROM:-odoo-backup@$(hostname)}"

SUBJECT="$1"
MESSAGE="$2"

send_email() {
    cat <<EOF | sendmail -f "$EMAIL_FROM" -t
To: $EMAIL_TO
From: $EMAIL_FROM
Subject: $SUBJECT
Content-Type: text/plain; charset=UTF-8

$MESSAGE
EOF
    echo "Email notification sent to $EMAIL_TO"
}

send_slack() {
    if [ -z "$SLACK_WEBHOOK_URL" ]; then
        echo "ERROR: SLACK_WEBHOOK_URL not configured"
        return 1
    fi
    
    local color="danger"
    if [[ "$SUBJECT" == *"Success"* ]]; then
        color="good"
    fi
    
    local payload=$(cat <<EOF
{
    "attachments": [
        {
            "color": "$color",
            "title": "$SUBJECT",
            "text": "$MESSAGE",
            "footer": "Odoo Backup System",
            "ts": $(date +%s)
        }
    ]
}
EOF
)
    
    curl -X POST -H 'Content-type: application/json' \
        --data "$payload" \
        "$SLACK_WEBHOOK_URL" \
        -s -o /dev/null
    
    echo "Slack notification sent"
}

send_discord() {
    if [ -z "$DISCORD_WEBHOOK_URL" ]; then
        echo "ERROR: DISCORD_WEBHOOK_URL not configured"
        return 1
    fi
    
    local color="15158332"
    if [[ "$SUBJECT" == *"Success"* ]]; then
        color="3066993"
    fi
    
    local payload=$(cat <<EOF
{
    "embeds": [
        {
            "title": "$SUBJECT",
            "description": "$MESSAGE",
            "color": $color,
            "footer": {
                "text": "Odoo Backup System"
            },
            "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%S.000Z)"
        }
    ]
}
EOF
)
    
    curl -X POST -H 'Content-type: application/json' \
        --data "$payload" \
        "$DISCORD_WEBHOOK_URL" \
        -s -o /dev/null
    
    echo "Discord notification sent"
}

send_telegram() {
    if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$TELEGRAM_CHAT_ID" ]; then
        echo "ERROR: TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID not configured"
        return 1
    fi
    
    local text="*${SUBJECT}*\n\n${MESSAGE}"
    
    curl -X POST \
        "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
        -d "chat_id=${TELEGRAM_CHAT_ID}" \
        -d "text=${text}" \
        -d "parse_mode=Markdown" \
        -s -o /dev/null
    
    echo "Telegram notification sent"
}

send_ntfy() {
    local ntfy_topic="${NTFY_TOPIC:-odoo-backup}"
    local ntfy_server="${NTFY_SERVER:-https://ntfy.sh}"
    
    local priority="high"
    if [[ "$SUBJECT" == *"Success"* ]]; then
        priority="default"
    fi
    
    curl -X POST "${ntfy_server}/${ntfy_topic}" \
        -H "Title: $SUBJECT" \
        -H "Priority: $priority" \
        -H "Tags: backup,odoo" \
        -d "$MESSAGE" \
        -s -o /dev/null
    
    echo "ntfy notification sent to ${ntfy_server}/${ntfy_topic}"
}

case "$NOTIFICATION_METHOD" in
    email)
        send_email
        ;;
    slack)
        send_slack
        ;;
    discord)
        send_discord
        ;;
    telegram)
        send_telegram
        ;;
    ntfy)
        send_ntfy
        ;;
    all)
        send_email 2>/dev/null || true
        send_slack 2>/dev/null || true
        send_discord 2>/dev/null || true
        send_telegram 2>/dev/null || true
        send_ntfy 2>/dev/null || true
        ;;
    *)
        echo "ERROR: Unknown notification method: $NOTIFICATION_METHOD"
        echo "Valid options: email, slack, discord, telegram, ntfy, all"
        exit 1
        ;;
esac

exit 0
