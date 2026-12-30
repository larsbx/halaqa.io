# Two questions, and their result types

Both questions are asked of an act on a report, including `relay`.

| | Authorization `Q_auth` | Normative `Q_norm` |
|---|---|---|
| Asks | May this actor do this exact act now? | What is the ruling on this act? |
| Answer | `permit` or `deny` | A ruling constraint, `noRuling` or `suspended` |
| Competent authority | Charter, office, delegation | Sharīʿah authority, through UṢŪL-K |

Neither answer implies the other. *Mubāḥ* does not authorize an actor, and a
valid delegation does not make an act permissible. A ruling constraint is a
nonempty set `C ⊆ {W,N,M,K,H}`; "not forbidden" is `{K,M,N,W}`, not `M`.

Which normative answers a circle requires before commitment is **not decided
here**. See [decisions](../docs/decisions.md) Q12.

## Result types

IDA already fixes the outer type. The protocol should reuse it:

```text
Result α   = Derived α | Conflict D | Unresolved D | OutOfScope D
Status     = holds | fails | contested | unresolved | out_of_scope
D          = nonempty set of (requirement, Status ≠ holds, evidence refs)
AuthResult = Result (permit | deny D)
NormResult = Result (known C | noRuling | suspended)
```

Undecodable input is rejected at the boundary and yields no `Result`.

**Premise status.** For a fully scoped proposition, record positive and
negative support separately: `(e⁺, e⁻) ∈ 𝔹²`.

| `(e⁺, e⁻)` | Reports | Status once the admission policy has run |
|---|---|---|
| `(0,0)` | none | `unresolved` |
| `(1,0)` | affirming | `holds` if admitted, otherwise `unresolved` |
| `(0,1)` | opposing | `fails` if admitted, otherwise `unresolved` |
| `(1,1)` | both | `contested`, unless an explicit policy settles it |

