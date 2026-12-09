# Scenario 2: Wrong default gateway

| | |
|---|---|
| **Symptom** | "Internal things work, but the internet doesn't." |
| **Layer** | 3: routing (default gateway) |
| **Machine** | NW-WS-001 (Windows 11) |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
Someone set the PC to a static address by hand: the IP and mask were right, but the gateway was typed as `.254` instead of `.1`.

## Broke it
```powershell
Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Disabled
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceAlias Ethernet -IPAddress 172.19.72.198 -PrefixLength 20 -DefaultGateway 172.19.64.254
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ServerAddresses 172.19.64.1
```
**Hiccup while setting it up:** my first attempt failed with *"Instance MSFT_NetIPAddress already exists"*. DHCP was still on and handed the same address back the moment I removed it. Disabling DHCP first solved it.

## Diagnosed it (flowchart, bottom-up)
| Step | Command | Result | Meaning |
|---|---|---|---|
| Valid IP? | `ipconfig /all` | 172.19.72.198 / 255.255.240.0 ✔, **Default Gateway 172.19.64.254**, DHCP Enabled: No | IP is fine, the gateway looks suspicious |
| Local network? | `Test-NetConnection 172.19.64.1` | **PingSucceeded: True** | Same subnet works: not a cable/IP problem |
| Internet by IP? | `Test-NetConnection 1.1.1.1 -Port 443` | **TcpTestSucceeded: False**, *DestinationHostUnreachable* | Traffic leaving the subnet fails |
| Where does it stop? | `tracert -d -h 3 1.1.1.1` | Hop 1 times out, then *172.19.72.198 reports: Destination host unreachable* | The PC itself can't find a router: nothing answers ARP for .254 |
| Route table | `Get-NetRoute` | `0.0.0.0/0 → 172.19.64.254` | **The cause:** the default route points to a gateway that doesn't exist |

![IP config and local test](../../screenshots/net-s2-broken-ip-and-local.png)
![Internet test, tracert and route table](../../screenshots/net-s2-broken-internet-tracert-route.png)

## Fixed it: back to DHCP
```powershell
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ResetServerAddresses
ipconfig /renew
```
Result: default route `NextHop 172.19.64.1` · `Test-NetConnection 1.1.1.1 -Port 443` → **TcpTestSucceeded: True**.

![Fixed](../../screenshots/net-s2-fixed.png)

## Prevention
- Clients use DHCP; static addresses only for servers and network devices, documented in the IP plan.
- If a static address is unavoidable: copy gateway and mask from the IP plan, never type them from memory.

## Explaining it to the user
> „In Ihrem PC war die Adresse des ‚Ausgangs' ins Internet falsch eingetragen. Innerhalb des Büros ging alles, aber nach draußen fand Ihr PC den Weg nicht. Jetzt bekommt er die richtige Einstellung wieder automatisch."

*(The address of the "exit" to the internet was entered wrongly on your PC. Everything inside the office worked, but your PC couldn't find the way out. Now it gets the right setting automatically again.)*
