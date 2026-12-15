# OPNsense HA Firewall Lab

High-availability OPNsense firewall lab with 802.1Q VLAN segmentation, CARP/pfsync failover, Ansible automation, centralized logging/metrics, and OIDC SSO.

## Architecture

- **Firewall HA:** 2x OPNsense 26.1.11 (`em0` WAN, `em1` 802.1Q Trunk, `em2` SYNC) using CARP, `pfsync`, and XMLRPC sync on TCP 8443.
- **Network Segmentation:**
  - `WAN` (`192.168.100.0/24`): Master `.2`, Backup `.3`, CARP VIP `.1` (VHID 1), `WAN-Attacker` `.10`
  - `VLAN 10 — DMZ` (`10.10.10.0/24`): Master `.2`, Backup `.3`, CARP VIP `.1` (VHID 10), `DMZ-Web` `.10`
  - `VLAN 20 — LAN` (`10.10.20.0/24`): Master `.2`, Backup `.3`, CARP VIP `.1` (VHID 20), `Admin-PC` `.10`, `Mon-Stack` `.20`
  - `VLAN 30 — WiFi` (`10.10.30.0/24`): Master `.2`, Backup `.3`, CARP VIP `.1` (VHID 30), DHCP `.50–.100`
  - `SYNC` (`172.16.0.0/30`): Master `.1`, Backup `.2`
- **Monitoring & Identity (`Mon-Stack`, `10.10.20.20`):**
  - Logging: Grafana Loki `3.7.1` + Grafana Alloy `v1.22.0` (Syslog RFC 5424 TCP/UDP `1514`, 180-day retention)
  - Metrics: Prometheus `v3.16.0` + Grafana `13.3.2`
  - SSO: Keycloak `26.8.2` (OIDC native integration with Grafana)

## Automation Boundary

- **Manual / OVA Bootstrap:** VirtualBox NICs (`82545EM`, Promiscuous Mode: Allow All), Hardware Offloading disabled, base interface/VLAN assignment, CARP/pfsync/XMLRPC bootstrap, WebGUI port `8443`, TOTP 2FA, Suricata IDS (`Enable Eve syslog output`).
- **Automated (Ansible `oxlorg.opnsense`):** Aliases, Default-Deny firewall rules, NAT/Port Forward, Syslog targets, and XMLRPC HA sync trigger.
- **Automated (Docker Compose):** Loki, Alloy, Prometheus, Grafana, and Keycloak stacks.

## Quick Start

1. Provision the 7 VirtualBox VMs on the host machine:
   ```powershell
   .\scripts\create_vms.ps1 -VmRoot "D:\VMs\opnsense-lab" -OpnsenseIso "<path-to-opnsense.iso>" -AlpineIso "<path-to-alpine.iso>"
   ```
2. Complete the base OPNsense HA bootstrap in [docs/ha.md](docs/ha.md) and configure 802.1Q VLANs on Alpine clients via `scripts/vlan.sh`.
3. Copy `.env.example` to `.env`, populate credentials, and install the pinned Ansible collection:
   ```bash
   ansible-galaxy collection install -r ansible/requirements.yml
   ```
4. Verify API-to-XMLRPC sync, then apply full firewall, NAT, and syslog policy:
   ```bash
   ansible-playbook -i ansible/inventory.yml ansible/test_sync.yml
   ansible-playbook -i ansible/inventory.yml ansible/site.yml
   ```
5. Configure VLAN 20 and launch all monitoring and SSO stacks on `Mon-Stack`:
   ```bash
   sudo bash scripts/monstack.sh
   ```
6. Run zone verification and CARP failover tests:
   ```bash
   bash scripts/verify.sh lan
   bash scripts/failover.sh 192.168.100.1 30
   ```

## Diagrams & Documentation

- [diagrams/topology.drawio](diagrams/topology.drawio) — Full HA and 802.1Q VLAN network topology.
- [docs/ha.md](docs/ha.md) — Manual OPNsense HA, Suricata IDS, and TOTP 2FA bootstrap checklist.
- [docs/tcvn.md](docs/tcvn.md) — TCVN 11930:2017 Level 2–3 compliance matrix.
- [docs/results.md](docs/results.md) — Quantitative test results template.
