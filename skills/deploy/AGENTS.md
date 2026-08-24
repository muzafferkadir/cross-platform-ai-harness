# Skill: deploy

A worked example of a skill (how-to) leaf. Replace the steps with your real deploy
flow, or delete it. Copy `skills/_template` for a new skill.

## When to use

- Keywords: `deploy`, `ship`, `release`, `push to prod`.
- Any request to put code live on a server or hosting platform.

## Steps

1. Confirm the branch is clean and tests pass locally.
2. Merge to the release branch (`main`) via PR, not a direct push.
3. Trigger the deploy — CI on push, or the platform CLI. (Fill in the real command.)
4. Watch the first request/health check after it goes live; roll back if it fails.

## Gotchas

- **Ask before deploying** — it is outward-facing and hard to reverse (see
  `AGENTS.md` → Rules).
- Env vars live in the platform's secret store, never in the repo.
- A migration is not a deploy — run and verify migrations as their own gated step.
