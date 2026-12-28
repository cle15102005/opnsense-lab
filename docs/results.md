# Quantitative Test Results

## Scenario 1: Ansible IaC & XMLRPC HA Sync
- REST API policy push on `OPNsense-Master` (`192.168.8.10:8443`): **8/8 Aliases**, **16/16 Default-Deny Firewall Rules**, **3/3 Outbound Source NAT rules**, and **RFC 5424 Syslog target** applied (`status: OK`).
- XMLRPC HA Sync (`POST /api/core/hasync_status/restart_all`): **`{"status": "ok", "count": 12}`** (12 configuration sections synchronized over `172.16.0.1 -> 172.16.0.2:8443`).
- Backup verification (`192.168.8.11:8443`): `ALIAS_SYNC_CHECK` present on `OPNsense-Backup` (`True`, 20 total aliases).
- Evidence: `evidence/12_ansible_sync.log`, `evidence/02_fw_rules.log`, `evidence/13_nat_config.log`.

## Scenario 2: Segmentation, Isolation & Live Syslog/IDS Ingestion
- 4-Zone Isolation Matrix (`evidence/01_matrix_test.log`):
  - `WAN -> Firewall WebGUI (8443)`: **BLOCKED (PASS)**
  - `WAN -> Firewall SSH (22)`: **BLOCKED (PASS)**
  - `WAN -> LAN Admin-PC (10.10.20.10)`: **BLOCKED (PASS)**
  - `DMZ -> LAN Admin-PC (10.10.20.10)`: **BLOCKED (PASS)**
  - `DMZ -> Firewall WebGUI (8443)`: **BLOCKED (PASS)**
  - `LAN -> Firewall WebGUI (8443)`: **ALLOWED (PASS)**
  - `LAN -> WAN (192.168.100.10)`: **ALLOWED (PASS)**
  - *Lab note:* Because simulated `net-wan` uses `192.168.100.0/24` (an RFC1918 subnet), `Block DMZ -> ALIAS_RFC1918` also blocks DMZ-to-simulated-WAN traffic unless narrowed to internal VLANs (`10.10.0.0/16`).
- Real-time Syslog (`opnsense-master.lab.local` -> TCP `1514` -> Grafana Alloy `v1.22.0` -> Loki `3.7.1`): **4 live streams** ingested (`host="opnsense-master.lab.local"`, `job="opnsense-syslog"`).
- Suricata IDS & CARP alert pipeline verified via RFC 5424 ingestion (`app="suricata"`, `app="filterlog"`, `app="kernel"`).

## Scenario 3: CARP & pfsync Failover
- Baseline state: All 4 CARP VIPs (`192.168.100.1` VHID 1, `10.10.10.1` VHID 10, `10.10.20.1` VHID 20, `10.10.30.1` VHID 30) verified **`MASTER`** (`freq 1/0`) on `OPNsense-Master` and **`BACKUP`** (`freq 1/100`) on `OPNsense-Backup`.
- Test probe: `ping -i 0.2 -c 60 192.168.100.10` from `Admin-PC` (VLAN 20 `10.10.20.10`) through OPNsense HA to `WAN-Attacker` (`192.168.100.10`) with hard power-off of `OPNsense-Master` mid-stream.
- **Measured CARP convergence time:** **`~3.0 s`** (matches theoretical `3 x advbase` = `3 x 1 s`).
- **ICMP packets dropped during failover:** **`15 / 60`** (`seq 14 -> seq 30` gap at `0.2 s` interval; **45/60 received**, RTT min/avg/max = **`6.35 / 37.81 / 339.29 ms`**).
- **Backup promotion:** All 4 CARP VIPs on `OPNsense-Backup` automatically transitioned `BACKUP -> MASTER` and resumed forwarding with zero manual intervention.
- Evidence: `evidence/11_carp_status.log`, `evidence/11_failover_ping.log`, `evidence/11_failover_admin_console.png`.

## Scenario 4: Keycloak OIDC SSO, Observability & TOTP 2FA
- OPNsense WebGUI (`TCP 8443`): Native `Local + Timebased One Time Password` server (`Local_TOTP`) configured with enrolled `admin-fw` account.
- Keycloak `26.8.2` (`-Xmx768m`): Auto-imported `docker/sso/realm.json` (`opnsense-lab` realm, password complexity policy, `grafana` OIDC client, `grafana-admin` and `demo-viewer` roles); OIDC discovery returned **`200 OK`** (`issuer: http://sso.lab.local:8080/realms/opnsense-lab`, dynamic backchannel enabled).
- Prometheus `v3.16.0` (`/-/ready` OK) & Grafana `13.3.2` (`/api/health` database `ok`): Auto-provisioned Prometheus + Loki datasources, 4-panel OPNsense dashboard, and Loki-based CARP failover alert rule.
