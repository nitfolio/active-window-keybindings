# Active Window Keybindings

A floating, transparent bar at the bottom of the active window that lists the keybindings relevant to it. Click the bar icon (or press an optional hotkey) to show it, and again to hide it.

![Active Window Keybindings over a terminal](preview.png)

## Features

- **App shortcuts**: shortcuts for the focused app (terminal, browser, editor, file manager, media player), matched by window class from an editable `apps.json`.
- **Window keybindings**: your own Hyprland binds that act on the focused window (close, float, fullscreen, split, focus, swap, move, group), read live from `hyprctl binds`, so it always reflects your config.
- **Tidy output**: number-row binds collapse to `Super+Shift+1…0`, arrow binds to `Super+←/→/↑/↓`, and workspace binds are listed last.
- **Stays out of the way**: click-through, never takes keyboard focus, and follows the active window (focus change, move, resize). Positioning uses the active window's own monitor, but it has only been tested on a single-monitor setup.
- **Configurable**: optionally limit how many shortcuts each section shows, or hide the app, window or workspace entries (see below).
- **Themed**: colors come from the active Omarchy theme.
- **Zero setup**: installing adds a keyboard icon to your bar; click it to toggle. A hotkey is optional.
- **Read-only**: no network access, no telemetry, nothing written to disk.

## Requirements

- Omarchy 4.5+ (Quattro shell) with Hyprland
- `bash`, `jq` and `hyprctl` (all present on a stock Omarchy install)
- `git`, only for installing from GitHub

## Install

```sh
omarchy plugin add https://github.com/nitfolio/active-window-keybindings.git --enable
```

That's it. A keyboard icon appears on the right of your bar; click it to show or hide the keybindings bar. (Move or remove the icon from *Setup > Plugins* in the Omarchy menu.)

### Optional: add a hotkey

Plugins cannot bind keys themselves, so a hotkey is a one-line addition to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + K", "Active window keybindings", "omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings")
```

Then reload:

```sh
hyprctl reload
hyprctl configerrors     # should print nothing
```

Check that the chord is free first. If it is taken, pick another one in the line above:

```sh
omarchy menu keybindings --print | grep "SUPER SHIFT + K"
```

### Optional: one-command installer

`install.sh` installs from a clone or a download instead of `omarchy plugin add`, and can also add the optional hotkey for you. It stages and validates a copy **before changing anything**, keeps any previous install as a hidden backup instead of deleting it, skips a chord that is already used, backs up `bindings.lua` before appending this plugin's own line, and restores it if Hyprland rejects the change:

```sh
git clone https://github.com/nitfolio/active-window-keybindings.git
cd active-window-keybindings
./install.sh                          # or: ./install.sh --key "SUPER + ALT + L"
```

Options: `--key "MODS + KEY"`, `--no-bind` (never touches `bindings.lua`), `--no-restart`.

More detail, a manual install and troubleshooting are in [INSTALL.md](INSTALL.md).

## Usage

Focus any window and click the keyboard icon in the bar (or press your hotkey, for example **Super+Shift+K**, if you added one). The bar appears at the bottom of that window. Click the icon or press the chord again to hide it. You can also toggle it from a terminal:

```sh
omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings
```

### Add shortcuts for your own apps

Create `~/.config/omarchy/active-window-keybindings/apps.json`. Entries there take priority over the bundled list, and changes apply the next time the bar opens:

```json
{
  "apps": [
    {
      "name": "Neovim",
      "match": "^(nvim|neovide)$",
      "shortcuts": [
        { "keys": "Space f f", "desc": "Find files" },
        { "keys": "Ctrl+W v",  "desc": "Split vertical" }
      ]
    }
  ]
}
```

`match` is a case-insensitive regex tested against the window class. Find a class with `hyprctl activewindow -j | jq -r .class`.

### Settings (optional)

Create `~/.config/omarchy/active-window-keybindings/config.json`. Every key is optional, a missing or invalid file just means the defaults, and changes apply the next time the bar opens:

```json
{
  "maxPerSection": 12,
  "showApp": true,
  "showWindow": true,
  "workspaceBinds": true
}
```

| Key | Default | What it does |
| --- | --- | --- |
| `maxPerSection` | `12` | Shortcuts shown per section before "+N more" (1 to 50). |
| `showApp` | `true` | `false` hides the per-app section (Terminal, Browser, ...). |
| `showWindow` | `true` | `false` hides the Window section. |
| `workspaceBinds` | `true` | `false` drops workspace binds from the Window section. |

## Update

```sh
omarchy plugin update io.github.nitfolio.active-window-keybindings
```

## Remove

```sh
omarchy plugin remove io.github.nitfolio.active-window-keybindings
```

If you added a hotkey, delete its line from `~/.config/hypr/bindings.lua` and reload (`hyprctl reload`). If you used `install.sh`, you can run `uninstall.sh` instead; it removes the plugin and only the exact hotkey lines the installer added, with a backup and automatic rollback. Your own `apps.json` and `config.json` are never deleted.

## Safety model

Plugins run unsandboxed inside the Omarchy shell, so review the code before enabling it. This one is small:

- `scripts/collect.sh` runs read-only `hyprctl activewindow`, `hyprctl monitors` and `hyprctl binds` queries and reads `apps.json`, the optional `config.json` and the theme's `colors.toml`. It uses `jq` to build the list.
- `Overlay.qml` draws the bar and runs only that script. `BarWidget.qml` is a bar icon whose only action is `omarchy-shell shell toggle <this plugin's id>`.
- No network access, no `sudo`, no downloads, no files written, and no changes to your configuration.
- `install.sh` is optional and is the only thing that edits a user file: `~/.config/hypr/bindings.lua`, with a timestamped, verified backup (no backup, no edit) and automatic rollback, only when you run it, never with `--no-bind`, and it appends only its own two lines. The file is edited in place, so a symlinked `bindings.lua` (dotfiles) stays a symlink. It does not delete existing installs; it moves them to a hidden backup. `uninstall.sh` removes only those exact lines.

## Credits

The idea and the testing are by Nitin Kulkarni. The code, documentation and installer were developed entirely with Claude (Anthropic).

## Local validation

```sh
omarchy plugin validate .
qmllint -I "$OMARCHY_PATH/shell" Overlay.qml BarWidget.qml
tests/run               # data-layer tests (bash + jq)
tests/install-test      # installer tests against fake omarchy/hyprctl
```

After editing `Overlay.qml`, run `omarchy restart shell`. Changes to `scripts/`, `apps.json` and `config.json` apply the next time the bar opens.

## License

MIT. See [LICENSE](LICENSE).
