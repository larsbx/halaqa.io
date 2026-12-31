---
type: concept
description: What had the site published, and how recent is my copy?
maturity: tested
---
# Checkpoint

What had the site published, and how recent is my copy?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/web/checkpoint.md`](../../spec/web/checkpoint.md) | exists |
| Proof | [`formal/WebTime.lean`](../../formal/WebTime.lean): `continuity`, `partition_safety`, `fresh_bounds`, `rollback`, `unseen_withdrawal`, `lost_history` | exists |
| Proof | [`formal/WebTimeReader.lean`](../../formal/WebTimeReader.lean): `offers_iff`, `advertised_member`, `no_future_commit`, `fork_anywhere`, `reconstruction` | exists |
| Proof | [`formal/WebTimeRecovery.lean`](../../formal/WebTimeRecovery.lean): `restore_iff`, `check_iff`, `checked_candidates`, `checked_restart`, `replay_same_copies` | exists |
| Proof | [`formal/WebTimeTrace.lean`](../../formal/WebTimeTrace.lean): `restore_after_delivery`, `checked_extension`, `checked_retirement`, `partition_round` | exists |
| Controls | [Checked SQL transactions](../../spec/web/test_time_recovery.py) | exists |
| Reference code | [`spec/web/checkpoint.py`](../../spec/web/checkpoint.py) | exists |
| Vectors | [Synthetic signed checkpoints](../../spec/web/checkpoint-fixtures.mjs) | exists |
| Controls | [Reference tests](../../spec/web/test_checkpoint.py) and [Lean replay](../../spec/web/TimeReplay.lean) | exists |

## Open

- Obligations: P5, P6 in [obligations](../../docs/obligations.md)
- To decide: Q1, Q14, Q17 in [decisions](../../docs/decisions.md#open)

## Related

[Sync](sync.md), [Withdrawal](../03_report/withdrawal.md)
