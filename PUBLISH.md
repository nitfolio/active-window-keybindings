# Publishing Active Window Keybindings to the Omarchy plugin marketplace

Not needed to use the plugin. This is for when you share it.

## 1. Put the plugin in a public GitHub repo

`manifest.json` must be at the **repository root**, so make the repo from inside the `active-window-keybindings` folder:

```bash
cd active-window-keybindings
git init -b main
git add .
git commit -m "Active Window Keybindings 1.0.0"
gh repo create nitfolio/active-window-keybindings --public --source=. --push
```

(Without `gh`: create an empty public repo `active-window-keybindings` on github.com/nitfolio, then
`git remote add origin https://github.com/nitfolio/active-window-keybindings.git && git push -u origin main`.)

## 2. Test a clean install from the repo

On a machine or user account without the plugin installed:

```bash
omarchy plugin add https://github.com/nitfolio/active-window-keybindings.git --enable
```

Then add the hotkey (see INSTALL.md section C) and confirm the bar appears. Also test disable, enable, `omarchy restart shell` and `omarchy plugin remove`.

## 3. Submit

Open the marketplace submission form and give it the repo URL, a category and one to three tags:

<https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=submit-plugin.yml>

Suggested tags: `keybindings`, `hyprland`, `productivity`. Pick the closest category the form offers.

The marketplace checks the manifest, README and license, runs an automated scan of the exact commit, and a maintainer approves the listing. Check your manifest first with the site's "Check plugin" tool: <https://plugins.omarchy.org/publish.html#check-plugin>

## 4. Releasing an update

1. Bump `version` in `manifest.json` and add an entry to `CHANGELOG.md`.
2. Run `tests/run`, `tests/install-test` and `omarchy plugin validate .`.
3. Commit and push.
4. Refresh the listing with the marketplace's "Verify or update" form: <https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=verify-plugin.yml>

## Before you submit: be upfront about

- It runs unsandboxed inside the shell (all plugins do).
- It runs `hyprctl` and `bash` / `jq` helpers (read-only).
- It needs a user-added hotkey line, because plugins cannot bind keys themselves.
