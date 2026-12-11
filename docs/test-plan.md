# Test plan

| # | Test | From | Command / action | Expected | Result |
|---|---|---|---|---|---|
| 1 | DHCP works per VLAN | Every PC | `ipconfig` | IP in the right subnet, gateway .1, DNS 10.20.50.10 (guest: 198.51.100.10) | ✅ all 7 PCs, right pools |
| 2 | Inter-VLAN routing | Sales PC | `ping 10.20.10.21` | Success | ✅ TTL 127 · [screenshot](../screenshots/ssh-acl.png) |
| 3 | Internet via NAT | Office PC | Browser `http://www.example.lab` | Page loads | ✅ [screenshot](../screenshots/office-web.png) |
| 4 | NAT table | R1 | `show ip nat translations` | Entries with inside 10.20.x.x → 203.0.113.2 | ✅ 10.20.10.21 → 203.0.113.2 · [screenshot](../screenshots/nat.png) |
| 5 | Guest isolation | Guest laptop | `ping 10.20.10.21` | **Fails** (ACL GUEST-IN) | ✅ unreachable from 10.20.40.1 · [screenshot](../screenshots/guest-acl-ping.png) |
| 6 | Guest internet | Guest laptop | Browser `http://www.example.lab` | Page loads | ✅ [screenshot](../screenshots/guest-acl-web.png) |
| 7 | Warehouse ↛ Office | Warehouse PC | `ping 10.20.10.21` | **Fails** (ACL WAREHOUSE-IN) | ✅ (after fix, see below) · [screenshot](../screenshots/warehouse-acl.png) |
| 8 | Warehouse → Servers | Warehouse PC | `ping 10.20.50.10` | Success | ✅ TTL 127 · [screenshot](../screenshots/warehouse-acl.png) |
| 9 | ACL counters | R1 | `show access-lists` | Matches on deny lines from tests 5 and 7 | ✅ 4 matches on each deny line · [screenshot](../screenshots/acl-matches.png) |
| 10 | SSH allowed from IT | Office PC | `ssh -l netadmin 10.20.99.2` | Login prompt | ✅ banner + `SW1>` · [screenshot](../screenshots/ssh-acl.png) |
| 11 | SSH blocked from Sales | Sales PC | `ssh -l netadmin 10.20.99.2` | Connection refused | ✅ "Connection refused by remote host" · [screenshot](../screenshots/ssh-acl.png) |
| 12 | Telnet disabled | Office PC | `telnet 10.20.99.2` | Refused | ✅ TCP opens, then "closed by foreign host" with no login prompt (Packet Tracer's behaviour for `transport input ssh`) · [screenshot](../screenshots/ssh-acl.png) |
| 13 | Trunks | SW1 | `show interfaces trunk` | Gi0/1, Gi0/2 trunking, native 999, allowed VLANs as configured | ✅ Gi0/1 allows 10,20,30,40,50,99,999 (to R1); Gi0/2 allows 30,40,99,999 (to SW2); native 999 on both |
| 14 | Port-security | SW1 | Hub with 3 PCs on a free office port (Fa0/3 used) | `show port-security interface fa0/3` → violation count increases, 3rd device has no access | ✅ 2 sticky MACs, 21 violations by PC3 (00E0.A361.7DDD), PC3 stuck on 169.254.x.x · [screenshot](../screenshots/port-security.png) |
| 15 | BPDU Guard | SW1 | Connect a 2960 switch to a free office port (Fa0/4 used) | Port goes **err-disabled** | ✅ `show interfaces fa0/4`: down, line protocol down (err-disabled) · [screenshot](../screenshots/bpdu-guard.png) |
| 16 | Rogue DHCP blocked | SW1 | Server-PT with DHCP on Fa0/5 (VLAN 10) | PCs still get addresses from R1 | ✅ rogue server (192.168.66.0/24 pool) on Fa0/5: Office-PC1 renews twice and still gets 10.20.10.21 / gw 10.20.10.1 from R1; snooping on VLANs 10–40, only Gi0/1 and Gi0/2 trusted · [screenshot](../screenshots/rogue-dhcp.png) |
| 17 | Unused port | SW1 | Connect PC to Fa0/22 | No link (administratively down) | ✅ `show ip interface brief`: Fa0/22 administratively down / down |

**Status 2026-12-11: all 17 tests passed.** Tests 14–16 used temporary devices (hub with 3 PCs, a second 2960, a rogue DHCP server), which were removed again afterwards.

## Finding: ACL deny lines silently dropped

**Date:** 2026-12-11 · **Found by:** test 7

**Symptom.** Warehouse-PC1 could ping Office-PC1, although `WAREHOUSE-IN` should block it.

**Diagnosis.** `show access-lists` showed only two lines in `WAREHOUSE-IN`: the DHCP permit and the final `permit ip 10.20.30.0 … any`. The `deny` line was missing. `GUEST-IN` had the same gap. So test 5 (guest ping blocked) had passed for a different reason, not because of the ACL.

**Cause.** The original config ended both deny lines with the `log` keyword. Packet Tracer does not accept `log` there, so the whole line was rejected during the paste. The error message scrolled past unnoticed. Real Cisco IOS accepts `log`.

**Fix.** Both ACLs were deleted and re-created without `log` ([configs/R1.txt](../configs/R1.txt) updated). After a retest, tests 5 and 7 fail as designed, and both `deny` lines count 4 matches each (test 9).

**Lesson.** A passing test does not prove the control works. Check the ACL counters, and read the router's output after pasting a config.

## Cleanup after tests 14–16

The temporary devices were deleted, but SW1 still held their **sticky MAC addresses**: two on Fa0/3 (test PCs), one on Fa0/4 (test switch) and one on Fa0/5 (rogue server). Those desk ports would have refused a real PC later. In Packet Tracer, turning port-security off and on again did not clear them. Removing each entry with `no switchport port-security mac-address sticky <MAC>` did. Afterwards `show port-security address` listed only the four real PCs (Fa0/1, Fa0/2, Fa0/9, Fa0/10), and Fa0/4 was brought back from err-disabled with `shutdown` / `no shutdown`.

**Lesson:** sticky MACs outlive the device. When a desk PC is replaced, its old entry must be removed, or the new PC is blocked. This is a common help-desk ticket.
