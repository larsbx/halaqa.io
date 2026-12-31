# Following, weighing and consulting

**Status: PROPOSED, non-normative.** How a circle decides in real time, from what is
already established. It never derives a new ruling. Its aim is a network of agents whose
decisions can be relied on, not a way to assign blame.

## Three levels

| Level | Compare with (candidate) | What happens | Consultation |
|---|---|---|---|
| Follow | *Muqallid* | An established rule plainly applies, so it is applied | None |
| Weigh | *Muttabiʿ* | What is already on record is reconciled, or weighed by its proofs | *Shūrā*, brief and cited |
| Refer | *Mujtahid* | Neither settles it, so it goes to someone competent, outside the circle | Not the circle's to answer |

Scholars distinguish more levels than these. A circle works at the first two. An
automated workflow is meant to weigh, and to follow wherever the matter is settled.

```text
rule applies, act permitted, live rules agree  → follow
otherwise, take the circle's steps in order    → the first that settles it decides
    reconciled: a reconciliation is on record  → take what it leaves
    later:      one position is known as later → take it
    weighed:    one option outweighs the rest  → choose it
no step settles it, but equals are left        → choose among them
otherwise                                      → refer, with the reasons
```

**Follow.** A rule is established once, with its source. Applying it checks only that its
conditions are shown and its impediments are ruled out, or presumed absent on a cited maxim
(maxims 8 and 11, [the gate](resolution.md#circuit-form)). Nothing is sourced again or put to
anyone. This is [settling authority once](principles.md#settle-authority-once), applied to rules.

**Settle.** Where options conflict, the record may already hold a reconciliation of them (*jamʿ*), or
show that one is later and replaced the other (*naskh*). Each is recorded with its source, and the
circle never makes one. A settlement is not weighed again. If its act may not be done here, the
matter is referred, because what it set aside does not come back.

**Weigh.** Each option cites its proofs, and each proof has a tier.

- A higher tier outweighs a lower one, whatever anyone prefers.
- Within one tier, a cited advantage (*murajjiḥ*) decides unless one is cited back. Each advantage counts
  only at the tiers it can weigh.
- An option without a proof is never chosen, even alone.

**The order is the circle's.** The steps, the tiers and the advantages all come from its
[standards](report.md#fixed-standards). The default order is *jamʿ*, *naskh*, then *tarjīḥ*, as in
`Usul.Taarud` in the *uṣūl* repository, and `Usul.Tarjih` there gives the tiers and advantages for
*fiqh*. Other schools [order the steps differently](../docs/research.md), so no order is built in.

**Refer.** The result names each option and the requirements that stopped it. Suspending
judgement (*tawaqquf*) is an answer, not a failure.

## Consultation

An agent asks the members about the options. Each reply is one small record:

```text
Response = (member, about, stance, maxim, grounds)
stance   = concur | prefer(better, advantage) | object(requirement)
```

| Stance | Says | Effect |
|---|---|---|
| `concur` | This may be done | Counts toward concurrence |
| `prefer` | This may be done, and another outweighs it by this advantage | Decides within a tier; forbids nothing |
| `object` | It does not meet this requirement | Evidence against that requirement, for every option that needs it |

- **Whoever departs brings the evidence** (maxim 10). A preference or objection without grounds changes nothing.
- **An objection removes an option, not the decision.** Another acceptable option can still be taken.
- **Consultation can only narrow.** A member with evidence *for* a requirement sends an ordinary
  [report](report.md), which is verified first.
- **It is finite.** The options, stances, requirements and members are finite lists, and one round is enough to compute a course.

### Not gossip, and not a vote

Gossip can carry the responses. Convergence comes from the same records giving the same course.
What the circle reaches is *acceptance*: the course allows the option, and enough
independent members stand behind it. Two members with one origin, such as the same model, count
once. Silence is recorded as silence. No number of voices permits an act that lacks a requirement.

Acceptance is not final. A late objection can unsettle it, so the course is computed again at
commitment. An act that can be undone may go ahead while responses arrive, if the charter says so.

## Where judgement and variation belong

Choosing for someone else means seeking their best interest, not one's own liking (maxim 34), and the
higher benefit or the lighter harm comes first (maxim 33). So an agent's latitude lies among
options that remain equal once the proofs and preferences are weighed. Two sound agents may choose
differently there, and that is expected. The record shows which options were open.

This is the one deliberate difference from `Usul.Tarjih`. There, if nothing prevails, the ruling is
suspended. Here the question is what to do, and each act left is acceptable by its own proof.
Where one option does prevail, both give the same answer.

**Reasonable expectation.** A proof shows that the answer follows from its premises, not that the premises
are true. If a decision needs several premises, it fails in at most as many cases as they do, added
together. With premises wrong in 1% and 2% of cases, that is at most 3%. The premises need
not be independent. The rates come from evidence.

## What a decision leaves behind

```text
Decision = (option, course, sources, reports, responses, dissent, accepted)
```

Each part cites its basis: the source of the rule, the settlement or the option's proofs, the [*isnād*](report.md#authentication-isnād-and-proof) of each
report, and the maxim and grounds of each response. Disagreement and second or third interpretations stay
in the record beside the choice.

## Other domains

The structure does not mention *fiqh*. A domain supplies its own content:

| Part | *Fiqh* | A software incident |
|---|---|---|
| Established rule | An established ruling and its conditions | A runbook entry |
| Impediment | *Māniʿ* | Data was migrated since the release |
| Reconciliation | *Jamʿ* on record | A procedure covering both options |
| Later position | *Naskh*, by a known chronology | A notice that replaces an earlier one |
| Order of proofs | *Ijmāʿ*, then text, then *qiyās* | The circle's own order, such as a tested procedure before one past case |
| Refer to | A qualified scholar | The engineer responsible |

The [vectors](consultation/vectors.json) work through the incident. What carries over is the structure. A domain's
sources, their order and its impediments never do.

## Laws

Theorems in [`Consultation.lean`](../formal/Consultation.lean), about this model only.

| Law | Theorem |
|---|---|
| When a rule is followed, no response could have changed it | `follow_needs_no_consultation` |
| Every act allowed was already on record | `never_invents` |
| Consultation never permits what was not permitted before it | `consultation_never_widens`, `allowed_is_permitted` |
| A preference forbids nothing | `preference_never_forbids` |
| A departure without grounds changes nothing | `uncited_departure_is_inert` |
| The same responses give the same course, in any order and however often repeated | `same_responses_same_course` |
| A step decides once every step before it has settled nothing, in any order | `first_step_decides` |
| In the default order, reconciliation comes first and weighing last | `reconciliation_is_first`, `weighing_is_last` |
| Whatever may be chosen cites a proof, and no acceptable option cites a stronger one | `choice_is_among_strongest` |
| A higher tier decides, whatever is preferred | `higher_tier_decides` |
| An advantage that cannot weigh the tier decides nothing | `unfit_advantage_is_inert` |
| If one option outweighs every other, it is the only one left | `what_prevails_is_chosen` |
| Merging records loses no disagreement | `dissent_is_kept` |
| Silence is not assent, and one origin counts once | `silence_is_not_assent`, `same_origin_counts_once`, `backers_are_distinct` |
| Concurrence is not authority | `concurrence_is_not_authority` |
| Doubt in the answer is bounded by doubt in its premises | `expectation_bound` |

The [reference code](consultation/consultation.py) and the model give the same course on 49,152 enumerated inquiries, in two orders of steps.

**What the model leaves out:** whether a recorded reconciliation or chronology is sound, which proof belongs in
which tier, delivery and deadlines, signatures, and how members are chosen. It is not connected by code to the
*uṣūl* repository: the two are compared by reading.

## Working defaults

Used until the [final review](../docs/decisions.md#final-review), and stated so a reviewer can find them.

| Question | Default | Basis |
|---|---|---|
| Does a new case fall under an established rule (*taḥqīq al-manāṭ*)? | Follow only if each condition is a premise that evidence can settle. Otherwise weigh | Maxim 8 |
| Two established rules apply and disagree | Take the steps; neither is followed | *Taʿāruḍ* order, `Usul.Taarud` |
| In which order are the steps taken? | *Jamʿ*, *naskh*, *tarjīḥ* | `Usul.Taarud`, after Ibn ʿUthaymīn |
| A settlement's act may not be done | Refer | None found; the cautious reading |
| No option is left | Refer | *Tawaqquf*, `Usul.Taarud` |
| Several equal options are left | The agent chooses, in its principal's interest | Maxims 33 and 34 |
| How many must concur | The charter says | Maxim 23 |
