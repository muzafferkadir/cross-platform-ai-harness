# Index

Navigation map. Guides tell the agent what to do; sensors check it; state remembers.

| Path | What |
|---|---|
| `AGENTS.md` | guide — rules + routing, injected into every AI tool |
| `HARNESS.md` | guide — bootstrap protocol, the four roles, done-condition, ratchet |
| `ONBOARDING.md` | guide — generator: turn this starter into *your* harness (interview) |
| `CONSTANTS.md` | guide — non-secret `@key` values |
| `setup.sh` | actuator — install on this machine |
| `.githooks/` | sensors — pre-commit (preflight) + commit-msg (attribution) |
| `scripts/check.sh` | sensor+actuator — self-heal symlinks, hooks, ssh aliases |
| `scripts/check.ps1` | sensor+actuator — Windows: verify + self-heal ssh aliases & tools |
| `scripts/verify.sh` | sensor — shell syntax + JSON parse + symlink targets |
| `scripts/behavior-check.sh` | sensor — run each TODO's done-check (+ `--mutate` self-test) |
| `scripts/audit.sh` | sensor — periodic content scan (structure/attribution/secrets/staleness) |
| `scripts/selftest.sh` | sensor — proves the sensors themselves work (sandboxed HOME) |
| `scripts/preflight.sh` | sensor — block attribution + staged secrets, then verify |
| `scripts/commit.sh` | actuator — preflight → append history → commit (push opt-in: `--push`) |
| `scripts/new-leaf.sh` | actuator — scaffold a machine/tool/skill/project leaf from its `_template` |
| `scripts/install-ssh.sh` · `install-ssh.ps1` | actuator — sync ssh aliases from `machines/ssh-aliases.conf` |
| `scripts/inventory.sh` | read-only — evidence-backed inventory rows for a machine leaf |
| `scripts/dashboard.sh` | read-only — open tasks across all machines |
| `machines/<host>/` | `AGENTS.md` (inventory) · `TODO.md` · `history.md` |
| `machines/ssh-aliases.conf` | source of truth for managed ssh aliases |
| `tools/<tool>/` | per-tool `AGENTS.md` (worked example: `tools/claude-code`) |
| `skills/<skill>/` | per how-to `AGENTS.md` (examples: `skills/deploy`, `skills/ssh-tunnel`) |
| `projects/<project>/` | per-project `AGENTS.md` + `history.md` |

Worked examples (`machines/example-macbook` desktop, `machines/example-linux-server`
headless, `projects/example-webapp`) show a leaf filled at full richness — delete them
once you have your own. `_template/` dirs stay: `setup.sh`, `new-leaf.sh`, and
onboarding copy from them.

New leaf → minimum `AGENTS.md` (+ `history.md` for machines/projects). New route →
add a keyword row to `AGENTS.md` → Routing.
