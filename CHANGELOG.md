# Changelog

## 1.0.2

- Docs: README rewritten to the marketplace layout (features, requirements, install, usage, update, remove, safety model, validation); `PUBLISH.md` updated with the marketplace's category and tag rules.
- Added `.gitignore`.

## 1.0.1

- Fix: arrow-key families no longer leave dangling words ("Swap window to the" -> "Swap window", "Move window to group on" -> "Move window to group"); top/bottom variants merge with left/right.
- Window section now lists focus, split and pin before swap/move/resize, with group and workspace binds last.

## 1.0.0

First release. Tested on Omarchy 4.5+ with Hyprland.

Renamed from the pre-release "Window Keys" (`io.github.nitfolio.window-keys`). `install.sh` migrates an existing install and hotkey automatically.

- Overlay plugin: transparent, click-through bar at the bottom of the active window.
- App shortcuts from `apps.json` (user file at `~/.config/omarchy/active-window-keybindings/apps.json` takes priority).
- Window actions read live from `hyprctl binds`; submap and release binds excluded.
- Number-row keycodes shown as digits; numbered and arrow binds merged; workspace binds listed last.
- Follows the active window and its monitor; colors from the active Omarchy theme.
- `install.sh` / `uninstall.sh` with hotkey conflict detection and `bindings.lua` backup.
