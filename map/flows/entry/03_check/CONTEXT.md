---
type: stage
description: Compare the declaration with the charter, term by term.
maturity: stub
---
# 03_check: hold the terms against the charter

One job: compare the declaration with the charter, term by term.

Concepts: [Charter](../../../02_circle/charter.md), [Verdict](../../../04_algebra/verdict.md)

## Inputs

- Working (this run): `../01_authenticate/output/session.json`
- Working (this run): `../02_declare/output/declaration.json`
- Working (this run): `../charter.json`
- Reference (every run): `../../../../spec/entry.md`
- Reference (every run): `../../../../spec/resolution.md`

Do NOT load: other circles' charters, or what the agent did elsewhere.

## Process

1. If an input is missing or empty, stop and say which.
2. Give each term in the entry table a status.
3. An undertaking the agent has not made is `unresolved`, not refused.
4. Resolve, and list every objection.

## Outputs

- `output/objections.json`

## Check

`check.md` starts with `pass` only on `Derived permit`. Otherwise it starts with `fail:` and names the outcome: `deny`, `Conflict`, `Unresolved` or `OutOfScope`, then every requirement that does not hold.

## Not decided

Q6 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
