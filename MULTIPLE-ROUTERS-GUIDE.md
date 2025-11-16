# Multiple Routers on Same Network - Deployment Guide

## Overview

You can deploy multiple routers with this configuration on the **same network** without conflicts!

### What Doesn't Conflict ✅

**Guest Networks (192.168.9.0/24)** - No conflict!
- Each router uses the same guest subnet (192.168.9.0/24)
- Guest networks are **NAT'd and isolated**
- No routing between routers' guest networks
- No routing between guest and main network
- **All routers can use 192.168.9.0/24** ✓

### What Must Be Unique ⚠️

**Failsafe Static IP** - Must be unique per router!
- Used for emergency/backup access on main network
- Appears on main network (bridge mode)
- **MUST be different for each router** to avoid IP conflict

## Configuration for Multiple Routers

### Router 1 - `.env` file:
```bash
ROUTER_IP=192.168.8.1
FAILSAFE_IP=192.168.8.1      # ← Unique per router
MAIN_SSID=MyNetwork
MAIN_PASSWORD=your_password
GUEST_SSID=Guest-Network
GUEST_PASSWORD=guest_password
```

### Router 2 - `.env` file:
```bash
ROUTER_IP=192.168.8.1        # ← Same (before configuration)
FAILSAFE_IP=192.168.8.2      # ← DIFFERENT!
MAIN_SSID=MyNetwork
MAIN_PASSWORD=your_password
GUEST_SSID=Guest-Network
GUEST_PASSWORD=guest_password
```

### Router 3 - `.env` file:
```bash
ROUTER_IP=192.168.8.1        # ← Same (before configuration)
FAILSAFE_IP=192.168.8.3      # ← DIFFERENT!
MAIN_SSID=MyNetwork
MAIN_PASSWORD=your_password
GUEST_SSID=Guest-Network
GUEST_PASSWORD=guest_password
```

## After Configuration

### On Main Network (192.168.33.0/24 or 192.168.1.0/24):

```
Router 1:
  - DHCP IP: 192.168.33.X (assigned by main DHCP)
  - Failsafe: 192.168.8.1 ✓
  - Guest: 192.168.9.0/24 (isolated, no conflict)

Router 2:
  - DHCP IP: 192.168.33.Y (assigned by main DHCP)
  - Failsafe: 192.168.8.2 ✓ (unique!)
  - Guest: 192.168.9.0/24 (isolated, no conflict)

Router 3:
  - DHCP IP: 192.168.33.Z (assigned by main DHCP)
  - Failsafe: 192.168.8.3 ✓ (unique!)
  - Guest: 192.168.9.0/24 (isolated, no conflict)
```

### No Conflicts! ✅

- ✅ Each router has unique DHCP IP (from main router)
- ✅ Each router has unique failsafe IP (.1, .2, .3)
- ✅ Guest subnets don't conflict (NAT'd and isolated)
- ✅ All routers work simultaneously on same network

## Access Points

### Router 1:
```bash
# Via DHCP (check main router leases)
ssh root@192.168.33.X

# Via failsafe
ssh root@192.168.8.1

# Via guest network (if SSH enabled)
# Connect to Guest WiFi first
ssh root@192.168.9.1
```

### Router 2:
```bash
# Via DHCP
ssh root@192.168.33.Y

# Via failsafe (UNIQUE!)
ssh root@192.168.8.2

# Via guest network
ssh root@192.168.9.1  # Same IP, but isolated network
```

### Router 3:
```bash
# Via DHCP
ssh root@192.168.33.Z

# Via failsafe (UNIQUE!)
ssh root@192.168.8.3

# Via guest network
ssh root@192.168.9.1  # Same IP, but isolated network
```

## Deployment Workflow

### 1. Prepare Configuration Scripts

```bash
# Copy scripts to each router's directory
cp -r glinet-lan-guest router1/
cp -r glinet-lan-guest router2/
cp -r glinet-lan-guest router3/
```

### 2. Edit Each Router's .env File

```bash
# Router 1
cd router1
nano .env
# Set FAILSAFE_IP=192.168.8.1

# Router 2
cd ../router2
nano .env
# Set FAILSAFE_IP=192.168.8.2

# Router 3
cd ../router3
nano .env
# Set FAILSAFE_IP=192.168.8.3
```

