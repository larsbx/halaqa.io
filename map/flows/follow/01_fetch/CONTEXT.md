---
type: stage
description: Get the records published since the last visit.
maturity: stub
---
# 01_fetch: what is new since last time?

One job: get the records published since the last visit.

Concepts: [Sync](../../../07_web/sync.md), [Checkpoint](../../../07_web/checkpoint.md)

## Inputs

- Working (this run): `../last-checkpoint.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: pages already held.

## Process

1. If an input is missing or empty, stop and say which.
2. Fetch the current checkpoint, then the records missing here.
3. Refuse a checkpoint older than the last one seen.
4. If the site cannot be reached, record when it last was. Silence does not show that nothing was withdrawn.

## Outputs

- `output/new-checkpoint.json`
- `output/new-records.json`

## Check

A script confirms the records match the new checkpoint and that it is not older than the last. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q10, Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
