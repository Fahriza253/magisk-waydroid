# Architecture decisions (ADR)

Short notes on **why** this fork works the way it does. You do not need these to install Magisk on Waydroid — see [waydroid/README.md](../waydroid/README.md).

| # | Title | One line |
|---|--------|----------|
| [0001](0001-dedicated-waydroid-fork.md) | Dedicated fork | Long-term Waydroid focus, not every change going upstream first. |
| [0002](0002-container-install-over-boot-image.md) | Container install | Waydroid uses host install, not boot-image flash in the app. |
| [0003](0003-rezygisk-bundled-for-waydroid.md) | Bundled ReZygisk | Zygisk on Waydroid via ReZygisk, not built-in Zygisk alone. |
| [0004](0004-rezygisk-git-submodule.md) | ReZygisk submodule | ReZygisk lives as a git submodule in the native build. |
| [0005](0005-host-installer-scripts-waydroid.md) | Host installer | Official install path is `scripts/waydroid/`. |
| [0006](0006-upstream-sync-branch.md) | `upstream-sync` branch | Merge upstream Magisk on a schedule, then into `dev`. |
| [0007](0007-waydroid-runtime-detection.md) | Waydroid detection | Marker file is authoritative; heuristics alone are not enough. |
| [0008](0008-install-layout-not-wsu-compatible.md) | Not WaydroidSU-compatible | v1 layout is this fork’s own; migrate manually from older tools. |
| [0009](0009-waydroid-default-abi-list.md) | Default ABIs | Default build targets **x86** + **x86_64** for Waydroid. |
| [0010](0010-waydroid-live-setup-fast-path.md) | Live setup fast path | `WAYDROID_LIVE_SETUP` + native fast `post-fs-data` during host live setup. |