#!/bin/bash
# Adaptive Router Configuration Script
# Works with ANY main network (DHCP-based auto-detection)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Load environment variables
if [ -f "$SCRIPT_DIR/.env" ]; then
    source "$SCRIPT_DIR/.env"
else
    echo "Error: .env file not found!"
    exit 1
fi

echo "=========================================="
echo "GL.iNet AXT1800 Adaptive Configuration"
echo "=========================================="
echo ""
echo "This configuration works with ANY network!"
echo ""
echo "Main Network (Bridge Mode):"
echo "  - Connects to: ANY subnet (DHCP auto-detect)"
echo "  - Example: 192.168.33.0/24 (test)"
echo "  - Example: 192.168.1.0/24 (production)"
echo "  - Example: 10.0.0.0/24 (also works!)"
echo "  - Failsafe IP: $FAILSAFE_IP (always accessible)"
echo ""
echo "Guest Network (Isolated):"
echo "  - Fixed subnet: $GUEST_SUBNET"
echo "  - Gateway IP: $GUEST_IP"
echo "  - Blocked from ALL private IPs"
echo "  - Internet access only"
echo ""
echo "WiFi Settings from .env:"
echo "  Main SSID: $MAIN_SSID"
echo "  Guest SSID: $GUEST_SSID"
echo ""
echo "Press Enter to continue or Ctrl+C to cancel..."
read

# Create remote configuration script
cat > /tmp/remote-config.sh << 'REMOTESCRIPT'
#!/bin/sh

# Phase 1: Backup
echo "Phase 1: Creating backup..."
BACKUP_DIR="/tmp/config_backup_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
cp /etc/config/network "$BACKUP_DIR/"
cp /etc/config/wireless "$BACKUP_DIR/"
cp /etc/config/firewall "$BACKUP_DIR/"
cp /etc/config/dhcp "$BACKUP_DIR/"
echo "Backup created: $BACKUP_DIR"
echo "$BACKUP_DIR" > /tmp/backup_location.txt

# Phase 2: Network Configuration (Bridge Mode + DHCP Client)
echo ""
echo "Phase 2: Configuring network (bridge mode with DHCP)..."

# Change br-lan from static to DHCP client
uci set network.lan.proto='dhcp'
uci set network.lan.hostname='GL-AXT1800'
uci delete network.lan.ipaddr
uci delete network.lan.netmask

# Add static failsafe IP as backup
uci set network.lan_failsafe=interface
uci set network.lan_failsafe.proto='static'
uci set network.lan_failsafe.device='br-lan'
uci set network.lan_failsafe.ipaddr='FAILSAFE_IP_PLACEHOLDER'
uci set network.lan_failsafe.netmask='255.255.255.0'

# Configure guest network interface
uci set network.guest.ipaddr='GUEST_IP_PLACEHOLDER'
uci set network.guest.netmask='255.255.255.0'
uci set network.guest.disabled='0'

echo "Network configuration prepared"

# Phase 3: Wireless Configuration
echo ""
echo "Phase 3: Configuring wireless..."

# Update main WiFi SSIDs and passwords
uci set wireless.default_radio0.ssid='MAIN_SSID_PLACEHOLDER'
uci set wireless.default_radio0.key='MAIN_PASSWORD_PLACEHOLDER'
uci set wireless.default_radio1.ssid='MAIN_SSID_PLACEHOLDER'
uci set wireless.default_radio1.key='MAIN_PASSWORD_PLACEHOLDER'

# Enable and update guest WiFi
uci set wireless.guest5g.ssid='GUEST_SSID_PLACEHOLDER'
uci set wireless.guest5g.key='GUEST_PASSWORD_PLACEHOLDER'
uci set wireless.guest5g.disabled='0'
uci set wireless.guest2g.ssid='GUEST_SSID_PLACEHOLDER'
uci set wireless.guest2g.key='GUEST_PASSWORD_PLACEHOLDER'
uci set wireless.guest2g.disabled='0'

echo "Wireless configuration prepared"

# Phase 4: Firewall Configuration
echo ""
echo "Phase 4: Configuring firewall (guest isolation via masquerade)..."

# Find and delete existing guest→wan forwarding rule (if exists)
# We'll use masquerading instead
GUEST_FWD_IDX=$(uci show firewall | grep "forwarding\[.*\].src='guest'" | grep "dest='wan'" | cut -d. -f2 | cut -d= -f1 | head -1)
if [ -n "$GUEST_FWD_IDX" ]; then
    uci delete firewall.$GUEST_FWD_IDX
fi

# Configure guest zone with masquerading
# This allows internet access but blocks LAN access (no forwarding rule)
uci set firewall.guest.masq='1'
uci set firewall.guest.input='REJECT'
uci set firewall.guest.output='ACCEPT'
uci set firewall.guest.forward='REJECT'

