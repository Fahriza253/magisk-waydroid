# Container install instead of boot-image install on Waydroid

Status: accepted

On **Waydroid container** targets, Magisk must use **Container install** and **Live setup** (host tooling plus in-container app flows). The Magisk app must not offer **Boot-image install** paths that flash or patch a non-existent device boot partition. Implementation is clean-room from existing `scripts/avd_setup.sh` patterns, with diffs audited against community installers (e.g. WaydroidSU, legacy init.rc injections) for missed SELinux or x86 edge cases.

**Considered options:** Rely on an external project only; patch boot images on the host. Rejected because this fork owns the end-to-end product (host installer + app) per installation UX decision.