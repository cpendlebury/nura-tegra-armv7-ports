# LocalSend on Nura OS armv7 (Nexus 7 2012 `grouper`)

Native armv7 + musl build of the LocalSend GTK desktop app, using a
locally built Flutter engine for `linux_arm`.

Port source: <https://github.com/cpendlebury/localsend>, branch
`nura-armv7-linux` (fork of <https://github.com/localsend/localsend>).

## Status

Verified on 2026-12-21 on an ASUS Nexus 7 (2012) running Nura OS 26.06
(postmarketOS v26.06 base, Alpine/musl, armv7, XFCE on X11):

- LocalSend launches and renders its full UI.
- Discovery between the tablet and a LAN peer works.
- Receiving a file from the LocalSend CLI works, with a matching SHA-256
  (`100 KB`, received into `~/Downloads`).
- Peak memory: `VmHWM` 203 MB, RSS ~199 MB.
- The APK verifies with `apk verify` and extracts cleanly.

Sending from the tablet's UI (file picker flow) was not exercised.

## Why a custom engine

Flutter supports Linux only on `x64` and `arm64`, and does not support musl.
The tablet is `armv7l` with musl. The engine's GN tooling does accept
`--linux-cpu arm`, `--arm-float-abi hard` and a custom `--target-sysroot`,
so the engine was cross-compiled from an x86_64 host against the tablet's
own armv7 userspace.

Upstream reference: <https://github.com/flutter/flutter/issues/74322>.

## Layout

| Path | Purpose |
| --- | --- |
| `build.sh` | Builds the LocalSend GTK bundle against the custom engine |
| `package-apk.sh` | Packages the bundle as a signed Nura/Alpine `.apk` |
| `toolchain/armv7-clang{,++}` | Clang wrappers for the armv7 musl target |
| `engine-patches/0001-linux-armv7-musl.patch` | Flutter engine fixes |
| `localsend.desktop` | Desktop entry installed by the package |

## Prerequisites

- The device's Nura/postmarketOS repositories (mirrored from
  `/etc/apk/repositories` on the tablet).
- A Flutter 3.41.9 SDK checkout and its engine sources.
- An armv7 musl sysroot (see below).
- Clang/LLVM with `lld`, Ninja, CMake, pkg-config, Python 3, `depot_tools`.
- Rust 1.97.1 with the `armv7-unknown-linux-musleabihf` target
  (`rustup target add armv7-unknown-linux-musleabihf --toolchain 1.97.1`).

## 1. Engine sources

The Flutter SDK tarball already contains `engine/src` and `DEPS`. Put a
`.gclient` at the SDK root and sync the engine dependencies:

```
solutions = [
  { "name"        : '.',
    "url"         : 'https://github.com/flutter/flutter.git',
    "deps_file"   : 'DEPS',
    "managed"     : False,
    "custom_deps" : {},
    "custom_vars": {
      "download_android_deps": False,
      "download_fuchsia_deps": False,
      "download_jdk": False,
    },
  },
]
```

```sh
cd "$FLUTTER_ROOT"
export PATH="$DEPOT_TOOLS:$PATH"
gclient sync --nohooks --jobs 8
```

Apply the engine patch:

```sh
git -C "$FLUTTER_ROOT" apply \
  ports/localsend/engine-patches/0001-linux-armv7-musl.patch
```

It adds the `armv7-alpine-linux-musleabihf` target triple (upstream only has
one for arm64), the musl locale definitions for the bundled libc++,
`-DFLATBUFFERS_LOCALE_INDEPENDENT=0`, a `-Wno-error=sign-compare` for musl's
`CMSG_NXTHDR`, libgcc instead of libc++/libunwind, and a GLib include fix in
`fl_view_accessible.cc`.

## 2. armv7 sysroot

Use the repositories configured on the device so the ABI matches:

```sh
SYSROOT=/path/to/sysroot
apk.static \
  --root "$SYSROOT-db" --arch armv7 --keys-dir /path/to/apk-keys \
  --repository http://cdn.alpinelinux.org/v3.24/main \
  --repository http://cdn.alpinelinux.org/v3.24/community \
  fetch --recursive --output "$SYSROOT-cache" \
  gtk+3.0-dev glib-dev gdk-pixbuf-dev pango-dev cairo-dev \
  freetype-dev fontconfig-dev harfbuzz-dev libx11-dev libxext-dev \
  libxrender-dev libxkbcommon-dev wayland-dev mesa-dev libepoxy-dev \
  libdrm-dev zlib-dev linux-headers expat-dev dbus-dev pkgconf g++ \
  libstdc++-dev libayatana-appindicator-dev libnotify-dev libxtst-dev

mkdir -p "$SYSROOT"
for apk in "$SYSROOT-cache"/*.apk; do
  tar -xzf "$apk" -C "$SYSROOT" --exclude='.SIGN*' --exclude='.PKGINFO'
done
```

`apk.static` is available in a pmbootstrap installation
(`~/.local/var/pmbootstrap/apk.static`). Add the postmarketOS repository too
if a package is only published there.

## 3. Toolchain wrappers

```sh
export SYSROOT=/path/to/sysroot
export PATH=/path/to/llvm/bin:/path/to/armv7-toolchain:$PATH
```

The wrappers in `toolchain/` use `$SYSROOT`, `$CLANG` and `$CLANGXX`
(defaults `clang`/`clang++`).

