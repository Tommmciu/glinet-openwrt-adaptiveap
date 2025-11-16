# Configuration Changes Preview

## Existing Documentation

Full detailed plans available in:
- **`MODIFICATION-PLAN.md`** - Complete step-by-step modification plan
- **`CURRENT-STATE-ANALYSIS.md`** - Analysis of current router state
- **`PRE-FLIGHT-CHECKLIST.md`** - All considerations and risks

## Summary of Changes

### What Will Change

1. **Network Configuration** - Convert to bridge mode
2. **Wireless Configuration** - Update SSIDs, enable guest WiFi
3. **Firewall Configuration** - Add guest isolation rules
4. **DHCP Configuration** - Disable LAN DHCP, keep guest DHCP

### What Won't Change

- ✓ Physical interfaces (eth0, eth1, eth2)
- ✓ WiFi radios (2.4GHz and 5GHz)
- ✓ GL.iNet base system
- ✓ Existing GL.iNet guest network structure (just enabling it)

---

## Detailed Before/After Comparison

## 1. Network Configuration (`/etc/config/network`)

### BEFORE:
```
config interface 'lan'
    option device 'br-lan'
    option proto 'static'              ← Static IP
    option ipaddr '192.168.8.1'        ← Fixed IP
    option netmask '255.255.255.0'
    option ip6assign '60'
    option isolate '0'

config interface 'wan'
    option device 'eth0'               ← WAN separate
    option proto 'dhcp'
    option force_link '0'
    option ipv6 '0'

config interface 'guest'
    option proto 'static'
    option ipaddr '192.168.9.1'
    option netmask '255.255.255.0'
    option disabled '1'                ← DISABLED
```

### AFTER:
```
config interface 'lan'
    option device 'br-lan'
    option proto 'dhcp'                ← DHCP client (CHANGED)
    option hostname 'GL-AXT1800'       ← NEW
    # ipaddr removed                   ← DELETED
    # netmask removed                  ← DELETED

config interface 'lan_failsafe'        ← NEW INTERFACE
    option proto 'static'
    option device 'br-lan'
    option ipaddr '192.168.8.1'        ← Failsafe backup IP
    option netmask '255.255.255.0'

config interface 'wan'
    option device 'eth0'
    option proto 'dhcp'
    option disabled '1'                ← DISABLED (NEW)

config interface 'guest'
    option proto 'static'
    option ipaddr '192.168.9.1'
    option netmask '255.255.255.0'
    option disabled '0'                ← ENABLED (CHANGED)
```

**Changes:**
- ✏️ LAN changes from static IP → DHCP client
- ➕ Added failsafe interface (192.168.8.1)
- ⏸️ WAN interface disabled (eth0 now in br-lan)
- ✅ Guest network enabled

---

## 2. Wireless Configuration (`/etc/config/wireless`)

### BEFORE:
```
# Main WiFi - 5GHz
config wifi-iface 'default_radio0'
    option device 'radio0'
    option network 'lan'
    option mode 'ap'
    option ssid 'GL-AXT1800-d47-5G'        ← Factory SSID
    option key '8JZT4YKCA5'                ← Factory password
    option encryption 'psk2'

# Main WiFi - 2.4GHz
config wifi-iface 'default_radio1'
    option device 'radio1'
    option network 'lan'
    option mode 'ap'
    option ssid 'GL-AXT1800-d47'           ← Factory SSID
    option key '8JZT4YKCA5'                ← Factory password
    option encryption 'psk2'

# Guest WiFi - 5GHz
config wifi-iface 'guest5g'
    option device 'radio0'
    option network 'guest'
    option mode 'ap'
    option ssid 'GL-AXT1800-d47-5G-Guest'  ← Factory SSID
    option key 'goodlife'                  ← Factory password
    option disabled '1'                    ← DISABLED
    option isolate '1'

# Guest WiFi - 2.4GHz
config wifi-iface 'guest2g'
    option device 'radio1'
    option network 'guest'
    option mode 'ap'
    option ssid 'GL-AXT1800-d47-Guest'     ← Factory SSID
    option key 'goodlife'                  ← Factory password
    option disabled '1'                    ← DISABLED
    option isolate '1'
```

