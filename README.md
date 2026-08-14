# Harness Starter Kit

A minimal, **working** agent harness: the files, rules, and checks that turn a raw
AI CLI (Claude Code, Codex, Gemini, …) into a system that behaves the same way on
every machine — and catches its own mistakes.

> **Agent = Model + Harness.** The model is the engine; the harness is everything
> that makes it useful and safe. *A decent model with a great harness beats a great
> model with a bad one.*

This is not a framework you install. It is a small set of plain files you own and
grow. Read it in 5 minutes, copy it, delete what you don't need.

## The idea: four kinds of files

| Role | Lives in | When | Does |
|---|---|---|---|
| **Guide** | `.md` | before the agent acts | pushes it in the right direction (rules, routing, how-tos) |
| **Sensor** | `.sh` | after the agent acts | catches mistakes early (syntax, secrets, tests, hooks) |
| **State** | `.md` | across sessions | remembers tasks (`TODO.md`) and decisions (`history.md`) |
| **Actuator** | `.sh` | on demand | actually does / repairs things (setup, commit, self-heal) |

Guides push work forward; sensors catch it when it slips. You need both — a car
with a steering wheel but no brakes is not safer for going faster.

One **git repo** holds all of it, so every machine and every tool shares one brain.

## Structure

```
AGENTS.md            guide     — injected into every AI tool (rules + routing)
HARNESS.md           guide     — bootstrap protocol + the four roles + credits
CONSTANTS.md         guide     — non-secret @key values (IPs, ports)
INDEX.md             guide     — navigation map
setup.sh             actuator  — install on this machine (symlinks + hooks)
.githooks/
  pre-commit         sensor    — runs preflight inside this repo, passes through elsewhere
  commit-msg         sensor    — blocks AI attribution in the message (any repo, fail-open)
scripts/
  lib.sh             —         shared helpers (machine, python, links, patterns)
  check.sh           sensor+actuator — self-heal tool symlinks & hook perms (idempotent)
  preflight.sh       sensor    — block AI attribution + staged secrets, then run verify
  verify.sh          sensor    — shell syntax + JSON parse + symlink targets
  behavior-check.sh  sensor    — run each TODO's done-condition (+ --mutate self-test)
  commit.sh          actuator  — preflight → commit → append history → push
machines/<host>/     AGENTS.md (inventory) · TODO.md (tasks) · history.md (decisions)
tools/<tool>/        AGENTS.md
skills/<skill>/      AGENTS.md
```

## Quickstart

```bash
# 1. get it (or `git init` in a fresh folder and copy these files in)
git clone <your-fork-url> harness && cd harness

# 2. FIRST edit which tools receive AGENTS.md — see below
$EDITOR scripts/lib.sh          # -> bootstrap_links()

# 3. install on this machine (idempotent: symlinks + LOCAL git hooks + self-heal)
bash setup.sh

# 4. see a sensor work (acceptance test):
git commit -m "hello" --allow-empty                       # ✓ passes
printf 'x\n\nCo-Authored-By: bot <b@x>\n' | git commit -F - --allow-empty
                                                          # ✗ BLOCKED by commit-msg
```

> **Edit `bootstrap_links()` before step 3.** `scripts/lib.sh` ships with a default
> list of tool config paths (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`,
> `~/.config/opencode/AGENTS.md`). If you use different tools (Cursor, Aider, Gemini
> CLI, Copilot…), add their config paths there — otherwise `AGENTS.md` is silently
> never injected and your agent won't load the rules.

`setup.sh` uses **`--local`** `core.hooksPath` on purpose: it only guards *this*
repo. A global `core.hooksPath` guards every repo you own, which is powerful but
means each hook must early-exit when it isn't the intended repo (both hooks here do).

The **"pull first"** rule in `AGENTS.md` applies once you have a shared remote and
more than one machine; on a brand-new local repo you can ignore it.

## Grow it with the ratchet

Start with just `AGENTS.md` + one hook. Every time the agent makes a mistake you
care about, add **one** guide or sensor so it can't happen again — and delete
rules that stop earning their place. The harness tightens itself over time; every
line in a good `AGENTS.md` should trace back to something that once went wrong.

## Credits

- **Agent = Model + Harness** — Viv Trivedy
- **Guides & sensors**, computational vs inferential — Birgitta Böckeler ([martinfowler.com](https://martinfowler.com/articles/exploring-gen-ai.html))
- **Ratchet principle** and the term *harness engineering* popularized by **Addy Osmani** ([addyosmani.com](https://addyosmani.com/blog/agent-harness-engineering/))
