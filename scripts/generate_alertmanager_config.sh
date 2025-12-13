#!/bin/bash
################################################################################
# Generate alertmanager.yml from template with environment variables
#
# Purpose: Replace placeholders with actual values from .env
# Usage: ./scripts/generate_alertmanager_config.sh
################################################################################

set -e

# Load environment variables from .env file
if [ -f .env ]; then
    echo "Loading environment variables from .env file..."
    # Source the file to handle quotes properly
    set -a
    source .env
    set +a
fi

# Check required variables
if [ -z "$ALERT_EMAIL" ] || [ -z "$ALERT_SMTP_PASSWORD" ]; then
    echo "Error: ALERT_EMAIL and ALERT_SMTP_PASSWORD must be set"
    echo ""
    echo "Add these to your .env file:"
    echo "  ALERT_EMAIL=your-email@gmail.com"
    echo "  ALERT_SMTP_PASSWORD=your-gmail-app-password"
    exit 1
fi

SOURCE_FILE="monitoring/alertmanager/alertmanager.yml.example"
TARGET_FILE="monitoring/alertmanager/alertmanager.yml"

echo "Generating alertmanager.yml from template..."

# Replace placeholders with actual values
sed "s|your-email@gmail.com|${ALERT_EMAIL}|g" "$SOURCE_FILE" | \
sed "s|your-app-password-here|${ALERT_SMTP_PASSWORD}|g" > "$TARGET_FILE"

echo "✓ Generated $TARGET_FILE"
echo ""
echo "⚠️  Remember: alertmanager.yml is in .gitignore and should NOT be committed"
