# Agent Rules

This file is symlinked into every AI CLI's config path, so all tools load the same
rules at startup. It is the top of the harness — the primary **guide**.

Keep it short. Every rule here should trace back to a real mistake (the ratchet).

## Rules

- **Pull first.** Run `git pull` before changing anything.
- **No secrets in the repo.** Tokens/keys live in a secrets manager. Only non-secret
  `@key` values (IPs, ports) go in `CONSTANTS.md`.
- **No AI attribution** in commits or code — no co-author trailers, no `@author`
  line naming a model. All work is attributed to the human author. (The `commit-msg`
  sensor enforces this.)
- **Config is repo-canonical.** If a tool/service has config, keep a snapshot here
  with secrets as placeholders. Update the repo snapshot first, then apply to runtime.
- **Ask before irreversible or outward-facing actions** (deploys, deletes, sending).

## Bootstrap

When the user says **"start"** / **"bootstrap"**, follow `HARNESS.md` → Bootstrap
Protocol, in order.

## Routing

Match the task, read that leaf's `AGENTS.md`, then act. Full map in `INDEX.md`.

| Keyword | Read |
|---|---|
| machine, inventory, ssh, install status | `machines/<machine>/AGENTS.md` |
| a specific AI tool / CLI | `tools/<tool>/AGENTS.md` |
| how-to (docker, deploy, db, …) | `skills/<skill>/AGENTS.md` |
| a project | `projects/<project>/AGENTS.md` |

Rule of thumb: before making a decision, find the canonical file first. If a change
touches several areas, cross-link them.
