---
type: stage
description: Collect findings on the report itself.
maturity: stub
---
# 03_content: then examine the matn

One job: collect findings on the report itself.

Concepts: [Finding](../../../03_report/finding.md), [Evidence](../../../04_algebra/evidence.md)

## Inputs

- Working (this run): `../01_receive/output/report.json`
- Working (this run): `../standards.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: the number of copies or routes. Repetition is not corroboration.

## Process

1. If an input is missing or empty, stop and say which.
2. List known reports that disagree with it.
3. Take findings on shudhūdh and ʿilla from a qualified reviewer.
4. Never presume either is absent. Maxim 11 does not supply it.

## Outputs

- `output/content-findings.json`

## Check

A script confirms every condition has a finding with grounds and a named reviewer, `unresolved` included. It writes `check.md`. **This checks that the findings are complete, not that they are favourable.** The verdict waits for `04_grade`, so that every condition that does not hold is reported, not only the first.

## Not decided

Q13, Q15 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
