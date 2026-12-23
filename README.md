<div align="center">

<img src="media/coral.webp" width="440" alt="Coral, a small pixel crab, walking and dancing across changing patterned worlds">

# Coral

**A tiny crab that lives on your Linux desktop.**<br>
It walks along your screen, hangs from the top edge, dances to your music and keeps you company while Claude Code works.

[![License: MIT](https://img.shields.io/badge/license-MIT-d97757)](LICENSE)
[![Quickshell](https://img.shields.io/badge/built%20with-Quickshell-d97757)](https://quickshell.org)
[![Wayland](https://img.shields.io/badge/for-Wayland-d97757)](#requirements)

[Português](README.pt-BR.md)

</div>

## What it does

<img src="media/moods.gif" width="920" alt="Eight of Coral's moods: typing, thinking, drinking coffee, dancing with headphones, celebrating, in love, waving and laughing">

- **Never sits still.** It wanders between the corners, climbs up and crosses the top of your screen hand over hand, then floats down with an umbrella.
- **Works when Claude Code works.** It types, thinks and takes coffee breaks, then throws confetti when the job is done.
- **Hears your music.** When any media player starts, it puts on headphones and goes dancing.
- **Watches you.** Its eyes follow the pointer, and it waves when you come close (Hyprland only).
- **Reads your messages, if you let it.** WhatsApp and Telegram notifications get a laugh, a heart or a surprised face. Off by default.
- **Likes being clicked.** Click for a hop, a heart or a snip. Five fast clicks make it dizzy. Right-click sends it to sleep.

It is one small window that lets clicks through everywhere except on the crab, and it hides when something is fullscreen. On a Ryzen 7 laptop it used about 1% of one core at rest, 4% while dancing, and 61 MB of memory.

## Requirements

- A Wayland compositor with layer-shell support. Tested on Hyprland; Sway, niri, KDE and others should work, but nobody has checked yet.
- [Quickshell](https://quickshell.org/docs/guide/install-setup/) 0.3 or newer. On Arch: `sudo pacman -S quickshell`
- `dbus-monitor`, only for message reactions. Most systems already have it.

## Install

```sh
git clone https://github.com/gabesvr/coral ~/.local/share/coral
~/.local/share/coral/install.sh
coral
```

To start it with your session, add `coral` to your compositor's autostart. In a Hyprland `.conf`:

```ini
exec-once = coral
```

## Commands

| Command | What happens |
|---|---|
| `coral` | Starts Coral in the background |
| `coral stop` | Stops it |
| `coral toggle` | Hides it or brings it back |
| `coral hang` / `coral home` | Sends it to the top / back to the floor |
| `coral play wave` | Plays one action. `coral help` lists them all |

## Settings

Edit `~/.config/coral/config.json`. Changes apply as soon as you save.

| Key | Default | Meaning |
|---|---|---|
| `when` | `"always"` | `"claude"` shows Coral only while the Claude app or Claude Code is open |
| `screen` | `""` | Output to live on, such as `"DP-1"`. Empty means the first one |
| `dockWidth` | `0` | Width of a centered dock, so Coral does not walk behind it |
| `barHeight` | `0` | Height of a full-width top bar. Coral hangs from its lower edge |
| `islandWidth` | `0` | Width of a centered pill at the top, such as a "dynamic island". Coral hangs from the pill instead |
| `islandHeight`, `islandTop` | `36`, `8` | Height of the pill and its distance from the top |
| `messages` | `false` | React to WhatsApp and Telegram notifications |

## Privacy

Coral makes no network connections and writes nothing except Quickshell's own log.

- **Claude Code:** it only checks whether a session file in `~/.claude/projects` changed in the last 25 seconds. It never opens the files.
- **Messages:** with `messages` on, it sees notifications on your session bus. It ignores every app except WhatsApp and Telegram, uses the text once to pick a reaction, and keeps none of it.

## Uninstall

```sh
coral stop
rm -r ~/.local/bin/coral ~/.local/share/coral ~/.config/coral
```

## Credits

Made by [Gabriel](https://github.com/gabesvr) with Claude Code. Released under the [MIT License](LICENSE).

Coral is an unofficial fan project, inspired by the little crab from Claude Code. It is not affiliated with or endorsed by Anthropic.
