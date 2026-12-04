# Mesh links (AGNG2 Maintainer)

Edgar asked on 2026-12-03 at 10:06 PM ET for his repos to update together, two-way, with a discerner deciding where each change goes.

## How it works
- **Replication across hosts.** GbotAR0 `00-Olympus/tools/git-mesh-sync.sh` runs on the Studio, Mini, Air and box. It fast-forwards each linked repo, pushes clean local commits fast-forward, and parks diverged work on `mesh/<host>-<sha>`.
- **Routing across repos.** GbotAR0 `00-Olympus/tools/mesh-router.py` and `mesh-links.json` hold the discerner. Each new commit's paths and message are routed by explicit rules:
  - R0: private, Claude, secret or per-host state paths, or private names in content, are held and never routed.
  - R1: `[mesh:skip]` in the commit message keeps the change local.
  - R2: pointer and registry files are recorded in the hub pointer log.
  - R3: app code stays in its own repo.
  - R4: shared `SOP-*.md` and `LICENSE` go to every linked repo that carries the same file and was in sync.
  - R5: `[mesh:repoA,repoB]` routes a top-level doc to the named repos.
  - Anything else stays local.
- **One writer.** Only the Studio applies routes, from its existing 5-minute hook, and it commits only. git-mesh-sync does the pushing.
- **Conflicts.** A conflict stops the change and logs it. Nothing gets written.

## Linked AGNG2 public repos (pointer only, group 01-core-hubs)
- [agng2-worker](https://github.com/de0la0cruz/agng2-worker)
- [agng2-cloud-bridge](https://github.com/de0la0cruz/agng2-cloud-bridge)
- [agng2-web](https://github.com/de0la0cruz/agng2-web)
- [agng2-cloud-web](https://github.com/de0la0cruz/agng2-cloud-web)

Each one carries a `MESH-LINK.json`. The AGNG2 private corpus stays unlinked.

## Rules
Zero deletions, no force-push, no history rewrite, and no visibility changes. `AG_NG_GITHUB_TOKEN` is never read. Nothing here is green or live.
