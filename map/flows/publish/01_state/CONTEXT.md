---
type: stage
description: Split a page into single claims.
maturity: stub
---
# 01_state: one statement at a time

One job: split a page into single claims.

Concepts: [Claim](../../../03_report/claim.md)

## Inputs

- Working (this run): `../page.md`
- Reference (every run): `../../../../spec/delegation.md`

Do NOT load: sources and evidence. First settle what is being said.

## Process

1. If an input is missing or empty, stop and say which.
2. List each statement on its own, in the page's words.
3. Mark each as proven, conditional, conjectured or replaced, as the page says.
4. Keep every assumption with its claim.

## Outputs

- `output/claims.json`

## Check

The author confirms each claim says what they meant, with nothing left out.

## Not decided

Q8, Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
