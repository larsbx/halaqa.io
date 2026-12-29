---
type: stage
description: Record the normative answer for the same act.
maturity: stub
---
# 02_rule: what is the ruling?

One job: record the normative answer for the same act.

Concepts: [Ruling](../../../05_action/ruling.md)

## Inputs

- Working (this run): `../proposal.json`
- Working (this run): `../qualified-acts.json`
- Reference (every run): `../../../../spec/resolution.md`

Do NOT load: `../01_authorize/`. Neither answer implies the other.

## Process

1. If an input is missing or empty, stop and say which.
2. Record the answer given by the competent authority, with its source.
3. If there is none, record `noRuling` or `suspended`. Software issues no ruling.

## Outputs

- `output/ruling.json`

## Check

A person confirms the recorded answer comes from the authority it names. Which answers block commitment is Q12.

## Not decided

Q3, Q12 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