### AFTER:
```
# Main WiFi - 5GHz
config wifi-iface 'default_radio0'
    option device 'radio0'
    option network 'lan'
    option mode 'ap'
    option ssid 'MyNetwork'                ← CHANGED
    option key 'change_this_password'      ← CHANGED
    option encryption 'psk2'

# Main WiFi - 2.4GHz
config wifi-iface 'default_radio1'
    option device 'radio1'
    option network 'lan'
    option mode 'ap'
    option ssid 'MyNetwork'                ← CHANGED
    option key 'change_this_password'      ← CHANGED
    option encryption 'psk2'

# Guest WiFi - 5GHz
config wifi-iface 'guest5g'
    option device 'radio0'
    option network 'guest'
    option mode 'ap'
    option ssid 'Guest-Network'            ← CHANGED
    option key 'change_guest_password'     ← CHANGED
    option disabled '0'                    ← ENABLED (CHANGED)
    option isolate '1'

# Guest WiFi - 2.4GHz
config wifi-iface 'guest2g'
    option device 'radio1'
    option network 'guest'
    option mode 'ap'
    option ssid 'Guest-Network'            ← CHANGED
    option key 'change_guest_password'     ← CHANGED
    option disabled '0'                    ← ENABLED (CHANGED)
    option isolate '1'
```

**Changes:**
- ✏️ Main WiFi SSIDs changed: `MyNetwork`
- ✏️ Main WiFi passwords changed: `change_this_password`
- ✏️ Guest WiFi SSIDs changed: `Guest-Network`
- ✏️ Guest WiFi passwords changed: `change_guest_password`
- ✅ Guest WiFi enabled on both bands

---

## 3. Firewall Configuration (`/etc/config/firewall`)

### BEFORE:
```
config zone
    option name 'lan'
    list network 'lan'
    option input 'ACCEPT'
    option output 'ACCEPT'
    option forward 'ACCEPT'

config zone
    option name 'wan'
    list network 'wan'
    option input 'DROP'
    option output 'ACCEPT'
    option forward 'REJECT'
    option masq '1'                    ← NAT enabled

config zone
    option name 'guest'
    option network 'guest'
    option forward 'REJECT'
    option output 'ACCEPT'
    option input 'REJECT'

config forwarding
    option src 'guest'
    option dest 'wan'                  ← Guest → WAN
    option enabled '1'

config rule
    option name 'Allow-DHCP'
    option src 'guest'
    option target 'ACCEPT'
    option proto 'udp'
    option dest_port '67-68'

config rule
    option name 'Allow-DNS'
    option src 'guest'
    option target 'ACCEPT'
    option proto 'tcp udp'
    option dest_port '53'
```

### AFTER:
```
config zone
    option name 'lan'
    list network 'lan'
    option input 'ACCEPT'
    option output 'ACCEPT'
    option forward 'ACCEPT'

config zone
    option name 'wan'
    list network 'wan'
    option input 'DROP'
    option output 'ACCEPT'
    option forward 'REJECT'
    option masq '1'
    # (Effectively inactive since WAN interface disabled)

config zone
    option name 'guest'
    option network 'guest'
    option forward 'REJECT'
    option output 'ACCEPT'
    option input 'REJECT'

config forwarding
    option src 'guest'
    option dest 'lan'                  ← Guest → LAN (CHANGED)
    option enabled '1'

config rule
    option name 'Allow-DHCP'
    option src 'guest'
    option target 'ACCEPT'
    option proto 'udp'
    option dest_port '67-68'

config rule
    option name 'Allow-DNS'
    option src 'guest'
    option target 'ACCEPT'
    option proto 'tcp udp'
    option dest_port '53'

# NEW RULES - Block guest from accessing LAN devices
config rule                            ← NEW
    option name 'Block-Guest-to-LAN-10'
    option src 'guest'
    option dest 'lan'
    option dest_ip '10.0.0.0/8'
    option proto 'all'
    option target 'REJECT'

config rule                            ← NEW
    option name 'Block-Guest-to-LAN-172'
    option src 'guest'
    option dest 'lan'
    option dest_ip '172.16.0.0/12'
    option proto 'all'
    option target 'REJECT'

config rule                            ← NEW
    option name 'Block-Guest-to-LAN-192'
    option src 'guest'
    option dest 'lan'
    option dest_ip '192.168.0.0/16'
    option proto 'all'
    option target 'REJECT'

config rule                            ← NEW
    option name 'Block-Guest-Router-Management'
    option src 'guest'
    option proto 'tcp'
    option dest_port '22 80 443 8080'
    option target 'REJECT'
```

