---
type: concept
description: How do two hosts end up holding the same records?
maturity: tested
---
# Sync

How do two hosts end up holding the same records?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/report.md`](../../spec/report.md#what-a-report-carries) | exists |
| Design | [`spec/web/sync.md`](../../spec/web/sync.md) | exists |
| Proof | [`formal/WebSync.lean`](../../formal/WebSync.lean): `rotation_gap`, `slice_repair`, `both_blocked`, `no_revival`, `visible_converges`, `quiescent_convergence` | exists |
| Behaviour model | `formal/interop/web_sync.qnt` | planned |
| Reference code | [`spec/web/sync.py`](../../spec/web/sync.py) | exists |
| Vectors | [Generated W3 cases](../../spec/web/w3/fixtures.mjs) | exists |
| Controls | [Offline exchanges](../../spec/web/test_sync.py) and [Lean replay](../../spec/web/SyncReplay.lean) | exists |

## Open

- Obligations: M3, M5, F2 in [obligations](../../docs/obligations.md)
- To decide: Q10, Q14, Q17, Q19 in [decisions](../../docs/decisions.md#open)

## Related

[Checkpoint](checkpoint.md), [Evidence](../04_algebra/evidence.md), [Federation](../06_exchange/federation.md)
