# Pre-Flight Checklist - Router Configuration

## Critical Considerations Before Making Changes

### 1. Network Topology & Connectivity

**Questions to answer:**
- [ ] What is the main network's subnet? (e.g., 192.168.1.0/24, 192.168.0.0/24, 10.0.0.0/24)
- [ ] Does the main network have a DHCP server running?
- [ ] What's the main router's IP address?
- [ ] Are there any IP reservations we should set up?
- [ ] What's the DHCP range on the main network?
- [ ] Could 192.168.8.1 or 192.168.9.0/24 conflict with main network?

**Test before changes:**
```bash
# Plug cable into eth1, test DHCP availability
./router-ssh.sh "udhcpc -i eth1 -n -q -t 5"
```

### 2. Access & Recovery Strategy

**How to find router after IP changes:**
- [ ] Main router's DHCP lease table (check for hostname "GL-AXT1800")
- [ ] Network scanner: `nmap -sn 192.168.x.0/24`
- [ ] mDNS/Avahi: `avahi-browse -a` or `dns-sd -B`
- [ ] Connect to WiFi and check gateway: `ip route | grep default`
- [ ] GL.iNet cloud access: console.gl-inet.com (if enabled)

**Backup access methods:**
- [ ] Keep guest network as failsafe (192.168.9.1)
- [ ] Keep static IP alias on br-lan (192.168.8.1)
- [ ] Physical access to router (can press reset button?)
- [ ] Serial/UART console access available?
- [ ] Factory reset as last resort (hold button 10 seconds)

### 3. GL.iNet Firmware Specific Issues

**Potential conflicts:**
- [ ] GL.iNet web UI may auto-revert changes
  - Solution: Disable auto-configuration services
  - Check: `/etc/init.d/gl*` services

- [ ] VPN client features may break
  - Current config has VPN routing rules
  - May need to disable VPN services before changes

- [ ] GL.iNet update system might overwrite configs
  - Consider disabling auto-updates temporarily

- [ ] Cloud management features
  - GoodCloud integration may interfere
  - Check if cloud management is enabled

**Check GL.iNet services:**
```bash
./router-ssh.sh "ls /etc/init.d/ | grep gl"
./router-ssh.sh "ps | grep gl"
```

### 4. Guest Network Considerations

**Guest to Internet routing:**
Current setup: Guest → WAN (with NAT)
After changes: Guest → LAN (bridge) → Main Router

**Issue:** Guest needs internet but must be blocked from LAN devices

