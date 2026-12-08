# Active Window Keybindings: install guide

Requires **Omarchy 4.5+** (Quattro shell). You also need `jq` and `hyprctl`, which are part of a stock Omarchy install.

Plugin ID: `io.github.nitfolio.active-window-keybindings`
Default hotkey: **Super + Shift + K** (toggles the bar on and off)

---

## A. Fresh install with the installer (recommended)

```bash
git clone https://github.com/nitfolio/active-window-keybindings.git
cd active-window-keybindings
./install.sh
```

(From a downloaded zip instead: `unzip active-window-keybindings-1.0.2.zip && cd active-window-keybindings && ./install.sh`.)

The installer does everything in order:

1. copies the plugin to `~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings`
2. runs `omarchy plugin validate`
3. runs `omarchy plugin enable` and `omarchy-shell shell rescanPlugins`
4. adds the hotkey to `~/.config/hypr/bindings.lua` (backs the file up first, never adds it twice, skips it if the chord is already used) and reloads Hyprland
5. restarts the Omarchy shell

Options:

| Option | Effect |
| --- | --- |
| `--key "SUPER + ALT + L"` | use another chord (format: `MODS + KEY`) |
| `--no-bind` | do not touch `bindings.lua` |
| `--no-restart` | do not restart the shell |

Then focus any window and press **Super+Shift+K**. A translucent bar appears at the bottom of that window. Press the chord again to hide it.

---

## Upgrading from the earlier "Window Keys" test install

If you installed the pre-release `io.github.nitfolio.window-keys`, just run `./install.sh` from this package. It will:

- disable, remove and delete the old plugin,
- repoint your existing Super+Shift+K line in `bindings.lua` to the new plugin (backup saved first),
- install and enable Active Window Keybindings, then restart the shell.

Your app shortcuts file at `~/.config/omarchy/window-keys/apps.json` is still read (the new location is `~/.config/omarchy/active-window-keybindings/apps.json` and wins if both exist).

To remove the old plugin by hand instead:

```bash
omarchy plugin disable io.github.nitfolio.window-keys
omarchy plugin remove io.github.nitfolio.window-keys
rm -rf ~/.config/omarchy/plugins/io.github.nitfolio.window-keys
cp ~/.config/hypr/bindings.lua ~/.config/hypr/bindings.lua.bak
sed -i '/io.github.nitfolio.window-keys/d' ~/.config/hypr/bindings.lua
hyprctl reload && omarchy restart shell
```

---

## B. Fresh install by hand

```bash
# 1. Put the plugin in place
unzip active-window-keybindings-1.0.2.zip -d /tmp
mkdir -p ~/.config/omarchy/plugins
cp -r /tmp/active-window-keybindings ~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings
chmod +x ~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings/scripts/collect.sh

# 2. Validate, enable, load
omarchy plugin validate ~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings
omarchy plugin enable io.github.nitfolio.active-window-keybindings
omarchy-shell shell rescanPlugins

# 3. Check the chord is free (no output for "Active window keybindings" conflicts means free)
omarchy menu keybindings --print | grep -E "\+ K +→"

# 4. Add the hotkey
cp ~/.config/hypr/bindings.lua ~/.config/hypr/bindings.lua.bak
echo 'o.bind("SUPER + SHIFT + K", "Active window keybindings", "omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings")' >> ~/.config/hypr/bindings.lua
hyprctl reload
hyprctl configerrors          # should print nothing

# 5. Restart the shell once
omarchy restart shell
```

---

## C. Install from GitHub (after the repo is public)

```bash
omarchy plugin add https://github.com/nitfolio/active-window-keybindings.git --enable
```

`omarchy plugin add` does not run install hooks, so it does not add the hotkey. Do step 4 of section B yourself.

---

## Verify

```bash
omarchy plugin list --json | jq '.[] | select(.id=="io.github.nitfolio.active-window-keybindings")'
omarchy menu keybindings --print | grep -i "active window keybindings"
```

You should see `"enabled": true`, `"kinds": ["overlay"]`, and the line `SUPER SHIFT + K → Active window keybindings`.

You can also toggle it without the hotkey:

```bash
omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings
```

---

## Use

- **Super+Shift+K** over any window: show or hide the bar.
- The bar follows the active window while visible and lands on that window's monitor.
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

---

## Update

Unzip the new version and run `./install.sh` again. It replaces the installed copy and leaves the hotkey alone. If you installed from GitHub: `omarchy plugin update io.github.nitfolio.active-window-keybindings`.

After changing `Overlay.qml` by hand, run `omarchy restart shell` (the shell keeps the loaded overlay). Changes to `scripts/` and `apps.json` apply the next time the bar opens.

---

## Uninstall

```bash
~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings/uninstall.sh
```

This disables and removes the plugin and deletes the hotkey line the installer added. If you added the hotkey by hand, delete that line from `~/.config/hypr/bindings.lua` yourself. Your `~/.config/omarchy/active-window-keybindings/apps.json` is kept.

---

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `omarchy: command not found` | You need Omarchy 4.5 or newer. |
| `plugin '…' is not known; run: omarchy-shell shell rescanPlugins` | Run `omarchy-shell shell rescanPlugins`, then `omarchy plugin enable io.github.nitfolio.active-window-keybindings`, then re-run `./install.sh`. (Fixed in the installer: it now rescans first.) |
| `omarchy plugin list` doesn't show it | Run `omarchy-shell shell rescanPlugins`, then re-check. Confirm `"id"` in `manifest.json` is `io.github.nitfolio.active-window-keybindings`. |
| Listed but nothing appears on the hotkey | Run `omarchy restart shell`. Then test `omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings`. |
| Still nothing | `qs log -p "$OMARCHY_PATH/shell" --tail 100` and look for errors mentioning `Overlay.qml`. |
| Hotkey does nothing but the toggle command works | `hyprctl configerrors`, and check `omarchy menu keybindings --print \| grep -i "active window keybindings"`. Another app may own the chord. |
| "Super+Shift+K is already used" from the installer | `./install.sh --key "SUPER + SHIFT + J"` (or any free chord). |
| Window section is empty | `hyprctl binds -j \| head -60`. The plugin keeps window actions (close, float, fullscreen, move, resize, focus) and binds whose description mentions windows. |
| Unknown app shows only "No app shortcuts" | Add it to `apps.json` (see above). |
| Wrong colors | Colors come from `~/.local/state/omarchy/current/theme/colors.toml`. Switch theme once to regenerate it. |

---

## What it touches

Read-only `hyprctl` queries, plus reading `colors.toml` and `apps.json`. It writes nothing, makes no network calls, and installs no packages. The only file the installer edits is `~/.config/hypr/bindings.lua`, with a timestamped backup beside it. Review `scripts/collect.sh` and `Overlay.qml` before installing; plugins run unsandboxed inside the Omarchy shell.
