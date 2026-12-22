# Upstream patches used by the camera bring-up

These are the raw patches the `camera/patches/0001-nexus7-front-camera.patch`
delta was assembled from.  All of them come from the libre-tegra kernel
repository (`https://codeberg.org/libre-tegra/linux`, mirrored on GitHub as
`external-mirrors/libre-tegra-linux`) or from mainline Linux via that tree.

| File | Commit | Applied |
| --- | --- | --- |
| `01-tegra-video-add-csi-support-for-tegra20-and-tegra30.patch` | `0e2c4117c351` staging: media: tegra-video: add CSI support for Tegra20 and Tegra30 | yes, with conflicts resolved by hand |
| `02-mt9m114-add-support-for-aptina-mi1040.patch` | `0001c706ee98` media: i2c: mt9m114: add support for Aptina MI1040 | yes |
| `03-ARM-tegra-grouper-add-front-camera.patch` | `a5acde8adb4d` ARM: tegra: grouper: Add support for front camera | yes, plus an `avdd-dsi-csi-supply` on the VI node because 7.0.1 reads that regulator from VI, not CSI |
| `04-tegra-video-expand-VI-VIP-support-to-tegra30.patch` | `410ff9451335` staging: media: tegra-video: expand VI and VIP support to Tegra30 | yes |
| `05-tegra-video-improve-media-graph-building-logic.patch` | `dd5f981d0256` staging: media: tegra-video: vi: Improve media graph building logic | yes, but the resulting kernel did not boot |
| `06-tegra-video-fix-probe-failure-on-skipped-last-port.patch` | `ae15adeed9f7` staging: media: tegra-video: vi: fix probe failure on skipped last port | yes, but the resulting kernel did not boot |

Patches 01-03 were already merged upstream, so they apply to the v7.0.1
tree only after backporting.  Patches 04-06 are mainline fixes that landed
after v7.0.1.

Note on patch 05: it relies on `media_entity_get_fwnode_pad()`.  In 7.0.1
subdev entities do not provide a `get_fwnode_pad` operation, so the helper
falls back to "first pad whose flags match", which resolves the mt9m114
source pad correctly but also builds a reverse CSI-to-sensor link.  Whether
that is what breaks the boot is still unknown; the next step was to boot
the kernel with `initcall_debug` and read the last initcall from the
screen.
