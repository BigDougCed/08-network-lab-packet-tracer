# Troubleshooting scenarios

Method: **bottom-up through the OSI layers**. Physical/link → VLAN → IP/gateway → routing/NAT → DNS → application. Each scenario was created by deliberately breaking the working lab.

---

## T1 – Sales PCs get 169.254.x.x
**Status:** ✅ reproduced 2026-12-14

**Break it:** on SW1, remove VLAN 20 from the trunk to R1: `interface gi0/1` → `switchport trunk allowed vlan remove 20`.
(Alternative: put a single port into the wrong VLAN with `switchport access vlan 1`.)

| Step | Command | Finding |
|---|---|---|
| 1 | Sales-PC1: `ipconfig /renew`, `ipconfig` | "DHCP request failed", then **169.254.114.150**, no gateway → no DHCP reply · [screenshot](../screenshots/t1-broken-apipa.png) |
| 2 | Other VLANs (Office, Warehouse) | Still working → the problem is specific to VLAN 20 |
| 3 | SW1: `show interfaces trunk` | Gi0/1 allows `10,30,40,50,99,999`: **VLAN 20 missing**, so Sales frames never reach R1 and its DHCP pool · [screenshot](../screenshots/t1-trunk-missing-vlan20.png) |

**Fix:** `switchport trunk allowed vlan add 20` on Gi0/1, then `ipconfig /renew` on the PC → 10.20.20.22 / gateway 10.20.20.1, ping to NW-DC01 OK · [screenshot](../screenshots/t1-fixed.png)

⚠️ Use **`add`**. `switchport trunk allowed vlan 20` without it replaces the whole list, and every other department goes offline.

**Lesson:** an APIPA address almost always means "no DHCP reply", so check the VLAN path (access port, trunk) before blaming the DHCP server.

Note: Packet Tracer does not support `show interfaces <port> status`; `show vlan brief` and `show interfaces trunk` do the job.

---|---|---|
| 1 | PC: `ipconfig` | 169.254.x.x → no DHCP answer |
| 2 | SW1: `show interfaces fa0/16 status` | Link up, **VLAN 1** instead of 20 |
| 3 | SW1: `show vlan brief` | Fa0/16 listed under VLAN 1 |
| 4 | (trunk variant) `show interfaces trunk` | VLAN 20 missing in *allowed and active* |

**Fix:** `switchport access vlan 20` (or `switchport trunk allowed vlan add 20`), then on the PC `ipconfig /renew`.
**Lesson:** an APIPA address almost always means "no DHCP reply", so check the VLAN path before the DHCP server.

---

## T2 – Warehouse has no internet, everything internal works
**Status:** ✅ reproduced 2026-12-14

**Break it:** on R1, `interface g0/0.30` → `no ip nat inside`.

| Step | Command | Finding |
|---|---|---|
| 1 | Warehouse-PC1: `ping 10.20.50.10` | OK → VLAN, gateway, routing fine |
| 2 | Warehouse-PC1: `ping 198.51.100.10` | Request timed out · [screenshot](../screenshots/t2-warehouse-pings.png) |
| 3 | Office-PC1: same ping | OK → ISP link fine, problem is specific to VLAN 30 · [screenshot](../screenshots/t2-office-ok.png) |
| 4 | Both PCs ping, then R1: `show ip nat translations` | Only 10.20.10.21 (Office) is translated, nothing from 10.20.30.x · [screenshot](../screenshots/t2-nat-table.png) |
| 5 | R1: `show running-config` | Gi0/0.10 and Gi0/0.20 have `ip nat inside`, **Gi0/0.30 does not** · [screenshot](../screenshots/t2-config-missing-nat.png) |

**Fix:** `ip nat inside` on Gi0/0.30. Warehouse-PC1 now reaches 198.51.100.10 ([screenshot](../screenshots/t2-fixed-ping.png)), and the NAT table shows 10.20.30.21 → 203.0.113.2 ([screenshot](../screenshots/t2-fixed-nat.png)).

**Lesson:** compare a working and a broken segment; the difference points to the cause.

Notes: Packet Tracer drops ICMP NAT entries after about a minute, so ping and check the table straight after. `show running-config interface …` is not supported in Packet Tracer; page through `show running-config` instead.

