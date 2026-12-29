---
type: stage
description: Record what was done, in a form later events cannot erase.
maturity: stub
---
# 05_receipt: keep the record

One job: record what was done, in a form later events cannot erase.

Concepts: [Receipt](../../../05_action/receipt.md), [Duty](../../../05_action/duty.md)

## Inputs

- Working (this run): `../03_commit/output/certificate.json`
- Working (this run): `../04_execute/output/result.json`
- Reference (every run): `../../../../spec/principles.md`

Do NOT load: later authority changes. They do not rewrite history.

## Process

1. If an input is missing or empty, stop and say which.
2. Bind the result to its certificate.
3. Append it. Replaying a receipt never makes it current authority.

## Outputs

- `output/receipt.json`

## Check

A script confirms the receipt names its certificate and that nothing earlier changed. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
