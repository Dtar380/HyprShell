# CHANGELOG

All released version changes will be tracked and documented in this file

## [0.1.1](https://github.com/Dtar380/HyprShell/releases/tag/0.1.0) - 8th December 2026

Fixed bugs, added shell check.

## [0.1.0](https://github.com/Dtar380/HyprShell/releases/tag/0.1.0) - 8th December 2026

Fixed bugs and updated roadmap of future releases.

## [0.0.4](https://github.com/Dtar380/HyprShell/releases/tag/0.0.4) - 8th December 2026

Moved ZSH to .config directory

Modified
- Modules:
  - ZSH

## [0.0.3](https://github.com/Dtar380/HyprShell/releases/tag/0.0.3) - 4th December 2026

Added:

- Modules:
  - Dotfiles

Modified:

- Lib:
  - Globals

## [0.0.2](https://github.com/Dtar380/HyprShell/releases/tag/0.0.2) - 4th December 2026

Built on top of the foundation to install packages automatically and patch errors that have yet to be pushed on main branches for certain repos.

Added

- Modules:
  - Packages
  - Patches
- Packages:
  - apps.txt
  - desktop.txt
  - fonts.txt
  - terminal.txt
  - utils.txt
- Patches:
  - ueberzugpp:
    - meta.env
    - pr293.patch

Modified

- Lib:
  - Globals
- install

## [0.0.1](https://github.com/Dtar380/HyprShell/releases/tag/0.0.1) - 2nd December 2026

First release of HyprShell.

Offering the start of a modular installer script that doesn't install packages nor configs.

Added

- Lib:
  - Globals
  - Log
  - State
  - Sudo
- Modules:
  - Preflight
  - Base System
  - Aur Helper
  - Gpu Drivers
  - ZSH
  - Services
  - Finalize
- Install
