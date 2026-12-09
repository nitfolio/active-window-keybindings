#!/usr/bin/env bash
# Active Window Keybindings installer for Omarchy 4.5+ (Quattro shell).
#
#   ./install.sh                     install, enable and bind Super+Shift+K
#   ./install.sh --key "SUPER + ALT + L"
#   ./install.sh --no-bind           never touch ~/.config/hypr/bindings.lua
#   ./install.sh --no-restart        do not restart the Omarchy shell at the end
#
# Safety rules this script follows:
#   * The new copy is staged in a temporary folder and validated BEFORE anything
#     installed is changed.
#   * An existing install is never deleted: it is moved to a hidden backup folder
#     next to it, and moved back if enabling the new copy fails.
#   * A plugin folder managed by `omarchy plugin add` (a git checkout) is left
#     alone; use `omarchy plugin update` for those.
#   * bindings.lua is only touched when the hotkey is added (never with --no-bind).
#     It is backed up (and the backup verified) first, only this plugin's own line
#     is appended in place, and the backup is restored if Hyprland rejects it.
set -euo pipefail

ID="io.github.nitfolio.active-window-keybindings"
KEY="SUPER + SHIFT + K"
DO_BIND=1
DO_RESTART=1
RETRY_SLEEP="${RETRY_SLEEP:-1}"

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]
  --key "MODS + KEY"   hotkey to bind (default: "SUPER + SHIFT + K")
  --no-bind            never touch ~/.config/hypr/bindings.lua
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

for c in omarchy omarchy-shell jq hyprctl tar; do
  command -v "$c" >/dev/null 2>&1 \
    || die "'$c' not found. Active Window Keybindings needs Omarchy 4.5+ (Quattro shell)."
done

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
PLUGINS="$CFG/omarchy/plugins"
DEST="$PLUGINS/$ID"
BINDINGS="$CFG/hypr/bindings.lua"
MARK="-- active-window-keybindings (added by install.sh)"
TS="$(date +%Y%m%d%H%M%S)"
STAGE=""
BACKUP=""

cleanup() { [[ -n "$STAGE" && -d "$STAGE" ]] && rm -rf "$STAGE"; return 0; }
trap cleanup EXIT

# A git checkout here was created by `omarchy plugin add`; do not replace it.
if [[ -e "$DEST/.git" ]]; then
  die "$DEST is managed by 'omarchy plugin add' (a git checkout). Use: omarchy plugin update $ID"
fi

# 1. Stage a copy and validate it. Nothing installed has been touched yet.
say "Preparing a copy of the plugin"
mkdir -p "$CFG/omarchy" "$PLUGINS"
STAGE="$(mktemp -d "$CFG/omarchy/.$ID.stage.XXXXXX")"
tar -C "$SRC" --exclude='./tests' --exclude='./.git' --exclude='*.zip' -cf - . | tar -C "$STAGE" -xf -
chmod +x "$STAGE/scripts/collect.sh" "$STAGE/uninstall.sh" 2>/dev/null || true

say "Validating the plugin"
omarchy plugin validate "$STAGE" || die "Validation failed. Nothing was changed."

# 2. Swap it in. The previous install, if any, is moved aside, never deleted.
restore_previous() {
  if [[ -n "$BACKUP" && -d "$BACKUP" ]]; then
    [[ -e "$DEST" ]] && rm -rf "$DEST"   # this is the copy we just placed
    mv "$BACKUP" "$DEST"
    omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
    warn "Restored your previous install."
  elif [[ -e "$DEST" ]]; then
    rm -rf "$DEST"                       # nothing existed before; remove our copy
  fi
}

say "Installing to $DEST"
if [[ -e "$DEST" ]]; then
  BACKUP="$PLUGINS/.$ID.bak.$TS"
  mv "$DEST" "$BACKUP"
fi
if ! mv "$STAGE" "$DEST"; then
  restore_previous
  die "Could not place the new copy."
fi
STAGE=""

# 3. Load and enable. The shell must rescan before it knows a new plugin.
say "Loading and enabling the plugin"
enabled=0
for _ in 1 2 3; do
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  sleep "$RETRY_SLEEP"
  if omarchy plugin enable "$ID"; then enabled=1; break; fi
done
if ((!enabled)); then
  restore_previous
  die "Could not enable $ID. Try 'omarchy restart shell', then run this installer again."
fi
[[ -n "$BACKUP" ]] && say "Your previous install was kept at $BACKUP (delete it when you no longer need it)."

# 4. Hotkey. Skipped entirely with --no-bind.
if ((DO_BIND)); then
  LINE="o.bind(\"$KEY\", \"Active window keybindings\", \"omarchy-shell shell toggle $ID\")"
  if [[ ! -f "$BINDINGS" ]]; then
    warn "$BINDINGS not found. Add this line to your Hyprland bindings yourself:"
    echo "  $LINE"
  elif grep -qF -- "omarchy-shell shell toggle $ID" "$BINDINGS"; then
    say "The hotkey is already in $BINDINGS"
  else
    mods="${KEY% + *}"; mods="${mods// + / }"; key="${KEY##* + }"
    if omarchy menu keybindings --print 2>/dev/null | grep -qE "^${mods} \+ ${key} +→"; then
      warn "$KEY is already used by another binding, so no hotkey was added."
      warn "Re-run with a different chord:  ./install.sh --key \"SUPER + SHIFT + J\""
    else
      BKP="$BINDINGS.bak.$TS"
      if ! { [[ -w "$BINDINGS" ]] && cp -p "$BINDINGS" "$BKP" 2>/dev/null && cmp -s "$BINDINGS" "$BKP"; }; then
        rm -f "$BKP"
        warn "Could not back up $BINDINGS (or it is not writable), so no hotkey was added."
        warn "The plugin is installed. Add this line to your Hyprland bindings yourself:"
        echo "  $LINE"
      else
        pre_err="$(hyprctl configerrors 2>/dev/null || true)"
        printf '\n%s\n%s\n' "$MARK" "$LINE" >> "$BINDINGS"
        reload_failed=0
        hyprctl reload >/dev/null 2>&1 || reload_failed=1
        post_err="$(hyprctl configerrors 2>/dev/null || true)"
        if ((reload_failed)) || { [[ -n "${post_err//[[:space:]]/}" ]] && [[ "$post_err" != "$pre_err" ]]; }; then
          warn "Hyprland rejected the new binding, so your previous bindings.lua was restored."
          [[ -n "${post_err//[[:space:]]/}" ]] && echo "$post_err" >&2
          # Write through the path so a symlinked bindings.lua stays a symlink.
          if cat "$BKP" > "$BINDINGS" && cmp -s "$BKP" "$BINDINGS"; then
            hyprctl reload >/dev/null 2>&1 || true
          else
            warn "Could not restore $BINDINGS automatically. Your original is at $BKP; copy it back yourself."
          fi
          warn "The plugin is installed but has no hotkey. Add a line like this yourself:"
          echo "  $LINE"
        else
          say "Added $KEY to $BINDINGS (backup: $BKP)"
        fi
      fi
    fi
  fi
fi

if ((DO_RESTART)); then
  say "Restarting the Omarchy shell"
  omarchy restart shell || warn "Could not restart the shell; run 'omarchy restart shell' yourself."
fi

cat <<EOF

Done. Try it: focus any window and press ${KEY}.
Check status:   omarchy plugin list | grep active-window-keybindings
Uninstall:      ${DEST}/uninstall.sh
EOF
