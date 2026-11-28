# Bundled Zygisk (ReZygisk) on Waydroid

On **Waydroid container** targets (valid **Waydroid target marker**), enabling Zygisk
in Magisk settings runs **Bundled Zygisk** (ReZygisk) instead of **Built-in Zygisk**.
The settings toggle is unchanged; built-in hooks stay off to avoid dual-Zygisk conflicts.

## Build

ReZygisk is a git submodule at `native/src/external/rezygisk`. When building native
artifacts for **x86_64** and **x86**, `./build.py native` also stages payloads under
`native/out/rezygisk/`, which are packaged into the APK as `assets/rezygisk/`.

```bash
./build.py ndk          # once per machine
./build.py native app   # includes ReZygisk x86 / x86_64 binaries
```

## Runtime layout

After **Container install**, payloads live under `/data/adb/magisk/rezygisk/`:

- `x86_64/bin/zygisk-ptrace64`, `x86_64/bin/zygiskd64`, `x86_64/lib64/libzygisk.so`
- `x86/bin/…` when the 32-bit companion is bundled

`magiskd` starts the ReZygisk monitor during `post-fs-data` when Zygisk is enabled and
the Waydroid marker is present.

## License

Distributed binaries include ReZygisk (GPL/AGPL). Corresponding source:

- Submodule: `native/src/external/rezygisk`
- Upstream: https://github.com/PerformanC/ReZygisk

See also `NOTICE-ReZygisk.txt` at the repository root.