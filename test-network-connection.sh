#!/bin/bash
# Test network connection before configuration
# Verifies DHCP is available on the main network

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Load environment variables
if [ -f "$SCRIPT_DIR/.env" ]; then
    source "$SCRIPT_DIR/.env"
else
    echo "Error: .env file not found!"
    exit 1
fi

echo "=========================================="
echo "Network Connection Test"
echo "=========================================="
echo ""
echo "Testing if main network is connected and DHCP is available..."
echo ""

# Test DHCP on eth1
echo "1. Testing DHCP on eth1..."
$SCRIPT_DIR/router-ssh.sh "timeout 10 udhcpc -i eth1 -n -q -t 3 && echo 'DHCP_SUCCESS' || echo 'DHCP_FAILED'" > /tmp/dhcp_test.log 2>&1

if grep -q "DHCP_SUCCESS" /tmp/dhcp_test.log; then
    echo "   ✓ DHCP is working on eth1"

    # Extract IP info
    TEST_IP=$(grep "obtained" /tmp/dhcp_test.log | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | head -1)
    if [ -n "$TEST_IP" ]; then
        echo "   ✓ Test IP obtained: $TEST_IP"

        # Detect network subnet
        SUBNET=$(echo $TEST_IP | cut -d. -f1-3)
        echo "   ✓ Detected network: ${SUBNET}.0/24"
    fi
else
    echo "   ✗ DHCP test failed"
    echo ""
    echo "Possible issues:"
    echo "  - No cable connected to eth1"
    echo "  - Main network DHCP server not running"
    echo "  - Cable/port issue"
    echo ""
    echo "Full test log:"
    cat /tmp/dhcp_test.log
    echo ""
    exit 1
fi

# Check current eth1 status
echo ""
echo "2. Checking eth1 physical status..."
$SCRIPT_DIR/router-ssh.sh "ethtool eth1 2>/dev/null | grep -E 'Link detected|Speed|Duplex'" > /tmp/eth1_status.log

if grep -q "Link detected: yes" /tmp/eth1_status.log; then
    echo "   ✓ Physical link detected on eth1"
    SPEED=$(grep "Speed:" /tmp/eth1_status.log | awk '{print $2}')
    if [ -n "$SPEED" ]; then
        echo "   ✓ Link speed: $SPEED"
    fi
else
    echo "   ✗ No physical link on eth1"
    echo "   Please check cable connection"
fi

# Check for subnet conflicts
echo ""
echo "3. Checking for subnet conflicts..."

GUEST_SUBNET="192.168.9"
if [ -n "$SUBNET" ]; then
    if [ "$SUBNET" == "$GUEST_SUBNET" ]; then
        echo "   ✗ CONFLICT: Main network uses ${SUBNET}.0/24"
        echo "   ✗ This conflicts with guest subnet ${GUEST_SUBNET}.0/24"
        echo ""
        echo "   Solution: Change guest subnet in configuration"
        echo "   Suggested alternative: 10.20.30.0/24"
        exit 1
    else
        echo "   ✓ No conflict: Main=${SUBNET}.0/24, Guest=${GUEST_SUBNET}.0/24"
    fi
fi

# Check if failsafe IP conflicts
FAILSAFE_IP="192.168.8.1"
if [ -n "$SUBNET" ]; then
    if [ "$SUBNET" == "192.168.8" ]; then
        echo "   ⚠ WARNING: Failsafe IP ${FAILSAFE_IP} may conflict with main network"
        echo "   Consider changing failsafe to different subnet"
    fi
fi

# Test internet connectivity
echo ""
echo "4. Testing internet connectivity from router..."
$SCRIPT_DIR/router-ssh.sh "ping -c 3 -W 3 8.8.8.8 > /dev/null 2>&1 && echo 'PING_SUCCESS' || echo 'PING_FAILED'" > /tmp/ping_test.log

if grep -q "PING_SUCCESS" /tmp/ping_test.log; then
    echo "   ✓ Router has internet access"
else
    echo "   ✗ Router cannot reach internet"
    echo "   This may be expected if main network is not yet connected"
fi

# Summary
echo ""
echo "=========================================="
echo "Test Summary"
echo "=========================================="
echo ""

if [ -n "$TEST_IP" ]; then
    echo "✓ Network connection test PASSED"
    echo ""
    echo "Detected Configuration:"
    echo "  Main Network: ${SUBNET}.0/24"
    echo "  Test IP obtained: $TEST_IP"
    echo "  Guest Network: ${GUEST_SUBNET}.0/24 (no conflict)"
    echo "  Failsafe IP: $FAILSAFE_IP"
    echo ""
    echo "You can proceed with configuration!"
    echo "Run: ./configure-adaptive.sh"
else
    echo "✗ Network connection test FAILED"
    echo ""
    echo "Please fix the issues above before proceeding."
fi

echo ""
