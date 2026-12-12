# Remove GoodCloud from a GL.iNet router

A small script that removes the GoodCloud and AstroWarp packages from GL.iNet
firmware, hides the leftover cloud button, and checks the result.

**Based on a removal done by hand on one device: GL-E5800 (Mudi 7), firmware 4.10.4.**
The script automates those same steps. Package names may differ on other models. Run `check` first and look at what it finds.

## Before you start

- You lose GoodCloud remote management and AstroWarp. If you use them, don't run this.
- If the router is bound to a GoodCloud account, unbind it there first.
- This is **not** malware removal. If you think your router was compromised,
  follow GL.iNet's security advisory instead.

## Step by step

1. Connect to the router's Wi-Fi or LAN.

2. Download `remove-goodcloud.sh` to your computer and open a terminal in that folder.

3. Copy it to the router. Replace `192.168.8.1` if you changed the router's address.
   The password is your admin panel password.

   ```
   scp -O remove-goodcloud.sh root@192.168.8.1:/root/
   ```

4. Log in to the router:

   ```
   ssh root@192.168.8.1
   ```

5. See what is installed. This changes nothing:

   ```
   sh /root/remove-goodcloud.sh check
   ```

6. Remove it:

   ```
   sh /root/remove-goodcloud.sh remove
   ```

7. Reload the admin panel with `Ctrl+F5`. "Cloud Services" should be gone.

## What it does

1. Saves the related config files to `/root/goodcloud-backup-<date>.tar.gz`.
   Keep this file private, it may contain device tokens.
2. Stops and disables the `gl-cloud`, `rtty` and `mptun` services.
3. Removes these packages. It never uses `--force`, so `opkg` refuses if
   something else depends on one of them.

   | Package | What it is |
   |---|---|
   | `gl-sdk4-cloud`, `gl-sdk4-ui-cloud` | GoodCloud service and its page |
   | `gl-sdk4-rtty`, `rtty-openssl` | Remote terminal / remote web access |
   | `lua-eco-mqtt` | MQTT library used by the cloud service |
   | `gl-sdk4-ui-account`, `gl-sdk4-ui-goodpas` | Account and AstroWarp pages |
   | `mptun-core`, `aw-s2s` | AstroWarp tunnel and site-to-site |

4. Turns remote SSH/web access off in the leftover `rtty` config.
5. Hides the cloud button in the top bar with one CSS rule in `/www/gl_home.html`.

## FAQ

**Will a firmware update bring it back?**
Yes, and so will a factory reset. The packages are part of the read-only firmware
image; removing them only hides them. Run the script again after each update.

**Does it free up space?**
No, for the same reason.

**I see `Command failed: ubus call service delete ... (Not found)`**
Harmless. The service was not running when it was told to stop.

**How do I undo it?**
A factory reset or firmware upgrade restores the packages. The backup only contains
configuration, not the packages. To bring back just the button, delete the
`.cloud-entry` style from `/www/gl_home.html`.

**Can I block the domains too?**
Optional. These AdGuard Home rules were suggested on r/GlInet:

```
||goodcloud.xyz^
||astrowarp.net^
```

## Disclaimer

Unofficial, not affiliated with GL.iNet. No warranty, use at your own risk.
