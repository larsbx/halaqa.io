---
type: stage
description: Give the verdict on the report, and its grade.
maturity: stub
---
# 04_grade: resolve the findings, then grade

One job: give the verdict on the report, and its grade.

Concepts: [Verdict](../../../04_algebra/verdict.md), [Grade](../../../03_report/grade.md)

## Inputs

- Working (this run): `../02_chain/output/chain-findings.json`
- Working (this run): `../03_content/output/content-findings.json`
- Reference (every run): `../../../../spec/report.md`
- Reference (every run): `../../../../spec/resolution.md`

Do NOT load: qualifiers. A report is verified before it has any status.

## Process

1. If an input is missing or empty, stop and say which.
2. Resolve the five conditions, and list every one that does not hold.
3. How one failed route affects the report differs between the page and the design. See the [differences](../../../../docs/decisions.md#differences-from-the-page) and record which reading was used.
4. Record a grade only if a qualified person gave one. Never show accepted as certain.

## Outputs

- `output/verdict.json`

## Check

`check.md` starts with `pass` only on `Derived permit`. Otherwise it starts with `fail:` and names the outcome: `deny`, `Conflict`, `Unresolved` or `OutOfScope`, then every requirement that does not hold. A report that is not relied on is not thereby false.

## Not decided

Q15, Q16 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
