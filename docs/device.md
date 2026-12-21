# Device: ASUS Nexus 7 (2012)

| Item | Value |
| --- | --- |
| Device | ASUS Nexus 7 (2012), codename `grouper` |
| SoC | NVIDIA Tegra 3 (T30L) |
| CPU | 4x ARM Cortex-A9, ARMv7-A, NEON, VFPv3 (hard-float ABI) |
| GPU | NVIDIA ULP GeForce |
| RAM | 1 GB |
| Storage | Internal only, no microSD |
| Display | 7" 1280x800 IPS |
| OS | Nura OS 26.06 "Alpen Avocado" |
| Base | postmarketOS v26.06, Alpine Linux 3.24, musl, `armv7` |
| Desktop | XFCE on X11 |

## Environment notes

- Rust target triple: `armv7-unknown-linux-musleabihf`.
- zram swap is enabled (1.4 GB, zstd), which matters on a 1 GB device.
- Nura ships a default-deny nftables ruleset; services need explicit rules
  (LocalSend: TCP/UDP 53317).
- Examples use `USER@HOST` placeholders for SSH access to the tablet; on a
  typical Nura install `sudo` requires a password.
- Upstream 32-bit ARM support has largely disappeared: Flutter has no
  `linux-arm` or musl target, and Node.js 24 no longer ships armv7 binaries
  (Alpine still builds Node.js for `armv7` from source). These ports exist to
  fill that gap.
