# ADR 0001 — Verification of agent interoperability

**Status:** Proposed for owner review. See Q19 in the
[decision register](../decisions.md).

## Context

Halaqa needs to model interactions among independently configured agents.
The protocol separates evidence and provenance, context and admission,
normative judgment, authority to act, and the history of committed effects.
The [protocol chapter](../../spec/verification.md) defines the modeling scope
and relates the abstractions to the functions they can represent in Islamic
legal and textual reasoning. The scope of legal categories, authority of
sources, and circle adoption policies remain questions for their respective
authorities.

The existing [Lean model](../../formal/README.md) supplies results about
specified rules and data. Interoperability also needs a behavioral model with
distinct participants, local views, and event schedules. The architecture
should connect them so that the context, obligation, and authority meanings
used in a proof are the ones the behavioral checks exercise.

## Abstractions the toolchain needs to preserve

| Abstraction and function | Classical comparison | Consequence for the design |
| --- | --- | --- |
| Applicability and context change | A *sharṭ* or *māniʿ* can change the applicable judgment. *Taḥqīq al-manāṭ* asks whether the relevant ground is present in the new case. | Keep the applicability predicate, context transformation, and destination admission as independently checkable operations. |
| Restriction, reconciliation, and interpretation | *Takhṣīṣ*, *taqyīd*, and *jamʿ wa-tawfīq* raise questions of scope and compatibility. Comparing readings can also change the interpretation. | Make it possible to test scope restriction, overlap agreement, and truth preservation under a specified translation separately. |
| Action over time and discharge | Individual and communal duty differ in whose performance suffices. *Istiṣḥāb* and an established defeater have different effects on continuity. | A normative judgment needs a model of what is owed and what discharges it. A behavioral model needs a distinct property for eventual disposition. |
| Evidentiary change and provenance | *Isnād*, *iʿtibār*, and *tarjīḥ* ask about transmission, corroboration, and grounds for preference. | Represent arrival order, source identity, dependence, and admission independently so that extra copies and better support can have different effects. |
| Historical and discourse context | *Asbāb al-nuzūl*, *ʿumūm al-lafẓ*, and *iltifāt* distinguish occasion, scope, and changes of address. | A model needs independent context coordinates for these functions. A change in one proves nothing about the others without a preservation claim. |

## Options and trade-offs

