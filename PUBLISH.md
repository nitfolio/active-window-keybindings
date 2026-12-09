# Publishing to the Omarchy plugin marketplace

Not needed to use the plugin. This is the checklist for listing it. Rules come from the marketplace's `SUBMISSION.md`.

## Before you submit

1. **Public repo with the plugin at the root.** `manifest.json`, `README.md` and `LICENSE` sit at the repository root, one plugin per repo, no symlinks. Submit the plain root URL: `https://github.com/nitfolio/active-window-keybindings` (no trailing slash, no `/tree/main`).
2. **README covers install, usage, dependencies and removal.** It does.
3. **Optional preview image.** A `preview.png` at the root is used for the listing card. To refresh it: open a terminal inside the repo folder, press Super+Shift+K, take a screenshot, save it as `preview.png`, commit and push.
4. **The ID must be globally unique** and outside `omarchy.*`: `io.github.nitfolio.active-window-keybindings`. Search the marketplace issues for `active-window-keybindings` before submitting. IDs from retired listings can't be reused.
5. **Validate locally:**
   ```sh
   omarchy plugin validate .
   qmllint -I "$OMARCHY_PATH/shell" Overlay.qml BarWidget.qml
   tests/run && tests/install-test
   ```
6. **Test a clean install from GitHub:** `omarchy plugin add https://github.com/nitfolio/active-window-keybindings.git --enable`, and confirm the keyboard icon appears in the bar and toggles the keybindings bar (no hotkey needed).

## Submit

Open <https://github.com/omacom/omarchy-plugin-marketplace/issues/new/choose> and pick the plugin submission form (or use `gh issue create --repo omacom/omarchy-plugin-marketplace`). Title it `[Plugin]: Active Window Keybindings`.

| Field | Value |
| --- | --- |
| Repository URL | `https://github.com/nitfolio/active-window-keybindings` |
| Category (one, case-sensitive) | `Productivity` (alternative: `Desktop`) |
| Tags (one to three, from the fixed list) | `hyprland`, `quickshell` |
| Suggest a missing tag | `keybindings` |
| Maintainer notes | see below |
| Submission checklist | tick all five boxes (see below) |

Categories the marketplace accepts: Appearance, Desktop, Developer Tools, Hardware, Kids, Productivity, System, Widgets, Other. Tags: ai, bar, education, finance, games, hyprland, kids, launcher, media, power-management, quickshell, security, system, vpn, workspaces. Only these are accepted, so `keybindings` goes in the "missing tag" box, not in Tags.

**Maintainer notes:**

> Overlay plus bar-widget plugin. The overlay shows a transparent, click-through bar at the bottom of the active window listing the keybindings relevant to it: app shortcuts from an editable apps.json, plus Hyprland window binds read live from `hyprctl binds`. Runs read-only `hyprctl` queries through a small bash/jq helper (scripts/collect.sh), reads the active theme's colors.toml, writes nothing and makes no network calls. The bar widget is a keyboard icon whose only action is `omarchy-shell shell toggle <plugin id>`, so the plugin needs no manual setup; a hotkey is optional (plugins can't bind keys, so the README shows the one `o.bind` line to add to bindings.lua). The optional install.sh adds it with a verified, timestamped backup and rollback, only when the user runs it. Optional user settings live in ~/.config/omarchy/active-window-keybindings/config.json (read-only, invalid values ignored). Dependencies: bash, jq, hyprctl. Tested on Omarchy 4.5+ with Hyprland on a single monitor.

**Checklist honesty notes:** the plugin never changes user configuration by itself. Only the optional `install.sh` edits `~/.config/hypr/bindings.lua`, with a backup, when the user runs it, and `omarchy plugin add` does not run it. Tick the boxes only if each statement is true for you, including ownership of the repo and the "validation is not a security review" acknowledgment.

## After you submit

- An automated check runs on the exact commit and comments on the issue (`passed`, `review-required` or `needs-fixes`). It statically flags download-to-shell, unpinned external git execution and passwordless sudoers patterns; this plugin has none.
- A maintainer reviews that commit and approves it before it is listed.
- If something needs fixing, push a new commit and **edit the existing issue**. Don't open a duplicate. Avoid unrelated pushes while the review is pending.

## Releasing an update later

1. Bump `version` in `manifest.json` and add an entry to `CHANGELOG.md`.
2. Run `omarchy plugin validate .`, `tests/run` and `tests/install-test`.
3. Commit, push and tag: `git tag vX.Y.Z && git push origin vX.Y.Z`.
4. Open the marketplace's **Plugin verification** form, choose "Verify and publish a newer upstream commit", and enter the plugin ID, the repo URL and the full 40-character commit SHA (`git rev-parse HEAD`). The current listing stays as it is until a maintainer approves the new commit.

For 1.1.0 specifically: the previous listing is marked "Manual setup", most likely because the hotkey needed a manual step (the marketplace does not say why). In the form's notes, say that 1.1.0 adds a bar icon so the plugin now works after `omarchy plugin add --enable` with no manual step, and ask the maintainers whether the manual-setup override can be removed for this commit.
