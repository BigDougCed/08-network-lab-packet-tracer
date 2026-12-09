# Scenario 7: Duplicate IP address

| | |
|---|---|
| **Symptom** | "Windows says there's an IP address conflict, and my network keeps dropping." |
| **Layer** | 2/3: two devices claim the same IP address |
| **Machine** | NW-WS-001 (Windows 11) vs. the Hyper-V host |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
A PC was given a static address by hand that already belongs to another device (here: the address of the Hyper-V host, 172.19.64.1, which is also the gateway).

## Broke it
```powershell
Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Disabled
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceAlias Ethernet -IPAddress 172.19.64.1 -PrefixLength 20
```

## Diagnosed it
| Step | Command | Result | Meaning |
|---|---|---|---|
| What address is in use? | `ipconfig` | **Autoconfiguration IPv4 169.254.175.137**, no gateway | Windows **refused** the conflicting address and fell back to APIPA |
| Why? | `Get-WinEvent -FilterHashtable @{LogName='System'; Id=4199} -MaxEvents 1` | Event **4199**: *"address conflict for IP address 172.19.64.1 with the system having network hardware address 00-15-5D-5F-99-38"* | Another device already owns that IP, and the event gives its **MAC address** |

![Address conflict](../../screenshots/net-s7-conflict.png)

**Key points:**
- Windows checks an address before using it (duplicate address detection / gratuitous ARP). On a conflict it gives up the address, so here a 169.254 address is a *consequence* of the conflict, not of missing DHCP (compare [scenario 4](04-no-dhcp-apipa.md)).
- The MAC address in event 4199 is how you find the other device: look it up in the switch's MAC address table (`show mac address-table`) or in the DHCP leases. `00-15-5D` is Microsoft's prefix for Hyper-V virtual adapters, so in this lab it's the host's *vEthernet (Default Switch)*.

## Fixed it: back to DHCP
```powershell
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ResetServerAddresses
ipconfig /renew
```
Result: **172.19.72.198**, AddressState **Preferred** · `Test-NetConnection 1.1.1.1 -Port 443` → **TcpTestSucceeded: True**.

![Fixed](../../screenshots/net-s7-fixed.png)

## Prevention
- Static addresses only from the documented IP plan, outside the DHCP range.
- DHCP reservations instead of static addresses for printers and similar devices.

## Explaining it to the user
> „Ihr PC hatte dieselbe Adresse wie ein anderes Gerät im Netz, so wie zwei Häuser mit derselben Hausnummer. Ihr PC bekommt seine Adresse jetzt wieder automatisch, damit kann das nicht mehr passieren."

*(Your PC had the same address as another device on the network, like two houses with the same house number. Your PC now gets its address automatically again, so this can't happen any more.)*