| Option | What it brings | Trade-off and reason to choose it |
| --- | --- | --- |
| Lean alone, with mathlib where needed | Kernel-checked statements and proofs over arbitrary modeled participants and histories where a theorem establishes that scope. Reusable category and sheaf constructions. | Exploration of distributed schedules requires an executable model and search support. Prefer it for the semantic core and general proofs. [Mathlib sheaf definitions](https://leanprover-community.github.io/mathlib4_docs/Mathlib/CategoryTheory/Sites/Sheaf.html) |
| Quint with TLC and Apalache | A typed, executable behavioral model with one authoring language and two search strategies. Quint Choreo can supply message passing, participant state, and environment abstractions. | A separate Lean correspondence boundary remains. Check backend support for the model constructs and replay each result at the right bound. Prefer this option for early interaction modeling if it preserves Halaqa's semantic distinctions without two hand-maintained behavioral specifications. [Quint model checkers](https://quint.sh/docs/model-checkers) · [Choreo](https://quint.sh/docs/choreo) |
| TLA+ as the behavioral source | Direct control of action and temporal formulas, stuttering, fairness, and refinement. TLC and Apalache can run supported specifications. TLAPS can check proofs in the supported fragment. | This adds a separate behavioral language alongside Lean. Choose it if direct temporal or refinement notation is important to a scenario, or if an existing TLA+ specification can be reused. [TLA+ tools](https://lamport.azurewebsites.net/tla/tools.html) · [Refinement mappings](https://www.microsoft.com/en-us/research/publication/the-existence-of-refinement-mappings/) |
| Veil and Loom in Lean | A candidate for using executable checks and automated or interactive proof over a common Lean-embedded model. | Check how well the supported fragment represents local contexts, indexed duties, and the temporal properties required here. Prefer it if a representative prototype gives usable counterexamples and materially reduces translation and maintenance. [Veil in Lean](https://lean-lang.org/use-cases/veil/) |
| Replay and host refinement | Tests the effect of adapters, transaction boundaries, and external services on modeled traces. A refinement proof states what real executions must preserve. | Observed runs give sampled evidence. Proving refinement costs implementation work and depends on accurately modeling the host and its environment. Use it for claims about deployed behavior. [Model-based testing](https://quint.sh/docs/model-based-testing) |

## Proposed direction

Keep the contextual and deontic semantics in Lean. Start with one behavioral
specification in Quint to compare a small complete TLC model with targeted
Apalache checks. Try Veil on the same slice before committing to a permanent
second specification language. The alternatives in this ADR are candidates
and their relative costs are estimates.

Keep a shared event vocabulary and common trace projections at the boundary
between the semantic model, behavioral model, and host. A projection describes
which events are represented and how the relevant evidence, context, duties,
and effects correspond. Preservation laws remain obligations until proved.
Compare success, refusal, conflict, and unresolved outcomes as distinct results.

## Evaluation criteria

| Criterion | Evidence to compare |
| --- | --- |
| Expressiveness | Represent distinct source and target contexts, conflicting evidence, duties that can be breached, and the separation of authority from normative status. Identify any encoding that drops information needed for a guarantee. |
| Coverage and accuracy | Produce a reachable example of each obligation trigger and detect a deliberately changed rule for stale scope, repeat evidence, unauthorized effects, or wrongful discharge. Record finite scopes and steps. |
| Trace usefulness | Explain a counterexample in terms of named agents, standards, admitted records, state changes, and the authority or duty at issue. Replay an equivalent trace at the host boundary where feasible. |
| Cost | Record modeling duplication, effort to change a rule, runtime and memory, and which checks can run routinely in CI. Compare TLC and Apalache separately because their search bounds differ. |
| Strength of assurance | Show which facts have Lean proofs, which properties hold for a finite model or through a depth, and which observed executions the real host matches. Track proof of host refinement separately. |

Evaluate the scenario families in the
[protocol chapter](../../spec/verification.md#scenarios-and-the-evidence-they-need).
Retain the [existing claim rule](../obligations.md). The backend choice and
implementation verification remain open.

## Cross-circle pilot

The [pilot record](../../formal/interop/README.md) identifies the authority,
evidence, and duty transitions exercised by the Lean and Quint versions.
It gives the two checkers' scopes and the replay boundary between the models.
Use it as evidence for the evaluation above. The
[scheduled pilot](../../formal/interop/README.md#progress-under-fair-service)
proves disposition under weak fairness of an explicit review turn.
Supporting that turn on a running host and extending it to more participants
remain open. The [host replay note](../../formal/interop/README.md#host-replay-and-correspondence)
records the verified overlap and the missing cross-circle interface.

## Scoped duties and time

The [context algebra](../../formal/ContextAlgebra.lean) defines histories,
receipt-preserving duty transitions, and the implication from weakly fair
service to eventual disposition. The [CwF model](../../formal/HanbaliCwFWitnessObligations.lean)
checks a release against the rule at the time of its observation and retains
that result in the history. Approval for a named assignment and its
performance evidence are separate premises.

The [duty ledger](../../formal/CrossCircleDuties.lean) extends the context
pilot. Each epoch has a communal entry and separate personal order slots.
The same bearer can hold multiple orders. Factual admission requires
explicit approval and evidence of an indispensable contribution. An
executive order names a bearer and an act. A sufficient performance receipt
changes the communal entry alone. Personal performance requires the named
bearer's own receipt, while an assurance receipt also cites an already
recorded communal completion. Receipt admission checks current authority,
scope, and the recorded assignment.

Revocation blocks new effects. Duplicate or stale receipts leave the ledger
as it was. Rotation refers unresolved entries from the old epoch and
preserves completed entries. A pending order can reach fulfillment or
referral through a review turn. Lean proves eventual disposition under
weakly fair service for that order. The finite Quint model checks receipt
persistence and progress for the first order under the stated fairness
assumption. The replay script checks the temporal model's discrete events
in both languages. The adapter still supplies independently admitted
approval, feasibility, and receipt evidence. The modeled review schedule
remains an assumption about a real host.
