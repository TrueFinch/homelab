# homelab

Apps for a home server running Homedroid on an old Android phone.

## How it works

- Each app is a top-level folder with `build.sh` and `start.sh` (plus an empty `go.mod` if the deploy uses the Go runtime).
- All work happens in `main`. After every push, the [`deploy-branches`](.github/workflows/deploy-branches.yml)
  GitHub Action publishes each folder to its own `deploy-<folder>` branch (`git subtree split`).
  If a folder hasn't changed, its branch doesn't move.
- In Homedroid, create the deploy **From Git** on the `deploy-<folder>` branch with
  **Redeploy when the branch changes** checked. The phone then checks the branch every 5 minutes.
- Don't edit `deploy-*` branches by hand: they get overwritten.
- Post-build check steps live in `.homedroid/pipeline.json` in the app's folder.

Step-by-step guide: [docs/deploy.md](docs/deploy.md).

## Apps

| Folder | What | Port | Deploy branch |
|---|---|---|---|
| [`navidrome`](navidrome) | [Navidrome](https://www.navidrome.org), music streaming (Subsonic API) | 4533 | `deploy-navidrome` |

### navidrome

- Build command: `sh build.sh`. Downloads the release, verifies its sha256 and copies the database before the deploy.
- Start command: `sh start.sh`.
- To update the version, change `VERSION` and `SHA256` in [`navidrome/build.sh`](navidrome/build.sh).
- Music, the database and backups are in `/var/lib/navidrome-homelab` inside Homedroid's Alpine (outside the deploy folder).
  For uploads over SSH, `~/music` links to the music folder.
