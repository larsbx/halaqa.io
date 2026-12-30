---
type: stage
description: List the earlier answers that need another look.
maturity: stub
---
# 04_reassess: what does this change?

One job: list the earlier answers that need another look.

Concepts: [Carrying](../../../04_algebra/carrying.md), [Withdrawal](../../../03_report/withdrawal.md)

## Inputs

- Working (this run): `../03_merge/output/view.json`
- Working (this run): `../answers.json`
- Reference (every run): `../../../../spec/resolution.md`

Do NOT load: answers that depend on nothing new.

## Process

1. If an input is missing or empty, stop and say which.
2. Find each answer that relied on a record now withdrawn, disputed or replaced.
3. Send each back through the [report flow](../../report/CONTEXT.md). Do not patch a verdict here.
4. Keep the old answer and what was known when it was given.

## Outputs

- `output/to-reassess.json`

## Check

A script confirms every answer that cites a changed record is listed. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q2, Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
