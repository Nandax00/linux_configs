# Linux Files

Clone this repository to /home/nandax/.config. Tracks many important
configuration files. Only a few has to be linked to other places, many are
already in the right location.

## General recommendations on fresh install

### Networking setup

```bash
# Check name of wired/wireless interface
ip a
# Wired
sudo systemctl start dhcpcd@<interface>
# Wireless, NOTE: Do in the installer, so that the laptop has internet connection
pacman -S iwd
sudo systemctl start iwd
```

### Yay

```bash
pacman -S --needed git base-devel
git clone https://aur.archlinux.org/yay.git
cd yay
makepkg -si
```

### Dependencies of various tools

```bash
yay -S dhcpcd sshd iftop pipewire pipewire-alsa pipewire-pulse\
    pipewire-media-session alsa-utils
# sway and Wayland deps
#   Basic
yay -S sway sysstat i2c-tools wl-clipboard xdg-desktop-portal-wlr\
    xdg-desktop-portal xorg-xwayland swaylock swaybg swaync swayimg wmenu foot\
    polkit wayvnc nwg-look
#   Sway customization: custom status bar, launcher
yay -S waybar playerctl bemenu brightnessctl
#   Sway user services
yay -S kanshi swayidle
#   Wayland screen grab
yay -S slurp grim swappy
# zsh
yay -S zsh-completions zsh-syntax-highlighting
# alacritty
yay -S alacritty ttf-fira-mono
```

Install GPU drivers based on [Xorg ArchWiki](https://wiki.archlinux.org/title/Xorg#Driver_installation)

## Zsh

```bash
chsh -s /usr/bin/zsh
```

## Sway

Set up [sway-specific daemons](https://wiki.archlinux.org/title/Sway#Manage_Sway-specific_daemons_with_systemd).

Sway can be started via:

```bash
sway
```

### Set up kanshi to automatically manage multiple display configs

Create a config file at ~/.config/kanshi/config, it can contain the separate
configs like so:
```bash
profile {
    output eDP-1
    output HDMI-A-2
}
profile {
    ...
}
...
```
the `output` commands are all calls to sway-output, so all the arguments are
supported, such as scale.

#### Optionally set up a kanshi service

Follow the [instructions on ArchWiki](https://wiki.archlinux.org/title/Kanshi#Manage_kanshi_with_systemd).

```bash
systemctl --user enable kanshi
systemctl --user start kanshi
```

### Set up swayidle service to manage idle logic

```bash
systemctl --user enable swayidle.service
systemctl --user start swayidle.service
```

### Set up sleep-lock service to lock the screen before suspend

Separate from swayidle, so it keeps working when the idle timers are stopped.

```bash
systemctl --user enable --now sleep-lock.service
```

## NeoVim

### Install dependencies

```bash
yay -S python-pip python-jedi jedi-language-server npm lazygit difftastic
```

### Create directory structure for nvim

```bash
mkdir -p ~/.config/nvim/lua/plugins
```

## Link configs

```bash
ln -s /home/nandax/.config/other/.gitconfig /home/nandax/.gitconfig
ln -s /home/nandax/.config/other/.zshrc /home/nandax/.zshrc
ln -s /home/nandax/.config/other/.zprofile /home/nandax/.zprofile
```

## Firefox Color theme

`firefox-color/storage.json` is the Firefox Color extension's `storage.local`
(the theme), dumped from its IndexedDB with `firefox-color/dump_theme.py`.
The raw sqlite is not portable (the extension's directory UUID differs per machine).

Dump again after changing the theme:
```bash
python3 -I ~/.config/firefox-color/dump_theme.py \
    ~/.mozilla/firefox/*.default-release/storage/default/moz-extension+++<uuid>*/idb/3647222921wleabcEoxlt-eengsairo.sqlite \
    > ~/.config/firefox-color/storage.json
```
(`<uuid>`: the `FirefoxColor@mozilla.com` entry of `extensions.webextensions.uuids` in `prefs.js`.)

Restore on a new machine: install Firefox Color, open `about:debugging#/runtime/this-firefox`,
click Inspect at Firefox Color, and in the console run
`browser.storage.local.set(<contents of storage.json>)`, then restart Firefox.

## HLAP-specific

Dell Precision 5680, Intel GPU. Laptop extras on top of the common setup:

```bash
yay -S tlp bluez bluez-utils blueman libnotify intel-media-driver vulkan-intel libva-utils
sudo systemctl enable --now bluetooth.service tlp.service
# TLP manages radio state itself
sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket
# TLP overrides (platform profile, 75-80% charge thresholds)
sudo ln -s /home/nandax/.config/tlp/hlap.conf /etc/tlp.d/10-hlap.conf
sudo tlp start
# Low battery notification (15%) and suspend (5%)
systemctl --user enable battery-watch.timer
```
