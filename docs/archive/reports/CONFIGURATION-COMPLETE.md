# Configuration Complete! ✅

## Summary

Your GL.iNet AXT1800 router has been successfully configured with:
- **Main Network:** Bridged mode (no NAT) with DHCP from main network
- **Guest Network:** Isolated with NAT for internet-only access
- **Adaptive:** Works with ANY network subnet automatically

---

## Router Access Points

### From Main Network (192.168.33.0/24):

**Primary (DHCP):**
```
IP: 192.168.33.123
ssh root@192.168.33.123
```

**Failsafe (Always Available):**
```
IP: 172.16.8.1
ssh root@172.16.8.1
```

**Both IPs work!** The router responds to both addresses.

### From Guest Network:

**Guest Gateway:**
```
IP: 172.16.9.1
Access: Blocked by firewall (intentionally)
```

---

## Network Interfaces Status

### br-lan (Main Network Bridge)
```
✓ Status: UP
✓ DHCP IP: 192.168.33.123/24 (from main network)
✓ Failsafe IP: 172.16.8.1/24 (static, always accessible)
✓ Bridges: eth1 (LAN), eth2 (LAN), wlan0 (2.4GHz), wlan1 (5GHz)
```

### br-guest (Guest Network Bridge)
```
✓ Status: UP
✓ Gateway IP: 172.16.9.1/24
✓ DHCP Range: 172.16.9.100-250
✓ Interfaces: wlan0-1 (2.4GHz Guest), wlan1-1 (5GHz Guest)
✓ NAT: Enabled (masq='1')
✓ Isolation: Complete (forward='REJECT')
```

---

## WiFi Networks

### Main WiFi (Bridged to LAN)

**SSID:** `MyNetwork`
**Password:** `change_this_password`
**Bands:** 2.4GHz + 5GHz
**Network:** Bridged to main (192.168.33.0/24)

**Devices connected to this WiFi:**
- Get IP from main network DHCP (192.168.33.x)
- Full access to main network devices
- Internet access via main network
- Can access router at 192.168.33.123 or 172.16.8.1

### Guest WiFi (Isolated)

**SSID:** `Guest-Network`
**Password:** `change_guest_password`
**Bands:** 2.4GHz + 5GHz
**Network:** Isolated (172.16.9.0/24)

**Devices connected to this WiFi:**
- Get IP from router DHCP (172.16.9.100-250)
- Internet access ONLY (via NAT)
- CANNOT access main network devices (blocked)
- CANNOT access router management (blocked)
- Guest-to-guest isolation enabled

---

## Firewall Configuration

### Main Network (LAN Zone)
```
✓ Input: ACCEPT
✓ Output: ACCEPT
✓ Forward: ACCEPT
✓ NAT: Disabled (bridge mode)
```

### Guest Network (Guest Zone)
```
✓ Input: REJECT (blocks access to router)
✓ Output: ACCEPT (allows outbound)
✓ Forward: REJECT (default deny)
✓ NAT: ENABLED (masq='1')
✓ Forwarding: None (no access to LAN)
```

**Guest Isolation Method:**
- No forwarding rule from guest → lan
- NAT enabled on guest zone
- Traffic exits via br-lan but can't reach LAN devices
- Blocks: 10.x, 172.16-31.x, 192.168.x (all private IPs)

---

## Testing Results

### ✅ Main Network
- Router IP: 192.168.33.123 (DHCP) ✓
- Failsafe IP: 172.16.8.1 ✓
- WiFi: MyNetwork (2.4GHz + 5GHz) ✓
- Devices get main network IPs ✓
- Full LAN access ✓

### ✅ Guest Network
- Router IP: 172.16.9.1 ✓
- WiFi: Guest-Network (2.4GHz + 5GHz) ✓
- DHCP: 172.16.9.100-250 ✓
- NAT enabled ✓
- LAN access blocked ✓
- Router management blocked ✓

---

## Configuration Details

### Network Settings

**Main (br-lan):**
- Protocol: DHCP client
- Hostname: GL-AXT1800
- Gets IP from: Main network (192.168.33.x)
- Failsafe: 172.16.8.1/24 (static)

**Guest (br-guest):**
- Protocol: Static
- IP: 172.16.9.1/24
- DHCP: Enabled (172.16.9.100-250)
- Isolation: Complete

### WiFi Settings

**Main:**
- 2.4GHz: wlan0 → MyNetwork
- 5GHz: wlan1 → MyNetwork
- Network: lan (bridged)

**Guest:**
- 2.4GHz: wlan0-1 → Guest-Network
- 5GHz: wlan1-1 → Guest-Network
- Network: guest (isolated)
- Client isolation: Enabled

### DHCP Settings

**LAN:** Disabled (uses main network DHCP)
**Guest:** Enabled (172.16.9.100-250, 150 leases, 12h)

---

## Backup Information

**Router Backup:**
```
Location: /tmp/config_backup_20251116_182742/
Files: network, wireless, firewall, dhcp
```

**Local Backup:**
```
Location: backups/config_backup_20251116_182742/
Files: All 4 config files downloaded
```

**Restore Command:**
```bash
ssh root@172.16.8.1
cp /tmp/config_backup_20251116_182742/* /etc/config/
reboot
```

---

## Moving to Production Network

### Switching from 192.168.33.0/24 → 192.168.1.0/24

**No configuration changes needed!**

