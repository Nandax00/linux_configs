#!/bin/sh
# After Forgejo's web install: fixes the URL, adds what the CI needs, registers the runner.
# Run on atower: sudo sh ~/.config/atower-forgejo/finish.sh   (safe to run again)
set -eu
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
ini=/etc/forgejo/app.ini
url=http://192.168.0.84:3000/

sed -i -e "s|^ROOT_URL *=.*|ROOT_URL = $url|" -e "s|^DOMAIN *=.*|DOMAIN = 192.168.0.84|" "$ini"
# atower sleeps after 5 idle minutes: the mirror must sync sooner than the default 10.
grep -q '^\[mirror\]' "$ini" || printf '\n[mirror]\nMIN_INTERVAL = 1m\nDEFAULT_INTERVAL = 1m\n' >> "$ini"
grep -q '^\[cron.update_mirrors\]' "$ini" || printf '\n[cron.update_mirrors]\nSCHEDULE = @every 1m\n' >> "$ini"
systemctl restart forgejo

install -Dm644 "$here/50-forgejo-runner-inhibit.rules" /etc/polkit-1/rules.d/50-forgejo-runner-inhibit.rules
src=$(getent passwd "${SUDO_USER:-nandax}" | cut -d: -f6)/.local/opt/godot-4.7
install -Dm755 "$src/Godot_v4.7-stable_linux.x86_64" /opt/godot-4.7/Godot_v4.7-stable_linux.x86_64

for _ in $(seq 60); do
	curl -fsS -o /dev/null http://127.0.0.1:3000/api/healthz && break
	sleep 1
done
if [ ! -f /var/lib/forgejo-runner/.runner ]; then
	token=$(runuser -u forgejo -- forgejo --config "$ini" --work-path /var/lib/forgejo actions generate-runner-token)
	(cd /var/lib/forgejo-runner && runuser -u forgejo-runner -- forgejo-runner register --no-interactive \
		--instance http://127.0.0.1:3000 --token "$token" --name atower --labels atower:host)
fi
systemctl enable --now forgejo-runner
grep -E '^(ROOT_URL|DOMAIN|HTTP_PORT|DB_TYPE|DISABLE_REGISTRATION|REQUIRE_SIGNIN_VIEW|ENABLED)' "$ini"
systemctl is-active forgejo forgejo-runner
