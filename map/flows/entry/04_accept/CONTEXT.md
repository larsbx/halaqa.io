---
type: stage
description: Record the circle's decision on this exact declaration.
maturity: stub
---
# 04_accept: the circle accepts, or does not

One job: record the circle's decision on this exact declaration.

Concepts: [Standing](../../../02_circle/standing.md)

## Inputs

- Working (this run): `../02_declare/output/declaration.json`
- Working (this run): `../03_check/output/objections.json`
- Reference (every run): `../../../../spec/entry.md`

Do NOT load: an edited declaration. Changed terms are a new offer.

## Process

1. If an input is missing or empty, stop and say which.
2. Put the declaration and its check in front of whoever the circle empowers.
3. Record their decision against the exact declaration.

## Outputs

- `output/entry.json`

## Check

The person or body the charter empowers accepts or declines. An agent never does this for them.

## Not decided

Q6 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
