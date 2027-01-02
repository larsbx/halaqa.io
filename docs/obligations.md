# Proof obligations

**Every obligation is open for running software.** "Proved for the model" means a
theorem in [`formal/`](../formal/).

Write `S` for the full context snapshot and `κ(S)` for the part a certificate
binds.

| ID | Statement | Existing support | Today |
|---|---|---|---|
| P1 No default permission | `resolve(v) = Derived permit ⇒ Req ≠ ∅ ∧ ∀r ∈ Req, v(r) = holds` | `permit_iff`; gate regression tests | proved for the model; tested for the gate |
| P2 Order independence | `resolve` is invariant under reordering `Req` | `resolve_congr` | proved for the model; the gate's reason depends on order |
| P3 Lossless diagnosis | `D` is exactly the non-holding requirements | `mem_diagnosis` | proved for the model; **false** for the gate: first failure only |
| P4 Conservative refinement | On well-typed inputs where every status is `holds`, `fails` or `unresolved`, `resolve` permits iff the gate admits, and the gate's reason is in `D` | none | open |
| P5 Context identity | Equal `κ` implies equal results: `κ(S) = κ(S′) ⇒ resolve(S) = resolve(S′)` | `descends_iff` gives the general test; `scope_guard_descent_criterion` covers exact scope tests | **false** for `resolution_hash` as `κ`: it omits the clock and the revocation state, which change the result |
| P6 Authority at commitment | Each effect is authorized in its own pre-state, including after `resolve → revoke → commit` | `step_execution_authorized`, for an atomic model | partly tested, unproved: [gate audit](gate-audit.md), still open 1 and 6 |
| P7 Receipt persistence | Later events never erase a receipt; replay does not make it current authority | `run_receipt_persistent`, `run_execution_witness` | open for the durable log |
| P8 Delegation narrows | `child ≤ parent` in acts, tools, purpose, validity and depth, where `≤` is a preorder | `authority_narrows`, for scope only | scope proved for the model; purpose and depth checked in the gate |
| D1 Delegation binding | `permit` implies the proposal's author is the delegation's `to`, and its circle and time lie within the delegation | gate regression tests, no proof | tested at resolution and at commitment, unproved |
| D2 Delegation chain | A valid chain starts at a recognised authority, links each `from` to the parent's `to`, and has length at most the first `depth` plus one | `linked_length`, for length only | length proved for the model; not represented in the gate |
| D3 Attestation scope | An attestation changes the status only of premises about its own `claim` | none | not represented |
| E1 Entry check | `check` permits iff who is declaring is established and the declaration is signed and fits the charter | `check_permit_iff` | proved for the model |
| E2 Entry is local | A declaration for another circle, charter or epoch is `OutOfScope` | `other_place_out_of_scope` | proved for the model |
| E3 Entry diagnosis | There are no objections iff `check` permits | `no_objections_iff` | proved for the model |
| E4, E5 Acceptance | No entry without the circle accepting that exact declaration | `offer_alone_is_not_entry`, `changed_terms_are_not_entry` | proved for the model |
| E6 Standing is a ceiling | Authority under an entry stays within the charter and the declaration | `delegation_stays_under_ceiling` | proved for the model |
| E7 Standing is not authority | An act with another requirement that does not hold is not permitted by standing | `standing_does_not_authorize` | proved for the model |
| E8 Authentication required | `check` permits only with an authenticated session and a vouched-for key | `authentication_required` | proved for the model; the handshake is not represented |
| E9 Standing | `standing` permits iff the declaration passes `check`, the acceptance names it and is signed by someone empowered, and no ending stands | `standing_iff` | proved for the model; who is empowered is an input |
| E10 Acceptance is exact | An acceptance of another declaration is `OutOfScope` | `other_acceptance_out_of_scope` | proved for the model |
| E11 Endings last | Once an ending is admitted, no later report or default restores standing under that acceptance | `ended_stays_ended` | proved for the model; who may end standing is an input |
| E12 No silent standing | With no report about an ending, standing needs a cited default | `unreported_ending_needs_default` | proved for the model |
| E13 Scoped power | [Charter review](../spec/entry.md#charter-scoped-review) requires current grants for each power and rechecks withdrawals | `power_iff`, `review_iff`, `termination_iff`, `withdrawal_dominates`, `conflict_blocks` | proved for the model given admitted facts |
| E14 Fresh return | Each return adds a previously unused declaration after an unopposed ending, with a separate endorsement | `readmit_iff`, `unique_admissions`, `admission_live` | proved for the model given a complete history |
| E15 Recovery | Pooling admitted evidence preserves an ending and cannot select between divergent logs | `finish_exact`, `finished_stays_ended`, `recovery_agrees`, `fork_blocks` | proved for the model, global freshness open |
| P9 Question separation | No `NormResult` alone yields `permit`; no `AuthResult` alone yields a ruling | question-indexed `Answer` type | not represented |
| P10 Context transport | A result reused in a new context has re-admitted premises there | ACT-05 admission, bounded fragment | not represented |
| C1 Circuit agreement | The circuit in [resolution](../spec/resolution.md#circuit-form) equals `resolve` for every nonempty finite `Req` | `circuit_correct` | proved for the model |
| C2 No collapse | No gate output is used as a verdict; every Boolean projection names the verdict it views | source fixtures for the collapse boundary | not represented |
| C3 Gluing | `Conflict` over issuers is returned iff an obstruction exists, and `D` contains it | `agree_iff_no_clash`, for single verdicts; `no_glue_iff_obstruction`, `iglues_iff` | single verdicts proved for the model; `D` not represented |
| C4 Following | When a rule is followed, no response changes the course | `follow_needs_no_consultation` | proved for the model |
| C5 Nothing invented | Every act a course allows is an established rule's, a settlement's or an option on record | `never_invents` | proved for the model |
| C6 Consultation narrows | An act allowed after consultation was permitted before it, and concurrence never permits one that was not | `consultation_never_widens`, `allowed_is_permitted`, `concurrence_is_not_authority` | proved for the model |
| C7 Consultation converges | The same responses give the same course, in any order and however often repeated | `same_responses_same_course` | proved for the model; delivery is not represented |
| C8 Dissent and silence | Merging loses no disagreement, silence is not assent, and one origin counts once | `dissent_is_kept`, `silence_is_not_assent`, `same_origin_counts_once`, `backers_are_distinct` | proved for the model; how an origin is established is not represented |
| C9 Choice | Whatever may be chosen cites a proof, and no acceptable option cites a stronger one. If one option outweighs every other, it alone is left | `choice_is_among_strongest`, `higher_tier_decides`, `unfit_advantage_is_inert`, `what_prevails_is_chosen` | proved for the model; tiers and advantages are inputs |
| C10 Expectation | A decision fails in at most as many cases as its premises do, added together | `expectation_bound` | proved for the model |
| C11 Order of steps | A step decides once every step before it has settled nothing. In the default order, reconciliation comes first and weighing last | `first_step_decides`, `reconciliation_is_first`, `weighing_is_last` | proved for the model; the order, and the soundness of a recorded settlement, are inputs |
| C12 Agreement with the *uṣūl* model | On a shared finite fragment, under a stated translation, `course` and the *uṣūl* resolver give the same answer whenever one option prevails. Where none does, they differ only as [consultation](../spec/consultation.md#where-judgement-and-variation-belong) says | none; compared by reading only | open |
| C13 Conflict to course | A clash between issuers opens an inquiry whose options are exactly the clashing positions, and its course allows only those or refers | `agree_iff_no_clash` finds the clash and `never_invents` bounds the course; nothing joins them | open |
| C14 General rule, specific exception | A rule carried from a general context to a narrower one applies there unless a cited exception covers the case, and outside the exception it still stands | `HanbaliCwF` has substitution between contexts, with no exception | open |
| C15 Intake as a CwF | Under a stated translation from [objective intake](../public/standards/objective-intake-0.1.md) to `HanbaliCwF`, renaming a guard is substitution, a bound and admitted view gives the same outcome in both models, and a stale view supplies no evidence | `resolve_rename` and `stale_view_refused` in the intake model, and the CwF's substitution laws; nothing joins them | open |
| C16 Gluing evidence | For a stated class of covers, and under stated conditions on the evidence family, evidence on each part that agrees on every overlap comes from exactly one piece of evidence over the whole. A mismatch on an overlap is returned as an obstruction | `point_claims_glue_iff` and `point_glue_unique_on_coverage`, for single verdicts; `HanbaliCwF` has no covers | open |
| C17 Satisfaction across vocabularies | For each supported map of vocabularies, a translated rule holds in a case iff the original holds in that case read back along the map, including rules whose judgments depend on evidence | `satisfaction_rename`, for guards of conditions and impediments only | open beyond those guards |
| M1 Qualifier integrity | If a report's signature verifies, its content and `qualifiers₀` are exactly what the author signed | `origin_binding` in [W3](../spec/web/report-auth.md) | conditional on signature soundness and faithful encoding, host open |
| M2 *Isnād* well-formed | In an `Isnad`, each narration after the first has as `from` the previous `by`, and the last `by` is whoever conveyed it | none | not represented |
| M3 Convergence | Nodes with the same records and the same context resolve every act identically | `same_reports_same_answer`, [W5](../spec/web/sync.md) `slice_repair`, `visible_converges` | W5 proves inventory and fixed-reader projection laws for the model. Host correspondence remains open |
| M4 Relay discipline | A conforming node forwards only on `Derived permit` for `relay` | P1 | not represented |
| M5 No false corroboration | Repeating a route, or adding duplicate copies, never changes a premise's status. A new route can, by its own findings | `repetition_adds_nothing`, for exact duplicates | duplicates proved for the model; routes not represented |
| V1 Verification first | A report has a status only if some route meets the three conditions asked of a route and the report meets the other two, and a copy whose signature fails gets none | `permit_iff` once verification is stated as an instance; the site's example tests it | not represented |
| V2 Separation | Authentication alone never changes a finding or a proof, and neither a sound *isnād* nor a proof authenticates a sender | `review_unchanged`, `review_cannot_authenticate`, `answer_unchanged` | [W3 observation model](../spec/web/report-auth.md) only, host open |
| V3 Fixed standards | A judgement names every standard it used, and equal ids mean equal text | collision-resistance assumption needed | not represented |
| V4 Standards bind | No term a circle adds yields `permit` for an act its standards forbid | none | not represented |
| V5 Routes judged separately | A report is rejected only for its own *shudhūdh* or *ʿilla*, never for its routes; one sound route suffices whatever the others show; conditions met on different routes are never combined ([report](../spec/report.md#verification)) | none; the site's example tests it | not represented |
| F1 Duty binding and disposition | A discharge, breach, or escalation is bound to its exact adopted duty, bearer or eligible group, and applicable context. A duty supplies no authorization for its means. | [Authorization and normative resolution](../spec/resolution.md), [single-reviewer pilot](../formal/interop/README.md) | open, with pilot evidence for discharge and referral |
| F2 Progress under assumptions | For each selected review duty, state the conditions on scheduling, availability, and delivery that suffice for a disposition, and prove the proposed progress property under those conditions. | `Schedule.eventual_disposition`, [scheduled pilot](../formal/interop/README.md#progress-under-fair-service) | proved for the model with fair service, host scheduling open |
| F3 Behavioral and host correspondence | Relate behavioral evaluations to the semantic model and show that covered host steps preserve each abstract invariant under explicit adapter and environment assumptions. | [Shared Lean and Quint trace replay](../formal/interop/README.md#replay), [host overlap and capture checker](../formal/interop/README.md#host-replay-and-correspondence) | cross-circle host correspondence open |

M2 concerns form only. It cannot show that a named handover took place or that no
narrator was left out. Those are findings on *ittiṣāl* and *ʿilla*.

Theorems named here are about models, not about the running gate. Those from
the *uṣūl* repository's `Cat.Sheaf`, `Schema`, `Sadi`, `Qawaid`,
`Typing.IDAContext` and `IDAGuardedContext` modules were rebuilt at the pinned
revision. Other cited theorems were only read. Using one
here requires an adapter and a proof that its hypotheses hold. P5 also needs
the full dependency set, including defaults, defeaters and completeness
assumptions, not only the scope key.

**Evidence required per obligation:** a Lean statement and proof without
unlisted axioms; an executable reference; and accepted, rejected and mutated
vectors that the implementation must match. Vectors alone do not discharge
an obligation.

## Order of work

1. ~~Close the fail-open cases in `BuzzBridge`.~~ Done in [PR #568][fix].
2. ~~Bind each delegation to its recipient, circle and period in
   `BuzzBridge` (D1).~~ Done for `resolve/1` in [PR #571][bind], and
   at commitment in PRs [#573][commit] and [#574][record].
3. Settle the records in [`spec/`](../spec/); prove V1 to V5, M1 to M3, M5, D2
   and D3 with signatures as an explicit assumption. Decide how a
   proposal refers to its evidence, so that a certificate can name it.
4. ~~Specify `Status` and `resolve` in Lean; prove P1 to P3 and C1.~~ Done for
   the model in [`ContextAlgebra.lean`](../formal/ContextAlgebra.lean), with cited defaults. `Result` still lacks its
   diagnosis `D` as part of the returned value.
5. Prove P4 against a model of the gate; compare it with the Elixir code on
   shared vectors.
6. Choose the account of context from [research](research.md). Define `κ` and prove P5 and P8. Then settle P6 and P7 at the durable commit
   boundary.
7. Add `Q_norm`, C2, C3, M4, P9 and P10 only after the open [decisions](decisions.md).
8. Prove C12 against vectors shared with the *uṣūl* repository (its milestone M17).
   C13 follows C3. None of them adopts a rule: which exceptions and
   settlements are sound stays an input.
9. For the [categories with families model](../formal/HanbaliCwF.lean), C14 to C17 are what is left.
   C14 needs nothing from C12 and can go first. C15 comes before C17, which extends its
   translation to dependent judgments. C16 needs a choice of covers, kept as a parameter.

**Claim rule.** Until P1 to P6, D1 to D3, E1 to E12 and M1 to M5 hold for the implementation in use,
describe the concepts as a *design* and the theories as *candidates under
comparison*. Do not say the protocol "implements" or "is verified by" any of
them. The same rule covers the Islamic terms: say "counterpart" or "compare
with", never "equivalent". It covers V1 to V5 too: until they hold, do not say
that Halaqa verifies reports, only that it is designed to.

[fix]: https://github.com/larsbx/biz-kit/pull/568
[bind]: https://github.com/larsbx/biz-kit/pull/571
[commit]: https://github.com/larsbx/biz-kit/pull/573
[record]: https://github.com/larsbx/biz-kit/pull/574
