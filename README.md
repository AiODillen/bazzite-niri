# bazzite-niri

[Bazzite](https://bazzite.gg) (KDE, `bazzite:stable`) with [niri](https://github.com/niri-wm/niri) as an additional session.
Plasma is unchanged: pick either one at the login screen. There is no bar or shell.

Built from [ublue-os/image-template](https://github.com/ublue-os/image-template). Not affiliated with Universal Blue.

## What is added

Packages come from the Fedora repos only, without optional dependencies. The build fails if a package from the Bazzite base would be changed.

| Part | Solution |
|---|---|
| Compositor, X11 apps | `niri`, `xwayland-satellite` |
| Portals | GNOME (screen sharing), GTK (file picker and fallback), KWallet (secrets) |
| Launcher, notifications | `fuzzel`, `mako` |
| Lock and idle | `swaylock`, `swayidle`: lock after 10 minutes and before sleep |
| Media keys | `playerctl` |
| Admin prompts | KDE polkit agent |
| Passwords | KWallet, unlocked at login and shared with Plasma |
| Corsair devices | `ckb-next` |

`mako`, `swayidle`, the polkit agent and the KWallet unlock are started by `niri.service`, so they do not run in Plasma.
To keep Plasma unchanged, the image also removes mako's D-Bus activation file and masks `oo7-daemon`, which would compete with KWallet.

A daily check shows a notification when the booted image is more than 7 days old.

## Look

[Catppuccin Mocha](https://catppuccin.com) with mauve accent, taken from [my dotfiles](https://github.com/AiODillen/dotfiles).
It applies to niri, mako, fuzzel and swaylock, not to Plasma. Each has a system config in `/etc`; a config in your home folder takes priority.

## First keys

`Mod` is the Super key.

| Keys | Action |
|---|---|
| `Mod+F1` | Show the important keys |
| `Mod+T` / `Mod+E` / `Mod+D` | Konsole / Dolphin / launcher |
| `Mod+Q` | Close the window |
| `Super+Alt+L` | Lock |
| `Mod+Shift+E` | Log out |

To change the config, copy it first. niri reloads it when you save:

```bash
mkdir -p ~/.config/niri && cp /etc/niri/config.kdl ~/.config/niri/
```

## Install

Check the signature with the key from this repo:

```bash
cosign verify --key cosign.pub ghcr.io/aiodillen/bazzite-niri:latest
```

The first switch cannot be checked by the system because the key is part of the image. Use the digest that was just verified:

```bash
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/aiodillen/bazzite-niri@sha256:<digest>
```

After the reboot, follow the `latest` tag with signature checks enabled:

```bash
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/aiodillen/bazzite-niri:latest
```

Go back to plain Bazzite:

```bash
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/ublue-os/bazzite:stable
```

## Build locally

```bash
just build
```

`build_files/build.sh` makes the changes and `build_files/check.sh` checks the result.
