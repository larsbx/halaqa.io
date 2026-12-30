# Working in this repository

The site, and Halaqa's protocol design and proofs. Start with [`README.md`](README.md), then
[`spec/principles.md`](spec/principles.md). To find a concept, or where a missing part goes,
use the [map](map/CONTEXT.md).

- **Never answer an open decision.** [`docs/decisions.md`](docs/decisions.md) names
  who may. Prepare questions and evidence, and leave the answer to them.
- **An open decision doesn't stop work.** Use a cited working default, or a parameter, and go on.
  Human review comes once, at the [final stage](docs/decisions.md#final-review).
- **Never issue or imply a religious ruling.** Working defaults cite their maxim and
  stay labelled as candidates.
- **Follow the claim rule** in [`docs/obligations.md`](docs/obligations.md). A
  theorem about the model says nothing about running software.
- **One home per fact.** Link to it; don't restate it.
- **Proofs first.** A law in `spec/` names its theorem in `formal/`, or is listed as
  an open obligation. No `sorry`, no new axioms.
- **This repository is public.** Cite private repositories, the *uṣūl* one included;
  don't link to them or copy from them unless the owner asks.
- **Published vectors don't change.** `spec/federation/` is pinned by hash in `biz-kit`.
  A new format gets a new draft number and new files.
