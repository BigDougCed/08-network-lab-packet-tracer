<p align="center"><img src="assets/banner.svg" alt="Network Lab" width="100%"></p>

<p align="center"><img src="https://img.shields.io/badge/Cisco_IOS-1BA0D7?style=flat-square&logo=cisco&logoColor=white" alt="Cisco IOS"> <img src="https://img.shields.io/badge/Packet_Tracer-1BA0D7?style=flat-square&logo=cisco&logoColor=white" alt="Packet Tracer"></p>

> [!IMPORTANT]
> **Status: in progress.** The design and documentation are prepared, but this project is not built in my lab yet. I'm adding real results and screenshots as I complete each part (target: December 2026).
> *DE: In Arbeit – Ergebnisse und Screenshots folgen.*

> [!NOTE]
> **Kurzfassung (DE):** Firmennetz der fiktiven *Northwind Handel GmbH* in **Cisco Packet Tracer**: 6 VLANs (Büro, Vertrieb, Lager, Gäste, Server, Management), Inter-VLAN-Routing (Router-on-a-Stick), DHCP, NAT ins Internet, ACLs (Gäste-WLAN und Lager vom Büronetz getrennt), Port-Security, DHCP-Snooping und SSH-Zugang. Dazu **4 dokumentierte Fehlerszenarien** mit Analyse per `show`-Befehlen. Alle Konfigurationen liegen als Textdateien im Repo.

## Topology
```mermaid
flowchart TB
    SRV["Internet server<br/>198.51.100.10"] --- ISP["ISP router"]
    ISP ---|"203.0.113.0/30"| R1["R1 · ISR 2911<br/>Router-on-a-stick · DHCP · NAT · ACLs"]
    R1 ===|"802.1Q trunk · native VLAN 999"| SW1["SW1 · 2960 · office floor"]
    SW1 ===|"trunk: VLAN 30, 40, 99"| SW2["SW2 · 2960 · warehouse"]
    SW1 --- V10["VLAN 10 · Office<br/>10.20.10.0/24"]
    SW1 --- V20["VLAN 20 · Sales<br/>10.20.20.0/24"]
    SW1 --- V50["VLAN 50 · Servers<br/>NW-DC01 / DNS 10.20.50.10"]
    SW1 --- V40a["VLAN 40 · Guest AP"]
    SW2 --- V30["VLAN 30 · Warehouse<br/>10.20.30.0/24"]
    SW2 --- V40b["VLAN 40 · Guest AP"]
    classDef core fill:#0B1F3A,stroke:#5FB3FF,color:#fff
    classDef vlan fill:#EAF3FC,stroke:#123B6D,color:#0B1F3A
    classDef guest fill:#FFF4E5,stroke:#E16E2C,color:#5A2D0C
    class R1,SW1,SW2,ISP core
    class V10,V20,V30,V50 vlan
    class V40a,V40b guest
```

## Addressing plan
| VLAN | Name | Subnet | Gateway (R1) | DHCP range | Notes |
|---|---|---|---|---|---|
| 10 | OFFICE | 10.20.10.0/24 | 10.20.10.1 | .21–.254 | Management, Accounting, IT |
| 20 | SALES | 10.20.20.0/24 | 10.20.20.1 | .21–.254 | |
| 30 | WAREHOUSE | 10.20.30.0/24 | 10.20.30.1 | .21–.254 | No access to VLAN 10 |
| 40 | GUEST | 10.20.40.0/24 | 10.20.40.1 | .21–.254 | Internet only, public DNS |
| 50 | SERVERS | 10.20.50.0/24 | 10.20.50.1 | static | NW-DC01 / DNS 10.20.50.10 |
| 99 | MGMT | 10.20.99.0/24 | 10.20.99.1 | static | SW1 .2, SW2 .3, SSH only from VLAN 10 |
| 998 | PARKING | – | – | – | Unused ports |
| 999 | NATIVE | – | – | – | Native VLAN on trunks, carries no users |

## Configurations
| Device | File | Highlights |
|---|---|---|
| R1 (ISR 2911) | [configs/R1.txt](configs/R1.txt) | Subinterfaces, DHCP pools, NAT overload, ACLs `GUEST-IN` and `WAREHOUSE-IN`, SSH |
| SW1 (2960) | [configs/SW1.txt](configs/SW1.txt) | VLANs, trunks, port-security, PortFast + BPDU Guard, DHCP snooping, unused ports shut |
| SW2 (2960) | [configs/SW2.txt](configs/SW2.txt) | Warehouse access ports, guest AP port |
| ISP | [configs/ISP.txt](configs/ISP.txt) | Simulated provider + "internet" server |

Build guide: [docs/build-guide.md](docs/build-guide.md) · Test plan: [docs/test-plan.md](docs/test-plan.md)

## Troubleshooting scenarios
All four were broken on purpose in the lab, diagnosed with `show` commands and fixed, with before/after screenshots.

