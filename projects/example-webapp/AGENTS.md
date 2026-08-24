# Project: example-webapp

A worked example of a project leaf. Delete it once you have your own; copy
`projects/_template` for a new one.

- **What:** a small CRUD web app — the kind of personal project worth giving the
  agent standing context on so you don't re-explain it each session.
- **Stack:** TypeScript, Next.js, Postgres · hosted on a PaaS
- **Repo:** `~/dev/example-webapp` · **Deploy target:** PaaS (push to `main` → CI deploy)

## Dev workflow

- Run locally: `npm install && npm run dev` (don't auto-start it — give the command).
- Tests: `npm test`. Type-check: `npm run typecheck` — run before every PR.
- Branch off `main`; open a PR; CI must be green before merge.
- Env vars are set in the PaaS dashboard; names are in `.env.example`, values are secret.

## Gotchas

- DB migrations (`npm run migrate`) run automatically on deploy — never edit an
  already-shipped migration; add a new one.
- The image upload path expects object storage, not the local disk; local dev uses a
  stub bucket.
