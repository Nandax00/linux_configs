#!/bin/sh
# Immich on atower (Docker Compose) behind sproxy's wake-proxy.
# Run on atower: sudo sh install.sh [<immich-api-key>]
# Safe to run again: it keeps an existing .env (and with it the database password) and the library.
set -eu

[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
[ $# -le 1 ] || { echo "usage: sudo sh install.sh [<immich-api-key>]" >&2; exit 1; }
key=${1:-}
user=${SUDO_USER:-nandax}
here=$(cd "$(dirname "$0")" && pwd)
dir=/srv/immich

pacman -Syu --needed docker docker-compose
# Docker loads kernel modules; after a kernel upgrade they are only there for the new kernel.
[ -d "/lib/modules/$(uname -r)" ] || { echo "the kernel was upgraded: reboot, then run this again" >&2; exit 1; }
systemctl enable --now docker

install -d -m755 "$dir"
install -m644 "$here/immich/docker-compose.yml" "$here/immich/docker-compose.override.yml" "$dir/"
if [ ! -f "$dir/.env" ]; then
	password=$(tr -dc A-Za-z0-9 </dev/urandom | head -c 32)
	tz=$(timedatectl show -p Timezone --value)
	sed -e "s|^UPLOAD_LOCATION=.*|UPLOAD_LOCATION=$dir/library|" \
		-e "s|^DB_DATA_LOCATION=.*|DB_DATA_LOCATION=$dir/postgres|" \
		-e "s|^# TZ=.*|TZ=$tz|" \
		-e "s|^DB_PASSWORD=.*|DB_PASSWORD=$password|" \
		"$here/immich/example.env" | install -m600 /dev/stdin "$dir/.env"
fi

# The busy check keeps atower awake while Immich has jobs to do (thumbnails, faces, video).
install -Dm755 "$here/busy-check" /etc/wake-proxy/busy.d/immich
if [ -n "$key" ]; then
	printf '%s\n' "$key" | install -Dm640 -o root -g "$user" /dev/stdin /etc/wake-proxy/immich-api-key
fi

cd "$dir"
docker compose pull
docker compose up -d
echo "waiting for Immich to answer..."
for _ in $(seq 120); do
	curl -fsS -o /dev/null http://127.0.0.1:2283/api/server/ping && break
	sleep 2
done
docker compose ps
echo "busy check now says (empty: idle):"
runuser -u "$user" -- /etc/wake-proxy/busy.d/immich || true
