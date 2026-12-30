---
type: stage
description: Attach an isnād and evidence to each claim.
maturity: stub
---
# 02_source: where it came from, what supports it

One job: attach an isnād and evidence to each claim.

Concepts: [Isnād](../../../03_report/isnad.md), [Proof method](../../../01_standards/proof-method.md)

## Inputs

- Working (this run): `../01_state/output/claims.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: verdicts. A publisher does not grade its own report.

## Process

1. If an input is missing or empty, stop and say which.
2. Name the source of each claim, and through whom it came.
3. List the evidence separately from the isnād.
4. If a source is missing, say so.

## Outputs

- `output/sourced-claims.json`

## Check

A script confirms every claim has a source or is marked as having none, and every citation resolves. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q5, Q13 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
