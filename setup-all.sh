#!/bin/sh
# Master setup script for GL.iNet AX1800
# Run this script on the router to apply all configurations

set -e  # Exit on error

echo "=========================================="
echo "GL.iNet AX1800 Configuration Script"
echo "=========================================="
echo ""
echo "This will configure:"
echo "  - Main network: Bridged mode (no NAT)"
echo "  - Guest network: Isolated with NAT"
echo "  - WiFi: Main + Guest on 2.4GHz and 5GHz"
echo ""
echo "IMPORTANT: Make sure you have edited"
echo "02-wireless-config.sh with your WiFi"
echo "names and passwords!"
echo ""
echo "Press Ctrl+C to cancel, or Enter to continue..."
read dummy

# Check if we're on the router
if [ ! -f /etc/openwrt_release ]; then
    echo "ERROR: This script must be run on the router!"
    exit 1
fi

# Create backup
echo ""
echo "Step 1: Creating backup..."
BACKUP_DIR="/tmp/config_backup_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
cp /etc/config/network "$BACKUP_DIR/" 2>/dev/null || true
cp /etc/config/wireless "$BACKUP_DIR/" 2>/dev/null || true
cp /etc/config/firewall "$BACKUP_DIR/" 2>/dev/null || true
cp /etc/config/dhcp "$BACKUP_DIR/" 2>/dev/null || true
echo "Backup created: $BACKUP_DIR"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Apply configurations
echo ""
echo "Step 2: Applying network configuration..."
sh "$SCRIPT_DIR/01-network-config.sh"

echo ""
echo "Step 3: Applying wireless configuration..."
sh "$SCRIPT_DIR/02-wireless-config.sh"

echo ""
echo "Step 4: Applying firewall configuration..."
sh "$SCRIPT_DIR/03-firewall-config.sh"

echo ""
echo "Step 5: Applying DHCP configuration..."
sh "$SCRIPT_DIR/04-dhcp-config.sh"

# Commit changes
echo ""
echo "Step 6: Committing changes..."
uci commit

# Show what will happen
echo ""
echo "=========================================="
echo "Configuration applied successfully!"
echo "=========================================="
echo ""
echo "IMPORTANT NOTES:"
echo ""
echo "1. Connect the WAN port to your main network NOW"
echo "   (before rebooting)"
echo ""
echo "2. After reboot, the router will get a NEW IP"
echo "   from your main network's DHCP server"
echo ""
echo "3. To reconnect:"
echo "   - Check your main router's DHCP leases"
echo "   - Look for hostname: GL-AX1800"
echo "   - Or scan network: nmap -sn 192.168.x.0/24"
echo "   - Or connect to Main WiFi and check gateway"
echo ""
echo "4. Restore backup if needed:"
echo "   cp $BACKUP_DIR/* /etc/config/"
echo "   reboot"
echo ""
echo "=========================================="
echo ""
echo "Ready to reboot? (yes/no)"
read answer

if [ "$answer" = "yes" ]; then
    echo ""
    echo "Rebooting in 5 seconds... (Ctrl+C to cancel)"
    sleep 5
    reboot
else
    echo ""
    echo "Reboot cancelled. To reboot later, run: reboot"
    echo ""
    echo "To review config:"
    echo "  cat /etc/config/network"
    echo "  cat /etc/config/wireless"
    echo "  cat /etc/config/firewall"
    echo "  cat /etc/config/dhcp"
fi
