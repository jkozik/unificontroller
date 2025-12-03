#!/bin/bash
# UniFi Controller Backup Script
# Creates a timestamped tar archive of UniFi configuration and data
# and transfers it to Synology NAS
# Note: Requires sudo to access files owned by Docker container

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

# Load NAS configuration from .env file
if [ -f ".env" ]; then
    source .env
else
    echo "Error: .env file not found!"
    exit 1
fi

# Use server's backup directory
BACKUP_DIR="/backup"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/unifi_backup_${TIMESTAMP}.tar.gz"

echo "Starting UniFi backup..."
echo "Backup file: $BACKUP_FILE"

# Create tar archive using sudo (needed for root-owned files in data/)
# Includes: docker-compose.yml, .env, and entire data directory
sudo tar -czf "$BACKUP_FILE" \
    docker-compose.yml \
    .env \
    data/

if [ $? -ne 0 ]; then
    echo "Error: Backup creation failed!"
    exit 1
fi

# Change ownership of backup file to current user
sudo chown $USER:$USER "$BACKUP_FILE"
echo "Backup created successfully!"
echo "File: $BACKUP_FILE"
ls -lh "$BACKUP_FILE"

# Transfer to Synology NAS
echo ""
echo "Transferring backup to Synology NAS at $NAS_HOST..."
ncftpput -u "$NAS_USER" -p "$NAS_PASSWORD" "$NAS_HOST" "$NAS_PATH" "$BACKUP_FILE"

if [ $? -eq 0 ]; then
    echo "Backup transferred successfully to $NAS_HOST:$NAS_PATH/$(basename $BACKUP_FILE)"
    echo "Backup complete!"
else
    echo "Error: Transfer to NAS failed!"
    echo "Backup file remains at: $BACKUP_FILE"
    exit 1
fi
