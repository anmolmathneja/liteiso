#!/bin/bash
# Builds a light Debian 13 live ISO. Run as root on Debian 13.
set -euo pipefail
apt-get update
apt-get install -y live-build
rm -rf work && mkdir work && cd work

lb config --distribution trixie --architectures amd64 \
  --binary-images iso-hybrid --debian-installer none \
  --archive-areas "main contrib non-free non-free-firmware" \
  --security true --updates true --apt-recommends false \
  --iso-volume LITE

mkdir -p config/package-lists config/hooks/normal
cat > config/package-lists/lite.list.chroot <<'P'
live-boot live-config live-config-systemd sudo user-setup
xserver-xorg xinit lightdm lightdm-gtk-greeter
lxde-core lxsession lxpanel pcmanfm openbox lxterminal lxappearance
lxpolkit lxinput lxrandr mousepad gvfs gvfs-backends xdg-user-dirs
firefox-esr mpv rofi
network-manager network-manager-gnome wpasupplicant
bluetooth bluez bluez-firmware blueman rfkill
pipewire-audio pipewire-alsa pavucontrol alsa-utils
arc-theme papirus-icon-theme fonts-noto-core fonts-noto-color-emoji librsvg2-common
i965-va-driver mesa-va-drivers xserver-xorg-input-libinput
firmware-linux firmware-iwlwifi firmware-realtek firmware-atheros
firmware-brcm80211 firmware-mediatek firmware-misc-nonfree firmware-sof-signed
intel-microcode ca-certificates
systemd-zram-generator unattended-upgrades
calamares calamares-settings-debian
P

I=config/includes.chroot
S=$I/etc/skel
mkdir -p $I/etc/apt/apt.conf.d $I/etc/systemd $I/etc/mpv $I/etc/lightdm \
  $I/usr/share/backgrounds $S/.config/{rofi,lxpanel/LXDE/panels,pcmanfm/LXDE,lxsession/LXDE,gtk-3.0}

printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' > $I/etc/apt/apt.conf.d/20auto-upgrades
printf '[zram0]\nzram-size = ram / 2\ncompression-algorithm = zstd\n' > $I/etc/systemd/zram-generator.conf
printf 'hwdec=auto-safe\nprofile=fast\nytdl-format=bestvideo[height<=720][vcodec^=avc]+bestaudio/best\n' > $I/etc/mpv/mpv.conf

cat > $I/usr/share/backgrounds/lite.svg <<'W'
<svg xmlns="http://www.w3.org/2000/svg" width="1366" height="768" viewBox="0 0 1366 768">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="#1b2033"/><stop offset="1" stop-color="#3b4f7a"/></linearGradient></defs>
<rect width="1366" height="768" fill="url(#g)"/>
<path d="M0 560 Q340 440 700 560 T1366 520 V768 H0Z" fill="#5294e2" opacity=".18"/>
<path d="M0 640 Q420 540 820 650 T1366 620 V768 H0Z" fill="#5294e2" opacity=".25"/>
</svg>
W

printf '[greeter]\nbackground=/usr/share/backgrounds/lite.svg\ntheme-name=Arc-Dark\nicon-theme-name=Papirus-Dark\n' > $I/etc/lightdm/lightdm-gtk-greeter.conf

cat > $S/.config/lxsession/LXDE/desktop.conf <<'C'
[Session]
window_manager=openbox-lxde
[GTK]
sNet/ThemeName=Arc-Dark
sNet/IconThemeName=Papirus-Dark
sGtk/FontName=Noto Sans 10
iXft/Antialias=1
iXft/Hinting=1
sXft/HintStyle=hintslight
C
printf '[Settings]\ngtk-theme-name=Arc-Dark\ngtk-icon-theme-name=Papirus-Dark\ngtk-font-name=Noto Sans 10\n' > $S/.config/gtk-3.0/settings.ini

cat > $S/.config/pcmanfm/LXDE/desktop-items-0.conf <<'C'
[*]
wallpaper_mode=crop
wallpaper=/usr/share/backgrounds/lite.svg
desktop_bg=#1b2033
desktop_fg=#ffffff
desktop_shadow=#000000
desktop_font=Noto Sans 10
show_trash=1
C

cat > $S/.config/rofi/config.rasi <<'C'
configuration { modi: "drun,run,window"; show-icons: true; icon-theme: "Papirus-Dark"; }
* { bg: #1e222fee; fg: #e6e9f0; ac: #5294e2; background-color: transparent; text-color: @fg; font: "Noto Sans 11"; }
window { width: 36%; background-color: @bg; border: 2px; border-color: @ac; border-radius: 10px; }
mainbox { padding: 12px; spacing: 10px; }
inputbar { padding: 8px; spacing: 8px; children: [ prompt, entry ]; }
prompt { text-color: @ac; }
listview { lines: 7; spacing: 4px; }
element { padding: 8px; spacing: 10px; border-radius: 6px; }
element selected { background-color: @ac; }
element-icon { size: 24px; }
C

cat > $S/.config/lxpanel/LXDE/panels/panel <<'C'
Global {
  edge=bottom
  align=left
  margin=0
  widthtype=percent
  width=100
  height=36
  iconsize=28
  transparent=0
  tintcolor=#1e222f
  background=0
  usefontcolor=1
  fontcolor=#e6e9f0
}
Plugin {
  type=menu
  Config {
    image=start-here
    system {
    }
    separator {
    }
    item {
      command=run
    }
    item {
      command=logout
      image=system-shutdown
    }
  }
}
Plugin {
  type=launchbar
  Config {
    Button {
      id=firefox-esr.desktop
    }
    Button {
      id=pcmanfm.desktop
    }
    Button {
      id=mpv.desktop
    }
  }
}
Plugin {
  type=taskbar
  expand=1
}
Plugin {
  type=tray
}
Plugin {
  type=volumealsa
}
Plugin {
  type=batt
}
Plugin {
  type=dclock
  Config {
    ClockFmt=%I:%M %p
  }
}
C

cat > config/hooks/normal/0100-lite.hook.chroot <<'H'
#!/bin/sh
set -e
# Window theme and rofi shortcuts (Super+D, Super+Space)
mkdir -p /etc/skel/.config/openbox /etc/skel/Desktop
for f in lxde-rc.xml rc.xml; do
  sed -e '/<theme>/,/<\/theme>/ s|<name>.*</name>|<name>Arc-Dark</name>|' \
      -e 's|</keyboard>|<keybind key="W-d"><action name="Execute"><command>rofi -show drun</command></action></keybind><keybind key="W-space"><action name="Execute"><command>rofi -show drun</command></action></keybind></keyboard>|' \
      /etc/xdg/openbox/LXDE/rc.xml > /etc/skel/.config/openbox/$f
done
cp /usr/share/applications/calamares-install-debian.desktop /etc/skel/Desktop/ || true
chmod +x /etc/skel/Desktop/*.desktop || true
systemctl enable bluetooth NetworkManager
H
chmod +x config/hooks/normal/0100-lite.hook.chroot

lb build
mv ./*.iso ../lite-amd64.iso