## 4. Engine build

```sh
cd "$FLUTTER_ROOT/engine/src/flutter"
PATH="$DEPOT_TOOLS:$PATH" ./tools/gn \
  --target-os linux --linux-cpu arm --arm-float-abi hard \
  --runtime-mode release \
  --target-sysroot "$SYSROOT" --no-default-linux-sysroot \
  --no-backtrace --enable-fontconfig --embedder-for-target \
  --no-lto --target-dir armv7_release

cd "$FLUTTER_ROOT/engine/src"
ninja -C out/armv7_release libflutter_linux_gtk.so clang_x64/gen_snapshot
```

`gen_snapshot` is built by the host toolchain but with ARM code generation;
`libflutter_linux_gtk.so` is the armv7 embedder. Do not build the default
`gen_snapshot` target: it is an ARM executable and cannot run on the host.

Key GN arguments: `target_cpu = "arm"`, `dart_target_arch = "arm"`,
`arm_float_abi = "hard"`, `target_sysroot`/`custom_sysroot`, and
`use_default_linux_sysroot = false`.

## 5. Build LocalSend

From a LocalSend checkout (`app/` is the app directory):

```sh
APP_DIR=/path/to/localsend/app \
FLUTTER_ROOT=... \
ENGINE_OUT="$FLUTTER_ROOT/engine/src/out/armv7_release" \
SYSROOT=... \
CROSS_CLANG=.../toolchain/armv7-clang \
CROSS_CLANGXX=.../toolchain/armv7-clang++ \
NINJA=.../ninja \
ports/localsend/build.sh
```

`APP_DIR` defaults to three levels above the script, so set it explicitly
when the script is run from this repository instead of from
`app/linux/contrib/nura-armv7/` in the checkout.

The script:

1. Backs up (`*.orig`) and replaces the SDK's `linux-x64` and
   `linux-x64-release` `gen_snapshot` and `libflutter_linux_gtk.so` with the
   armv7 ones. The Flutter tool has no `linux-arm` target platform, so the
   Dart/AOT assembly runs against the host platform while producing armv7
   output.
2. Clears cached AOT output (`.dart_tool/flutter_build`, `build/lib`),
   because Flutter does not track the swapped `gen_snapshot`.
3. Writes `linux/flutter/ephemeral/generated_config.cmake`.
4. Configures CMake with `FLUTTER_TARGET_PLATFORM=linux-arm` (for cargokit)
   and `FLUTTER_ASSEMBLE_TARGET_PLATFORM=linux-x64`, plus the armv7 sysroot
   and compilers, then runs `ninja install`.

The Rust plugin is built by cargokit for `armv7-unknown-linux-musleabihf`
(`RUSTFLAGS="-C target-feature=-crt-static"` is required so the `cdylib` is
produced instead of being dropped for static musl).

Output: `app/build/linux/armv7/release/bundle`.

## 6. Package

`package-apk.sh` creates an Alpine v2 package (control tar with `.PKGINFO`
and an RSA signature, followed by the data tar). It needs `abuild-tar`;
on a non-Alpine host it can be run through Alpine's musl loader from an
extracted `abuild` package.

```sh
APP_DIR=/path/to/localsend/app \
BUNDLE_DIR=app/build/linux/armv7/release/bundle \
ABUILD_TAR=/path/to/abuild-tar \
SIGN_KEY=/path/to/localsend.rsa \
OUT_DIR=/path/to/out \
ports/localsend/package-apk.sh
```

Result: `localsend-1.19.2-r0.apk`. Verify with
`apk verify localsend-1.19.2-r0.apk` (the public key must be in the keys dir).

## 7. Install on the tablet

Replace `USER@HOST` with your tablet's SSH login:

```sh
scp localsend-1.19.2-r0.apk localsend.rsa.pub USER@HOST:/tmp/
ssh USER@HOST
sudo mkdir -p /etc/apk/keys
sudo cp /tmp/localsend.rsa.pub /etc/apk/keys/
sudo apk add /tmp/localsend-1.19.2-r0.apk
```

`localsend.rsa.pub` is the public key that signed this package (in
[`keys/`](../../keys/) in this repository).

Or, without adding the key, `sudo apk add --allow-untrusted ...`.
The package installs the bundle under `/usr/lib/localsend` with
`/usr/bin/localsend` as the launcher.

Removal: `sudo apk del localsend`. User data under
`~/.local/share/localsend` (or the app's config directory) is preserved.

### Firewall

Nura OS ships a default-deny nftables ruleset. LocalSend needs TCP and UDP
port 53317. See [../../docs/installing-apks.md](../../docs/installing-apks.md#firewall-localsend).

## Known issues

- This is an out-of-tree port: Flutter does not support Linux armv7 or musl.
- EGL logs a DRI3 warning and falls back to slower rendering on the Tegra 3.
- `WakelockPlusLinuxPlugin.toggle` throws a non-fatal exception when a
  transfer completes; the file is still saved correctly.
- The APK is not installed automatically here: the tablet's `sudo`
  requires a password.
- 1 GB RAM means the UI is usable but not fast; release AOT is required.
- Multicast discovery depends on the access point; a loopback transfer was
  used for the verified receive test because the tablet firewall blocks
  port 53317 from the LAN.
