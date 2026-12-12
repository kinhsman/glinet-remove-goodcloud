#!/bin/sh
# remove-goodcloud.sh - remove GoodCloud / AstroWarp packages from a GL.iNet router
#
#   sh remove-goodcloud.sh check     report only, changes nothing (default)
#   sh remove-goodcloud.sh remove    back up, remove, verify
#
# Based on a manual removal on a GL-E5800 (Mudi 7), firmware 4.10.4.
# Run it again after every firmware upgrade or factory reset.

ROOT="${ROOT:-}"   # only used for testing
HOME_HTML="$ROOT/www/gl_home.html"
TESTED_MODEL="E5800"

# Order matters: packages that depend on others come first.
PKGS="gl-sdk4-ui-cloud gl-sdk4-cloud gl-sdk4-rtty rtty-openssl lua-eco-mqtt
gl-sdk4-ui-account gl-sdk4-ui-goodpas mptun-core aw-s2s"
SERVICES="gl-cloud rtty mptun"
BACKUP_PATHS="/etc/config/gl-cloud /etc/config/rtty /etc/config/mptun
/etc/mptun /www/gl_home.html"

installed() { opkg list-installed 2>/dev/null | grep -q "^$1 - "; }

installed_pkgs() {
    for p in $PKGS; do installed "$p" && echo "$p"; done
}

show_status() {
    echo "Packages:"
    for p in $PKGS; do
        if installed "$p"; then echo "  [installed] $p"; else echo "  [absent]    $p"; fi
    done
    echo "Services:"
    for s in $SERVICES; do
        if [ ! -x "$ROOT/etc/init.d/$s" ]; then echo "  [absent]    $s"
        elif "$ROOT/etc/init.d/$s" enabled; then echo "  [at boot]   $s"
        else echo "  [disabled]  $s"; fi
    done
}

do_remove() {
    if [ -z "$(installed_pkgs)" ]; then
        echo "No GoodCloud packages installed."
    else
        umask 077
        backup="$ROOT/root/goodcloud-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
        set --
        for f in $BACKUP_PATHS; do [ -e "$ROOT$f" ] && set -- "$@" "${f#/}"; done
        if [ $# -gt 0 ]; then
            tar -czf "$backup" -C "$ROOT/" "$@" || { echo "Backup failed, nothing changed."; exit 1; }
            echo "Backup: $backup"
        fi

        # "Command failed: ubus call service delete ... (Not found)" only means
        # that the service was not running.
        for s in $SERVICES; do
            [ -x "$ROOT/etc/init.d/$s" ] || continue
            "$ROOT/etc/init.d/$s" stop
            "$ROOT/etc/init.d/$s" disable
        done

        # No --force: opkg refuses if something else still needs a package.
        for p in $(installed_pkgs); do opkg remove "$p"; done
    fi

    # opkg keeps a modified /etc/config/rtty, so switch remote access off in it.
    if [ -f "$ROOT/etc/config/rtty" ] && uci -q get rtty.general >/dev/null; then
        uci set rtty.general.ssh_en=0
        uci set rtty.general.web_en=0
        uci commit rtty
    fi

    # The cloud button in the top bar belongs to the core UI, so just hide it.
    if [ -f "$HOME_HTML" ] && ! grep -q 'cloud-entry' "$HOME_HTML"; then
        sed -i 's#</head>#<style>.cloud-entry,.cloud-entry+.divide-right{display:none!important}</style></head>#' "$HOME_HTML"
        echo "Cloud button hidden."
    fi

    echo
    show_status
    echo
    left="$(installed_pkgs)"
    if [ -n "$left" ]; then
        echo "NOT COMPLETE. Still installed:"
        echo "$left"
        exit 1
    fi
    echo "Done. Reload the admin panel with Ctrl+F5."
}

command -v opkg >/dev/null || { echo "opkg not found: run this on the router."; exit 1; }

model="$(cat "$ROOT/tmp/sysinfo/model" 2>/dev/null)"
echo "Model: ${model:-unknown}"
case "$model" in
    *"$TESTED_MODEL"*) ;;
    *) echo "WARNING: written for the GL-E5800, not tested on this model. Read the README first." ;;
esac
echo

case "${1:-check}" in
    check)  show_status ;;
    remove)
        [ "$(id -u)" = 0 ] || [ -n "$ROOT" ] || { echo "Run as root."; exit 1; }
        do_remove ;;
    *) echo "Usage: sh $0 [check|remove]"; exit 2 ;;
esac
