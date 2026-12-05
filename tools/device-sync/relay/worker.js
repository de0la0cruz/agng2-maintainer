// agng2-sync-relay: GitHub push webhook -> latest push per repo/branch, polled by device-sync agents.
// DRAFT (Edgar t7u 2026-12-04). Not deployed. Stores only repo, branch, commit SHA and time: no code, no tokens.
//   POST /sync/github   GitHub "push" webhook, verified with X-Hub-Signature-256 (secret GITHUB_WEBHOOK_SECRET)
//   GET  /sync/latest   {version, repos:{"owner/repo":{"refs/heads/x":{sha,at}}}}; ETag + If-None-Match -> 304
//   GET  /sync/health
// One Durable Object instance holds the state, so reads are strongly consistent (no KV propagation lag).
const enc = new TextEncoder();

async function hmacOk(secret, body, header) {
  if (!secret || !header || !header.startsWith("sha256=")) return false;
  const key = await crypto.subtle.importKey("raw", enc.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const mac = new Uint8Array(await crypto.subtle.sign("HMAC", key, enc.encode(body)));
  const want = header.slice(7);
  const got = [...mac].map((b) => b.toString(16).padStart(2, "0")).join("");
  if (got.length !== want.length) return false;
  let diff = 0;
  for (let i = 0; i < got.length; i++) diff |= got.charCodeAt(i) ^ want.charCodeAt(i);
  return diff === 0;
}

export class SyncRelay {
  constructor(state, env) { this.state = state; this.env = env; }
  async fetch(req) {
    const url = new URL(req.url);
    const cur = (await this.state.storage.get("s")) || { version: 0, repos: {} };
    if (req.method === "POST" && url.pathname === "/record") {
      const { repo, ref, sha, at } = await req.json();
      cur.repos[repo] = cur.repos[repo] || {};
      cur.repos[repo][ref] = { sha, at };
      cur.version += 1;
      await this.state.storage.put("s", cur);
      return Response.json({ ok: true, version: cur.version });
    }
    const etag = `"v${cur.version}"`;
    if (req.headers.get("if-none-match") === etag) return new Response(null, { status: 304, headers: { etag } });
    return Response.json(cur, { headers: { etag, "cache-control": "no-store" } });
  }
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const stub = env.SYNC_RELAY.get(env.SYNC_RELAY.idFromName("agng2"));
    if (url.pathname === "/sync/health") return Response.json({ ok: true, green: false, live: false });
    if (url.pathname === "/sync/latest" && req.method === "GET")
      return stub.fetch("https://relay/latest", { headers: { "if-none-match": req.headers.get("if-none-match") || "" } });
    if (url.pathname === "/sync/github" && req.method === "POST") {
      const body = await req.text();
      if (!(await hmacOk(env.GITHUB_WEBHOOK_SECRET, body, req.headers.get("x-hub-signature-256"))))
        return new Response("bad signature", { status: 401 });
      const ev = req.headers.get("x-github-event");
      if (ev === "ping") return Response.json({ ok: true, ping: true });
      if (ev !== "push") return Response.json({ ok: true, ignored: ev });
      const p = JSON.parse(body);
      const repo = p.repository && p.repository.full_name;
      const allowed = (env.ALLOWED_REPOS || "").split(",").map((s) => s.trim()).filter(Boolean);
      if (!repo || (allowed.length && !allowed.includes(repo))) return Response.json({ ok: true, ignored: repo });
      return stub.fetch("https://relay/record", {
        method: "POST",
        body: JSON.stringify({ repo, ref: p.ref, sha: p.after, at: new Date().toISOString() }),
      });
    }
    return new Response("not found", { status: 404 });
  },
};
