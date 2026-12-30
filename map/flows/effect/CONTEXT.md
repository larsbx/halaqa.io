---
type: flow
description: an act is settled, done and recorded
maturity: stub
---
# effect: an act is settled, done and recorded

Design: principle 11 in [principles](../../../spec/principles.md#what-the-design-holds-to). Start with `proposal.json`, `delegations.json` and `qualified-acts.json` in this folder.

| Stage | Its question |
|---|---|
| [01_authorize](01_authorize/CONTEXT.md) | May this agent do it? |
| [02_rule](02_rule/CONTEXT.md) | What is the ruling on it? |
| [03_commit](03_commit/CONTEXT.md) | Is it still permitted, right now? |
| [04_execute](04_execute/CONTEXT.md) | Was exactly that done? |
| [05_receipt](05_receipt/CONTEXT.md) | Is it on the record? |

`01_authorize` and `02_rule` are independent, so their numbers set reading order only. Both must finish before `03_commit`.