Reports are not truth, and absence of a report is not support for its
negation. In particular, "no revocation seen" is not evidence of "not revoked". A cited
default may still *presume* it ([below](#circuit-form)), and the answer must then say so.

**Combining requirements.** Let `Req` be the nonempty, versioned set of
requirements for the action, all of which must hold:

```text
resolve(v) = OutOfScope D     if some v(r) = out_of_scope
           | Derived (deny D) if some v(r) = fails
           | Conflict D       if some v(r) = contested
           | Unresolved D     if some v(r) = unresolved
           | Derived permit   otherwise
where D = {(r, v(r)) | v(r) ≠ holds}
```

`deny` may precede `Conflict` and `Unresolved` because one admitted failure
defeats a conjunction however the open premises settle. `D` still reports
those open premises. This argument fails for a requirement with alternatives;
such a rule needs its own definition.

**Kinds of uncertainty,** and where each is kept:

| Label | Result | Distinction kept in `D` |
|---|---|---|
| `UNKNOWN` | `Unresolved` | no report |
| `UNVERIFIED` | `Unresolved` | reports exist, none admitted |
| `AMBIGUOUS` | `Unresolved` | interpretation or reference not fixed |
| `CONTESTED` | `Conflict` | opposing reports on one proposition |
| `CONFLICTING` | `Conflict` | selected premises jointly inconsistent |
| `OUT-OF-SCOPE` | `OutOfScope` | question or vocabulary unsupported |

## Circuit form

The deontic-circuits repository fixes a boundary that this protocol should
adopt: *Boolean below; finite-valued deontic verdicts above*. Gates may compute
whether a signature verifies, a condition holds or a premise is admitted. They
must not replace a verdict with a bit such as `allowed`.

```text
signed records → premise wires → gates → AuthResult
                      └→ applicable qualifiers → local verdicts → gluing → NormResult
```

**Premises need more than one wire.** With one wire per requirement, "does not
hold" merges `fails`, `contested`, `unresolved` and `out_of_scope`. Give each
requirement `r` three wires: `s_r` (in scope), `p_r` and `n_r` (admitted support
for and against). Then `resolve` is a fixed circuit:

```text
O = ∃r. ¬s_r              C = ∃r. s_r ∧ p_r ∧ n_r
F = ∃r. s_r ∧ ¬p_r ∧ n_r  U = ∃r. s_r ∧ ¬p_r ∧ ¬n_r

OutOfScope = O            Conflict   = C ∧ ¬O ∧ ¬F
deny       = F ∧ ¬O       Unresolved = U ∧ ¬O ∧ ¬F ∧ ¬C
permit     = ∀r. s_r ∧ p_r ∧ ¬n_r      (Req ≠ ∅)
```

Exactly one output is on. `circuit_correct` proves that this circuit and the
definition above agree for every finite `Req`, including the empty one, which
both call out of scope (C1). The circuit gives the outer result only; `D`
still has to be carried beside it. The site draws the circuit for one premise
and a gate for a whole rule. Its tests evaluate both drawings, wires and
inverters included, against the logic.

**Maxims as parts.** The *uṣūl* repository holds 60 maxims of al-Saʿdī, each
linked to a Lean reading, and finds eight shapes under 39 of them. The shapes
are candidate circuit parts:

| Shape | Part | Maxims (examples) | Use here |
|---|---|---|---|
| S3 gate | conditions ∧ ¬impediments | 4, 8, 12, 17 | `Req` for an act; built, see `gate` |
| S2 priority | first defined source, else a default | 6, 28 | order of sources; explicit defaults |
| S6 presumption | burden on whoever departs from the default | 10, 52 | who must supply a missing report |
| S5 inert | events that change nothing | 11 | doubt does not displace an established premise |
| S1 invariance | output depends on one feature only | 58 | Carrying |
| S4 closure | least set closed under a step | 2, 50, 53 | consequences of an accepted act |
| S7 merge | one performance per class | 41 | duplicate requests |
| S8 optimal | best option on one scale | 33 | choosing among acts: [consultation](consultation.md) |

Of these only S3 is in the algebra so far. The bank's gates are Boolean. Here
an impediment is a premise with its two evidence wires crossed, so it can also
be disputed or unknown.

**Working defaults.** The project owner directs that open questions default to
the *qawāʿid*, with the maxim cited. The maxims below are from al-Saʿdī,
*al-Qawāʿid wa'l-Uṣūl al-Jāmiʿa*, through the bank.

| Open question | Working default | Maxim |
|---|---|---|
| No report on an impediment, such as a revocation | Presume it absent | 11: الأصل بقاء ما كان على ما كان، واليقين لا يزول بالشك |
| Who must bring evidence | Whoever makes the claim, so conditions are never presumed | 10: البينة على المدعي، واليمين على من أنكر |
| No qualifier on an act, for a verified report | *Mubāḥ* for ordinary acts; prohibition for worship | 6: الأصل في العبادات الحظر، والأصل في العادات الإباحة |
| Revocation the agent has not heard of | Binds at once, without knowledge | 45: من لا يعتبر رضاه في عقد أو فسخ لا يعتبر علمه |
| Strong indications against a default | They displace it | 52: إذا قويت القرائن قدمت على الأصل |
| Parties disagree on a term | The stronger evidence prevails; otherwise it stays `Conflict` | 37: إذا اختلف المتعاملان في صفة من صفات المعاملة رجح أقواهما دليلاً |
| Terms a circle may add to `Req` | Any, unless they permit the forbidden or forbid the permitted | 23: والمسلمون على شروطهم إلا شرطاً أحل حراماً أو حرم حلالاً |
| An agent's discretion on its principal's behalf | It must seek the principal's best interest | 34: إذا خير العبد بين شيئين فأكثر: فإن كان التخيير لمصلحته فهو تخيير تشهٍّ، وإن كان لمصلحة غيره فهو تخيير اجتهاد |

*How a default behaves.* It carries its maxim number, fills only an in-scope
premise with no report, and yields to any evidence, even disputed evidence
(`evidence_beats_default`). A report that exists but was not admitted is
`UNVERIFIED`, not silence, and gets no default. The answer must show which
premises were presumed. A circle may still require a fresh check (maxim 23).

*Where the reading is ours.* These are this project's readings, recorded as
engineering defaults. They are not rulings, and their
adoption stays with the Sharīʿah authority ([decisions](../docs/decisions.md) Q1).

- **11** speaks of an earlier state. It fits an event that had not happened,
  such as a revocation. It does not fit an impediment that may have been there
  from the start; that needs its own check. A hidden defect in a report is one.
  The site also cites 11 for building on what is certain and setting doubt
  aside; that is the maxim's second half.
- **45** speaks of consent and knowledge in contracts and rescission. Applying
  it to an agent assumes that revoking an agency does not need the agent's
  consent. *Al-Mughnī* (masʾala 3776), as recorded in the *uṣūl* repository's
  agency profile, reports immediate termination as the apparent
  reading of al-Khiraqī, and termination on knowledge as the other position.
- **11 and 45 together:** an agent that has not heard may rely on 11 when it
  decides, but if a revocation existed the act was still unauthorized. Who
  bears the loss is not settled here.
- **52** leaves open how strong an indication must be. The source register
  (IQ-20) cites Ibn Rajab against treating equal strength as enough. The model
  avoids the question by letting any admitted evidence stop a default.
- **37** is about parties to a transaction. Extending it to issuers of
  qualifiers is an analogy.

**Status of the banks.** The maxims are marked `candidate`, awaiting human
review. Two further sets can serve as test cases, not as rules: 166 entries on
distinctions from the same book, and 14,352 published answers labelled by
software, of which 1,760 labels were flagged as misread. The repository has no
licence file, so the site cites them and copies no records.

**Collapses to reject,** from the *uṣūl* repository: "not *ḥarām*" is not
*mubāḥ*; "not *wājib*" is not *ḥarām*; "allowed" is not a verdict. Named
projections such as `is_forbidden` are allowed as views.

**Combining issuers.** Treat each issuer's qualifiers as a local verdict over
the situations they cover. The *uṣūl* repository proves in Lean that point
verdicts glue to one verdict exactly when no two of them differ at a shared
situation (`no_glue_iff_obstruction`), and gives a set-valued version for
positions that fix only a span of the five rulings (`iglues_iff`). A failed
gluing yields a named witness: which two claims, and where. That witness is
what `Conflict D` should carry.

Suspension is a hole in the cover there, never *mubāḥ*, which agrees with
silence yielding nothing without a cited default here. Its verdict order also matches: an
obstruction is reported before an open question.

**Two differences to settle.** The boundary document wants exactly one verdict
tag on an accepted record, while `C` here is a set. And its circuits rank paths
of action by *mandūb* and *makrūh*; here `resolve` answers for one act, and
[consultation](consultation.md) chooses among several by proof, not yet by those two.

**Commitment.** Only `Derived permit` can yield a certificate, and only if the
circle's adopted normative condition is also met. Every other result blocks
the effect. They differ in what happens next: a denial is final for that
context, `Unresolved` asks for evidence, `Conflict` goes to a competent
authority, and `OutOfScope` needs another question or profile.
