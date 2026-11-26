# Test plan

| # | Test | From | Command / action | Expected | Result |
|---|---|---|---|---|---|
| 1 | DHCP works per VLAN | Every PC | `ipconfig` | IP in the right subnet, gateway .1, DNS 10.20.50.10 (guest: 198.51.100.10) | ☐ |
| 2 | Inter-VLAN routing | Sales PC | `ping 10.20.10.21` | Success | ☐ |
| 3 | Internet via NAT | Office PC | Browser `http://www.example.lab` | Page loads | ☐ |
| 4 | NAT table | R1 | `show ip nat translations` | Entries with inside 10.20.x.x → 203.0.113.2 | ☐ |
| 5 | Guest isolation | Guest laptop | `ping 10.20.10.21` | **Fails** (ACL GUEST-IN) | ☐ |
| 6 | Guest internet | Guest laptop | Browser `http://www.example.lab` | Page loads | ☐ |
| 7 | Warehouse ↛ Office | Warehouse PC | `ping 10.20.10.21` | **Fails** (ACL WAREHOUSE-IN) | ☐ |
| 8 | Warehouse → Servers | Warehouse PC | `ping 10.20.50.10` | Success | ☐ |
| 9 | ACL counters | R1 | `show access-lists` | Matches on deny lines from tests 5 and 7 | ☐ |
| 10 | SSH allowed from IT | Office PC | `ssh -l netadmin 10.20.99.2` | Login prompt | ☐ |
| 11 | SSH blocked from Sales | Sales PC | `ssh -l netadmin 10.20.99.2` | Connection refused | ☐ |
| 12 | Telnet disabled | Office PC | `telnet 10.20.99.2` | Refused | ☐ |
| 13 | Trunks | SW1 | `show interfaces trunk` | Gi0/1, Gi0/2 trunking, native 999, allowed VLANs as configured | ☐ |
| 14 | Port-security | SW1 | Connect a 3rd device via hub on Fa0/2 | `show port-security interface fa0/2` → violation count increases, 3rd device has no access | ☐ |
| 15 | BPDU Guard | SW1 | Connect a switch to Fa0/3 | Port goes **err-disabled** | ☐ |
| 16 | Rogue DHCP blocked | SW1 | Server-PT with DHCP on Fa0/5 (VLAN 10) | PCs still get addresses from R1 | ☐ |
| 17 | Unused port | SW1 | Connect PC to Fa0/22 | No link (administratively down) | ☐ |

Fill in the *Result* column and add screenshots of tests 4, 5, 9, 11 and 15.
