# Network Isolation Testing Guide

## Quick Test Results

✅ **Router connectivity:** Working (can ping 192.168.33.1)
✅ **Firewall rules:** Guest traffic → `forward_guest` → `handle_reject`
⏳ **Guest devices:** None connected yet (ready for testing)

---

## Test Method 1: Using a Phone/Laptop (Easiest)

### Step 1: Connect to Guest WiFi

**Connect device to:**
- SSID: `Guest-Network`
- Password: `change_guest_password`

**Check IP address:**
- Should be: `172.16.9.x` (between 100-250)
- Gateway: `172.16.9.1`

### Step 2: Test Internet Access ✓ (Should Work)

```bash
# From terminal/cmd on guest device:
ping 8.8.8.8
ping google.com
curl https://ifconfig.me  # Should show your public IP
```

**Expected:** ✅ All should work (internet access)

### Step 3: Test LAN Isolation ✗ (Should Fail)

```bash
# Try to ping main network devices:
ping 192.168.33.1      # Main router → Should TIMEOUT
ping 192.168.33.151    # Your PC → Should TIMEOUT
ping 192.168.33.123    # GL.iNet router → Should TIMEOUT

# Try to access router management:
ssh root@172.16.9.1    # Should TIMEOUT or REFUSE
curl http://172.16.9.1 # Should TIMEOUT
```

**Expected:** ✗ All should fail (blocked by firewall)

### Step 4: Test Router Management Block ✗ (Should Fail)

```bash
# Try accessing router via any IP:
ssh root@172.16.9.1
ssh root@192.168.33.123
ping 172.16.9.1
```

