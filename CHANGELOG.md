# Changelog

## 1.1.1

Documentation-only release; no code changes since 1.1.0.

- Docs: INSTALL.md rewritten bar-icon-first (GitHub install first, hotkey and installer as optional sections, Update and Uninstall via `omarchy plugin update/remove`). README trimmed: the hotkey section is short, the installer is described in INSTALL.md only, and the Remove section no longer assumes a hotkey.

## 1.1.0

- New: a bar icon (`BarWidget.qml`, kind `bar-widget`) that toggles the keybindings bar. A fresh `omarchy plugin add --enable` now works with no further setup; the hotkey is optional.
- New: optional `~/.config/omarchy/active-window-keybindings/config.json` with `maxPerSection` (1 to 50), `showApp`, `showWindow` and `workspaceBinds`. Missing, invalid or out-of-range values fall back to the defaults.
- Docs: README and INSTALL.md describe the bar icon first and the hotkey as optional. The README now says multi-monitor positioning is untested, and has a Credits section (idea and testing by Nitin Kulkarni; code, docs and installer developed with Claude).
- Tests: 13 config checks and manifest consistency checks (kinds, entry-point files, `barWidget` block, toggle command matches the plugin id).

## 1.0.4

- Second security review round on `bindings.lua` handling:
  - `uninstall.sh` no longer uses `sed -i`, which replaced a symlinked `bindings.lua` (for example one managed by dotfiles) with a regular file. The file is now rewritten in place, so a symlink stays a symlink, and the rollback also writes through the path.
  - Both scripts now make and verify a backup before editing `bindings.lua`. If the backup cannot be made, or the file is not writable, nothing is changed and the user is told what to do by hand.
  - If the rollback itself fails, the scripts say where the backup is instead of claiming success.
  - Installer tests expanded from 51 to 67 checks (symlinked bindings, backup failure, read-only file, rollback paths).

## 1.0.3

- Security review fixes for the optional installer and uninstaller:
  - `install.sh` now stages and validates the new copy before changing anything installed, moves an existing install to a hidden backup instead of deleting it, restores it if enabling fails, and refuses to replace a git checkout made by `omarchy plugin add`.
  - Removed the migration for the pre-release `window-keys` ID. The installer no longer deletes other plugin folders or rewrites other bindings.
  - `--no-bind` now never touches `bindings.lua` or reloads Hyprland.
  - When adding the hotkey, only this plugin's own marker and line are appended; if Hyprland rejects the change, the previous `bindings.lua` is restored.
  - `uninstall.sh` removes the marker and the line after it only when that line is this plugin's own binding, restores `bindings.lua` if Hyprland rejects the change, and moves a leftover plugin folder aside instead of deleting it.
  - Installer tests expanded from 31 to 51 checks.

- Fix: keys bound by keycode (for example Super+Shift+`) now show their key name instead of `code:49`; letters, punctuation and the number row are mapped (US layout).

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
