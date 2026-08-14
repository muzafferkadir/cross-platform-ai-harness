# Harness — Protocol & System

The rulebook (`AGENTS.md`) is short on purpose. This file explains how the harness
runs and how it is built.

## Bootstrap Protocol ("start")

Run in order; stop and report on the first hard failure.

1. `git status` — if the tree is dirty, stop and tell the user.
2. `git pull` — sync the repo.
3. `bash scripts/check.sh` — self-heal tool symlinks and hook permissions.
4. Detect the machine → read `machines/<machine>/AGENTS.md`.
5. Read the active tool's `tools/<tool>/AGENTS.md`.
6. For each open item in `machines/<machine>/TODO.md`, run its **done-condition**.
   Pass → check it off and record evidence. Fail → do the task.
7. Freshness check — if context looks stale, ask the user before a deep audit.

## The four file roles

| Role | Lives in | Direction | Examples in this kit |
|---|---|---|---|
| **Guide** | `.md` | feed-forward (before) | `AGENTS.md`, `HARNESS.md`, `skills/*` |
| **State** | `.md` | memory | `TODO.md` (task contract), `history.md` (decisions) |
| **Sensor** | `.sh` | feedback (after) | `preflight.sh`, `verify.sh`, `behavior-check.sh`, hooks |
| **Actuator** | `.sh` | do / repair | `setup.sh`, `commit.sh` — and `check.sh` (also senses) |

Guides raise the odds of getting it right the first time. Sensors tell you whether
it actually worked. With only guides you never know if a rule fired; with only
sensors the agent repeats the same mistake. You need both.

## Computational vs inferential

- **Computational** — cheap, deterministic: syntax checks, linters, tests, hooks,
  scripts. Run these *first*; catch what you can before spending model tokens.
- **Inferential** — model judgment: `AGENTS.md` conventions, review/eval agents.

`check.sh` is a **hybrid**: it measures state (sensor) *and* repairs it (actuator).

## The ratchet principle

Every recurring or risky mistake becomes a permanent guide or sensor; rules that
stop earning their place are removed. The harness tightens over time rather than
rotting. Example lifecycle:

```
mistake happens → a sensor would have caught it → add the sensor →
it can never happen silently again → record the decision in history.md
```

## The done-condition

Each TODO carries a shell command that proves it is finished:

```
## give every machine an SSH alias
done-check: `ssh -G myhost >/dev/null 2>&1`
- [ ]
```

`behavior-check.sh` runs these. `[x]` but the command fails = regression; `[ ]` but
it passes = already done.

Add an optional `mutate:` line naming the path the check depends on:

```
## clone the dotfiles repo
done-check: `test -d "$HOME/dotfiles/.git"`
mutate: `$HOME/dotfiles/.git`
- [ ]
```

`behavior-check.sh --mutate` then moves that path aside, reruns the done-check, and
expects it to FAIL. If it still passes, the check is a **dead test** — it can only
ever say "ok" and proves nothing. (The move is a single same-directory `mv` with a
restore trap, so an interrupt can't lose the file.) This is the sensor that tests
the sensors.

## File naming

`AGENTS.md`, `HARNESS.md`, `TODO.md`, `INDEX.md`, `CONSTANTS.md` are UPPERCASE.
Everything else is lower-kebab-case.

## Credits

Agent = Model + Harness (Viv Trivedy) · guides/sensors + computational/inferential
(Birgitta Böckeler, martinfowler.com) · ratchet principle + the term *harness
engineering* popularized by Addy Osmani.
