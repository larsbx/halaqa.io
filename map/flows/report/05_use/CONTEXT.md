---
type: stage
description: List which acts on the report have been qualified, and by whom.
maturity: stub
---
# 05_use: only as far as its grade allows

One job: list which acts on the report have been qualified, and by whom.

Concepts: [Qualifier](../../../03_report/qualifier.md), [Agreement](../../../04_algebra/agreement.md), [Working default](../../../01_standards/working-default.md)

## Inputs

- Working (this run): `../01_receive/output/report.json`
- Working (this run): `../04_grade/output/verdict.json`
- Reference (every run): `../../../../spec/report.md`
- Reference (every run): `../../../../spec/resolution.md`

Do NOT load: delegations. Whether this agent may act is a separate question.

## Process

1. If an input is missing or empty, stop and say which.
2. Collect the qualifiers for each act, with issuer, scope and expiry.
3. Where two recognised issuers differ on one case, record both claims and where they clash.
4. If nobody has qualified an ordinary act, record maxim 6 as the default and mark it presumed.

## Outputs

- `output/qualified-acts.json`

## Check

A script confirms every status names its issuer or its cited default. It writes `check.md`. To act on the report, start the [effect flow](../../effect/CONTEXT.md).

## Not decided

Q8, Q9, Q16 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
