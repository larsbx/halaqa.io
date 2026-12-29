---
type: stage
description: Add the new records to those already held.
maturity: stub
---
# 03_merge: add, never erase

One job: add the new records to those already held.

Concepts: [Sync](../../../07_web/sync.md), [Shared origin](../../../03_report/shared-origin.md), [Withdrawal](../../../03_report/withdrawal.md)

## Inputs

- Working (this run): `../02_authenticate/output/authenticated-records.json`
- Working (this run): `../view.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: verdicts. They are worked out again from the records.

## Process

1. If an input is missing or empty, stop and say which.
2. Take the union. A record already held changes nothing.
3. Keep withdrawn reports beside their withdrawals.
4. Group records that share an origin, so repeats are not counted as support.

## Outputs

- `output/view.json`

## Check

A script confirms nothing held before is missing, and merging again changes nothing. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
