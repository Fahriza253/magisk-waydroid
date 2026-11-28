# Upstream sync via upstream-sync branch

Status: accepted

Upstream Magisk is merged on a schedule through branch `upstream-sync` (tracking `topjohnwu/Magisk` releases/tags), with selective merges into `dev` for Waydroid work. This avoids constant rebase churn on container and **Bundled Zygisk** patches while still taking security and core fixes from upstream.