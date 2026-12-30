---
type: flow
description: a report is verified, then used
maturity: stub
---
# report: a report is verified, then used

Design: [the report](../../../spec/report.md#verification). Start with `standards.json` in this folder and `received.json` in `01_receive/output/`.

| Stage | Its question |
|---|---|
| [01_receive](01_receive/CONTEXT.md) | Are these the words that were sent? |
| [02_chain](02_chain/CONTEXT.md) | Did it come through a sound route? |
| [03_content](03_content/CONTEXT.md) | Does the report itself stand? |
| [04_grade](04_grade/CONTEXT.md) | What is the verdict, and how certain? |
| [05_use](05_use/CONTEXT.md) | What has been said about using it? |

Members' reports go through this too. Joining vouches for nothing said later.

`02_chain` and `03_content` do not stop the run on a bad finding, only on a missing one. This departs from ICM's usual stop on failure so that `04_grade` can report every condition that does not hold (P3).
