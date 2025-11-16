#!/bin/bash
# Test script to verify network isolation

ROUTER_IP=192.168.33.123
ROUTER_PASS=dupadupa123

echo "=========================================="
echo "Network Isolation Test"
echo "=========================================="
echo ""

# Test 1: From router to main network
echo "Test 1: Router → Main Network"
echo "------------------------------"
ROUTER_IP=$ROUTER_IP ROUTER_PASS=$ROUTER_PASS expect << 'EOF'
set timeout 5
spawn ssh -o StrictHostKeyChecking=no root@$env(ROUTER_IP)
expect "password:"
send "$env(ROUTER_PASS)\r"
expect "# "
send "echo 'Pinging main network gateway (192.168.33.1):'\r"
expect "# "
send "ping -c 3 192.168.33.1\r"
expect "# "
send "exit\r"
expect eof
EOF

echo ""
echo "Test 2: Simulating Guest Network Behavior"
echo "------------------------------------------"
echo "From guest network perspective:"
echo "  - Guest IP: 172.16.9.x"
echo "  - Should reach: Internet (8.8.8.8)"
echo "  - Should NOT reach: Main LAN (192.168.33.x)"
echo ""

# Test if guest can reach internet
ROUTER_IP=$ROUTER_IP ROUTER_PASS=$ROUTER_PASS expect << 'EOF'
set timeout 10
spawn ssh -o StrictHostKeyChecking=no root@$env(ROUTER_IP)
expect "password:"
send "$env(ROUTER_PASS)\r"
expect "# "
send "echo 'From guest perspective - Testing internet (8.8.8.8):'\r"
expect "# "
send "ip netns add guest_test 2>/dev/null || true\r"
expect "# "
send "ip link add veth0 type veth peer name veth1\r"
expect "# "
send "ip link set veth1 netns guest_test\r"
expect "# "
send "brctl addif br-guest veth0 2>/dev/null || true\r"
expect "# "
send "ip link set veth0 up\r"
expect "# "
send "ip netns exec guest_test ip link set lo up\r"
expect "# "
send "ip netns exec guest_test ip link set veth1 up\r"
expect "# "
send "ip netns exec guest_test ip addr add 172.16.9.200/24 dev veth1\r"
expect "# "
send "ip netns exec guest_test ip route add default via 172.16.9.1\r"
expect "# "
send "echo 'Ping to internet (8.8.8.8):'\r"
expect "# "
send "ip netns exec guest_test ping -c 3 8.8.8.8\r"
expect "# "
send "echo ''\r"
expect "# "
send "echo 'Ping to main LAN device (192.168.33.1):'\r"
expect "# "
send "ip netns exec guest_test ping -c 3 -W 2 192.168.33.1 || echo 'BLOCKED (as expected)'\r"
expect "# "
send "echo ''\r"
expect "# "
send "echo 'Ping to main LAN device (192.168.33.151 - your PC):'\r"
expect "# "
send "ip netns exec guest_test ping -c 3 -W 2 192.168.33.151 || echo 'BLOCKED (as expected)'\r"
expect "# "
send "echo 'Cleanup...'\r"
expect "# "
send "ip netns del guest_test\r"
expect "# "
send "exit\r"
expect eof
EOF

echo ""
echo "Test 3: Check Firewall Rules"
echo "-----------------------------"
ROUTER_IP=$ROUTER_IP ROUTER_PASS=$ROUTER_PASS expect << 'EOF'
set timeout 5
spawn ssh -o StrictHostKeyChecking=no root@$env(ROUTER_IP)
expect "password:"
send "$env(ROUTER_PASS)\r"
expect "# "
send "echo 'Guest zone configuration:'\r"
expect "# "
send "nft list chain inet fw4 forward | grep -A 20 'iifname \"br-guest\"'\r"
expect "# "
send "echo ''\r"
expect "# "
send "echo 'NAT rules for guest:'\r"
expect "# "
send "nft list chain inet fw4 srcnat | grep guest\r"
expect "# "
send "exit\r"
expect eof
EOF

echo ""
echo "=========================================="
echo "Test Summary"
echo "=========================================="
echo ""
echo "Expected Results:"
echo "  ✓ Router can ping main network"
echo "  ✓ Guest can ping internet (8.8.8.8)"
echo "  ✗ Guest CANNOT ping main LAN (192.168.33.x)"
echo ""
echo "If results match expectations, isolation is working!"
echo ""
