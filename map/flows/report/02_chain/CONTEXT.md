---
type: stage
description: Collect findings on each route the report came by.
maturity: stub
---
# 02_chain: examine the isnād first

One job: collect findings on each route the report came by.

Concepts: [Isnād](../../../03_report/isnad.md), [Finding](../../../03_report/finding.md)

## Inputs

- Working (this run): `../01_receive/output/routes.json`
- Working (this run): `../standards.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: the content review. Examine each route by itself.

## Process

1. If an input is missing or empty, stop and say which.
2. For each route, take a finding on ittiṣāl, ʿadāla and ḍabṭ from a qualified reviewer.
3. Name the standards each finding used.
4. Never infer a finding from a signature. If nobody has reviewed a condition, it is `unresolved`.

## Outputs

- `output/chain-findings.json`

## Check

A script confirms every condition has a finding with grounds and a named reviewer, `unresolved` included. It writes `check.md`. **This checks that the findings are complete, not that they are favourable.** The verdict waits for `04_grade`, so that every condition that does not hold is reported, not only the first.

## Not decided

Q15, Q18 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
