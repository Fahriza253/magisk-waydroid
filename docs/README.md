# Documentation index

Everything in `docs/` is meant to be read by **people**, not only developers or automation.

## New here?

| If you want to… | Start here |
|-----------------|------------|
| Run Magisk in **Waydroid** on Linux | [Waydroid guide](waydroid/README.md) |
| Build this fork (APK + natives) | [build.md](build.md) |
| Understand fork-only words (container install, live setup, …) | [GLOSSARY.md](../GLOSSARY.md) |
| See why the fork works the way it does | [ADR index](adr/README.md) |

## Waydroid (this fork)

- **[Start here](waydroid/README.md)** — three-step install
- [Container install](waydroid/container-install.md) — host installer (`scripts/waydroid/install`)
- [Live setup](waydroid/live-setup.md) — start Magisk inside the running container
- [Release checklist](waydroid/release-playbook.md) — manual validation before calling a build “v1-ready”
- [Bundled Zygisk (ReZygisk)](waydroid/bundled-zygisk.md)

## Upstream Magisk (phones and emulators)

These pages mostly match [official Magisk docs](https://topjohnwu.github.io/Magisk/). They describe **physical devices** and the stock Magisk app flow, not Waydroid unless noted.

**Users**

- [Installation](install.md)
- [OTA upgrades](ota.md)
- [FAQ](faq.md)
- [Changelog](changes.md)

**Developers**

- [Build and develop](build.md) — includes fork notes (ABI list, CI, `scripts/env.py`)
- [Developer guides](guides.md) — modules, Zygisk API, etc.
- [Magisk tools](tools.md)
- [Internal details](details.md)
- [Android booting](boot.md)

## Contributors

- [Upstream sync runbook](runbooks/upstream-sync-branch.md) — merge upstream Magisk into `upstream-sync`, then into `dev`

## For AI coding assistants

- [AGENTS.md](../AGENTS.md) at the repo root
- [docs/agents/](agents/) — issue tracker, labels, how agents should read the glossary and ADRs