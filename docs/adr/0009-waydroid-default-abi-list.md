# Default build ABI list: x86 and x86_64 (Waydroid)

Status: accepted

When `config.prop` omits `abiList`, builds use **`x86` and `x86_64`** only—not the upstream Magisk set of all non-riscv ABIs and not CI’s former **`arm64-v8a`**-only default. This matches **ADR-0001** (x86_64 first) and the operator docs: **x86_64** is the primary target; **x86** is the companion for 32-bit processes, Bundled Zygisk (ReZygisk), and optional `magisk32` deployment.

**Opt-in:** `abiList` in `config.prop`, `.github/ci.prop` overrides, and `./build.py` `--abi` still allow **arm64-v8a**, **armeabi-v7a**, and **riscv64** for experiments or device builds. `support_abis` and `ABI_SUPPORT_LIST` are unchanged.

**Touched surfaces:** `build.py` `default_abis`, `build.py gen` IDE target (`x86_64`), `native/src/.cargo/config.toml`, Gradle `DEFAULT_ABI_LIST` / `Config.abiList` fallback and NDK `abiFilters`, `config.prop.sample`, CI `abiList`.