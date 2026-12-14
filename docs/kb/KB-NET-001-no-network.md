# KB-NET-001: "I have no network" – what to check before you call IT

**For:** all Northwind staff · **Time needed:** 3 minutes · **Last reviewed:** 2026-12-14

> **Kurz (DE):** Kein Netzwerk? Kabel prüfen, PC neu verbinden, Kollegen fragen. Hilft das nicht, IT anrufen und die IP-Adresse aus Schritt 4 nennen.

## Signs
- The network icon at the bottom right shows a globe 🌐 or a red ✗.
- Outlook says *Disconnected*, Teams says *You're offline*, and shared drives are gone.

## Try these steps in order

**1. Check the cable (desk PCs)**
Follow the network cable from the back of your PC to the wall socket. Push both ends in until they click. A small light next to the PC's network port should be on or blinking.

**2. Ask a colleague nearby**
Does their PC work? If **nobody** in your area has network access, stop here and call IT straight away. It is probably not your PC.

**3. Reconnect**
Unplug the network cable, wait 10 seconds and plug it back in. On a laptop, turn Wi-Fi off and on again (click the network icon → Wi-Fi).

**4. Find your IP address (IT will ask for it)**
1. Press **Windows key + R**, type `cmd` and press Enter.
2. Type `ipconfig` and press Enter.
3. Look at the line **IPv4 Address**:

| You see | What it means |
|---|---|
| `10.20.x.x` | Your PC is connected. The problem is elsewhere, so call IT |
| `169.254.x.x` | Your PC did not get an address from the network. Try step 5 |
| No IPv4 line at all | The PC sees no network: back to step 1 |

**5. Restart the PC**
Save your work and restart (Start → Power → **Restart**, not *Shut down*).

## Still not working?
Call the IT service desk on **-100** or open a ticket from a colleague's PC. Tell us:
- your **PC name** (on the sticker, e.g. NW-WS-001)
- the **IPv4 address** from step 4
- **since when**, and whether colleagues are affected

⚠️ **Never plug a private switch, hub or Wi-Fi router into a desk socket.** The network switches the port off automatically for security reasons, and IT has to unlock it.

---
*IT note: a 169.254.x.x address means no DHCP reply. See fault [T1](../troubleshooting.md#t1--sales-pcs-get-169254xx) (VLAN missing on the trunk). A port switched off after a private device is fault [T3](../troubleshooting.md#t3--port-dead-after-someone-plugged-in-a-small-switch-or-a-hub).*
