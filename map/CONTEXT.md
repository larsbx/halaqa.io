# map: every Halaqa concept, and where its parts go

This map shows what exists and gives a place to what doesn't yet. The design stays in [`spec/`](../spec/principles.md), and the map links to it.

| Folder | Holds |
|---|---|
| [01_standards](01_standards/CONTEXT.md) | What everything else is measured against |
| [02_circle](02_circle/CONTEXT.md) | Who is here, and on what terms |
| [03_report](03_report/CONTEXT.md) | What we were told, and whether it is sound |
| [04_algebra](04_algebra/CONTEXT.md) | How verified reports combine into an answer |
| [05_action](05_action/CONTEXT.md) | What may be done, and the record that it was |
| [06_exchange](06_exchange/CONTEXT.md) | How circles and other protocols connect |
| [07_web](07_web/CONTEXT.md) | How Halaqa could work over ordinary websites |
| [flows](flows/CONTEXT.md) | The same concepts in motion: joining, verifying, acting, publishing, following |
| [_index.md](_index.md) | Every card and stage with its maturity, generated |
| `_templates/`, `_tools/` | The blank card, and the script that builds the index |

Folders are numbered in the order the ideas depend on each other.

## Maturity

| Word | Means |
|---|---|
| `stub` | It has a place. The design is missing or only names it |
| `design` | `spec/` proposes it |
| `modelled` | At least one of its laws is a theorem about a model |
| `tested` | Reference code and vectors exist. Nothing is in production |

None of these means "implemented" or "verified". The [claim rule](../docs/obligations.md#order-of-work) still applies.

## Keeping it true

- In a card, `planned` paths are proposals. When you create the file, change the row to a link and `exists`. `npm test` fails until you do.
- After adding or changing a card, run `node map/_tools/index.mjs`.
- A new concept is a copy of the template, plus a row in its folder's `CONTEXT.md`.

## What this map is not

The layout follows the Interpretable Context Methodology (ICM), a way to organise files for people and agents. It is not part of the protocol and changes nothing in `spec/`. ICM-H, an earlier implementation, stays retired; this layout is separate, as [settled](../docs/decisions.md#settled-by-the-project-owner). ICM's `CONTEXT.md` files have nothing to do with Halaqa's [Context](04_algebra/context.md).
