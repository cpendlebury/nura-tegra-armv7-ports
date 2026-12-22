#!/bin/sh
#
# Automatic screen rotation installer
# Nexus 7 (2012) - postmarketOS Nura XFCE
#
# Orientation mapping:
# normal    -> normal
# left-up   -> left
# right-up  -> right
# bottom-up -> inverted

set -eu

echo "Installing automatic screen rotation..."

# Check that we're running as the normal desktop user.
if [ "$(id -u)" -eq 0 ]; then
    echo "Please run this script as your normal desktop user, not root."
    exit 1
fi

if [ -z "${HOME:-}" ] || [ ! -d "$HOME" ]; then
    echo "Cannot determine home directory."
    exit 1
fi

# Install sensor proxy and integration packages.
echo "Installing sensor packages..."
sudo apk add \
    iio-sensor-proxy \
    iio-sensor-proxy-systemd \
    iio-sensor-proxy-udev

# Check for the accelerometer.
if [ ! -d /sys/bus/iio/devices/iio:device0 ]; then
    echo "Warning: IIO device0 not found."
    echo "Check that the MPU6050 accelerometer is detected."
else
    echo "Triggering accelerometer detection..."
    sudo udevadm trigger --action=add \
        /sys/bus/iio/devices/iio:device0
    sudo udevadm settle
fi

# Create rotation script.
mkdir -p "$HOME/.local/bin"

cat > "$HOME/.local/bin/auto-rotate" <<'ROTATE'
#!/bin/sh

# Monitor accelerometer orientation and rotate the display.

monitor-sensor | while IFS= read -r line; do
    case "$line" in
        *"Accelerometer orientation changed:"*)
            orientation=${line##*: }
            ;;
        *"Has accelerometer (orientation:"*)
            orientation=${line#*orientation: }
            orientation=${orientation%%,*}
            ;;
        *)
            continue
            ;;
    esac

    case "$orientation" in
        normal)
            rotation=normal
            ;;
        left-up)
            rotation=left
            ;;
        right-up)
            rotation=right
            ;;
        bottom-up)
            rotation=inverted
            ;;
        *)
            continue
            ;;
    esac

    xrandr --output LVDS-0 --rotate "$rotation"
done
ROTATE

chmod +x "$HOME/.local/bin/auto-rotate"

# Install XFCE autostart entry.
mkdir -p "$HOME/.config/autostart"

cat > "$HOME/.config/autostart/auto-rotate.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Automatic Screen Rotation
Comment=Rotate the display using the accelerometer
Exec=$HOME/.local/bin/auto-rotate
Terminal=false
StartupNotify=false
EOF

echo
echo "Installation complete."
echo
echo "Automatic rotation will start at the next XFCE login."
echo "You can test it now by running:"
echo
echo "  $HOME/.local/bin/auto-rotate"
echo
echo "Run that command from an XFCE terminal, not SSH."
