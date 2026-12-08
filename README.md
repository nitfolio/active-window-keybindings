# Active Window Keybindings

A floating, transparent, click-through bar at the bottom of the **active window** that lists the keybindings relevant to it. Press the hotkey again to hide it.

![Active Window Keybindings over a terminal](preview.png)

It shows two sections:

- **App**: shortcuts for the focused app (terminal, browser, editor, …), matched by window class from an editable `apps.json`.
- **Window**: your Hyprland binds that act on the focused window (close, float, fullscreen, split, focus, move, resize, …), read live from `hyprctl binds` so it always reflects your own config. Numbered and arrow binds are merged (`Super+Shift+1…0`, `Super+←/→/↑/↓`) and workspace binds are listed last.

Requires Omarchy 4.5+ (Quattro shell), `jq` and `hyprctl` (both stock).

## Quick install

```sh
unzip active-window-keybindings-1.0.1.zip && cd active-window-keybindings
./install.sh
```

Then press **Super+Shift+K** over any window. See **[INSTALL.md](INSTALL.md)** for manual and GitHub installs, options, updating, uninstalling and troubleshooting.

From GitHub:

```sh
omarchy plugin add https://github.com/nitfolio/active-window-keybindings.git --enable
```

`omarchy plugin add` does not run install hooks, so also add the hotkey to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + K", "Active window keybindings", "omarchy-shell shell toggle io.github.nitfolio.active-window-keybindings")
```

Then `hyprctl reload`. If another binding already uses the chord (check with `omarchy menu keybindings --print | grep "SUPER SHIFT + K"`), pick a different one.

## Add shortcuts for your apps

Create `~/.config/omarchy/active-window-keybindings/apps.json`; entries there take priority over the bundled list.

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

`match` is a case-insensitive regex tested against the window class (`hyprctl activewindow -j | jq -r .class`).

## Behavior

- Click-through, never takes keyboard focus.
- Follows the active window (focus change, move, resize) and appears on that window's monitor.
- Colors come from the active Omarchy theme (`colors.toml`).
- Shows up to 12 items per section, with a "+N more" note.

## Security

Runs unsandboxed inside the Omarchy shell. It only runs read-only `hyprctl` queries and reads `colors.toml` and `apps.json`. It writes nothing and makes no network calls. See `scripts/collect.sh`. `install.sh` edits only `~/.config/hypr/bindings.lua`, with a backup.

## Develop

```sh
tests/run                      # data-layer tests (needs bash + jq)
tests/install-test             # installer tests against fake omarchy/hyprctl
omarchy plugin validate .
qmllint -I "$OMARCHY_PATH/shell" Overlay.qml
```

After editing `Overlay.qml`, run `omarchy restart shell`.

## Remove

```sh
~/.config/omarchy/plugins/io.github.nitfolio.active-window-keybindings/uninstall.sh
```

or `omarchy plugin remove io.github.nitfolio.active-window-keybindings` and delete the hotkey line from `bindings.lua`.

## License

MIT. © 2026 Nitin Kulkarni
