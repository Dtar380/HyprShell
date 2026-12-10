# HyprShell Roadmap to 1.0.0

This roadmap breaks the path to **1.0.0** into vertical slices: each release ends with something you can install and use, not a pile of unconnected parts. Design details live in [ARCHITECTURE.md](ARCHITECTURE.md).

Sizes are relative effort, not dates: **S** a few evenings, **M** a couple of weeks of part-time work, **L** a month or more.

**Already released:** the base installer (steps 01–09 and `finalize`, tags `0.1.0` and `0.1.1`). This roadmap starts from there.

## Overview

| Version | Theme | Size | Headline |
| :------ | :---- | :--- | :------- |
| 0.2.0 | Theme engine + authoring | L | `colors.json` themes, renderer, `hyprshell` CLI, schemas, validation tools |
| 0.3.0 | Terminal stack | M | Alacritty, Zsh, Oh My Posh, fastfetch: templates + dotfiles |
| 0.4.0 | Desktop complete | L | Keyboard, greeter, full Hyprland (Lua) config, Quickshell |
| 0.5.0 | Marketplace | L | `HyprShell-Registry`, `hyprshell market`, registry schemas and CI |
| 0.6.0 | Full theme coverage | M | Yazi, btop, hyprlock, GTK/Qt templates |
| 0.7.0 | Hardening and docs | M | `hyprshell doctor`, upgrades, restore, complete docs |
| 1.0.0 | Stable | S | Release candidate verified on real hardware |

```text
0.2.0 ─────────► 0.3.0 ─► 0.4.0 ─► 0.5.0 ─► 0.6.0 ─► 0.7.0 ─► 1.0.0
theme engine      terminal  desktop  market   coverage  harden   stable
+ schemas/tools   stack
```

**Why this order.** Themes are data (`colors.json`), so the engine, the palette schema and the validation tools belong together: a theme author needs all of them from day one. Every later app (terminal, desktop, coverage) is then just *a template plus a dotfile* on top of the same engine. The marketplace comes after the desktop because it needs the Quickshell UI, and its own schemas are written only when something consumes them.

---

## 0.2.0 — Theme engine and authoring

**Goal:** a theme is `colors.json` + `manifest.json`; you can create one with a tool, validate it, install HyprShell on a VM and switch themes live, with Hyprland recoloring from rendered templates.

This is the largest foundation release. Work in this order, one commit (or small group) per item:

1. **Lua loading test** (no commit). On a VM with Hyprland ≥ 0.55, confirm that `pcall(require, <absolute path>)` works through a repointed symlink and that `hyprctl reload` re-runs the module. Pick the fallback (clear `package.loaded`, `dofile`, or a stable symlink in `~/.config/hypr/`) before building on it.
2. **Palette design.** Write `defaults/themes/nord/colors.json` and `manifest.json` with the role set from ARCHITECTURE §5 (core, status, ANSI required; extended optional with fallbacks).
3. **Renderer.** `src/bin/hyprshell-render` (bash + `jq`): placeholders `{{role}}`, filters `nohash`, `rgb`, `rgba:<alpha>`, strict failure on unknown roles/filters, fallbacks for optional roles. First template: `src/templates/hyprland/hypr.lua.tpl`. Add `ci/test-render.sh` and golden output in `ci/fixtures/golden/`.
4. **CLI.** `hyprshell` dispatcher and `hyprshell-theme` (`apply`, `list`, `current`) implementing the apply pipeline: validate → render to a fresh `.generated/<stamp>/` → atomic symlink swaps → atomic `active.json` → reload hooks → prune. Skip reload hooks with a warning when the app is not running.
5. **Minimal Hyprland dotfile.** `src/dotfiles/hypr/hyprland.lua` loads `state/generated/hypr` with `pcall(require, ...)`.
6. **`sync_dir` to `src/lib/fs.sh`, `rice_state` installer step, and the `bin/` move.** First move `_sync_dir` out of `09-dotfiles.sh` into `src/lib/fs.sh` as `sync_dir` (adding a `--no-backup` option; load it in `install` after `log.sh`). Then insert `rice_state` before `finalize` in `STEPS`, then `git mv 10-finalize.sh 11-finalize.sh`. In `09-dotfiles.sh`, remove the `src/bin` deployment (the `_sync_dir "bin"` call, the `bin_src` variable and the `chmod +x` pass), so that module handles user config only. `10-rice-state.sh` then, using `sync_dir`: deploys `src/bin/*` to `~/.local/bin/` (always overwrite, `--chmod=F755`, no `--delete`), creates `~/.local/share/hyprshell/`, deploys `src/templates/` to `templates/` (always overwrite), seeds `defaults/` into `library/` (never overwrite existing items), renders the initial theme, and creates the symlinks and `active.json` only if missing.
7. **Wallpaper and cursor.** `hyprshell-wall` and `hyprshell-cursor`; `defaults/wallpapers/nord-peaks.png` (own or CC0 image) and `defaults/cursors/bibata-modern-ice/` (decide: vendor with its GPL-3.0 license file, or install from a package and reference it).
8. **Schemas** (`schemas/`, Draft 2020-12), written from the real files: `colors.schema.json`, `theme-manifest.schema.json`, `active-state.schema.json`.
9. **Tools** (`tools/`): `validate-registry.py` first (run it on Nord), then `new-theme.py` (scaffolds a folder that already validates).
10. **CI.** Add `ci/fixtures/themes/nord-alt/`; extend `arch-test.sh` to apply both themes and assert `current_theme`, `generated` and `active.json`; add `validate-tools.yml`; confirm `--resume` still works with the new step.
11. **Docs and release.** `configuration.rst`, `authoring-themes.rst`, `writing-templates.rst`, CHANGELOG, bump `SCRIPT_VERSION`, tag.
12. **Carry-over from 0.1.x** (not done yet): `release.yml` (on tag push, build `<tag>-install.zip` and publish a GitHub Release from the CHANGELOG, since the README already links to that zip) and `docs/source/getting-started.rst`.

