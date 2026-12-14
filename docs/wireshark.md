# Wireshark captures: DHCP and DNS

Two short captures on the Windows 11 VM **NW-WS-001** (Hyper-V, Default Switch). These are the two protocols behind most "no network" and "internet is broken" tickets. Knowing what a healthy exchange looks like makes a broken one easy to spot.

Captured 2026-12-14 with Wireshark + Npcap. On the Default Switch, the host (172.17.240.1) acts as both the DHCP and DNS server for the VM.

---

## 1. DHCP: how a PC gets its address (DORA)

**Trigger:** `ipconfig /release` then `ipconfig /renew` (admin terminal) · **Display filter:** `dhcp`

![DHCP packet list](../screenshots/wireshark-dhcp-dora.png)

| # | Packet | Source → Destination | What it means |
|---|---|---|---|
| 602 | Release | 172.17.253.177 → 172.17.240.1 | The VM hands its address back (`/release`) |
| 657 | **D**iscover | 0.0.0.0 → 255.255.255.255 | "Is there a DHCP server?" The VM has no IP yet, so it broadcasts to everyone |
| 658 | **O**ffer | 172.17.240.1 → 172.17.253.177 | The server offers 172.17.253.177 |
| 659 | **R**equest | 0.0.0.0 → 255.255.255.255 | "I'll take that one." Still a broadcast, so any other server knows its offer was not chosen |
| 660 | **A**CK | 172.17.240.1 → 172.17.253.177 | "Confirmed, it's yours." Only now may the VM use the address |

All four DORA packets share **Transaction ID 0x36193545**; that is how client and server match them up. Discover to ACK took about **18 ms**.

### Inside the Offer

![DHCP Offer details](../screenshots/wireshark-dhcp-offer.png)

| Field / option | Value | Meaning |
|---|---|---|
| Your (client) IP address | 172.17.253.177 | The address being offered |
| Client MAC address | 00:15:5d:02:68:01 | Who it is for (00:15:5d = Hyper-V virtual NIC) |
| Option 54, DHCP Server Identifier | 172.17.240.1 | Who is offering it |
| Option 1, Subnet Mask | 255.255.240.0 | A /20 network |
| Option 3, Router | not expanded in the screenshot | Default gateway |
| Option 6, Domain Name Server | not expanded in the screenshot | DNS server |
| Option 51, IP Address Lease Time | not expanded in the screenshot | How long the VM may keep the address; it renews at 50 % (option 58) and 87.5 % (option 59) |
| Option 15, Domain Name | mshome.net | DNS suffix handed out by Hyper-V |

### What this means for troubleshooting

| What you see in a capture | Likely cause | Help desk check |
|---|---|---|
| Discover repeats, never an Offer | No DHCP server reachable: wrong VLAN, trunk missing the VLAN, server down | Same as fault [T1](troubleshooting.md#t1--sales-pcs-get-169254xx): PC ends up with 169.254.x.x |
| Offer arrives, but no ACK | Server out of addresses, or a conflict | DHCP scope usage on the server |
| Offer from an unexpected IP | Rogue DHCP server (home router plugged in) | Test 16 in the [test plan](test-plan.md): DHCP snooping blocks it |

---

## 2. DNS: how a name becomes an IP address

**Trigger:** `ipconfig /flushdns` then `Resolve-DnsName www.microsoft.com` · **Display filter:** `dns`

![DNS packet list](../screenshots/wireshark-dns-list.png)

| # | Packet | What it means |
|---|---|---|
| 25 | Query 0x4a80 **A** www.microsoft.com | "What is the IPv4 address?" |
| 26 | Query 0x483f **AAAA** www.microsoft.com | Windows asks for the IPv6 address at the same time |
| 27 | Response 0x483f AAAA | Answer to the IPv6 question |
| 28 | Response 0x4a80 A | Answer to the IPv4 question, about **28 ms** later |
| 34–35 | ecs.office.com | Background lookup by Windows, not part of the test |

Query and response are matched by the **Transaction ID** (0x4a80). DNS uses **UDP port 53** to the server; the client picks a random source port (51311 here).

### Inside the response

![DNS answer details](../screenshots/wireshark-dns-answer.png)

```
www.microsoft.com                  CNAME  www.microsoft.com-c-3.edgekey.net
www.microsoft.com-c-3.edgekey.net  CNAME  e13678.dscb.akamaiedge.net
e13678.dscb.akamaiedge.net         A      2.23.246.101
```

- **Flags 0x8100, "No error":** the lookup worked. A failed lookup shows *No such name* (NXDOMAIN) instead.
- **Answer RRs: 3:** two **CNAMEs** (aliases) and one **A record**. Microsoft hands the name to the content delivery network Akamai, which returns a server close to the user.
- The final IP depends on location and time; another user may get a different one. That is normal for large websites.

### What this means for troubleshooting

| What you see | Likely cause | Help desk check |
|---|---|---|
| Queries, but no responses | DNS server unreachable or wrong | `ipconfig /all`: is the DNS server right? Same as fault [T4](troubleshooting.md#t4--websites-dont-load-but-ping-to-an-ip-works) |
| Response "No such name" | Typo, or the record does not exist | `nslookup` the name against another DNS server |
| No query at all, yet a wrong IP is used | Answer comes from the hosts file or the DNS cache | `ipconfig /displaydns`, check the hosts file ([Windows scenario 8](windows-client/README.md)) |
