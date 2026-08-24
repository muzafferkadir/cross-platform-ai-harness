# Skill: ssh-tunnel

A worked example of a skill leaf: reach a service on a remote machine as if it were
local. Copy `skills/_template` for a new skill.

## When to use

- Keywords: `tunnel`, `port forward`, `reach <service> on <host>`.
- A DB/dashboard/API bound to `localhost` on a remote machine you can `ssh` into.

## Steps

1. Confirm the alias resolves: `ssh -G <host> | grep -m1 '^hostname '` (see the
   `ssh-tunnel` note below on why exit code alone is not enough).
2. Forward the remote port to a local one:
   `ssh -N -L 5432:localhost:5432 <host>` (leave it running in its own terminal).
3. Connect your local client to `localhost:5432`.

## Gotchas

- `ssh -G <host>` exits 0 even when the alias is **undefined** — it treats the name
  as a literal hostname. The real test is that the resolved `hostname` differs from
  the alias. `check.sh` and `install-ssh.sh` use exactly this test to self-heal
  aliases; a plain exit-code check silently passes for a missing alias.
- If the port is busy locally, pick another left-hand port: `-L 5433:localhost:5432`.