**Changes:**
- ✏️ Guest forwarding destination: `wan` → `lan`
- ➕ Added rules to block guest from 10.0.0.0/8
- ➕ Added rules to block guest from 172.16.0.0/12
- ➕ Added rules to block guest from 192.168.0.0/16
- ➕ Added rules to block guest from router management

---

## 4. DHCP Configuration (`/etc/config/dhcp`)

### BEFORE:
```
config dhcp 'lan'
    option interface 'lan'
    option start '100'
    option limit '150'
    option leasetime '12h'
    option dhcpv4 'server'             ← DHCP server ENABLED
    option dhcpv6 'disabled'
    option ra 'disabled'

config dhcp 'guest'
    option interface 'guest'
    option start '100'
    option limit '150'
    option leasetime '12h'
    option dhcpv6 'disabled'
    option ra 'disabled'
    # (Inactive because guest interface disabled)
```

### AFTER:
```
config dhcp 'lan'
    option interface 'lan'
    option ignore '1'                  ← DHCP server DISABLED (NEW)

config dhcp 'guest'
    option interface 'guest'
    option start '100'
    option limit '150'
    option leasetime '12h'
    option dhcpv6 'disabled'
    option ra 'disabled'
    option ignore '0'                  ← Explicitly enabled (NEW)
```

**Changes:**
- ⏸️ LAN DHCP server disabled (will use main network DHCP)
- ✅ Guest DHCP server enabled (192.168.9.100-250)

---

## UCI Commands That Will Be Executed

```bash
# Network changes
uci set network.lan.proto='dhcp'
uci set network.lan.hostname='GL-AXT1800'
uci delete network.lan.ipaddr
uci delete network.lan.netmask

uci set network.lan_failsafe=interface
uci set network.lan_failsafe.proto='static'
uci set network.lan_failsafe.device='br-lan'
uci set network.lan_failsafe.ipaddr='192.168.8.1'
uci set network.lan_failsafe.netmask='255.255.255.0'

uci set network.guest.disabled='0'

# Wireless changes
uci set wireless.default_radio0.ssid='MyNetwork'
uci set wireless.default_radio0.key='change_this_password'
uci set wireless.default_radio1.ssid='MyNetwork'
uci set wireless.default_radio1.key='change_this_password'

uci set wireless.guest5g.ssid='Guest-Network'
uci set wireless.guest5g.key='change_guest_password'
uci set wireless.guest5g.disabled='0'
uci set wireless.guest2g.ssid='Guest-Network'
uci set wireless.guest2g.key='change_guest_password'
uci set wireless.guest2g.disabled='0'

# Firewall changes
uci set firewall.@forwarding[1].dest='lan'

uci add firewall rule
uci set firewall.@rule[-1].name='Block-Guest-to-LAN-10'
uci set firewall.@rule[-1].src='guest'
uci set firewall.@rule[-1].dest='lan'
uci set firewall.@rule[-1].dest_ip='10.0.0.0/8'
uci set firewall.@rule[-1].proto='all'
uci set firewall.@rule[-1].target='REJECT'

uci add firewall rule
uci set firewall.@rule[-1].name='Block-Guest-to-LAN-172'
uci set firewall.@rule[-1].src='guest'
uci set firewall.@rule[-1].dest='lan'
uci set firewall.@rule[-1].dest_ip='172.16.0.0/12'
uci set firewall.@rule[-1].proto='all'
uci set firewall.@rule[-1].target='REJECT'

uci add firewall rule
uci set firewall.@rule[-1].name='Block-Guest-to-LAN-192'
uci set firewall.@rule[-1].src='guest'
uci set firewall.@rule[-1].dest='lan'
uci set firewall.@rule[-1].dest_ip='192.168.0.0/16'
uci set firewall.@rule[-1].proto='all'
uci set firewall.@rule[-1].target='REJECT'

uci add firewall rule
uci set firewall.@rule[-1].name='Block-Guest-Router-Management'
uci set firewall.@rule[-1].src='guest'
uci set firewall.@rule[-1].proto='tcp'
uci set firewall.@rule[-1].dest_port='22 80 443 8080'
uci set firewall.@rule[-1].target='REJECT'

# DHCP changes
uci set dhcp.lan.ignore='1'
uci set dhcp.guest.ignore='0'

# Commit all changes
uci commit

# Restart services
/etc/init.d/network restart
/etc/init.d/firewall restart
wifi reload
```

