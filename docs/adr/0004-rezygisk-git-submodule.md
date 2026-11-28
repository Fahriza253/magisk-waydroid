# ReZygisk as a git submodule

Status: accepted

**Bundled Zygisk** is built from `PerformanC/ReZygisk` as a git submodule, integrated into the Magisk native build (NDK) with hooks from the Magisk daemon—not shipped only as a standalone module ZIP. Community fork diffs (e.g. mistrmochov) are audited for hook points; implementation remains in-tree. AGPL/GPL obligations apply to distributed binaries and corresponding source.