| # | Symptom | Cause | Key commands |
|---|---|---|---|
| [T1](docs/troubleshooting.md#t1--sales-pcs-get-169254xx) | Sales PCs get 169.254.x.x | VLAN 20 removed from the trunk to R1 | `ipconfig`, `show interfaces trunk` |
| [T2](docs/troubleshooting.md#t2--warehouse-has-no-internet-everything-internal-works) | Warehouse has no internet, internal works | `ip nat inside` missing on subinterface | ping comparison, `show ip nat translations`, `show running-config` |
| [T3](docs/troubleshooting.md#t3--port-dead-after-someone-plugged-in-a-small-switch-or-a-hub) | Port dead after someone plugged in a hub or switch | Port-security / BPDU Guard | `show port-security interface`, `show interfaces fa0/4` |
| [T4](docs/troubleshooting.md#t4--websites-dont-load-but-ping-to-an-ip-works) | Ping to IP works, websites don't load | Wrong DNS server in DHCP pool | `nslookup`, `ipconfig /all` |

## Packet captures (Wireshark)
Two annotated captures from the Windows 11 VM: the **DHCP handshake** (Release → Discover → Offer → Request → ACK, with the options inside the Offer) and a **DNS lookup** of www.microsoft.com (A + AAAA queries, a CNAME chain to Akamai). Each one ends with a table of what a *broken* capture would look like and which fault it points to → [docs/wireshark.md](docs/wireshark.md).

## End-user KB articles
Short self-help guides written for staff, not for IT, each with a German summary and an IT note that links to the matching fault:
- [KB-NET-001: "I have no network"](docs/kb/KB-NET-001-no-network.md): cable, colleagues, reconnect, read the IP address, restart
- [KB-NET-002: Websites don't open](docs/kb/KB-NET-002-websites-dont-load.md): typo, second browser, `ipconfig /flushdns`, what to tell IT

## Windows client troubleshooting
The help desk side: **eight faults on a Windows 11 PC, broken on purpose and fixed** (wrong static IP, wrong gateway, wrong DNS, no DHCP/APIPA, firewall, proxy, duplicate IP, hosts file), each with before/after screenshots and a bottom-up troubleshooting flowchart, plus [`Test-NetworkHealth.ps1`](scripts/Test-NetworkHealth.ps1), which runs all the checks in one go and prints a PASS/WARN/FAIL report for the ticket → [docs/windows-client](docs/windows-client/README.md).

![Health check finding a wrong gateway](screenshots/healthcheck-2-gateway-fail.png)

## Lab evidence
- [x] Topology → ![Topology](screenshots/topology.png)
- [x] `show vlan brief` on SW1: all VLANs and access ports correct, both trunks working → [screenshot](screenshots/show-vlan.png) · [before R1 and SW2 were configured](screenshots/show-vlan-before-r1.png) (Gi0/1 still listed in VLAN 1, CDP native-VLAN mismatch with the unconfigured SW2)
- [x] R1: all VLAN subinterfaces and the WAN link up/up → [screenshot](screenshots/r1-interfaces.png)
- [x] DHCP: all 7 PCs get an address from the right pool (Office, Sales, Warehouse, Guest with public DNS); Office-PC1 = 10.20.10.21 / gateway 10.20.10.1 / DNS 10.20.50.10 → [screenshot](screenshots/dhcp-office-pc1.png)
- [x] Inter-VLAN routing: Office-PC1 → NW-DC01 (10.20.50.10), TTL 127 = one router hop
- [x] Office-PC1 opens `http://www.example.lab` on the "internet" server → [screenshot](screenshots/office-web.png)
- [x] `show ip nat translations` after browsing: 10.20.10.21 → 203.0.113.2 (PAT) → [screenshot](screenshots/nat.png)
- [x] Guest-PC: ping to Office-PC1 (10.20.10.21) is blocked by R1 ("Destination host unreachable" from 10.20.40.1), while `http://www.example.lab` still loads → [ping](screenshots/guest-acl-ping.png) · [web](screenshots/guest-acl-web.png)
- [x] Warehouse-PC1: ping to the office is blocked, ping to NW-DC01 (10.20.50.10) works → [screenshot](screenshots/warehouse-acl.png)
- [x] `show access-lists` on R1: both `deny` lines count matches (4 each), which proves the ACLs did the blocking → [screenshot](screenshots/acl-matches.png). See the [test plan](docs/test-plan.md#finding-acl-deny-lines-silently-dropped) for why this check mattered.
- [x] SSH to SW1 (10.20.99.2): Office-PC1 gets the login banner and `SW1>`; Sales-PC1 gets "Connection refused by remote host"; telnet from Office-PC1 is closed at once without a login prompt → [screenshot](screenshots/ssh-acl.png)
- [x] Switch security on SW1: port-security blocks a 3rd device ([screenshot](screenshots/port-security.png)), BPDU Guard err-disables a port with a foreign switch ([screenshot](screenshots/bpdu-guard.png)), DHCP snooping ignores a rogue DHCP server ([screenshot](screenshots/rogue-dhcp.png))
- [x] All 17 tests of the [test plan](docs/test-plan.md) passed
- [ ] The `.pkt` file → `Northwind-Network.pkt`

## Skills shown
VLANs & 802.1Q trunking · inter-VLAN routing · DHCP · NAT/PAT · standard & extended ACLs · port-security · STP PortFast/BPDU Guard · DHCP snooping · SSH hardening · structured network troubleshooting (OSI bottom-up)

---

<p align="center"><sub><a href="https://github.com/BigDougCed/07-it-knowledge-base">07 Knowledge base</a> &nbsp;·&nbsp; <a href="https://github.com/BigDougCed">Portfolio</a> &nbsp;·&nbsp; <a href="https://github.com/BigDougCed/09-linux-monitoring-backup">09 Linux, monitoring &amp; backup</a></sub></p>
