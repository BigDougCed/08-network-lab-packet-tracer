# Scenario 5: Windows Firewall blocks ping

| | |
|---|---|
| **Symptom** | Help desk: "I can't ping this user's PC. Is it even on?" |
| **Layer** | 3/4: host firewall |
| **Machine** | NW-WS-001 (Windows 11), tested from the Hyper-V host |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
A technician wants to check whether a PC is reachable before connecting remotely. Ping fails, so it looks as if the PC is offline, but it's running fine. Windows 11 blocks incoming ping (ICMP echo) by default.

## Diagnosed it
| Step | Where | Command | Result |
|---|---|---|---|
| Reachable? | Laptop | `Test-NetConnection 172.19.72.198` | **PingSucceeded: False**, *TimedOut* |
| Firewall on? | NW-WS-001 | `Get-NetFirewallProfile` | Domain, Private, Public: **True** |
| Ping rule? | NW-WS-001 | `Get-NetFirewallRule -Name "FPS-ICMP4-ERQ-In"` | *File and Printer Sharing (Echo Request – ICMPv4-In)*: **Enabled: False** |

![Ping blocked](../../screenshots/net-s5-ping-blocked.png)
![Firewall rule disabled](../../screenshots/net-s5-firewall-rule.png)

**Key point:** *TimedOut* doesn't mean the PC is off. The PC received the ping and silently dropped it.

## Fixed it
Enabled only the one rule needed, not the whole firewall (inside the VM):
```powershell
Enable-NetFirewallRule -Name "FPS-ICMP4-ERQ-In"
```
Laptop: `Test-NetConnection 172.19.72.198` → **PingSucceeded: True**, RTT 0 ms.

![Fixed](../../screenshots/net-s5-fixed.png)

Afterwards I disabled the rule again (`Disable-NetFirewallRule -Name "FPS-ICMP4-ERQ-In"`) so the lab PC matches a standard client.

## Prevention / standard
- In a company, enable the echo-request rule for the **Domain profile only**, centrally by Group Policy, so the help desk can test reachability without opening ping on public networks.
- Never "fix" this by turning the firewall off.

## Explaining it
For colleagues rather than end users:
> „Der PC war die ganze Zeit an. Windows beantwortet Pings standardmäßig nicht. Ich habe nur die eine Regel für Ping freigegeben, nicht die ganze Firewall."

*(The PC was on the whole time. Windows doesn't answer pings by default. I enabled just the one rule for ping, not the whole firewall.)*
