# sproxy

Configuration of `sproxy`, a Raspberry Pi 3 that runs [wake-proxy](https://github.com/Nandax00/wake-proxy) in
front of `atower`. The checkout is `~/.config`. This branch has only what `sproxy` uses, so it shares no
history with `master`.

`wake-proxy/wake-proxy.toml` is the live configuration; `/etc/wake-proxy.toml` is a symlink to it. After an
edit, apply it and commit:

```
cd ~/wake-proxy && sudo ./proxy/install.sh
```

The installer checks the file first and leaves the running proxy alone if it has a mistake.

## Set up again on a new machine

1. Check out this branch as `~/.config` and wake-proxy as `~/wake-proxy`, install `python3-aiohttp`.
2. Link the configuration and install:
   ```
   sudo ln -s ~/.config/wake-proxy/wake-proxy.toml /etc/wake-proxy.toml
   cd ~/wake-proxy && sudo ./proxy/install.sh
   ```
3. Two things are not in this repo, because they are secret:
   - The GitHub token for the watches. Paste it into:
     `sudo install -D -o wake-proxy -m600 /dev/stdin /etc/wake-proxy/github-token`
   - The SSH key that suspends `atower`. The installer creates a new one and prints the line for
     `~/.ssh/authorized_keys` on `atower`; replace the old line there.
