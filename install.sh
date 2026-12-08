#!/usr/bin/env bash
# Active Window Keybindings installer for Omarchy 4.5+ (Quattro shell).
#
#   ./install.sh                     install, enable and bind Super+Shift+K
#   ./install.sh --key "SUPER + ALT + L"
#   ./install.sh --no-bind           do not touch ~/.config/hypr/bindings.lua
#   ./install.sh --no-restart        do not restart the Omarchy shell at the end
#
# Safe to re-run: it replaces the installed copy, never duplicates the hotkey,
# backs up bindings.lua before editing it, and skips a chord that is taken.
set -euo pipefail

ID="io.github.nitfolio.active-window-keybindings"
KEY="SUPER + SHIFT + K"
DO_BIND=1
DO_RESTART=1

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]
  --key "MODS + KEY"   hotkey to bind (default: "SUPER + SHIFT + K")
  --no-bind            do not touch ~/.config/hypr/bindings.lua
  --no-restart         do not restart the Omarchy shell at the end
  -h, --help           show this help
EOF
}

while (($#)); do
  case "$1" in
    --key)        KEY="${2:?--key needs a value, e.g. \"SUPER + SHIFT + K\"}"; shift 2 ;;
    --no-bind)    DO_BIND=0; shift ;;
    --no-restart) DO_RESTART=0; shift ;;
    -h|--help)    usage; exit 0 ;;
    *)            echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }

for c in omarchy omarchy-shell jq hyprctl; do
  command -v "$c" >/dev/null 2>&1 \
    || die "'$c' not found. Active Window Keybindings needs Omarchy 4.5+ (Quattro shell)."
done

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$CFG/omarchy/plugins/$ID"
BINDINGS="$CFG/hypr/bindings.lua"
MARK="-- active-window-keybindings (added by install.sh)"

# --- migrate from the pre-release name "Window Keys" (io.github.nitfolio.window-keys) ---
OLD_ID="io.github.nitfolio.window-keys"
OLD_DEST="$CFG/omarchy/plugins/$OLD_ID"
OLD_MARK="-- window-keys (added by install.sh)"
if [[ -d "$OLD_DEST" ]]; then
  say "Removing the old Window Keys plugin ($OLD_ID)"
  omarchy plugin disable "$OLD_ID" >/dev/null 2>&1 || true
  omarchy plugin remove "$OLD_ID" >/dev/null 2>&1 || true
  rm -rf "$OLD_DEST"
fi
if [[ -f "$BINDINGS" ]] && grep -qF "$OLD_ID" "$BINDINGS"; then
  say "Pointing your existing hotkey at the new plugin"
  cp "$BINDINGS" "$BINDINGS.bak.$(date +%Y%m%d%H%M%S)"
  sed -i -e "/$OLD_ID/s|\"Window keys\"|\"Active window keybindings\"|" \
         -e "s|$OLD_ID|$ID|g" \
         -e "s|^$OLD_MARK\$|$MARK|" "$BINDINGS"
fi

say "Installing to $DEST"
mkdir -p "$CFG/omarchy/plugins"
if [[ "$SRC" != "$DEST" ]]; then
  rm -rf "$DEST"
  mkdir -p "$DEST"
  tar -C "$SRC" --exclude='./tests' --exclude='./.git' --exclude='*.zip' -cf - . \
    | tar -C "$DEST" -xf -
fi
chmod +x "$DEST/scripts/collect.sh" 2>/dev/null || true

say "Validating the plugin"
omarchy plugin validate "$DEST"

# The shell must rescan before it knows about a newly copied plugin.
say "Loading and enabling the plugin"
enabled=0
for attempt in 1 2 3; do
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  sleep 1
  if omarchy plugin enable "$ID"; then enabled=1; break; fi
done
((enabled)) || die "Could not enable $ID. Run 'omarchy restart shell', then 'omarchy plugin enable $ID'."

if ((DO_BIND)); then
  LINE="o.bind(\"$KEY\", \"Active window keybindings\", \"omarchy-shell shell toggle $ID\")"
  if [[ ! -f "$BINDINGS" ]]; then
    warn "$BINDINGS not found. Add this line to your Hyprland bindings yourself:"
    echo "  $LINE"
  elif grep -qF "omarchy-shell shell toggle $ID" "$BINDINGS"; then
    say "Hotkey is already in $BINDINGS"
  else
    mods="${KEY% + *}"; mods="${mods// + / }"; key="${KEY##* + }"
    if omarchy menu keybindings --print 2>/dev/null | grep -qE "^${mods} \+ ${key} +→"; then
      warn "$KEY is already used by another binding, so no hotkey was added."
      warn "Re-run with a different chord:  ./install.sh --key \"SUPER + SHIFT + J\""
    else
      cp "$BINDINGS" "$BINDINGS.bak.$(date +%Y%m%d%H%M%S)"
      printf '\n%s\n%s\n' "$MARK" "$LINE" >> "$BINDINGS"
      say "Added $KEY to $BINDINGS (a backup was saved next to it)"
      hyprctl reload >/dev/null
      errs="$(hyprctl configerrors 2>/dev/null || true)"
      if [[ -n "${errs//[[:space:]]/}" ]]; then
        warn "Hyprland reported config errors:"
        echo "$errs" >&2
      fi
    fi
  fi
fi

if ((DO_RESTART)); then
  say "Restarting the Omarchy shell"
  omarchy restart shell || warn "Could not restart the shell; run 'omarchy restart shell' yourself."
fi

cat <<EOF

Done. Try it: focus any window and press ${KEY//+/+}.
Check status:   omarchy plugin list | grep active-window-keybindings
Uninstall:      ${DEST}/uninstall.sh
EOF
