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

Q19 remains open. F1, P6, P7, P9, and P10 have model evidence for the stated
slice. The progress theorem below addresses F2 under model-level scheduling
assumptions. F3 still needs host correspondence. See the
[proof obligations](../../docs/obligations.md).

## Progress under fair service

A review turn checks the **current** state when it is scheduled. When the
summary is permitted it prepares that summary and commits it, with no
interleaving between those two modeled events. When the summary is unavailable
it takes the existing referral step. The turn takes one or two original
model transitions, as `service_refines_events` proves. A host that yields
between preparation and commitment would need its own scheduling model or
transaction argument.

Weak fairness here means that if the review turn stays enabled from a
position onward, the scheduler eventually takes it. The model keeps a
pending duty eligible for service even when its authority or evidence changes,
because its next turn can choose referral. A destination rotation can also
refer a pending first-epoch duty. The theorem
`Schedule.eventual_disposition` proves that every pending duty of either
epoch eventually becomes discharged or referred on a fair execution.
Referral is a disposition for this liveness claim and remains distinct from
fulfillment. Fair service supplies no real-time deadline or host guarantee.

The [scheduled Quint model](cross_circle_progress.qnt) adds the same service
turn to the original transitions. TLC checked progress under weak fairness,
receipt presence, and six safety invariants over **504 distinct states**
(4,207 generated, reported depth 17, empty queue). Examining the same model
without fairness yielded a stuttering counterexample. The Lean theorem and
the service bound compiled with warnings as errors. The axiom audit
reported only standard Lean axioms.

~~~sh
lean -DwarningAsError=true -o "$LEAN_PATH/CrossCircleProgress.olean" formal/CrossCircleProgress.lean
progress=formal/interop/cross_circle_progress.qnt
quint verify "$progress" --backend=tlc --apalache-version=0.62.4 --step=scheduledStep \
  --invariants admittedInContext authorityAtCommit freshAtCommit oneReceiptPerContext \
    dutyMatchesReceipt serviceEnabledWhenPending --temporal=progressUnderFairService,receiptsPersist
quint verify "$progress" --backend=tlc --apalache-version=0.62.4 --step=scheduledStep \
  --no-invariant --temporal=eventualDisposition
~~~

The last command should report a temporal counterexample. The scheduled Quint
model checked above has SHA-256
`fa02cae759a6506d474e2c077ae42bc2bd7d715a053583d68a37fa43eeed54f7`.

## Host replay and correspondence

The available runtime exercised two actual MCP subprocesses with a
disposable database and the synthetic single-circle relay. Five shared
observables agreed with the cross-circle fixtures after projection: grant-backed
permission, unresolved evidence, conflicting evidence, refusal after
withdrawal, and preservation of one recorded effect on replay. An existing
receipt returned by a retry was counted as an acknowledgement of the prior
effect. The simulated inbox count provided the separate effect observation.

The deployed viewer exposes replay results. The available single-circle MCP
runtime supplies no independent cross-circle alignment, epoch rotation,
summary-versus-full authorization, or discharge/referral observation. The
nine full cross-circle traces therefore remain pending on a host that exposes
those operations and their observed state. Neither the five shared
comparisons nor the scheduler proof shows that a running host implements the
full protocol or meets the fair-service assumption.

[The capture checker](check_host_replay.py) compares a complete, independently
collected host projection with the same Lean fixture evaluator. Supply a JSON
object with `format: "halaqa.cross-circle.capture/1"`, a nonempty
`hostRevision`, and `scenarios` in fixture order. Each scenario contains its
`name`, its observed `initial` state, and `steps`. Each step contains its
`event`, observed `accepted` and `state`, and observed `status`,
`summaryAuth`, and `fullAuth`. The state projection matches
[the Lean exporter](../CrossCircleCapture.lean). Collect it from actual
host observations under an identified adapter and revision.

~~~sh
python3 formal/interop/check_host_replay.py /path/to/observed-host-capture.json \
  --expected-host-revision "$TRUSTED_HOST_REVISION" \
  --expected-capture-sha256 "$TRUSTED_CAPTURE_SHA256"
~~~

Supply the expected revision and capture digest from a trusted execution
receipt outside the capture being checked. The checker binds the JSON bytes
to that digest and its declared revision to the expected revision. A
successful comparison checks finite trace correspondence for the captured
cases. It requires the entire ordered suite, including refusals, initial
state, and receipt history. General refinement still requires a mapping from
concrete host steps and effects to model transitions, along with evidence
that the host's scheduler implements the required service.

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
lean -DwarningAsError=true -o "$LEAN_PATH/CrossCircleCapture.olean" formal/CrossCircleCapture.lean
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

## Scoped-duty replay and temporal check

[A second suite](duty_scenarios.json) compares every attempted step of both
ledgers. The fixture expectations cover a sufficient performance by another
agent, approval and indispensability for factual assignments, different
receipts for performance and assurance, separate orders for the same
bearer, revocation, duplication, referral, and epoch rotation. Build
`CrossCircleCapture` and `CrossCircleDuties` after the original context modules
when running outside CI.

~~~sh
python3 formal/interop/replay_duties.py
quint verify formal/interop/cross_circle_duties.qnt --backend=tlc \
  --apalache-version=0.62.4 --init=initLedger --step=ledgerStep \
  --invariant=personalReceiptsBound --temporal=ledgerTemporal
~~~

The TLC check uses two epochs and two personal order slots in the first
epoch. It checks the bearer on admitted receipts, persistence for the cells
reachable in that slice, and eventual disposition of the first order under
weak fairness of its review turn. The Lean trace theorem applies to a
chosen personal key under the stated trace and fairness premises. Fixture
replay covers additional actions beyond the finite TLC slice.
