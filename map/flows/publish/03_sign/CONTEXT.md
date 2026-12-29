---
type: stage
description: Have the author sign each report.
maturity: stub
---
# 03_sign: the author stands behind it

One job: have the author sign each report.

Concepts: [Publisher](../../../07_web/publisher.md), [Report](../../../03_report/report.md)

## Inputs

- Working (this run): `../02_source/output/sourced-claims.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: signing keys. They never enter this folder or a model's context.

## Process

1. If an input is missing or empty, stop and say which.
2. Fix the exact bytes of each report.
3. Ask the key holder to sign them, with their own tool.

## Outputs

- `output/reports.json`

## Check

A script confirms each signature covers the exact bytes. It writes `check.md`: `pass` or `fail: <why>`. A pass says who signed, not that the claim is true.

## Not decided

Q14, Q17 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