**Key decisions to lock in this release**
- The **required role set is frozen** once `colors.schema.json` ships. Later roles are optional with renderer fallbacks, so old themes (including marketplace ones) keep working.
- Runtime needs only bash and `jq`. Python lives in `tools/` and is never deployed.
- A failed render must leave the active theme untouched.
- Hyprland ≥ 0.55 is required (Lua config); add the version check to `finalize`.

**If it grows too large**, ship the engine as `0.2.0` (items 1–7, 10) and the schemas and tools as `0.2.1` (items 8–9), rather than renumbering later releases.

**Exit criteria**
- Fresh install, then `hyprshell theme apply` switches between Nord and the `nord-alt` fixture and Hyprland recolors without a restart.
- A theme with a missing required role is rejected at render time and the previous theme stays active.
- `new-theme.py` → edit `colors.json` → `validate-registry.py` → install → apply works end to end.
- CI renders match the golden files.

---

## 0.3.0 — Terminal stack

**Goal:** the terminal is the product's face, so Alacritty, Zsh, Oh My Posh and fastfetch ship together and all follow the theme.

**Deliverables**
- Templates: `alacritty.toml.tpl`, `oh-my-posh.toml.tpl`, `fastfetch.jsonc.tpl` (with golden files).
- `src/dotfiles/alacritty/` (font, padding, keybinds; colors via `general.import` of `state/generated/alacritty.toml`).
- `src/dotfiles/zsh/` as the `ZDOTDIR` target: `.zshenv`/`.zshrc`, history, completion, plugins, Oh My Posh init pointing at the generated file, fastfetch on interactive shell start.
- `src/dotfiles/fastfetch/`.
- Packages: `alacritty`, `fastfetch`, `oh-my-posh-bin` (AUR).
- Reload hooks in the apply pipeline for anything that does not pick changes up on its own.
- `docs/source/terminal-stack.rst`.

**To verify early:** that Alacritty live-reloads when its import is behind a symlink that gets repointed. If not, touch the main config in the reload hook.

**Exit criteria**
- A fresh install lands in Alacritty → Zsh → Oh My Posh → fastfetch with Nord colors.
- `hyprshell theme apply <other>` recolors a running Alacritty and the next prompt and fastfetch run, with no restart.
- Interactive shell start stays fast (target: under 150 ms to first prompt, excluding fastfetch).

---

## 0.4.0 — Desktop complete

**Goal:** a complete, bootable, usable desktop from a clean machine.

This is a large release. If it grows, ship **0.4.0** (installer + Hyprland) and **0.4.1** (Quickshell) rather than renumbering later releases.

**Installer**
- `keyboard` step (`11-keyboard.sh`): XKB layout and console keymap, with layout prompt or flag.
- `greeter` step (`12-greeter.sh`): `greetd` + `tuigreet`, session entry. Test only in a VM with a snapshot. `finalize` becomes `13-finalize.sh` (`git mv` from `11-finalize.sh`).
- Finalize adds post-install verification: services enabled, default shell, theme state valid, Hyprland ≥ 0.55.

**Hyprland**
- Full config as modular Lua: `hyprland.lua` requiring `env`, `monitors`, `input`, `binds`, `rules`, `animations`, `autostart`.
- hyprlock and hypridle configs (still hyprlang `.conf`).
- `hyprshell` keybinds for theme, wallpaper and terminal.

**Quickshell**
- Bar, launcher, notifications, and a local picker for themes, wallpapers and cursors that **only reads local state and calls `hyprshell`** (no marketplace yet).
- Colors read straight from `state/current_theme/colors.json` in QML; `active.json` triggers the hot reload.

**Exit criteria**
- Reboot → greeter → Hyprland session with bar and launcher.
- Switching theme from the Quickshell picker and from the CLI give identical results.

---

## 0.5.0 — Marketplace

**Goal:** discover, install and apply a community theme from Quickshell or the CLI.

Build the pipeline with minimal content first, then widen.

**`HyprShell-Registry`**
1. Pin the `HyprShell` tag its CI validates against.
2. Write `item-manifest.schema.json` and `registry-index.schema.json` in `HyprShell`.
3. Add **one or two** items (for example `catppuccin-mocha`; Nord stays in `defaults/`).
4. `package-item.sh`, `build-index.py`, `verify-index.py`; extend `validate-registry.py` to cover items and the index.
5. Cut a first GitHub Release with a real `.tar.zst`.
6. `validate.yml`, `build-release.yml`, `CONTRIBUTING.md`.

