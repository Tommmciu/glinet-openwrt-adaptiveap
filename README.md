# GL.iNet Router Configuration - Adaptive AP with Guest Network

Automated configuration for GL.iNet routers (AXT1800 and similar) to create:
- **Main network:** Bridge mode (no NAT), adaptive to any upstream network
- **Guest network:** Isolated with NAT, internet-only access
- **Failsafe access:** Always accessible management IP

## Network Diagram

```
                    Internet
                       ↓
              Main Router (DHCP Server)
                192.168.x.1
                       ↓
        ┌──────────────┴──────────────┐
        │                             │
        │    GL.iNet Router           │
        │    (Bridge Mode)            │
        │                             │
        │    • DHCP IP: 192.168.x.123 │
        │    • Failsafe: 172.16.8.1   │
        │                             │
        └─────┬──────────┬────────────┘
              │          │
    ┌─────────┴───┐   ┌──┴─────────────┐
    │ Main Network│   │ Guest Network  │
    │ (Bridge)    │   │ (NAT + Isolated)│
    │             │   │                │
    │ • LAN ports │   │ • 172.16.9.1/24│
    │ • WiFi 2.4  │   │ • WiFi 2.4+5GHz│
    │ • WiFi 5GHz │   │                │
    │             │   │ ✅ Internet    │
    │ ✅ Full LAN │   │ ❌ No LAN      │
    │ ✅ Internet │   │ ❌ No Router   │
    └─────────────┘   └────────────────┘
```

---

## Getting Started from Scratch

### Prerequisites

1. **GL.iNet router** (AXT1800 or similar OpenWRT router)
2. **Factory reset router** (recommended starting point)
3. **Computer with SSH access** and `expect` installed
4. **Network cable** to connect router

### Installation Steps

```bash
# 1. Clone or download this repository
git clone <your-repo-url>
cd glinet-lan-guest

# 2. Copy the example environment file
cp .env.example .env

# 3. Edit .env with your settings
nano .env
# or
vim .env

# 4. Connect to factory-reset router
# Router default IP: 192.168.8.1
# Default password: (check your router label)

# 5. Run configuration script
chmod +x configure-router.exp
./configure-router.exp

# 6. Wait for configuration to complete (about 30 seconds)
# Router will restart services automatically

# 7. Connect to router using new failsafe IP
ssh root@172.16.8.1
```

**That's it!** Your router is now configured.

---

## Quick Start

### 1. Configure Settings

Edit `.env` file with your settings:

```bash
# Router credentials
ROUTER_IP=192.168.8.1          # Current router IP (factory default)
ROUTER_USER=root
ROUTER_PASS=your_password

# Router identification (unique per router!)
ROUTER_HOSTNAME=GL-AXT1800-1   # Change for each router

# Failsafe IP (unique per router!)
FAILSAFE_IP=172.16.8.1         # Router 2: 172.16.8.2, Router 3: 172.16.8.3

# Guest Network (same for all routers)
GUEST_IP=172.16.9.1

# WiFi settings
MAIN_SSID=MyNetwork
MAIN_PASSWORD=change_this_password
GUEST_SSID=Guest-Network
GUEST_PASSWORD=change_guest_password
```

### 2. Run Configuration

```bash
chmod +x configure-router.exp
./configure-router.exp
```

The script will:
- ✅ Read all settings from `.env`
- ✅ Apply configuration to router
- ✅ Restart services
- ✅ Show results

**The script is IDEMPOTENT** - safe to run multiple times!

### 3. Access Router

After configuration:

```bash
# Via DHCP IP (from main network)
ssh root@192.168.33.123    # Example IP

# Via failsafe IP (always works)
ssh root@172.16.8.1        # From .env
```

---

## What Gets Configured

### Network

| Interface | Before | After |
|-----------|--------|-------|
| **LAN** | Static: 192.168.8.1 | DHCP client |
| **Failsafe** | None | 172.16.8.1/24 (configurable) |
| **Guest** | Disabled: 192.168.9.1 | Enabled: 172.16.9.1/24 |

### WiFi

| Network | SSID | Password | Bands |
|---------|------|----------|-------|
| **Main** | Configurable | Configurable | 2.4GHz + 5GHz |
| **Guest** | Configurable | Configurable | 2.4GHz + 5GHz |

### Firewall

- ✅ Guest zone: NAT enabled, forward ACCEPT, input REJECT
- ✅ Block rules: All private IPs (10.x, 172.16.x, 192.168.x)
- ✅ Protocols blocked: TCP, UDP, ICMP
- ✅ Internet access: Allowed via custom NAT rule

### Security

| From Guest | To | Result |
|------------|-----|--------|
| Internet | Any public IP | ✅ Allowed |
| LAN | 192.168.x.x | ❌ Blocked |
| LAN | 10.x.x.x | ❌ Blocked |
| LAN | 172.16.x.x | ❌ Blocked |
| Router | Any IP | ❌ Blocked |

---

## Multi-Router Deployment

For multiple routers on the same network:

### Router 1 `.env`:
```bash
ROUTER_HOSTNAME=GL-AXT1800-1
FAILSAFE_IP=172.16.8.1
GUEST_IP=172.16.9.1    # Same for all
```

### Router 2 `.env`:
```bash
ROUTER_HOSTNAME=GL-AXT1800-2
FAILSAFE_IP=172.16.8.2
GUEST_IP=172.16.9.1    # Same for all
```

### Router 3 `.env`:
```bash
ROUTER_HOSTNAME=GL-AXT1800-3
FAILSAFE_IP=172.16.8.3
GUEST_IP=172.16.9.1    # Same for all
```