**Expected:** ✗ All should fail (guest can't manage router)

---

## Test Method 2: From Router Console

### Connect to Router

```bash
ssh root@192.168.33.123  # or 172.16.8.1
# Password: dupadupa123
```

### Test 1: Router Connectivity

```bash
# Router should reach main network
ping -c 3 192.168.33.1     # ✓ Should work
ping -c 3 192.168.33.151   # ✓ Should work (your PC)
ping -c 3 8.8.8.8          # ✓ Should work (internet)
```

### Test 2: Check Guest Network Status

```bash
# Check guest interface
ip addr show br-guest
# Should show: 172.16.9.1/24

# Check connected devices
cat /tmp/dhcp.leases | grep 172.16.9
# Shows guest devices (if any connected)
```

### Test 3: Check Firewall Rules

```bash
# View guest forward rules
nft list chain inet fw4 forward | grep -A 10 guest

# Should show something like:
# iifname "br-guest" jump forward_guest
# → forward_guest chain → REJECT

# Check NAT rules
nft list chain inet fw4 srcnat | grep guest
# Should show masquerade rule for 172.16.9.0/24
```

### Test 4: Monitor Live Traffic

```bash
# Watch firewall logs in real-time
logread -f | grep -E 'guest|172.16.9'

# In another terminal, try connecting guest device
# You should see connection attempts and blocks
```

### Test 5: Check iptables (if using legacy)

```bash
# List all firewall rules
iptables -L -v -n | grep guest

# Check NAT rules
iptables -t nat -L -v -n | grep 172.16.9

# Should show MASQUERADE rule for guest subnet
```

---

## Test Method 3: Simulated Guest with Network Namespace

### Create Virtual Guest Device

```bash
# SSH to router first
ssh root@192.168.33.123

# Create network namespace to simulate guest
ip netns add guest_test
ip link add veth0 type veth peer name veth1
ip link set veth1 netns guest_test
brctl addif br-guest veth0
ip link set veth0 up
ip netns exec guest_test ip link set lo up
ip netns exec guest_test ip link set veth1 up
ip netns exec guest_test ip addr add 172.16.9.200/24 dev veth1
ip netns exec guest_test ip route add default via 172.16.9.1
```

### Test from Virtual Guest

```bash
# Test internet (should work)
ip netns exec guest_test ping -c 3 8.8.8.8
# Expected: ✓ Success

# Test LAN access (should fail)
ip netns exec guest_test ping -c 3 -W 2 192.168.33.1
# Expected: ✗ Timeout or unreachable

# Test router access (should fail)
ip netns exec guest_test ping -c 3 -W 2 192.168.33.123
# Expected: ✗ Timeout or unreachable

# Test DNS
ip netns exec guest_test nslookup google.com 172.16.9.1
# Expected: ✓ Should work (DNS allowed)
```

### Cleanup

```bash
ip netns del guest_test
ip link del veth0
```

---

## Test Method 4: Traffic Monitoring

### Monitor Guest Traffic

```bash
# SSH to router
ssh root@192.168.33.123

# Monitor guest interface traffic
tcpdump -i br-guest -n
# Connect guest device and watch traffic
```

### Check What Gets Blocked

```bash
# Watch firewall drops
logread -f | grep DROP

# Or with nftables
nft monitor trace
```

### Check NAT Translations

```bash
# Show active connections
conntrack -L | grep 172.16.9
# Should show NAT translations for guest traffic
```

---

## Expected Test Results Summary

### ✅ Should Work (Guest → Internet)

| Test | Source | Destination | Expected Result |
|------|--------|-------------|-----------------|
| Ping internet | 172.16.9.x | 8.8.8.8 | ✓ Success |
| HTTPS | 172.16.9.x | google.com:443 | ✓ Success |
| DNS query | 172.16.9.x | 172.16.9.1:53 | ✓ Success |
| HTTP | 172.16.9.x | any website | ✓ Success |

### ✗ Should Fail (Guest → LAN)

| Test | Source | Destination | Expected Result |
|------|--------|-------------|-----------------|
| Ping LAN | 172.16.9.x | 192.168.33.1 | ✗ Timeout |
| Ping PC | 172.16.9.x | 192.168.33.151 | ✗ Timeout |
| Ping router | 172.16.9.x | 192.168.33.123 | ✗ Timeout |
| SSH router | 172.16.9.x | 172.16.9.1:22 | ✗ Timeout/Reject |
| HTTP router | 172.16.9.x | 172.16.9.1:80 | ✗ Timeout/Reject |
| Access LAN share | 172.16.9.x | 192.168.33.x:445 | ✗ Timeout |

### ✅ Should Work (Main Network)

| Test | Source | Destination | Expected Result |
|------|--------|-------------|-----------------|
| Ping router | 192.168.33.151 | 192.168.33.123 | ✓ Success |
| Ping failsafe | 192.168.33.151 | 172.16.8.1 | ✓ Success |
| SSH router | 192.168.33.151 | 192.168.33.123:22 | ✓ Success |
| Ping internet | 192.168.33.151 | 8.8.8.8 | ✓ Success |

---

## Automated Test Script

Run the automated test:

```bash
chmod +x test-isolation.sh
./test-isolation.sh
```

Or manually run quick tests:

```bash
# From your PC
ping 192.168.33.123  # Router main IP
ping 172.16.8.1      # Router failsafe IP

# Both should work from main network!
```

---

## Troubleshooting Tests

### Guest CAN Access LAN (Problem!)

**Check firewall:**
```bash
ssh root@192.168.33.123
uci show firewall.@zone[2]
# Should show: masq='1', forward='REJECT'

# Check forwarding rules
uci show firewall | grep -A 5 forwarding
# Should NOT show: guest → lan
```

**Fix:**
```bash
uci set firewall.@zone[2].forward='REJECT'
uci set firewall.@zone[2].masq='1'
uci commit firewall
/etc/init.d/firewall restart
```

### Guest Has No Internet (Problem!)

**Check guest interface:**
```bash
ip addr show br-guest
# Should show: 172.16.9.1/24

uci show network.guest
# Should show: disabled='0'
```

**Check NAT:**
```bash
nft list chain inet fw4 srcnat
# Should show masquerade for 172.16.9.0/24
```

**Check DNS:**
```bash
# Guest should use router DNS
cat /etc/config/dhcp | grep -A 5 'guest'
# Should show DHCP enabled
```

---

## Real-World Testing Checklist

### Minimum Tests (Quick Validation)

- [ ] Connect phone to Guest WiFi
- [ ] Check got IP 172.16.9.x
- [ ] Can browse websites (internet works)
- [ ] Cannot ping 192.168.33.1 (LAN blocked)
- [ ] Cannot access router at 172.16.9.1 (management blocked)

### Complete Tests (Full Validation)

- [ ] Guest → Internet: HTTP/HTTPS works
- [ ] Guest → Internet: DNS works
- [ ] Guest → Internet: Ping works
- [ ] Guest → LAN: Ping fails (all devices)
- [ ] Guest → Router: SSH fails
- [ ] Guest → Router: HTTP fails
- [ ] Guest → Router: Ping fails
- [ ] Main → Router: All access works
- [ ] Main → LAN: All access works
- [ ] Guest → Guest: Isolated (can't see other guests)

### Advanced Tests (Security Audit)

- [ ] Port scan from guest: `nmap 192.168.33.1` (should timeout)
- [ ] Try alternate IPs: Failsafe IP should also be blocked
- [ ] Try IPv6 if enabled: Should also be isolated
- [ ] Check for DNS leaks
- [ ] Verify NAT is working (check public IP same as main)
- [ ] Test bandwidth (no unusual bottlenecks)

---

## Visual Confirmation

### Good Indicators ✓

**From guest device:**
```
$ ping 8.8.8.8
64 bytes from 8.8.8.8: icmp_seq=1 ttl=117 time=12.3 ms  ← Good!

$ ping 192.168.33.1
Request timeout for icmp_seq 0  ← Good! (blocked)

$ ssh root@172.16.9.1
ssh: connect to host 172.16.9.1 port 22: Operation timed out  ← Good! (blocked)
```

**From main network device:**
```
$ ping 192.168.33.123
64 bytes from 192.168.33.123: icmp_seq=1 ttl=64 time=1.2 ms  ← Good!

$ ping 172.16.8.1
64 bytes from 172.16.8.1: icmp_seq=1 ttl=64 time=0.8 ms  ← Good!

$ ssh root@192.168.33.123
Connected!  ← Good!
```

### Bad Indicators ✗ (Need fixing)

**From guest device:**
```
$ ping 192.168.33.1
64 bytes from 192.168.33.1: icmp_seq=1  ← BAD! Guest can reach LAN

$ ssh root@172.16.9.1
Connected!  ← BAD! Guest can manage router

$ ping 192.168.33.151
64 bytes from 192.168.33.151  ← BAD! Guest can reach PC
```

If you see any of the "bad" results, firewall needs fixing!

---

## Next Steps

1. **Connect a test device to Guest WiFi**
2. **Verify it gets 172.16.9.x IP**
3. **Test internet works, LAN blocked**
4. **If all works → Configuration successful!** ✅

**Ready to test?** Connect a device to `Guest-Network` and let me know the results!
