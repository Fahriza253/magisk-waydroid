# Upstream sync branch runbook

Contributor guide for tracking [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)
releases into this fork without rebasing Waydroid-only work on every upstream commit.

**Decision:** [ADR-0006: Upstream sync via upstream-sync branch](../adr/0006-upstream-sync-branch.md)

**Glossary:** [**Upstream sync branch**](../../GLOSSARY.md#fork-workflow) — a long-lived
git branch used to merge releases from upstream Magisk before selective integration
into Waydroid development work.

## Goals

- Take upstream security fixes, core daemon changes, and app improvements on a
  **schedule** (aligned with upstream tags/releases), not as a continuous rebase.
- Keep Waydroid-specific code (**Container install**, **Host installer**,
  **Bundled Zygisk**, **Waydroid target marker**, fork docs/ADRs) on `dev` until
  deliberately merged.
- Resolve merge conflicts with an explicit policy so fork behavior is not dropped
  by accident.

## Branch and remote layout

| Name | Remote | Role |
|------|--------|------|
| `master` | `origin` | Release / default branch on the fork (same role as upstream `master`). |
| `dev` | `origin` | Active Waydroid development; feature branches merge here. |
| `upstream-sync` | `origin` | **Upstream sync branch**: integration of upstream Magisk only. |

| Remote | URL | Use |
|--------|-----|-----|
| `origin` | `https://github.com/Fahriza253/magisk-waydroid.git` | Push fork branches and PRs. |
| `upstream` | `https://github.com/topjohnwu/Magisk.git` | Fetch tags and `master`; **do not push**. |

```mermaid
flowchart LR
  upstream["upstream/master\n+ release tags"]
  sync["upstream-sync"]
  dev["dev"]
  master["master"]

  upstream -->|"merge tag or master"| sync
  sync -->|"selective merge"| dev
  dev -->|"release cut when ready"| master
```

- **`upstream-sync` is not for day-to-day features.** Land Waydroid work on `dev`
  (or short-lived branches off `dev`), not on `upstream-sync`.
- **`upstream-sync` should contain no Waydroid-only commits** that are not already
  upstream. If you need a one-off upstream patch before the next tag, prefer
  cherry-picking onto `dev` and document it in the merge commit message.

## Cadence

1. **Trigger:** A new upstream **release tag** (preferred) or a maintainer decision
   to catch up `upstream/master` between releases (e.g. critical security fix).
2. **Frequency:** Roughly **once per upstream release**; avoid syncing `master`
   daily into `dev` (that recreates rebase churn ADR-0006 avoids).
3. **Owner:** A maintainer opens a short-lived branch or uses `upstream-sync`
   directly, completes the sync, then selectively merges into `dev` in the same
   maintenance window or a follow-up PR.

## One-time setup (clone)

```bash
git clone --recurse-submodules https://github.com/Fahriza253/magisk-waydroid.git
cd magisk-waydroid
git remote add upstream https://github.com/topjohnwu/Magisk.git  # skip if already present
git fetch upstream --tags
git fetch origin
```

### Bootstrap `upstream-sync` (first time only)

If `origin/upstream-sync` does not exist yet:

```bash
git fetch upstream
git checkout -b upstream-sync upstream/master   # or a specific release tag (see below)
git push -u origin upstream-sync
```

Use a **tag** for the first branch tip when possible, e.g.
`git checkout -b upstream-sync v29.0` after `git fetch upstream --tags`, so the
branch history matches a known upstream release.

## Routine: refresh `upstream-sync`

Run from a clean working tree.

```bash
git fetch upstream --tags
git fetch origin
git checkout upstream-sync
git merge --no-ff upstream/master
# or, for a release-only sync:
# git merge --no-ff v29.0
```

If the merge is conflict-free:

```bash
git push origin upstream-sync
```

Resolve conflicts on **`upstream-sync` first** (see next section), push, then proceed
to integrate into `dev`.

## Routine: integrate into `dev` (selective)

After `upstream-sync` is up to date with the desired upstream revision:

```bash
git checkout dev
git pull origin dev
git merge --no-ff upstream-sync -m "Merge upstream-sync into dev (<upstream-tag-or-short-sha>)"
```

**Selective integration** means:

- **Merge the whole `upstream-sync` tip** when the maintenance window goal is a full
  catch-up; use the merge commit message to record the upstream tag/SHA.
- **Cherry-pick specific upstream commits** onto `dev` when you only need a security
  fix and `upstream-sync` is far ahead; still update `upstream-sync` separately so
  the branch stays an accurate mirror of “what we merged from upstream.”
- **Do not** rebase `dev` onto `upstream/master`; it rewrites Waydroid history and
  complicates submodule (ReZygisk) and long-lived patch tracking.

Push when CI and local verification pass:

```bash
git push origin dev
```

## Conflict resolution

### General rules

1. **Classify the hunk:** upstream-only, Waydroid-only, or both touched.
2. **Upstream-only files:** Prefer upstream’s version unless it breaks a documented
   fork decision (ADR-0001–0008).
3. **Waydroid-only files:** Keep the fork version unless upstream added compatible
   infrastructure you need to combine (rare).
4. **Both touched:** Manually merge; preserve Waydroid behavior and adopt upstream
   refactors when they do not undo container install / Zygisk routing.
5. **After resolving:** `git add` each path, `git merge --continue` (or commit on
   `upstream-sync`), then rebuild (below).

### Waydroid touchpoints (keep fork intent)

When conflicts appear in these areas, treat them as **fork-owned** unless the spec
explicitly says to align with upstream boot-image behavior:

| Area | Examples |
|------|----------|
| Runtime detection & marker | `app/core/.../WaydroidTarget.kt`, `Info.kt`, `Const.kt`, `WaydroidModeTest.kt` |
| Install / flash UX | `app/.../install/*`, `MagiskInstaller.kt`, `FlashViewModel.kt` |
| Native Waydroid mode | `native/src/core/waydroid.rs`, related `magisk.rs` / `consts.rs` hooks |
| Scripts | `scripts/util_functions.sh`, `scripts/app_functions.sh`, future `scripts/waydroid/` |
| **Bundled Zygisk** | ReZygisk submodule path, native build glue, Zygisk routing on container targets |
| Fork docs | `GLOSSARY.md`, `docs/adr/*`, this runbook — never take upstream deletion |

For **strings and UI** (`app/core/src/main/res/values/strings.xml`), merge new
upstream strings in, but **retain** Waydroid-specific copy that explains **Host
installer** and blocked **Boot-image install**.

For **submodules**, after merging run:

```bash
git submodule update --init --recursive
```

Resolve `.gitmodules` conflicts by keeping the fork’s ReZygisk entry when present.

### When in doubt

- Read [ADR-0001](../adr/0001-dedicated-waydroid-fork.md) (fork purpose) and the ADR
  for the feature you are merging (container install, Zygisk, host installer).
- If upstream changes invalidate a fork decision, **open an ADR amendment or new ADR**
  instead of silently picking one side in the merge.
- Prefer asking for review on large `native/` or daemon merges.

## Verification after merge

Before pushing `dev` (or tagging a release from `master`):

1. **Native + app build** (from repo root):

   ```bash
   ./build.py ndk    # if NDK not already installed in this clone
   ./build.py all
   ```

   For iterative checks: `./build.py native`, then
   `scripts/env.py ./gradlew :apk:assembleDebug`.

2. **Tests relevant to Waydroid mode** (when present):

   ```bash
   scripts/env.py ./gradlew :app:core:testDebugUnitTest --tests '*Waydroid*'
   ```

3. **CI:** Ensure the fork’s GitHub Actions workflow for `dev` / PR is green
   (x86_64 build matrix per project CI).

Document the upstream revision merged (tag or short SHA) in the merge commit and,
if user-visible, in release notes.

## Anti-patterns

| Do not | Why |
|--------|-----|
| Push to `upstream` remote | Write access is not the fork; only fetch. |
| Rebase `dev` on `upstream/master` | Loses merge structure ADR-0006 is designed to keep. |
| Put Waydroid features only on `upstream-sync` | That branch must stay an upstream integration line. |
| Blindly `-X theirs` / `-X ours` on the whole tree | Drops either security fixes or container install logic. |
| Sync every upstream `master` commit into `dev` without a window | Same churn as constant rebasing; use tags + batch merges. |

## Related reading

- [GLOSSARY.md](../../GLOSSARY.md) — **Upstream sync branch**, **Container install**,
  **Bundled Zygisk**, **Waydroid target marker**
- [ADR-0006](../adr/0006-upstream-sync-branch.md)
- [Building and Developing Magisk](../build.md)
- [Issue tracker conventions](../agents/issue-tracker.md) — use
  `gh … -R Fahriza253/magisk-waydroid` for fork issues