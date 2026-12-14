# Remove GoodCloud from a GL.iNet router

A small script that removes the GoodCloud and AstroWarp packages from GL.iNet
firmware, hides the leftover cloud button, and checks the result.

**Based on a removal done by hand on one device: GL-E5800 (Mudi 7), firmware 4.10.4.**
The script automates those same steps. Package names may differ on other models. Run `check` first and look at what it finds.

**GL-MT3000 (Beryl AX), firmware 4.11.4:** removal and upgrade survival were
checked against the official firmware in an emulator, not on a physical router.
Upgrade survival has not been tested on the E5800.

## Before you start

- You lose GoodCloud remote management and AstroWarp. If you use them, don't run this.
- If the router is bound to a GoodCloud account, unbind it there first.
- This is **not** malware removal. If you think your router was compromised,
  follow GL.iNet's security advisory instead.

## One-line install

Log in to the router (`ssh root@192.168.8.1`, password is your admin panel
password), then paste:

```
wget -qO /tmp/rg.sh https://raw.githubusercontent.com/kinhsman/glinet-remove-goodcloud/main/remove-goodcloud.sh && sh /tmp/rg.sh install
```

Then reload the admin panel with `Ctrl+F5`. "Cloud Services" should be gone.

To only look, without changing anything, replace `install` with `check`.

## Firmware upgrades

A firmware upgrade brings the packages back. `install` handles that: it keeps a
copy of the script through the upgrade and removes them again a few minutes
after boot.

- **Keep settings must be on** when you upgrade.
- After a factory reset, or an upgrade without keeping settings, run the one-line
  install again.
- To see what happened after an upgrade: `logread -e remove-goodcloud`

To undo it all (then reboot):

```
sh /etc/remove-goodcloud/remove-goodcloud.sh uninstall
```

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

**Does it free up space?**
No, for the same reason.

**I see `Command failed: ubus call service delete ... (Not found)`**
Harmless. The service was not running when it was told to stop.

**How do I undo it?**
Run `uninstall` (see Firmware upgrades) and reboot. The removed packages are put
back from the firmware's own read-only copy, so no download is needed. The cloud
button and the remote access switches go back to how the firmware ships them.

**Can I block the domains too?**
Optional. These AdGuard Home rules were suggested on r/GlInet:

```
||goodcloud.xyz^
||astrowarp.net^
```

## Disclaimer

Unofficial, not affiliated with GL.iNet. No warranty, use at your own risk.
