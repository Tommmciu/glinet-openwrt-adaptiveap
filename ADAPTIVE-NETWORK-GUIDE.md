# Adaptive Network Configuration Guide

## Overview

This configuration works with **ANY network** automatically! The router adapts to whatever network you connect it to.

## How It Works

### Main Network - Adaptive Bridge Mode

**Automatic Detection:**
```
br-lan (DHCP client) → Connects to any network → Gets IP automatically
```

**Examples:**
- Test network: 192.168.33.0/24 → Router gets 192.168.33.X ✓
- Production network: 192.168.1.0/24 → Router gets 192.168.1.X ✓
- Office network: 10.0.0.0/24 → Router gets 10.0.0.X ✓
- Any other network: Works automatically ✓

**No configuration changes needed between networks!**

### Guest Network - Fixed & Isolated

**Always uses:** 192.168.9.0/24

**Universal Isolation Rules:**
- Blocks ALL 10.x.x.x networks (10.0.0.0/8)
- Blocks ALL 172.16-31.x.x networks (172.16.0.0/12)
- Blocks ALL 192.168.x.x networks (192.168.0.0/16)
- Blocks router management (SSH, web UI)

**Result:** Guest isolation works regardless of what main network you use!

### Network Diagram

```
                    Internet
                        ↓
                 Main Router (Any subnet!)
              (192.168.33.x or 192.168.1.x or 10.0.0.x)
                        ↓
              [eth1] GL.iNet AXT1800 [WiFi]
                        ↓
              ┌─────────┴──────────┐
              │                    │
        Main Network         Guest Network
    (DHCP - Adaptive)      (192.168.9.0/24)
              │                    │
     Gets IP from main      Fixed subnet
     (Bridge Mode)          (NAT + Isolated)
              │                    │
     ┌────────┼────────┐          │
     │        │        │          │
  LAN ports  WiFi    WiFi       WiFi
           (2.4GHz) (5GHz)   (Guest 2.4+5)
```

## Configuration Summary

### What Gets Configured

**1. Network (Bridge Mode):**
- br-lan: DHCP client (adapts to any network)
- Failsafe: 192.168.8.1 (backup access)
- Guest: 192.168.9.0/24 (fixed, isolated)

**2. Wireless:**
- Main WiFi (2.4GHz + 5GHz): Your SSID from .env
- Guest WiFi (2.4GHz + 5GHz): Your guest SSID from .env

**3. Firewall:**
- Main network: Full access
- Guest network: Internet only, blocked from ALL private IPs
- Universal isolation (works with any main network)

