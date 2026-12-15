# Quantitative Test Results

## Scenario 1: Ansible IaC & XMLRPC HA Sync
- Playbook execution time: `TBD s`
- Idempotency check (second run `changed=0`): `TBD`
- XMLRPC sync to Backup verified: `TBD`

## Scenario 2: Segmentation, Isolated Attack & IDS Logging
- `verify.sh` allowed/blocked matrix pass rate: `TBD`
- Suricata IDS alerts triggered (`nmap`, HTTP payload): `TBD`
- End-to-end log latency (OPNsense -> Alloy -> Loki): `TBD s`

## Scenario 3: CARP & pfsync Failover
- ICMP failover duration (Master hard power-off): `TBD s`
- ICMP packets dropped: `TBD`
- Active TCP transfer (`iperf3`) survived failover via `pfsync`: `TBD`
- Grafana CARP failover alert latency: `TBD s`

## Scenario 4: Keycloak OIDC SSO & TOTP 2FA
- OPNsense TOTP 2FA login verified: `TBD`
- Grafana OIDC login (`grafana-admin` / `demo-viewer` RBAC) verified: `TBD`
