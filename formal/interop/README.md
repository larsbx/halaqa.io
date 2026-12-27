# Cross-circle report exchange

**Status:** Executable research pilot for [ADR 0001](../../docs/adr/0001-protocol-verification.md).
The transition rules below are synthetic. The pilot leaves governance,
interpretation of sources, and approval of actual acts with the applicable
authorities.

Circle A sends an immutable report to Circle B. The model follows one report
identity, one eligible destination reviewer, and two successive destination
contexts. The source envelope and its context are fixed throughout this
slice. B can prepare a full relay or a summary, but the grant modeled here
can authorize only the summary. This gives the checker an act that can be
proposed while it falls outside the grant.

## What the transitions mean

| Stage | Modeled transition and effect |
| --- | --- |
| Receive and authenticate | Receiving the source envelope makes it available in B. A repeated receipt of that same record preserves the state. Authentication can follow receipt. It supplies neither destination interpretation nor admitted evidence. |
| Interpret and admit | Alignment represents acceptance of one proposed interpretation in B. After alignment, B can admit support from the source or admit an opposing finding. Support and opposition are distinct bits. Repeating a source admission adds no support. Both bits present give a contested premise. |
| Open or prepare | Positive, uncontested admitted support lets B open a review duty under this synthetic profile. Opening the duty changes no grant. Preparation can record either proposed act for the pending duty and binds it to B's epoch, alignment and evidence view. |
| Commit or refer | Commit rechecks the exact plan against the current destination view and authorization. It requires a pending duty and a fresh receipt identity for this report and epoch. An authorized summary discharges the duty and records a receipt in one abstract transition. If the summary is unavailable, explicit referral records an escalation with no disclosure or discharge receipt. |
| Change destination context | Rotation to the next epoch preserves the authenticated source envelope, the old plan for comparison, and prior receipts. It resets B's local interpretation, admitted evidence, delegation and restriction. Any old pending duty is recorded as referred. Opening a new duty requires fresh destination admission. |

The receiver's authority is independent of the duty. Revocation or an
admitted restriction can block a prepared summary while the duty remains
pending. A renewed grant is considered in the pre-state of a later
commitment. A grant in one epoch supplies no grant in the next. The
restriction in this pilot is a destination qualifier scoped to that epoch.
The model accepts change events such as alignment, admission, grant, and restriction
as inputs from the corresponding competent role. It abstracts away how the
host establishes that role or validates the input.

The modeled effect is an abstract commitment. Its receipt binds the fixed
report and reviewer by the model's scope and records the proposed act and
view, the view at commitment, and the grant and restriction then in force.
Network delivery, a durable append, and downstream acknowledgement require
separate host transitions in a refinement. There is no clock in this slice.
The model allows repeated receipt to stutter, so eventual disposition needs
an explicit scheduling assumption.

