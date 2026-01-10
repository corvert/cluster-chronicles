#!/bin/bash
# Script to configure Alertmanager credentials

echo "================================================"
echo "Alertmanager Credentials Configuration"
echo "================================================"
echo ""
echo "This script will create a Kubernetes Secret with your"
echo "email and Discord credentials for Alertmanager notifications."
echo ""

# Prompt for email
read -p "Enter your email address: " ALERT_EMAIL

# Prompt for Gmail App Password
echo ""
echo "Gmail App Password instructions:"
echo "1. Go to https://myaccount.google.com/apppasswords"
echo "2. Generate a new app password for 'Mail'"
echo "3. Copy the 16-character password"
echo ""
read -sp "Enter Gmail App Password: " ALERT_SMTP_PASSWORD
echo ""

# Prompt for Discord Webhook
echo ""
echo "Discord Webhook instructions:"
echo "1. Go to your Discord server settings"
echo "2. Navigate to Integrations → Webhooks"
echo "3. Create a new webhook and copy the URL"
echo ""
read -p "Enter Discord Webhook URL (or leave empty to skip): " DISCORD_WEBHOOK_URL
echo ""

# Set default if Discord webhook not provided
if [ -z "$DISCORD_WEBHOOK_URL" ]; then
    DISCORD_WEBHOOK_URL="https://discord.com/api/webhooks/disabled"
    echo "⚠️  Discord notifications disabled"
fi

# Create Kubernetes Secret
echo ""
echo "Creating Kubernetes Secret..."
kubectl create secret generic alertmanager-credentials \
    --from-literal=alert-email="$ALERT_EMAIL" \
    --from-literal=alert-smtp-password="$ALERT_SMTP_PASSWORD" \
    --from-literal=discord-webhook-url="$DISCORD_WEBHOOK_URL" \
    --namespace=monitoring \
    --dry-run=client -o yaml | kubectl apply -f -

if [ $? -eq 0 ]; then
    echo "✅ Secret created successfully!"
    echo ""
    echo "Now update the Alertmanager deployment to use the secret:"
    echo "  kubectl rollout restart deployment -n monitoring alertmanager"
else
    echo "❌ Failed to create secret"
    exit 1
fi

echo ""
echo "================================================"
echo "Configuration complete!"
echo "================================================"
