# HyprShell Roadmap to 1.0.0

This roadmap breaks the path to **1.0.0** into vertical slices: each release ends with something you can install and use, not just a pile of unconnected parts. Design details live in [ARCHITECTURE.md](ARCHITECTURE.md).

Sizes are relative effort, not dates: **S** a few evenings, **M** a couple of weeks of part-time work, **L** a month or more.

## Overview

| Version | Theme               | Size | Headline                                                        |
| :------ | :------------------ | :--- | :-------------------------------------------------------------- |
| 0.1.0   | Base installer      | S    | Steps 01–09 are stable, tested in CI, and released as a zip     |
| 0.2.0   | Theme engine        | M    | `hyprshell` CLI, rice state, Nord, switch themes live           |
| 0.3.0   | Terminal stack      | M    | Alacritty + Zsh + Oh My Posh + fastfetch, all themed            |
| 0.4.0   | Desktop complete    | L    | Keyboard, greeter, full Hyprland config, Quickshell shell       |
| 0.5.0   | Schemas and tools   | M    | JSON Schemas, `validate-registry`, `build-palette`, `new-theme` |
| 0.6.0   | Marketplace         | L    | `HyprShell-Registry`, `hyprshell market`, registry CI           |
| 0.7.0   | Full theme coverage | M    | Yazi, btop, hyprlock, GTK/Qt, remaining apps                    |
| 0.8.0   | Hardening and docs  | M    | `hyprshell doctor`, upgrades, restore, complete docs            |
| 1.0.0   | Stable              | S    | Release candidate verified on real hardware                     |

```text
0.1.0 ─► 0.2.0 ─► 0.3.0 ─► 0.4.0 ─► 0.5.0 ─► 0.6.0 ─► 0.7.0 ─► 0.8.0 ─► 1.0.0
 base    theme    terminal  desktop  schemas  market   coverage  harden   stable
         engine   stack              + tools
```

Why this order: the terminal stack and the desktop need the theme engine to exist first; the schemas should describe files that really exist (so they come after at least one hand-built theme and the CLI); and the marketplace needs both schemas and the CLI.

---

## 0.1.0 — Base installer

**Goal:** what already exists (steps 01–09 and `finalize`) is correct, reproducible and shippable.

**Must fix**

- [x] `05-zsh.sh`: `log_ingo` → `log_info` (currently aborts the installer at the Zsh step) and the "ZDOTDIT" typo.
- [x] `src/lib/globals.sh`: `SCRIPT_VERSION` matches the tag.
- [x] `install`: reboot prompt either runs `sudo reboot` or stops claiming to reboot.
- [x] `10-finalize.sh`: quiet `command -v` output and make cache cleaning non-fatal.
- [x] README: fix the feature-request and known-issues links (they point at other repositories) and remove the unnecessary `sudo chmod +x`.

**Must add**

- [x] `release.yml`: on tag push, build `<tag>-install.zip` and publish a GitHub Release from the CHANGELOG (the README already tells users to download that zip).
- [x] CHANGELOG entries for `0.0.4` and `0.1.0`.
- [ ] `docs/source/getting-started.rst`.
- [x] `shellcheck` clean on `install`, `src/lib/`, `src/modules/`, `ci/`; add it to the lint job.

**Exit criteria**

- `test-install.yml` is green, including `--check`, `--run` and `--resume`.
- A manual install on a fresh Arch VM using only the README steps succeeds.
- Tagged `0.1.0` and marked as a pre-release.

---

## 0.2.0 — Theme engine

**Goal:** install on a VM, then switch between two themes and watch Hyprland change.

**Deliverables**

- `defaults/themes/nord/` with a hand-written `manifest.json`, `colors.json` and `hypr.lua` (Hyprland only, colors via `hl.config`).
- `src/dotfiles/hypr/hyprland.lua`: minimal config that loads `state/current_theme/hypr` with `pcall(require, ...)`.
- `src/bin/`: `hyprshell` (dispatcher), `hyprshell-theme`, `hyprshell-wall`, `hyprshell-cursor`.
- New step `rice_state` (`10-rice-state.sh`): creates `~/.local/share/hyprshell/`, seeds `library/` from `defaults/`, creates the initial symlinks and `active.json`.
- Insert `rice_state` before `finalize` in `STEPS`, then `git mv 10-finalize.sh 11-finalize.sh`.
- `defaults/cursors/bibata-modern-ice/` and `defaults/wallpapers/nord-peaks.png`.
- `active.json` with `schema_version`, written atomically; symlink swaps via temp link + `mv -T`.
- `docs/source/configuration.rst`.

