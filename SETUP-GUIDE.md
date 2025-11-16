# GL.iNet AX1800 Setup Guide
## Bridged Main Network + Isolated Guest Network

### Architecture Overview

```
Internet → Main Router → [WAN Port] GL.iNet AX1800
                              ↓
                    ┌─────────┴─────────┐
                    │                   │
              Main Network        Guest Network
           (Bridged, No NAT)    (Isolated, NAT)
                    │                   │
         ┌──────────┼──────────┐       │
         │          │          │       │
      LAN Ports  Main WiFi  Main WiFi  Guest WiFi
                 (2.4GHz)   (5GHz)   (2.4+5GHz)
```

### Network Configuration

**Main Network:**
- WAN + LAN ports + Main WiFi all bridged
- Gets IP via DHCP from upstream router
- No NAT - transparent bridge mode
- Full access to main network devices

**Guest Network:**
- Subnet: 192.168.9.0/24
- Gateway: 192.168.9.1
- Has internet access
- Isolated from main LAN
- Isolated from router management

---

## Prerequisites

1. Factory reset GL.iNet AX1800
2. Connect to router:
   - **Option A:** Connect PC to LAN port
   - **Option B:** Connect to default WiFi (check router label for SSID/password)
3. Access router at: http://192.168.8.1 (factory default)
4. Note: After configuration, router will get new IP from your main network

---

## Step-by-Step Setup

### Step 1: Prepare Configuration Scripts

**IMPORTANT:** Edit the wireless configuration first!

```bash
# Edit this file to set your WiFi names and passwords
nano 02-wireless-config.sh
```

Change these lines:
```bash
MAIN_SSID="MyNetwork"           # ← Change this
MAIN_PASSWORD="change_this_password"  # ← Change this
GUEST_SSID="Guest-Network"      # ← Change this
GUEST_PASSWORD="change_guest_password"  # ← Change this
```

### Step 2: Connect to Router via SSH

```bash
# From your computer, SSH into the router
ssh root@192.168.8.1
```

Default password is usually empty or `goodlife` for GL.iNet routers.

### Step 3: Transfer Configuration Files

From your computer (in a new terminal):

```bash
# SCP the configuration scripts to the router
scp 01-network-config.sh root@192.168.8.1:/tmp/
scp 02-wireless-config.sh root@192.168.8.1:/tmp/
scp 03-firewall-config.sh root@192.168.8.1:/tmp/
scp 04-dhcp-config.sh root@192.168.8.1:/tmp/
```

### Step 4: Apply Configurations

Back in the SSH session on the router:

```bash
cd /tmp

# Make scripts executable
chmod +x *.sh

# Apply network configuration
./01-network-config.sh

# Apply wireless configuration
./02-wireless-config.sh

# Apply firewall configuration
./03-firewall-config.sh

# Apply DHCP configuration
./04-dhcp-config.sh

# Verify configurations were created
ls -l /etc/config/

# Commit and reload
uci commit
```

### Step 5: Connect WAN and Reboot

```bash
# Before rebooting, connect WAN cable
# Connect the GL.iNet WAN port to your main network

# Reboot to apply all changes
reboot
```

### Step 6: Reconnect After Reboot

**IMPORTANT:** After reboot, the router will get a new IP from your main network!

```bash
# Find the router's new IP address
# Option 1: Check your main router's DHCP leases for "GL-AX1800"
# Option 2: Use network scanner: nmap -sn 192.168.x.0/24
# Option 3: Connect to Main WiFi and check gateway IP

# SSH to new IP
ssh root@<new-ip-address>
```

---

## Post-Setup Verification

Run these commands on the router to verify configuration:

```bash
# Check network interfaces
ip addr show

# Check bridge members
bridge link show

# Should see:
# - br-lan with eth0, eth1, and WiFi interfaces
# - br-guest with guest WiFi interfaces

# Check wireless status
wifi status

# Check firewall rules
iptables -L -v -n

# Check DHCP leases (after guests connect)
cat /tmp/dhcp.leases

# Check routing
ip route show
```

