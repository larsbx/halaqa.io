---
type: stage
description: Show who is at each end of the session.
maturity: stub
---
# 01_authenticate: know who, then hear what

One job: show who is at each end of the session.

Concepts: [Authentication](../../../02_circle/authentication.md)

## Inputs

- Working (this run): `output/peer.json`
- Reference (every run): `../../../../spec/entry.md`
- Reference (every run): `../../../../spec/report.md`

Do NOT load: the declaration. Who is speaking is settled before what they say.

## Process

1. If an input is missing or empty, stop and say which.
2. Record support for and against: both ends control their keys.
3. Record who vouches for whose key it is, if anyone does.

## Outputs

- `output/session.json`

## Check

`check.md` starts with `pass` only on `Derived permit`. Otherwise it starts with `fail:` and names the outcome: `deny`, `Conflict`, `Unresolved` or `OutOfScope`, then every requirement that does not hold.

## Not decided

Q17 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