---|---|---|
| 1 | Warehouse PC: `ping 10.20.50.10` | OK → VLAN, gateway, routing fine |
| 2 | Warehouse PC: `ping 198.51.100.10` | Fails |
| 3 | Office PC: same ping | OK → ISP link fine, problem is specific to VLAN 30 |
| 4 | R1: `show ip nat translations` while warehouse pings | No entries from 10.20.30.x |
| 5 | R1: `show run interface g0/0.30` | `ip nat inside` missing |

**Fix:** `ip nat inside` on g0/0.30.
**Lesson:** compare a working and a broken segment, and the difference points to the cause.

---

## T3 – Port dead after someone plugged in a small switch (or a hub)
**Status:** ✅ reproduced 2026-12-11 (during tests 14 and 15 of the [test plan](test-plan.md))

**Break it:** a hub with 3 PCs on SW1 Fa0/3 (port-security, max. 2 MACs, violation mode `restrict`), and a 2960 switch on Fa0/4 (BPDU Guard).

| Step | Command | Finding |
|---|---|---|
| 1 | 3rd PC behind the hub: IP Configuration | Stuck on 169.254.125.223, no DHCP |
| 2 | SW1: `show port-security interface fa0/3` | 2 sticky MACs, violation count 21, last source = the 3rd PC's MAC; log lines `%PORT_SECURITY-2-PSECURE_VIOLATION` · [screenshot](../screenshots/port-security.png) |
| 3 | SW1: `show interfaces fa0/4` | `down, line protocol is down (err-disabled)` → BPDU Guard shut the port · [screenshot](../screenshots/bpdu-guard.png) |

**Fix:** remove the unauthorised device, then
```
interface fa0/4
 shutdown
 no shutdown
```
and remove stale sticky MACs with `no switchport port-security mac-address sticky <MAC>` (see the cleanup section of the [test plan](test-plan.md)).
(Optional: `errdisable recovery cause bpduguard` + `errdisable recovery interval 300` for automatic recovery.)

**Lesson:** the security feature worked as designed. Talk to the user about why private switches are not allowed, and document it in the ticket.

---|---|---|
| 1 | SW1: `show interfaces status err-disabled` | Fa0/3 err-disabled, reason *bpduguard* |
| 2 | SW1: `show port-security interface fa0/4` | Violation count > 0, last source MAC |
| 3 | SW1: `show logging` | `%SPANTREE-2-BLOCK_BPDUGUARD` / `%PORT_SECURITY-2-PSECURE_VIOLATION` |

**Fix:** remove the unauthorised device, then
```
interface fa0/3
 shutdown
 no shutdown
```
(Optional: `errdisable recovery cause bpduguard` + `errdisable recovery interval 300` for automatic recovery.)
**Lesson:** the security feature worked as designed. Talk to the user about why private switches are not allowed, and document it in the ticket.

---

## T4 – Websites don't load, but ping to an IP works
**Status:** ✅ reproduced 2026-12-14

**Break it:** on R1 `ip dhcp pool VLAN20-SALES` → `dns-server 10.20.50.99`; Sales-PC1 `ipconfig /release` + `/renew`.

| Step | Command | Finding |
|---|---|---|
| 1 | Sales-PC1: browser `http://www.example.lab` | "Host Name Unresolved" · [screenshot](../screenshots/t4-browser-fails.png) |
| 2 | Sales-PC1: `ping 198.51.100.10` | OK → routing and NAT fine |
| 3 | Sales-PC1: `nslookup www.example.lab` | Server 10.20.50.99, 3× "DNS request timed out" |
| 4 | Sales-PC1: `ipconfig /all` | DHCP server 10.20.20.1 (R1) handed out DNS server **10.20.50.99**, which doesn't exist · [screenshot](../screenshots/t4-diagnosis.png) |

**Fix:** `dns-server 10.20.50.10` in the VLAN20-SALES pool, then `ipconfig /release` + `/renew` on the PC. nslookup now answers 198.51.100.10 via 10.20.50.10 ([screenshot](../screenshots/t4-fixed-cmd.png)) and the page loads ([screenshot](../screenshots/t4-fixed-browser.png)).

**Lesson:** "IP works, names don't" = DNS. `ipconfig /all` shows *who* handed out the wrong value: here the DHCP server, so the fix belongs on R1, not on each PC. Same pattern as ticket [INC-1004](https://github.com/BigDougCed/06-helpdesk-ticketing-zammad/blob/main/tickets/INC-1004-wrong-dns.md), where a manual setting on the client caused it.
