# OpenRGB: keep the keyboard color across replugs

The Logitech G Pro keyboard falls back to its hardware rainbow whenever it is
unplugged. OpenRGB 1.1 does not hot-plug devices, so its server never sees the
keyboard come back. This setup restarts the server on replug, which detects
the keyboard again and reapplies the profile.

| File | Installs to | How |
|---|---|---|
| `.config/OpenRGB/profiles/profile.json` | `~/.config/OpenRGB/profiles/` | directory symlinked |
| `.config/systemd/user/openrgb.service` | `~/.config/systemd/user/` | file symlinked |
| `.config/systemd/user/openrgb-keyboard-replug.service` | `~/.config/systemd/user/` | file symlinked |
| `system/openrgb/etc/udev/rules.d/61-openrgb-gpro-replug.rules` | `/etc/udev/rules.d/` | copied by `install.sh` |

The chain on replug: udev sees USB device `046d:c339` added, the rule asks the
user's systemd for `openrgb-keyboard-replug.service`, and that unit waits 2 s
for the keyboard to finish USB init, then restarts `openrgb.service`. The
server starts with `--profile profile`, so it loads `profile.json`.

The unit also runs once at login, because the keyboard is already present when
the user's systemd starts. That is useful: at boot `openrgb.service` can start
before the login session grants access to the HID devices, and detect nothing.

## Install

```sh
ln -s ~/coding/dotfiles/.config/OpenRGB/profiles ~/.config/OpenRGB/profiles
ln -s ~/coding/dotfiles/.config/systemd/user/openrgb.service ~/.config/systemd/user/
ln -s ~/coding/dotfiles/.config/systemd/user/openrgb-keyboard-replug.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now openrgb.service
sudo sh system/openrgb/install.sh
```

## Traps worth knowing before editing

**Profile entries match on device name.** OpenRGB 1.1 detects the keyboard as
`PRO Gaming Keyboard` (HID++ driver). Profiles saved by 0.9 call it
`Logitech G Pro RGB Mechanical Gaming Keyboard`, and an entry with the old
name is silently ignored: the server still logs `Profile loaded successfully`.
Regenerate an entry from real hardware rather than editing names by hand:

```sh
systemctl --user stop openrgb.service
openrgb --noautoconnect -d "PRO Gaming Keyboard" -m static -c 40A0FF -sp tmp
# copy the keyboard entry from profiles/tmp.json into profile.json, delete tmp.json
systemctl --user start openrgb.service
```

The `/dev/hidrawN` location in an entry does not need to match: it changes on
replug and the entry still applies.

**Colors in `profile.json` are stored as `0x00BBGGRR`,** not RGB. Sky blue
`#40A0FF` is `0xFFA040` (16752704). The CLI `-c` flag takes normal `RRGGBB`.

**`openrgb --client` cannot drive the running server from the CLI.** It
connects, then runs the command before the device list arrives, so it fails
with `Cannot find device`. Change the profile and restart the server instead.
