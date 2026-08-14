# Index

Navigation map. Guides tell the agent what to do; sensors check it; state remembers.

| Path | What |
|---|---|
| `AGENTS.md` | guide — rules + routing, injected into every AI tool |
| `HARNESS.md` | guide — bootstrap protocol, the four roles, done-condition, ratchet |
| `CONSTANTS.md` | guide — non-secret `@key` values |
| `setup.sh` | actuator — install on this machine |
| `.githooks/` | sensors — pre-commit (preflight) + commit-msg (attribution) |
| `scripts/` | sensors + actuators (see README table) |
| `machines/<host>/` | this machine's `AGENTS.md` (inventory) · `TODO.md` · `history.md` |
| `tools/<tool>/` | per-tool `AGENTS.md` |
| `skills/<skill>/` | per how-to `AGENTS.md` |

New leaf → minimum `AGENTS.md` (+ `history.md` for machines). New route → add a
keyword row to `AGENTS.md` → Routing.