**Key decisions**

- Tools must tolerate no running Hyprland (CI is headless): skip `hyprctl` calls with a warning instead of failing.
- Keep the schema draft fixed at 2020-12 from here on.
- Hyprland >= 0.55 is required (Lua config). Verify early that `hyprctl reload` re-runs the theme module through the symlink and that `require` with an absolute path works; if not, fall back to `dofile` or a stable symlink inside `~/.config/hypr/`.

**Exit criteria**

- CI installs, then runs `hyprshell theme apply` for Nord and a throwaway second theme (kept in `ci/fixtures/`, not shipped) and asserts `current_theme` and `active.json` change.
- Resume after a mid-install failure still works with the new step.

---

## 0.3.0 — Terminal stack

**Goal:** the terminal is the product's face, so Alacritty, Zsh, Oh My Posh and fastfetch ship together and all follow the theme.

**Deliverables**

- `src/dotfiles/alacritty/` (font, padding, keybinds; colors via `general.import` of `state/current_theme/alacritty.toml`).
- `src/dotfiles/zsh/` as the `ZDOTDIR` target: `.zshenv`/`.zshrc`, history, completion, plugin loading, Oh My Posh init pointing at the theme file, fastfetch on interactive shell start.
- `src/dotfiles/fastfetch/` and themed `fastfetch.jsonc`.
- Nord gains `alacritty.toml`, `oh-my-posh.toml`, `fastfetch.jsonc`.
- Packages: `alacritty`, `fastfetch`, `oh-my-posh-bin` (AUR) in the right lists.
- `docs/source/terminal-stack.rst`.

**To verify early:** that Alacritty live-reloads when its import is a symlink. If not, `hyprshell-theme` touches the real config file or signals Alacritty.

**Exit criteria**

- Fresh install lands in Alacritty → Zsh → Oh My Posh → fastfetch with Nord colors.
- `hyprshell theme apply <other>` recolors a running Alacritty and the next prompt and fastfetch run, with no restart.
- Interactive shell start stays fast (target under 150 ms to first prompt, excluding fastfetch).

---

## 0.4.0 — Desktop complete

**Goal:** a complete, bootable, usable desktop from a clean machine.

This is the largest release. If it grows, ship **0.4.0** (installer + Hyprland) and **0.4.1** (Quickshell) rather than renumbering later releases.

**Installer**

- `keyboard` step (`11-keyboard.sh`): XKB layout and console keymap, with layout prompt or flag.
- `greeter` step (`12-greeter.sh`): `greetd` + `tuigreet`, session entry; test only in a VM with a snapshot. `finalize` becomes `13-finalize.sh` (`git mv` from `11-finalize.sh`).
- Finalize adds post-install verification: services enabled, default shell, theme state valid.

**Hyprland**

- Full config as modular Lua (`hyprland.lua` requiring `env`, `monitors`, `input`, `binds`, `rules`, `animations`, `autostart`), plus hyprlang `.conf` files for hyprlock and hypridle, which still use hyprlang.
- `hyprshell` keybinds for theme, wallpaper and terminal.

**Quickshell**

- Bar, launcher, notifications, and a local picker for themes, wallpapers and cursors that **only reads local state and calls `hyprshell`** (no marketplace yet).
- Colors from `quickshell.json`, hot-reloaded via `FileView` watching `active.json`.

**Exit criteria**

- Reboot → greeter → Hyprland session with bar and launcher.
- Switching theme from the Quickshell picker and from the CLI give identical results.

---

## 0.5.0 — JSON Schemas and authoring tools

**Goal:** contributors can create and validate a theme without reading the source.

**Schemas** (`schemas/`, Draft 2020-12), written against real files:

1. `colors.schema.json`
2. `theme-manifest.schema.json`
3. `active-state.schema.json` (describes what the CLI already writes)
4. `item-manifest.schema.json`
5. `registry-index.schema.json`

**Tools** (`tools/`)

1. `validate-registry.py` first, run against Nord immediately.
2. `build-palette.py`: regenerate Nord's app files from `colors.json` and diff against the hand-written ones; matching output means the generator is correct.
3. `new-theme.py`: scaffolds a folder that already passes validation.

**Also**

