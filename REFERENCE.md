# AGNG2 Maintainer — Reference

## Role
Maintainer playbook. Holds instructions and checks only; the maintained codebase lives in its own repository and is referenced by name, never merged, vendored or copied.

## Pattern
Chaucer / BioLama: each app = instructions + reference + a playable card deck (`PLAY.html`) + machine-readable `TASKS.json`.

## Step catalogue
- `step-01` Read the pointer: Load rhizome.json to find the external repository by reference.
- `step-02` Check health: Run the maintained repo's own read/verify steps in its own checkout.
- `step-03` Chain-verify: Compare recorded commit hashes; never merge histories.
- `step-04` Propose: Write proposed fixes as issues or PRs in the maintained repo.
- `step-05` Log: Append the check result to this repo's maintenance log.

## Data rules
- No credentials, tokens, keys, or personal data in the repository.
- Local configuration lives in git-ignored `config.local.json`.
- Media and private files stay outside git (see `.gitignore`).

## Model
Local Ollama by default at `http://127.0.0.1:11434`; see `SOP-OllamaDefault.md`.

## Versioning
Write-forward commits; a host-side job may auto-commit every five minutes after a secret scan. No force-push.
