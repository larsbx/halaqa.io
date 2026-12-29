---
type: stage
description: Check who signed each new record.
maturity: stub
---
# 02_authenticate: who sent each one?

One job: check who signed each new record.

Concepts: [Publisher](../../../07_web/publisher.md), [Authentication](../../../02_circle/authentication.md)

## Inputs

- Working (this run): `../01_fetch/output/new-records.json`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: the content. A valid signature does not make it sound.

## Process

1. If an input is missing or empty, stop and say which.
2. Check each signature over the exact bytes.
3. Set aside records whose signature fails, and keep unsigned ones marked as unsigned.
4. For a withdrawal, check it comes from someone who may withdraw that report.

## Outputs

- `output/authenticated-records.json`

## Check

A script confirms every record is marked signed, unsigned or refused. It writes `check.md`: `pass` or `fail: <why>`.

## Not decided

Q17 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
