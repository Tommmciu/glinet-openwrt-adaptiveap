#!/bin/sh
# Verification script for GL.iNet AX1800 configuration
# Run this after setup and reboot to verify everything works

echo "=========================================="
echo "GL.iNet AX1800 Configuration Verification"
echo "=========================================="
echo ""

ERRORS=0

# Check network interfaces
echo "1. Checking network interfaces..."
if ip addr show br-lan > /dev/null 2>&1; then
    echo "   ✓ br-lan exists"
    BR_LAN_IP=$(ip -4 addr show br-lan | grep inet | awk '{print $2}')
    if [ -n "$BR_LAN_IP" ]; then
        echo "   ✓ br-lan has IP: $BR_LAN_IP"
    else
        echo "   ✗ br-lan has no IP address!"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo "   ✗ br-lan does not exist!"
    ERRORS=$((ERRORS + 1))
fi

if ip addr show br-guest > /dev/null 2>&1; then
    echo "   ✓ br-guest exists"
    BR_GUEST_IP=$(ip -4 addr show br-guest | grep inet | awk '{print $2}')
    if [ "$BR_GUEST_IP" = "192.168.9.1/24" ]; then
        echo "   ✓ br-guest has correct IP: $BR_GUEST_IP"
    else
        echo "   ✗ br-guest has wrong IP: $BR_GUEST_IP (expected 192.168.9.1/24)"
        ERRORS=$((ERRORS + 1))
    fi
else
    echo "   ✗ br-guest does not exist!"
    ERRORS=$((ERRORS + 1))
fi

# Check bridge members
echo ""
echo "2. Checking bridge members..."
if bridge link show | grep -q "master br-lan"; then
    echo "   ✓ br-lan has members:"
    bridge link show | grep "master br-lan" | awk '{print "     -", $2}' | sed 's/@.*//'
else
    echo "   ✗ br-lan has no members!"
    ERRORS=$((ERRORS + 1))
fi

# Check wireless
echo ""
echo "3. Checking wireless interfaces..."
WIFI_COUNT=$(iw dev | grep Interface | wc -l)
if [ "$WIFI_COUNT" -ge 4 ]; then
    echo "   ✓ Found $WIFI_COUNT WiFi interfaces (expected 4+)"
    iw dev | grep Interface | awk '{print "     -", $2}'
else
    echo "   ✗ Found only $WIFI_COUNT WiFi interfaces (expected 4)"
    ERRORS=$((ERRORS + 1))
fi

# Check if WiFi is up
if iw dev | grep -A 5 Interface | grep -q "type AP"; then
    echo "   ✓ WiFi radios in AP mode"
else
    echo "   ✗ WiFi radios not in AP mode!"
    ERRORS=$((ERRORS + 1))
fi

# Check firewall zones
echo ""
echo "4. Checking firewall zones..."
if iptables -L -n | grep -q "Chain zone_lan"; then
    echo "   ✓ LAN firewall zone exists"
else
    echo "   ✗ LAN firewall zone missing!"
    ERRORS=$((ERRORS + 1))
fi

if iptables -L -n | grep -q "Chain zone_guest"; then
    echo "   ✓ Guest firewall zone exists"
else
    echo "   ✗ Guest firewall zone missing!"
    ERRORS=$((ERRORS + 1))
fi

# Check guest isolation rules
echo ""
echo "5. Checking guest isolation..."
if iptables -L -n | grep -A 50 "Chain zone_guest_forward" | grep -q "REJECT"; then
    echo "   ✓ Guest forward rules exist"
else
    echo "   ✗ Guest forward rules missing!"
    ERRORS=$((ERRORS + 1))
fi

# Check DHCP
echo ""
echo "6. Checking DHCP configuration..."
if ps | grep -v grep | grep -q dnsmasq; then
    echo "   ✓ dnsmasq is running"
else
    echo "   ✗ dnsmasq is not running!"
    ERRORS=$((ERRORS + 1))
fi

if grep -q "dhcp-range=192.168.9" /tmp/dnsmasq.conf.* 2>/dev/null; then
    echo "   ✓ Guest DHCP range configured"
else
    echo "   ✗ Guest DHCP range not found!"
    ERRORS=$((ERRORS + 1))
fi

# Check internet connectivity
echo ""
echo "7. Checking internet connectivity..."
if ping -c 1 -W 3 8.8.8.8 > /dev/null 2>&1; then
    echo "   ✓ Router has internet access"
else
    echo "   ✗ Router cannot reach internet!"
    ERRORS=$((ERRORS + 1))
fi

# Summary
echo ""
echo "=========================================="
if [ $ERRORS -eq 0 ]; then
    echo "✓ All checks passed!"
    echo "=========================================="
    echo ""
    echo "Your router is configured correctly."
    echo ""
    echo "Next steps:"
    echo "  1. Connect device to Main WiFi"
    echo "     - Should get IP from main network"
    echo "     - Should access main LAN devices"
    echo ""
    echo "  2. Connect device to Guest WiFi"
    echo "     - Should get IP 192.168.9.x"
    echo "     - Should have internet access"
    echo "     - Should NOT access main LAN"
    echo ""
else
    echo "✗ Found $ERRORS error(s)"
    echo "=========================================="
    echo ""
    echo "Please review the errors above and:"
    echo "  - Check configuration files in /etc/config/"
    echo "  - Review logs: logread | tail -100"
    echo "  - Try reloading services:"
    echo "      /etc/init.d/network restart"
    echo "      /etc/init.d/firewall restart"
    echo "      wifi reload"
    echo ""
fi

# Show current status
echo ""
echo "Current interface status:"
echo "-------------------------------------------"
ip -br addr show | grep -E "br-lan|br-guest|wlan"
echo ""
echo "Active WiFi networks:"
echo "-------------------------------------------"
iw dev | grep -E "Interface|ssid" | sed 's/^\t/  /'
echo ""
