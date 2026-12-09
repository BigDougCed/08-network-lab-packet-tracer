# Scenario 1: Wrong static IP (home router settings typed in)

| | |
|---|---|
| **Symptom** | "Nothing works: no internet, no drives, no Teams." |
| **Layer** | 3: IP configuration |
| **Machine** | NW-WS-001 (Windows 11) |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
A user typed the settings of his home router (FritzBox network `192.168.178.x`) into the office PC "because the internet was slow".

## Broke it
```powershell
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceAlias Ethernet -IPAddress 192.168.178.50 -PrefixLength 24 -DefaultGateway 192.168.178.1
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ServerAddresses 192.168.178.1
```

## Diagnosed it (flowchart, bottom-up)
| Step | Command | Result | Meaning |
|---|---|---|---|
| Link up? | `Get-NetAdapter` | `Up` | Cable/adapter fine |
| Valid IP? | `ipconfig /all` | IPv4 **192.168.178.50**, mask 255.255.255.0, gateway 192.168.178.1, **DHCP Enabled: No** | Static address from a different network: **the cause** |
| Real gateway reachable? | `Test-NetConnection 172.19.64.1` | **PingSucceeded: False**, *DestinationHostUnreachable* | The PC can't even reach its own network |

![Broken](../../screenshots/net-s1-broken.png)

## Fixed it: back to DHCP
```powershell
Get-NetIPAddress -InterfaceAlias Ethernet -AddressFamily IPv4 | Remove-NetIPAddress -Confirm:$false
Remove-NetRoute -InterfaceAlias Ethernet -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ResetServerAddresses
ipconfig /renew
```
Result: IPv4 **172.19.72.198**, mask 255.255.240.0, gateway 172.19.64.1 · `Test-NetConnection 1.1.1.1 -Port 443` → **TcpTestSucceeded: True**.

![Fixed](../../screenshots/net-s1-fixed.png)

## Prevention
- Standard users can't change adapter settings (no local admin rights).
- Short KB article: "Why your home router settings don't work in the office."

## Explaining it to the user
> „An Ihrem PC waren die Einstellungen Ihres Routers von zu Hause eingetragen. Im Büro passen die nicht, deshalb hat Ihr PC das Firmennetz gar nicht gefunden. Jetzt holt er sich die richtigen Einstellungen wieder automatisch."

*(Your home router's settings were entered on your PC. They don't fit the office, so your PC couldn't find the company network at all. Now it gets the right settings automatically again.)*
