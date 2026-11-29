# Waydroid release checklist (v1)

**In short:** walk through this list on a clean **x86_64** Waydroid before you treat a build as “ready.”

- **Install path:** [README.md](README.md) → [container-install.md](container-install.md) → [live-setup.md](live-setup.md)
- **Words:** [GLOSSARY.md](../../GLOSSARY.md)
- **Decisions:** [docs/adr/](../adr/) (optional background)

This fork does **not** flash boot images on Waydroid. Use **container install**, then **live setup**.

## Prerequisites (vanilla x86_64 Waydroid)

- Linux **Android host** with a working **x86_64** Waydroid image (stock
  Lineage/Vanilla channel; do not customize the system image for Magisk).
- `mount_overlays=true` in `/var/lib/waydroid/waydroid.cfg` (see
  [container-install.md](container-install.md)).
- Built or downloaded Magisk APK (`out/app-release.apk` or `app-debug.apk`).
- `adb` in `PATH`; Waydroid session running so `adb devices` lists the container.

### Host privileges (`su` rejection)

**Container install** must run on the **Android host** with effective UID 0. The
installer checks the host euid; unprivileged users are rejected.

On many distributions (including Debian-based systems), logging in as a normal
user and running plain `su` fails (“authentication failure” or `su` not
installed). Use a **root session** via **`sudo`**, not unprivileged `su`:

```bash
sudo -i   # or prefix each command with sudo
sudo ./scripts/waydroid/install install
```

Do not confuse host root with Android root: before **Live setup**, `su` inside
`waydroid shell` is not a substitute for Magisk root. After **Live setup**,
apps use Magisk’s `su` like on a phone.

### x86 companion binary

The primary ABI is **x86_64**. When the APK also ships `lib/x86/libmagisk.so`,
the **Host installer** deploys **`magisk32`** for 32-bit processes in a
32-bit userland or mixed stack. If the APK has no x86 library, only **x86_64**
binaries are installed—sufficient for all-x86_64 userlands. See
[bundled-zygisk.md](bundled-zygisk.md) for ReZygisk **x86** / **x86_64** layout.

---

## Install playbook (Host installer)

Detail: [container-install.md](container-install.md). Summary for operators:

| Step | Action | Verify |
|------|--------|--------|
| 1 | Stop Waydroid if running (`waydroid session stop`). | No active session. |
| 2 | From the repo root on the host: `sudo ./scripts/waydroid/install install` (add `-a /path/to.apk` if needed). | Command exits 0; prints next steps. |
| 3 | `sudo ./scripts/waydroid/install status` | `mount_overlays: True`, magisk overlay/data `ok`, `marker: present (version=1)`. |
| 4 | `waydroid session start` | UI or shell reaches Android. |
| 5 | `sudo ./scripts/waydroid/setup.sh` (**Live setup** via `adb`). | No error from `live_setup.sh`. |
| 6 | Install/open the Magisk app (stub or full from the same APK). | App shows **Waydroid container** mode; no **Boot-image install** path. |
| 7 | Enable Zygisk in Magisk settings. | **Bundled Zygisk** (ReZygisk) route active on Waydroid (ADR-0003, ADR-0004); not dual **Built-in Zygisk**. |

Re-running `install` is idempotent: it overwrites the same overlay and data
mirror paths safely.

Optional build on the host: `sudo ./scripts/waydroid/install install -b`.

---

## Post-install release checklist (v1 gate)

Complete every item before calling a build “v1-ready” for Waydroid **x86_64**:

- [ ] **Root**: `adb shell su -c id` reports `uid=0(root)`.
- [ ] **Daemon**: `adb shell magisk -v` returns a version string.
- [ ] **Marker**: `adb shell cat /data/adb/magisk/waydroid_target` contains `version=1`.
- [ ] **Module**: Install one test module ZIP from the Magisk app; module appears under `/data/adb/modules/`; removal/disabled works.
- [ ] **Bundled Zygisk**: With Zygisk enabled and marker present, ReZygisk payloads exist under `/data/adb/magisk/rezygisk/` and Zygisk-dependent behavior matches expectations (e.g. module docs).
- [ ] **Reboot survival**: `adb reboot` (or stop/start Waydroid session), then **without** re-running **Live setup** unless hooks fail: root, marker, and module list still valid. If boot hooks did not run, re-run `sudo ./scripts/waydroid/setup.sh` once and repeat reboot check.

