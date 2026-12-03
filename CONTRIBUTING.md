# Contributing to AGNG2 Maintainer

This is an open-source project and **peer review is welcome**.

1. Open an **Issue** to report a bug, question a design choice, or propose a feature.
2. Fork, branch, and open a **Pull Request**. Keep PRs small and explain the why.
3. Ground rules the maintainer enforces:
   - **Write-forward**: add, don't rewrite history; no force-push to `main`.
   - **No secrets, tokens, keys or personal data** in any commit. PRs that add them are closed.
   - Keep the app **instruction-and-reference based and playable**: update `INSTRUCTIONS.md`, `REFERENCE.md`, `TASKS.json` and `PLAY.html` together.
   - Regenerate `SHA256SUMS` (`shasum -a 256` over tracked files except itself).
4. Be kind and specific in review.

By contributing you agree your contribution is licensed under the MIT License.
