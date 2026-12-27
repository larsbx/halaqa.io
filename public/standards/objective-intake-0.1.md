# Halaqa Objective Intake Standard

**Version 0.1 · Draft for circle adoption**

Identifier `halaqa.objective-intake/0.1`

This standard defines how a circle turns structured user documents and instructions into a reviewable set of objectives, concerns, and proposed rules. It adopts Halaqa’s separation of authorization, normative judgment, and the admission of evidence. Conformance records a traceable *candidate mapping*. A circle’s competent authorities decide adoption and the authority for any later act.

[Halaqa principles](https://github.com/larsbx/halaqa.io/blob/main/spec/principles.md) · [Resolution and result types](https://github.com/larsbx/halaqa.io/blob/main/spec/resolution.md) · [Fixed standards and source provenance](https://github.com/larsbx/halaqa.io/blob/main/spec/report.md)

## 1. Prepare the clauses

A conforming producer MUST package the source text into stable, addressable clauses. Each clause MUST have exactly one proposed mapping. A human or an extraction agent MAY propose that mapping by reading the text. Use `unresolved` when its meaning, scope, or interpretation cannot be fixed. Split a passage with several independent mappings into addressable clauses. Keep the original wording in each clause’s `text`. Use the typed fields for interpreted content. Every clause MUST be included in the normalized candidate or its review queue.

For this version the input is UTF-8 JSON. A bundle has exactly `standard` and `documents`. Each document has exactly `id`, `revision`, and `clauses`. Each clause has exactly `id`, `text`, `kind`, and `mapping`. The document and clause arrays MUST be nonempty. IDs use `[a-z0-9][a-z0-9._-]*`. Document IDs are unique in a bundle, with one revision of each, and clause IDs are unique across the bundle. A producer MUST issue a new revision when a document changes. The receiver uses the digest to detect changed bytes even when a producer reuses a revision label. Text fields MUST contain at least one non-whitespace character. Receivers MUST reject duplicate JSON members, unknown fields, unsupported versions, and invalid references before emitting a candidate. A failure produces a validation error.

A producer MAY keep source and annotations in separate files. In that form, use the same bundle and document envelopes, with only `id` and `text` in each clause. The annotation sidecar has `standard`, `source_bundle_sha256`, and `mappings`. Its `mappings` object is keyed by clause ID and each value has `kind` and `mapping`. Its source digest MUST cover the canonical source-only bundle. Before combining the files, check the digest and require exactly one sidecar entry for every clause. An edit to source text invalidates the old sidecar. A mapping revision can retain the original source digests.

## 2. Define the context and the mapping

Every objective, concern, and rule names an exact context. A context binds the circle, charter revision, profile and profile revision, actor, action, object, purpose, and phase. IDs are circle-local names. Standards and host profiles give them meaning. Two context clauses with the same tuple are invalid aliases. To apply a rule in another context, submit another source-bound mapping for review. A circle may reuse an exact answer under a context summary only when the answer factors through that summary. Section 5 specifies the guarantee.

| Clause kind | Required mapping fields | Meaning |
| --- | --- | --- |
| `context` | `circle`, `charter`, `profile`, `profile_revision`, `actor`, `action`, `object`, `purpose`, `phase` | All fields are IDs. `charter` names the exact charter revision. |
| `objective` | `context`, `aim`, `criterion` | State the intended outcome and the observable or reviewable criterion for assessing it. |
| `concern` | `context`, `affected`, `risk`, `exposure`, `objectives`, `role` | Name the affected party by ID. State what could go wrong by `action`, `omission`, or `either`. Link the objectives at risk. |
| `rule` | `context`, `objectives`, `links`, `principle`, `authority_refs`, `deontic` | Give the principle used, the proposed authority references, and the rule’s deontic mapping. Each link has `concern` and `role`. |
| `unresolved` | `question` | Preserve the source locator and ask the reviewer a concrete question. |

The roles are `guards`, `informs`, and `requires-review`. All referenced records MUST be in the same context as the referring record. Objective ID arrays and rule link arrays MUST be nonempty and duplicate-free. A rule link MUST repeat the concern’s role. The concern MUST serve at least one objective named on the rule. Every objective on the rule MUST have at least one concern link. A guard motivates a constraint. Conditions and impediments give it executable force after adoption. An informative concern can guide the choice among authorized acts. A concern marked `requires-review` produces a review item for each linked rule. `authority_refs` is an array of unique IDs. An empty array opens an authority review. Listed IDs are claimed references to be checked by the reviewer. A concern link by itself supplies no admitted premise.

## 3. Encode the deontic proposal

Every `deontic` object has `plane`, `conditions`, and `impediments`. Conditions and impediments are duplicate-free arrays of premise IDs from the context profile. Their intersection MUST be empty. Conditions form a conjunction, and each impediment must be ruled out. An authority qualified to adopt the rule settles the premise vocabulary and its connection to the source. The reference processor checks each premise ID against the named profile revision. Its externally supplied catalogue is a JSON object with exactly `profiles`, an array of objects with exactly `id`, `revision`, and `premises`. The profile pairs are unique. A profile premise list may be empty. Every context MUST name a profile pair in the catalogue. The host selects the authoritative catalogue for those revisions.

| Plane | Payload and interpretation |
| --- | --- |
| `authorization` | The candidate gate MUST contain at least one condition or impediment. It proposes requirements for the context’s exact act. |
| `normative` | The object MUST also contain `rulings`, a nonempty set encoded as a duplicate-free array from `W` (wājib), `N` (mandūb), `M` (mubāḥ), `K` (makrūh), and `H` (ḥarām). Two empty guard arrays express an unconditional normative proposal within this exact scope. A text that excludes `H` proposes `["W","N","M","K"]` where supported. |
| `validity` | The object MUST also contain `verdicts`, a nonempty set encoded as a duplicate-free array from `preserves` and `nullifies`. Version 0.1 scopes this vocabulary to an act’s effect on an existing state of validity, such as ritual purity. Two empty guard arrays express an unconditional validity proposal within the exact scope. |

If a host later evaluates an adopted authorization gate, it MUST use the named scope and current admitted evidence view for the inquiry. Bind both at evaluation. For each premise the host supplies the in-scope bit and the admitted support for and against. Apply the Halaqa context gate, including the five premise statuses and its outcome precedence. Admission and authentication occur outside intake. This profile applies no defaults. A known active impediment defeats permission. A missing or contested impediment can keep permission unresolved or contested. Previous evidence views require reevaluation at a later act when the view changes. Authorization, normative judgment, and validity have distinct answer types. Only the adopted authorization rule enters the authorization evaluator. Commit policy remains with the circle.

For the same plane, exact context, and canonical condition and impediment lists, take the intersection of the proposed answer sets across the whole group. An empty intersection MUST open a normative or validity conflict review with every contributing clause. The whole group can conflict even when every pair shares a possible answer. Whether different guards overlap depends on the profile’s premise semantics and belongs to adoption review.

## 4. Produce a candidate and route review

A conforming processor MUST emit the version and SHA-256 of the exact standard file, a bundle digest, `state: "candidate"`, and a digest of the candidate. It MUST preserve document identity and revision, addressable source references, and the validated mappings. It MUST open review items for unresolved clauses, rules with missing authority references, rules with links marked `requires-review`, and empty normative or validity intersections identified in §3. Review items carry a stable ID, reason, question, affected record IDs, source references and open status. Stable review IDs support retries. Adjudication MUST also bind the candidate digest so an old decision cannot silently close an item after its source or mapping changes.

The normalized JSON object has the following fields.

| Field | Encoding |
| --- | --- |
| `standard`, `standard_sha256`, `state`, `bundle_sha256`, `candidate_sha256` | Version identifier, lowercase 64-hex digest of the standard, literal `candidate`, bundle digest, candidate digest |
| `documents` | Object keyed by document ID. Each value contains `document`, `revision`, and `document_sha256`. |
| `contexts`, `objectives`, `concerns`, `rules` | Objects keyed by clause ID. Each value contains the validated mapping and its `source`. |
| `review_queue` | Array ordered by review ID. Each item contains `id`, `domain: "document-intake"`, `kind` (`source` for unmapped clauses and `formalization` otherwise), `case`, `records`, `question`, `status: "open"`, `evidence`, and `decision: null`. |

A source reference adds `clause` and `text_sha256` to its document manifest. Its text digest covers the exact UTF-8 bytes of the decoded `text` field. The document digest covers its source-only projection with document ID, revision, and ordered clauses containing only ID and text. The bundle digest covers the combined parsed bundle, including its annotations, before normalization. The candidate digest covers the normalized object with `candidate_sha256` omitted. Canonical encoding sorts JSON object keys by Unicode code point, uses UTF-8 without a BOM or trailing newline, writes non-ASCII characters directly, and inserts no whitespace outside strings. It uses JSON’s short escapes for tab, newline, carriage return, backspace and form feed and lowercase four-digit escapes for other characters in U+0000–U+001F. The format admits Unicode scalar values and has no numeric fields. Source arrays preserve their order in their digests. Normalized ID arrays and links are sorted by ID, normalized ruling tags are ordered W, N, M, K, H, and validity tags are ordered `preserves`, `nullifies`.

A review item’s `case` is `unmapped`, `authority`, `concern`, `normative-conflict`, or `validity-conflict`. Its ID is `doc-intake:<case>:<clause-id>` for an individual record. For a group conflict, replace the clause ID with the SHA-256 of the canonical sorted array of the group’s clause IDs. `records` uses that ID order, and `evidence` lists the corresponding source references. Individual questions name the missing mapping, authority, or concern resolution. A group question asks the reviewer to resolve the mutually incompatible proposals.

## 5. State the guarantee for reuse

Cite the specific guarantee that supports the proposed reuse. Each applies to a named operation and its stated inputs.

| Guarantee | Contract | Lean model |
| --- | --- | --- |
| Typed construction and scope | A rule has one indexed answer plane. Every link of a valid basis agrees with the concern's scope and role. | `Proposal`, `Basis.Valid`, `valid_link_respects_scope_and_role` |
| Structural substitution | Atom maps compose. Injective renaming preserves guard well-formedness. Guard evaluation commutes with renaming when source evidence is the pullback of destination evidence. | `Guard.rename_id`, `Guard.rename_comp`, `Guard.rename_valid`, `Guard.resolve_rename` |
| Fresh admission | The host supplies adoption of the rule and admission of the exact evidence view. Evaluation requires the rule scope and the inquiry's current view binding. | `evaluated_requires_binding`, `stale_view_refused` |
| Exact answer preservation | For an inhabited answer type, the answer factors through a summary iff all full contexts with the same summary give the same answer. | `exact_reuse_iff`, `schedule_history_insufficient` |
| Gluing and conflict | Attributed point verdicts over the same situations admit a common assignment iff they have no point clash. It is unique on the covered situations. Same-scope, same-guard constraint proposals conflict iff the full group has no common answer. | `point_claims_glue_iff`, `point_glue_unique_on_coverage`, `scoped_conflict_iff` |
| Satisfaction-preserving translation | A guard in a Boolean target valuation holds iff the original guard holds in the reduct along the atom map. A profile migration needs a correspondence for the affected rules, admissible evidence, and interpretations before reuse. | `Guard.satisfaction_rename` |

The Lean model treats evidence, source interpretation, and adoption as inputs. Extraction fidelity, implementation correspondence for every JSON input, a site for gluing evidence-bearing judgments, and arbitrary profile migrations are open obligations.

## 6. Declare or adopt the standard

Publish the standard text and its exact SHA-256 together. A circle’s declaration should name the standard ID and digest, the circle and adopting authority, the declaration’s effective revision, and the conformance profile. Adoption of the intake standard sets the format for proposals. Adoption of a **rule** requires its own external authority decision bound to the candidate digest, precise context, and record IDs. The intake packet contains no grant, report admission, ruling, authorization receipt, or adoption record. Share user documents and candidate packets only under the circle’s disclosure policy. The standard text itself contains no user documents.

A declaration can use this form after the named adopting authority has approved it.

> The circle **[circle]**, by **[competent authority]**, adopts
> **halaqa.objective-intake/0.1** at SHA-256 **[exact digest]** from
> **[effective revision]** under **[conformance profile]** for the
> intake and review of structured user instructions.
