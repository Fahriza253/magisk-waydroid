# Issue tracker (agents)

For humans: open issues at https://github.com/Fahriza253/magisk-waydroid/issues

This page is for automation using the `gh` CLI on the fork **Fahriza253/magisk-waydroid**.

## Repo target

This clone has `upstream` (`topjohnwu/Magisk`) and `origin` (`Fahriza253/magisk-waydroid`). Plain `gh` in this directory may resolve to upstream. For agent-driven issue work, **always** pass:

```bash
gh issue … -R Fahriza253/magisk-waydroid
```

Confirm the target before the first create in a session: `gh repo view -R Fahriza253/magisk-waydroid --json nameWithOwner`.

File issues only into this fork unless you explicitly choose otherwise. Do not open triage or agent tickets on `topjohnwu/Magisk`.

## Conventions

- **Create an issue**: `gh issue create -R Fahriza253/magisk-waydroid --title "..." --body "..."`. Use a heredoc for multi-line bodies.
- **Read an issue**: `gh issue view <number> -R Fahriza253/magisk-waydroid --json number,title,body,labels,comments`.
- **List issues**: `gh issue list -R Fahriza253/magisk-waydroid --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'` with appropriate `--label` and `--state` filters.
- **Make an issue a sub-issue of a parent**: `gh issue create -R Fahriza253/magisk-waydroid --parent <parent> ...`, or `gh issue edit -R Fahriza253/magisk-waydroid <parent> --add-sub-issue <child>` afterwards (`gh` 2.94+). Older `gh`: `gh api --method POST repos/Fahriza253/magisk-waydroid/issues/<parent>/sub_issues -F sub_issue_id=<child-db-id>` (database id, as in **Blocking** below). Without sub-issues, put `Part of #<parent>` at the top of the child body.
- **Blocking**: GitHub's **native issue dependencies**, the canonical, UI-visible representation. Add an edge with `gh issue create -R Fahriza253/magisk-waydroid --blocked-by <n>,<n> ...` or `gh issue edit -R Fahriza253/magisk-waydroid <child> --add-blocked-by <blocker>` (`gh` 2.94+). Older `gh`: `gh api --method POST repos/Fahriza253/magisk-waydroid/issues/<child>/dependencies/blocked_by -F issue_id=<blocker-db-id>`, where `<blocker-db-id>` is the blocker's numeric **database id** (`gh api repos/Fahriza253/magisk-waydroid/issues/<n> --jq .id`, _not_ the `#number` or `node_id`). Where dependencies aren't available, fall back to a `Blocked by: #<n>, #<n>` line at the top of the child body. A ticket is unblocked when every blocker is closed.
- **Count open blockers**: `gh api repos/Fahriza253/magisk-waydroid/issues/<n> --jq .issue_dependencies_summary.blocked_by` (open blockers only; 0 means startable). `gh issue view <n> -R Fahriza253/magisk-waydroid --json blockedBy` also lists closed blockers, so filter it: `--jq '[.blockedBy.nodes[] | select(.state == "OPEN")] | length'`.
- **Comment on an issue**: `gh issue comment <number> -R Fahriza253/magisk-waydroid --body "..."`
- **Apply / remove labels**: `gh issue edit <number> -R Fahriza253/magisk-waydroid --add-label "..."` / `--remove-label "..."`
- **Close**: post the explanation with `gh issue comment <number> -R Fahriza253/magisk-waydroid --body "..."`, then `gh issue close <number> -R Fahriza253/magisk-waydroid`. On an already-closed issue, `gh issue close --comment` drops the comment and still exits 0.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Set to `yes` if this repo treats external PRs as feature requests; `/triage` reads this flag.)_

When set to `yes`, PRs run through the same labels and states as issues, using the `gh pr` equivalents with `-R Fahriza253/magisk-waydroid`.

GitHub shares one number space across issues and PRs, so a bare `#42` may be either: resolve with `gh pr view 42 -R Fahriza253/magisk-waydroid` and fall back to `gh issue view 42 -R Fahriza253/magisk-waydroid`.

## When a skill says "publish to the issue tracker"

Create a GitHub issue on `Fahriza253/magisk-waydroid`.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a single issue with **child** issues as tickets. Use `-R Fahriza253/magisk-waydroid` on every command (see **Conventions**).