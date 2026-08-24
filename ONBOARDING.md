# Onboarding — turn this starter into *your* harness

This kit ships with **generic examples**, not anyone's real setup. That's on purpose:
your machines, tools, and projects aren't like anyone else's, and a harness full of
someone else's data would be wrong for you and would leak theirs.

So this file is a **generator**. Hand the repo to an AI agent (Claude Code, Codex, …)
and say:

> **"Read ONBOARDING.md and onboard me."**

The agent runs the interview below, fills in the leaves from the templates, and checks
its own work — so you don't explain your setup rule by rule. You can also just follow
the steps yourself; they're written for a human too.

---

## Privacy boundary — read this first

Once you onboard, this repo holds **your** inventory: hostnames, LAN/VPN addresses,
usernames, project notes. That's personal data. This *starter* is public; **your copy
must not be.**

- Use a **private** repo (a private fork, or a `git remote` to a private remote), or
  keep it **local** with no remote at all.
- Secrets never go in the repo — only placeholders. `preflight.sh` blocks a staged
  `.env`; `audit.sh` scans for key-shaped strings. They're a safety net, not a reason
  to get careless.
- `commit.sh` commits **locally** and never pushes on its own. Push is opt-in
  (`--push`). Check the diff and confirm the remote is private before you push.

---

## For the agent: how to onboard

Do these in order. **Never invent inventory** — a version or tool goes in a file only
after a real command printed it. Secrets are always placeholders. Keep answers short;
this is a rulebook, not an essay.

### 1. Install on this machine

```bash
bash setup.sh
```

This makes `machines/<this-host>/` from `machines/_template/`, turns on the local git
hooks, and symlinks `AGENTS.md` into each AI tool's config. It auto-detects your
installed tools; if it lists one you don't use, or misses one you do, see the
`bootstrap_links()` note in `README.md`.

### 2. Interview the user — one topic at a time

Ask, then write the answer into the right leaf. Don't ask everything at once. To make
a leaf, scaffold it instead of copying by hand:

```bash
bash scripts/new-leaf.sh machine <host>     # or: tool | skill | project
```

It copies the right `_template`, fills in the name, and prints the routing row to add.
Then edit the file with the real details from the interview.

**Machines.** "Which computers/servers do you use with AI tools?" For each: role
(daily driver, build box, always-on server…), OS, and how you reach it (`ssh <alias>`).
Fill the inventory table by running `bash scripts/inventory.sh` and pasting its rows —
it runs the real commands, so a version only lands because a command printed it. Never
type one from memory.

**Tools.** "Which AI CLIs/IDEs do you use?" For each: config path, model/endpoint,
launch command, and anything the agent should know when that tool is active. See
`tools/claude-code` for a worked example. If a tool isn't auto-detected, add it (see
the `bootstrap_links()` note in `README.md`).

**Skills.** "Any steps you re-explain a lot?" (deploy, DB migration, ssh tunnel,
release…). One leaf each — see `skills/deploy` and `skills/ssh-tunnel` for the shape.

**Projects.** "Any personal projects the agent should know about?" For each: what it
is, the stack, how you develop it, where it deploys, and the gotchas.

**Constants.** "Any non-secret values that repeat — LAN IPs, ports, hostnames?" Put
them in `CONSTANTS.md` as `@key` rows. Secrets never go here.

**SSH aliases** (only if you use more than one machine). Put your hosts in
`machines/ssh-aliases.conf`, then run `bash scripts/install-ssh.sh`.

**Answer → file map.** Each answer writes exactly one place:

| Answer about | Scaffold with | Then edit | Routing row? |
|---|---|---|---|
| a machine | `new-leaf.sh machine <host>` | `machines/<host>/AGENTS.md` (+`inventory.sh`) | yes |
| an AI tool | `new-leaf.sh tool <name>` | `tools/<name>/AGENTS.md` (+ `bootstrap_links()` if new) | yes |
| a procedure | `new-leaf.sh skill <name>` | `skills/<name>/AGENTS.md` | yes |
| a project | `new-leaf.sh project <name>` | `projects/<name>/AGENTS.md` | yes |
| a repeating value | — | `CONSTANTS.md` (`@key` row) | no |
| ssh aliases | — | `machines/ssh-aliases.conf` → `install-ssh.sh` | no |

**Picking up where you left off.** Every step is safe to re-run: `new-leaf.sh` skips a
leaf that already exists, `setup.sh` and `check.sh` re-run cleanly, and `git status`
shows which leaves you've made. Finish the ones still on `_template` defaults, then
re-run the step-4 checks.

### 3. Wire up routing

Every leaf you made needs a keyword row in `AGENTS.md` → Routing, so a later session
can find it. Add the rows; keep the table short.

### 4. Verify, then commit (don't push blindly)

```bash
bash scripts/selftest.sh           # the harness proves its own sensors work
bash scripts/check.sh              # symlinks + hooks + ssh aliases self-heal
bash scripts/verify.sh             # syntax / json / links
bash scripts/behavior-check.sh     # every TODO's done-check is consistent
bash scripts/audit.sh              # structure / attribution / secrets (nonzero exit on FAIL)
bash scripts/audit.sh stamp "onboarded <host>"   # record the audit, or it counts as half-done
```

`commit.sh` commits **locally** and doesn't push — this repo holds real inventory, so
pushing is opt-in. Show the user the diff, confirm the remote is **private**, then:

```bash
bash scripts/commit.sh "onboard <host>: machines, tools, skills"          # local commit
bash scripts/commit.sh "onboard <host>: machines, tools, skills" --push   # commit + push (private remote only)
```

Then tell the user what you made (a short list of new leaves + routing rows), and
delete any example leaf (`example-*`, unused `_template` copies) they don't want.

### On Windows

The `.ps1` scripts cover the Windows-native parts — **ssh aliases and tool checks**.
They're not a full port of `check.sh`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/check.ps1        # verify + self-heal aliases & tools
powershell -ExecutionPolicy Bypass -File scripts/install-ssh.ps1  # sync ssh aliases
```

For everything else — tool symlinks, git hooks, `commit.sh`, all the sensors — run the
bash scripts under **Git Bash or WSL**, where `setup.sh` and the `.sh` sensors behave
like they do on macOS/Linux (`lib.sh` forces UTF-8 so Python won't choke on non-ASCII).
Native symlinks also need Developer Mode or an admin shell. Treat the `.ps1` scripts as
a best-effort convenience and test them on your own Windows box before relying on them.

---

## What to keep vs delete

| Keep | Delete once you have your own |
|---|---|
| `_template/` dirs (setup.sh + onboarding copy from them) | the `example-*` leaves (`example-macbook`, `example-linux-server`, `example-webapp`) |
| `tools/claude-code`, `skills/deploy`, `skills/ssh-tunnel` if they fit your setup | worked examples that don't apply to you |
| all of `scripts/`, `.githooks/`, the top-level guides | this `ONBOARDING.md` (optional) and `README.md` (GitHub-facing) |

## The rule that makes this work

Add to the harness only when a real mistake earns it (the **ratchet** — see
`HARNESS.md`). Don't front-load a hundred rules on day one. Start with your machines
and tools, and let each slip that annoys you become one new guide or sensor.
