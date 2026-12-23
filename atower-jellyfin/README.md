# Jellyfin on atower

Jellyfin runs on `atower`, which sleeps when nobody uses it. The clients talk to `sproxy`'s wake-proxy:

- Opening the Jellyfin app on the TV or the phone wakes `atower`; the app waits a few seconds.
- A running film keeps it awake: the open stream and the app's progress reports count as activity.
- A library scan, trickplay images or any other scheduled task keeps it awake too: before suspending,
  `wake-proxy-suspend` runs the busy check `/etc/wake-proxy/busy.d/jellyfin` (`busy-check` here), which asks Jellyfin's API.
- A client can also reach `atower` directly at `http://192.168.0.84:8096` while it is awake. It cannot
  wake it, but a film it plays keeps `atower` awake through the busy check.

Server address in every app: `http://192.168.0.83:8096` at home, `http://sproxy:8096` over Tailscale.

The film passes through `sproxy`, a Raspberry Pi 3 with 100 Mbit/s Ethernet. Normal 1080p and 4K files
(up to about 40 Mbit/s) are fine; a full Blu-ray remux may stutter.

## Files

| file | where it goes |
|---|---|
| `install.sh` | runs on `atower` with sudo |
| `busy-check` | `/etc/wake-proxy/busy.d/jellyfin` on `atower`; `install.sh` puts it there |
| `sproxy.toml` | appended to `sproxy`'s `/etc/wake-proxy.toml` |

## Steps

1. Pull this repo into `~/.config` on `atower`, copy the wake-proxy repo there, then install:
   ```
   scp -r ~/tools/wake-proxy/server atower:wake-proxy/
   ssh -t atower 'sudo sh ~/.config/atower-jellyfin/install.sh'
   ```
2. On `sproxy`:
   ```
   ssh atower cat .config/atower-jellyfin/sproxy.toml | ssh sproxy 'cat > jellyfin.toml'
   ssh -t sproxy 'sudo sh -c "cat ~nandax/jellyfin.toml >> /etc/wake-proxy.toml" && cd ~/wake-proxy && sudo ./proxy/install.sh'
   ```
3. Set up Jellyfin at `http://192.168.0.83:8096`. Then Dashboard, API Keys, add one named `wake-proxy`,
   and install again with it, so the busy check sees tasks and playback, not only ffmpeg:
   ```
   ssh -t atower 'sudo sh ~/.config/atower-jellyfin/install.sh <api-key>'
   ```

## Check

- `journalctl -u wake-proxy -f` on `sproxy`: wake-ups, suspends, and `atower is busy, retrying ...: jellyfin:
  Scan Media Library 40%` while a task runs.
- `/etc/wake-proxy/busy.d/jellyfin` on `atower` prints what keeps it awake right now.
- After a few days, `analyze_log.py --service jellyfin` on `sproxy` shows whether an app left open polls
  and keeps `atower` awake; then tighten the rules in `sproxy.toml`.
