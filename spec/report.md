# The report

The report is the unit agents exchange; earlier revisions called it the
message. The protocol's first question about one is whether it is sound. Only
then do its qualifiers say what may be done with it. Gossip is one way to carry
a report, along with addressed inboxes and adapters for other agent protocols.
The definitions below do not depend on the transport. The [gate in biz-kit](../docs/gate-audit.md) is
one consumer of reports, not the protocol.

```text
Report     = (id, content, author, written_at, context, qualifiers₀, sig_author)
Isnad      = (id, report, narrations)  one route, in order from the first
Narration  = (from, by, received_at, citation)
Annotation = (id, qualifier, issuer, sig_issuer)
Qualifier  = (act, subject, constraint C, scope, basis, issuer)
Standard   = (id, text, kind)          kind ∈ {source, value, test}, id = hash(text)
Finding    = (condition, value, grounds)
                                       value ∈ {established, refuted, unresolved}
Judgement  = (about, standards, findings, by, sig_by)
                                       about = a report, or one of its isnads
View_n     = (reports, isnads, judgements, annotations) held by node n
```

`Report` in `ContextAlgebra.lean` is a different, smaller thing: one admitted
statement for or against one requirement. A report defined here yields such
statements only after it has been verified and admitted.

## Authentication, isnād and proof

The project owner's direction: these are three separate things.

| | Belongs to | Answers | Holds |
|---|---|---|---|
| Authentication | A connection, or a record received over it | Who sent this, and is it unchanged? | Peer identity, keys, signatures |
| *Isnād* | The information | Where does it come from, and through whom? | Source, provenance, citation |
| Proof | The claim | What supports it? | Evidence, `grounds`, derivations |

None of them stands in for another:

- An authenticated peer can send a report with no *isnād*, or a weak one.
- A report can have a sound *isnād* through narrators who hold no keys, such as
  those cited from a book. It can arrive over any connection.
- A sound *isnād* supports the attribution. What the report then proves is a
  further question, and a proof can be examined whoever sent it.

So a `Narration` has no signature field. Any record may be signed when it is
sent; that authenticates the sender of the record and adds nothing to the
*isnād*. A `from` may be a cited work as well as an agent, and `citation` gives
the place in it to check.

## Verification

A report is taken in this order, whoever brings it. A member's report gets the
same treatment, because joining a circle vouches for nothing its members say
later.

| Step | Question |
|---|---|
| 1. Chain (*isnād*) | Whom did it come from, link by link and narrator by narrator? Each route is examined by itself |
| 2. Content (*matn*) | Does it stand against stronger reports, and on review for hidden defects? |
| 3. Grade | Certain, accepted, not accepted or not known? |
| 4. Use | What may be done with it, no further than its grade allows? |

The order is one of examination. The verdict does not depend on it (P2).

The conditions are Ibn al-Ṣalāḥ's for a *ṣaḥīḥ* report, also used by Ibn Ḥajar,
as recorded with their sources in the *uṣūl* repository. The right-hand
column is this project's proposal and awaits a scholar's review.

| Condition | Asked of | What must be found | What software can show |
|---|---|---|---|
| *Ittiṣāl* | Each route | Each narrator received it from the one before, with no gap | The *isnād* names each source and handover; whether each took place must be assessed |
| *ʿAdāla* | Each route | Every narrator is known to be upright | Nothing by signature; it takes testimony the circle recognises |
| *Ḍabṭ* | Each route | Every narrator preserves and conveys accurately | Nothing from an unchanged copy; a narrator's record must be assessed |
| Free of *shudhūdh* | The report | It does not contradict more reliable reports | Which reports disagree; weighing them is a judgement |
| Free of *ʿilla* | The report | Expert review finds no hidden defect | Whether a review was done, by whom, and what it found |

