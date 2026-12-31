# 07_web: how Halaqa could work over ordinary websites

One card per concept, copied from [the template](../_templates/concept.md). A card says where each part goes and links to the design. It does not restate it.

| Concept | Its question |
|---|---|
| [Web profile](web-profile.md) | What does a site publish, and at which addresses? |
| [Discovery](discovery.md) | How does an agent find what a site publishes? |
| [Publisher](publisher.md) | Whose key speaks for this site? |
| [Checkpoint](checkpoint.md) | What had the site published, and how recent is my copy? |
| [Sync](sync.md) | How do two hosts end up holding the same records? |

**A proposal, not adopted.** The [unsigned web draft](../../spec/web/profile.md) exercises W1 and selected W2 claims. The [W3 pilot](../../spec/web/publisher.md) checks detached signatures offline. The [W5 experiment](../../spec/web/sync.md) reconciles permitted copies offline. The [W6 experiment](../../spec/web/checkpoint.md) checks the continuity and age of each reader’s history.

## Milestones

| Step | Delivers | Goes in | Waits for |
|---|---|---|---|
| W1 Discovery | `llms.txt` and Markdown pages | [discovery](discovery.md) | nothing for `llms.txt` itself |
| W2 Reports | Claims with fixed identities, sources and evidence | [claim](../03_report/claim.md), [report](../03_report/report.md) | Q8, Q14 |
| W3 Authenticity | Signed reports and recognised keys | [publisher](publisher.md) | Q14, Q17 |
| W4 Provenance | Routes, and which of them share an origin | [isnād](../03_report/isnad.md), [shared origin](../03_report/shared-origin.md) | Q13, Q15 |
| W5 Sync | Two hosts exchange records and recover from a break | [sync](sync.md) | Q10, Q14, Q17 |
| W6 Time | Withdrawal, replacement and freshness | [withdrawal](../03_report/withdrawal.md), [checkpoint](checkpoint.md) | Q1, Q14, Q17 |
| W7 Duties | Reviews assigned and discharged as a charter says | [duty](../05_action/duty.md) | Q6, Q12 |
| W8 Agents | Finding, checking and citing through MCP | [MCP adapter](../06_exchange/mcp-adapter.md) | Q14 |

The [individual report experiment](../../spec/web/report-auth.md) tests W3 offline with synthetic keys.
The questions are in [decisions](../../docs/decisions.md#open).

## Where this must follow the design

- **A report does not name the standards it is judged by.** The reader's judgement does ([report](../../spec/report.md#fixed-standards)).
- **An isnād and evidence stay separate.** A list of `sources` is not an isnād until each link says who had it from whom.
- **A failed freshness check needs a rule.** Maxim 11 lets a reader presume nothing was withdrawn, if the answer says so. A circle may require a recent check instead ([working defaults](../../spec/resolution.md#circuit-form)).
- **Addresses are placeholders** until Q14 is settled, `/halaqa.json` included.
- **`llms-full.txt` is a common habit,** not part of the [llms.txt specification](https://llmstxt.org/).
