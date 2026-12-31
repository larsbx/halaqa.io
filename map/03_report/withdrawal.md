---
type: concept
description: What was taken back, by whom, and who has heard?
maturity: tested
---
# Withdrawal

What was taken back, by whom, and who has heard?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/report.md`](../../spec/report.md#what-a-report-carries) | exists |
| Web design | [W6 checkpoint experiment](../../spec/web/checkpoint.md) | exists |
| Proof | [`formal/WebTime.lean`](../../formal/WebTime.lean): `withdrawal_persists`, `replacement_persists`, `replacement_needs_own_copy` | exists |
| Web controls | [W6 tests](../../spec/web/test_checkpoint.py) | exists |
| Proof | `formal/Withdrawal.lean` | planned |
| Reference code | `spec/report/withdrawal.py` | planned |
| Vectors | `spec/report/withdrawal-vectors.json` | planned |

## Open

- Obligations: M3, P7 in [obligations](../../docs/obligations.md)
- To decide: Q1, Q14, Q17 in [decisions](../../docs/decisions.md#open)

## Related

[Report](report.md), [Checkpoint](../07_web/checkpoint.md)
