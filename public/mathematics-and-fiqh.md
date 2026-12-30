Research draft for specialist review

# Mathematics and fiqh

When can a judgment travel to a new case, when can local accounts be combined, and when does a translation preserve meaning?

Fiqh concerns practical rulings. *Uṣūl al-fiqh* studies how legal evidence supports those rulings. Halaqa uses four formal theories to compare the steps scholars take to apply a rule, relate accounts, or interpret evidence. Each comparison is a proposed model for review.

[Read the objective intake draft](https://halaqa.io/objective-intake.html)

[Follow these abstractions into multi-agent protocol verification](https://halaqa.io/protocol-verification.html)

## One sale, four questions

A customer buys a coat and finds a tear on the first day. The seller says it left the shop whole. Was the tear there at the time of sale? The same question comes up when a file arrives corrupted, a report turns out wrong or work is delivered late. Someone has to decide when the fault arose and whose word to take.

In al-Mughnī, Ibn Qudāma discusses this dispute with a torn garment. A buyer who finds a defect (*ʿayb*, عيب) they didn’t know about may keep the item or cancel the sale. If the defect could have arisen before or after the sale, he records two transmitted positions. One takes the buyer’s word and the other the seller’s, each on oath and each from a different presumption. [Ibn Qudāma on a disputed defect](https://halaqa.io/mathematics-and-fiqh.html#source-defect)

Halaqa’s synthetic fixture keeps four facts apart: there is a fault, it was found on the first day, the seller disputes it, and it was present at sale. Finding it early doesn’t show when it arose, so a case stays in review until the last fact is settled. The fixture tests that separation. It does not state the classical rule. [Halaqa’s fixtures](https://halaqa.io/objective-intake.html#cases)

Type theory asks what kind of claim each report makes. Category theory asks what survives moving that claim to a specified case or vocabulary. Sheaf theory asks whether accounts of overlapping sets of cases fit together. Institution theory asks whether a claim holds under equivalent presentations of the same facts.

## Which terms and practices line up?

Start on either side of the table. The last column names the condition that makes each comparison useful in Halaqa.

[Open the extended map of uṣūl, ḥadīth, and tafsīr.](https://halaqa.io/mathematics-and-fiqh.html#expanded-map)

Candidate correspondences between formal theories and Islamic legal scholarship

| Formal term | Islamic term or practice | What the model must account for |
| --- | --- | --- |
| [Type theory · judgment, dependent type](https://halaqa.io/mathematics-and-fiqh.html#types) | *Ḥukm* (حكم, ruling) and *dalīl* (دليل, evidence or proof). Separate judgments about validity, normative rulings, and an agent’s authority in Halaqa. | Make the premises a derivation needs explicit. A proof inside the model inherits the interpretation of those premises. |
| [Category theory · object, map, composition](https://halaqa.io/mathematics-and-fiqh.html#categories) | *Taḥqīq al-manāṭ* (تحقيق المناط, determining whether an established rule applies in the case). Compare with *qiyās* (قياس, legal analogy). | Specify admissible maps and what they preserve. Applying a rule in a case can require fresh evidence about that case. |
| [Sheaf theory · restriction, overlap, gluing](https://halaqa.io/mathematics-and-fiqh.html#sheaves) | *Takhṣīṣ al-ʿāmm* (تخصيص العام, specifying the scope of general wording). Compare local accounts of a ruling while tracking *ikhtilāf* (اختلاف, scholarly disagreement). | Define a common scope and what counts as a cover. Two local assignments must agree on each shared case before they can be combined into a single assignment. |
| [Institution theory · signature, model, satisfaction](https://halaqa.io/mathematics-and-fiqh.html#institutions) | Compare how two presentations describe a case and its applicable evidence. School-specific readings of a *dalīl* can supply different interpretations. | Translate the claim and read back the target interpretation in the source vocabulary. Both routes must give the same truth value. This is a proposed modeling practice without a single classical counterpart. |

## Type theory asks what can be claimed

“The coat is torn” is an observation. “The tear meets this rule’s conditions” is a judgment under a profile. “This act is permissible” is a normative claim. A type records which sort of judgment is being made. A dependent type can also tie the claim to the particular case, as in “evidence that this coat was torn at this sale,” so a witness for another sale cannot fill that slot.

Halaqa’s Lean model indexes proposals by authorization, normative ruling, or validity. It uses separate result types. The uṣūl distinction between *ḥukm taklīfī* (حكم تكليفي, a ruling concerning conduct) and *ḥukm waḍʿī* (حكم وضعي, which includes such relations as cause, condition, and impediment) helps explain why the formal questions should be distinct. Agent authorization is a Halaqa protocol judgment of its own. [Lean on dependent types](https://halaqa.io/mathematics-and-fiqh.html#source-lean-types) · [Source on *ḥukm waḍʿī*](https://halaqa.io/mathematics-and-fiqh.html#source-wadi)

[See how categories with families could model typed evidence in Ḥanbalī uṣūl.](https://halaqa.io/mathematics-and-fiqh.html#hanbali-cwf)

## Category theory asks what survives a move

Take vocabularies as objects and maps from old premise names to new names as arrows. Every vocabulary has an identity map. Renaming once and then again has the same effect as renaming by the composed map. Halaqa proves this for guards. It also proves that evaluating the renamed guard on target inputs gives the same result as evaluating the original on inputs pulled back by that map. If a map merges a condition and an impediment, the raw evaluation result still has its transport law, but validity of the renamed guard needs a separate check. [Category theory reference](https://halaqa.io/mathematics-and-fiqh.html#source-category) · [Lean model](https://halaqa.io/mathematics-and-fiqh.html#source-halaqa)

Al-Shāṭibī’s treatment of *taḥqīq al-manāṭ* starts with a rule established by its proof and asks where it applies. This gives a concrete discipline for a proposed move from a general rule to a particular case. In *qiyās*, the jurist argues from an original case (*aṣl*, أصل) to a new one (*farʿ*, فرع) using a relevant effective cause (*ʿilla*, علة). A proposed composition of two such steps would need its own justification that the relevant ground survives and the destination meets the applicable conditions. The identity and composition laws for premise names establish a much narrower result. [Al-Shāṭibī](https://halaqa.io/mathematics-and-fiqh.html#source-shatibi) · [Source on *qiyās*](https://halaqa.io/mathematics-and-fiqh.html#source-qiyas)

In ḥadīth criticism, an *isnād* (إسناد, chain of transmission) suggests another model of a composable path. A path can record who transmits from whom. Ibn al-Ṣalāḥ’s criteria for a sound report go beyond continuity of that chain to include scrutiny of narrators and of the report itself. Concatenating recorded links supplies only the path. [Ibn al-Ṣalāḥ’s criteria](https://halaqa.io/mathematics-and-fiqh.html#source-hadith)

## Sheaf theory asks whether accounts fit together

Fix a profile and revision. A cover is a collection of sets of cases whose union is the scope being reviewed. A local assignment gives one result to each case in one of those sets. Restriction keeps only the results for a smaller set. A set-valued sheaf requires every family of local assignments that agrees on each overlap to have exactly one combined assignment on the covered scope. Restriction alone gives the starting structure, a presheaf, once restriction in stages agrees with restriction in one step. [Stacks Project, sheaves](https://halaqa.io/mathematics-and-fiqh.html#source-sheaves)

Suppose two reviewers report proposed validity results for overlapping sets of disputed sales. If their assignments agree on every shared scenario, the combined table can use the value supplied by any reviewer covering each scenario. If they give opposite results for the same aligned scenario, a single-valued table extending both cannot exist. If the reports use different school profiles, keep the profile in the case key until there is a justified alignment. Scholarly disagreement can be represented explicitly by keeping each position and its source. [Halaqa’s point-claim result](https://halaqa.io/mathematics-and-fiqh.html#source-halaqa)

*Takhṣīṣ* gives a point of comparison for scope. Ibn Qudāma discusses how particular evidence can delimit the reach of general wording. Mathematical restriction takes a smaller scope as given. Juristic specification supplies an argument for which scope the wording should have. Gluing a table of aligned results also leaves the admission of reports and the authority of a ruling to their own procedures. [Ibn Qudāma on specification](https://halaqa.io/mathematics-and-fiqh.html#source-takhsis)

## Institution theory asks what a translation preserves

A signature supplies symbols such as “torn at sale.” A sentence uses those symbols. A model interprets them, and satisfaction says whether the sentence holds in the model. Under a signature map, translate sentences forward and read models back in the source vocabulary. The satisfaction condition says that the translated sentence holds in the target model exactly when the original holds in that model read back. [Goguen and Burstall on institutions](https://halaqa.io/mathematics-and-fiqh.html#source-institutions)

Consider renaming the atom for “torn at sale” and evaluating it against the same observations under its new name. Lean verifies the satisfaction law for such Boolean guard translations. Substituting “found on the first day” for “torn at sale” would demand a different justification. An unchanged sentence can also have different support under different school profiles, even when the profiles share its vocabulary. A translation of symbols leaves each profile’s accepted premises and rules of interpretation to be checked. [Halaqa’s satisfaction theorem](https://halaqa.io/mathematics-and-fiqh.html#source-halaqa)

## What do the four accounts share?

Category theory supplies a language for composing changes. The same vocabulary map can move a guard forward and read inputs back. Sheaves add a cover and a local-to-global law. Institutions add sentences, models, and a satisfaction law. Dependent types can express the judgments and state all of these laws in Lean. Expressing a law in a type leaves the proof of that law as its own task.

There is one exact correspondence in the simpler vocabulary question. A taxonomy ordered by specialization can be written as a category with one arrow from each narrower kind to each broader comparable kind. Those arrows encode the same order. Classifying a real event still requires deciding which kinds apply to it. The context record keeps track of which profile, revision, actor, action, and purpose the conclusion depends on. Reusing a decision on a shorter summary requires equal summaries to give equal decisions, as the intake draft’s School Ops fixture illustrates with consent at scheduling and consent at delivery. [Intake guarantees](https://halaqa.io/objective-intake.html#guarantees) · [School Ops fixture](https://halaqa.io/objective-intake.html#cases)

## Categories with families for Ḥanbalī uṣūl al-fiqh

This research draft tests categories with families (CwFs) on a fragment of Ḥanbalī legal reasoning. A CwF gives the case, the judgment to be established, and the evidence for it three explicit places. Recording a derivation leaves the underlying situation intact. Cartmell’s contextual categories can also express the derivation as a section over the same case. The CwF presentation makes the term family explicit and lets cases have several refinement paths without choosing a parent for each one. [CwF definitions and comparison](https://halaqa.io/objective-intake.html#cwfs)

Candidate correspondence between CwF primitives and Ḥanbalī reasoning

| CwF primitive | Ḥanbalī point of comparison | Proposed interpretation |
| --- | --- | --- |
| Terminal context ◇ | A common place to state a presumption (*al-aṣl*). | Every case has a unique substitution to the empty context. This allows the same statement of a default to be used in every case. Its authority and eligibility conditions come from the selected profile. |
| Context Γ | The situation (*wāqiʿah*) and the circumstances of the accountable person (*ḥāl al-mukallaf*). | Record the relevant person, act, and facts about causes, conditions, and impediments. Track which facts are established, unknown, or contested. |
| Substitution γ | Factual refinement. Compare specification of general wording (*takhṣīṣ*) and qualification of unrestricted wording (*taqyīd*). | A map from a more detailed case to a less detailed one can select the facts the source judgment uses. Deciding that a text narrows a rule’s reach is a distinct interpretive step. [Ibn Qudāma](https://halaqa.io/mathematics-and-fiqh.html#source-takhsis) |
| Type A over Γ | A claim about a *ḥukm taklīfī* or *ḥukm waḍʿī*. | Use a type expressing a particular proposed judgment under a named profile. Keep the five conduct classifications, judgments of validity, and relations such as cause or impediment distinct. Types can also express factual premises. [Declaratory rulings](https://halaqa.io/mathematics-and-fiqh.html#source-wadi) |
| Term t of A | Evidence (*dalīl*) and the reasoning that uses it (*istidlāl*). | A derivation records how cited evidence supports the encoded claim. Preserve source attributions and distinguish textual evidence, a claim of consensus, and the premises of an analogy. |
| Comprehension Γ.A | A case with a specified premise or a contract with a stipulated condition (*sharṭ*). | The extension records the original case and a witness of the chosen premise. The juristic assessment determines whether the proposed stipulation is admissible and what follows from it. |
| Projection p and generic term q | Keeping the base case in view and using the added premise. | The projection forgets the premise and reindexes prior typed judgments. The generic term reads the witness within the extension. A concrete case maps into the extension once it supplies that witness. |

### Which proofs travel?

Fix a profile and revision. A derivation reindexes along a chosen substitution into a term of the reindexed claim. A text’s general wording (*ʿāmm*) still needs an interpretation that identifies which cases it covers. A specifying text (*mukhaṣṣiṣ*) can narrow that scope, and newly established facts can change whether an impediment fires. Keep the derivation conditional on those premises. Reindexing the conditional argument leaves a separate question about whether its premises hold at the destination. Ibn Qudāma discusses when restricted wording governs unrestricted wording. Ibn al-Qayyim separately considers changes in fatwā with circumstances, intentions, and customs. [Scope of wording](https://halaqa.io/mathematics-and-fiqh.html#source-takhsis) · [Changing fatwā](https://halaqa.io/mathematics-and-fiqh.html#source-fatawa)

### Individual and communal discharge evidence

In the Lean model, A expresses a qualification in Γ. The judgment B over Γ.A expresses that the selected witness meets the discharge criterion. A dependent product `Π(A, B)` gives a derivation at the generic qualified witness, which can be instantiated at any qualified witness by substitution. A dependent sum `Σ(A, B)` records a qualified witness together with evidence that this witness meets the criterion. The qualification can range over individuals or groups. [Product and generic evaluation in Lean](https://github.com/larsbx/halaqa.io/blob/0e9199828371796d7240762a33b69ad8fb4acedc/formal/HanbaliCwFObligations.lean#L54) · [Sum and projections in Lean](https://github.com/larsbx/halaqa.io/blob/0e9199828371796d7240762a33b69ad8fb4acedc/formal/HanbaliCwFObligations.lean#L98)

These are candidate models of performance evidence for *farḍ ʿayn* and *farḍ kifāyah*. The proofs transform evidence for a stated criterion. The [scoped duty layer](https://halaqa.io/mathematics-and-fiqh.html#scoped-deontic-duties) applies the governing rule to liability, release, and changes in the duty’s mode.

#### The generic uniqueness criterion

Let a₀ be a qualified witness in Γ. The equation `q = a₀[p]` says the generic witness in Γ.A is a₀ reindexed along the projection. Lean proves that this is equivalent to uniqueness in every refinement `γ : Δ → Γ`. Each witness of `A[γ]` over Δ equals `a₀[γ]`. The equation makes the section determined by a₀ inverse to the projection. Pulling the Σ discharge evidence back along the projection gives a derivation at the generic witness, which introduces a Π term. In the other direction, applying a Π term to a₀ supplies the evidence needed for a Σ pair. [Generic uniqueness equivalence](https://github.com/larsbx/halaqa.io/blob/0e9199828371796d7240762a33b69ad8fb4acedc/formal/HanbaliCwFObligations.lean#L132) · [Discharge maps in Lean](https://github.com/larsbx/halaqa.io/blob/0e9199828371796d7240762a33b69ad8fb4acedc/formal/HanbaliCwFObligations.lean#L206)

Lean now reindexes the uniqueness witness directly. Pulling the generic witness back along the lifted refinement recovers the refined generic witness. The intermediate derivations carry different judgment indices, so the proof compares them using heterogeneous equality (`HEq`). At the endpoints, the derivations have the same type, and `eq_of_heq` gives the ordinary equality required by the refined witness. [Lifted generic-witness law](https://github.com/larsbx/halaqa.io/blob/abdeb3fb79e968fcdb82f26a55914168b86b9110/formal/HanbaliCwFObligations.lean#L67) · [Witness reindexing proof](https://github.com/larsbx/halaqa.io/blob/abdeb3fb79e968fcdb82f26a55914168b86b9110/formal/HanbaliCwFScopedDuties.lean#L136)

#### Why uniqueness in Γ is insufficient

The checked countermodel uses types with distinguished points. At the terminal context Γ, the qualification family has two local values, `false` and `true`. Only `false` gives a term in Γ, and it has discharge evidence, so Σ is inhabited. The generic extension also contains the local point `true`, where the discharge judgment has no evidence. A Π term would have to evaluate there, so Π is empty. At that point the generic witness is `true` and `a₀[p]` is `false`. [Failed generic equation and countermodel in Lean](https://github.com/larsbx/halaqa.io/blob/0e9199828371796d7240762a33b69ad8fb4acedc/formal/HanbaliCwFObligationsCases.lean#L120)

### Scoped duties and release from liability

The deontic layer applies a governing rule to performance evidence. A duty separately records its mode, its liable bearers, its sufficient performing units, and its discharge criterion. A performing unit can be one person or a coalition. Release from liability (*barāʾah*) is a separate judgment for each bearer. In individual mode it requires direct evidence for that bearer. In communal mode a single qualifying performance can release every bearer covered by the communal release rule. [Duty and evidence types in Lean](https://github.com/larsbx/halaqa.io/blob/9dd8fa6599602a78bb08dc5968fc9cd3b6f71c7f/formal/HanbaliCwFScopedDuties.lean#L19) · [Release rule and coverage in Lean](https://github.com/larsbx/halaqa.io/blob/9dd8fa6599602a78bb08dc5968fc9cd3b6f71c7f/formal/HanbaliCwFScopedDuties.lean#L48)

#### Sufficient performing units

A sufficiency criterion connects individual agents to the units that can satisfy the duty. In the single-agent case, an eligible agent is the unit. A coalition qualifies by carrying evidence that it meets the threshold. A fixed two-agent unit carries evidence that the agents are distinct. The model can also record which agents belong to a unit. The governing rule separately determines each member’s liability. [Sufficiency criteria in Lean](https://github.com/larsbx/halaqa.io/blob/6bf850cce5e3ecadd96f95a4814da13547c6e9e0/formal/HanbaliCwFScopedDutiesCriteria.lean#L38)

#### Two-person performance quorum

A performance quorum specifies whose participation is needed to discharge the duty. The circle’s charter determines who has authority and how decisions are made. In the checked example, two residents are liable and the rule requires both to participate. One participant falls short. The two-person coalition supplies one witness of communal discharge, and the rule releases both covered residents. Lean also checks that the communal route gives no release in individual mode and that communal evidence gives no release to a bearer outside the rule’s coverage. [Quorum and release checks in Lean](https://github.com/larsbx/halaqa.io/blob/9dd8fa6599602a78bb08dc5968fc9cd3b6f71c7f/formal/HanbaliCwFScopedDutiesCases.lean#L34)

The threshold fixture gives membership evidence for both participants and rejects a solo candidate. The fixed-pair fixture rejects a repeated agent and verifies that swapping two distinct agents produces a different ordered witness. Stable uniqueness therefore depends on how performing units are represented, even when exactly two agents are eligible. [Coalition participation and threshold checks](https://github.com/larsbx/halaqa.io/blob/6bf850cce5e3ecadd96f95a4814da13547c6e9e0/formal/HanbaliCwFScopedDutiesCriteriaCases.lean#L98) · [Distinctness and pair order checks](https://github.com/larsbx/halaqa.io/blob/6bf850cce5e3ecadd96f95a4814da13547c6e9e0/formal/HanbaliCwFScopedDutiesCriteriaCases.lean#L125)

#### Fixed-size quorums from agent vectors

`AgentVec` represents an ordered list of a chosen length as nested products ending in `Unit`. The quorum criterion pairs the vector with distinctness evidence. `AllDistinct` compares the head with every later entry, then repeats on the tail. `InVec` records evidence that the queried agent matches an entry. These checks use the supplied distinctness and equality judgments. [Distinctness and membership in Lean](https://github.com/larsbx/halaqa.io/blob/72e0c1745022ab15ff65cb510641a373ff4e7bd2/formal/HanbaliCwFVectorQuorums.lean#L90) · [Vector quorum criterion](https://github.com/larsbx/halaqa.io/blob/72e0c1745022ab15ff65cb510641a373ff4e7bd2/formal/HanbaliCwFVectorQuorums.lean#L109)

The projection law `p ∘ liftSubst γ = γ ∘ p` says that forgetting the added witness after lifting a refinement gives the same map as forgetting it first and then refining. Lean derives product substitution from this law and vector substitution by induction on the length. The quorum constructor uses that theorem when it reindexes the generic vector. [Lifted projection law](https://github.com/larsbx/halaqa.io/blob/72e0c1745022ab15ff65cb510641a373ff4e7bd2/formal/HanbaliCwFObligations.lean#L47) · [Product and vector substitution](https://github.com/larsbx/halaqa.io/blob/72e0c1745022ab15ff65cb510641a373ff4e7bd2/formal/HanbaliCwFVectorQuorums.lean#L42)

The fixtures qualify one agent, reject a repeated agent in a pair, and build a four-agent quorum with all six pairwise distinctness proofs. The membership checks give evidence for the fourth agent and rule out a fifth, unlisted agent in that fixture. A qualifying vector establishes the composition of a sufficient unit. A separate performance term attests that the unit met the discharge criterion. The governing rule determines the legal effect of that performance and supplies any approval to change the duty’s mode. [Single-agent, repeated-pair, and four-agent fixtures](https://github.com/larsbx/halaqa.io/blob/72e0c1745022ab15ff65cb510641a373ff4e7bd2/formal/HanbaliCwFVectorQuorumsCases.lean#L36) · [Membership fixtures](https://github.com/larsbx/halaqa.io/blob/72e0c1745022ab15ff65cb510641a373ff4e7bd2/formal/HanbaliCwFVectorQuorumsCases.lean#L71)

#### Charter-scoped approval for *taʿayyun*

A charter can carry issuer standing and approval for using factual evidence to a refinement within its scope. Stable uniqueness supports conversion between communal and generic discharge evidence. Issuer standing and approval are premises of the modeled ruling. In the Fin 1 check with one qualified agent, communal performance evidence survives the round trip through individual performance evidence. [Scoped evidence in Lean](https://github.com/larsbx/halaqa.io/blob/main/formal/HanbaliCwFScopedRulings.lean) · [Fin 1 round-trip proof](https://github.com/larsbx/halaqa.io/blob/0db63b18edded6c89a2e1e79897141341d68a0ea/formal/HanbaliCwFWitnessDesignationSetCases.lean#L104)

#### Issuer standing and scoped authority rulings

An issuer and governing rule establish a personal duty for a specific bearer and act. Factual individualization requires an indispensable contribution. Executive designation can require personal performance or ensuring performance. [Bearer-specific obligations in Lean](https://github.com/larsbx/halaqa.io/blob/main/formal/HanbaliCwFWitnessObligations.lean)

#### Communal and personal release

Communal and personal release are tracked separately. In the Fin 3 check, agent 0 discharges the communal duty while agent 1 still owes personal performance. The temporal model preserves recorded releases through later transitions. [Fin 3 executive-order counterexample](https://github.com/larsbx/halaqa.io/blob/f1d0fe6f09e10ef4743bee161a6173021be917af/formal/HanbaliCwFWitnessObligationsCases.lean#L98) · [Temporal duty model](https://github.com/larsbx/halaqa.io/blob/main/formal/CrossCircleDuties.lean)

### Stipulations and defaults

Ibn Taymiyya argues for a presumption of permissibility and validity for contracts and stipulations, subject to evidence of prohibition or invalidity. He distinguishes adding a condition to the usual terms from contradicting the contract’s purpose. In a synthetic intake case, a clause requires an inspection record before a delivery is marked complete. If A is the type of inspection records for that delivery, mapping into Γ.A requires supplying one. The pairing law checks that requirement in the model. Clause admissibility, whether the inspection took place, and fulfillment of the other terms each need their own evidence. [Ibn Taymiyya on contracts and conditions](https://halaqa.io/mathematics-and-fiqh.html#source-contract-stipulations)

A default can travel as a sourced rule with its eligibility conditions. An unconditional term of permission over ◇ would pull back to every case, including one where the chosen profile treats an established impediment as decisive. That gives a test for the model. Use the same default rule in both cases and check that the blocker changes the decision in the blocked case. The profile also decides how to handle uncertainty about a blocker.

### Riwāyāt and review

Preserve transmitted positions attributed to Aḥmad (*riwāyāt*), jurists’ reasoned positions within the school (*awjuh*), and derivations extending a known position to another question (*takhrīj*) as distinct records. Opposing conclusions have different judgment types. Distinct arguments for the same conclusion can inhabit the same family. In Lean, keep citation and derivation data in `Type`, with a checked judgment in `Prop`, where proofs are irrelevant. This preserves material for *tarjīḥ*, the weighing of positions. The criteria for weighing and the authority to decide need to be specified separately. [Al-Mardāwī on classifying and weighing positions](https://halaqa.io/mathematics-and-fiqh.html#source-mardawi) · [Lean’s proof and type model](https://halaqa.io/mathematics-and-fiqh.html#source-lean-types)

A generalized algebraic presentation makes substitution and comprehension explicit. Ibn Taymiyya’s critique of essential definitions supplies a historical point of comparison for grounding definitions in particulars. The comparison supports asking which cases and arguments the formalization can recover. Establishing an isomorphism for a fragment would require defining a source calculus, giving translations in both directions, and proving round trips that preserve judgments, derivations, substitution, and comprehension. [Ibn Taymiyya on definitions](https://halaqa.io/mathematics-and-fiqh.html#source-greek-logic) · [Algebraic presentation](https://halaqa.io/objective-intake.html#cwfs)

## An extended map of the Islamic sciences

Use these comparisons to ask what each proposed model would need to preserve. Some give a direct formal encoding once the objects and maps are specified. Others identify a shared problem that each discipline addresses in its own way.

### Sheaf theory and reconciliation of evidence

Candidate sheaf-theoretic comparisons

| Formal structure | Term or practice | What would make the comparison precise |
| --- | --- | --- |
| Base and opens | *Al-wāqiʿ*, actual circumstances. *Siyāq*, textual context. *Farʿ*, a derived case. *Sabab al-nuzūl*, an occasion of revelation. | Choose what a point records. A sheaf of verdicts can use situations as points and sets of situations as opens. A sheaf of textual readings would need its own base. Source passages and occasions can supply data about cases. |
| Restriction | *Takhṣīṣ* of general wording (*ʿāmm*) and *taqyīd* of an unqualified expression (*muṭlaq*). | An accepted specification or qualification can help determine the narrower domain or the added predicate. Restriction then evaluates the same assignment on that domain. Jurists give reasons for narrowing the reading. [Specification](https://halaqa.io/mathematics-and-fiqh.html#source-takhsis) · [Qualification](https://halaqa.io/mathematics-and-fiqh.html#source-taqyid) |
| Matching and gluing | *Al-jamʿ wa-l-tawfīq*, reconciling apparently conflicting evidence. | Give an interpretation of each text so that the resulting local assignments agree where both apply. Only then does the sheaf condition give a unique combined assignment on the cover. The work of harmonization can lie in finding that interpretation. |
| Obstruction and H^1 | *Taʿāruḍ*, conflict between evidences or indications. *Tarjīḥ*, giving preference. *Naskh*, abrogation. | Opposite values on a shared case already fail the matching test. A cohomological obstruction needs additional structure, for example a specified torsor and a nonzero class that obstructs its global section. Neither preference nor abrogation follows from either mathematical failure. A claim of abrogation needs its own evidence, including chronology. [The torsor example](https://halaqa.io/mathematics-and-fiqh.html#source-torsors) |
| Stalk and germ | *Taḥqīq al-manāṭ* in an individual case and the issue of a concrete *fatwā*. | A stalk collects germs of sections near the point. Two representatives give the same germ if they agree on some smaller neighborhood. A fatwā also requires establishing the facts, choosing the applicable rule, and exercising the relevant scholarly authority. [Al-Shāṭibī on application](https://halaqa.io/mathematics-and-fiqh.html#source-shatibi) |

### Category theory, transmission, and legal inference

Candidate categorical comparisons

| Formal structure | Term or practice | What would make the comparison precise |
| --- | --- | --- |
| Objects, arrows, composition | Narrators (*ruwāt*), reception and transmission (*taḥammul wa-l-adāʾ*), *isnād*, discontinuity (*inqiṭāʿ*). | With narrators as objects, a directed link can record who transmitted which report to whom and by which mode. Concatenating compatible paths gives associative composition, with empty paths as identities. A missing link prevents that claimed path from being built from the admitted edges. Authentication and hadith grading require additional judgments. [Criteria for a sound report](https://halaqa.io/mathematics-and-fiqh.html#source-hadith) |
| Arrow or functor | *Qiyās* from *aṣl* to *farʿ* through a relevant *ʿilla*. | An individual analogy is a candidate transfer between cases. A functor would act on whole categories, preserving identities and composition across all admitted maps. That property requires a proof for the chosen representation of analogical steps. |
| Natural transformation | Comparison of two madhhab methodologies or two *qirāʾāt* (Qurʾanic readings). | Give both functors and a comparison at each object. For each map of cases, comparing before or after that map must give the same composite. A comparison of readings can begin at the level of texts and their interpretations, without assuming such a family exists. |
| Adjunction | *Ẓāhir*, the apparent reading, and *taʾwīl*, an interpretation supported by further reasons or evidence. | An adjunction needs two specified functors and a natural bijection between the relevant sets of maps. The tension between two readings suggests a question about structure. It supplies neither the functors nor the bijection. |
| Cocone or colimit | *Ijmāʿ*, juristic consensus. | A diagram of derivations could map to a common record. A colimit requires every compatible family of maps from that diagram to factor uniquely through the proposed object. A record of convergence has a different guarantee from the authority claimed for a legally recognized consensus. [Source on consensus and analogy](https://halaqa.io/mathematics-and-fiqh.html#source-qiyas) |
| Terminal object | *Maqāṣid al-sharīʿa* and the five necessities in al-Ghazālī’s account. | Objectives may index or constrain a model. A terminal object requires exactly one map from every object to it. Several objectives and competing reasons for a ruling give no such uniqueness on their own. [Al-Ghazālī’s five necessities](https://halaqa.io/mathematics-and-fiqh.html#source-maqasid) |

### Type theory, proof records, and grades of evidence

Candidate type-theoretic comparisons

| Formal structure | Term or practice | What would make the comparison precise |
| --- | --- | --- |
| Types and terms | Acts of legally responsible persons (*afʿāl al-mukallafīn*) and the five normative rulings. | An act and its assigned ruling can be different types of records. Index a judgment by the act, scope, and rule profile. The same act description can be classified differently under a different profile or circumstances. |
| Dependent functions and pairs | *Sabab*, cause. *Sharṭ*, condition. *Māniʿ*, impediment. Compare a prayer’s timing and ritual purity. | A dependent function can express a derivation that takes the witnesses it requires. A dependent pair can store an act together with evidence specific to that act. The interpretation defines which prerequisites and impediments matter for each judgment. [On declaratory rulings](https://halaqa.io/mathematics-and-fiqh.html#source-wadi) |
| Proof term and provenance | *Dalīl*, evidentiary basis. *Isnād*, transmission chain. *Matn*, the report’s text. | Keep the text, transmission record, and derivation in separate fields. A Lean proof inhabits the encoded proposition. The proposition is meaningful even when no proof is known. The type checker checks the derivation against formal premises. [Propositions as types](https://halaqa.io/mathematics-and-fiqh.html#source-lean-types) |
| Universes and evidence tiers | *Qaṭʿī* and *ẓannī* (definitive and presumptive). *Mutawātir* and *āḥād* (mass-transmitted and reports below that threshold). The ordering of interpretive sources discussed in tafsīr. | Encode source kind, authority, and confidence with explicit types or relations. A type universe instead governs which types may occur at a level. Ibn Taymiyya’s discussion of explaining the Qurʾan by the Qurʾan, Sunnah, and Companions offers an example of interpretive priorities. [Source on methods of tafsīr](https://halaqa.io/mathematics-and-fiqh.html#source-tafsir) |
| Subtyping and classification | *Ṣaḥīḥ*, *ḥasan*, *ḍaʿīf*. *Farḍ ʿayn* and *farḍ kifāya* (individual and communal duties). | A stronger evidence predicate can imply a weaker named threshold if that implication is proved. The labels for sound, fair, and weak reports should retain their distinct meanings. Individual and communal duties differ in who bears the obligation and how it is discharged. [Ibn Ḥajar on grades and corroboration](https://halaqa.io/mathematics-and-fiqh.html#source-grades) |

### Context theory and changes of scope in tafsīr and fiqh

Candidate comparisons for reasoning across contexts

| Formal operation | Term or practice | What would make the comparison precise |
| --- | --- | --- |
| Context-indexed truth | *Siyāq*, textual context. *Asbāb al-nuzūl*, occasions of revelation. *Asbāb al-wurūd*, circumstances of a report’s utterance. *ʿUrf*, relevant custom. | McCarthy writes `ist(c, p)` for a proposition `p` true in context `c`. Record textual, historical, and customary facts separately so the interpretation can state which facts it depends on. [McCarthy on context](https://halaqa.io/mathematics-and-fiqh.html#source-mccarthy) |
| Lifting a statement | *Al-ʿibra bi-ʿumūm al-lafẓ lā bi-khuṣūṣ al-sabab*, giving weight to general wording beyond a particular occasion. | Treat the general wording and its interpretation as the basis for the wider scope. A formal lifting rule states the conditions for that move, including relevant specifications or qualifications. One historical instance alone cannot establish a universal claim. [Al-Zarkashī on occasion and wording](https://halaqa.io/mathematics-and-fiqh.html#source-zarkashi) |
| Context-dependent application | *Taghayyur al-fatwā*, variation in fatwā with circumstances such as time, place, and custom. | Track which inputs have changed and which rule or principle is held fixed in the comparison. If the result changes, state the premise or ground responsible for that change. [Ibn al-Qayyim on variation in fatwā](https://halaqa.io/mathematics-and-fiqh.html#source-fatawa) |
| Shift of discourse frame | *Iltifāt*, rhetorical shifts such as a change from referring to someone to addressing them. | In al-Fātiḥa, the move from speaking about God to directly addressing Him can be recorded as a change in discourse roles. Tracking the addressee helps keep references straight. Explaining the rhetorical effect is a further interpretive task. [Al-Zamakhsharī on the shift](https://halaqa.io/mathematics-and-fiqh.html#source-iltifat) |

### Decision theory, uncertainty, and defeasible inference

Candidate comparisons for uncertain and revisable judgments

| Formal operation | Term or practice | What would make the comparison precise |
| --- | --- | --- |
| Multi-criteria decision | *Fiqh al-muwāzanāt*, weighing benefits (*maṣāliḥ*) and harms (*mafāsid*). | State the constraints, competing considerations, and any priority rule. Numeric utility optimization additionally needs justified scales and an aggregation rule. [Study on the jurisprudence of balances](https://halaqa.io/mathematics-and-fiqh.html#source-balances) |
| Risk-sensitive choice | *Sadd al-dharāʾiʿ*, blocking means to a wrongful outcome, and priority given to averting harm. | Represent the act, the possible outcome, and the evidence linking them. A minimax model would additionally require a set of alternatives and an explicit worst-case ordering. Neither probabilities nor a worst-case rule are supplied by the comparison alone. [Study on means and consequences](https://halaqa.io/mathematics-and-fiqh.html#source-balances) |
| Combining evidence | *Iʿtibār*, examining other routes, including *shawāhid* and *mutābaʿāt* (forms of corroboration). | Check shared sources and the kind of weakness each route carries. Suitable corroboration can support *ḥasan li-ghayrih* under a scholar’s criteria. Bayesian updating and Dempster–Shafer combination have different assumptions. Neither can be applied merely by counting routes. [Ibn Ḥajar’s conditions for corroboration](https://halaqa.io/mathematics-and-fiqh.html#source-grades) |
| Threshold for action | *Ghalabat al-ẓann*, a preponderant judgment, and *yaqīn*, certainty. | Specify what counts as sufficient evidence for the particular judgment and authority. The terms by themselves give no numerical threshold and settle no general division between what creed and practical law require. |
| Defeasible persistence | *Istiṣḥāb*, presuming continuity, and *al-yaqīn lā yazūl bi-l-shakk*, certainty is not removed by doubt. | An established state can persist under a stated default. In the ablution example, doubt alone and admitted evidence of a nullifying event have different effects. Encode what can defeat the default and who admits that evidence. [Ibn Qudāma on doubt after ablution](https://halaqa.io/mathematics-and-fiqh.html#source-continuity) |

## Sources and formal results

- Al-Shāṭibī, al-Muwāfaqāt, Book of Ijtihād, first question, on determining the application of an established ruling. [Arabic edition and contents](https://www.islamarchive.cc/ketab_content/915/p-2715) · [Definition quoted and discussed](https://maknoon.org/ai/view.php?bk=01_59225&p=49)
- Ibn Qudāma, Rawḍat al-nāẓir, discussion of particular evidence specifying general wording. [Specification](https://islamicbook.ws/asol/rwdht-alnadhr-.pdf#page=106) · [Unrestricted and qualified wording](https://www.islamicbook.ws/asol/rwdht-alnadhr-002.html)
- Ibn Taymiyya, Majmūʿ al-fatāwā, vol. 29, pp. 132–133 and 155–156, on the presumption for contracts and the limits of added conditions. [Arabic volume](https://www.hasbunallaah.com/wp-content/uploads/books/Arabic/fatawa-ibn-taymiah/ar_29_Fatawa_Ibn_Taymiyyah.pdf#page=132) · [Contract purpose and added conditions](https://babelmadina.com/livre/s_fmajfatawa/682)
- Al-Mardāwī, al-Inṣāf, introduction, on distinguishing transmitted positions and juristic views and identifying the preferred position. [Arabic text](https://www.islamweb.com/ar/library/content/26/1/%D8%A7%D9%84%D8%A5%D9%86%D8%B5%D8%A7%D9%81)
- Ibn Taymiyya, Against the Greek Logicians, trans. Wael B. Hallaq, chapter 2, on definitions. [Oxford University Press](https://doi.org/10.1093/acprof:oso/9780198240433.003.0002)
- The roles of original case, new case, and effective cause in legal analogy. [Islamic Normative Legal Theory, Journal of Law and Religion](https://www.cambridge.org/core/journals/journal-of-law-and-religion/article/islamic-normative-legal-theory-framework-and-applications/2FD4C0E512D8AABA4FD73EB15B8B4192)
- Egyptian Ministry of Awqaf, on cause, condition, and impediment. [الحكم الوضعيّ](https://awkafonline.gov.eg/content-sections/111/2832/%D8%A7%D9%84%D8%AD%D9%83%D9%85-%D8%A7%D9%84%D9%88%D8%B6%D8%B9%D9%8A%D9%91)
- Ibn al-Ṣalāḥ’s definition of a sound report, quoted and commented on by al-ʿIrāqī. [Al-Taqyīd wa-l-īḍāḥ](https://www.islamweb.net/ar/library/content/312/8/%D8%A7%D9%84%D9%86%D9%88%D8%B9-%D8%A7%D9%84%D8%A3%D9%88%D9%84-%D9%85%D9%86-%D8%A3%D9%86%D9%88%D8%A7%D8%B9-%D8%B9%D9%84%D9%88%D9%85-%D8%A7%D9%84%D8%AD%D8%AF%D9%8A%D8%AB-%D9%85%D8%B9%D8%B1%D9%81%D8%A9-%D8%A7%D9%84%D8%B5%D8%AD%D9%8A%D8%AD-%D9%85%D9%86-%D8%A7%D9%84%D8%AD%D8%AF%D9%8A%D8%AB)
- Theorem Proving in Lean 4, [Dependent Type Theory](https://lean-lang.org/theorem_proving_in_lean4/Dependent-Type-Theory/) and [Propositions and Proofs](https://lean-lang.org/theorem_proving_in_lean4/Propositions-and-Proofs/).
- Emily Riehl, [Category Theory in Context](https://math.jhu.edu/~eriehl/context/), chapter 1.
- The Stacks Project, [Sheaves on a space](https://stacks.math.columbia.edu/tag/006S) and [Sheaves on a site](https://stacks.math.columbia.edu/tag/00VM).
- Joseph Goguen and Rod Burstall, [Institutions: Abstract Model Theory for Specification and Programming](https://www.lfcs.inf.ed.ac.uk/reports/90/ECS-LFCS-90-106/).
- Al-Iṣfahānī, Bayān al-mukhtaṣar, on the unqualified and qualified expression. [Arabic text](https://www.islamweb.net/ar/library/content/102/1397/%D9%85%D8%B3%D8%A3%D9%84%D8%A9-%D8%A5%D8%B0%D8%A7-%D9%88%D8%B1%D8%AF-%D9%85%D8%B7%D9%84%D9%82-%D9%88%D9%85%D9%82%D9%8A%D8%AF)
- The Stacks Project, Cohomology of Sheaves, Lemma 4.3 on torsors and first cohomology. [Text](https://stacks.math.columbia.edu/download/cohomology.pdf)
- Frank Griffel, Al-Ghazali, discussion of the five necessities. [Stanford Encyclopedia of Philosophy](https://plato.stanford.edu/archives/spr2026/entries/al-ghazali/)
- Ibn Taymiyya, Muqaddima fī uṣūl al-tafsīr, on methods of interpretation. [Arabic text](https://www.islamweb.net/amp/ar/library/content/22/1405/%D9%81%D8%B5%D9%84-%D8%A3%D8%AD%D8%B3%D9%86-%D8%B7%D8%B1%D9%82-%D8%A7%D9%84%D8%AA%D9%81%D8%B3%D9%8A%D8%B1)
- Ibn Ḥajar al-ʿAsqalānī, Nuzhat al-naẓar, on hadith grades and when a corroborating route can strengthen a report. [Arabic text](https://ar.wikisource.org/wiki/%D9%86%D8%B2%D9%87%D8%A9_%D8%A7%D9%84%D9%86%D8%B8%D8%B1)
- John McCarthy, [Notes on Formalizing Context](https://www.ijcai.org/proceedings/1993/78).
- Al-Zarkashī, Al-Burhān fī ʿulūm al-Qurʾān, on particular occasions and general wording. [Arabic text](https://islamweb.org/ar/library/content/67/7/%D9%81%D8%B5%D9%84-%D9%81%D9%8A-%D8%AE%D8%B5%D9%88%D8%B5-%D8%A7%D9%84%D8%B3%D8%A8%D8%A8-%D9%88%D8%B9%D9%85%D9%88%D9%85-%D8%A7%D9%84%D8%B5%D9%8A%D8%BA%D8%A9)
- Ibn al-Qayyim, Iʿlām al-muwaqqiʿīn, on changing fatwā. [Arabic text](https://ketabonline.com/ar/books/2353/read?index=2522812&page=1706&part=4)
- Al-Zamakhsharī, Al-Kashshāf, on *iltifāt* in al-Fātiḥa and al-Baqara. [Arabic text](https://www.islamicbook.ws/qbook/alkshaf-.pdf#page=40)
- Ḍawābiṭ al-ʿamal bi-fiqh al-muwāzanāt, a study of the principles governing the weighing of benefits and harms. [Arabic text](https://bwu.edu.ly/wp-content/uploads/%D8%A7%D9%84%D8%B9%D8%AF%D8%AF-%D8%A7%D9%84%D8%B3%D8%A7%D8%AF%D8%B3.pdf#page=33)
- Ibn Qudāma, al-Mughnī, Book of Sales, on a defect that may have arisen before or after the purchase, and on the buyer’s choice. [Arabic text](https://ar.wikisource.org/wiki/%D8%A7%D9%84%D9%85%D8%BA%D9%86%D9%8A_-_%D9%83%D8%AA%D8%A7%D8%A8_%D8%A7%D9%84%D8%A8%D9%8A%D9%88%D8%B9_2)
- Ibn Qudāma, al-Mughnī, on established ablution followed by uncertainty about what nullifies it. [Arabic text](https://www.islamicbook.ws/asol/hanbali/almgni-.pdf#page=123)
- [Halaqa’s Lean model](https://github.com/larsbx/halaqa.io/blob/421bb13bba39d7f6f01b6b66d4fdf7dd7a1b3141/formal/ObjectiveIntake.lean). See `Guard.rename_comp`, `Guard.resolve_rename`, `Guard.satisfaction_rename`, `point_claims_glue_iff`, and `point_glue_unique_on_coverage`. The last result gives uniqueness on the covered cases. Evidence-bearing receipts remain a separate proof obligation.

## Keep reading

[English source](https://halaqa.io/mathematics-and-fiqh.html) · [Web Profile 0.1 draft](https://halaqa.io/halaqa.json)
