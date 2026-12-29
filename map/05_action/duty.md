---
type: concept
description: Who owes what, and what discharges it?
maturity: modelled
---
# Duty

Who owes what, and what discharges it?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/verification.md`](../../spec/verification.md#what-the-model-describes) | exists |
| Design | `spec/duty.md` | planned |
| Proof | [`formal/CrossCircleDuties.lean`](../../formal/CrossCircleDuties.lean): `personal_advances`, `communal_advances`, `personal_receipt_persists` | exists |
| Proof | [`formal/CrossCircleProgress.lean`](../../formal/CrossCircleProgress.lean): `Schedule.eventual_disposition` | exists |
| Reference code | [`formal/interop/replay_duties.py`](../../formal/interop/replay_duties.py) | exists |
| Vectors | [`formal/interop/duty_scenarios.json`](../../formal/interop/duty_scenarios.json) | exists |

## Open

- Obligations: F1, F2 in [obligations](../../docs/obligations.md)
- To decide: Q12 in [decisions](../../docs/decisions.md#open)

## Related

[Receipt](receipt.md)
