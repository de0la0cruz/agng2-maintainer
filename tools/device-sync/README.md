# Device-branch sync (AGNG2 pilot)

Edgar asked on 2026-12-04 at 7:21 PM ET (t7u) for every tree to be linked to the same repo, with each device on its own named branch and everything pushed at once, so no app falls behind on any device.

## The pieces
| Piece | What it does |
|---|---|
| `device/<host>` branch | One per host: `device/studio`, `device/mini`, `device/air`, `device/box`. It's created from the host's current HEAD in a pilot clone under `~/agng2-device/<repo>`, outside `~/Desktop`, so launchd needs no Full Disk Access. |
| `post-commit` | Pushes `device/<host>` right after each commit (a normal push), then runs one sync cycle. |
| `device-sync.sh` | The agent. It runs every 60 s (launchd on the Macs, a loop on the box), on demand (`--now`), and whenever the relay reports a new push. It fetches, fast-forwards main, and brings main into the device branch: fast-forward when it can, otherwise a normal `--no-ff` merge only when that merge is clean. On a conflict it runs `git merge --abort`, writes a note to `~/.agng2-device-sync/conflicts/`, and stops that repo. |
| Promote host (Studio, `PROMOTE=1`) | Merges each `origin/device/*` into main in a persistent worktree, using a fast-forward or a clean `--no-ff` merge, and pushes main with a normal push. It never forces. |
| `relay/` | A DRAFT Cloudflare Worker with a Durable Object. A GitHub push webhook goes to `/sync/github`, and agents poll `/sync/latest` (ETag or 304). It is not deployed. |
| `install.sh <host> [--promote] [--no-push]` | Write-forward installer. It never overwrites; when it finds a different existing file, it writes the new one as `*.new` beside it. It refuses to run below the 5 GiB free floor. |

## Rules
- Zero deletions. No reset, no rebase, no force-push.
- `AG_NG_GITHUB_TOKEN` and the other token variables are unset; auth comes from the existing `gh` credential helper only.
- Mesh-managed checkouts (`~/Desktop/bot-repos/*`) stay on main under git-mesh-sync. The device branches live in the pilot clones, so the two never fight.
- Nothing here is green or live.

## Relay deployment (added 2026-12-04, 8:14 PM ET, Edgar approved at 8:07 PM ET)
- The `relay/` Worker is deployed as `agng2-sync-relay` at `https://agng2-sync-relay.edgaraiapps.workers.dev` (`/sync/github`, `/sync/latest`, `/sync/health`). The `edgaraiapps.com` zone is not on this Cloudflare account, so there is no custom route; Netlify is untouched.
- The HMAC secret lives only as the Worker secret `GITHUB_WEBHOOK_SECRET` and in the Studio Keychain (service `agng2-sync-relay`). It is never written to a repo.
- Push webhooks (push event only, JSON) are on agng2-worker, agng2-cloud-bridge, agng2-web, agng2-cloud-web and agng2-maintainer. GbotAR0's repo is not included.
- `device-sync.sh --loop` already polls `RELAY_URL/sync/latest`; set `RELAY_URL=https://agng2-sync-relay.edgaraiapps.workers.dev` in `~/.agng2-device-sync/config.env` and restart the loop to use it. Studio is wired; other hosts are pending.
- Nothing here is green or live.

- 2026-12-04 8:24 PM ET: `de0la0cruz/GbotAR0` was added to `ALLOWED_REPOS` (agng-corpus-architect left on the list) and the Worker was redeployed; a push-only webhook was added on GbotAR0 at GbotAR0's request. Nothing here is green or live.
