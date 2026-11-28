# Bundled ReZygisk for Zygisk on Waydroid (x86_64)

Status: accepted

Milestone v1 includes **Zygisk** on Waydroid via **Bundled Zygisk** (ReZygisk-derived integration), not reliance on **Built-in Zygisk** alone. Community forks report built-in Zygisk failing on Waydroid; mistrmochov’s approach integrated ReZygisk into the Magisk build. **Built-in Zygisk** stays available elsewhere but is off by default (or hard-disabled) when running in a **Waydroid container** to avoid conflicts. License compliance (GPL/AGPL) must be preserved in source distribution if ReZygisk code is vendored or linked.

**Considered options:** Ship ReZygisk only as an optional module zip; fix built-in Zygisk only. Rejected for v1 because bundled integration matches proven Waydroid behavior and user-requested Zygisk scope.