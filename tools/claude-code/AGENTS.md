# Tool: claude-code

A worked example of a filled-in tool leaf. Read it as a model, then copy
`tools/_template` for your own tools.

- **Type:** AI CLI · **Status:** active · **Config:** `~/.claude/CLAUDE.md` (symlink → `AGENTS.md`)

## Config / installed state

- `~/.claude/CLAUDE.md` is a symlink to this repo's `AGENTS.md` (see `bootstrap_links()`
  in `scripts/lib.sh`). That is how the same rules load in every tool.
- Project-scoped rules can live in a repo's own `AGENTS.md`; the global link above is
  the fallback that always applies.
- Settings/hooks: `~/.claude/settings.json`. If you keep a snapshot of it in this
  repo, secrets (API keys, tokens) must be placeholders.

## Rules specific to this tool

- When it's the active tool and the user says **"start" / "bootstrap"**, follow
  `HARNESS.md` → Bootstrap Protocol.
- Prefer the dedicated file/search tools over shelling out to `cat`/`sed`/`grep`.
- Don't start long-running dev servers unless explicitly asked; give the command
  instead.
