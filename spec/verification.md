# Modeling and verifying agent interoperability

**Status:** Research draft for protocol and specialist review. This chapter
describes candidate abstractions and checks. Adoption, interpretation of
sources, and authorization of effects depend on the parties named in the
[decision register](../docs/decisions.md).

Suppose two circles receive the same report under different standards. An agent
may owe a review, have authority to share a summary, and lack authority to
forward the underlying report. A later qualifier can change the permission for
a future act. The model needs to represent what each circle knows, what its
rules require, and what its agents actually do across that sequence.

## What the model describes

Use a state-and-event model whose participants have local views. A proposed
event can carry an actor, a scoped act, a source record, and the context revision
and evidence view relevant to that act. The transition relates the pre-state to
the resulting views, duties, and effects. These are model fields for discussion.
Wire formats remain under Q14.

| Part of the model | What the abstraction does | Questions to verify |
| --- | --- | --- |
| Context | Fix the circle, charter revision and epoch, actor, act, purpose, applicable standards, and evidence snapshot. A proposed change can translate terms, re-establish admission, or change which rule applies. | Can a judgment be reused? Can two contexts with the same summary give different answers? |
| Evidence and provenance | Keep receipt, authentication, transmission, verification, and admission as distinct judgments. Record support and opposition, with source references and scope. | Can a duplicate influence the outcome? When do two agents converge? How do they retain an unresolved or contested premise? |
| Deontic obligations | Keep [authorization and normative resolution](resolution.md) as distinct questions. A proposed duty record could name the bearer, trigger, scope, governing rule, discharge condition, and any adopted deadline, exception, or remedy. | Can a duty be discharged against the wrong act or context? What happens when it is owed and no authorized means is available? |
| Protocol and effects | Represent entry, referral, delegation, withdrawal, disclosure, commitment, execution, and receipt as distinct steps where their order matters. | Can delivery, replay, or retry produce an effect outside its authority? Can eligible work stall under the stated progress assumptions? |

A **normative duty** can be in force on a trace in which the duty is breached.
A **temporal progress property** says what happens on the executions allowed
by the model, under its stated assumptions. For example, eventual disposition
of every review would require the modeled reviewer or scheduler to make
progress. A policy can instead give a missed review its own consequence.
Whether that consequence is escalation, suspension, or something else remains
with the relevant authority. See F1 and F2 in the
[proof obligations](../docs/obligations.md).

The following are proposed property shapes. The symbolic expressions describe
what a model would check.

| Question | Property shape |
| --- | --- |
| Was an act authorized at the step that committed it? | On every transition labeled `Commit(act)`, `Authorized(preState, act)` holds. The check binds the exact act and the state before commitment. |
| Does an opened obligation reach a disposition? | `Opened(duty) ~> Disposed(duty)` means every occurrence of the first state predicate is followed eventually by the second for that same duty. Identify the permitted dispositions and state which agents or components are assumed to make progress. |
| What is actually owed? | `Owed(context, bearer, act)` records a normative judgment in the named context. An execution can preserve the judgment and record a breach. Establishing the duty and proving that an outcome eventually occurs are separate tasks. |

## How the abstractions relate to Islamic sciences

These comparisons concern functions performed in uṣūl al-fiqh, ḥadīth
criticism, and tafsīr. An explicit category such as *sharṭ* names one of those
functions in the source tradition. A state transition or a change of discourse
frame is a proposed reconstruction of a dynamic the sources can describe in
other terms. The [research exposition](../public/mathematics-and-fiqh.html)
gives sources and further comparisons.