Recorded failures should cite host Waydroid version, APK build id, and `install status` output.

---

## Uninstall (independent install layout)

There is no drop-in uninstall subcommand in v1. Remove this fork’s **Container
install** layout manually (ADR-0008). Prefer stopping Magisk in the container
first.

1. **In container** (optional): Magisk app → complete uninstall (modules + root),
   or `scripts/waydroid/stop.sh` from the host (`adb shell magisk --stop`).
2. **On host**: `waydroid session stop` / `waydroid container stop`.
3. **Remove overlay files** (paths from `install status`):
   - `/var/lib/waydroid/overlay/system/etc/init/magisk-waydroid.rc`
   - `/var/lib/waydroid/overlay/system/etc/init/magisk/` (entire directory)
   - `/var/lib/waydroid/overlay/sbin/` entries added by Magisk, if any
4. **Remove data mirror** on the host (default):
   - `~/.local/share/waydroid/data/adb/magisk/` (includes **`waydroid_target`**,
     binaries, `rezygisk/`)
   - If using a custom `xdg_data_home` in `session.cfg`, mirror under that tree.
5. **Start Waydroid** and confirm `install status` reports marker missing and
   overlay absent (or re-init a clean tree).

In-container `/data/adb/modules` may persist until wiped with the app data
partition or a factory-style Waydroid reset—plan for that if modules must go.

---

## Waydroid image OTA / upgrade (overlay loss)

Upstream [ota.md](../ota.md) targets physical devices with A/B slots. On
**Waydroid container** targets, “OTA” means refreshing the **Waydroid system
image** (distro package update, `waydroid upgrade`, or re-downloading images).

Effects on Magisk:

| Install style | After image refresh |
|---------------|---------------------|
| `mount_overlays=true` (default) | Overlay tree may be **reset or emptied**; **Container install** must be **re-run**, then **Live setup**. Modules on `/data` may survive but verify hooks. |
| `mount_overlays=false` + `--accept-no-overlay` | Writes may have touched the system image directly; refresh can **wipe Magisk hooks**; treat as broken until full reinstall (avoid this path for production). |

Playbook after any Waydroid image upgrade:

1. `sudo ./scripts/waydroid/install status` — note missing overlay/marker.
2. `sudo ./scripts/waydroid/install install` (same APK or newer release).
3. `waydroid session start` → `sudo ./scripts/waydroid/setup.sh`.
4. Re-run the [release checklist](#post-install-release-checklist-v1-gate).

Do not use Magisk app **Boot-image install** or stock **Restore Images** flows
meant for phone OTAs.

---

## Migration from WaydroidSU (manual, not drop-in)

ADR-0008: this fork’s paths, init hooks (`magisk-waydroid.rc`), and marker
contract are **independent** from WaydroidSU and legacy overlay injectors. There
is **no** automatic migration.

1. **Document** the old layout (overlay paths, init `.rc` snippets, extra su
   binaries). Back up `~/.local/share/waydroid/data` if needed.
2. **Remove** legacy overlay entries and conflicting init scripts under
   `/var/lib/waydroid/overlay/` (and any non-overlay system edits from the old
   tool).
3. **Clean** old Magisk-related trees under the host data mirror
   (`.../data/adb/magisk`, stray `su` wrappers) so they do not fight this
   installer.
4. **Uninstall** or disable the old Magisk/WaydroidSU app inside the container.
5. Run the [install playbook](#install-playbook-host-installer) from scratch.
6. Re-install modules from upstream ZIPs; do not assume old module trees are
   compatible.

If both installers left hooks, expect duplicate init `exec` lines or broken boot
until overlays are cleaned.

---

## Related docs

- [container-install.md](container-install.md) — **Container install** reference
- [live-setup.md](live-setup.md) — **Live setup** and stop/re-run
- [bundled-zygisk.md](bundled-zygisk.md) — **Bundled Zygisk** (ReZygisk)
- [runbooks/upstream-sync-branch.md](../runbooks/upstream-sync-branch.md) —
  maintainer upstream merges (ADR-0006)