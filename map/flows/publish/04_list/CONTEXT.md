---
type: stage
description: List the reports, and fix what was published when.
maturity: stub
---
# 04_list: make it findable

One job: list the reports, and fix what was published when.

Concepts: [Discovery](../../../07_web/discovery.md), [Checkpoint](../../../07_web/checkpoint.md), [Summary](../../../04_algebra/summary.md)

## Inputs

- Working (this run): `../03_sign/output/reports.json`
- Reference (every run): `../../../../spec/principles.md`

Do NOT load: unsigned drafts.

## Process

1. If an input is missing or empty, stop and say which.
2. Write `llms.txt` as ordinary Markdown that any agent can read.
3. Keep a claim's assumptions and status in its summary line. Leave out only what could not change a reader's answer.
4. Write the checkpoint over everything published, withdrawals included.

## Outputs

- `output/llms.txt`
- `output/checkpoint.json`

## Check

A script confirms every link resolves and every hash in the checkpoint matches. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
