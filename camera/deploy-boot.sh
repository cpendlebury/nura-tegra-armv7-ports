#!/bin/sh
# Install a freshly built kernel on the Nexus 7 boot partition (UMS mode).
#
# Run as root on Bailey while the tablet is in U-Boot "mount internal
# storage" (USB mass storage) mode:
#
#     sudo ./deploy-boot.sh
#
# Entering UMS mode on the tablet: power off, hold Volume Down while
# powering on, choose "mount internal storage" with Volume Down and Power.
#
# The boot partition is ext2 and its files are root-owned on disk, so the
# udisks mount of /dev/sdb1 is not writable by the normal user.
#
# Safety: the factory kernel and DTB are kept as *.orig, and the extlinux
# config is reduced to a single default entry.  A numeric menu prompt
# (menu title/timeout with several entries) can leave the tablet stuck at
# "enter choice:", where the three hardware buttons cannot type a number.
# Recovery from a bad kernel is U-Boot's own bootmenu: hold Volume Down at
# power-on, choose "mount internal storage", and restore the *.orig files.

set -eu

BOOT=/media/chris/pmOS_boot
WORK=/media/truecrypt1/opencode/nexus7cam
NEW_KERNEL="$WORK/linux/arch/arm/boot/zImage"
NEW_DTB="$WORK/linux/arch/arm/boot/dts/nvidia/tegra30-asus-nexus7-grouper-E1565.dtb"

test -d "$BOOT/extlinux" || {
	echo "error: $BOOT is not the tablet boot partition" >&2
	exit 1
}

# The installed modules live in /lib/modules/7.0.1-postmarketos-grate.
# The kernel release string must match exactly; a "+" suffix for a dirty
# build tree makes every module fail to load (no WiFi, no touchscreen).
grep -q '^7\.0\.1-postmarketos-grate$' \
	"$WORK/linux/include/config/kernel.release" || {
	echo "error: kernel release is not 7.0.1-postmarketos-grate" >&2
	exit 1
}

# Keep the factory kernel and DTB as the fallback copies.
if [ ! -e "$BOOT/vmlinuz.orig" ]; then
	cp "$BOOT/vmlinuz" "$BOOT/vmlinuz.orig"
fi
if [ ! -e "$BOOT/tegra30-asus-nexus7-grouper-E1565.dtb.orig" ]; then
	cp "$BOOT/tegra30-asus-nexus7-grouper-E1565.dtb" \
	   "$BOOT/tegra30-asus-nexus7-grouper-E1565.dtb.orig"
fi

cp "$NEW_KERNEL" "$BOOT/vmlinuz"
cp "$NEW_DTB" "$BOOT/tegra30-asus-nexus7-grouper-E1565.dtb"
cp "$NEW_DTB" "$BOOT/dtbs/tegra30-asus-nexus7-grouper-E1565.dtb"

# Single default entry: U-Boot boots it without showing a numeric prompt.
cat > "$BOOT/extlinux/extlinux.conf" <<'EOF'
default postmarketOS

label postmarketOS
	kernel /vmlinuz
	fdtdir /
	initrd /initramfs
	append quiet splash plymouth.ignore-serial-consoles plymouth.prefer-fbcon console=tty0 console=ttyS0,115200n8 rw gpt pmos_boot_uuid=f4b977a2-156f-4460-a495-7e4663d63bd5 pmos_root_uuid=445018d8-2312-46e8-8f3f-b56767a742f4 pmos_rootfsopts=defaults
EOF

sync
echo "deployed:"
ls -la "$BOOT/vmlinuz" "$BOOT/tegra30-asus-nexus7-grouper-E1565.dtb"
cat "$BOOT/extlinux/extlinux.conf"
