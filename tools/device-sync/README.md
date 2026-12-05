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