**4. DHCP:**
- Main network: Disabled (uses main router's DHCP)
- Guest network: Active (192.168.9.100-250)

## Configuration Steps

### Step 1: Update .env File

Edit `.env` with your WiFi credentials:

```bash
# Router credentials (current)
ROUTER_IP=192.168.8.1
ROUTER_USER=root
ROUTER_PASS=dupadupa123

# WiFi settings (CHANGE THESE!)
MAIN_SSID=MyNetwork
MAIN_PASSWORD=your_secure_password_here
GUEST_SSID=Guest-Network
GUEST_PASSWORD=your_guest_password_here
```

### Step 2: Connect Network Cable

**For testing:** Connect main network (192.168.33.0/24) to **eth1**
**For production:** Connect main network (192.168.1.0/24) to **eth1**

### Step 3: Test Network Connection

```bash
./test-network-connection.sh
```

This will:
- ✓ Verify DHCP is available
- ✓ Detect network subnet
- ✓ Check for conflicts
- ✓ Verify physical link
- ✓ Test internet connectivity

**Example output:**
```
✓ DHCP is working on eth1
✓ Test IP obtained: 192.168.33.50
✓ Detected network: 192.168.33.0/24
✓ No conflict: Main=192.168.33.0/24, Guest=192.168.9.0/24
✓ Network connection test PASSED
```

### Step 4: Apply Configuration

```bash
./configure-adaptive.sh
```

The script will:
1. Create backup of current config
2. Configure network for bridge mode
3. Update WiFi SSIDs and passwords
4. Configure firewall for guest isolation
5. Test DHCP before applying
6. Apply changes and restart services
7. Report new IP address

**Expected output:**
```
SUCCESS! Router got new IP via DHCP: 192.168.33.X
You can access router at: 192.168.33.X
Failsafe IP also available: 192.168.8.1
```

### Step 5: Reconnect and Verify

**Find router's new IP:**

Option 1: Check output from configure script
Option 2: Check main router's DHCP leases (hostname: GL-AXT1800)
Option 3: Connect to Main WiFi and check gateway: `ip route | grep default`
Option 4: Use failsafe IP: 192.168.8.1
Option 5: Use guest network: 192.168.9.1

**SSH to new IP:**
```bash
ssh root@<new-ip>
# Or use failsafe:
ssh root@192.168.8.1
```

**Run verification:**
```bash
./verify-setup.sh
```

## Testing Scenarios

### Test 1: With 192.168.33.0/24 (Test Network)

1. Connect cable from 192.168.33.x network to eth1
2. Run `./test-network-connection.sh`
3. Should detect: 192.168.33.0/24
4. Run `./configure-adaptive.sh`
5. Router should get IP like: 192.168.33.X

**Test main network:**
- Connect device to Main WiFi
- Should get IP: 192.168.33.X (from main DHCP)
- Can access main network devices ✓
- Can access internet ✓

**Test guest network:**
- Connect device to Guest WiFi
- Should get IP: 192.168.9.X (from router)
- Cannot access 192.168.33.x devices ✗
- Cannot access router management ✗
- Can access internet ✓

### Test 2: With 192.168.1.0/24 (Production Network)

**No configuration changes needed!**

1. Unplug cable from 192.168.33.x network
2. Connect cable from 192.168.1.x network to eth1
3. Reboot router (or restart network)
4. Router automatically gets new IP: 192.168.1.X

**Test main network:**
- Connect device to Main WiFi
- Should get IP: 192.168.1.X (from main DHCP)
- Can access main network devices ✓
- Can access internet ✓

**Test guest network:**
- Connect device to Guest WiFi
- Should get IP: 192.168.9.X (unchanged)
- Cannot access 192.168.1.x devices ✗
- Cannot access router management ✗
- Can access internet ✓

**No reconfiguration required!** The same setup works on both networks.

## Access Points After Configuration

### Main Network Access

**From main network devices:**
- Router IP: `<DHCP-assigned>` (check main router)
- Failsafe IP: `192.168.8.1` (always works)
- Web UI: `http://<router-ip>` or `http://192.168.8.1`
- SSH: `ssh root@<router-ip>`

### Guest Network Access

**From guest network:**
- Router IP: `192.168.9.1`
- Web UI: Blocked (by firewall)
- SSH: Blocked (by firewall)
- DNS: Works (192.168.9.1)
- Internet: Works ✓

## Troubleshooting

### Can't find router after configuration

**Try these access methods in order:**

1. **Failsafe IP:** `ssh root@192.168.8.1`
2. **Guest network:** Connect to Guest WiFi → `ssh root@192.168.9.1`
3. **Check main router:** Look for "GL-AXT1800" in DHCP leases
4. **Network scan:** `nmap -sn 192.168.x.0/24`
5. **Connect to WiFi:** Check default gateway

### Guest can access main network

Check firewall rules:
```bash
ssh root@192.168.8.1
iptables -L -n | grep guest
```

Should see REJECT rules for 192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12

### No internet on guest

Check guest forwarding:
```bash
ssh root@192.168.8.1
uci show firewall | grep guest
```

Should see: `forwarding.@forwarding[1].dest='lan'`

### DHCP not working on main network

1. Check cable connection
2. Verify eth1 link: `ethtool eth1`
3. Test DHCP manually: `udhcpc -i br-lan -n`
4. Check main router DHCP settings

### Rollback to previous config

```bash
ssh root@192.168.8.1  # Or use failsafe IP
cp /tmp/config_backup_*/* /etc/config/
reboot
```

## Moving Between Networks

### Switching Networks (No reconfiguration!)

**From 192.168.33.0/24 to 192.168.1.0/24:**

1. Unplug cable from eth1
2. Plug cable from new network into eth1
3. Reboot router: `ssh root@192.168.8.1 "reboot"`
4. Router automatically gets IP from new network
5. Find new IP in main router's DHCP leases
6. Done! Everything works automatically

**Why it works:**
- DHCP client adapts to any network
- Guest isolation rules block ALL private IPs (works everywhere)
- No configuration changes needed

### Permanent Move

If permanently moving to production network:

1. Just plug in new network cable
2. Reboot
3. Update your .env file with new ROUTER_IP (for management)

**That's it!** No other changes needed.

## Advanced: Supporting Multiple Deployments

Want to deploy same configuration on multiple routers?

**Same scripts work everywhere!**

1. Flash router with standard firmware
2. Copy scripts to router
3. Edit .env with WiFi credentials
4. Run configure-adaptive.sh
5. Works on any network!

**Use cases:**
- Deploy at multiple office locations
- Deploy at home + vacation home
- Deploy on different network subnets
- Test in lab, deploy in production

## Security Notes

### Main Network Security

- Router is accessible from main network
- Set strong admin password!
- Consider restricting management to specific IPs
- Use HTTPS for web UI

### Guest Network Security

- Guests CANNOT access router management ✓
- Guests CANNOT access main LAN ✓
- Guests CAN access internet ✓
- Guest-to-guest isolation enabled ✓

### Failsafe IP Security

- 192.168.8.1 is always accessible
- Useful for recovery
- Can be disabled after testing if desired

## Summary

**What makes this adaptive:**

✅ Works with ANY main network subnet
✅ No reconfiguration when moving networks
✅ DHCP client auto-detects network
✅ Universal guest isolation (all private IPs)
✅ Plug-and-play between test and production

**What stays fixed:**

📌 Guest network: 192.168.9.0/24
📌 Failsafe IP: 192.168.8.1
📌 WiFi SSIDs: From .env file
📌 Guest isolation rules: Block all private IPs

**Testing flow:**

1. Test on 192.168.33.0/24 → Works ✓
2. Move to 192.168.1.0/24 → Works ✓
3. No changes needed! ✓

**You're ready to configure!**

Run: `./test-network-connection.sh` to begin.
