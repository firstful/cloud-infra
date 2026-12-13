# Network Lanes (VLAN + Subnet + SSID plan)

Reed's "lane" model: **each lane = VLAN (L2 tag) + subnet/gateway/DHCP (L3) + optional SSID(s)**. OPNsense is the L3/firewall boundary between lanes; UniFi maps SSIDs to VLAN networks; managed switches carry tagged/untagged VLANs by port role.

## Planned lanes

| Lane | SSID(s) | VLAN ID | Subnet | Gateway/DHCP (OPNsense) | Notes |
|---|---|---:|---|---|---|
| Homelab | (wired/mgmt; default WiFi as-is until migrated) | 1 (native/untagged) | `192.168.1.0/24` | `192.168.1.1` | Existing flat LAN. Infra lives here today. |
| Work | `Sutliffisolated` | 10 | `192.168.10.0/24` | `192.168.10.1` | Planned |
| Personal | `sutliffsecure` | 20 | `192.168.20.0/24` | `192.168.20.1` | Planned |
| Guest | `sutliffguest` | 30 | `192.168.30.0/24` | `192.168.30.1` | Planned; client isolation recommended |
| IoT (trusted) | `sutliffIOT` | 40 | `192.168.40.0/24` | `192.168.40.1` | Planned |
| IoT Sketchy | `PaperTiger 2.4g`, `PaperTiger 5g` | 44 | `192.168.44.0/24` | `192.168.44.1` | **Implemented 2026-11-29** (UniFi SSID→VLAN44, OPNsense igb0_vlan44, DHCP .10-.254, fw pass→WAN/reject→LAN, tagged DHCP smoke passed) |

## Firewall intent (default, confirm per lane)

- Lane → WAN: allow (NAT via OPNsense automatic outbound).
- Lane → other lanes: deny by default.
- Lane → Homelab (VLAN 1): deny by default; add narrow allow rules only for specific services when needed.
- Guest / IoT Sketchy: WiFi client isolation on; no inbound from other lanes.

## Switch port roles

- **Trunk/uplink/AP ports:** PVID = native/mgmt VLAN (usually 1), untagged in VLAN 1, **tagged** for every VLAN carried (44 now; 10/20/30/40 as rolled out).
- **Access port (single device, one lane):** PVID = lane VLAN, untagged in that lane, not a member of other lane VLANs (except mgmt as needed).
- Never make all VLANs untagged on all ports — that collapses isolation.

## Implementation status / notes

- **PaperTiger/VLAN44:** live. Topology recorded in `reeds/homelab-docs` `architecture/network-topology.md` §6 (commit `a2f4ead`).
- **DGS-1100-08P (80:26:89:f5:55:bb, 192.168.1.6):** 2026-11-29 found `ds_PVID=[0,0,0,0,0,0,0,0]` with 802.1Q enabled — invalid ingress PVID caused empty FDB despite link up. Fixed via CGI `q_vlan_set_pvid.cgi` to `PVID=1` on all ports and saved. Read-back confirmed.
- **dlink-switch-manager / cloud-infra switches desired state:** desired-state branch exists (`switches-desired-state`); reconcile switch config there once lane port map is decided. Do not hand-edit the switch outside desired state long-term.
- **OPNsense/UniFi on-prem config is not in cloud-infra OpenTofu today** (cloud-infra is OCI + Cloudflare, zero-spend). This doc is the planning/source-of-truth artifact for lane rollout; topology details live in homelab-docs.

## Rollout checklist (per new lane)

1. Confirm VLAN ID, subnet, gateway, DHCP range, SSID name, firewall intent.
2. OPNsense: add VLAN on parent, assign interface + static IP, DHCP scope, firewall rules (guarded apply/rollback).
3. UniFi: create Network (VLAN ID), bind SSID(s).
4. Switch: add VLAN; tag on trunk/AP/uplink ports; set access-port PVID/untagged membership as needed.
5. Smoke: tagged DHCP from test interface/client gets expected subnet; confirm isolation rules.
6. Record in homelab-docs topology + update this doc.
