#!/usr/bin/env bash
# Removes Active Window Keybindings and the hotkey line that install.sh added.
# Your own ~/.config/omarchy/active-window-keybindings/apps.json is left alone.
set -uo pipefail

ID="io.github.nitfolio.active-window-keybindings"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$CFG/omarchy/plugins/$ID"
BINDINGS="$CFG/hypr/bindings.lua"
MARK="-- active-window-keybindings (added by install.sh)"

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*" >&2; }

if command -v omarchy >/dev/null 2>&1; then
  say "Disabling and removing the plugin"
  omarchy plugin disable "$ID" >/dev/null 2>&1 || true
  omarchy plugin remove "$ID" >/dev/null 2>&1 || true
fi
# Fallback if the CLI left the folder behind.
[[ -n "$ID" && -d "$DEST" ]] && rm -rf "$DEST"

if [[ -f "$BINDINGS" ]] && grep -qxF -- "$MARK" "$BINDINGS"; then
  say "Removing the hotkey from $BINDINGS"
  cp "$BINDINGS" "$BINDINGS.bak.$(date +%Y%m%d%H%M%S)"
  tmp="$(mktemp)"
  awk -v m="$MARK" '$0==m {skip=1; next} skip {skip=0; next} {print}' "$BINDINGS" > "$tmp"
  cat "$tmp" > "$BINDINGS"
  rm -f "$tmp"
  command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1
fi

if [[ -f "$BINDINGS" ]] && grep -qF "omarchy-shell shell toggle $ID" "$BINDINGS"; then
  warn "A hotkey line for Active Window Keybindings is still in $BINDINGS (you added it by hand). Delete it yourself."
fi

command -v omarchy >/dev/null 2>&1 && omarchy restart shell >/dev/null 2>&1 || true
say "Active Window Keybindings removed."
