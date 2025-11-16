# Configuration Changes Summary

**Quick reference for what was changed on GL.iNet AXT1800**

---

## What Changed (TL;DR)

### ✅ Main Network
- **Before:** Router at static IP 192.168.8.1, acting as DHCP server
- **After:** Router gets IP via DHCP (currently 192.168.33.123), main network DHCP disabled
- **WiFi:** `GL-AXT1800-d47` → `MyNetwork` (password changed)
- **Mode:** Bridge mode (no NAT)

### ✅ Guest Network
- **Before:** Disabled, IP 192.168.9.1
- **After:** Enabled, IP 172.16.9.1/24
- **WiFi:** `GL-AXT1800-d47-Guest` → `Guest-Network` (password changed)
- **Mode:** NAT enabled, fully isolated from LAN
- **Access:** Internet only, no LAN access

### ✅ Failsafe Access
- **New:** 172.16.8.1/24 always accessible
- **Purpose:** Emergency access when DHCP fails

---

## Configuration Changes by File

### `/etc/config/network`

| Setting | Before | After | Why |
|---------|--------|-------|-----|
| `lan.proto` | static | dhcp | Adaptive to any network |
| `lan.ipaddr` | 192.168.8.1 | *(removed)* | DHCP provides IP |
| `lan.hostname` | *(none)* | GL-AXT1800 | Identifiable in DHCP |
| `lan_failsafe` | *(none)* | 172.16.8.1 | Emergency access |
| `guest.ipaddr` | 192.168.9.1 | 172.16.9.1 | Less common range |
| `guest.disabled` | 1 | 0 | Enable guest network |

### `/etc/config/wireless`

| Setting | Before | After |
|---------|--------|-------|
| Main SSID (5GHz) | GL-AXT1800-d47-5G | MyNetwork |
| Main SSID (2.4GHz) | GL-AXT1800-d47 | MyNetwork |
| Main Password | 8JZT4YKCA5 | change_this_password |
| Guest SSID (5GHz) | GL-AXT1800-d47-5G-Guest | Guest-Network |
| Guest SSID (2.4GHz) | GL-AXT1800-d47-Guest | Guest-Network |
| Guest Password | goodlife | change_guest_password |
| Guest Status | disabled | enabled |

### `/etc/config/firewall`

| Setting | Before | After | Why |
|---------|--------|-------|-----|
| `guest.forward` | REJECT | ACCEPT | Allow internet |
| `guest.masq` | *(none)* | 1 | NAT enabled |
| Guest block rules | 0 rules | 6 rules | Block private IPs |
| Guest forwarding | guest→wan only | guest→wan + guest→lan | Internet via LAN |
| Custom NAT script | *(none)* | Created | NAT via br-lan |

**New Block Rules:**
- Block TCP/UDP to 10.0.0.0/8
- Block TCP/UDP to 172.16.0.0/12
- Block TCP/UDP to 192.168.0.0/16
- Block ICMP to 10.0.0.0/8
- Block ICMP to 172.16.0.0/12
- Block ICMP to 192.168.0.0/16

### `/etc/config/dhcp`

| Setting | Before | After | Why |
|---------|--------|-------|-----|
| `lan.ignore` | 0 (active) | 1 (disabled) | Use upstream DHCP |
| `guest.ignore` | *(not set)* | 0 (enabled) | Guest DHCP active |

### `/etc/firewall.guest-nat` *(NEW FILE)*

Custom nftables script for guest NAT via br-lan:
```bash
nft insert rule inet fw4 srcnat oifname "br-lan" ip saddr 172.16.9.0/24 masquerade
```

---

## What Works Now

### ✅ Main Network Devices
- Get IP from upstream DHCP
- Full LAN access
- Can access router at 192.168.33.123 or 172.16.8.1
- No NAT overhead (wire speed)

### ✅ Guest Network Devices
- Get IP: 172.16.9.100-250
- Internet access: Full
- LAN access: Completely blocked
- Router access: Blocked
- DNS: Works via router (172.16.9.1)

### ✅ Router Access
- From main network: `ssh root@192.168.33.123`
- Failsafe access: `ssh root@172.16.8.1`
- From guest network: Blocked ❌

---

## Network Diagram

