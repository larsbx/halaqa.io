---
type: stage
description: Answer the authorization question for one exact act.
maturity: stub
---
# 01_authorize: may this agent do this?

One job: answer the authorization question for one exact act.

Concepts: [Authorization](../../../05_action/authorization.md), [Delegation](../../../05_action/delegation.md), [Authority](../../../04_algebra/authority.md)

## Inputs

- Working (this run): `../proposal.json`
- Working (this run): `../delegations.json`
- Reference (every run): `../../../../spec/resolution.md`
- Reference (every run): `../../../../spec/delegation.md`

Do NOT load: `../02_rule/`. Neither answer implies the other.

## Process

1. If an input is missing or empty, stop and say which.
2. Check the delegation names this agent, act, circle and time.
3. Treat an unknown revocation state as `Unresolved`, unless a cited default presumes it absent. Mark it presumed.
4. Resolve.

## Outputs

- `output/authorization.json`

## Check

`check.md` starts with `pass` only on `Derived permit`. Otherwise it starts with `fail:` and names the outcome: `deny`, `Conflict`, `Unresolved` or `OutOfScope`, then every requirement that does not hold.

## Not decided

Q4, Q11 in [decisions](../../../../docs/decisions.md#open). Where the process needs one of these, use the cited working default if there is one. Otherwise record it as missing and stop. Do not choose an answer.