echo "Firewall configuration prepared"
echo "  - Guest zone: NAT enabled (masq)"
echo "  - Guest→LAN: Blocked (no forwarding rule)"
echo "  - Guest→Internet: Allowed (via NAT through bridge)"

# Phase 5: DHCP Configuration
echo ""
echo "Phase 5: Configuring DHCP..."

# Disable DHCP server on LAN (will use main network's DHCP)
uci set dhcp.lan.ignore='1'

# Guest DHCP is already configured, just ensure it's enabled
uci set dhcp.guest.ignore='0'

echo "DHCP configuration prepared"

# Show what will be changed
echo ""
echo "=========================================="
echo "Configuration Changes Summary"
echo "=========================================="
echo ""
uci changes

echo ""
echo "Ready to commit? (yes/no)"
read answer

if [ "$answer" != "yes" ]; then
    echo "Aborted. No changes made."
    exit 1
fi

# Commit all changes
echo ""
echo "Committing changes..."
uci commit

# Test network first (don't restart services yet)
echo ""
echo "Testing DHCP on eth1..."
timeout 10 udhcpc -i eth1 -n -q -t 3
DHCP_RESULT=$?

if [ $DHCP_RESULT -ne 0 ]; then
    echo ""
    echo "WARNING: DHCP test failed!"
    echo "This may mean no network is connected or DHCP is unavailable."
    echo "You can still proceed, but you may lose access."
    echo ""
    echo "Proceed anyway? (yes/no)"
    read proceed
    if [ "$proceed" != "yes" ]; then
        echo "Aborting. Changes were committed but services not restarted."
        echo "To rollback: uci revert network; uci revert wireless; uci revert firewall; uci revert dhcp"
        exit 1
    fi
fi

# Restart services
echo ""
echo "Restarting network services..."
/etc/init.d/network restart

echo "Waiting for network to stabilize (10 seconds)..."
sleep 10

# Check if we got an IP
NEW_IP=$(ip -4 addr show br-lan | grep inet | grep -v FAILSAFE_IP_PLACEHOLDER | awk '{print $2}' | cut -d/ -f1)
if [ -n "$NEW_IP" ]; then
    echo ""
    echo "SUCCESS! Router got new IP via DHCP: $NEW_IP"
    echo "You can access router at: $NEW_IP"
    echo "Failsafe IP also available: FAILSAFE_IP_PLACEHOLDER"
else
    echo ""
    echo "WARNING: No DHCP IP detected yet. Using failsafe IP: FAILSAFE_IP_PLACEHOLDER"
fi

echo ""
echo "Restarting firewall..."
/etc/init.d/firewall restart

echo ""
echo "Reloading wireless..."
wifi reload

echo ""
echo "=========================================="
echo "Configuration Applied Successfully!"
echo "=========================================="
echo ""
echo "Next Steps:"
echo "1. Connect main network cable to eth1"
echo "2. Test connection from main network"
echo "3. Test WiFi with new credentials"
echo "4. Run verification script"
echo ""
echo "To find router's IP:"
echo "  - Check main router DHCP leases"
echo "  - Connect to WiFi and check gateway"
echo "  - Failsafe: FAILSAFE_IP_PLACEHOLDER"
echo "  - Guest network: GUEST_IP_PLACEHOLDER"
echo ""
echo "Backup location: $BACKUP_DIR"
echo ""

REMOTESCRIPT

# Replace placeholders with actual values from .env
sed -i "s/MAIN_SSID_PLACEHOLDER/$MAIN_SSID/g" /tmp/remote-config.sh
sed -i "s/MAIN_PASSWORD_PLACEHOLDER/$MAIN_PASSWORD/g" /tmp/remote-config.sh
sed -i "s/GUEST_SSID_PLACEHOLDER/$GUEST_SSID/g" /tmp/remote-config.sh
sed -i "s/GUEST_PASSWORD_PLACEHOLDER/$GUEST_PASSWORD/g" /tmp/remote-config.sh
sed -i "s/FAILSAFE_IP_PLACEHOLDER/$FAILSAFE_IP/g" /tmp/remote-config.sh
sed -i "s/GUEST_IP_PLACEHOLDER/$GUEST_IP/g" /tmp/remote-config.sh

# Transfer script to router
echo "Transferring configuration script to router..."
scp /tmp/remote-config.sh root@${ROUTER_IP}:/tmp/

echo ""
echo "Connecting to router to execute configuration..."
echo ""

# Execute on router using expect
expect << EOF
set timeout 300
spawn ssh -o StrictHostKeyChecking=no root@${ROUTER_IP}
expect "password:"
send "${ROUTER_PASS}\r"
expect "# " {
    send "chmod +x /tmp/remote-config.sh\r"
}
expect "# " {
    send "/tmp/remote-config.sh\r"
}
interact
EOF
