# Decisions

What the owner has settled, what is open and who may settle it, and where the
page differs from the design. The [working defaults](../spec/resolution.md#circuit-form)
apply until the authority named here decides otherwise. An agent may prepare
questions and evidence for an open decision. It never answers one.

## Settled by the project owner

| Decision | Date |
|---|---|
| Present Halaqa as an interoperability protocol through its abstractions. The public site does not cite Algebraic Context Theory or Islamic Deontic Logic by name | 2026-12-22 |
| Algebraic Context Theory is the working basis for contexts. The final choice stays open (Q2), after comparison with the published literature | 2026-12-23 |
| Open questions default to the *qawāʿid*, with the maxim cited | 2026-12-23 |
| Authentication, *isnād* and proof are separate | 2026-12-24 |
| An agent's declaration and the charter are a hard ceiling on later delegation | 2026-12-25 |
| A new charter or epoch needs a new declaration from everyone | 2026-12-25 |
| The ICM-H methodology is retired from the protocol | 2026-12-26 |
| The protocol lives in this repository, in public. The private `halaqa` repository is retired | 2026-12-26 |
| *Ittiṣāl*, *ʿadāla* and *ḍabṭ* are judged for each route. A failed route leaves the report unresolved, and one sound route is enough | 2026-12-29 |
| Retiring ICM-H covers that earlier implementation only. Organising this repository's concepts in folders, as in [`map/`](../map/CONTEXT.md), goes ahead | 2026-12-29 |
| Halaqa is also the deontic layer: the possible decisions, the acceptable ones and the principles that agents apply. Choosing among several acts is in scope | 2026-12-29 |
| A circle follows or weighs what is established, as in [three levels](../spec/consultation.md#three-levels). It derives no new ruling | 2026-12-29 |
| Agents consult the circle briefly, with cited reasons and recorded disagreement. The result is acceptance, not only consistency | 2026-12-29 |
| Human review comes once, at the final stage. It holds up no step of development | 2026-12-29 |

## Final review

Open questions do not hold up development. Each one gets a cited working default, or a parameter
if no default can be cited, and work continues on it. What waits for the end is the review itself: until then
readings stay labelled as candidates, and nothing is presented as reviewed or adopted. The open
questions below, the [working defaults](../spec/resolution.md#circuit-form) and those for
[consultation](../spec/consultation.md#working-defaults) are what the reviewers receive.

## Open

No maxim in the bank was found to answer these, or it answers only in part.

**Who decides:** *owner* is the project owner; *governance* is whoever a circle's
charter empowers; *Sharīʿah authority* is a qualified, authorized scholar;
*subsystem owner* is the designer of the format concerned.

| ID | Question | Who decides |
|---|---|---|
| Q1 | Are the working defaults sound readings of their maxims, and do they apply to agents? | Sharīʿah authority |
| Q2 | Is this algebra enough, or must it take in more of the source theory or another [theory of context](research.md#theories-of-context-to-compare)? | Owner, after the comparison |
| Q3 | Is an accepted verdict one ruling or a set, and are sequences of acts in scope? | Owner |
| Q4 | Which fields must a delegation and an attestation carry? | Owner for the shape; governance and the attestation subsystem owner for the rules |
| Q5 | Are the pairings with Islamic terms sound? | Qualified specialists in *uṣūl al-fiqh* and *ḥadīth* |
| Q6 | What must a charter require for entry, who may accept, does entry start with probation, do members get a period of grace when the charter or epoch changes, and how does a member leave or re-enter? | Governance |
| Q7 | Are the entry records' fields the right shape? | Owner |
| Q8 | Do qualifiers apply to acts on a report, to its content, or both? | Owner |
| Q9 | Which acts can be qualified, who may issue a qualifier, and which acts count as worship under maxim 6? | Governance and Sharīʿah authority |
| Q10 | May qualified reports travel by gossip, or only to addressed inboxes? | Transport subsystem owner; governance for disclosure |
| Q11 | Within maxim 23, which requirements form `Req`, and who may change them? | Governance |
| Q12 | Which normative answers block commitment, and what happens on `noRuling`, `suspended` or a set of several rulings? | Sharīʿah authority and governance |
| Q13 | Beyond maxims 10, 37 and 52, what evidence is admissible, and how are conflicts settled? | Sharīʿah authority; the attestation subsystem owner for attestations |
| Q14 | What are the wire forms of `Result`, report, qualifier, certificate and receipt? | Subsystem owner |
| Q15 | Who may issue findings, and who answers for an agent's *ʿadāla* and *ḍabṭ*? | Sharīʿah authority and governance, with specialists in *ḥadīth* |
| Q16 | How do grades enter a decision, and which acts need more than an accepted report? | Sharīʿah authority |
| Q17 | Who may vouch for whose key it is? | Governance |
| Q18 | Which sources, values and tests are a circle's standards? | Governance and Sharīʿah authority |
| Q19 | Which behavioral specification and verification toolchain should Halaqa adopt after the comparative evaluation? | Owner, after reviewing [ADR 0001](adr/0001-protocol-verification.md) |
| Q20 | Are the three levels a sound comparison, when may an agent follow without weighing, does judging that a case falls under a rule need more than checked conditions, and may an agent choose where weighing leaves equals? | Sharīʿah authority |

### Normative topics

Nothing is adopted under any of these. The *uṣūl* repository routes its interpretive
questions here by topic. A qualified, authorized Sharīʿah scholar decides them, and an
agent's preparation never counts as that decision.

#### evidence-order

Which evidence counts, and what outranks what. Q13 and Q16.

#### resolution-schema

What form an answer may take. It limits which rulings can be expressed. Q3 and Q12.

#### derogation

When one rule displaces another. Q1 and Q13.

#### specificity

When the narrower rule governs. Q1 and Q13.

#### operators

What each of the five rulings means and follows from. Q1 and Q3.

#### kernel-contract

What a normative resolver must guarantee, and what it must refuse. Q1 and Q12.

## Differences from the page

[The page](../public/index.html) sketches the design; `spec/` states it. Change them
together, or record the difference here.

| The page | `spec/` | Resolution needed |
|---|---|---|
| `Report`, `Isnad` and `Narration` | The same fields, plus an `id` on `Report` and `Isnad` | Agree the full set before a format is published |
| `Standard` and `Judgement` | Same, with `Finding` defined | Same as the first row |
| `Declaration` has `onBehalfOf`, `objectives` and `evidence` | Entry has none of the three; it has `asks`, `undertakes`, `may_pass_on` and `place` | Agree one set of fields |
| `accepts`: hashes of standing objectives | `undertakes`, checked against the charter's `requires` | Same idea; agree the name |
| `Admission` has five outcomes, one of them accepted | `check` gives five outcomes, and accepting is a separate step | Show accepting as its own step on the site |
| Stated objectives that clash are rejected | Only acts beyond the charter fail; a missing undertaking is unresolved | Say what makes two objectives clash |
| The example rejects or suspends a report | Verification is an instance of `resolve`, so findings can also be in `Conflict` | Add disputed findings to the site's example |
| Grades: certain, accepted, not accepted, not known | Recorded, but the algebra has no grades | How a grade enters a decision (Q16) |
| `Status` is a single value | A ruling constraint `C`, a set | The sketch covers the case where `C` has one element |
| `Delegation` has six fields | Seven more proposed ([delegation](../spec/delegation.md)) | Agree the full set before a format is published |
| `Attestation` has four fields | Three more proposed ([delegation](../spec/delegation.md)) | Same |
