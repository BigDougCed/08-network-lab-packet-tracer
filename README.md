# 08 – Network Lab (Cisco Packet Tracer)

> 🇩🇪 **Kurzfassung:** Firmennetz der fiktiven *NordLicht Handel GmbH* in **Cisco Packet Tracer**: 6 VLANs (Büro, Vertrieb, Lager, Gäste, Server, Management), Inter-VLAN-Routing (Router-on-a-Stick), DHCP, NAT ins Internet, ACLs (Gäste-WLAN und Lager vom Büronetz getrennt), Port-Security, DHCP-Snooping und SSH-Zugang. Dazu **4 dokumentierte Fehlerszenarien** mit Analyse per `show`-Befehlen. Alle Konfigurationen liegen als Textdateien im Repo.

## 🗺️ Topology
```
                        [ ISP ]──[ "Internet" server 198.51.100.10 ]
                           │ 203.0.113.1/30
                           │
                   G0/1 203.0.113.2/30 (NAT outside)
                        [ R1 ]  router-on-a-stick, DHCP, NAT, ACLs
                   G0/0 │ 802.1Q trunk (native VLAN 999)
                        │
               Gi0/1 [ SW1 ] Gi0/2 ───── trunk ───── Gi0/1 [ SW2 ]
               (office floor)                      (warehouse)
        ┌──────┬───────┼─────────┬──────┐         ┌──────┴──────┐
     Fa0/1-8 Fa0/9-16 Fa0/17-18 Fa0/19  Fa0/20-24   Fa0/1-12   Fa0/13
     Office  Sales    Servers   Guest   unused     Warehouse   Guest AP
     VLAN10  VLAN20   VLAN50    AP V40  (shut)     VLAN30      VLAN40
```

## 📋 Addressing plan
| VLAN | Name | Subnet | Gateway (R1) | DHCP range | Notes |
|---|---|---|---|---|---|
| 10 | OFFICE | 10.20.10.0/24 | 10.20.10.1 | .21–.254 | Management, Accounting, IT |
| 20 | SALES | 10.20.20.0/24 | 10.20.20.1 | .21–.254 | |
| 30 | WAREHOUSE | 10.20.30.0/24 | 10.20.30.1 | .21–.254 | No access to VLAN 10 |
| 40 | GUEST | 10.20.40.0/24 | 10.20.40.1 | .21–.254 | Internet only, public DNS |
| 50 | SERVERS | 10.20.50.0/24 | 10.20.50.1 | static | DC01 / DNS 10.20.50.10 |
| 99 | MGMT | 10.20.99.0/24 | 10.20.99.1 | static | SW1 .2, SW2 .3, SSH only from VLAN 10 |
| 998 | PARKING | – | – | – | Unused ports |
| 999 | NATIVE | – | – | – | Native VLAN on trunks, carries no users |

## ⚙️ Configurations
| Device | File | Highlights |
|---|---|---|
| R1 (ISR 2911) | [configs/R1.txt](configs/R1.txt) | Subinterfaces, DHCP pools, NAT overload, ACLs `GUEST-IN` and `WAREHOUSE-IN`, SSH |
| SW1 (2960) | [configs/SW1.txt](configs/SW1.txt) | VLANs, trunks, port-security, PortFast + BPDU Guard, DHCP snooping, unused ports shut |
| SW2 (2960) | [configs/SW2.txt](configs/SW2.txt) | Warehouse access ports, guest AP port |
| ISP | [configs/ISP.txt](configs/ISP.txt) | Simulated provider + "internet" server |

Build guide: [docs/build-guide.md](docs/build-guide.md) · Test plan: [docs/test-plan.md](docs/test-plan.md)

## 🔍 Troubleshooting scenarios
| # | Symptom | Cause | Key commands |
|---|---|---|---|
| [T1](docs/troubleshooting.md#t1--new-sales-pc-gets-169254xx) | New Sales PC gets 169.254.x.x | Port left in VLAN 1 / VLAN missing on trunk | `show vlan brief`, `show interfaces trunk` |
| [T2](docs/troubleshooting.md#t2--warehouse-has-no-internet-everything-internal-works) | Warehouse has no internet, internal works | `ip nat inside` missing on subinterface | `show ip nat translations`, `show run int g0/0.30` |
| [T3](docs/troubleshooting.md#t3--port-dead-after-someone-plugged-in-a-small-switch) | Port dead after someone plugged in a small switch | Port-security / BPDU Guard → err-disabled | `show interfaces status err-disabled`, `show port-security int` |
| [T4](docs/troubleshooting.md#t4--websites-dont-load-but-ping-to-an-ip-works) | Ping to IP works, websites don't load | Wrong DNS server in DHCP pool | `ipconfig /all`, `show run \| sec dhcp` |

## ✅ Proof
- [ ] Topology screenshot → `screenshots/topology.png`
- [ ] `show vlan brief` on SW1 → `screenshots/show-vlan.png`
- [ ] `show ip nat translations` after browsing → `screenshots/nat.png`
- [ ] Guest PC: ping to 10.20.10.x fails, web page on 198.51.100.10 works → `screenshots/guest-acl.png`
- [ ] SSH from Office PC to SW1 works, from Sales PC is refused → `screenshots/ssh-acl.png`
- [ ] The `.pkt` file → `NordLicht-Network.pkt`

## 🧰 Skills shown
VLANs & 802.1Q trunking · inter-VLAN routing · DHCP · NAT/PAT · standard & extended ACLs · port-security · STP PortFast/BPDU Guard · DHCP snooping · SSH hardening · structured network troubleshooting (OSI bottom-up)

---
← [07 Knowledge base](https://github.com/BigDougCed/07-it-knowledge-base) · [Portfolio](https://github.com/BigDougCed) · [09 Linux, monitoring & backup](https://github.com/BigDougCed/09-linux-monitoring-backup) →