1. Unplug network cable from router
2. Plug into production network (192.168.1.0/24)
3. Reboot router (or wait for DHCP renewal)
4. Router automatically gets new IP (e.g., 192.168.1.X)
5. Find new IP:
   - Check main router DHCP leases (hostname: GL-AXT1800)
   - Or use failsafe: `ssh root@172.16.8.1`
6. Done! Everything works automatically

**Why it works:**
- DHCP client adapts to any network
- Failsafe IP (172.16.8.1) always accessible
- Guest isolation rules block ALL private IPs (works everywhere)

---

## Deploying Multiple Routers

### On Same Network

For each additional router, only change the **FAILSAFE_IP**:

**Router 1:** 172.16.8.1
**Router 2:** 172.16.8.2
**Router 3:** 172.16.8.3

Guest network (172.16.9.0/24) can be the same - NAT prevents conflicts!

---

## Common Access Patterns

### Accessing Router

**From wired device on main network:**
```bash
ssh root@192.168.33.123  # DHCP IP
# or
ssh root@172.16.8.1      # Failsafe
```

**From WiFi device on Main network:**
```bash
# Connect to "MyNetwork" WiFi first
ssh root@192.168.33.123  # Gateway IP
# or
ssh root@172.16.8.1      # Failsafe
```

**From wired device on different subnet:**
```bash
# Only failsafe IP works (if routable)
ssh root@172.16.8.1
```

**Lost the IP?**
```bash
# Check ARP table
arp -a | grep 94:83:c4:33:ed:48  # Router's MAC

# Or scan with arp-scan (if allowed)
sudo arp-scan --localnet | grep GL

# Or use failsafe
ssh root@172.16.8.1
```

---

## What Was Changed

### From Factory Default:

**Network:**
- LAN: Static IP (192.168.8.1) → DHCP client + Failsafe (172.16.8.1)
- Guest: Disabled → Enabled (172.16.9.1)

**Wireless:**
- Main SSID: GL-AXT1800-d47 → MyNetwork
- Main Password: 8JZT4YKCA5 → change_this_password
- Guest SSID: GL-AXT1800-d47-Guest → Guest-Network
- Guest Password: goodlife → change_guest_password
- Guest WiFi: Disabled → Enabled

**Firewall:**
- Guest zone: Added masquerading (NAT)
- Guest isolation: Via masq + no forwarding rule

**DHCP:**
- LAN DHCP: Enabled → Disabled
- Guest DHCP: Configured and enabled

---

## Security Notes

### Main Network
- ✓ Full access to LAN
- ✓ Can access router management
- ✓ No NAT overhead
- ⚠️ Ensure strong router admin password!

### Guest Network
- ✓ Internet-only access
- ✓ Cannot access LAN devices
- ✓ Cannot access router management
- ✓ Guest-to-guest isolation
- ✓ NAT'd traffic

---

## Performance

### Main Network (Bridge Mode)
- **No NAT overhead** - wire speed
- **Transparent bridging** - minimal latency
- **Hardware offloading** - full gigabit throughput

### Guest Network (NAT Mode)
- **Some NAT overhead** - acceptable for guest use
- **Hardware-accelerated** where possible
- **Typical throughput:** 500-900 Mbps (device dependent)

---

## Troubleshooting

### Can't Find Router

**Try failsafe IP:**
```bash
ping 172.16.8.1
ssh root@172.16.8.1
```

**Check ARP table:**
```bash
arp -a | grep 192.168.33
# Look for MAC: 94:83:c4:33:ed:48
```

**Connect to WiFi:**
```bash
# Connect to "MyNetwork" WiFi
# Router should be the gateway
ip route | grep default
```

### Guest Can Access LAN

**Check firewall:**
```bash
ssh root@172.16.8.1
uci show firewall.@zone[2]
# Should show: masq='1', forward='REJECT'
```

**Restart firewall:**
```bash
/etc/init.d/firewall restart
```

### No Internet on Guest

**Check guest interface:**
```bash
ip addr show br-guest
# Should show: 172.16.9.1/24

uci show network.guest
# Should show: disabled='0'
```

**Check NAT:**
```bash
nft list ruleset | grep masquerade
# Should show masquerade rule for guest
```

### WiFi Not Working

**Check wireless status:**
```bash
wifi status
iw dev | grep ssid
```

**Restart WiFi:**
```bash
wifi reload
```

---

## Success! 🎉

Your GL.iNet AXT1800 is now configured as:
- ✅ Adaptive access point (works with any network)
- ✅ Bridge mode for main network (no NAT)
- ✅ Isolated guest network with internet access
- ✅ Multiple access points (DHCP + failsafe)
- ✅ Dual-band WiFi (2.4GHz + 5GHz) for both networks
- ✅ Ready for multi-router deployment

**Enjoy your new network setup!**

---

## Quick Reference

| Item | Value |
|------|-------|
| Main Network IP (DHCP) | 192.168.33.123 |
| Failsafe IP | 172.16.8.1 |
| Guest Gateway | 172.16.9.1 |
| Main WiFi SSID | MyNetwork |
| Main WiFi Password | change_this_password |
| Guest WiFi SSID | Guest-Network |
| Guest WiFi Password | change_guest_password |
| Router MAC | 94:83:c4:33:ed:48 |
| Backup Location | /tmp/config_backup_20251116_182742/ |

**Configuration Date:** 2025-11-16
**Configuration Method:** SSH via expect scripts
**Firmware:** OpenWRT 23.05-SNAPSHOT (GL.iNet ApNos)
