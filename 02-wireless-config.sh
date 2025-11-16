#!/bin/sh
# Wireless configuration for GL.iNet AX1800
# Creates Main WiFi (bridged to LAN) and Guest WiFi (isolated)
# CHANGE THE SSID NAMES AND PASSWORDS BELOW!

MAIN_SSID="MyNetwork"
MAIN_PASSWORD="change_this_password"
GUEST_SSID="Guest-Network"
GUEST_PASSWORD="change_guest_password"

cat > /etc/config/wireless << EOF
config wifi-device 'radio0'
	option type 'mac80211'
	option path 'platform/soc/c000000.wifi'
	option channel 'auto'
	option band '2g'
	option htmode 'HE20'
	option disabled '0'
	option country 'US'

config wifi-device 'radio1'
	option type 'mac80211'
	option path 'platform/soc/c000000.wifi+1'
	option channel 'auto'
	option band '5g'
	option htmode 'HE80'
	option disabled '0'
	option country 'US'

# Main WiFi - 2.4GHz (bridged to LAN)
config wifi-iface 'default_radio0'
	option device 'radio0'
	option mode 'ap'
	option ssid '$MAIN_SSID'
	option encryption 'psk2+ccmp'
	option key '$MAIN_PASSWORD'
	option network 'lan'

# Main WiFi - 5GHz (bridged to LAN)
config wifi-iface 'default_radio1'
	option device 'radio1'
	option mode 'ap'
	option ssid '$MAIN_SSID'
	option encryption 'psk2+ccmp'
	option key '$MAIN_PASSWORD'
	option network 'lan'

# Guest WiFi - 2.4GHz (isolated)
config wifi-iface 'guest_radio0'
	option device 'radio0'
	option mode 'ap'
	option ssid '$GUEST_SSID'
	option encryption 'psk2+ccmp'
	option key '$GUEST_PASSWORD'
	option network 'guest'
	option isolate '1'

# Guest WiFi - 5GHz (isolated)
config wifi-iface 'guest_radio1'
	option device 'radio1'
	option mode 'ap'
	option ssid '$GUEST_SSID'
	option encryption 'psk2+ccmp'
	option key '$GUEST_PASSWORD'
	option network 'guest'
	option isolate '1'

EOF

echo "Wireless configuration created successfully"
echo "IMPORTANT: Edit this script to change SSID names and passwords!"
