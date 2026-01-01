# Notification Setup Guide

The backup scripts support multiple notification methods for failure alerts. Choose the method that works best for your workflow.

## Supported Notification Methods

- **Email** - Traditional email notifications (requires SMTP setup)
- **Slack** - Send messages to Slack channels (recommended)
- **Discord** - Send messages to Discord channels
- **Telegram** - Send messages via Telegram bot
- **ntfy** - Simple push notifications to mobile/desktop
- **All** - Send to all configured methods

## Quick Setup

### 1. Install the Notification Script

```bash
sudo cp send-notification.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/send-notification.sh
```

### 2. Configure Your Preferred Method

Edit `/etc/odoo-backup/backup.conf` and set `NOTIFICATION_METHOD` to your choice.

---

## Slack Setup (Recommended)

Slack is the easiest and most reliable option for backup notifications.

### Step 1: Create Slack Webhook

1. Go to your Slack workspace
2. Navigate to **Apps** → **Manage** → **Custom Integrations** → **Incoming Webhooks**
   - Or visit: https://api.slack.com/messaging/webhooks
3. Click **Add to Slack**
4. Choose a channel (e.g., `#alerts` or `#backups`)
5. Click **Add Incoming WebHooks integration**
6. Copy the **Webhook URL** (looks like: `https://hooks.slack.com/services/T00000000/B00000000/XXXXXXXXXXXXXXXXXXXX`)

### Step 2: Configure

Edit `/etc/odoo-backup/backup.conf`:

```bash
NOTIFICATION_METHOD="slack"
SLACK_WEBHOOK_URL="https://hooks.slack.com/services/YOUR/WEBHOOK/URL"
```

### Step 3: Test

```bash
sudo /usr/local/bin/send-notification.sh "Test Alert" "This is a test notification from Odoo backup system"
```

You should see a message in your Slack channel!

### Customization

The Slack messages include:
- Color-coded alerts (red for failures, green for success)
- Timestamp
- Full error details
- Hostname and database info

---

## Discord Setup

### Step 1: Create Discord Webhook

1. Open Discord and go to your server
2. Right-click the channel where you want notifications
3. Select **Edit Channel** → **Integrations** → **Webhooks**
4. Click **New Webhook**
5. Name it (e.g., "Odoo Backup")
6. Copy the **Webhook URL**

### Step 2: Configure

Edit `/etc/odoo-backup/backup.conf`:

```bash
NOTIFICATION_METHOD="discord"
DISCORD_WEBHOOK_URL="https://discord.com/api/webhooks/YOUR/WEBHOOK/URL"
```

### Step 3: Test

```bash
sudo /usr/local/bin/send-notification.sh "Test Alert" "This is a test notification"
```

---

## Telegram Setup

### Step 1: Create Telegram Bot

1. Open Telegram and search for `@BotFather`
2. Send `/newbot` command
3. Follow prompts to name your bot
4. Copy the **Bot Token** (looks like: `123456789:ABCdefGHIjklMNOpqrsTUVwxyz`)

### Step 2: Get Your Chat ID

1. Search for `@userinfobot` in Telegram
2. Send `/start` to the bot
3. Copy your **Chat ID** (numeric ID)

Or create a group:
1. Create a group and add your bot
2. Send a message to the group
3. Visit: `https://api.telegram.org/bot<YOUR_BOT_TOKEN>/getUpdates`
4. Find the `chat.id` in the JSON response

### Step 3: Configure

Edit `/etc/odoo-backup/backup.conf`:

```bash
NOTIFICATION_METHOD="telegram"
TELEGRAM_BOT_TOKEN="123456789:ABCdefGHIjklMNOpqrsTUVwxyz"
TELEGRAM_CHAT_ID="123456789"
```

### Step 4: Test

```bash
sudo /usr/local/bin/send-notification.sh "Test Alert" "This is a test notification"
```

---

## ntfy Setup (Simple Push Notifications)

ntfy is a simple pub-sub notification service. No account required!

### Option A: Use Public ntfy.sh (Easiest)

1. Install ntfy app on your phone:
   - iOS: https://apps.apple.com/app/ntfy/id1625396347
   - Android: https://play.google.com/store/apps/details?id=io.heckel.ntfy

2. Subscribe to a unique topic (e.g., `odoo-backup-yourname-12345`)

3. Configure:

```bash
NOTIFICATION_METHOD="ntfy"
NTFY_TOPIC="odoo-backup-yourname-12345"
NTFY_SERVER="https://ntfy.sh"
```

4. Test:

```bash
sudo /usr/local/bin/send-notification.sh "Test Alert" "This is a test notification"
```

### Option B: Self-Hosted ntfy Server

1. Install ntfy server: https://docs.ntfy.sh/install/
2. Configure your server URL:

