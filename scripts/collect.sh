#!/usr/bin/env bash
# Data collector for the Active Window Keybindings overlay.
# Read-only: it only runs `hyprctl` queries and reads JSON/TOML files
# (apps.json, optional config.json, the theme's colors.toml).
#
#   collect.sh window          -> active window geometry + monitor (JSON, {} if none)
#   collect.sh keys <class>    -> key sections for that window class (JSON)
#
# Needs: bash, jq, hyprctl (all present on a stock Omarchy install).

set -u

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$DIR")"
HYPRCTL="${HYPRCTL:-hyprctl}"   # override is for tests only

json_or() {  # json_or <fallback> : read stdin, echo it if valid JSON, else the fallback
  local in
  in="$(cat)"
  if jq -e . >/dev/null 2>&1 <<<"$in"; then printf '%s' "$in"; else printf '%s' "$1"; fi
}

case "${1:-}" in
  window)
    command -v "$HYPRCTL" >/dev/null 2>&1 || { echo '{}'; exit 0; }
    win="$("$HYPRCTL" activewindow -j 2>/dev/null | json_or '{}')"
    mons="$("$HYPRCTL" monitors -j 2>/dev/null | json_or '[]')"
    jq -n --argjson w "$win" --argjson m "$mons" '
      if ($w | type) != "object" or (($w.class // "") == "") then {}
      else
        ($m | if type == "array" then . else [] end
            | map(select(.id == $w.monitor)) | .[0] // {}) as $mon
        | {
            cls: $w.class,
            title: ($w.title // ""),
            x: ($w.at[0] // 0), y: ($w.at[1] // 0),
            w: ($w.size[0] // 0), h: ($w.size[1] // 0),
            floating: ($w.floating // false),
            fullscreen: ($w.fullscreen // 0),
            monitorName: ($mon.name // ""),
            mx: ($mon.x // 0), my: ($mon.y // 0)
          }
      end' 2>/dev/null || echo '{}'
    ;;

  keys)
    cls="${2:-}"

    binds='[]'
    if command -v "$HYPRCTL" >/dev/null 2>&1; then
      binds="$("$HYPRCTL" binds -j 2>/dev/null | json_or '[]')"
    fi

    # App shortcut lists: the user's file wins over the bundled one.
    cfg="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy"
    valid=()
    # New location first, then the pre-1.0 "window-keys" location, then the bundled list.
    for f in "$cfg/active-window-keybindings/apps.json" "$cfg/window-keys/apps.json" "$ROOT/apps.json"; do
      [[ -f "$f" ]] && jq -e . "$f" >/dev/null 2>&1 && valid+=("$f")
    done
    apps='[]'
    if ((${#valid[@]})); then
      apps="$(jq -s '[.[] | select(type == "object") | (.apps // [])] | add // []' "${valid[@]}" 2>/dev/null || echo '[]')"
    fi

    # Optional user settings (see README). Missing or invalid -> defaults.
    config='{}'
    ucfg="$cfg/active-window-keybindings/config.json"
    if [[ -f "$ucfg" ]] && jq -e 'type == "object"' "$ucfg" >/dev/null 2>&1; then
      config="$(jq -c . "$ucfg" 2>/dev/null || echo '{}')"
    fi

    # Theme colors from the active Omarchy theme (with safe fallbacks).
    theme="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/theme/colors.toml"
    tomlcolor() {
      sed -nE "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*[\"']?#?([0-9a-fA-F]{6}).*/\1/p" "$theme" 2>/dev/null | head -n1
    }
    bg="$(tomlcolor background)"
    fg="$(tomlcolor foreground)"
    ac="$(tomlcolor accent)"
    [[ -n "$ac" ]] || ac="$(tomlcolor color4)"
    colors="$(jq -n --arg b "${bg:-111111}" --arg f "${fg:-e6e6e6}" --arg a "${ac:-7aa2f7}" \
      '{background: ("#" + $b), foreground: ("#" + $f), accent: ("#" + $a)}')"

    jq -n --argjson binds "$binds" --argjson apps "$apps" --arg cls "$cls" \
          --argjson colors "$colors" --argjson config "$config" -f "$DIR/keys.jq" 2>/dev/null \
      || echo '{"sections":[],"hint":"Could not read keybindings.","hasApp":false}'
    ;;

  *)
    echo "usage: collect.sh window | keys <class>" >&2
    exit 2
    ;;
esac
