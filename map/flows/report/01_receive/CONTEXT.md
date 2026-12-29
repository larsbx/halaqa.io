---
type: stage
description: Store the report and its routes as they arrived.
maturity: stub
---
# 01_receive: the words, unchanged

One job: store the report and its routes as they arrived.

Concepts: [Report](../../../03_report/report.md), [Authentication](../../../02_circle/authentication.md)

## Inputs

- Working (this run): `output/received.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: qualifiers or grades. Nothing has been verified yet.

## Process

1. If an input is missing or empty, stop and say which.
2. Keep the exact bytes.
3. If a signature is present and fails, refuse this copy. A report with no signature is not refuted for lacking one.
4. Keep three things apart: who sent it, its isnād, and what supports its claim.

## Outputs

- `output/report.json`
- `output/routes.json`

## Check

A script confirms the bytes and any signature. It writes `check.md`: `pass` or `fail: <why>`. A pass says nothing about whether the report is sound.

## Not decided

Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
