# Active Window Keybindings: install guide

Requires **Omarchy 4.5+** (Quattro shell). You also need `jq` and `hyprctl`, which are part of a stock Omarchy install.

Plugin ID: `io.github.nitfolio.active-window-keybindings`

You toggle the keybindings bar from a **keyboard icon in your bar**. A hotkey (suggested: **Super + Shift + K**) is optional and covered in section B.

---

## A. Install from GitHub (recommended)

```bash
omarchy plugin add https://github.com/nitfolio/active-window-keybindings.git --enable
```

That's all. A keyboard icon appears on the right of your bar. Focus any window and click the icon: a translucent bar appears at the bottom of that window. Click again to hide it.

`omarchy plugin add` does not run install hooks, so it never edits your Hyprland config. If you also want a hotkey, see section B.

---

## B. Optional: add a hotkey

Plugins cannot bind keys themselves, so a hotkey is one line in `~/.config/hypr/bindings.lua`:

```bash
# 1. Check the chord is free (no output means free)
omarchy menu keybindings --print | grep -E "^SUPER SHIFT \+ K +→"

# 2. Back up, add the line, reload
cp ~/.config/hypr/bindings.lua ~/.config/hypr/bindings.lua.bak
echo 'o.bind("SUPER + SHIFT + K", "Active window keybindings", "omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings")' >> ~/.config/hypr/bindings.lua
hyprctl reload
hyprctl configerrors          # should print nothing
```

If the chord is taken, use another one in the `o.bind(...)` line.

---

## C. Optional: install from a download with the installer

Use this if you have a zip or a clone and not the GitHub install above. It also offers to add the hotkey for you.

```bash
git clone https://github.com/nitfolio/active-window-keybindings.git
cd active-window-keybindings
./install.sh                      # or: ./install.sh --no-bind   (never touches bindings.lua)
```

(From a downloaded zip: `unzip` it, `cd` into the folder and run `./install.sh`.)

The installer is careful about your existing setup:

1. stages a copy in a temporary folder and runs `omarchy plugin validate` on it, **before anything installed is changed**
2. if a previous copy is installed, moves it to a hidden backup folder next to it (never deletes it, and moves it back if the new copy cannot be enabled)
3. runs `omarchy-shell shell rescanPlugins` and `omarchy plugin enable`
4. unless you pass `--no-bind`, adds the hotkey to `~/.config/hypr/bindings.lua`: makes and verifies a backup first (no backup, no edit), never adds it twice, skips a chord that is already used, appends only this plugin's own two lines, and **restores your previous file if Hyprland rejects the change**
5. restarts the Omarchy shell

If the plugin folder is a git checkout made by `omarchy plugin add`, the installer leaves it alone and tells you to use `omarchy plugin update` instead.

| Option | Effect |
| --- | --- |
| `--key "SUPER + ALT + L"` | use another chord (format: `MODS + KEY`) |
| `--no-bind` | never touch `bindings.lua` (read-only) |
| `--no-restart` | do not restart the shell |

---

## D. Optional: install by hand from a download

```bash
# 1. Put the plugin in place (adjust the path to where you unpacked it)
mkdir -p ~/.config/omarchy/plugins
cp -r ./active-window-keybindings ~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings
chmod +x ~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings/scripts/collect.sh

# 2. Validate, load, enable
omarchy plugin validate ~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings
omarchy-shell shell rescanPlugins
omarchy plugin enable io.github.nitfolio.active-window-keybindings

# 3. Restart the shell once
omarchy restart shell
```

Add a hotkey afterwards with section B if you want one.

---

## Verify

```bash
omarchy plugin list --json | jq '.[] | select(.id=="io.github.nitfolio.active-window-keybindings")'
```

You should see `"enabled": true` and `"kinds": ["overlay", "bar-widget"]`, and a keyboard icon in your bar.

You can also toggle it from a terminal, with or without a hotkey:

```bash
omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings
```

If you added the hotkey, `omarchy menu keybindings --print | grep -i "active window keybindings"` shows the line `SUPER SHIFT + K → Active window keybindings`.

---

## Use

