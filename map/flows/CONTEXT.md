# flows: what happens, in order

Each flow is a numbered run. A stage reads the previous stage's `output/`, does one job and ends at a check.

| When | Go to |
|---|---|
| an agent wants to join | [entry](entry/CONTEXT.md) |
| a report arrives | [report](report/CONTEXT.md) |
| an agent wants to act | [effect](effect/CONTEXT.md) |
| a site wants to publish claims | [publish](publish/CONTEXT.md) |
| a site you rely on may have changed | [follow](follow/CONTEXT.md) |

**These are scaffolds. No flow runs yet.** File names under `output/` are placeholders, not formats (Q14 in [decisions](../../docs/decisions.md#open)). Until a stage is built, walk it by hand with made-up data.

Git ignores run files. This repository is public, so real reports, names or keys never belong here.
