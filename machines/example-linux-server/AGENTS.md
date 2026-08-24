# Machine: example-linux-server

A worked example of a headless server leaf (contrast with `example-macbook`, a
desktop). Delete once you have your own; copy `machines/_template/` for a fresh one.

- **Role:** always-on server — runs containers, reachable over a VPN
- **OS:** Debian 12 (x86_64) · **Access:** `ssh example-linux-server` (see `machines/ssh-aliases.conf`)

## Installed inventory (evidence, not guesses)

Filled from `bash scripts/inventory.sh` on the host — not memory.

| What | Status | Evidence |
|---|---|---|
| docker | `27.3.1` | `docker --version` |
| docker compose | `v2.29.7` | `docker compose version` |
| git | `2.39.5` | `git --version` |
| python | `3.11.2` | `python3 --version` |
| node | missing (not needed here) | `node --version` |

## Machine-specific notes

- Headless: no GUI, no Homebrew. Package manager is `apt`; binaries land in `/usr/bin`.
- Reached over the VPN address in `ssh-aliases.conf`; the public IP is firewalled to
  key-only SSH.
- Long-running services live in `docker compose` stacks under `/opt/stacks/*`.
- Disk is the constraint here, not CPU — prune unused images before large pulls.
