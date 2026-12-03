# AGNG2 Maintainer

A clean maintainer framework plus a rhizomic pointer to the AGNG2 codebase: reference only, zero shared history.

Part of Edgar de la Cruz's open bot family, built on the **Chaucer / BioLama pattern**: every app is
instruction-and-reference based and *playable* — open `PLAY.html` in any browser (fully offline) and step through it.

## Open for peer review
This repository is **public** and open for review. Issues and pull requests are welcome from anyone — see
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Files
| File | Purpose |
|---|---|
| `INSTRUCTIONS.md` | How to run the bot, step by step |
| `REFERENCE.md` | Role, rules, data model, glossary |
| `PLAY.html` | Standalone offline playable BioLama walkthrough |
| `TASKS.json` | Machine-readable steps and open tasks |
| `SOP-OllamaDefault.md` | Local model default: `http://127.0.0.1:11434` |
| `CONTRIBUTING.md` | Peer-review guide |
| `SHA256SUMS` | Integrity list for every tracked file |

## Principles
- Write-forward only: append, never rewrite or delete history.
- Local-first: model calls go to a local Ollama daemon by default.
- No secrets and no personal data ever live in this repo.

## License
MIT — see [`LICENSE`](LICENSE).
