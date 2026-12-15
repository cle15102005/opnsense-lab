# OPNsense HA Bootstrap Checklist

Manual baseline steps performed once prior to running `ansible/site.yml`.

## 1. Base System & VirtualBox Offloading (Both Nodes)
1. Assign interfaces: `em0` = WAN, `em1` = LAN trunk, `em2` = SYNC.
2. **Interfaces -> Settings:** disable Hardware CRC, TSO, and LRO offloading (required for VirtualBox `82545EM` virtual NICs).
3. **System -> Settings -> Administration:**
   - Protocol: `HTTPS`, TCP Port: `8443`
   - Disable HTTP redirect (avoids port 80/443 conflict with DMZ Port Forward)
   - Enable SSH (key-based or restricted to `Admin-PC`)
4. **System -> Access -> Users:** create `admin-fw` and `ansible-api` (generate REST API key/secret), disable default `root` password login if replaced.

## 2. 802.1Q VLANs & Interface IPs
Create VLANs on parent `em1` (both nodes):
- `vlan10` (Tag 10, DMZ): Master `10.10.10.2/24`, Backup `10.10.10.3/24`
- `vlan20` (Tag 20, LAN): Master `10.10.20.2/24`, Backup `10.10.20.3/24`
- `vlan30` (Tag 30, WiFi): Master `10.10.30.2/24`, Backup `10.10.30.3/24`
- `WAN` (`em0`): Master `192.168.100.2/24`, Backup `192.168.100.3/24`
- `SYNC` (`em2`): Master `172.16.0.1/30`, Backup `172.16.0.2/30`

## 3. CARP VIPs, pfsync & XMLRPC Sync
1. **Interfaces -> Virtual IPs -> Settings** (create on Master; synced to Backup with `advskew=100`):
   - WAN: `192.168.100.1/24` (VHID `1`, `advbase=1`, Master `advskew=0`, Backup `advskew=100`)
   - DMZ: `10.10.10.1/24` (VHID `10`)
   - LAN: `10.10.20.1/24` (VHID `20`)
   - WiFi: `10.10.30.1/24` (VHID `30`)
2. **System -> High Availability -> Settings (Master):**
   - Enable `pfsync` on `SYNC`, peer IP `172.16.0.2`
   - XMLRPC Sync: Remote IP `172.16.0.2`, Port `8443`, enable Firewall, Aliases, NAT, Virtual IPs, DHCP, Unbound, Syslog
3. **Backup node:** enable `pfsync` on `SYNC` (peer IP `172.16.0.1`), leave XMLRPC target empty.

## 4. Internal Infrastructure Services
1. **NTP (`UDP 123`):** enable Network Time on DMZ, LAN, WiFi interfaces.
2. **DHCP (VLAN 30 WiFi):** configure Kea DHCP / Dnsmasq pool `10.10.30.50–10.10.30.100`, Gateway `10.10.30.1`, DNS `10.10.30.1`.
3. **Unbound DNS Overrides:**
   - `grafana.lab.local` -> `10.10.20.20`
   - `sso.lab.local` -> `10.10.20.20`
4. **Port Forward (DNAT):** WAN VIP `192.168.100.1` TCP `80,443` -> `10.10.10.10` (`DMZ-Web`).

## 5. Telemetry, IDS & MFA
1. **Prometheus Exporter:** install plugin `os-node_exporter`, listen on VLAN 20 IP port `9100`.
2. **Suricata IDS:** *Services -> Intrusion Detection -> Administration -> Settings*:
   - Enable IDS mode (do not enable IPS inline on VirtualBox NICs)
   - Interfaces: `WAN`, `DMZ`
   - Check **`Enable Eve syslog output`** and **`Enable syslog alerts`**
   - Download & enable `ET Open` rulesets
3. **TOTP 2FA:** *System -> Access -> Servers* -> add Local + Timebased One Time Password server, enroll `admin-fw` token.