- `validate-tools.yml` workflow.
- `docs/source/authoring-themes.rst`.
- Schema versioning policy documented (additive changes keep the version, breaking changes bump it).

**Exit criteria**

- `new-theme.py` → `build-palette.py` → `validate-registry.py` produces a working theme end to end.
- CI fails on a deliberately broken `colors.json`.

---

## 0.6.0 — Marketplace

**Goal:** discover, install and apply a community theme from Quickshell or the CLI.

Build the pipeline with minimal content first, then widen.

**`HyprShell-Registry`**

1. Pin the `HyprShell` tag its CI validates against.
2. Add **one or two** items (for example `catppuccin-mocha`; Nord stays in `defaults/`).
3. `package-item.sh`, `build-index.py`, `verify-index.py`.
4. Cut a first GitHub Release with a real `.tar.zst`.
5. `validate.yml` and `build-release.yml`, `CONTRIBUTING.md`.

**`HyprShell`**

- `hyprshell-market`: `sync`, `search`, `install`, `remove`.
- `install` verifies sha256 before extraction; extraction rejects absolute paths and `..`; `library/` is untouched on any failure.
- Quickshell marketplace pane: previews from `previews/`, Install / Update / Apply states, Refresh.
- `docs/source/cli-reference.rst`.

**Exit criteria**

- Full loop works: sync → install → checksum verified → apply, from both CLI and Quickshell.
- A tampered archive is rejected and nothing is extracted.
- Only after this loop works, bulk-add more themes, cursors and wallpapers.

---

## 0.7.0 — Full theme coverage

**Goal:** a theme change recolors the whole desktop, not just the main apps.

- Yazi and btop theme files (and their `defaults` copies), plus `ueberzugpp` preview integration for Yazi.
- hyprlock, GTK and Qt color/cursor/icon integration.
- Any remaining applications in `src/packages/apps.txt` get a dotfile and a theme hook.
- Extend `build-palette.py` and the schemas for the new targets.
- Registry sweep: existing items regenerated so they carry the new files.

**Exit criteria**

- A single `hyprshell theme apply` recolors every installed themed application, verified with a checklist in the docs.

---

## 0.8.0 — Hardening and docs

**Goal:** make it safe to live with and upgrade.

- `hyprshell doctor`: checks services, symlinks, state schema, missing library entries, broken themes; prints fixes.
- Upgrade path: re-running `install` on an existing system preserves user edits (backup then merge/skip rules documented), and `active.json` migrations keyed on `schema_version`.
- Backup restore command for `~/.dotfiles_backup/`.
- Security review of `hyprshell-market` and the registry CI; `SECURITY.md` updated.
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
- [ ] Stability promise written down: CLI commands, `active.json` schema and theme layout will not break without a major version bump.
- [ ] Release notes and CHANGELOG written, tag `1.0.0`, **not** marked pre-release.

---

## After 1.0.0 (not committed)

- Multi-distro support (Arch derivatives first, then Debian/Ubuntu, Fedora, Gentoo) through `src/packages/<distro>/` and `src/modules/distro/<distro>.sh`, leaving `dotfiles/` and `bin/` untouched.
- Theme import from other ecosystems.
- Registry web gallery.
- Per-theme live previews in the Quickshell marketplace.

## Release rules (every version)

1. `test-install.yml` is green.
2. `SCRIPT_VERSION` equals the tag; tags have no `v` prefix.
3. CHANGELOG entry with Added / Modified / Fixed.
4. Docs updated in the same release as the feature they describe.
5. All `0.x` releases are pre-releases.

## Suggested README table

```markdown
| VERSION | INCLUDES                                                           |
| ------- | ------------------------------------------------------------------ |
| 0.1.0   | Stable base installer (preflight → dotfiles), release zip          |
| 0.2.0   | Theme engine: `hyprshell` CLI, rice state, Nord                    |
| 0.3.0   | Terminal stack: Alacritty, Zsh, Oh My Posh, fastfetch (all themed) |
| 0.4.0   | Desktop complete: keyboard, greeter, Hyprland, Quickshell          |
| 0.5.0   | JSON schemas + authoring tools                                     |
| 0.6.0   | Marketplace: `HyprShell-Registry`, `hyprshell market`              |
| 0.7.0   | Full theme coverage: Yazi, btop, hyprlock, GTK/Qt                  |
| 0.8.0   | Hardening: `hyprshell doctor`, upgrades, complete docs             |
| 1.0.0   | Stable release                                                     |
```
