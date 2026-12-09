#!/usr/bin/env bash
# Removes Active Window Keybindings and the hotkey line that install.sh added.
#
#   * Only the exact binding this plugin's installer owns is removed: the marker
#     comment plus the line after it, and only if that line is this plugin's
#     own `o.bind(...)`. Anything else is left in place with a warning.
#   * bindings.lua is backed up and the backup verified first (no backup, no edit).
#     The file is rewritten in place, so a symlink to your dotfiles stays a symlink.
#     The backup is restored if Hyprland rejects the change.
#   * Nothing is deleted outright: a leftover plugin folder is moved aside.
#   * Your own ~/.config/omarchy/active-window-keybindings/ files (apps.json, config.json) are never touched.
set -uo pipefail

ID="io.github.nitfolio.active-window-keybindings"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
PLUGINS="$CFG/omarchy/plugins"
DEST="$PLUGINS/$ID"
BINDINGS="$CFG/hypr/bindings.lua"
MARK="-- active-window-keybindings (added by install.sh)"
TS="$(date +%Y%m%d%H%M%S)"

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*" >&2; }

if command -v omarchy >/dev/null 2>&1; then
  say "Disabling and removing the plugin"
  omarchy plugin disable "$ID" >/dev/null 2>&1 || true
  omarchy plugin remove "$ID" >/dev/null 2>&1 || true
fi

# If the CLI left the folder behind, move it aside, but only if it really is this plugin.
if [[ -d "$DEST" ]]; then
  owner=""
  [[ -f "$DEST/manifest.json" ]] && command -v jq >/dev/null 2>&1 && owner="$(jq -r '.id // empty' "$DEST/manifest.json" 2>/dev/null || true)"
  if [[ "$owner" == "$ID" ]]; then
    KEEP="$PLUGINS/.$ID.removed.$TS"
    if mv "$DEST" "$KEEP"; then
      say "Moved the leftover plugin folder to $KEEP (delete it if you do not need it)"
    fi
  else
    warn "$DEST is not this plugin's folder, so it was left alone."
  fi
fi

# Put the backup's contents back into bindings.lua. Writing through the path (not
# replacing it) keeps a symlinked bindings.lua pointing at the user's dotfiles.
restore_bindings() {
  if cat "$BKP" > "$BINDINGS" && cmp -s "$BKP" "$BINDINGS"; then
    hyprctl reload >/dev/null 2>&1 || true
    warn "Hyprland rejected the change, so your previous bindings.lua was restored."
  else
    warn "Could not restore $BINDINGS automatically. Your original is at $BKP; copy it back yourself."
  fi
}

if [[ -f "$BINDINGS" ]]; then
  n="$(grep -nxF -- "$MARK" "$BINDINGS" | head -1 | cut -d: -f1)"
  if [[ -n "$n" ]]; then
    next="$(sed -n "$((n + 1))p" "$BINDINGS")"
    own="^o\\.bind\\(\"[^\"]+\", \"Active window keybindings\", \"omarchy-shell shell toggle ${ID//./\\.}\"\\)\$"
    if printf '%s\n' "$next" | grep -qE -- "$own"; then
      BKP="$BINDINGS.bak.$TS"
      NEW="$(mktemp)"
      if [[ ! -w "$BINDINGS" ]]; then
        warn "$BINDINGS is not writable, so nothing was changed. Remove the marker and the line after it yourself."
      elif ! { cp -p "$BINDINGS" "$BKP" 2>/dev/null && cmp -s "$BINDINGS" "$BKP"; }; then
        warn "Could not make a backup of $BINDINGS, so nothing was changed. Remove the marker and the line after it yourself."
        rm -f "$BKP"
      elif ! sed "${n},$((n + 1))d" "$BINDINGS" > "$NEW"; then
        warn "Could not prepare the edit, so nothing was changed."
      else
        pre_err="$(hyprctl configerrors 2>/dev/null || true)"
        if ! cat "$NEW" > "$BINDINGS"; then
          restore_bindings
        else
          reload_failed=0
          command -v hyprctl >/dev/null 2>&1 && { hyprctl reload >/dev/null 2>&1 || reload_failed=1; }
          post_err="$(hyprctl configerrors 2>/dev/null || true)"
          if ((reload_failed)) || { [[ -n "${post_err//[[:space:]]/}" ]] && [[ "$post_err" != "$pre_err" ]]; }; then
            restore_bindings
          else
            say "Removed this plugin's hotkey from $BINDINGS (backup: $BKP)"
          fi
        fi
      fi
      rm -f "$NEW"
    else
      warn "The marker comment in $BINDINGS is not followed by this plugin's binding."
      warn "Nothing was removed from that file. Check it yourself."
    fi
  fi
  if grep -qF -- "omarchy-shell shell toggle $ID" "$BINDINGS"; then
    warn "A hotkey line for this plugin is still in $BINDINGS (added by hand or edited). Delete it yourself."
  fi
fi

command -v omarchy >/dev/null 2>&1 && { omarchy restart shell >/dev/null 2>&1 || true; }
say "Active Window Keybindings removed."