These dynamics instantiate the questions in the
[protocol chapter](../../spec/verification.md#how-the-abstractions-relate-to-islamic-sciences).
They distinguish reassessing whether a rule applies in a destination
context, recording evidence from a distinct source, fulfilling a duty, and
establishing that an outcome eventually occurs. The draft comparisons with
*taḥqīq al-manāṭ*, *iʿtibār*, and individual or communal discharge provide
terms for scholarly review. Collective discharge requires a model with more
than the one bearer represented here.

## What is checked

| Evidence | Property and scope |
| --- | --- |
| [Lean](../CrossCircle.lean) | Commitment requires a pending duty, a matching view, current permission, and absence of a receipt in that context. Only the summary can be permitted. Opening a duty preserves the authorization answer. Cross-epoch plans are refused. Repeated receipt and repeated admission are inert. Contested evidence blocks summary authority. A receipt persists across any finite history of modeled events, including rotation or refusal. |
| [Quint](cross_circle.qnt) | A nondeterministic scheduler explores the permitted transitions without imposing an order beyond their guards. Invariants check admission and authentication, authority and freshness when committed, one receipt per epoch, and correspondence between discharge and receipts for both contexts. |
| [Trace replay](scenarios.json) | Replay compares the entire projected state, acceptance or refusal, evidence status, and authorization for both acts at each attempted step in Lean and Quint. Named outcomes in the fixture guard against two models agreeing on an unexpected result. |
| Check controls | Deliberately bypass the freshness check, bypass the authority check, and mark discharge without a receipt. Each control should yield a counterexample for the corresponding invariant. A separate temporal check asks for unconditional progress and is expected to find a pending review that never advances. |

## Verification record

| Check | Result on the pilot |
| --- | --- |
| Lean 4.34.1 | The model compiled with warnings treated as errors. Axiom inspection of the core authority, rotation binding, and receipt endpoints reported only standard Lean axioms. |
| Shared replay | Lean and Quint agreed on all 110 attempted steps across nine fixtures. |
| TLC safety and temporal receipt presence | Complete reachable-state search. TLC generated 4,047 states, found 504 distinct states, and reported search depth 19 with an empty queue. All five invariants and `receiptsPersist` passed. |
| Apalache 0.62.4 | Bounded symbolic check passed all five named invariants through eight transitions, including the initial state. The complete TLC run and the fixture that discharges in both epochs cover longer behavior. |
| TLC reachability | Reached a discharge in each epoch with both receipts, referral without any effect, and a pending duty with contested evidence. |
| TLC fault controls | Found counterexamples for stale commitment, commitment without authority, and discharge without a receipt. It also found a stuttering counterexample to unconditional progress. |

The checks above used the Quint model with SHA-256
`719a8cc3b2639ba6239f094277a7c18ea21071634d8ffe4a0287949fea00bae6`.

The evidence in this pilot concerns the model and the fixture projections.
Q19 remains open. F1, P6, P7, P9, and P10 have model evidence for the stated
slice. F2 needs justified progress assumptions. F3 needs a general
correspondence proof and a host adapter. See the
[proof obligations](../../docs/obligations.md).

## Replay

Use Lean 4.34.1, Java 21, and
[@informalsystems/quint](https://www.npmjs.com/package/@informalsystems/quint)
0.35.1 on the path. From the repository root, separate the Lean objects from
ordinary builds and run the shared fixtures.

~~~sh
mkdir -p build/interop
export LEAN_PATH="$PWD/build/interop"
lean -DwarningAsError=true -o "$LEAN_PATH/ContextAlgebra.olean" formal/ContextAlgebra.lean
lean -DwarningAsError=true -o "$LEAN_PATH/CrossCircle.olean" formal/CrossCircle.lean
python3 formal/interop/replay.py
~~~

The two model checkers use Apalache distribution 0.62.4. Run Apalache first so
Quint can obtain the distribution that also supplies the TLC backend.

~~~sh
model=formal/interop/cross_circle.qnt
quint verify "$model" --backend=apalache --apalache-version=0.62.4 --max-steps=8 \
  --invariants admittedInContext authorityAtCommit freshAtCommit oneReceiptPerContext dutyMatchesReceipt
quint verify "$model" --backend=tlc --apalache-version=0.62.4 --verbosity=3 \
  --invariants admittedInContext authorityAtCommit freshAtCommit oneReceiptPerContext dutyMatchesReceipt \
  --temporal=receiptsPersist
~~~

Run each negative control with the TLC backend and the corresponding
arguments below. The last row deliberately asks for progress without
fairness. A checker or translation error supplies no counterexample evidence.

| Control | Arguments | Expected witness |
| --- | --- | --- |
| Old plan | `--step=staleStep --invariant=freshAtCommit` | A commit using a plan from a stale view |
| Unauthorized effect | `--step=unauthorizedStep --invariant=authorityAtCommit` | An effect with an unsatisfied authority condition |
| False discharge | `--step=fakeDischargeStep --invariant=dutyMatchesReceipt` | A duty marked discharged with an empty receipt slot |
| Unconditional progress | `--no-invariant --temporal=unconditionalProgress` | An infinite execution where a pending first-context review has no disposition |

For reachability witnesses, run TLC with `--no-invariant --observation=NAME`
once for each of `secondDischarge`, `referredWithoutEffect`, and
`pendingConflict`. These witnesses exercise different paths through the
model. They give reachability evidence independently of a passing invariant.
