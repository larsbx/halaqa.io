Research draft for specialist review

# Verifying agent protocols

An agent may have a duty to respond, authority to send a summary, and no authority to forward the report. How do those judgments change as events unfold?

Halaqa studies the functions that context, evidence, and deontic judgments perform in agent interoperability. These comparisons examine related functions in uṣūl al-fiqh, ḥadīth criticism, and tafsīr. Verification tools then help state those functions precisely and check how they interact.

[Protocol chapter](https://github.com/larsbx/halaqa.io/blob/main/spec/verification.md) · [Architecture decision record](https://github.com/larsbx/halaqa.io/blob/main/docs/adr/0001-protocol-verification.md) · [Mathematics and fiqh](https://halaqa.io/mathematics-and-fiqh.html)

## What does each abstraction do?

Some functions already have explicit names in the Islamic sciences, such as an impediment or the discharge of a duty. A formal model can also make implicit distinctions explicit, such as the difference between a change of addressee and a change in the scope of a rule. [Classical terminology and sources](https://halaqa.io/mathematics-and-fiqh.html#expanded-map)

Formal operations and their counterparts in Islamic legal and textual reasoning

| Abstraction | Function in the model | Compare with |
| --- | --- | --- |
| Typed judgment and guard | State what kind of question is being asked and what must hold for a proposed judgment to apply. | *Sabab*, *sharṭ*, and *māniʿ* distinguish a cause, condition, and impediment. The model needs an interpretation of each before it can apply a rule. [Type theory](https://halaqa.io/mathematics-and-fiqh.html#types) |
| Context and transport | Track the facts and standards a judgment depends on. Check whether its grounds apply after changing the case or circle. | *Taḥqīq al-manāṭ* examines a rule's applicability in a case. *Qiyās* needs its own argument that the relevant effective cause applies to the new case. [Maps and composition](https://halaqa.io/mathematics-and-fiqh.html#categories) |
| Scope and local agreement | Restrict data to a smaller scope. When local assignments agree on the overlap, ask whether they combine uniquely. | *Takhṣīṣ* and *taqyīd* concern the reach of wording. *Jamʿ wa-tawfīq* can require choosing compatible interpretations before a gluing question is well posed. [Restriction and gluing](https://halaqa.io/mathematics-and-fiqh.html#sheaves) |
| Satisfaction under translation | Compare evaluating a translated claim with evaluating its original in the target model read back in the original vocabulary. | Comparing two schools or readings can expose a difference in interpretation. A preservation law applies to the particular translation and semantics specified. [Institution theory](https://halaqa.io/mathematics-and-fiqh.html#institutions) |
| Temporal action and discharge | Say which transition opens a duty, what counts as its fulfillment, and which later outcomes an execution guarantees. | *Farḍ ʿayn* and *farḍ kifāya* raise different questions about who bears a duty and whose performance suffices. [Al-Zarkashī on sufficient performance](https://halaqa.io/protocol-verification.html#source-communal-duty) |
| Provenance and revision | Distinguish a new route of receipt from new independent evidence. Preserve which grounds supported an earlier judgment. | *Isnād* and *iʿtibār* concern transmission and corroboration. *Tarjīḥ* requires reasons for preferring evidence. *Istiṣḥāb* concerns continuity subject to a recognized defeater. [Transmission and defeasible reasoning](https://halaqa.io/mathematics-and-fiqh.html#expanded-map) |
| Occasion and discourse frame | Record historical occasion, interpretive scope, and speaker or addressee separately. | *Asbāb al-nuzūl* concern occasions of revelation. *ʿUmūm al-lafẓ* concerns the reach of general wording. *Iltifāt* can shift the active address. [Occasion and wording](https://halaqa.io/mathematics-and-fiqh.html#source-zarkashi) · [Rhetorical shifts](https://halaqa.io/mathematics-and-fiqh.html#source-iltifat) |

## A duty can persist through a change of state

In a temporal model, an action relates the state before a step to the state after it. Receiving a report can add a record to the recipient's view. Admitting it as evidence is a separate step. A safety property can require every commitment step to have authority in its own pre-state. A progress property asks what eventually happens across the resulting sequence.

Imagine a circle that adopts a duty to review a report. It could assign a particular reviewer or define what counts as enough eligible reviewers acting. A temporal model distinguishes the event that triggers the duty, the acts that can discharge it, and any new duty triggered by a missed deadline. Al-Zarkashī’s discussion of *farḍ kifāya* raises a related question about when enough has been done to discharge an obligation shared by a group. The circle's adopted rule determines the modeled discharge conditions. [Source on communal discharge](https://halaqa.io/protocol-verification.html#source-communal-duty)

A duty to review is a normative judgment about the current situation. A progress claim such as “every accepted review eventually reaches a disposition” describes executions of the modeled system. It can fail when reviewers have no opportunity to act. A progress proof therefore names whose availability, scheduling, and message delivery it assumes. The model can record a breach and apply a remedy when its adopted rule calls for one.

Temporal order has several meanings. An agent receiving a report later learns something at a later point in its own history. The report may describe an earlier event. Establishing the chronology and grounds for *naskh* in a source interpretation is a further evidentiary question. The model needs distinct events for receipt, admission, and any recognized change of what applies. [Source on chronology](https://halaqa.io/protocol-verification.html#source-chronology)

## What can each method establish?

The same abstractions can be studied through proof, explored as a transition system, and compared against running agents. Each method gives a different kind of assurance. [Full toolchain comparison and trade-offs](https://github.com/larsbx/halaqa.io/blob/main/docs/adr/0001-protocol-verification.md#options-and-trade-offs)

Verification methods, strengths, and limits for interoperability

| Method | What it adds | Where the result stops |
| --- | --- | --- |
| Lean and mathlib | Parameterized proofs of laws for authority, contextual transport, and gluing. Mathlib provides reusable mathematical constructions. | A proof applies to its stated definitions and assumptions. A sheaf model needs an actual cover and a gluing proof. |
| Quint or TLA+ | A reusable behavioral description of agents and transitions. Agent choices, revocations, retries, and new evidence can be exercised in different orders. | Halaqa supplies the meanings of its own duties, maps, and judgments. Separate behavioral and semantic descriptions need a correspondence. |
| TLC | Reachable-state exploration for a fixed finite configuration, including progress checks and counterexample traces. | The claim is scoped to the configuration and stated fairness assumptions. More participants and local histories can make exploration expensive. |
| Apalache | Symbolic search through a specified step bound. Separate checks can test whether a supplied invariant starts true and is preserved by every step. | The two checks have different claims. Bounded search covers its declared depth. Inductiveness can support arbitrary run length under the encoded assumptions. |
| Veil in Lean | An alternative for exploring an executable protocol and doing automated and interactive proof within Lean. | Its fit depends on whether it can express the scoped records and progress claims Halaqa needs. |
| Trace replay and refinement | Replay compares actual agents or hosts with selected executions. A refinement proof relates concrete host behavior to the abstract protocol. | Replay covers the cases exercised. Refinement depends on the model of the host and its environment. |

## Follow one report across two circles

Circle A sends a report to Circle B. B verifies its origin and admits the premises its own standard supports. A reviewer owes a disposition and has authority to share a summary. The full report is outside the reviewer's disclosure grant.

Now Circle B admits a qualifier restricting disclosure before the reviewer acts. A context check asks whether the old evidence view is still current. A deontic check asks whether the duty has changed and how it can be discharged. An authority check asks what may be sent. A temporal check explores both orders of the restriction and commitment. A receipt preserves the grounds for an earlier effect.

Scholarly review asks whether those distinctions preserve the roles of application, corroboration, duty, and discharge in the cited traditions. [Open proof obligations](https://github.com/larsbx/halaqa.io/blob/main/docs/obligations.md)

## What the pilot establishes

The draft model follows one report, one reviewer, and two successive destination contexts.

Cross-circle pilot results and their scope

| Evidence | Result and scope |
| --- | --- |
| Model replay | Lean and Quint agreed on all 110 attempted steps across nine synthetic traces. The comparisons include refusals, current authority, and receipt history. [Replay record](https://github.com/larsbx/halaqa.io/blob/a950223051dccbb0e9041495b53f3fd9dc97208c/formal/interop/README.md#verification-record) |
| Progress | Lean proves that a pending review eventually reaches discharge or referral if a review turn that remains enabled is eventually taken. Referral records a disposition and leaves fulfillment separate. TLC checked the finite model under the same fairness assumption and found an execution that stalls when fairness is removed. [Proof and checker record](https://github.com/larsbx/halaqa.io/blob/a950223051dccbb0e9041495b53f3fd9dc97208c/formal/interop/README.md#progress-under-fair-service) |
| Host comparison | The single-circle MCP relay matched five observations shared with the cross-circle fixtures. This repository's verification record leaves the full cross-circle host replay and host refinement open. [Host replay record](https://github.com/larsbx/halaqa.io/blob/a950223051dccbb0e9041495b53f3fd9dc97208c/formal/interop/README.md#host-replay-and-correspondence) |

## Sources and further reading

- Al-Zarkashī, al-Baḥr al-muḥīṭ, on when sufficient performance discharges a communal duty. [Arabic text](https://www.islamweb.org/ar/library/content/35/143/%D8%A7%D9%84%D9%85%D8%B3%D8%A3%D9%84%D8%A9-%D8%A7%D9%84%D8%B3%D8%A7%D8%AF%D8%B3%D8%A9-%D9%8A%D8%B3%D9%82%D8%B7-%D9%81%D8%B1%D8%B6-%D8%A7%D9%84%D9%83%D9%81%D8%A7%D9%8A%D8%A9-%D8%A8%D9%85%D9%86-%D9%81%D8%B9%D9%84%D9%87-%D8%A3%D9%88%D9%84%D8%A7)
- Al-Zarkashī, al-Burhān fī ʿulūm al-Qurʾān, on knowing the chronology of the abrogating and abrogated passages, quoting al-Bāqillānī. [Arabic text](https://www.islamweb.net/ar/library/content/67/66/index.php?ID=67&bk_no=67&idfrom=56&idto=56&page=bookcontents_ver3)
- Classical sources for context, transmission, and interpretation, with the mathematical definitions used in the comparisons. [Mathematics and fiqh bibliography](https://halaqa.io/mathematics-and-fiqh.html#sources)
- Specification, checking, and proof. [TLA+ tools](https://lamport.azurewebsites.net/tla/tools.html) · [Quint backends](https://quint.sh/docs/model-checkers) · [Apalache checking modes](https://apalache-mc.org/docs/apalache/running.html) · [Veil in Lean](https://lean-lang.org/use-cases/veil/)

## Keep reading

[English source](https://halaqa.io/protocol-verification.html) · [Web Profile 0.1 draft](https://halaqa.io/halaqa.json)
