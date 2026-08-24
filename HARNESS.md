# Harness — Protocol & System

`AGENTS.md` is short on purpose. This file explains how the harness runs and how it's
built.

## Bootstrap Protocol ("start")

Do these in order. Stop and tell the user on the first real failure.

1. `git status` — if the tree is dirty, stop and say so.
2. `git pull` — sync the repo.
3. `bash scripts/check.sh` — repair tool symlinks, hook permissions, ssh aliases.
4. Detect the machine → read `machines/<machine>/AGENTS.md`.
5. Read the active tool's `tools/<tool>/AGENTS.md`.
6. For each open item in `machines/<machine>/TODO.md`, run its **done-check**. It
   passes → tick it off and note the evidence. It fails → do the task.
7. `bash scripts/audit.sh due` — if it says DUE, ask the user before running the full
   audit. (It's a gate, so you don't audit every session.)

No leaf for this machine yet? Follow `ONBOARDING.md` first. It builds the leaves;
this protocol takes over from the next session.

## The four file roles

| Role | Lives in | When | Examples in this kit |
|---|---|---|---|
| **Guide** | `.md` | before (points the way) | `AGENTS.md`, `HARNESS.md`, `skills/*` |
| **State** | `.md` | remembers | `TODO.md` (tasks), `history.md` (decisions) |
| **Sensor** | `.sh` | after (checks the work) | `preflight.sh`, `verify.sh`, `behavior-check.sh`, `audit.sh`, hooks |
| **Actuator** | `.sh` | does / repairs | `setup.sh`, `commit.sh`, `new-leaf.sh`, `install-ssh.sh` — and `check.sh` (which also senses) |

`dashboard.sh` is read-only: it shows what each machine still has open, so one host
doesn't forget a task another one queued for it.

Guides help you get it right the first time. Sensors tell you whether you actually
did. Guides alone: you never know if a rule fired. Sensors alone: the agent keeps
making the same mistake. You want both.

## Computational vs inferential

- **Computational** — cheap and exact: syntax checks, tests, hooks, scripts. Run
  these first and catch what you can before spending model tokens.
- **Inferential** — the model's judgment: the conventions in `AGENTS.md`, review
  agents.

`check.sh` is both: it measures state (sensor) and fixes it (actuator).

## The ratchet principle

Turn every repeated or risky mistake into a guide or sensor, and drop rules that stop
earning their keep. The harness gets tighter over time instead of rotting:

```
mistake happens → a sensor would have caught it → add the sensor →
it can't happen quietly again → write the decision in history.md
```

## The done-check

Every TODO carries a shell command that proves it's finished:

```
## give every machine an SSH alias
done-check: `ssh -G myhost >/dev/null 2>&1`
- [ ]
```

`behavior-check.sh` runs them. `[x]` but the command fails = regression. `[ ]` but it
passes = already done.

You can add a `mutate:` line naming the path the check depends on:

```
## clone the dotfiles repo
done-check: `test -d "$HOME/dotfiles/.git"`
mutate: `$HOME/dotfiles/.git`
- [ ]
```

`behavior-check.sh --mutate` moves that path aside, reruns the check, and expects it
to FAIL. If it still passes, the check is a **dead test**: it can only ever say "ok",
so it proves nothing. (The move is one same-folder `mv` with a restore trap, so an
interrupt can't lose your file.) This is the sensor that tests the sensors.

## File naming

`AGENTS.md`, `HARNESS.md`, `TODO.md`, `INDEX.md`, `CONSTANTS.md` are UPPERCASE.
Everything else is lower-kebab-case.

## Credits

Agent = Model + Harness (Viv Trivedy) · guides/sensors + computational/inferential
(Birgitta Böckeler, martinfowler.com) · ratchet principle and the term *harness
engineering* popularized by Addy Osmani.
