# Scenario 4: No DHCP answer → 169.254.x.x (APIPA)

| | |
|---|---|
| **Symptom** | "My PC has no network since the desk move." |
| **Layer** | 2/3: the PC is connected, but no DHCP server answers |
| **Machine** | NW-WS-001 (Windows 11) |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
After a desk move the PC is plugged into a port in the wrong VLAN (or the DHCP server is down). The cable and link are fine, but the PC's request for an IP address gets no answer.

## Broke it
Connected the VM to an empty virtual switch with no DHCP server (laptop, admin PowerShell):
```powershell
New-VMSwitch -Name "Lab-NoDHCP" -SwitchType Private
Connect-VMNetworkAdapter -VMName "NW-WS-001" -SwitchName "Lab-NoDHCP"
```

## Diagnosed it
| Step | Command | Result | Meaning |
|---|---|---|---|
| Request an address | `ipconfig /renew` | *"unable to contact your DHCP server. Request has timed out."* | Nobody answers the DHCP request |
| What did it get? | `ipconfig /all` | **Autoconfiguration IPv4 169.254.175.137**, mask **255.255.0.0**, **no default gateway**, DHCP Enabled: Yes | APIPA: Windows gave itself an address because DHCP failed |
| Link up? | `Get-NetAdapter` | **Up** | Not a cable problem: the network is there, DHCP isn't |

![APIPA](../../screenshots/net-s4-apipa.png)

**Key point:** 169.254.x.x is never "a bad IP address" by itself; it's the *symptom* of "no DHCP answer". Next checks in a real office: DHCP server running and scope not full? Switch port in the right VLAN? DHCP relay (`ip helper-address`) on the router for that VLAN? (The VLAN case is fault T1 in the [Packet Tracer lab](../troubleshooting.md).)

## Fixed it
Back to the real network (laptop, admin PowerShell), then a new lease (inside the VM):
```powershell
Connect-VMNetworkAdapter -VMName "NW-WS-001" -SwitchName "Default Switch"
ipconfig /renew
Test-NetConnection 1.1.1.1 -Port 443
Remove-VMSwitch -Name "Lab-NoDHCP" -Force    # clean-up on the laptop
```
Result: IPv4 **172.19.72.198**, gateway 172.19.64.1 · **TcpTestSucceeded: True**.

![Fixed](../../screenshots/net-s4-fixed.png)

## Prevention
- Document which switch port is in which VLAN; check the port before a desk move.
- Monitor the DHCP server and scope usage (alert at 80 % full).

## Explaining it to the user
> „Ihr PC hat beim Netzwerk nach einer Adresse gefragt, aber keine Antwort bekommen. Der Netzwerkanschluss am neuen Platz war falsch eingestellt. Das ist behoben, Sie sind wieder online."

*(Your PC asked the network for an address but got no answer. The network socket at your new desk was set up wrongly. That's fixed and you're back online.)*
