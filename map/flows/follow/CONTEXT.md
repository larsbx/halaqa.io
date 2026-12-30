---
type: flow
description: a reader keeps up with a site
maturity: stub
---
# follow: a reader keeps up with a site

Design: proposed only, see [07_web](../../07_web/CONTEXT.md). Start with `last-checkpoint.json`, `view.json` and `answers.json` in this folder.

| Stage | Its question |
|---|---|
| [01_fetch](01_fetch/CONTEXT.md) | What is new? |
| [02_authenticate](02_authenticate/CONTEXT.md) | Who sent it? |
| [03_merge](03_merge/CONTEXT.md) | What do we hold now? |
| [04_reassess](04_reassess/CONTEXT.md) | Which answers does it affect? |

Records only ever accumulate. Answers can still change, because they are worked out from the records each time.