**Solutions to verify:**
- [ ] Guest firewall rules block private IPs (10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16)
- [ ] Guest can reach public internet (not blocked by main router)
- [ ] Guest forwarding rules updated (guest → lan instead of guest → wan)
- [ ] NAT still needed for guest? (guest subnet won't exist on main network)

**Critical question:** Should guest have NAT or not?
- If guest bridged to main network → guests get main network IPs → can access LAN ❌
- If guest keeps NAT → guests get 192.168.9.x IPs → isolated ✓

**Decision:** Guest MUST keep NAT and separate subnet for isolation!

### 5. WiFi Client Impact

**What happens to connected devices:**
- [ ] All WiFi devices will disconnect when passwords change
- [ ] Devices may cache old WiFi credentials
- [ ] May need to "forget network" and reconnect
- [ ] Some devices may have issues with SSID change

**Considerations:**
- [ ] Schedule during off-hours or acceptable downtime
- [ ] Notify users of WiFi password changes
- [ ] Have new passwords ready to share
- [ ] Update all personal devices (phones, laptops, IoT)

### 6. Service Continuity

**Services that may be affected:**
- [ ] DNS resolution (router as DNS server)
  - Main network clients: Will use main router's DNS
  - Guest clients: Will use this router's DNS (192.168.9.1)

- [ ] DHCP leases
  - Existing LAN DHCP leases will be lost
  - Clients will need to renew from main router

- [ ] Port forwards (if any configured)
  - Will break in bridge mode (no NAT = no port forward)

- [ ] VPN server (WireGuard/OpenVPN)
  - May not work in bridge mode
  - Incoming VPN connections need destination IP

- [ ] Ad blocking / DNS filtering
  - GL.iNet AdGuard Home feature
  - May need reconfiguration

**Check current services:**
```bash
./router-ssh.sh "netstat -tulpn | grep LISTEN"
./router-ssh.sh "/etc/init.d/* enabled" 2>&1 | grep enabled
```

### 7. Rollback Strategy

**Automatic rollback option:**
Create a script that auto-reverts after N minutes if not confirmed:

```bash
# Apply config
uci commit
/etc/init.d/network restart

# Schedule auto-rollback in 5 minutes
(sleep 300; cp /tmp/backup/* /etc/config/; reboot) &
ROLLBACK_PID=$!

# If everything works, cancel rollback:
kill $ROLLBACK_PID
```

**Manual rollback:**
- [ ] Backup files saved: `/tmp/config_backup_*/`
- [ ] Know how to restore: `cp /tmp/backup/* /etc/config/ && reboot`
- [ ] Test rollback procedure before applying changes

### 8. Physical & Environmental

**Physical access:**
- [ ] Can you physically access the router?
- [ ] Can you see LED status lights?
- [ ] Can you press reset button if needed?
- [ ] Do you have a laptop/device that can connect directly?

**Timing:**
- [ ] Not during critical work hours
- [ ] Not when you need internet urgently
- [ ] Allow 30-60 minutes for configuration and testing
- [ ] Have backup internet (phone hotspot?)

### 9. Documentation & Tracking

**Information to document:**
- [ ] Old configuration (backed up)
- [ ] New router IP address (after DHCP)
- [ ] New WiFi SSIDs and passwords
- [ ] Guest network credentials
- [ ] Main network details (for troubleshooting)
- [ ] Date/time of changes

**Create info sheet:**
```
Router Configuration - [DATE]
================================
Main Network:
  SSID: _______________
  Password: _______________
  Router IP: _______________ (DHCP assigned)

Guest Network:
  SSID: _______________
  Password: _______________
  Router IP: 192.168.9.1 (static)

Main Network Details:
  Subnet: _______________
  Gateway: _______________
  DHCP Range: _______________
```

### 10. Testing Equipment Ready

**What you'll need:**
- [ ] Laptop or computer for testing
- [ ] Phone or tablet for WiFi testing
- [ ] Ethernet cable (known working)
- [ ] Another device for internet access (in case of lockout)
- [ ] Network scanner app/tool
- [ ] SSH client ready

### 11. IP Conflict Prevention

**Check for conflicts:**
- [ ] Is 192.168.8.0/24 used on main network? (current router subnet)
- [ ] Is 192.168.9.0/24 used on main network? (guest subnet)
- [ ] If yes, change guest subnet to avoid conflict

**Example conflict scenario:**
- Main network: 192.168.1.0/24
- Guest subnet: 192.168.9.0/24 ✓ No conflict
- Static failsafe: 192.168.8.1 ✓ No conflict

BUT if main network is 192.168.0.0/16 (large subnet), there could be overlap!

### 12. Main Router Configuration

**May need to configure on main router:**
- [ ] DHCP reservation for GL.iNet router (by MAC address)
- [ ] Port forwards (if needed for services on this router)
- [ ] Static route for guest network (192.168.9.0/24)? Probably not needed
- [ ] Firewall rules allowing guest internet access

### 13. Performance Considerations

**Bridge mode implications:**
- [ ] No NAT overhead → better performance ✓
- [ ] All LAN devices visible to main network
- [ ] Main router handles all routing
- [ ] This router becomes "dumb AP" for main network
- [ ] Guest traffic still NAT'd (performance impact for guests)

### 14. Security Considerations

**Access control:**
- [ ] Router management interface accessible from main network
  - Anyone on main LAN can access router UI
  - Set strong admin password!

- [ ] Guest isolation effectiveness
  - Test that guests truly can't access LAN
  - Test that guests can't access router management

- [ ] WiFi encryption (WPA2/WPA3)
  - Current: WPA2 (psk2)
  - Consider WPA3 if devices support it

**Check current router password:**
```bash
./router-ssh.sh "grep root /etc/shadow"
```

Change router admin password if weak!

### 15. Specific GL.iNet Features to Check

**Features that may need reconfiguration:**
- [ ] VPN client (WireGuard/OpenVPN) - may not work in bridge mode
- [ ] VPN server - needs reconfiguration for new IP
- [ ] AdGuard Home / DNS filtering
- [ ] Tor functionality (if enabled)
- [ ] Repeater mode settings
- [ ] Tethering (eth3/USB) - currently active! (172.20.10.3)
- [ ] Guest portal / captive portal
- [ ] Scheduled WiFi on/off
- [ ] Parental controls

**Check what's enabled:**
```bash
./router-ssh.sh "uci show glconfig"
./router-ssh.sh "uci show adguardhome"
./router-ssh.sh "uci show openvpn"
./router-ssh.sh "uci show wireguard"
```

### 16. DNS Configuration

**After changes:**
- Main network clients → use main router's DNS
- Guest network clients → use this router's DNS (192.168.9.1)
  - This router forwards to upstream (main router)

**Verify DNS will work:**
- [ ] Check dnsmasq configuration
- [ ] Ensure DNS forwarding enabled
- [ ] Test DNS resolution after changes
- [ ] Check DNS leak protection rules (may interfere)

### 17. Cable Connection Verification

**Before configuration:**
- [ ] Verify cable is good (test with other device)
- [ ] Verify eth1 port is working (check link lights)
- [ ] Verify upstream switch/router port is active
- [ ] Test connection: `./router-ssh.sh "ethtool eth1"`

### 18. Configuration Validation Steps

**Before committing:**
1. [ ] Review all config changes with `uci changes`
2. [ ] Verify syntax with `uci show network`
3. [ ] Check no typos in WiFi passwords
4. [ ] Verify guest network subnet doesn't conflict
5. [ ] Test on single config file first (network only)

**After committing:**
1. [ ] Don't reboot immediately - test services first
2. [ ] Check if network interface comes up
3. [ ] Check if DHCP client gets IP
4. [ ] Verify firewall rules loaded
5. [ ] Test WiFi association before password change

### 19. Failure Scenarios & Recovery

**Scenario 1: No DHCP IP assigned**
- Recovery: Connect to guest WiFi (192.168.9.1)
- Or: Connect via static IP failsafe (192.168.8.1)

**Scenario 2: Can't access router at all**
- Recovery: Factory reset (hold button 10s)
- Or: Serial console access
- Or: tftp recovery mode (GL.iNet specific)

**Scenario 3: GL.iNet firmware reverts changes**
- Recovery: Disable GL.iNet services
- Or: Flash vanilla OpenWRT (loses GL.iNet features)

**Scenario 4: Guest can access LAN devices**
- Recovery: Firewall rules not working
- Fix: Add explicit IP block rules
- Test: Ping from guest to LAN device

**Scenario 5: No internet on guest**
- Recovery: Routing or NAT issue
- Fix: Check guest forwarding rules
- Fix: Check NAT rules for guest zone

### 20. Final Pre-Flight Questions

**Answer these before proceeding:**

1. **Do you have physical access to the router?** ___________
2. **What's your main network's subnet?** ___________
3. **Is there a DHCP server on the main network?** ___________
4. **Can you afford 30-60 min downtime?** ___________
5. **Do you have backup internet access?** ___________
6. **Have you documented current WiFi passwords?** ___________
7. **Have you chosen new WiFi passwords?** ___________
8. **Is anyone else using the network right now?** ___________
9. **Have you backed up the current config?** ___________
10. **Do you understand the rollback procedure?** ___________

## Recommended Approach

### Phase 1: Pre-Change (Safe)
1. Connect main network cable to eth1 (don't configure yet)
2. Test DHCP availability
3. Check for IP conflicts
4. Create backup
5. Document current state
6. Update .env with WiFi names/passwords

### Phase 2: Minimal Change Test
1. Enable guest network ONLY (don't touch main network yet)
2. Test guest WiFi works
3. Test guest isolation
4. If works → proceed to Phase 3

### Phase 3: Bridge Mode
1. Add static failsafe IP (192.168.8.1 as backup)
2. Change br-lan to DHCP
3. Disable LAN DHCP server
4. Commit and test (DON'T REBOOT YET)
5. Verify DHCP IP received
6. Test connectivity from main network

### Phase 4: WiFi Updates
1. Update WiFi SSIDs and passwords
2. Reload WiFi
3. Test main WiFi connection
4. Test guest WiFi connection

### Phase 5: Verification
1. Run verification script
2. Test all scenarios
3. Document new IPs
4. Reboot for final test

## Ready to Proceed?

Once you've reviewed this checklist and answered all questions, we can create a safe, incremental configuration script with automatic rollback capability.

**Next Steps:**
1. Review this checklist
2. Answer the pre-flight questions
3. Approve the phase-by-phase approach
4. Execute with monitoring and rollback safety
