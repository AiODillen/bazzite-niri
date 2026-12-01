#!/bin/bash
# Fails the build instead of publishing an image with a broken session.

set -euo pipefail
fail() { echo "CHECK FAILED: $*" >&2; exit 1; }

# Nothing from the Bazzite base may be removed or replaced.
changed="$(comm -23 /tmp/base-packages /tmp/new-packages)"
[[ -z "$changed" ]] || fail "base packages changed: $changed"
echo "Added packages:"; comm -13 /tmp/base-packages /tmp/new-packages

for p in waybar gnome-keyring nautilus pam_oo7; do
    ! rpm -q "$p" > /dev/null || fail "$p must not be installed"
done
for s in plasma niri; do
    [[ -f "/usr/share/wayland-sessions/$s.desktop" ]] || fail "missing $s session"
done

niri validate -c /etc/niri/config.kdl
fuzzel --check-config --config /etc/xdg/fuzzel/fuzzel.ini
# mako and swaylock have no check option. Both read the config first and then
# stop because there is no session here, so look for config errors only.
out="$(timeout 10 mako --config /etc/mako/config 2>&1 || true)"
[[ "$out" == *"connect to user bus"* && "$out" != *"parse"* ]] || fail "mako config: $out"
out="$(timeout 10 swaylock -C /etc/swaylock/config 2>&1 || true)"
[[ "$out" == *"Unable to connect to the compositor"* && "$out" != *"unrecognized"* ]] || fail "swaylock config: $out"

u=/usr/lib/systemd/user
[[ -x /usr/libexec/bazzite-niri-mako ]] || fail "mako launcher"
# Also fails when its Python modules are missing from the base.
[[ -x /usr/libexec/bazzite-niri-gamepad-idle ]] || fail "gamepad helper"
python3 -I -c 'import ast, sys; from gi.repository import Gio, GLib; ast.parse(open(sys.argv[1]).read())' \
    /usr/libexec/bazzite-niri-gamepad-idle || fail "gamepad helper"
for link in "$u"/niri.service.wants/*.service "$u"/timers.target.wants/bazzite-niri-image-age.timer; do
    [[ -e "$link" ]] || fail "dangling link: $link"
done
# The build container has no user session, so provide a runtime directory.
XDG_RUNTIME_DIR="$(mktemp -d)" systemd-analyze --user --man=no --recursive-errors=no verify \
    "$u"/niri-kwallet-pam.service "$u"/niri-polkit-agent.service \
    "$u"/mako.service "$u"/niri-swayidle.service "$u"/niri-gamepad-idle.service \
    "$u"/bazzite-niri-image-age.{service,timer}
for unit in mako niri-gamepad-idle niri-kwallet-pam niri-polkit-agent niri-swayidle; do
    for dir in /etc/systemd/user "$u"; do
        [[ ! -e "$dir/graphical-session.target.wants/$unit.service" ]] || fail "$unit would start in Plasma"
    done
done
for unit in oo7-daemon.service dbus-org.freedesktop.secrets.service; do
    [[ "$(readlink "/etc/systemd/user/$unit")" == /dev/null ]] || fail "$unit is not masked"
done

# Plasma must stay the only D-Bus activation for notifications, and nothing
# may be activatable in place of KWallet.
mapfile -t notif < <(grep -lx 'Name=org.freedesktop.Notifications' /usr/share/dbus-1/services/*)
(( ${#notif[@]} == 1 )) && grep -q plasma_waitforname "${notif[0]}" || fail "notification activation: ${notif[*]}"
! grep -lx 'Name=org.freedesktop.secrets' /usr/share/dbus-1/services/* || fail "secrets activation file present"

for portal in gnome gtk kwallet kde; do
    [[ -f "/usr/share/xdg-desktop-portal/portals/$portal.portal" ]] || fail "missing $portal portal"
done
for f in /usr/libexec/pam_kwallet_init /usr/libexec/kf6/polkit-kde-authentication-agent-1 \
         /usr/bin/{gamescope,mangohud,steam,socat,konsole,dolphin,fuzzel,mako,swaylock,swayidle,playerctl,wpctl,notify-send,xwayland-satellite}; do
    [[ -x "$f" ]] || fail "missing $f"
done
systemctl is-enabled ckb-next-daemon.service

jq -e '.default == [{"type":"reject"}]
       and .transports.docker["ghcr.io/ublue-os"][0].type == "sigstoreSigned"
       and .transports.docker["ghcr.io/aiodillen/bazzite-niri"][0].type == "sigstoreSigned"' \
    /etc/containers/policy.json > /dev/null || fail "container policy"
grep -q 'BEGIN PUBLIC KEY' /etc/pki/containers/aiodillen-bazzite-niri.pub || fail "public key"

echo "All checks passed."