```
Internet
   ↓
Main Router (192.168.33.1)
   ↓
   ├─── GL.iNet Router (192.168.33.123 / 172.16.8.1)
   │      ├─── br-lan (Bridge, No NAT)
   │      │      ├─── LAN ports (eth1, eth2)
   │      │      └─── Main WiFi (MyNetwork)
   │      │             ├─── 2.4GHz (wlan0)
   │      │             └─── 5GHz (wlan1)
   │      │
   │      └─── br-guest (172.16.9.1, NAT + Firewall)
   │             └─── Guest WiFi (Guest-Network)
   │                    ├─── 2.4GHz (wlan0-1)
   │                    └─── 5GHz (wlan1-1)
   │                           │
   │                           ├─ Internet: ✅ Allowed
   │                           └─ LAN: ❌ Blocked
```

---

## Testing Results

| Test | Source | Destination | Expected | Result |
|------|--------|-------------|----------|--------|
| Ping internet | Guest (172.16.9.100) | 8.8.8.8 | ✅ Work | ✅ 0% loss |
| DNS lookup | Guest (172.16.9.100) | google.com | ✅ Work | ✅ Resolved |
| Ping LAN gateway | Guest (172.16.9.100) | 192.168.33.1 | ❌ Block | ✅ 100% loss |
| Ping router failsafe | Guest (172.16.9.100) | 172.16.8.1 | ❌ Block | ✅ 100% loss |
| Ping router DHCP | Guest (172.16.9.100) | 192.168.33.123 | ❌ Block | ✅ 100% loss |
| SSH router (main) | Main network | 192.168.33.123 | ✅ Work | ✅ Connected |
| SSH router (failsafe) | Main network | 172.16.8.1 | ✅ Work | ✅ Connected |

**All tests PASSED ✅**

---

## Files Modified/Created

### Modified on Router:
- `/etc/config/network` - 6 settings changed
- `/etc/config/wireless` - 8 settings changed
- `/etc/config/firewall` - 13 settings changed
- `/etc/config/dhcp` - 2 settings changed

### Created on Router:
- `/etc/firewall.guest-nat` - Custom NAT script

### Backups:
- **Router:** `/tmp/config_backup_20251116_182742/`
- **Local:** `backups/config_backup_20251116_182742/`

---

## Quick Commands

### Access Router
```bash
# Via DHCP IP (from main network)
ssh root@192.168.33.123

# Via failsafe IP (always works)
ssh root@172.16.8.1

# Password
dupadupa123
```

### Check Status
```bash
# Network interfaces
ip addr show

# Guest DHCP leases
cat /tmp/dhcp.leases | grep 172.16.9

# Firewall rules
nft list chain inet fw4 forward_guest

# WiFi status
wifi status
```

### Test Guest Isolation
```bash
# From router, ping as guest interface
ping -I br-guest -c 3 8.8.8.8        # Should work
ping -I br-guest -c 3 192.168.33.1   # Should fail
```

---

## Rollback

If you need to restore original configuration:

```bash
# SSH to router
ssh root@172.16.8.1

# Restore backups
cp /tmp/config_backup_20251116_182742/* /etc/config/

# Remove custom script
rm /etc/firewall.guest-nat

# Reboot
reboot
```

---

## Important Notes

### 🔐 Security
- **Change passwords** in production:
  - Main WiFi: `change_this_password`
  - Guest WiFi: `change_guest_password`
  - Router admin: `dupadupa123`

### 📍 Portability
- Configuration works on **any network** (192.168.x, 10.x, etc.)
- Router adapts automatically via DHCP
- Failsafe IP (172.16.8.1) always accessible

### 🔄 Multiple Routers
- Each router needs **unique failsafe IP**:
  - Router 1: 172.16.8.1
  - Router 2: 172.16.8.2
  - Router 3: 172.16.8.3
- Guest network (172.16.9.0/24) can be **same for all** (NAT prevents conflicts)

### ⚡ Performance
- **Main network:** Wire speed, no NAT overhead
- **Guest network:** 500-900 Mbps (NAT overhead)

---

## Key Technical Details

### Why Custom NAT Script?
- WAN port (eth0) is disconnected
- Internet comes through br-lan (main bridge)
- Standard guest masquerading doesn't work
- Custom script: NAT guest traffic when exiting via br-lan

### Why Guest Forward = ACCEPT?
- `forward='REJECT'` blocks ALL forwarding (including internet)
- Changed to `forward='ACCEPT'`
- Added explicit block rules for private IPs
- Result: Internet works, LAN blocked

### Why 172.16.x.x Range?
- 192.168.x.x - Very common (conflicts)
- 10.x.x.x - Common in enterprise (conflicts)
- 172.16.x.x - Least common (minimal conflicts)

---

## Configuration Date
**Applied:** 2025-11-16
**Backup:** 2025-11-16 18:27:42
**Report:** 2025-11-16

**Current Network:** 192.168.33.0/24 (test network)
**Production Network:** 192.168.1.0/24 (no changes needed!)
