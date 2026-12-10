# Build guide

## Devices to place in Packet Tracer
| Device | Model | Count |
|---|---|---|
| R1, ISP | ISR 2911 (or 2901) | 2 |
| SW1, SW2 | 2960-24TT | 2 |
| PCs | PC-PT | Office ×2, Sales ×2, Warehouse ×2 |
| Guest PC | PC-PT on SW1 Fa0/19 | ×1 |
| Servers | Server-PT | NW-DC01/DNS (VLAN 50), "Internet" server (behind ISP) |

**Simplification in my build:** one wired *Guest-PC* on the guest port (SW1 Fa0/19) instead of wireless access points and a laptop. It tests the same guest VLAN, DHCP pool and ACL. Wireless access points are an optional extension.

## Cabling
| From | To | Cable |
|---|---|---|
| ISP Gi0/0 | R1 Gi0/1 | Copper straight-through |
| ISP Gi0/1 | Internet server Fa0 | Copper straight-through |
| R1 Gi0/0 | SW1 Gi0/1 | Copper straight-through |
| SW1 Gi0/2 | SW2 Gi0/1 | Copper cross-over (or straight, auto-MDIX) |
| PCs/servers/APs | Access ports per README | Copper straight-through |

## Order of configuration
1. **ISP** ([ISP.txt](../configs/ISP.txt)) + Internet server
2. **SW1, SW2**: VLANs and trunks first, then access ports, then security features
3. **R1**: subinterfaces → DHCP → NAT → ACLs → SSH
4. PCs: *Desktop › IP Configuration › DHCP*; servers static
5. Run the [test plan](test-plan.md)

Tip: paste config blocks into the CLI tab. Packet Tracer may ask for the RSA key size interactively; answer `2048`.

## Why these design choices
| Choice | Reason |
|---|---|
| Router-on-a-stick | Small company, one router; with growth a Layer 3 switch would route between VLANs instead |
| Native VLAN 999 without users | Prevents VLAN-hopping attacks using double tagging |
| Unused ports shut down in VLAN 998 | Nobody can plug in and land in a production VLAN |
| Port-security max 2 (PC + IP phone), sticky, *restrict* | Stops unknown devices without taking the port down for the user; violations are logged |
| BPDU Guard on access ports | A user's mini-switch can't create a loop or become root bridge |
| DHCP snooping | A rogue DHCP server (e.g. a home router) can't hand out wrong gateways |
| SSH only, only from Office VLAN | Telnet sends passwords in clear text; management restricted to IT |
| Guest DNS = public | Guests never need internal names and can't query the internal DNS |