A route is one `Isnad`. A report may have several, and each is judged by itself.
Write `vᵢ` for the statuses of the first three conditions on route `i`, and use
[`resolve`](resolution.md#result-types):

```text
route = holds       if some resolve(vᵢ) = Derived permit
      | contested   if some resolve(vᵢ) = Conflict
      | unresolved  otherwise, including when there is no route

Req    = {route, free of shudhūdh, free of ʿilla}
```

`resolve` over `Req` then gives the verdict on the report. `route` is a
requirement with alternatives, so it has this definition of its own, and it is never `fails`:

| Found | Verdict on the report |
|---|---|
| Some route meets all three, and the report meets the other two | `permit`: it is verified |
| No route meets all three, because of a liar, an error-prone narrator, a gap or something unknown; or one of the report's own two conditions is still unknown | `Unresolved`, unless a row below applies |
| Admitted findings disagree, on the report or on a route with no sound route beside it | `Conflict`, unless the row below applies |
| The report contradicts more reliable ones, or has a hidden defect | Rejected, however sound its routes |

- **A failed route is not a failed report.** It cannot be relied on by that
  route. It may still be true, and may have a sound route nobody here has
  brought (Ibn al-Ṣalāḥ, *Muqaddima*, types 1 and 22).
- **One sound route is enough,** whatever is wrong with the others.
- **Routes are never pooled.** Uprightness found on one route and connection on
  another do not make a sound route.

These rules are the open obligation [V5](../docs/obligations.md). Two points are not
modelled and need specialists in *ḥadīth*: whether several weak routes strengthen
one another, and how to treat *shudhūdh* or an *ʿilla* confined to one route.

Authentication is not one of the five: a copy whose signature fails is refused
before this step, and an unsigned report is not refuted for lacking one.

- **Verification comes before status.** Unless the verdict is `permit`, no
  qualifier and no default gives the report a status.
- **A signature settles none of the five.** It shows which key signed which
  bytes. The *isnād* is what gets examined; having one does not make a report sound.
- **An unreviewed condition is never presumed met.** Freedom from *shudhūdh* and
  *ʿilla* must be found. Maxim 11 does not supply it, because a defect would
  have been there from the start ([working defaults](resolution.md#circuit-form)).
- **A rejected report is not thereby false.** It is not relied on.
- **Findings come from qualified people.** The protocol records them.

**Grades.** The site separates *certain* (*mutawātir*), *accepted* (*ṣaḥīḥ* or
*ḥasan*), *not accepted* (*ḍaʿīf*) and *not known*. Two points are not modelled:

- *Ḥasan* differs from *ṣaḥīḥ* by lighter precision, so *ḍabṭ* needs more than
  the three values of a `Finding`.
- *Mutawātir* is not a sixth condition. It needs its own findings:
  narrators numerous enough, throughout, to rule out agreement on falsehood, a
  basis in the senses, and knowledge imparted to the hearer. Counting copies or
  signatures cannot establish it (M5).

"Accepted" must never be shown as "certain".

## Fixed standards

- **A standard is fixed by the hash of its text.** Changing a word makes another
  standard; nobody can edit one in place.
- **A judgement names the standards it used,** so another party can repeat it.
- **A circle may add terms, but they cannot permit what its standards forbid**
  (maxim 23, [working defaults](resolution.md#circuit-form)).

Which sources, values and tests a circle adopts is governance and Sharīʿah
substance. It is not supplied here.

## What a report carries

A report must answer five questions about itself. The qualifiers then say what
may be done with it.

| Question | Carried by | What it shows |
|---|---|---|
| Who | `author` | Who is named; a signature shows which key signed, and binding a key to a person is separate |
| What | `content` | The exact bytes, if signed |
| When | `written_at`, `received_at` | What time was *claimed*, not that the clock was right |
| Where | `context`: circle, charter revision, epoch | Which context the author named, not that it is current |
| How | The *isnād* | Through whom it is said to have come, for examination |

"Where" means the circle and its rules, not a physical location. A location
would be personal data and needs a disclosure decision first. Each qualifier
has its own scope in time and context, so one that has expired or belongs to
another circle leaves the act `Unresolved` here.

| Layer | Question | Established by | Does not establish |
|---|---|---|---|
| Transport | Did it reach me? | Gossip, inbox or adapter | Origin, truth, or that every peer has it |
| Authentication | Who sent this, and are these the exact bytes? | Peer identity; `sig_author` over all fields, including `qualifiers₀` | Where the information came from, or that it is sound or true |
| *Isnād* | What is its source, and through whom did it come? | Named sources, narrators and citations | That each handover took place, or that a narrator is reliable |
| Verification | Is the report sound? | Findings on the five conditions, measured by named standards | Certainty |
| Proof | What supports the claim? | Evidence and derivations, examined on their own terms | Who sent it, or through whom it came |
| Deontic qualifiers | What is the status of handling it, for whom, and on what basis? | Attributed qualifiers, resolved in a context | That the issuer was competent to say so |

**Reading adopted here, to confirm:** a qualifier applies to an *act on the
report*, such as relaying, disclosing, retaining or acting on it. It does not
label the content itself, because rulings attach to acts. For one report,
relaying may be *wājib* for one subject and *ḥarām* for another.

Design consequences:

- **A qualifier is a claim with an issuer, not a ruling.** Its weight comes
  from admission under the receiver's context. Issuing one confers no authority.
- **Nobody edits a report.** The author's qualifiers are inside the signature,
  so a relayer cannot remove or weaken them unnoticed. Later qualifiers are
  separate signed annotations.
- **An *isnād* is examined, not authenticated.** Each narration says whom the
  narrator had it from. Whether they did is a finding on *ittiṣāl*, not something
  a signature settles.
- **Views merge by set union,** so nodes holding the same records hold the same
  view, whatever the arrival order. The *resolved* status can still change as
  records arrive, and can differ between nodes with different contexts.
- **Repetition is not corroboration.** Many paths from one author remain one
  report. A further route counts only by its own findings.
- **Withdrawal is another report.** It cannot recall copies, and a node cannot
  infer from silence that nothing was withdrawn.
- **Relaying is itself a qualified act.** A node resolves `relay` before it
  forwards. If the report is verified and has no qualifier at all, the working
  default for ordinary acts is *mubāḥ* by maxim 6 ([working defaults](resolution.md#circuit-form)). That answers the ruling
  question only: the agent still needs authority to act.

A prohibition on relaying binds conduct. Cryptography can expose a stripped
qualifier, but cannot stop a node from leaking content.

The [federation draft](federation/draft-0.md) allows gossip only for public discovery and
sends everything else to addressed inboxes. That remains the safer transport
rule until relay and disclosure qualifiers are settled.
