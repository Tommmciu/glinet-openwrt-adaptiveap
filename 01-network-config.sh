#!/bin/sh
# Network configuration for GL.iNet AX1800
# Main network: Bridged mode (no NAT) - WAN + LAN + Main WiFi
# Guest network: Isolated with NAT

cat > /etc/config/network << 'EOF'
config interface 'loopback'
	option device 'lo'
	option proto 'static'
	option ipaddr '127.0.0.1'
	option netmask '255.0.0.0'

# Main bridge - connects WAN + LAN + Main WiFi (no NAT)
config device
	option name 'br-lan'
	option type 'bridge'
	list ports 'eth0'
	list ports 'eth1'

config interface 'lan'
	option device 'br-lan'
	option proto 'dhcp'
	option hostname 'GL-AX1800'

# Guest network - isolated with its own subnet
config interface 'guest'
	option proto 'static'
	option ipaddr '192.168.9.1'
	option netmask '255.255.255.0'
	option device 'br-guest'

config device
	option name 'br-guest'
	option type 'bridge'

EOF

echo "Network configuration created successfully"