- **Click the keyboard icon** in the bar (or press your hotkey, if you added one) with any window focused: the keybindings bar shows or hides.
- The bar follows the active window while visible. Positioning uses the active window's own monitor; it has only been tested on a single-monitor setup.
- It never takes keyboard focus and passes clicks through.
- **App section**: shortcuts for the focused app, from `apps.json`.
- **Window section**: your Hyprland binds that act on windows, read live from `hyprctl binds`. Workspace-only binds are listed last.

### Add or change app shortcuts

Create `~/.config/omarchy/active-window-keybindings/apps.json`. Entries there take priority over the bundled list. Reopen the bar to apply changes. No restart is needed.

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

`match` is a case-insensitive regex tested against the window class. Get a class with:

```bash
hyprctl activewindow -j | jq -r .class
```

### Settings

Optionally create `~/.config/omarchy/active-window-keybindings/config.json` (every key is optional; invalid values fall back to the defaults). It is applied the next time the bar opens:

```json
{ "maxPerSection": 12, "showApp": true, "showWindow": true, "workspaceBinds": true }
```

See the README for what each key does.

---

## Update

```bash
omarchy plugin update io.github.nitfolio.active-window-keybindings
omarchy restart shell
```

If you installed with `install.sh` from a download, unpack the new version and run `./install.sh` again. It replaces the installed copy and leaves the hotkey alone.

Changes to `scripts/`, `apps.json` and `config.json` apply the next time the bar opens. After changing `Overlay.qml` by hand, run `omarchy restart shell` (the shell keeps the loaded overlay).

---

## Uninstall

```bash
omarchy plugin remove io.github.nitfolio.active-window-keybindings
```

If you added a hotkey, delete its line from `~/.config/hypr/bindings.lua` and run `hyprctl reload`.

If you installed with `install.sh`, you can run its uninstaller instead:

```bash
~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings/uninstall.sh
```

It disables and removes the plugin. It removes the hotkey only if the exact two lines the installer added are still there (the marker comment and this plugin's own `o.bind(...)` line); anything else is left in place with a warning. It backs up `bindings.lua` first and restores it if Hyprland rejects the change. Nothing is deleted outright: a leftover plugin folder is moved to a hidden backup. Your `~/.config/omarchy/active-window-keybindings/apps.json` and `config.json` are kept.

---

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `omarchy: command not found` | You need Omarchy 4.5 or newer. |
| No keyboard icon in the bar right after install | Run `omarchy restart shell`. (The shell can miss the widget if it loads while the plugin folder is still being moved into place.) |
| `plugin '…' is not known; run: omarchy-shell shell rescanPlugins` | Run `omarchy-shell shell rescanPlugins`, then `omarchy plugin enable io.github.nitfolio.active-window-keybindings`. |
| `omarchy plugin list` doesn't show it | Run `omarchy-shell shell rescanPlugins`, then re-check. Confirm `"id"` in `manifest.json` is `io.github.nitfolio.active-window-keybindings`. |
| Icon is there but nothing appears when clicked | Run `omarchy restart shell`, then test `omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings`. |
| Still nothing | `qs log -p "$OMARCHY_PATH/shell" --tail 100` and look for errors mentioning `Overlay.qml` or `BarWidget.qml`. |
| Hotkey does nothing but the icon or the toggle command works | `hyprctl configerrors`, and check `omarchy menu keybindings --print \| grep -i "active window keybindings"`. Another app may own the chord. |
| "Super+Shift+K is already used" from the installer | `./install.sh --key "SUPER + SHIFT + J"` (or any free chord). |
| Window section is empty | `hyprctl binds -j \| head -60`. The plugin keeps window actions (close, float, fullscreen, move, resize, focus) and binds whose description mentions windows. |
| Unknown app shows only "No app shortcuts" | Add it to `apps.json` (see above). |
| Wrong colors | Colors come from `~/.local/state/omarchy/current/theme/colors.toml`. Switch theme once to regenerate it. |

---

## What it touches

Read-only `hyprctl` queries, plus reading `colors.toml`, `apps.json` and the optional `config.json`. It writes nothing, makes no network calls, and installs no packages. The bar icon's only action is `omarchy-shell shell toggle <this plugin's id>`. The only file the optional installer edits is `~/.config/hypr/bindings.lua`, with a verified, timestamped backup beside it. Review `scripts/collect.sh`, `Overlay.qml` and `BarWidget.qml` before installing; plugins run unsandboxed inside the Omarchy shell.
