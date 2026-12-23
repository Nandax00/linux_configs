# Immich on atower

Immich (photos and videos) runs on `atower` with Docker Compose, in `/srv/immich`. The clients talk to
`sproxy`'s wake-proxy:

- Opening the app or uploading wakes `atower`. Uploads of any size pass the proxy as they arrive, and keep
  `atower` awake while they run.
- After an upload, Immich works for a long time: thumbnails, metadata, face recognition, smart search, video
  transcoding. The busy check `/etc/wake-proxy/busy.d/immich` (`busy-check` here) keeps `atower` awake
  while any of its job queues has work.
- Live updates (socket.io) are ignored: WebSockets do not pass the proxy yet.

Server address in the apps: `http://192.168.0.83:2283` at home, `http://sproxy:2283` over Tailscale.

Machine learning runs on the CPU; video transcoding uses the Intel graphics (VAAPI). A first import of a
large library keeps `atower` busy for many hours.

## Files

| file | where it goes |
|---|---|
| `install.sh` | runs on `atower` with sudo |
| `immich/docker-compose.yml`, `immich/example.env` | Immich's own, from the release (v4.0.1); `/srv/immich` |
| `immich/docker-compose.override.yml` | our additions: VAAPI, database on a hard drive, 3 GB limit for machine learning |
| `busy-check` | `/etc/wake-proxy/busy.d/immich` on `atower`; `install.sh` puts it there |
| `sproxy.toml` | appended to `sproxy`'s `/etc/wake-proxy.toml` |

`/srv/immich/.env` holds the generated database password; `install.sh` keeps it when run again.

## Steps

1. On `atower`, set up wake-proxy's server side first (its README). Pull this repo into `~/.config`, then install:
   ```
   ssh -t atower 'sudo sh ~/.config/atower-immich/install.sh'
   ```
2. On `sproxy`:
   ```
   ssh atower cat .config/atower-immich/sproxy.toml | ssh sproxy 'cat > immich.toml'
   ssh -t sproxy 'sudo sh -c "cat ~nandax/immich.toml >> /etc/wake-proxy.toml" && cd ~/wake-proxy && sudo ./proxy/install.sh'
   ```
3. Open `http://192.168.0.83:2283`, create the admin account. Then Account Settings, API Keys: a key named
   `wake-proxy` with the permissions `queue.read` and `job.read`, and install again with it:
   ```
   ssh -t atower 'sudo sh ~/.config/atower-immich/install.sh <api-key>'
   ```
4. Phone: the Immich app, server `http://192.168.0.83:2283` (or `http://sproxy:2283`), then turn on backup.

## Update

Download the new release's `docker-compose.yml` and `example.env` into `immich/`, read the release notes
for breaking changes, pull on `atower`, and run `install.sh` again: it pulls and restarts the containers.

## Check

- `journalctl -u wake-proxy -f` on `sproxy`: wake-ups, and `atower is busy, retrying ...: immich: ...` while
  jobs run.
- After a few days, `analyze_log.py --service immich` on `sproxy` shows what the phone app sends in the
  background; then narrow the rules in `sproxy.toml`.
