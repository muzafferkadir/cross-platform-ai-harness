# example-macbook — open tasks

Each task carries a **done-check**: a shell command that exits 0 only when the task
is truly finished. `behavior-check.sh` runs them and compares to the checkbox —
`[x]` but it fails = regression; `[ ]` but it passes = already done. Delete a task
when it's done; the decision lands in `history.md`.

A task may also declare an optional **mutate** path — the file/dir the done-check
depends on. `behavior-check.sh --mutate` moves it aside and confirms the check then
FAILS; if it still passes, the check is a dead test (proves nothing).

## install ripgrep
done-check: `command -v rg >/dev/null 2>&1`
- [x]

## keep a local checkout of the notes repo
done-check: `test -d "$HOME/notes/.git"`
mutate: `$HOME/notes/.git`
- [ ]

## docker daemon reachable
done-check: `docker info >/dev/null 2>&1`
- [ ]