| Abstraction | What it does | Classical analogue and boundary |
| --- | --- | --- |
| Typed judgment and guarded applicability | Distinguish occurrence, validity, authority, and normative classification. Give the applicable judgment its own premises. | *Sabab*, *sharṭ*, and *māniʿ* distinguish a cause, a condition, and an impediment in uṣūl. A model specifies how each enters the judgment. A protocol guard by itself establishes no legal status. |
| Change of context and application to a case | Track what a judgment depends on and establish those grounds for a new case. Compose scoped maps only under their preservation conditions. | *Taḥqīq al-manāṭ* asks whether the ground of an established rule is present in a case. *Qiyās* requires an argument about the relevant *ʿilla*. Vocabulary substitution by itself supplies neither check. |
| Scope, restriction, and gluing | Restrict an assignment to a smaller scope. Combine local assignments only after alignment and agreement on their overlap. | *Takhṣīṣ* and *taqyīd* give reasons for narrowing a general or unqualified reading. *Jamʿ wa-tawfīq* can involve finding interpretations that reconcile evidence. A sheaf glues already compatible local data. |
| Interpretation and translation | Check whether a sentence holds after translation exactly when it holds in the target model read back in the source vocabulary. | Comparing readings or school-specific interpretations can change the meanings or premises in use. Institution theory supplies a precise test for a proposed translation. Shared vocabulary gives no general result about shared judgments. |
| Temporal action, persistence, and discharge | Record when a state changes, which act changes it, and what counts as fulfilling a duty. Retain the record of what was judged at an earlier stage. | Compare individual and communal discharge in *farḍ ʿayn* and *farḍ kifāya*, and continuity subject to a recognized defeater in *istiṣḥāb*. *Naskh* requires its own evidentiary and chronological argument. Receiving a source later is an event of receipt, even if the source itself is earlier. |
| Transmission and defeasible evaluation | Record provenance, check whether support is new, and distinguish a change in admitted evidence from a change in past events. | *Isnād* inquiry and *iʿtibār* distinguish a chain from corroborating routes. *Tarjīḥ* compares the strength of evidence under a method. A count of messages supplies neither independent support nor an accepted priority rule. |
| Occasion, scope, and discourse frame | Track three different things: a historical occurrence, the scope of an interpretation, and who is addressing whom. | *Asbāb al-nuzūl* concern occasions of revelation. *ʿUmūm al-lafẓ* can support a scope beyond a particular occasion. *Iltifāt* can mark a shift of address. A historical time, an interpretive scope, and a speaker or addressee each need a separate representation. |

## What the verification tools add

| Framework or method | Expressiveness and benefit | Verification limit |
| --- | --- | --- |
| Lean and mathlib | State typed judgments and prove parameterized laws for scope, authority, composition, and gluing. Lean can also express transition systems and their invariants. | Each theorem inherits its definitions and assumptions. Using a general sheaf construction requires an explicit cover, restriction maps, and relevant proofs for Halaqa. |
| Quint or TLA+ | Describe local state, events, nondeterministic choices, interleavings, and temporal properties. An executable model allows different scenarios to share the same protocol operations. | Define the protocol's deontic and contextual semantics in the model. A second independently maintained behavioral specification adds a correspondence obligation. |
| TLC | Explore the reachable states of a finite model. Check invariants and supported temporal properties over executions of that model, with fairness where specified. | Report the finite participant and state scope. A finite model may have arbitrarily long executions. Enlarging its state space can make exploration costly. |
| Apalache | Search symbolically up to a declared step bound. It can also check initiation and preservation of a supplied inductive invariant in its supported fragment. | Bounded absence of a counterexample applies through the declared depth. An inductiveness result can cover arbitrary run length under its encoded assumptions. |
| Runtime replay and refinement | Exercise actual adapters on selected traces. A refinement mapping can relate host steps and externally visible effects to permitted abstract behavior. | Replay gives evidence for the executions run. General correspondence requires a separate proof with explicit assumptions about the host and its environment. |

The [architecture decision record](../docs/adr/0001-protocol-verification.md)
compares candidate toolchains and gives criteria for selecting and evaluating
them.

## Scenarios and the evidence they need

| Scenario family | Variation to exercise | Desired property or trace |
| --- | --- | --- |
| Report exchange and challenge | Two circles admit different evidence, then one receives a corroboration or a retraction. Duplicate one source along a second path. | Preserve local provenance and report a justified change or a continuing disagreement. Check V2, M3 and M5. |
| Delegation and effect | Reorder a proposal, renewal, withdrawal, and commit. Retry the same request and observe the external effect and receipt separately. | Require authority at commitment and preserve the historical receipt. State any host or downstream deduplication assumptions. Check P6–P8. |
| Translation and scope | Vary the destination standard, the translated proposition, and the availability of admission evidence independently. | Accept a justified translation or report the relevant mismatch. Verify reuse only for a summary that preserves the answer. Check P5 and P10. |
| Duty with restricted means | Trigger a review duty, then make its ordinary way of responding unavailable. Vary the adopted rule for escalation or suspension. | Keep the duty, the allowed means, and the consequence of nondischarge distinct. Check F1 and F2. |

The [cross-circle pilot](../formal/interop/README.md) exercises a single
report and reviewer across two destination contexts. Its verification
record states the bounds and the assumptions for that slice.

For each check retain the exact model and property, the tool and version, the
finite scope and depth if applicable, the assumptions, the result, and any
counterexample or conformance trace. Use a witness that reaches the triggering
state and a deliberately changed rule that yields the expected failure. This
can catch checks that pass because the relevant action is unreachable. Label
proofs of the model, finite-state checks, bounded searches, and runtime replay
individually. The [proof obligations](../docs/obligations.md) give the
implementation claim rule.
