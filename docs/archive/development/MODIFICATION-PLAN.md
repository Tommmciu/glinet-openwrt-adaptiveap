# Configuration Modification Plan

## Summary

The GL.iNet AXT1800 already has a guest network feature built-in! We just need to:
1. Convert the main network from NAT mode to bridge mode (no NAT)
2. Enable the existing guest network
3. Update WiFi SSIDs and passwords

## Detailed Modification Plan

### Phase 1: Backup Current Configuration
```bash
# Create timestamped backup directory
mkdir -p /tmp/config_backup_$(date +%Y%m%d_%H%M%S)
cp /etc/config/network /tmp/config_backup_*/
cp /etc/config/wireless /tmp/config_backup_*/
cp /etc/config/firewall /tmp/config_backup_*/
cp /etc/config/dhcp /tmp/config_backup_*/
```

### Phase 2: Network Configuration Changes

#### 2.1 Add WAN port (eth0) to LAN bridge

**Current:**
```
config device
    option name 'br-lan'
    option type 'bridge'
    list ports 'eth1'  # LAN port 1
    list ports 'eth2'  # LAN port 2
    # wlan0 and wlan1 are added automatically
```

**New:**
```
config device
    option name 'br-lan'
    option type 'bridge'
    list ports 'eth0'  # WAN port - ADD THIS
    list ports 'eth1'  # LAN port 1
    list ports 'eth2'  # LAN port 2
```

#### 2.2 Convert LAN from static IP to DHCP client

**Current:**
```
config interface 'lan'
    option device 'br-lan'
    option proto 'static'
    option ipaddr '192.168.8.1'
    option netmask '255.255.255.0'
    option ip6assign '60'
    option isolate '0'
```

**New:**
```
config interface 'lan'
    option device 'br-lan'
    option proto 'dhcp'
    option hostname 'GL-AXT1800'
    # Remove static IP settings
```

#### 2.3 Disable WAN interface (or remove it)

**Current:**
```
config interface 'wan'
    option device 'eth0'
    option proto 'dhcp'
    ...
```

**New:**
```
config interface 'wan'
    option device 'eth0'
    option proto 'dhcp'
    option disabled '1'  # ADD THIS
    ...
```

Or simply comment it out/remove it since eth0 is now in br-lan.

#### 2.4 Enable guest network interface

**Current:**
```
config interface 'guest'
    ...
    option disabled '1'  # DISABLED
```

**New:**
```
config interface 'guest'
    ...
    option disabled '0'  # ENABLED (or remove this line entirely)
```

### Phase 3: Wireless Configuration Changes

#### 3.1 Update Main WiFi SSIDs and Passwords

**radio0 (5GHz) - Current:**
```
config wifi-iface 'default_radio0'
    option ssid 'GL-AXT1800-d47-5G'
    option key '8JZT4YKCA5'
```

**radio0 (5GHz) - New:**
```
config wifi-iface 'default_radio0'
    option ssid 'MyNetwork'  # From .env: MAIN_SSID
    option key 'change_this_password'  # From .env: MAIN_PASSWORD
```

**radio1 (2.4GHz) - Current:**
```
config wifi-iface 'default_radio1'
    option ssid 'GL-AXT1800-d47'
    option key '8JZT4YKCA5'
```

**radio1 (2.4GHz) - New:**
```
config wifi-iface 'default_radio1'
    option ssid 'MyNetwork'  # From .env: MAIN_SSID
    option key 'change_this_password'  # From .env: MAIN_PASSWORD
```

#### 3.2 Enable and Update Guest WiFi

**guest5g (5GHz Guest) - Current:**
```
config wifi-iface 'guest5g'
    option ssid 'GL-AXT1800-d47-5G-Guest'
    option key 'goodlife'
    option disabled '1'  # DISABLED
```

**guest5g (5GHz Guest) - New:**
```
config wifi-iface 'guest5g'
    option ssid 'Guest-Network'  # From .env: GUEST_SSID
    option key 'change_guest_password'  # From .env: GUEST_PASSWORD
    option disabled '0'  # ENABLED (or remove this line)
```

**guest2g (2.4GHz Guest) - Current:**
```
config wifi-iface 'guest2g'
    option ssid 'GL-AXT1800-d47-Guest'
    option key 'goodlife'
    option disabled '1'  # DISABLED
```

**guest2g (2.4GHz Guest) - New:**
```
config wifi-iface 'guest2g'
    option ssid 'Guest-Network'  # From .env: GUEST_SSID
    option key 'change_guest_password'  # From .env: GUEST_PASSWORD
    option disabled '0'  # ENABLED (or remove this line)
```