```bash
NOTIFICATION_METHOD="ntfy"
NTFY_TOPIC="odoo-backup"
NTFY_SERVER="https://ntfy.yourdomain.com"
```

---

## Email Setup

If you prefer traditional email notifications, see the main README for Postfix/SMTP setup.

```bash
NOTIFICATION_METHOD="email"
EMAIL_TO="admin@example.com"
EMAIL_FROM="odoo-backup@odoo-server"
```

---

## Multiple Notification Methods

To send notifications to all configured methods:

```bash
NOTIFICATION_METHOD="all"
```

This will attempt to send via all methods that have credentials configured. Failed methods are silently ignored.

---

## Testing Notifications

### Manual Test

```bash
sudo /usr/local/bin/send-notification.sh "Test Subject" "Test message body"
```

### Test Backup Failure

Temporarily break the backup to test failure notifications:

```bash
# Make backup directory unwritable
sudo chmod 000 /mnt/odoo-backup

# Run backup (will fail and send notification)
sudo /usr/local/bin/odoo-backup.sh

# Restore permissions
sudo chmod 755 /mnt/odoo-backup
```

---

## Notification Message Format

### Failure Notifications Include:

- **Subject**: "Odoo Backup Failed - [hostname] - [timestamp]"
- **Host**: Server hostname
- **Date**: Failure timestamp
- **Database**: Database name
- **Backup Directory**: NFS mount path
- **Error Details**: Specific error message
- **Last 20 log lines**: Recent log entries for debugging

### Example Slack Message:

```
🔴 Odoo Backup Failed - odoo-prod - 2025-12-31 02:00:15

Host: odoo-prod
Date: 2025-12-31 02:00:15
Database: odoo
Backup Directory: /mnt/odoo-backup

Error Details:
--------------
Backup script failed with exit code 1
Failed command: pg_dump odoo

Please investigate immediately.

Log file: /var/log/odoo-backup.log
```

---

## Troubleshooting

### Slack: "Invalid webhook URL"

- Verify the webhook URL is correct
- Ensure no extra spaces in the URL
- Check that the webhook hasn't been deleted in Slack

### Discord: No message received

- Verify webhook URL is correct
- Check channel permissions
- Ensure webhook wasn't deleted

### Telegram: "Unauthorized"

- Verify bot token is correct
- Ensure bot hasn't been deleted
- Check that bot is added to the group (if using group chat)

### Telegram: "Chat not found"

- Verify chat ID is correct
- For groups, ensure chat ID is negative (e.g., `-123456789`)
- Send a message to the bot first to initialize the chat

### ntfy: No notification received

- Verify topic name matches exactly
- Check that you're subscribed to the correct topic
- Test by visiting: `https://ntfy.sh/your-topic-name`

### General: "Command not found"

Ensure the notification script is installed:
```bash
sudo cp send-notification.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/send-notification.sh
```

### Check Logs

```bash
tail -f /var/log/odoo-backup.log
```

---

## Security Considerations

### Webhook URLs

- **Keep webhook URLs secret** - they allow anyone to post to your channels
- Store in `/etc/odoo-backup/backup.conf` with restricted permissions:
  ```bash
  sudo chmod 600 /etc/odoo-backup/backup.conf
  ```

### Sensitive Information

- Backup failure messages may contain:
  - Server hostnames
  - Database names
  - File paths
  - Error messages
- Ensure notification channels are private
- Consider what information you want in notifications

### Public ntfy Topics

- If using ntfy.sh, anyone who knows your topic can subscribe
- Use a unique, hard-to-guess topic name
- Consider self-hosting ntfy for sensitive environments

---

## Comparison of Methods

| Method | Setup Difficulty | Reliability | Mobile App | Cost |
|--------|-----------------|-------------|------------|------|
| **Slack** | Easy | High | Yes | Free |
| **Discord** | Easy | High | Yes | Free |
| **Telegram** | Medium | High | Yes | Free |
| **ntfy** | Very Easy | Medium | Yes | Free |
| **Email** | Hard | Medium | N/A | Free* |

*Email requires SMTP server or relay service

### Recommendations:

- **Best for teams**: Slack or Discord
- **Best for personal use**: Telegram or ntfy
- **Most reliable**: Slack
- **Easiest setup**: ntfy (public server)
- **Most private**: Self-hosted ntfy or email

---

## Advanced: Custom Notification Script

You can modify `send-notification.sh` to add support for other services:

- PagerDuty
- Opsgenie
- Pushover
- Custom webhooks
- SMS services

Example structure:
```bash
send_custom() {
    local subject="$1"
    local message="$2"
    
    curl -X POST "https://api.example.com/notify" \
        -H "Authorization: Bearer $API_KEY" \
        -d "{\"subject\":\"$subject\",\"message\":\"$message\"}"
}
```

Add to the case statement in `send-notification.sh`.
