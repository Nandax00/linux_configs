#!/bin/sh
# Jellyfin on atower behind sproxy's wake-proxy.
# Run on atower: sudo sh install.sh [<jellyfin-api-key>]
# Needs the jellyfin-server package and ~/wake-proxy. Safe to run again.
set -eu

[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
[ $# -le 1 ] || { echo "usage: sudo sh install.sh [<jellyfin-api-key>]" >&2; exit 1; }
key=${1:-}
user=${SUDO_USER:-nandax}
home=$(getent passwd "$user" | cut -d: -f6)
here=$(cd "$(dirname "$0")" && pwd)
iface=enp1s0

# The suspend command with busy checks, and the one for Jellyfin.
sh "$home/wake-proxy/server/install.sh" "$iface" "$user"
install -Dm755 "$here/busy-check" /etc/wake-proxy/busy.d/jellyfin
if [ -n "$key" ]; then
	printf '%s\n' "$key" | install -Dm640 -o root -g "$user" /dev/stdin /etc/wake-proxy/jellyfin-api-key
fi

install -d -o "$user" -g "$user" /srv/movies /srv/shows
# Jellyfin saves downloaded subtitles next to the video, so it needs write access. The default ACL
# passes it on to whatever is copied in later; copy without -p (rsync -rtv, not -a), or rsync's chmod
# takes the write access away again.
setfacl -R -m u:jellyfin:rwX -m d:u:jellyfin:rwX /srv/movies /srv/shows
usermod -aG render jellyfin
systemctl enable --now jellyfin

echo "busy check now says (empty: idle):"
runuser -u "$user" -- /etc/wake-proxy/busy.d/jellyfin || true
