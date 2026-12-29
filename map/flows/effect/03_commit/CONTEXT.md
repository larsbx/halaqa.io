---
type: stage
description: Durably record the permitted act before it happens.
maturity: stub
---
# 03_commit: settle it before doing it

One job: durably record the permitted act before it happens.

Concepts: [Certificate](../../../05_action/certificate.md)

## Inputs

- Working (this run): `../01_authorize/output/authorization.json`
- Working (this run): `../02_rule/output/ruling.json`
- Reference (every run): `../../../../spec/resolution.md`
- Reference (every run): `../../../../docs/gate-audit.md`

Do NOT load: cached authority. Read the current state again here.

## Process

1. If an input is missing or empty, stop and say which.
2. Check authority again in the state just before the commit. A known revocation stops it.
3. The same request with the same bytes is a duplicate. With different bytes it is a conflict.
4. Write the certificate, naming the exact context and evidence.

## Outputs

- `output/certificate.json`

## Check

`check.md` starts with `pass` only on `Derived permit`. Otherwise it starts with `fail:` and names the outcome: `deny`, `Conflict`, `Unresolved` or `OutOfScope`, then every requirement that does not hold.

## Not decided

Q12, Q14 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
