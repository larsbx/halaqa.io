---
type: stage
description: Record the agent's signed declaration, unchanged.
maturity: stub
---
# 02_declare: the agent states its terms

One job: record the agent's signed declaration, unchanged.

Concepts: [Declaration](../../../02_circle/declaration.md)

## Inputs

- Working (this run): `../01_authenticate/output/session.json`
- Reference (every run): `../../../../spec/entry.md`

Do NOT load: the charter comparison. Do not fix or complete the declaration.

## Process

1. If an input is missing or empty, stop and say which.
2. Store the declaration as received, with the place and session it names.
3. Record support for its signature.

## Outputs

- `output/declaration.json`

## Check

A script confirms the stored bytes are those received and that the declaration names this session. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q7 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
