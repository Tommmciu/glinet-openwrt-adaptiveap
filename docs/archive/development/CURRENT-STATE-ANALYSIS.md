# GL.iNet AXT1800 Current Configuration Analysis

## Hardware Information
- **Model**: GL-AXT1800 (Note: Scripts were written for AX1800, but this is AXT1800)
- **Kernel**: Linux 5.4.164
- **Firmware**: GL.iNet custom OpenWRT firmware

## Network Interfaces

### Physical Interfaces
- **eth0**: WAN port (currently DOWN/no carrier)
- **eth1**: LAN port 1 (UP, in br-lan)
- **eth2**: LAN port 2 (DOWN/no carrier, in br-lan)
- **eth3**: Tethering interface (UP, 172.20.10.3 - probably USB/phone tethering)
- **wlan0**: 2.4GHz WiFi (UP, in br-lan) - radio1
- **wlan1**: 5GHz WiFi (UP, in br-lan) - radio0

### Virtual Interfaces
- **br-lan**: Bridge containing eth1, eth2, wlan0, wlan1 - Static IP: 192.168.8.1/24

## Current Configuration Analysis

### 1. Network Configuration
**Current State:**
- ✗ LAN is in NAT mode with static IP 192.168.8.1
- ✗ WAN (eth0) is separate interface, not bridged
- ✓ Guest network exists but is DISABLED
- ✓ Guest network already has correct subnet (192.168.9.1/24)

**What GL.iNet already configured:**
```
config interface 'guest'
    option proto 'static'
    option ipaddr '192.168.9.1'
    option netmask '255.255.255.0'
    option disabled '1'           ← Just needs to be enabled!
```

### 2. Wireless Configuration
**Current State:**
- ✓ radio0 (5GHz): Enabled, channel auto, HE80, country DE
- ✓ radio1 (2.4GHz): Enabled, channel auto, HE40, country DE
- Current Main SSIDs:
  - 2.4GHz: `GL-AXT1800-d47`
  - 5GHz: `GL-AXT1800-d47-5G`
  - Password: `8JZT4YKCA5`
- Current Guest SSIDs (DISABLED):
  - 2.4GHz: `GL-AXT1800-d47-Guest`
  - 5GHz: `GL-AXT1800-d47-5G-Guest`
  - Password: `goodlife`
  - ✓ Already configured with `isolate '1'`
  - ✓ Already connected to 'guest' network

**What GL.iNet already configured:**
- Guest WiFi interfaces exist and are properly configured!
- Just need to enable them (disabled '1' → disabled '0')

### 3. Firewall Configuration
**Current State:**
- ✓ LAN zone: ACCEPT all (input/output/forward)
- ✓ WAN zone: Has NAT (masq '1'), DROP input, REJECT forward
- ✓ Guest zone: ALREADY EXISTS with proper rules!
  - Input: REJECT
  - Output: ACCEPT
  - Forward: REJECT
  - ✓ Guest → WAN forwarding enabled
  - ✓ Allow DHCP and DNS to router
  - ✓ Guest is isolated from LAN

**What GL.iNet already configured:**
- Complete guest network isolation!
- Proper firewall zones and rules
- DHCP and DNS rules for guest

### 4. DHCP Configuration
**Current State:**
- LAN DHCP: Active (192.168.8.100-250)
- Guest DHCP: Configured (192.168.9.100-250) but interface disabled
- WAN DHCP: Ignored (correct for WAN)

### 5. Additional GL.iNet Features
The router has several GL.iNet-specific features:
- VPN routing rules (WireGuard, OpenVPN)
- DNS leak protection
- Policy-based routing
- VPN kill switch rules

## Required Modifications

### Goal: Bridged Main Network + Isolated Guest Network

### Phase 1: Convert Main Network to Bridge Mode (No NAT)

**Changes needed:**
1. **Add eth0 (WAN) to br-lan bridge**
   - Remove eth0 from separate WAN interface
   - Add eth0 to br-lan bridge ports

