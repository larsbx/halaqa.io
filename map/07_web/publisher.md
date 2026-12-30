---
type: concept
description: Whose key speaks for this site?
maturity: tested
---
# Publisher

Whose key speaks for this site?

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/report.md`](../../spec/report.md#authentication-isnād-and-proof) | exists |
| Design | `spec/web/publisher.md` | planned |

## Open

- Obligations: E8, M1, V2 in [obligations](../../docs/obligations.md)
- To decide: Q14, Q17 in [decisions](../../docs/decisions.md#open)

## Individual report experiment

| Part | Where it goes | Today |
|---|---|---|
| Design | [`spec/web/report-auth.md`](../../spec/web/report-auth.md) | exists |
| Proof | [`formal/WebReportAuth.lean`](../../formal/WebReportAuth.lean): `authentic_iff`, `review_unchanged`, `origin_binding` | exists |
| Reference code | [`spec/web/w3/publisher.py`](../../spec/web/w3/publisher.py) | exists |
| Vector | [`spec/web/w3/vector.json`](../../spec/web/w3/vector.json) | exists |
| Controls | [`spec/web/w3/test_publisher.py`](../../spec/web/w3/test_publisher.py) | exists |

## Related

[Authentication](../02_circle/authentication.md)
