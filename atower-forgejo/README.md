# Forgejo és CI az atoweren

Az `atower` gépen Forgejo fut: issue tracker és CI (Forgejo Actions). A PR-ok a GitHubon maradnak.

1. A Forgejo tükörként áthúzza a `HalalUr/godot` repót a GitHubról, percenként.
2. Egy új commit elindítja a `.forgejo/workflows/ci.yml` workflow-t (`ci.yml` itt a vázlat). A
   `forgejo-runner` közvetlenül a gépen futtatja, Docker nélkül: `sh tests/run_tests.sh --suite quick`.
3. A workflow utolsó lépése a GitHub PR-ba írja az eredményt, „atower CI" néven: zöld pipa vagy piros X,
   link a Forgejo naplójára.
4. A `sproxy` watch-a figyeli a GitHubot, és ha új commit jön egy PR-ba vagy a mainre, felébreszti az
   `atower`-t. Teszt közben a futás sleep-zárat tart (`systemd-inhibit`), így a gép nem alszik el.
5. A webes felület a wake-proxyn át érhető el: `http://sproxy:3000`, a helyi hálón és Tailscale-en.

## Fájlok

| fájl | hova kerül |
|---|---|
| `install.sh` | az `atower`-en fut, sudóval |
| `app.ini.in` | ebből lesz a `/etc/forgejo/app.ini` (a titkokat az `install.sh` generálja) |
| `50-forgejo-runner-inhibit.rules` | polkit-szabály: a runner sleep-zárat vehet root nélkül |
| `ci.yml` | a dawnafter repo `.forgejo/workflows/ci.yml` fájlja lesz |
| `sproxy.toml` | a `sproxy` `/etc/wake-proxy.toml` fájljának végére |

## Lépések

1. **Telepítés az `atower`-en** (a Godot 4.7 már ott van a `~/.local/opt/godot-4.7` alatt):
   ```
   ssh -t atower 'sudo sh ~/.config/atower-forgejo/install.sh <felhasználónév> <email>'
   ```
   A végén kiírja az admin ideiglenes jelszavát, az első belépéskor le kell cserélni.
2. **GitHub-token** (fine-grained). A repó HalalUr-é, ezért neki kell létrehoznia, vagy a te kérésedet
   jóváhagynia. Csak a `HalalUr/godot` repóra:
   - **A:** `Contents: read`, `Pull requests: read`. Ez kell a tükörhöz és a `sproxy` watch-ához.
   - **B:** `Commit statuses: write`. Ez kell a CI eredményének visszaírásához.
   Egyik token sem kerül fájlba a repóban.
3. **Tükör a Forgejóban:** Új migráció → GitHub, URL `https://github.com/HalalUr/godot`, az A token,
   „Tükör" bepipálva, csak a git-adat (issue-k nem). A tükör beállításaiban: Actions bekapcsolva, és
   titokként `GH_STATUS_TOKEN` = a B token.
4. **A `sproxy`-n:**
   ```
   sudo install -D -o wake-proxy -m600 /dev/stdin /etc/wake-proxy/github-token   # az A token, Ctrl-D
   ```
   A `sproxy.toml` blokkjai a `/etc/wake-proxy.toml` végére, aztán `cd ~/wake-proxy && sudo ./proxy/install.sh`.
5. **A workflow** a dawnafter repóba: PR-ral, `.forgejo/workflows/ci.yml`.
6. **Címkék** a Forgejóban (kizáró csoportok):
   - `szint/nyers`, `szint/elmegy`, `szint/jó`, `szint/fasza`;
   - `munka/Feature`, `munka/Dúsítás`, `munka/Artisan`, `munka/Szöveg és hang`, `munka/Finomítás`,
     `munka/Juice`, `munka/Balansz`, `munka/Érthetőség`, `munka/Bugfix`, `munka/Alapozás`,
     `munka/Playtest`, `munka/Kiadás`, `munka/Marketing`.

## Nyitott kérdések, a telepítés után próbával

- **A tükör frissülése elindítja-e a `push` workflow-t?** A források ellentmondanak egymásnak. Egy
  felhasználó szerint a Forgejo 15-ön elindult
  ([norvia-sandbox #1033](https://github.com/congruent-it/norvia-sandbox/pull/1033)), mások szerint
  tükrön soha ([erfi.dev](https://erfi.dev/guides/porting-github-actions-to-forgejo/)). A Gitea szerint
  nem is kéne ([gitea #32412](https://github.com/go-gitea/gitea/issues/32412)). Ha nem indul el:
  időzített workflow, ami a GitHubot kérdezi.
- **A forkból jövő PR-ok.** A tükör az ágakat hozza át; hogy a GitHub `refs/pull/*` refjeit is, az kérdés.
  Ha nem, a fork tükre is kell, vagy a PR-ágak az upstreambe kerülnek.
- **A 15 tesztet, ami csak kötegben bukik** (a `docs/TODO.md` listája), a quick suite is futtatja: amíg
  nincsenek kijavítva, a CI néha alaptalanul piros.
