---
type: concept
description: What happens when one report meets two sets of standards?
maturity: modelled
---
# Cross-circle exchange

What happens when one report meets two sets of standards?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/verification.md`](../../spec/verification.md) | exists |
| Proof | [`formal/CrossCircle.lean`](../../formal/CrossCircle.lean): `commit_requires_current_authority`, `authorization_requires_summary`, `rotation_requires_fresh_admission`, `receipt_persists` | exists |
| Reference code | [`formal/interop/replay.py`](../../formal/interop/replay.py) | exists |
| Vectors | [`formal/interop/scenarios.json`](../../formal/interop/scenarios.json) | exists |
| Host adapter | `formal/interop/host_adapter.py` | planned |

## Open

- Obligations: F3, P10 in [obligations](../../docs/obligations.md)
- To decide: Q19 in [decisions](../../docs/decisions.md#open)

## Related

[Carrying](../04_algebra/carrying.md), [Duty](../05_action/duty.md)
