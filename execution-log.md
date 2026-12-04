

### 2026-12-03T16:44:32-05:00 — run.exe play 
- app: agng2-maintainer | model: qwen2.5:7b-instruct | host: http://127.0.0.1:11434 | status: OK | secs: 5.8

> 1. **Read the pointer** — Load `rhizome.json` to find the external repository by reference.
> 2. **Check health** — Run the maintained repo's own read/verify steps in its own checkout.
> 3. **Chain-verify** — Compare recorded commit hashes; never merge histories.
> 4. **Propose** — Write proposed fixes as issues or PRs in the maintained repo.
> 5. **Log** — Append the check result to this repo's maintenance log.
> 
> **Gates and Stop-Conditions**:
> - Ensure the local Ollama daemon is running at `http://127.0.0.1:11434` (refer to `SOP-OllamaDefault.md` if necessary).
> - Verify that `rhizome.json` contains the necessary references to the external repository.
> - Confirm that the maintained repository's own read/verify steps can be run independently.
> - Ensure that commit hashes can be compared accurately.
> - Ensure that the check result can be appended to the maintenance log without overwriting existing entries.
> 
> **Read-Back Evidence**:
> - The `rhizome.json` file has been loaded successfully.
> - The maintained repository's read/verify steps have been executed and passed.
> - The commit hashes have been compared and no discrepancies were found.
> - Proposed fixes have been documented in issues or PRs in the maintained repository.
> - The check result has been appended to the maintenance log.
> 
> **Next Steps**:
> - Open `PLAY.html` in a browser to verify the sequence and ensure all steps are correctly followed.
> - Proceed with the next task, which is to open `PLAY.html` and walk through the sequence as defined.
