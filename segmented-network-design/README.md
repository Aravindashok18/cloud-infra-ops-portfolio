# Segmented Small-Office Network Design

Cisco Packet Tracer | VLANs | DHCP | NAT | ACLs

A 3-department office network — Sales, Engineering, and Finance — with
inter-VLAN routing, per-department DHCP scopes, static NAT for a public-facing
web server, and ACLs that restrict cross-department access to only what's
required.

## Topology

```
                      ISP / Internet
                            │
                     ┌──────▼──────┐
                     │   Router0   │  (NAT, inter-VLAN routing, DHCP relay)
                     │  Gi0/0 (WAN)│
                     │  Gi0/1 (LAN, router-on-a-stick, trunk to Switch0)
                     └──────┬──────┘
                            │ trunk (802.1Q)
                     ┌──────▼──────┐
                     │   Switch0   │  (core, VLAN trunking)
                     └──┬───┬───┬──┘
             ┌──────────┘   │   └──────────┐
       ┌─────▼─────┐  ┌─────▼─────┐  ┌─────▼─────┐
       │  VLAN 10   │  │  VLAN 20   │  │  VLAN 30   │
       │  Sales     │  │ Engineering│  │  Finance   │
       │ 10.10.10.0/24  10.10.20.0/24  10.10.30.0/24│
       └────────────┘  └────────────┘  └────────────┘
                                              │
                                        ┌─────▼─────┐
                                        │  Server0   │  (public web server,
                                        │ 10.10.30.10│   static NAT to public IP)
                                        └────────────┘
```

## VLAN plan

| VLAN | Department | Subnet | Gateway (sub-interface) |
|---|---|---|---|
| 10 | Sales | 10.10.10.0/24 | 10.10.10.1 (Gi0/1.10) |
| 20 | Engineering | 10.10.20.0/24 | 10.10.20.1 (Gi0/1.20) |
| 30 | Finance | 10.10.30.0/24 | 10.10.30.1 (Gi0/1.30) |

Inter-VLAN routing uses router-on-a-stick: a single trunk link from Router0 to
Switch0, with a dot1Q sub-interface per VLAN on the router.

## DHCP scopes

| Pool | Network | Default gateway | DNS | Excluded |
|---|---|---|---|---|
| SALES-POOL | 10.10.10.0/24 | 10.10.10.1 | 8.8.8.8 | 10.10.10.1–10.10.10.10 |
| ENG-POOL | 10.10.20.0/24 | 10.10.20.1 | 8.8.8.8 | 10.10.20.1–10.10.20.10 |
| FIN-POOL | 10.10.30.0/24 | 10.10.30.1 | 8.8.8.8 | 10.10.30.1–10.10.30.10 |

## NAT

Static NAT maps the Finance-subnet web server (`10.10.30.10`) to a public IP so
it's reachable from the internet without exposing the rest of the Finance VLAN.
All other outbound traffic uses PAT (NAT overload) on the router's WAN interface.

## ACLs — cross-department isolation

Goal: Sales and Engineering can reach the public web server, but neither can
reach anything else inside Finance; Finance can reach everything (needs access
to shared resources in both other departments).

```
! Applied inbound on Router0 Gi0/1.30 (Finance sub-interface)
access-list 130 permit tcp any host 10.10.30.10 eq 80
access-list 130 permit tcp any host 10.10.30.10 eq 443
access-list 130 deny ip 10.10.10.0 0.0.0.255 10.10.30.0 0.0.0.255
access-list 130 deny ip 10.10.20.0 0.0.0.255 10.10.30.0 0.0.0.255
access-list 130 permit ip any any
```

Full device configs (`router0.cfg`, `switch0.cfg`) are in [`configs/`](configs/)
as plain-text Cisco IOS config exports — import them into Packet Tracer via the
CLI on each device, or open [`office-network.pkt`](office-network.pkt) directly
if you have the Packet Tracer file (add your own `.pkt` export here; it's a
binary format that isn't authored as text).

## Validation

Tested from end devices in each VLAN using Packet Tracer's simulation mode:

- `ping` between two hosts in the same VLAN — succeeds
- `ping` from Sales/Engineering to a Finance host other than the web server —
  blocked by ACL 130, confirmed via `traceroute` showing the drop at Router0
- `ping`/`http get` from Sales/Engineering to the Finance web server — succeeds
- Simulated link failure (disabling the Switch0–Router0 trunk) — all inter-VLAN
  traffic stops as expected, confirming the router is the only path between VLANs
  (no redundant path was designed for this office size)
