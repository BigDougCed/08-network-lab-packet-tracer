# Scenario 8: Wrong hosts-file entry

| | |
|---|---|
| **Symptom** | "One website doesn't load on my PC. It works for everyone else." |
| **Layer** | 7: name resolution on the client |
| **Machine** | NW-WS-001 (Windows 11) |
| **Status** | ✅ Reproduced 2026-12-09 |

## Story
An old entry in the PC's `hosts` file (from a test or an old server migration) points a name to an address that no longer exists. The hosts file is checked **before** DNS, so this one PC goes to the wrong place.

## Broke it
```powershell
Add-Content -Path "$env:windir\System32\drivers\etc\hosts" -Value "10.99.99.99 www.example.com"
```

## Diagnosed it
| Step | Command | Result | Meaning |
|---|---|---|---|
| Where does the PC go? | `ping -n 1 www.example.com` | Pinging **[10.99.99.99]**, *Request timed out* | Windows resolves the name to the wrong address |
| What does DNS say? | `nslookup www.example.com` | **172.66.147.243**, 104.20.23.154 (+ IPv6) | DNS is correct |
| Why the difference? | `Get-Content …\drivers\etc\hosts \| Select-Object -Last 3` | `10.99.99.99 www.example.com` | **The cause:** a hosts-file entry overrides DNS |

![Hosts entry](../../screenshots/net-s8-hosts-entry.png)

**Key point:** `nslookup` asks the DNS server directly and ignores the hosts file and the local cache. `ping` and the browser use Windows' own resolver, which checks the hosts file first. **When nslookup is right but the PC goes somewhere else, check the hosts file and the DNS cache.**

## Fixed it
```powershell
(Get-Content "$env:windir\System32\drivers\etc\hosts") | Where-Object { $_ -notmatch "www.example.com" } | Set-Content "$env:windir\System32\drivers\etc\hosts"
ipconfig /flushdns
ping -n 1 www.example.com
```
Result: *Successfully flushed the DNS Resolver Cache* · ping now goes to **172.66.147.243**, reply in 24 ms.

![Fixed](../../screenshots/net-s8-fixed.png)

## Prevention
- Standard users can't edit the hosts file (admin rights needed).
- Microsoft Defender flags hosts-file changes for well-known domains, so alerts like that are worth a look.
- Remove test entries right after a migration or test.

## Explaining it to the user
> „Auf Ihrem PC war noch eine alte Notiz gespeichert, die diese Webseite zu einer falschen Adresse geschickt hat. Bei Ihren Kollegen gab es diese Notiz nicht. Ich habe sie gelöscht, die Seite lädt jetzt wieder."

*(Your PC still had an old note that sent this website to the wrong address. Your colleagues didn't have that note. I deleted it and the page loads again.)*