### Phase 4: Firewall Configuration Changes

#### 4.1 Remove NAT from LAN zone (since it's now bridged)

**Current:**
```
config zone
    option name 'lan'
    list network 'lan'
    option input 'ACCEPT'
    option output 'ACCEPT'
    option forward 'ACCEPT'
```

**New:** (No change needed - LAN zone is already correct)

#### 4.2 Disable or modify WAN zone

**Option 1: Disable WAN zone** (simpler)
Add to each WAN-related zone:
```
option enabled '0'
```

**Option 2: Remove WAN from zone networks**
```
config zone
    option name 'wan'
    # Remove list network 'wan' since WAN interface is disabled
    list network 'wan6'
    list network 'wwan'
    list network 'tethering'
    ...
```

#### 4.3 Update guest forwarding destination

**Current:**
```
config forwarding
    option src 'guest'
    option dest 'wan'
    option enabled '1'
```

**Potential Issue:** If WAN zone is disabled/removed, this forwarding won't work.

**Solution:** Guest should forward to LAN (which has internet via bridge)
```
config forwarding
    option src 'guest'
    option dest 'lan'
    option enabled '1'
```

BUT we also need to ensure guest can't access LAN devices.

**Better Solution:** Add explicit blocking rules for private IP ranges:
```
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
```

### Phase 5: DHCP Configuration Changes

#### 5.1 Disable DHCP server on LAN

**Current:**
```
config dhcp 'lan'
    option interface 'lan'
    option start '100'
    option limit '150'
    option leasetime '12h'
    option dhcpv4 'server'
    ...
```

**New:**
```
config dhcp 'lan'
    option interface 'lan'
    option ignore '1'  # ADD THIS - disables DHCP server on LAN
```

#### 5.2 Keep guest DHCP server active

**Current:**
```
config dhcp 'guest'
    option interface 'guest'
    option start '100'
    option limit '150'
    option leasetime '12h'
    ...
```

**New:** (No changes needed - already correct)

### Phase 6: Apply and Verify

```bash
# Commit all changes
uci commit

# Restart services in order
/etc/init.d/network restart
sleep 5
/etc/init.d/firewall restart
sleep 3
wifi reload

# Verify
ip addr show br-lan
ip addr show br-guest
iptables -L -n
cat /tmp/dhcp.leases
```

## Implementation Strategy

### Strategy 1: UCI Commands (Recommended)
Use `uci` commands to modify configuration in place:
- Safer, validates changes
- Can rollback with `uci revert`
- Preserves GL.iNet specific settings

### Strategy 2: Direct File Edit
Replace entire config files:
- Faster
- More prone to errors
- May lose GL.iNet customizations

**Recommendation:** Use Strategy 1 (UCI commands) for safety.

## Rollback Plan

If something goes wrong:

```bash
# Restore from backup
cp /tmp/config_backup_*/* /etc/config/
reboot

# Or use UCI revert (if changes not committed)
uci revert network
uci revert wireless
uci revert firewall
uci revert dhcp
```

## Testing Plan

### Test 1: Main Network (Bridge Mode)
1. Connect device to Main WiFi
2. Check IP address - should be from main network DHCP
3. Ping main router
4. Ping other main network devices
5. Access internet
6. Verify no NAT (check public IP matches main network)

### Test 2: Guest Network (Isolated)
1. Connect device to Guest WiFi
2. Check IP address - should be 192.168.9.x
3. Ping 192.168.9.1 (router) - should FAIL or very limited
4. Try SSH to router - should FAIL
5. Try to ping/access main network devices - should FAIL
6. Access internet - should WORK
7. Check public IP - should be same as main network

### Test 3: Router Management
1. From main network: Access router via its DHCP-assigned IP
2. From guest network: Should NOT be able to access router web UI
3. From guest network: DNS should work (for internet access)

## Risk Assessment

### Low Risk
- ✓ Enabling existing guest network (already configured by GL.iNet)
- ✓ Updating WiFi SSIDs/passwords
- ✓ Disabling LAN DHCP server

### Medium Risk
- ⚠ Adding eth0 to br-lan bridge
- ⚠ Changing LAN from static to DHCP
- ⚠ Modifying firewall zones

### High Risk
- ⚠ GL.iNet firmware may auto-revert changes
- ⚠ VPN features may break
- ⚠ May lose ability to access router if IP changes unexpectedly

### Mitigation
- Create backup before any changes
- Test each phase incrementally
- Keep serial/UART access if available
- Document new router IP immediately after DHCP assignment
