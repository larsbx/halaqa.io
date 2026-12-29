---
type: stage
description: Carry out the committed act, once.
maturity: stub
---
# 04_execute: do exactly that

One job: carry out the committed act, once.

Concepts: [Certificate](../../../05_action/certificate.md)

## Inputs

- Working (this run): `../03_commit/output/certificate.json`
- Reference (every run): `../../../../spec/principles.md`

Do NOT load: the original proposal. Only the certificate counts now.

## Process

1. If an input is missing or empty, stop and say which.
2. Do the act the certificate names, and nothing else.
3. Record what was observed.

## Outputs

- `output/result.json`

## Check

A script confirms the act done is the act committed. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