2. **Change br-lan from static to DHCP client**
   - Change: `option proto 'static'` → `option proto 'dhcp'`
   - Remove: `option ipaddr '192.168.8.1'`
   - Remove: `option netmask '255.255.255.0'`
   - Keep hostname for identification on main network

3. **Update firewall to treat br-lan as LAN-only**
   - Remove WAN from firewall zones (or merge with LAN)
   - Remove NAT/masquerading from LAN zone
   - Keep LAN zone as ACCEPT all

4. **Update DHCP**
   - Disable DHCP server on LAN (gets IP from upstream)
   - Keep guest DHCP server active

### Phase 2: Enable Guest Network

**Changes needed:**
1. **Enable guest network interface**
   - Change: `option disabled '1'` → `option disabled '0'` (or remove line)

2. **Enable guest WiFi interfaces**
   - guest5g: Change `option disabled '1'` → `option disabled '0'`
   - guest2g: Change `option disabled '1'` → `option disabled '0'`

3. **Update WiFi SSIDs and passwords** (from .env file)
   - Main network SSIDs
   - Guest network SSIDs

### Phase 3: Firewall Adjustments

**Changes needed:**
1. **Remove WAN zone or merge with LAN**
   - Since WAN is now part of br-lan, no separate WAN zone needed
   - OR: Keep WAN zone but make it part of LAN for bridge mode

2. **Ensure guest isolation remains**
   - Keep existing guest zone rules (already correct!)
   - Guest → WAN forwarding needs to change to Guest → LAN
   - Add rules to block guest from accessing private IPs

## Potential Issues

### Issue 1: GL.iNet Custom Firmware
- Router has GL.iNet-specific configuration
- May have web UI that overwrites manual changes
- VPN and policy routing rules may interfere

**Mitigation:**
- Test configuration thoroughly
- May need to disable GL.iNet services that auto-configure
- Create backup before changes

### Issue 2: WAN Port Detection
- GL.iNet firmware may detect eth0 as WAN and auto-configure
- May need to modify GL.iNet-specific configs

### Issue 3: VPN Leak Protection
- Current config has VPN leak protection rules
- These rules check for specific interfaces and may break
- Rules like `vpn_block_lan_leak` and `vpn_block_guest_leak`

**Mitigation:**
- May need to keep VPN rules disabled
- Or modify them for bridge mode

### Issue 4: Router Management Access
- After switching to DHCP client, router IP will change
- Need to track new IP from main router
- GL.iNet web UI at console.gl-inet.com may still work (DNS redirect)

## Recommended Approach

### Option A: Minimal Changes (RECOMMENDED)
Keep GL.iNet guest network structure, only change main network:
1. Add eth0 to br-lan
2. Change br-lan to DHCP client
3. Disable LAN DHCP server
4. Enable guest network (already configured!)
5. Update WiFi SSIDs/passwords
6. Adjust firewall to remove WAN NAT

**Pros:**
- Uses existing GL.iNet guest network (well-tested)
- Minimal changes to firewall
- Preserves GL.iNet features

**Cons:**
- Still some GL.iNet complexity
- May have unexpected interactions

### Option B: Complete Replacement
Replace entire network/wireless/firewall/dhcp configs with our scripts:
1. Backup current config
2. Apply our configuration scripts
3. Reboot and test

**Pros:**
- Clean, known configuration
- Full control over all settings

**Cons:**
- Loses GL.iNet-specific features
- More risky
- May break VPN or other features

## Recommendation

**Use Option A (Minimal Changes)**

The GL.iNet firmware already has most of what we need:
- Guest network properly configured
- Firewall rules for isolation
- DHCP for guest network

We only need to:
1. Convert main network from NAT to bridge mode
2. Enable the existing guest network
3. Update WiFi names/passwords

This is lower risk and preserves GL.iNet features.

## Next Steps

1. **Update our configuration scripts** to work with GL.iNet's structure
2. **Create a minimal modification script** that:
   - Backs up current config
   - Modifies only what's needed
   - Enables guest network
   - Updates WiFi settings
3. **Test on router** in read-only mode first
4. **Apply changes** after user approval
5. **Verify configuration** works as expected
