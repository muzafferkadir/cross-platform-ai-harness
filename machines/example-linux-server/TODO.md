# example-linux-server — open tasks

Each task carries a **done-check**: a shell command that exits 0 only when the task
is truly finished. `behavior-check.sh` runs them and compares to the checkbox. Delete
a task when it's done; the decision lands in `history.md`.

## docker installed
done-check: `command -v docker >/dev/null 2>&1`
- [ ]

## stacks directory exists
done-check: `test -d /opt/stacks`
mutate: `/opt/stacks`
- [ ]

## unattended-upgrades enabled
done-check: `systemctl is-enabled unattended-upgrades >/dev/null 2>&1`
- [ ]
