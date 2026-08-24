# Machine: example-macbook

A worked example of a filled-in machine leaf. Delete this directory once you have
your own. Copy `machines/_template/` for a fresh one (or let `setup.sh` do it).

- **Role:** daily driver — coding, content, light local servers
- **OS:** macOS 15 (Apple Silicon) · **Access:** `ssh example-macbook`

## Installed inventory (evidence, not guesses)

Every row was filled from the output of the command in the last column — not memory.
Re-run them when something feels stale; drift here is the most common silent failure.

| What | Status | Evidence |
|---|---|---|
| node | `v22.11.0` | `node --version` |
| python | `3.12.4` | `python3 --version` |
| docker | installed, daemon running | `docker info \| head -1` |
| ripgrep | `14.1.0` | `rg --version \| head -1` |
| claude code | active | `claude --version` |

## Machine-specific notes

- Case-insensitive filesystem (macOS default) — `Dev/` and `dev/` are the same path.
  `check.sh` compares symlinks by inode (`-ef`) so this doesn't cause false repairs.
- Homebrew prefix is `/opt/homebrew` (Apple Silicon), not `/usr/local`.
- This host is the one that usually opens PRs; keep `gh` authenticated here.