**Why guest IP can be the same:** Each router's guest network is NAT'd, preventing conflicts.

**IMPORTANT:** Each router must have:
- ✅ Unique hostname
- ✅ Unique failsafe IP
- ✅ Same guest IP (OK due to NAT)

---

## Network Portability

The configuration is **fully portable** across different networks:

| Scenario | Works? | Action Required |
|----------|--------|-----------------|
| Move to 192.168.1.x | ✅ Yes | None (DHCP adapts) |
| Move to 10.x.x.x | ✅ Yes | None (DHCP adapts) |
| Move to 172.x.x.x | ✅ Yes | None (DHCP adapts) |
| No DHCP available | ✅ Yes | Use failsafe IP |

---

## Files

### Configuration Files
- **`.env`** - All configurable settings
- **`configure-router.exp`** - Main configuration script (IDEMPOTENT)
- **`router-ssh.sh`** - Helper for SSH commands
- **`update-hostname.exp`** - Update hostname only

### Documentation
- **`README.md`** - This file
- **`CONFIGURATION-COMPLETE.md`** - Detailed configuration status
- **`CONFIGURATION-CHANGES-REPORT.md`** - Complete change analysis
- **`CHANGES-SUMMARY.md`** - Quick reference
- **`TESTING-GUIDE.md`** - Testing procedures

### Testing
- **`test-isolation.sh`** - Automated isolation tests

### Backups
- **`backups/config_backup_YYYYMMDD_HHMMSS/`** - Original configs

---

## Idempotency

The script is **idempotent** - you can run it multiple times safely:

### What Happens on Re-run:

1. **Network settings:** Updated to match `.env`
2. **WiFi settings:** Updated to match `.env`
3. **Firewall rules:** Old guest rules deleted, then re-created
4. **Services:** Restarted with new configuration

### Result:

✅ Always exactly **6 block rules** (no duplicates)
✅ Always exactly **2 forwarding rules** (no duplicates)
✅ Always exactly **1 firewall include** (no duplicates)
✅ Configuration matches `.env` exactly

### Example:

```bash
# First run
./configure-router.exp
# Result: 6 block rules

# Change hostname in .env
ROUTER_HOSTNAME=GL-AXT1800-NEW

# Second run
./configure-router.exp
# Result: Still 6 block rules, hostname updated

# Third run (no changes)
./configure-router.exp
# Result: Still 6 block rules, no changes
```

---

## Testing

### Quick Test (from main network)

```bash
# Test router access
ssh root@172.16.8.1    # Failsafe IP
```

### Full Test (automated)

```bash
chmod +x test-isolation.sh
./test-isolation.sh
```

Expected results:
- ✅ Guest → Internet: Works
- ❌ Guest → LAN: Blocked
- ❌ Guest → Router: Blocked

### Manual Test (with phone/laptop)

1. Connect to Guest WiFi
2. Check IP: Should be 172.16.9.x
3. Test internet: `ping 8.8.8.8` (should work)
4. Test LAN: `ping 192.168.33.1` (should fail)

---

## Troubleshooting

### Can't find router

```bash
# Use failsafe IP
ssh root@172.16.8.1
```

### Guest has no internet

```bash
# Check NAT script
ssh root@172.16.8.1
cat /etc/firewall.guest-nat

# Re-run configuration
./configure-router.exp
```

### Guest can access LAN

```bash
# Check block rules
ssh root@172.16.8.1
uci show firewall | grep "Block guest"

# Should show 6 rules
# If not, re-run configuration
./configure-router.exp
```

### Wrong hostname

```bash
# Update .env with new hostname
vim .env

# Re-run configuration
./configure-router.exp
```

---

## Rollback

### Quick Rollback

```bash
# SSH to router
ssh root@172.16.8.1

# Restore original config
cp /tmp/config_backup_*/network /etc/config/
cp /tmp/config_backup_*/wireless /etc/config/
cp /tmp/config_backup_*/firewall /etc/config/
cp /tmp/config_backup_*/dhcp /etc/config/

# Remove custom script
rm /etc/firewall.guest-nat

# Reboot
reboot
```

---

## Security Notes

### ✅ Secure by Default

- Guest cannot access LAN
- Guest cannot access router
- All private IP ranges blocked
- Client-to-client isolation enabled

### ⚠️ Change Default Passwords

Before production deployment:

```bash
# Edit .env
MAIN_PASSWORD=your_strong_password_here
GUEST_PASSWORD=your_guest_password_here

# Re-run configuration
./configure-router.exp
```

Also change router admin password:
```bash
ssh root@172.16.8.1
passwd
```

---

## Requirements

- GL.iNet router (AXT1800, similar OpenWRT routers)
- `expect` command (for automation)
- SSH access to router
- Factory reset router (recommended starting point)

---

## Compatibility

**Tested on:**
- GL.iNet AXT1800 (Slate AX)
- OpenWRT 23.05-SNAPSHOT
- GL.iNet ApNos firmware

**Should work on:**
- Other GL.iNet routers with guest network support
- Standard OpenWRT routers (may need adjustments)

---

## License

MIT License - Use freely, no warranty provided.

---

## Support

For issues or questions:
1. Check `TESTING-GUIDE.md` for detailed testing
2. Check `CONFIGURATION-CHANGES-REPORT.md` for technical details
3. Review router logs: `ssh root@172.16.8.1 'logread'`

---

## Version

- **Version:** 1.0
- **Date:** 2025-11-16
- **Script:** Idempotent configuration
- **Backup:** Automatic before changes
