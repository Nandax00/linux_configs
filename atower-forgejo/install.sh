#!/bin/sh
# Forgejo (issue tracker + Actions) and a host-mode forgejo-runner on atower.
# Run on atower: sudo sh install.sh <admin-user> <admin-email>
# Safe to run again: it keeps an existing app.ini, admin user and runner.
set -eu

[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
[ $# = 2 ] || { echo "usage: sudo sh install.sh <admin-user> <admin-email>" >&2; exit 1; }
admin=$1 email=$2
here=$(cd "$(dirname "$0")" && pwd)
ini=/etc/forgejo/app.ini
fj() { runuser -u forgejo -- forgejo --config "$ini" --work-path /var/lib/forgejo "$@"; }

# polkit: lets the runner's jobs take a sleep inhibitor lock without root.
pacman -Syu --needed forgejo forgejo-runner polkit

# Godot for the tests, from the copy in the invoking user's home.
src=$(getent passwd "${SUDO_USER:-nandax}" | cut -d: -f6)/.local/opt/godot-4.7
install -Dm755 "$src/Godot_v4.7-stable_linux.x86_64" /opt/godot-4.7/Godot_v4.7-stable_linux.x86_64
ln -sf /opt/godot-4.7/Godot_v4.7-stable_linux.x86_64 /usr/local/bin/godot4.7

if ! grep -q '^INSTALL_LOCK *= *true' "$ini" 2>/dev/null; then
	cp "$ini" "$ini.pacman" 2>/dev/null || true
	sed -e "s|@SECRET_KEY@|$(forgejo generate secret SECRET_KEY)|" \
		-e "s|@INTERNAL_TOKEN@|$(forgejo generate secret INTERNAL_TOKEN)|" \
		-e "s|@JWT_SECRET@|$(forgejo generate secret JWT_SECRET)|" \
		"$here/app.ini.in" > "$ini"
	chown root:forgejo "$ini"
	chmod 660 "$ini"
fi

systemctl enable --now forgejo
for _ in $(seq 60); do
	curl -fsS -o /dev/null http://127.0.0.1:3000/api/healthz && break
	sleep 1
done

if ! fj admin user list --admin | awk 'NR>1 {print $2}' | grep -qx "$admin"; then
	fj admin user create --admin --username "$admin" --email "$email" --random-password \
		--must-change-password
fi

install -Dm644 "$here/50-forgejo-runner-inhibit.rules" /etc/polkit-1/rules.d/50-forgejo-runner-inhibit.rules

if [ ! -f /var/lib/forgejo-runner/.runner ]; then
	token=$(fj actions generate-runner-token)
	(cd /var/lib/forgejo-runner && runuser -u forgejo-runner -- forgejo-runner register --no-interactive \
		--instance http://127.0.0.1:3000 --token "$token" --name atower --labels atower:host)
fi
systemctl enable --now forgejo-runner

systemctl --no-pager --lines=0 status forgejo forgejo-runner
echo "Forgejo: http://127.0.0.1:3000 (from outside: http://sproxy:3000 once wake-proxy has the service)"
