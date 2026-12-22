#!/bin/sh
# Cross-build the Nexus 7 (grouper) kernel with front camera support.
#
# Runs on Bailey (x86_64 Debian).  The kernel tree, toolchain and build
# output live on the truecrypt volume; only the final zImage and DTB are
# copied to the tablet.
#
# The build deliberately uses the same compiler family as the vendor
# kernel (Clang with CFI) and an explicit empty LOCALVERSION:
#
#   - CONFIG_MODVERSIONS is enabled on this kernel.  CFI changes the layout
#     of struct module, so a GCC build computes a different CRC for the
#     special module_layout symbol and *every* installed module refuses to
#     load with "disagrees about version of symbol module_layout".
#   - A dirty git tree makes scripts/setlocalversion append "+", producing
#     release 7.0.1-postmarketos-grate+ while the modules live in
#     /lib/modules/7.0.1-postmarketos-grate.  Passing LOCALVERSION= (set but
#     empty) suppresses the suffix.
#
# The script stops after building; deploy-boot.sh installs the result.
#
# Usage: ./build-kernel.sh [kernel-source-dir]

set -eu

WORK=/media/truecrypt1/opencode/nexus7cam
KERNEL=${1:-$WORK/linux}
LLVM=/media/truecrypt1/opencode/LLVM-23.1.1-Linux-X64/bin
# ld.lld from the LLVM bundle needs the ICU 70 runtime shipped beside it.
ICU=/media/truecrypt1/opencode/icu70-root/usr/lib/x86_64-linux-gnu
TABLET=${TABLET:-groupernura}
PATCH=$WORK/../nura-tegra-armv7-ports/camera/patches/0001-nexus7-front-camera.patch
DTB=tegra30-asus-nexus7-grouper-E1565

export PATH="$LLVM:$PATH"
export LD_LIBRARY_PATH="$ICU"

# Fetch the source tree on first use.  The libre-tegra repository is the
# project the tablet firmware is built from; GitHub only mirrors it, and
# the mirror is used here because codeberg.org times out on pack
# generation for this very large repository.
if [ ! -d "$KERNEL/.git" ]; then
	git clone --depth 1 --branch v7.0.1-stable \
		https://github.com/external-mirrors/libre-tegra-linux "$KERNEL"
fi

cd "$KERNEL"

# Start from the exact configuration of the running tablet.  Using the
# installed /boot/config keeps every unrelated option (including the many
# "m" drivers) identical to the modules that are already on the device.
if [ ! -f .config ] || [ "${RESET_CONFIG:-0}" = 1 ]; then
	ssh "$TABLET" 'zcat /proc/config.gz' > .config
	# The camera capture driver is staged but was never enabled.
	scripts/config --enable VIDEO_TEGRA --enable VIDEO_MT9M114
	make ARCH=arm LLVM=1 CROSS_COMPILE=arm-linux-gnueabihf- olddefconfig
fi

# Apply the camera patch only once; the tree also holds other
# uncommitted work while an experiment is in progress.
if ! grep -q "aptina,mi1040" drivers/media/i2c/mt9m114.c; then
	git apply --3way "$PATCH" 2>/dev/null || patch -p1 < "$PATCH"
fi

make ARCH=arm LLVM=1 CROSS_COMPILE=arm-linux-gnueabihf- LOCALVERSION= \
	-j"$(nproc)" zImage "nvidia/$DTB.dtb"

# Verify the two properties that are easy to get wrong and expensive to
# discover on the tablet: the release string must match the module
# directory, and the module_layout CRC must match the installed modules.
test "$(cat include/config/kernel.release)" = 7.0.1-postmarketos-grate
grep -q "0x3e4bdd96	module_layout" vmlinux.symvers

echo "built:"
echo "  $KERNEL/arch/arm/boot/zImage"
echo "  $KERNEL/arch/arm/boot/dts/nvidia/$DTB.dtb"
