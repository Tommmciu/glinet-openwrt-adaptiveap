#!/bin/sh
# Firewall configuration for GL.iNet AX1800
# Main LAN: No firewall restrictions (bridged transparent)
# Guest: Internet access only, blocked from LAN and router

cat > /etc/config/firewall << 'EOF'
config defaults
	option input 'ACCEPT'
	option output 'ACCEPT'
	option forward 'ACCEPT'
	option synflood_protect '1'

# Main LAN zone - accept everything
config zone
	option name 'lan'
	option input 'ACCEPT'
	option output 'ACCEPT'
	option forward 'ACCEPT'
	list network 'lan'

# Guest zone - restricted
config zone
	option name 'guest'
	option input 'REJECT'
	option output 'ACCEPT'
	option forward 'REJECT'
	list network 'guest'

# Allow guest to access internet via LAN (acts as WAN for guest)
config forwarding
	option src 'guest'
	option dest 'lan'

# Allow DNS from guest to router
config rule
	option name 'Allow-Guest-DNS'
	option src 'guest'
	option proto 'tcp udp'
	option dest_port '53'
	option target 'ACCEPT'

# Allow DHCP from guest to router
config rule
	option name 'Allow-Guest-DHCP'
	option src 'guest'
	option proto 'udp'
	option src_port '67-68'
	option dest_port '67-68'
	option target 'ACCEPT'

# Block guest access to router management
config rule
	option name 'Block-Guest-to-Router'
	option src 'guest'
	option dest_port '22 80 443'
	option proto 'tcp'
	option target 'REJECT'

# Block guest access to main LAN private IPs
config rule
	option name 'Block-Guest-to-LAN-10'
	option src 'guest'
	option dest 'lan'
	option dest_ip '10.0.0.0/8'
	option target 'REJECT'

config rule
	option name 'Block-Guest-to-LAN-172'
	option src 'guest'
	option dest 'lan'
	option dest_ip '172.16.0.0/12'
	option target 'REJECT'

config rule
	option name 'Block-Guest-to-LAN-192'
	option src 'guest'
	option dest 'lan'
	option dest_ip '192.168.0.0/16'
	option target 'REJECT'

EOF

echo "Firewall configuration created successfully"
