---
type: concept
description: What does joining give, and what does it not give?
maturity: modelled
---
# Standing

What does joining give, and what does it not give?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/entry.md`](../../spec/entry.md) | exists |
| Proof | [`formal/Entry.lean`](../../formal/Entry.lean): `offer_alone_is_not_entry`, `changed_terms_are_not_entry`, `delegation_stays_under_ceiling`, `standing_does_not_authorize` | exists |
| Proof | [`formal/Standing.lean`](../../formal/Standing.lean): `standing_iff`, `other_acceptance_out_of_scope`, `ended_stays_ended`, `unreported_ending_needs_default` | exists |
| Proof and replay | [Charter-scoped review](../../spec/entry.md#charter-scoped-review) and [controls](../../formal/README.md#standing-review) | exists |
| Reference code | `spec/entry/entry.py` | planned |
| Vectors | `spec/entry/vectors.json` | planned |

## Open

- Obligations: E4, E6, E7, E9, E10, E11, E12, E13, E14, E15 in [obligations](../../docs/obligations.md)
- To decide: Q6, Q7 in [decisions](../../docs/decisions.md#open)

## Related

[Declaration](declaration.md), [Delegation](../05_action/delegation.md)
