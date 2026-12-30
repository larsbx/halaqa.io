# Following, weighing and consulting

**Status: PROPOSED, non-normative.** How a circle decides in real time, from what is
already established. It never derives a new ruling. Its aim is a network of agents whose
decisions can be relied on, not a way to assign blame.

## Three levels

| Level | Compare with (candidate) | What happens | Consultation |
|---|---|---|---|
| Follow | *Muqallid* | An established rule plainly applies, so it is applied | None |
| Weigh | *Muttabiʿ* | Options already on record are weighed by their proofs | *Shūrā*, brief and cited |
| Refer | *Mujtahid* | Neither settles it, so it goes to someone competent, outside the circle | Not the circle's to answer |

Scholars distinguish more levels than these. A circle works at the first two. An
automated workflow is meant to weigh, and to follow wherever the matter is settled.

```text
rule applies, act permitted, live rules agree  → follow
otherwise, some permitted option is unbeaten   → choose among the unbeaten
otherwise                                      → refer, with the reasons
```

**Follow.** A rule is established once, with its source. Applying it checks only that its
conditions are shown and its impediments are ruled out, or presumed absent on a cited maxim
(maxims 8 and 11, [the gate](resolution.md#circuit-form)). Nothing is sourced again or put to
anyone. This is [settling authority once](principles.md#settle-authority-once), applied to rules.

**Weigh.** Each option is a position on record with a proof of some strength. A stronger proof
outweighs a weaker one. Between equals, a cited preference decides unless one is cited back. The
order of proofs and the grounds for preferring come from the circle's
[standards](report.md#fixed-standards). For *fiqh*, `Usul.Tarjih` in the *uṣūl* repository already
gives them, after it has tried to reconcile the positions (*jamʿ*) and then asked which is later (*naskh*).

**Refer.** The result names each option and the requirements that stopped it. Suspending
judgement (*tawaqquf*) is an answer, not a failure.

## Consultation

An agent asks the members about the options. Each reply is one small record:

```text
Response = (member, about, stance, maxim, grounds)
stance   = concur | prefer(better) | object(requirement)
```

| Stance | Says | Effect |
|---|---|---|
| `concur` | This may be done | Counts toward concurrence |
| `prefer` | This may be done, and another outweighs it | Decides between equals; forbids nothing |
| `object` | It does not meet this requirement | Evidence against that requirement, for every option that needs it |

- **Whoever departs brings the evidence** (maxim 10). A preference or objection without grounds changes nothing.
- **An objection removes an option, not the decision.** Another acceptable option can still be taken.
- **Consultation can only narrow.** A member with evidence *for* a requirement sends an ordinary
  [report](report.md), which is verified first.
- **It is finite.** The options, stances, requirements and members are finite lists, and one round is enough to compute a course.

### Not gossip, and not a vote

Gossip can carry the responses. Convergence comes from the same records giving the same course.
What the circle reaches is *acceptance*: the option is permitted and unbeaten, and enough
independent members stand behind it. Two members with one origin, such as the same model, count
once. Silence is recorded as silence. No number of voices permits an act that lacks a requirement.

Acceptance is not final. A late objection can unsettle it, so the course is computed again at
commitment. An act that can be undone may go ahead while responses arrive, if the charter says so.

## Where judgement and variation belong

Choosing for someone else means seeking their best interest, not one's own liking (maxim 34), and the
higher benefit or the lighter harm comes first (maxim 33). So an agent's latitude lies among
options that remain equal once the proofs and preferences are weighed. Two sound agents may choose
differently there, and that is expected. The record shows which options were open.

**Reasonable expectation.** A proof shows that the answer follows from its premises, not that the premises
are true. If a decision needs several premises, it fails in at most as many cases as they do, added
together. With premises wrong in 1% and 2% of cases, that is at most 3%. The premises need
not be independent. The rates come from evidence.

## What a decision leaves behind

```text
Decision = (option, course, sources, reports, responses, dissent, accepted)
```

Each part cites its basis: the rule's source, the [*isnād*](report.md#authentication-isnād-and-proof) of each
report, and the maxim and grounds of each response. Disagreement and second or third interpretations stay
in the record beside the choice.

## Other domains

The structure does not mention *fiqh*. A domain supplies its own content:

| Part | *Fiqh* | A software incident |
|---|---|---|
| Established rule | An established ruling and its conditions | A runbook entry |
| Impediment | *Māniʿ* | Data was migrated since the release |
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
| Whatever may be chosen has the strongest proof among the acceptable options | `choice_is_among_strongest` |
| Merging records loses no disagreement | `dissent_is_kept` |
| Silence is not assent, and one origin counts once | `silence_is_not_assent`, `same_origin_counts_once`, `backers_are_distinct` |
| Concurrence is not authority | `concurrence_is_not_authority` |
| Doubt in the answer is bounded by doubt in its premises | `expectation_bound` |

The [reference code](consultation/consultation.py) and the model give the same course on 3,072 enumerated inquiries.

**What the model leaves out:** *jamʿ* and *naskh* before weighing, the tiers of proof (it takes a number), delivery
and deadlines, signatures, and how members are chosen.

## Working defaults

Used until the [final review](../docs/decisions.md#final-review), and stated so a reviewer can find them.

| Question | Default | Basis |
|---|---|---|
| Does a new case fall under an established rule (*taḥqīq al-manāṭ*)? | Follow only if each condition is a premise that evidence can settle. Otherwise weigh | Maxim 8 |
| Two established rules apply and disagree | Weigh; neither is followed | *Taʿāruḍ* order, `Usul.Taarud` |
| No option is left | Refer | *Tawaqquf*, `Usul.Taarud` |
| Several equal options are left | The agent chooses, in its principal's interest | Maxims 33 and 34 |
| How many must concur | The charter says | Maxim 23 |
