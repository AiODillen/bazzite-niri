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
| Controllers | `bazzite-niri-gamepad-idle`: input counts as activity, so the screen does not lock mid-game |
| Media keys | `playerctl` |
| Admin prompts | KDE polkit agent |
| Passwords | KWallet, unlocked at login and shared with Plasma |
| Corsair devices | `ckb-next` |

`mako`, `swayidle`, the controller helper, the polkit agent and the KWallet unlock are started by `niri.service`, so they do not run in Plasma.
To keep Plasma unchanged, the image also removes mako's D-Bus activation file and masks `oo7-daemon`, which would compete with KWallet.

A daily check shows a notification when the booted image is more than 7 days old.

## Look

[Catppuccin Mocha](https://catppuccin.com) with mauve accent, taken from [my dotfiles](https://github.com/AiODillen/dotfiles).
It applies to niri, mako, fuzzel and swaylock, not to Plasma. Each has a system config in `/etc`; a config in your home folder takes priority.

## Gaming

Steam, gamescope and MangoHud come from Bazzite. The niri config adds:

- VRR on `DP-1`, only while a known game is on screen. Known launchers such as Battle.net are left out. Turn it off until the next login with `niri msg output DP-1 vrr off`.
- No borders, shadows or rounded corners on games.
- Steam notifications at the bottom right, without taking focus.
- No mouse acceleration and no hot corner.

Games are recognised by app ID. If one is missing, run `niri msg windows` while it is open and add its app ID to the game and VRR rules.
niri 26.04 has no HDR or tearing support.

If a game has problems with fullscreen or mouse capture, try these Steam launch options with your resolution and refresh rate:

```
gamescope -f -W 3440 -H 1440 -w 3440 -h 1440 -r 175 --force-grab-cursor --backend sdl -- %command%
```

## First keys

`Mod` is the Super key.

| Keys | Action |
|---|---|
| `Mod+F1` | Show the important keys |
| `Mod+Space` | Launcher |
| `Mod+T` / `Mod+E` | Konsole / Dolphin |
| `Mod+A` / `Mod+D` | Previous / next window column |
| `Mod+W` / `Mod+S` | Workspace up / down |
| `Mod+Shift+W` | Show the column as tabs, or stacked again |
| `Mod+Q` | Close the window |
| `Mod+Shift+F` | Fullscreen |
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
