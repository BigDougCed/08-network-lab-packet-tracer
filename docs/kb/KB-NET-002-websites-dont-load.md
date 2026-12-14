# KB-NET-002: Websites don't open, but other things still work

**For:** all Northwind staff · **Time needed:** 2 minutes · **Last reviewed:** 2026-12-14

> **Kurz (DE):** Webseiten laden nicht, Teams oder E-Mail gehen aber noch? Anderen Browser testen, DNS-Speicher leeren, dann IT anrufen und die Fehlermeldung nennen.

## Signs
- The browser shows **"This site can't be reached"**, **"DNS_PROBE_FINISHED_NXDOMAIN"** or **"Server not found"**.
- Some things still work, for example a Teams call that was already running, or the shared drives.

## Try these steps in order

**1. Check the address**
A typo is the most common cause. Re-type the address, or open it from your bookmarks.

**2. Try a second website and a second browser**
Open `www.microsoft.com` in **Edge** and in **Chrome** (if installed).

| Result | What it means |
|---|---|
| Only one website fails | The website itself may be down. Try again later |
| Only one browser fails | A browser setting is the problem. Call IT and say which browser |
| Every website fails | Go to step 3 |

**3. Clear the PC's name memory (DNS cache)**
1. Press **Windows key + R**, type `cmd` and press Enter.
2. Type `ipconfig /flushdns` and press Enter. You should see *Successfully flushed the DNS Resolver Cache*.
3. Close the browser completely, open it again and retry.

**4. Restart the PC**
Save your work and restart (Start → Power → **Restart**).

## Still not working?
Call the IT service desk on **-100** or open a ticket. Tell us:
- the **exact error message** (a screenshot is best: **Windows key + Shift + S**)
- **which websites** you tried and in **which browser**
- whether **colleagues** have the same problem

---
*IT note: "IP works, names don't" is almost always DNS. Check the DNS server with `ipconfig /all` and test with `nslookup`. Examples: fault [T4](../troubleshooting.md#t4--websites-dont-load-but-ping-to-an-ip-works) (wrong DNS server in the DHCP pool), ticket [INC-1004](https://github.com/BigDougCed/06-helpdesk-ticketing-zammad/blob/main/tickets/INC-1004-wrong-dns.md), Windows scenarios 6 (proxy) and 8 (hosts file) in [windows-client](../windows-client/README.md). A healthy lookup is shown in [wireshark.md](../wireshark.md#2-dns-how-a-name-becomes-an-ip-address).*
