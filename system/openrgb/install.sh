#!/bin/sh
# Install the udev rule that reapplies the OpenRGB profile when the Logitech
# G Pro keyboard is plugged in (see ./README.md).
#
# The rule is copied, never symlinked: udev reads it as root, so it must not
# point into a user-writable home.
#
# Usage:
#   sudo sh install.sh              install for real
#   DESTDIR=/tmp/x sh install.sh    stage into a prefix (no root needed; for testing)
#
# Idempotent: safe to re-run.

set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DESTDIR=${DESTDIR:-}

if [ -z "$DESTDIR" ] && [ "$(id -u)" -ne 0 ]; then
    echo "error: run as root (sudo sh $0), or set DESTDIR to stage elsewhere." >&2
    exit 1
fi

# mode:relative path -- the path under $SRC mirrors the destination exactly.
FILES="
0644:etc/udev/rules.d/61-openrgb-gpro-replug.rules
"

for entry in $FILES; do
    mode=${entry%%:*}
    rel=${entry#*:}
    dst="$DESTDIR/$rel"
    install -d -m 0755 "$(dirname "$dst")"
    install -m "$mode" "$SRC/$rel" "$dst"
    echo "  $rel  ($mode)"
done

if [ -z "$DESTDIR" ]; then
    udevadm control --reload
    echo "  udev rules reloaded"
fi

echo
echo "checks:"

rule="$DESTDIR/etc/udev/rules.d/61-openrgb-gpro-replug.rules"
unit=$(sed -n 's/.*SYSTEMD_USER_WANTS}+="\([^"]*\)".*/\1/p' "$rule")
user_home=${SUDO_USER:+$(getent passwd "$SUDO_USER" | cut -d: -f6)}
user_home=${user_home:-$HOME}

if [ -e "$user_home/.config/systemd/user/$unit" ]; then
    echo "  ok    rule starts $unit, which is linked in ~/.config/systemd/user"
else
    echo "  FAIL  rule starts $unit, but it is not in $user_home/.config/systemd/user" >&2
    echo "        symlink it from the repo's .config/systemd/user/ (see README)" >&2
fi

echo
echo "Done. Test: unplug the keyboard and plug it back in. It shows the"
echo "hardware rainbow, then the profile color after about 3 seconds."
echo "  journalctl --user -u openrgb-keyboard-replug.service -n 5"
