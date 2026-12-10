# Windows client network troubleshooting

Help desk side of the network project: eight faults a user's PC can have, each **broken on purpose on NW-WS-001** (Windows 11 VM), diagnosed with built-in tools and fixed. Every scenario records symptom → tests → cause → fix → prevention, with before/after screenshots.

## Method: check bottom-up, one layer at a time

```mermaid
flowchart TB
    A["User: 'The internet / network doesn't work'"] --> B{"Link up?<br/>Get-NetAdapter"}
    B -- "No" --> B1["Cable, Wi-Fi, adapter disabled,<br/>switch port / VLAN"]
    B -- "Yes" --> C{"Valid IP?<br/>ipconfig /all"}
    C -- "169.254.x.x" --> C1["No DHCP answer:<br/>DHCP server, VLAN, switch port"]
    C -- "Wrong subnet / static" --> C2["Wrong static IP or mask<br/>→ back to DHCP"]
    C -- "OK" --> D{"Gateway reachable?<br/>ping gateway"}
    D -- "No" --> D1["Wrong gateway, duplicate IP,<br/>firewall, ARP"]
    D -- "Yes" --> E{"Internet by IP?<br/>Test-NetConnection 1.1.1.1 -Port 443"}
    E -- "No" --> E1["Gateway / route / proxy /<br/>upstream problem"]
    E -- "Yes" --> F{"Names resolve?<br/>Resolve-DnsName"}
    F -- "No" --> F1["DNS server, DNS cache,<br/>hosts file"]
    F -- "Yes" --> G["Application level:<br/>proxy, firewall rule, service, the app itself"]
    classDef q fill:#EAF3FC,stroke:#123B6D,color:#0B1F3A
    classDef a fill:#FFF4E5,stroke:#E16E2C,color:#5A2D0C
    class B,C,D,E,F q
    class B1,C1,C2,D1,E1,F1,G a
```

## Baseline (working state)
| Setting | Value |
|---|---|
| Adapter | `Ethernet` (Microsoft Hyper-V Network Adapter) |
| IPv4 | 172.19.72.198 / 20 (DHCP) |
| Default gateway | 172.19.64.1 |
| DNS server | 172.19.64.1 |
| Network | Hyper-V *Default Switch* (NAT to the internet) |

## Scenarios
All eight reproduced on 9 December 2026, each with before/after screenshots.

| # | Fault | Status |
|---|---|---|
| 1 | [Wrong static IP (home router settings typed in)](01-wrong-static-ip.md) | ✅ reproduced |
| 2 | [Wrong default gateway](02-wrong-gateway.md) | ✅ reproduced |
| 3 | Wrong DNS server (see ticket [INC-1004](https://github.com/BigDougCed/06-helpdesk-ticketing-zammad/blob/main/tickets/INC-1004-wrong-dns.md)) | ✅ reproduced in project 06 |
| 4 | [No DHCP answer → 169.254.x.x (APIPA)](04-no-dhcp-apipa.md) | ✅ reproduced |
| 5 | [Windows Firewall blocks ping](05-firewall-blocks-ping.md) | ✅ reproduced |
| 6 | [Wrong proxy setting](06-wrong-proxy.md) | ✅ reproduced |
| 7 | [Duplicate IP address](07-duplicate-ip.md) | ✅ reproduced |
| 8 | [Wrong hosts-file entry / DNS cache](08-hosts-file.md) | ✅ reproduced |

## One command for all checks
[`scripts/Test-NetworkHealth.ps1`](../../scripts/Test-NetworkHealth.ps1) runs every check from the flowchart in order and prints a PASS / WARN / FAIL report that can be pasted into a ticket. It is read-only.

## Reset to the working state
```powershell
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ResetServerAddresses
ipconfig /renew
```
Safety net: Hyper-V checkpoint `before-network-scenarios`.