**`HyprShell`**
- `hyprshell-market`: `sync`, `search`, `install`, `remove`.
- `install` verifies sha256 before extraction; extraction rejects absolute paths and `..`; `library/` is untouched on any failure.
- Quickshell marketplace pane: previews, Install / Update / Apply states, Refresh.
- `docs/source/cli-reference.rst`.

**Exit criteria**
- Full loop works: sync → install → checksum verified → apply, from both CLI and Quickshell.
- A tampered archive is rejected and nothing is extracted.
- Only after this loop works, bulk-add themes, cursors and wallpapers.

---

## 0.6.0 — Full theme coverage

**Goal:** a theme change recolors the whole desktop, not just the main apps. Because themes are only `colors.json`, **every existing theme and registry item gains the new apps automatically**; nothing in the registry needs regenerating.

- Templates and dotfiles for Yazi, btop, hyprlock (`.conf`), GTK (`gtk.css`) and Qt (qt6ct colors), plus `ueberzugpp` preview integration for Yazi.
- Any remaining applications in `src/packages/apps.txt` get a dotfile and a template.
- Any new color roles needed are added as **optional** with renderer fallbacks (never as required).
- **Decide:** an optional per-theme `overrides/<app>.<ext>` escape hatch that replaces a template's output for that app. Ship it only if real themes need it; it must be covered by schema, validation and docs if so.

**Exit criteria**
- A single `hyprshell theme apply` recolors every installed themed application, verified with a checklist in the docs.
- Every theme currently in the registry renders cleanly against all new templates.

---

## 0.7.0 — Hardening and docs

**Goal:** make it safe to live with and upgrade.

- `hyprshell doctor`: checks services, symlinks, templates, state schema, missing library entries, broken themes; prints fixes.
- Upgrade path: re-running `install` on an existing system updates `templates/` and re-renders the active theme, preserves user edits and `library/` contents, and migrates `active.json` by `schema_version`.
- Backup restore command for `~/.dotfiles_backup/`.
- Security review of `hyprshell-market`, the renderer, and the registry CI; `SECURITY.md` updated.
- `docs.yml` building Sphinx with warnings as errors; every page in `docs/source/` complete and screenshot-backed.
- Issue and PR templates updated for the final feature set.
- Test on real hardware: AMD, Intel, NVIDIA, and a VM.

**Exit criteria**
- Upgrading from the previous release on a lived-in system loses no user changes.
- `doctor` reports clean on a fresh install and catches deliberately broken state.

---

## 1.0.0 — Stable

**Goal:** declare the interface stable.

**Release checklist**
- [ ] No open critical or high-severity bugs; a full week with no new ones after the final release candidate.
- [ ] Fresh installs verified on at least three real machines and one VM.
- [ ] CI green on `main`; weekly cron has passed repeatedly.
- [ ] Docs complete and published on Read the Docs.
- [ ] Registry has a healthy starter catalog (suggested: 5+ themes, 3+ cursor packs, 10+ wallpapers), all checksum-verified.
- [ ] README roadmap replaced with a "what's next" section.
- [ ] Stability promise written down: CLI commands, the `colors.json` required roles, the template placeholder and filter syntax, and the `active.json` schema will not break without a major version bump.
- [ ] Release notes and CHANGELOG written, tag `1.0.0`, **not** marked pre-release.

---

## After 1.0.0 (not committed)

- Multi-distro support (Arch derivatives first, then Debian/Ubuntu, Fedora, Gentoo) through `src/packages/<distro>/` and `src/modules/distro/<distro>.sh`, leaving `dotfiles/`, `templates/` and `bin/` untouched.
- Light/dark variants within one theme.
- Theme import from other ecosystems.
- Registry web gallery.

## Release rules (every version)

1. `test-install.yml` is green.
2. `SCRIPT_VERSION` equals the tag; tags have no `v` prefix.
3. CHANGELOG entry with Added / Modified / Fixed.
4. Docs updated in the same release as the feature they describe.
5. Template changes update their golden files in the same commit.
6. All `0.x` releases are pre-releases.

## Suggested README table

```markdown
| VERSION | INCLUDES                                                               |
|---------|------------------------------------------------------------------------|
| 0.2.0   | Theme engine: `colors.json` themes, renderer, `hyprshell` CLI, schemas |
| 0.3.0   | Terminal stack: Alacritty, Zsh, Oh My Posh, fastfetch (all themed)     |
| 0.4.0   | Desktop complete: keyboard, greeter, Hyprland (Lua), Quickshell        |
| 0.5.0   | Marketplace: `HyprShell-Registry`, `hyprshell market`                  |
| 0.6.0   | Full theme coverage: Yazi, btop, hyprlock, GTK/Qt                      |
| 0.7.0   | Hardening: `hyprshell doctor`, upgrades, complete docs                 |
| 1.0.0   | Stable release                                                         |
```
