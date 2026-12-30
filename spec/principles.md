# Principles

**Status: PROPOSED, non-normative.** Halaqa is an interoperability protocol for
AI agents. It is designed to help agents built by different people verify what
they are told, hold it to fixed shared standards and act within their authority.
Everything in `spec/` is a proposal. It adopts no rule, grants no authority and
supplies no ruling.

The [interoperability verification chapter](verification.md) describes how
these judgments can participate in a multi-agent behavioral model. It compares
the functions of the abstractions with reasoning practices in Islamic sciences
and records the scope of each proposed check.

## What the design holds to

| # | Principle | Where |
|---|---|---|
| 1 | Authentication, *isnād* and proof are three things; none stands in for another | [Report](report.md#authentication-isnād-and-proof) |
| 2 | A report is verified before it has any status | [Report](report.md#verification) |
| 3 | Standards are fixed by the hash of their text, and a judgement names those it used | [Report](report.md#fixed-standards) |
| 4 | "May this agent act?" and "what is the ruling?" are separate questions; neither answer implies the other | [Resolution](resolution.md) |
| 5 | Unknown, disputed and out of scope are never collapsed into yes or no | [Resolution](resolution.md#result-types) |
| 6 | Silence permits nothing, unless a cited default says so and the answer shows it | [Resolution](resolution.md#circuit-form) |
| 7 | Passing authority on can only narrow it | [Delegation](delegation.md) |
| 8 | Joining a circle gives standing, not authority | [Entry](entry.md) |
| 9 | Access is not authority: holding a file, tool or token, or having acted before, permits nothing | [Delegation](delegation.md) |
| 10 | What an agent or workflow produces is a candidate until the competent party accepts it | [Entry](entry.md) |
| 11 | An effect is authorized, then durably committed, then executed, then receipted | [Obligations](../docs/obligations.md), P6 and P7 |
| 12 | Software issues no ruling. It records who claimed what, and on what basis | [Decisions](../docs/decisions.md) |
| 13 | What is established is followed; what is open is weighed, in consultation, by cited proofs; what neither settles is referred | [Consultation](consultation.md) |
| 14 | Consultation can narrow what may be done, never widen it | [Consultation](consultation.md#laws) |

### Settle authority once

Proposed. A circle resolves authority when it is formed or disputed. A routine
act then needs only a small deterministic check that it falls inside authority
already settled: prove the context once, then only what changed. Three limits
come with it:

- **Revocation dominates.** A known revocation stops new effects, whatever was
  settled or cached earlier. A new charter or epoch does the same.
- **Effects are idempotent.** A repeated request with the same identity and the
  same bytes is a duplicate; with different bytes it is a conflict.
- **No model decides authorization.** An agent may propose or classify; it is
  never the authority on whether an act is allowed.

## The algebra

The concepts are the operations of a small algebra. Each has a law, and each
law is a theorem in [`ContextAlgebra.lean`](../formal/ContextAlgebra.lean).

| Concept | Operation | Law | Theorem | Compare with (candidate) |
|---|---|---|---|---|
| Context | fix `(Req, inScope)` for an inquiry | same context and reports ⇒ same answer | `same_reports_same_answer` | *Al-maḥkūm fīh*, *al-maḥkūm ʿalayh* |
| Evidence | `join` on `(e⁺, e⁻)` | commutative, associative, idempotent, unit `silent` | `Support.join_*`, `support_append`, `repetition_adds_nothing` | *Bayyina* |
| Authority | compose grants along a chain | `Authority (c ++ d) ⊆ Authority c` | `authority_narrows`, `linked_length` | *Wakāla* |
| Gate | conditions `∧` impediments absent | opens iff every condition `holds` and every impediment `fails`, or is unreported with a cited default | `gate_open_iff`, `gate_open_with_defaults` | *Sharṭ*, *māniʿ* |
| Verdict | `resolve` | `permit ⇔ Req ≠ ∅ ∧ ∀r. holds`; silence permits only through cited defaults | `permit_iff`, `silence_is_not_permission`, `silence_needs_defaults` | *Ḥukm* |
| Carrying | reuse an answer in another context | sound iff contexts that look the same never differ in answer | `descends_iff` | *Qiyās* |
| Agreement | glue local verdicts | a joint verdict exists iff no two clash | `agree_iff_no_clash` | *Ikhtilāf* |
| Summary | forget part of a context, `k : S → K` | allowed iff the answer factors through `k` | `descends_iff`, `not_descends` | open |

Carrying and Summary are one theorem read in two directions: what may change,
and what may be dropped.

**What the proofs cover.** The file has 30 theorems, no `sorry` and no axioms
beyond Lean's standard three (`propext`, `Quot.sound`, `Classical.choice`).
They are about this model only. The model leaves out signatures, time,
revocation, admission policy, typed vocabularies and substitution. Those stay
in the [source theory](../docs/research.md) and still have to be connected. Which reports are
admitted and which requirements apply are inputs, so the file decides no
ruling and adopts no authority.

**Records that carry the concepts.** `Report` and `Narration` carry what was said,
`Attestation` is a report about one claim, `Delegation` is one grant, and
`Qualifier` is one issuer's local verdict ([report](report.md)). A circle is the part of
a context that says whose requirements apply.

**The Islamic terms** are functional comparisons, not equivalences. They were
chosen without specialist review, and nothing here derives a rule from them.
Known mismatches: a *ḥukm* is a ruling, while a qualifier is only an issuer's
claim; *qiyās* needs an established cause (*ʿilla*), which the theorem takes
as given; and *bayyina* has conditions that a signed report does not meet by
itself.
