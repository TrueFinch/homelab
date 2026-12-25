# Deploying an app to Homedroid

How to connect an app from this repository to Homedroid, and how to update it afterwards.
The examples use `navidrome`; for another app, substitute its folder name, port and data folder.

`<phone-ip>` is the phone's LAN address. `ssh homedroid` is an alias from `~/.ssh/config`.

## Where app data lives

Since version 1.3.0, Homedroid doesn't give deploys access to the SSH home folder (`/mnt/homedroid`).
Keep app data inside Alpine, in its own folder under `/var/lib`, never in `~` or in the deploy folder.

| Seen from | Navidrome data folder |
|---|---|
| The deploy (`start.sh`, `build.sh`) | `/var/lib/navidrome-homelab/data` |
| SSH | `/data/user/0/dev.homedroid/files/alpine/var/lib/navidrome-homelab/data` |

## Before pushing

This repository is public, so check what is about to be published:

```sh
git status
git ls-files                      # no .env, CLAUDE.md, .mcp.json or archives
git log -1 --format='%an <%ae>'   # the author email will be visible to everyone
```

If a token has ever been pushed, revoke it. Deleting the file in a later commit is not enough.

## First deploy from Git

A deploy created with **Upload an archive** knows nothing about Git, so Redeploy won't pull
from this repository. Recreate it once with the steps below. For a new app, skip steps 3 and 4.

1. Push `main`:

   ```sh
   git push -u origin main
   ```

2. On GitHub, open **Actions** and wait for `deploy-branches` to pass.
   The `deploy-navidrome` branch should appear, with `build.sh` and `start.sh` at its root.

3. Back up the app's data. It lives outside the deploy folder, so deleting the deploy
   shouldn't touch it, but a copy costs little:

   ```sh
   ssh homedroid 'cd /data/user/0/dev.homedroid/files/alpine/var/lib/navidrome-homelab && cp -rp data data.bak-$(date +%Y%m%d-%H%M%S)'
   ```

4. Delete the old deploy in the Homedroid dashboard. The app is down until step 5 finishes.

5. Create the new one: **New deployment → From Git**.

   | Field | Value |
   |---|---|
   | Name | `navidrome` |
   | Repository URL | `https://github.com/TrueFinch/homelab.git` (public, no token needed) |
   | Branch | `deploy-navidrome` (not `main`) |
   | Runtime | Go |
   | Build command | `sh build.sh` |
   | Start command | `sh start.sh` |
   | Port | `4533` |
   | Redeploy when the branch changes | checked |
   | Pipeline steps | empty, so `.homedroid/pipeline.json` is used |
   | Env | empty; `ALLOW_NEW_DB=1` only for a brand-new Navidrome with no database, removed after the first start |

6. Check the result:
   - The deploy is `running` in the dashboard.
   - `http://<phone-ip>:4533` opens and your existing user can log in.
   - **If Navidrome offers to create an admin, stop and don't create one.** It means the
     old database wasn't found. Check `ND_DATAFOLDER` in `navidrome/start.sh` and that
     `navidrome.db` exists in the data folder on the phone.

7. Once everything works, delete the backup from step 3.

### Grocy

A new app, so skip steps 3 and 4. The fields for step 5:

| Field | Value |
|---|---|
| Name | `grocy` |
| Repository URL | `https://github.com/TrueFinch/homelab.git` |
| Branch | `deploy-grocy` |
| Runtime | PHP (not "Detect automatically": there is no `index.php` at the root) |
| Build command | `sh build.sh` |
| Start command | `sh start.sh` |
| Port | `9283` |
| Redeploy when the branch changes | checked |
| Pipeline steps | empty |

Then open `http://<phone-ip>:9283`, log in as `admin` / `admin` and **change the password right away**.
The data is in `/var/lib/grocy-homelab` inside Alpine; from the Android shell that is
`/data/user/0/dev.homedroid/files/alpine/var/lib/grocy-homelab`. Set the currency in its `config.php` (`Setting('CURRENCY', ...)`) before entering prices.

## Updating an app

1. Edit the app's folder in `main`. For a new Navidrome version, change `VERSION` and `SHA256`
   in `navidrome/build.sh`; the hash is the `linux_arm64.tar.gz` line in the release's
   `navidrome_checksums.txt`.
2. Commit and push `main`.
3. The Action updates `deploy-navidrome`, and the phone picks it up within about 6 minutes.
   To skip the wait, press **Redeploy** in the dashboard once the Action has passed.

Never edit `deploy-*` branches by hand: the next push to `main` overwrites them.

### PHP security updates for Grocy

`grocy/build.sh` installs PHP but doesn't upgrade it, because Alpine is shared with the other apps.
PHP is upgraded together with the other Alpine packages when Homedroid updates them.
Restart the deploy afterwards, so that it runs the new version.

## Rolling back

Revert the commit in `main` and push. The old version is deployed the same way:

```sh
git revert <commit>
git push
```

Navidrome's database migrations are irreversible, so after a version upgrade the old binary
may not work with the new database. In that case also restore the copy made before the deploy:
stop the deploy, then replace all `navidrome.db*` files in the data folder with the ones from
`backups/pre-deploy/<timestamp>/` in the same folder. Remove the current `-wal` and `-shm` files
too, so they don't get mixed with the restored database.

Grocy's migrations are irreversible too. Its copies are complete single files: stop the deploy, delete
`grocy.db*` in `/var/lib/grocy-homelab` and copy `grocy.db` there from `backups/pre-deploy/<timestamp>/`,
or a `backups/nightly/grocy-<date>.db` renamed to `grocy.db`. Pictures are not included in these copies.

## Troubleshooting

| Symptom | Where to look |
|---|---|
| No `deploy-<folder>` branch | The Action log. The folder must be at the top level and contain `start.sh` |
| The branch moved, but the app wasn't redeployed | The deploy's Branch field and the Redeploy checkbox |
| The build fails | `files/logs/jobs.log` on the phone |
| The build passes, but the app doesn't start | `files/logs/deploy-<name>.log` on the phone |
| `No database at ..., not starting` | The data folder is missing or the path is wrong. Don't set `ALLOW_NEW_DB` if you had data before |
| An app lost its data after a Homedroid update | The [Homedroid release notes](https://github.com/sudiptacmd/homedroid/releases): folder access may have changed |
| `no modules specified` | The Go runtime needs a `go.mod` in the app's folder |

To read a log over SSH:

```sh
ssh homedroid 'tail -n 50 /data/user/0/dev.homedroid/files/logs/deploy-navidrome.log'
```
