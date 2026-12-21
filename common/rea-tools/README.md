# rea-tools — REA / Android development toolchains

Declarative toolchain bundle for reverse-engineering work (REA) and Android app
development. Lives under `common/` but is **not** imported by
`common/default.nix`: profiles opt in explicitly (the `ai-common` pattern).

- `#server` → headless set (JDK/Gradle/patchelf, Android SDK + emulator, jadx + suite)
- `#workstation` → the same **plus Android Studio** (desktop-only, unfree)
- `#ai-gateway` → nothing (stays lean)

## The separation (why three files)

| File | Scope | Rule of thumb |
|------|-------|---------------|
| `general.nix` | **General purpose**: `jdk21_headless`, `gradle`, `patchelf` | "Would a plain JVM/native dev session want this?" Yes → here. |
| `android.nix` | **Android-specific**: the SDK derivation, `programs.nix-ld`, `rea-sdk-init`, optional Android Studio | "Does it only exist because of the Android SDK/Google binaries?" Yes → here. |
| `rea.nix` | **REA-specific**: `jadx`, optional suite (`apktool`, `yara`, `sigrok-cli`, `binwalk`, `unblob`, `rizin`, `radare2`, `ghidra`) | "Does REA's analysis consume it?" Yes → here. |

Deliberate non-duplications (single source of truth):

- **binutils** already ships in `common/packages` — not re-added.
- **tshark/capinfos** already ship via `common/packages` (`programs.wireshark`) —
  REA is pointed at them with `REA_TSHARK_COMMAND=/run/current-system/sw/bin/tshark`.

## Pinned SDK components

From Google's `repository2-3.xml` (fetched 2026-12-21); sha256 hashes via
`nix-prefetch-url --type sha256` (recorded in `android.nix`):

| Component | Version/rev | Zip |
|---|---|---|
| cmdline-tools | 12.0 | commandlinetools-linux-11076708_latest.zip |
| platform-tools | r37.0.3 | platform-tools_r37.0.3-linux.zip |
| build-tools | 35.0.0 | build-tools_r35_linux.zip |
| platforms | android-35 (r2) | platform-35_r02.zip |
| emulator | 37.3.10 (build 16970787) | emulator-linux_x64-16970787.zip |

**To bump:** fetch the new repository2 XML, find the component, download the zip,
`nix-prefetch-url --type sha256 <url>`, update `android.nix` (and the zip's top-dir
name in `place_zip` expectations if Google changed it — the derivation verifies the
layout and fails the build if a key binary is missing).

## NixOS compatibility: nix-ld

Google ships generic-Linux ELF binaries (`aapt2`, `zipalign`, `adb`, `emulator`, …)
expecting `/lib64/ld-linux-x86-64.so.2`, which NixOS does not provide globally
(the "stub-ld" error). `programs.nix-ld.enable = true` (set by this module when
android is enabled) installs the loader shim; its default library set already
covers aapt2/adb (glibc via the shim, `stdenv.cc.cc` for libgcc_s/libstdc++).
`libcxx` is added to `programs.nix-ld.libraries` for zipalign.

One build-time patch remains: zipalign's `NEEDED` entry `libc++.so` resolves to a
linker *script* in nixpkgs' libcxx, so the derivation rewrites it to `libc++.so.1`
(`patchelf --replace-needed`).

Without nix-ld (e.g. before the first `switch`, or inside REA's agentenv
containers) the SDK binaries will not run — that is expected; REA sandboxes bring
their own tooling or use `REA_ADB_PATH`-style overrides.

## System images & AVDs are runtime state

The ~1.5 GB TV system image is **not** in the store: Google's sys-img repository
XML is not stably fetchable (the `sys-img.xml` endpoint is an empty legacy file),
and images/AVDs are per-user state anyway. One-time setup:

```sh
rea-sdk-init                      # seeds ~/Android/Sdk: symlinks to store components,
                                  # writable licenses/ + system-images/, prints next steps
export ANDROID_HOME=~/Android/Sdk # only for this runtime work; builds use the store SDK
sdkmanager "system-images;android-36;android-tv;x86_64"   # the only x86_64 TV image (API 36)
avdmanager create avd -n tv1080p -k "system-images;android-36;android-tv;x86_64" -d tv_1080p
emulator -avd tv1080p -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect &
adb wait-for-device
```

Notes:

- `/dev/kvm` is world-accessible on this host, so the emulator runs hardware-accelerated.
- Older TV images (API ≤ 34) are 32-bit x86 or arm64 only — impractical on this
  x86_64 NixOS host (32-bit would need i686 libs). API 36 `android-tv;x86_64` is
  the right pick; apps with lower `targetSdk` run fine on it.
- The store SDK (`ANDROID_HOME` default) is read-only — builds work against it
  (AGP only reads); only image installs/AVD work need the seeded root.

## Pointing REA at these tools

Everything lands on `PATH` (`/run/current-system/sw/bin`), which REA auto-detects
for most tools. Explicit overrides REA honors (set in REA's environment):

| REA env var | Value here |
|---|---|
| `REA_TSHARK_COMMAND` | `/run/current-system/sw/bin/tshark` (from common/packages) |
| `REA_ADB_PATH` | `/run/current-system/sw/bin/adb` |
| `REA_YARA_COMMAND`, `REA_APKTOOL_COMMAND`, `REA_SIGROK_COMMAND`, `REA_RIZIN_COMMAND` | same-name binaries on PATH |
| JADX (for `rea_inspect_android_*`) | `jadx` on PATH + JDK 21; REA's Android tooling also accepts a JADX MCP JAR — point it at the nixpkgs jadx installation |

Known gaps (documented in `rea.nix`): **wabt** omitted (nixpkgs 1.0.41 < REA's
≥1.0.42); **unblob** omitted for now (26.3.30's own test suite fails on this
host even with the known-flaky tar test disabled; REA verified against 26.6.x,
which nixpkgs 26.05 doesn't ship yet — re-add per the TODO in `rea.nix`).

## History

- 2026-12-21: created. Migrated from ad-hoc state: user `nix profile` entries
  (jadx, jdk21_headless, patchelf, a duplicate binutils), an imperative
  `~/Android/Sdk` (with hand-patched aapt2/zipalign), and a transient Gradle
  8.11.1. The old `android.aapt2FromMavenOverride` workaround in downstream
  projects can be dropped once nix-ld is active (AGP's Maven-extracted aapt2
  then runs as-is).