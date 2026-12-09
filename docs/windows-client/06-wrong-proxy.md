# Scenario 6: Wrong proxy setting

| | |
|---|---|
| **Symptom** | "No website loads, but the network seems fine." |
| **Layer** | 7: application (proxy) |
| **Machine** | NW-WS-001 (Windows 11) |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
A proxy server was entered in the user's Windows settings (from an old guide, or a leftover of a previous network) that doesn't exist. Browsers and other web apps send all traffic to it and time out.

## Broke it
```powershell
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyEnable -Value 1
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyServer -Value "10.10.10.99:8080"
```

## Diagnosed it
| Step | Command / action | Result | Meaning |
|---|---|---|---|
| Browser | Edge → `https://example.com` | *"Hmmm… can't reach this page"*, **ERR_TIMED_OUT**, Edge even suggests "Checking the proxy and the firewall" | Web traffic fails |
| Network by IP | `Test-NetConnection 1.1.1.1 -Port 443` | **TcpTestSucceeded: True** | The network and internet work (this test ignores the proxy) |
| Web request | `Invoke-WebRequest https://example.com -UseBasicParsing` | *"Unable to connect to the remote server"* | Fails, because it uses the proxy |
| Proxy setting | `Get-ItemProperty "HKCU:\…\Internet Settings"` | **ProxyEnable 1**, **ProxyServer 10.10.10.99:8080** | **The cause:** a proxy that doesn't exist |

![Edge error](../../screenshots/net-s6-edge-error.png)
![Diagnosis](../../screenshots/net-s6-diagnosis.png)

**Key point:** the *contrast* is the diagnosis. A raw TCP test works while every web request fails, so the problem is above the network layer.

## Fixed it
```powershell
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyEnable -Value 0
```
Restarted Edge → `https://example.com` loads normally.

![Fixed](../../screenshots/net-s6-fixed.png)

## Prevention
- Set proxy settings centrally (GPO / Intune), not by hand; standard users can't change them.
- Also check the system-wide WinHTTP proxy (`netsh winhttp show proxy`), which some services use instead of the user setting.

## Explaining it to the user
> „In Ihren Windows-Einstellungen war ein Zwischenserver für das Internet eingetragen, den es nicht gibt. Deshalb ist der Browser bei jeder Seite hängen geblieben. Die Einstellung ist entfernt, alle Seiten laden wieder."

*(Your Windows settings contained an intermediate server for the internet that doesn't exist, so the browser got stuck on every page. The setting is removed and all pages load again.)*
