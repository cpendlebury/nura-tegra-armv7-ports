# Front camera on the Nexus 7 (2012)

Bring-up notes for the Aptina MI1040 front camera on the ASUS Nexus 7
(2012, `grouper`, E1565) running Nura OS 26.06.

**Status 2026-12-23: in progress, no frames captured yet.** The camera
driver stack was brought up to the point where the media graph is created,
but the sensor-to-CSI link was missing, streaming hung the kernel, and the
next kernel (with the upstream graph fix) did not boot. The tablet is back
on the factory kernel.

## Hardware

| Item | Value |
| --- | --- |
| Sensor | Aptina MI1040, 1.2 MP, handled by the `mt9m114` driver |
| Interface | MIPI CSI-2, 1 data lane, CSI-B (lane 3) |
| I2C | `i2c@7000c500` (i2c3), address `0x48` |
| Reset | GPIO O0, active low |
| MCLK | Tegra CAR `CSUS`, 24 MHz from PLL_P |
| Supplies | `vddio_cam` (maxim ldo5, 1.8 V), `avdd_dsi_csi` (ldo7, 1.2 V), `avdd_cam1` (GPIO R6, 2.85 V) |

The tablet also has no rear camera; CSI-A is unused.

## Why it did not work out of the box

Kernel `7.0.1-postmarketos-grate` is missing everything below the userspace
level:

1. `CONFIG_VIDEO_TEGRA` (the Tegra VI/CSI capture driver) is not enabled.
2. The device tree keeps `vi@54080000`/`csi@800` disabled and has no
   sensor node, no `avdd_cam1` regulator and no labels for the camera PMIC
   rails.
3. The installed `mt9m114.ko` only matches `onnn,mt9m114`; MI1040 support
   (`aptina,mi1040`) is not in 7.0.1.
4. The tegra-video Kconfig depends on `TEGRA_HOST1X`, but this firmware
   uses the grate fork `GRATE_HOST1X`, so the VI driver could not be
   enabled at all without a dependency fix.

Upstream Linux already has all of this: the grouper front-camera device
tree was merged in 2026 (`a5acde8adb4d`), `tegra-video` supports Tegra 30
CSI/VI, and `mt9m114` supports MI1040. The work here is a backport to
7.0.1 plus glue for the grate host1x fork.

## Kernel build requirements

Two properties of the kernel must match the factory build exactly or the
tablet's existing modules refuse to load:

- **Clang with CFI.** The factory kernel was built with Clang and
  `CONFIG_CFI=y`. CFI changes `struct module`, so the CRC of the special
  `module_layout` symbol differs between a GCC and a Clang build, and every
  module fails with `disagrees about version of symbol module_layout`.
  This build uses the LLVM 23.1.1 toolchain at
  `/media/truecrypt1/opencode/LLVM-23.1.1-Linux-X64` (its `ld.lld` needs
  the ICU 70 libraries in `/media/truecrypt1/opencode/icu70-root`).
- **Empty `LOCALVERSION`.** Building from a modified git tree appends `+`
  to the release string, so the kernel looks in
  `/lib/modules/7.0.1-postmarketos-grate+` instead of the installed
  `7.0.1-postmarketos-grate`. Passing `LOCALVERSION=` suppresses it.

The expected `module_layout` CRC is `0x3e4bdd96`, readable from any
installed module's `__versions` section (32-bit layout: 4-byte CRC plus
60-byte name, 64-byte entries). `build-kernel.sh` checks it after the
build.

## Patch set

`patches/0001-nexus7-front-camera.patch` is the full delta against
`v7.0.1-stable`. It contains:

- the MIPI calibration provider backport (`include/linux/tegra-mipi-cal.h`,
  `host1x/mipi.c`, `host1x-grate/mipi.c`), so CSI can own pad calibration on
  Tegra 20/30 while the dedicated MIPI block keeps working for DSI;
- `host1x-grate`: do not let the host1x stub driver claim the VI node when
  `CONFIG_VIDEO_TEGRA` is enabled, otherwise the stub probes first and never
  registers a host1x client;
- the Tegra 30 CSI/VI driver backport with a compatibility header
  (`tegra-video/host1x.h`) that maps the mainline host1x syncpoint API onto
  the grate fork;
- the `mt9m114` MI1040 backport;
- the grouper device tree: VI/CSI graph, CSI-B channel, `front-camera@48`,
  `avdd_cam1` regulator and camera PMIC rail labels.

See `patches/upstream/README.md` for the upstream commits it is assembled
from.

## Test history

| Build | Content | Result |
| --- | --- | --- |
| GCC | camera DT + drivers, release `...+` due to dirty tree | Booted, but all modules failed (no WiFi, no touchscreen). Reverted. |
| Clang/CFI | same, `LOCALVERSION=`, stub fix | Booted with modules working. Media graph created: `mt9m114` sensor entities, CSI channel 1 and `/dev/video0`, but no sensor-to-CSI media link. Streaming hung the kernel in an infinite `tegra_csi_s_stream` recursion. |
| Clang/CFI | + upstream graph-building fix (`dd5f981d0256`), VI/VIP Tegra 30 expansion and skipped-port fix | Did not boot. Reverted to the factory kernel. |

`kexec` was evaluated as a safer test harness but is not usable on this
tablet: kexec-ing even the factory kernel black-screens the device.

## Next steps

1. Boot the graph-fix kernel with `initcall_debug ignore_loglevel
   loglevel=8` and read the last initcall from the tablet screen.
2. If the hang is in the graph patch, replace it with a targeted mapping
   fix: in 7.0.1 `media_entity_get_fwnode_pad()` falls back to the first pad
   with matching direction because subdev entities do not implement
   `get_fwnode_pad`, which also creates a reverse CSI-to-sensor link.
3. Once the graph is complete, capture with `v4l2-ctl` on `/dev/videoN`
   (`v4l-utils` is installed on the tablet) and check MIPI calibration and
   settle-time errors in `dmesg`.
4. Package the working kernel as an `.apk` (`linux-postmarketos-grate`
   `7.0.1-r1`) so it survives updates.

## Working directory

The kernel tree, LLVM toolchain and build artifacts live on Bailey in
`/media/truecrypt1/opencode/nexus7cam`. The tablet is reached as
`groupernura`; its boot partition keeps the factory kernel and DTB as
`*.orig` backups.
