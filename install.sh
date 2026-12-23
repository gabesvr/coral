#!/bin/sh
# Links the `coral` command into ~/.local/bin and writes a default config. Run again after moving the folder.
set -e
here=$(dirname "$(readlink -f "$0")")
command -v qs >/dev/null || command -v quickshell >/dev/null || {
    echo "Coral needs Quickshell 0.3 or newer: https://quickshell.org/docs/guide/install-setup/" >&2; exit 1; }
mkdir -p "$HOME/.local/bin" "${XDG_CONFIG_HOME:-$HOME/.config}/coral"
ln -sfn "$here/bin/coral" "$HOME/.local/bin/coral"
conf="${XDG_CONFIG_HOME:-$HOME/.config}/coral/config.json"
[ -e "$conf" ] || cp "$here/config.example.json" "$conf"
echo "Done. Start with: coral"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "Note: add ~/.local/bin to your PATH first." ;; esac