---

## Testing

### Test Main Network (No NAT)

1. Connect device to Main WiFi
2. Check IP address - should be from main network (e.g., 192.168.1.x or 192.168.0.x)
3. Ping other devices on main network - should work
4. Access main router web interface - should work
5. Check public IP - should be same as main network

### Test Guest Network (Isolated)

1. Connect device to Guest WiFi
2. Check IP address - should be 192.168.9.x
3. Ping main network devices - should FAIL
4. Ping router IP (192.168.9.1) - should FAIL (except DNS/DHCP)
5. Access internet - should WORK
6. Try to access http://<router-main-ip> - should FAIL
7. Check public IP - should be same as main network (has internet)

---

## Troubleshooting

### Can't SSH after reboot
- Router got new IP from main network
- Check main router's DHCP leases
- Use network scanner to find it
- Connect to Main WiFi and check gateway

### Main WiFi not working
- Check wireless configuration applied: `cat /etc/config/wireless`
- Check WiFi radio status: `wifi status`
- Restart WiFi: `wifi reload`

### Guest WiFi can access LAN
- Check firewall rules: `iptables -L -v -n`
- Verify guest zone exists: `uci show firewall | grep guest`
- Reload firewall: `/etc/init.d/firewall restart`

### No internet on Guest WiFi
- Check if router has internet: `ping 8.8.8.8`
- Check NAT rules: `iptables -t nat -L -v -n`
- Check guest can reach router DNS: `tcpdump -i br-guest port 53`

### Bridge not working properly
- Verify bridge config: `bridge link show`
- Check if interfaces are up: `ip link show`
- Restart network: `/etc/init.d/network restart`

---

## Advanced Configuration

### Change Guest Network Subnet

Edit `/etc/config/network`:
```bash
config interface 'guest'
	option ipaddr '192.168.99.1'  # ← Change subnet
	option netmask '255.255.255.0'
```

Edit `/etc/config/dhcp`:
```bash
config dhcp 'guest'
	list dhcp_option '6,192.168.99.1'  # ← Match new subnet
```

Apply: `uci commit && /etc/init.d/network restart && /etc/init.d/dnsmasq restart`

### Restrict Guest Bandwidth

```bash
# Install traffic control package
opkg update
opkg install tc

# Limit guest network to 10 Mbps download
tc qdisc add dev br-guest root tbf rate 10mbit burst 32kbit latency 400ms
```

### Allow Guest Access to Specific LAN Device

```bash
# Example: Allow guest to access printer at 192.168.1.100
uci add firewall rule
uci set firewall.@rule[-1].name='Allow-Guest-Printer'
uci set firewall.@rule[-1].src='guest'
uci set firewall.@rule[-1].dest='lan'
uci set firewall.@rule[-1].dest_ip='192.168.1.100'
uci set firewall.@rule[-1].proto='tcp'
uci set firewall.@rule[-1].target='ACCEPT'
uci commit firewall
/etc/init.d/firewall restart
```

---

## Backup Configuration

After everything works, backup your configuration:

```bash
# Create backup
sysupgrade -b /tmp/backup-$(date +%Y%m%d).tar.gz

# Download to your computer
scp root@<router-ip>:/tmp/backup-*.tar.gz ./
```

---

## Restore to Factory

If you need to start over:

```bash
# Via SSH
firstboot -y && reboot

# Or use hardware reset button (hold 10 seconds)
```

---

## Notes

- **No NAT on main network:** Your devices will have IPs from the main router
- **Router IP changes:** The router itself gets an IP from your main DHCP server
- **Guest isolation:** Enabled via `isolate '1'` in wireless config
- **Country code:** Set to 'US' in wireless config - change if needed
- **Firewall:** Main LAN has full access, Guest is restricted
- **Performance:** Bridge mode has minimal overhead compared to NAT
