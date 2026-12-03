# SOP — Ollama Default (reference copy)

Every call to this bot's language model goes through a **local Ollama daemon** by default.

- Endpoint: `http://127.0.0.1:11434` (pin `127.0.0.1`, not `localhost`, so IPv6 `::1` never hits a different daemon).
- Health check: `curl -s http://127.0.0.1:11434/api/tags`
- Generation ping: `curl -s http://127.0.0.1:11434/api/generate -d '{"model":"<installed-model>","prompt":"ping","stream":false}'`
- Pick the largest installed model the host's RAM can hold; small hosts use 0.5B–7B models.
- Cloud models are a fallback only, used when the local daemon is down and the owner allows it.