### 3. Configure Each Router

```bash
# Router 1
cd router1
./configure-adaptive.sh
# After reboot, router accessible at 192.168.8.1 (failsafe)

# Router 2
cd ../router2
# Connect to router at 192.168.8.1 (factory default)
./configure-adaptive.sh
# After reboot, router accessible at 192.168.8.2 (failsafe)

# Router 3
cd ../router3
# Connect to router at 192.168.8.1 (factory default)
./configure-adaptive.sh
# After reboot, router accessible at 192.168.8.3 (failsafe)
```

### 4. Track Routers

Create a tracking document:

```
Router Inventory
================

Router 1:
  Location: Office Room 1
  Failsafe IP: 192.168.8.1
  DHCP IP: 192.168.33.50 (example)
  WiFi: MyNetwork / Guest-Network

Router 2:
  Location: Office Room 2
  Failsafe IP: 192.168.8.2
  DHCP IP: 192.168.33.51 (example)
  WiFi: MyNetwork / Guest-Network

Router 3:
  Location: Conference Room
  Failsafe IP: 192.168.8.3
  DHCP IP: 192.168.33.52 (example)
  WiFi: MyNetwork / Guest-Network
```

## Optional: DHCP Reservations

For easier management, create DHCP reservations on main router:

```
Router 1 MAC: XX:XX:XX:XX:XX:XX → 192.168.33.11
Router 2 MAC: XX:XX:XX:XX:XX:XX → 192.168.33.12
Router 3 MAC: XX:XX:XX:XX:XX:XX → 192.168.33.13
```

This makes finding routers easier (fixed DHCP IPs + failsafe IPs).

## Troubleshooting Multiple Routers

### Can't access router, forgot which failsafe IP

Check all common failsafe IPs:
```bash
# Try each one
ssh root@192.168.8.1
ssh root@192.168.8.2
ssh root@192.168.8.3
ssh root@192.168.8.4
# etc.
```

Or scan the subnet:
```bash
nmap -p 22 192.168.8.1-10
```

### IP conflict detected

If you accidentally configured two routers with same failsafe IP:

1. Disconnect one router from network
2. Access the other via DHCP IP or guest network
3. Change failsafe IP:
```bash
uci set network.lan_failsafe.ipaddr='192.168.8.X'  # New unique IP
uci commit
/etc/init.d/network restart
```
4. Reconnect both routers

### Need to change failsafe IP after deployment

```bash
# SSH to router (via DHCP or old failsafe IP)
ssh root@192.168.8.1

# Change failsafe IP
uci set network.lan_failsafe.ipaddr='192.168.8.10'
uci commit
/etc/init.d/network restart

# Now accessible at new IP
ssh root@192.168.8.10
```

## Recommendations

### Failsafe IP Scheme

**Option 1: Sequential (Simple)**
```
Router 1: 192.168.8.1
Router 2: 192.168.8.2
Router 3: 192.168.8.3
...
```

**Option 2: Location-Based**
```
Office Floor 1: 192.168.8.11
Office Floor 2: 192.168.8.12
Warehouse: 192.168.8.20
Conference: 192.168.8.30
```

**Option 3: Role-Based**
```
AP only: 192.168.8.1x
With services: 192.168.8.2x
Test routers: 192.168.8.9x
```

### WiFi SSID Options

**Option 1: Same SSID (Seamless roaming)**
```
All routers: MyNetwork / Guest-Network
```
Devices roam between routers automatically.

**Option 2: Unique SSIDs (Location identification)**
```
Router 1: MyNetwork-Room1 / Guest-Room1
Router 2: MyNetwork-Room2 / Guest-Room2
Router 3: MyNetwork-Room3 / Guest-Room3
```
Know which router you're connected to.

## Summary

✅ **You can deploy unlimited routers on same network**
✅ **Only requirement: Unique failsafe IPs**
✅ **Guest networks don't conflict (NAT + isolated)**
✅ **Same configuration scripts work for all routers**
✅ **Just change FAILSAFE_IP in .env file**

**Easy multi-router deployment!**
