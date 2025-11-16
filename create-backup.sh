#!/bin/sh
# Create backup of router configuration

BACKUP_DIR="/tmp/config_backup_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"

echo "Creating backup in: $BACKUP_DIR"

cp /etc/config/network "$BACKUP_DIR/"
cp /etc/config/wireless "$BACKUP_DIR/"
cp /etc/config/firewall "$BACKUP_DIR/"
cp /etc/config/dhcp "$BACKUP_DIR/"

echo "$BACKUP_DIR" > /tmp/backup_location.txt

echo "Backup created successfully!"
echo ""
ls -lh "$BACKUP_DIR"
echo ""
echo "Backup location: $BACKUP_DIR"
