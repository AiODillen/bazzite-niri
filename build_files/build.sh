#!/bin/bash

set -ouex pipefail

rpm -qa --qf '%{NAME} %{EVR} %{ARCH}\n' | sort > /tmp/base-packages

### Packages
# Fedora repos only, no optional dependencies (niri recommends waybar and gnome-keyring).
dnf5 install -y \
    --repo=fedora --repo=updates --repo=updates-archive \
    --setopt=install_weak_deps=False \
    ckb-next \
    fuzzel \
    mako \
    niri \
    playerctl \
    swayidle \
    swaylock \
    xdg-desktop-portal-gnome

rpm -qa --qf '%{NAME} %{EVR} %{ARCH}\n' | sort > /tmp/new-packages

### Files
cp -avf "/ctx/system_files"/. /

### Keep the Plasma session unchanged
# mako and Plasma both register org.freedesktop.Notifications for D-Bus
# activation. Under niri, mako is started by niri.service instead.
rm /usr/share/dbus-1/services/fr.emersion.mako.service
# xdg-desktop-portal-gnome requires oo7-portal, which requires oo7-daemon.
# The daemon competes with KWallet for org.freedesktop.secrets.
for unit in oo7-daemon.service dbus-org.freedesktop.secrets.service; do
    ln -sf /dev/null "/etc/systemd/user/${unit}"
done

systemctl enable ckb-next-daemon.service

### Only accept this image when it is signed with our key
install -Dm644 /ctx/cosign.pub /etc/pki/containers/aiodillen-bazzite-niri.pub
jq '.transports.docker["ghcr.io/aiodillen/bazzite-niri"] = [{
      "type": "sigstoreSigned",
      "keyPath": "/etc/pki/containers/aiodillen-bazzite-niri.pub",
      "signedIdentity": {"type": "matchRepository"}
    }]' /etc/containers/policy.json > /tmp/policy.json
install -m644 /tmp/policy.json /etc/containers/policy.json

install -d /usr/share/bazzite-niri
date +%s > /usr/share/bazzite-niri/build-epoch

/ctx/check.sh

# Leftovers that bootc container lint warns about
rm -rf /run/dnf /var/lib/dnf/repos