---

## Expected Behavior After Changes

### Main Network Behavior

**Before:**
- Router IP: 192.168.8.1 (static)
- Router acts as: NAT gateway
- Connected devices: Get IP from router (192.168.8.x)
- Internet access: Via WAN port with NAT

**After:**
- Router IP: 192.168.33.X (DHCP from main network)
- Router Failsafe IP: 192.168.8.1 (static, always accessible)
- Router acts as: Bridge / Access Point
- Connected devices: Get IP from main network DHCP (192.168.33.x)
- Internet access: Via main network (no NAT)

### Guest Network Behavior

**Before:**
- Status: Disabled (not active)
- No guest WiFi available

**After:**
- Status: Enabled
- Guest WiFi: Guest-Network (2.4GHz + 5GHz)
- Guest IP range: 192.168.9.100-250
- Guest access: Internet only (blocked from LAN)
- Guest isolation: Can't access 10.x, 172.16-31.x, 192.168.x

### WiFi Behavior

**Before:**
- Main WiFi: GL-AXT1800-d47 / GL-AXT1800-d47-5G
- Password: 8JZT4YKCA5
- Guest WiFi: Disabled

**After:**
- Main WiFi: MyNetwork (both 2.4GHz and 5GHz)
- Password: change_this_password
- Guest WiFi: Guest-Network (both 2.4GHz and 5GHz)
- Guest Password: change_guest_password

---

## Risk Assessment

### Low Risk (Safe Changes)
- ✅ Enabling existing guest network (already configured by GL.iNet)
- ✅ Updating WiFi SSIDs and passwords
- ✅ Adding failsafe static IP

### Medium Risk
- ⚠️ Changing LAN from static to DHCP
- ⚠️ Disabling LAN DHCP server
- ⚠️ Adding firewall rules

### Mitigations
- ✅ Full backup created: `backups/config_backup_20251116_182742/`
- ✅ Backup on router: `/tmp/config_backup_20251116_182742/`
- ✅ Failsafe IP: 192.168.8.1 (always accessible)
- ✅ Guest network: 192.168.9.1 (backup access)
- ✅ Physical access: Can factory reset if needed

---

## Rollback Procedure

If anything goes wrong:

```bash
# Option 1: Rollback via SSH (if accessible)
ssh root@192.168.8.1  # Try failsafe IP
cp /tmp/config_backup_20251116_182742/* /etc/config/
reboot

# Option 2: Rollback from local backup
./router-ssh.sh "cp /tmp/config_backup_20251116_182742/* /etc/config/ && reboot"

# Option 3: Factory reset
# Hold reset button 10 seconds
# Router returns to factory defaults
```

---

## Summary

**Total Changes:**
- 13 network configuration changes
- 8 wireless configuration changes
- 9 firewall configuration changes
- 2 DHCP configuration changes

**Total: ~32 configuration changes**

**Estimated time:** 5-10 minutes (including service restarts)

**Reversible:** Yes, full backup available

**Risk level:** Medium (well-mitigated with backups and failsafe access)
