# Constants (@key)

Non-secret values that change often or appear in many places. When you write `@key`
in any doc, a human (or the agent) looks it up **here** — there is no automatic
substitution; this table is the single source of truth, read by eye. **Secrets never
go here** — use a secrets manager and keep only placeholders in config snapshots.

| @key | Value | Notes |
|---|---|---|
| `@example_host` | `192.168.1.10` | example only — replace |
| `@example_port` | `8080` | example only — replace |

When a value changes: edit this file only, then `bash scripts/commit.sh "constants: … → …"`.
