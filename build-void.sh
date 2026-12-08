#!/bin/bash
# Builds a light Void Linux (glibc, x86_64) live ISO. Run inside a Void container.
set -euo pipefail
xbps-install -Syu xbps || true
xbps-install -yu
xbps-install -y git bash tar xz
rm -rf void-work && mkdir void-work && cd void-work
git clone --depth 1 https://github.com/void-linux/void-mklive.git

I=$PWD/include
S=$I/etc/skel
mkdir -p $I/etc/mpv $I/etc/lightdm $I/usr/bin $I/usr/share/backgrounds \
  $S/Desktop $S/.config/{openbox,autostart,rofi,lxpanel/LXDE/panels,pcmanfm/LXDE,lxsession/LXDE,gtk-3.0}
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
window_manager=openbox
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


# Installer (text based)
sed "s/@@MKLIVE_VERSION@@/lite/" void-mklive/installer.sh > $I/usr/bin/void-installer
chmod 755 $I/usr/bin/void-installer
printf '[Desktop Entry]\nType=Application\nName=Install to disk\nIcon=system-software-install\nExec=lxterminal -e sudo void-installer\n' > $S/Desktop/install.desktop
chmod +x $S/Desktop/install.desktop

cat > post.sh <<'H'
#!/bin/bash
set -e
R=$1
# Sound: PipeWire
mkdir -p $R/etc/pipewire/pipewire.conf.d $R/etc/alsa/conf.d
ln -sf /usr/share/examples/wireplumber/10-wireplumber.conf $R/etc/pipewire/pipewire.conf.d/
ln -sf /usr/share/examples/pipewire/20-pipewire-pulse.conf $R/etc/pipewire/pipewire.conf.d/
ln -sf /usr/share/alsa/alsa.conf.d/50-pipewire.conf $R/etc/alsa/conf.d/
ln -sf /usr/share/alsa/alsa.conf.d/99-pipewire-default.conf $R/etc/alsa/conf.d/
cp $R/usr/share/applications/pipewire.desktop $R/etc/skel/.config/autostart/
# Window theme and rofi shortcuts
rc=$R/etc/xdg/openbox/LXDE/rc.xml
[ -f $rc ] || rc=$R/etc/xdg/openbox/rc.xml
for f in rc.xml lxde-rc.xml; do
  sed -e '/<theme>/,/<\/theme>/ s|<name>.*</name>|<name>Arc-Dark</name>|' \
      -e 's|</keyboard>|<keybind key="W-d"><action name="Execute"><command>rofi -show drun</command></action></keybind><keybind key="W-space"><action name="Execute"><command>rofi -show drun</command></action></keybind></keyboard>|' \
      $rc > $R/etc/skel/.config/openbox/$f
done
# Log in to LXDE
sed -i 's|^#\?user-session=.*|user-session=LXDE|' $R/etc/lightdm/lightdm.conf
# Firefox launcher name
[ -f $R/usr/share/applications/firefox-esr.desktop ] || \
  sed -i 's|id=firefox-esr.desktop|id=firefox.desktop|' $R/etc/skel/.config/lxpanel/LXDE/panels/panel
H
chmod +x post.sh

PKGS="void-repo-nonfree intel-ucode dialog cryptsetup lvm2 mdadm grub grub-x86_64-efi
xorg-minimal xorg-fonts xf86-input-libinput mesa-dri libva-intel-driver
lightdm lightdm-gtk3-greeter dbus elogind polkit
openbox lxde-common lxde-icon-theme lxmenu-data lxsession lxpanel pcmanfm lxterminal
lxappearance lxinput lxrandr lxtask mousepad gvfs xdg-utils xdg-user-dirs
firefox-esr mpv rofi yt-dlp
NetworkManager network-manager-applet bluez blueman
pipewire wireplumber alsa-pipewire libspa-bluetooth alsa-utils pavucontrol
arc-theme papirus-icon-theme noto-fonts-ttf noto-fonts-emoji librsvg
linux-firmware linux-firmware-intel linux-firmware-network sof-firmware zramen"

cd void-mklive
./mklive.sh -a x86_64 -r https://repo-default.voidlinux.org/current/nonfree \
  -p "$(echo $PKGS)" -S "dbus polkitd NetworkManager bluetoothd lightdm zramen" \
  -I "$I" -x "$PWD/../post.sh" -T "Lite Void" -o "$PWD/../../lite-void-amd64.iso"
