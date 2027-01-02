# The proofs, in Lean

[`ContextAlgebra.lean`](ContextAlgebra.lean) states and proves the rules behind the concepts on halaqa.io. [`Entry.lean`](Entry.lean) builds on it to model joining a circle, and [`Standing.lean`](Standing.lean) what follows once the circle accepts. None depends on anything beyond Lean itself. To check them with Lean 4.34.1:

```sh
mkdir -p build   # no output means every proof holds
lean -DwarningAsError=true -o build/ContextAlgebra.olean formal/ContextAlgebra.lean
LEAN_PATH=build lean -DwarningAsError=true -o build/Entry.olean formal/Entry.lean
LEAN_PATH=build lean -DwarningAsError=true -o build/Standing.olean formal/Standing.lean
```

| Concept on the page | Theorems |
| --- | --- |
| Context | `same_reports_same_answer` |
| Evidence | `Support.join_comm`, `join_assoc`, `join_idem`, `join_silent`, `support_append`, `repetition_adds_nothing` |
| Authority | `authority_narrows`, `linked_length` |
| Gate | `gate_open_iff`, `gate_open_with_defaults` |
| Verdict | `permit_iff`, `silence_is_not_permission`, `silence_needs_defaults` |
| Carrying, Summary | `descends_iff`, `not_descends` |
| Agreement | `agree_iff_no_clash` |
| The premise circuit | `circuit_correct` |
| Every drawn circuit and its animation | `scenes_correct`, `no_frame_is_taken_back`, `no_lamp_misleads`, `scenes_settle` |
| Joining a circle | `check_permit_iff`, `authentication_required`, `offer_alone_is_not_entry`, `delegation_stays_under_ceiling`, `standing_does_not_authorize` |
| [Following, weighing and consulting](Consultation.lean) | `follow_needs_no_consultation`, `never_invents`, `first_step_decides`, `consultation_never_widens`, `same_responses_same_course`, `dissent_is_kept`, `expectation_bound` |
| Defaults from maxims | `evidence_beats_default`, `presumed_absent_iff` |

**What this shows.** The rules hold for this small model. There are no gaps (`sorry`), and no axioms beyond Lean's standard `propext`, `Quot.sound` and `Classical.choice`.

**What it doesn't show.** The model leaves out signatures, time, revocation as an event, and how reports are admitted. It says nothing about running software. Which maxim supplies a default is an input, so the file proves nothing about Islamic law and issues no ruling.

Labels such as `P1` and `C3` in the comments number the protocol's [proof obligations](../docs/obligations.md). "In this model" marks results that cover only part of one.

[`ContextCircuits.lean`](ContextCircuits.lean) holds the circuits the site draws. Each is a
netlist, proved to light the lamps `ContextAlgebra` says it should in every setting, with
no frame of its animation showing a value it later takes back. `LEAN=lean formal/circuits.sh`
writes the site's copy and the frames its tests replay. The tests also read each drawing
back into a netlist. That step, and the player, are tested and not proved.

To show a circuit in any section of a page:

```js
import { mount } from './circuits/play.js';
mount(element, 'verdict', { t });
```

| Scene | Shows | Law |
| --- | --- | --- |
| `premise` | One premise, five lamps | `circuit_correct` |
| `verdict` | Two premises: the worst status decides | `circuit_correct`, `permit_iff` |
| `gate-2-1`, `gate-2-0`, `gate-1-1` | Conditions and impediments, with maxim 11 | `gate_open_with_defaults` |
| `presumption` | An unreported impediment, with and without a cited maxim | `presumed_absent_iff`, `evidence_beats_default` |
| `pooling` | Two agents' reports join | `support_append` |
| `delegation` | Passing authority on only narrows it | `authority_narrows` |

The gates take every premise as in scope. A new scene starts as a `Scene` in the Lean file,
then gets a layout in `public/src/circuits/scenes.js`.

[`ObjectiveIntake.lean`](ObjectiveIntake.lean) adds the typed proposal model and
the laws for scoped links, substitution, fresh admission, exact reuse, point
agreement, and satisfaction under renaming. [`ObjectiveIntakeCases.lean`](ObjectiveIntakeCases.lean)
contains the School Ops and sale fixtures. The [intake draft](../public/standards/objective-intake-0.1.md#5-state-the-guarantee-for-reuse)
names the theorem for each guarantee. The [replay instructions](../spec/intake/README.md)
check that the reference processor and Lean agree on the three fixture rule projections.

The [cross-circle pilot](interop/README.md) pairs `CrossCircle.lean` with
an executable Quint model. It records which properties have Lean proofs,
which behaviors TLC and Apalache checked, and what the shared replay compares.
`CrossCircleProgress.lean` proves eventual disposition under the pilot's
explicit service schedule assumption.

[PassiveBarrierReview.lean](PassiveBarrierReview.lean) replays a disputed
source combination and checks what changes when a summary forgets the
barrier in a synthetic wuḍūʾ fixture. The [source note and replay
instructions](../spec/intake/hanbali-passive-barrier.md) pin the attributed
readings and the open review question.

[`Halaqa.lean`](Halaqa.lean) is one self-contained file to check without a build:
`lean -DwarningAsError=true formal/Halaqa.lean`. It copies the context algebra and the
`HanbaliCwF` modules up to scoped rulings, and leaves out the later vector quorums and witness
designation. The modules are the source. `npm test` fails when a copy differs from its module.

[Witness designation](HanbaliCwFWitnessDesignation.lean) proves when discharge
evidence transfers between the communal and generic judgments. The context
algebra defines temporal histories and receipt-preserving transitions. The
[ADR 0001 ledger](CrossCircleDuties.lean) uses those transitions for separate
communal and personal entries. The
[bearer-specific model](HanbaliCwFWitnessObligations.lean) takes the governing
rule, the required act, and the applicable release judgments as inputs.
[Finite-set checks](HanbaliCwFWitnessObligationsCases.lean) cover a unique
coalition, an indispensable bearer with multiple feasible teams, and the
difference between arranging sufficient performance and personally performing.
The CwF history retains a verified release at its original observation time
as later readiness and authority change.

## Standing review

[Charter-scoped review](../spec/entry.md#charter-scoped-review) gives the
assumptions and theorem map. After the first three builds above, use Lean
4.34.1, Quint 0.35.1 and Python 3.10 or newer from the repository root.

```sh
export LEAN_PATH=build
lean -DwarningAsError=true -o build/StandingGovernance.olean formal/StandingGovernance.lean
python3 formal/interop/replay_standing.py
```

The [runner](interop/replay_standing.py) pins expected outcomes and runs
[Lean cases](StandingGovernanceCases.lean) and the [Quint projection](interop/standing.qnt)
on the same synthetic events. It compares every attempted step's result,
standing, admission history, epoch, ending bits, acceptance withdrawal,
partition and quarantine flags. A successful evidence or transport step
reports receipt of that event. Only the standing column answers the membership
question. The finite comparison omits raw signatures and internal peer state.
It provides test evidence for these fixtures only.

To audit every theorem in the extension after building it, run

```sh
{
  echo 'import StandingGovernance'
  echo 'open Halaqa.Standing.Governance'
  awk '/^theorem / {print "#print axioms " $2}' formal/StandingGovernance.lean
} > build/StandingAudit.lean
lean -DwarningAsError=true build/StandingAudit.lean
```

The extension uses only `propext` and `Quot.sound` across its 27 theorems.

Licensed under [Apache 2.0](../LICENSE).
