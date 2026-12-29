Research draft for specialist review

# Objective intake

Turn documented instructions into reviewable objectives, concerns, and rules scoped to a specific actor, action, and context.

The output is a candidate. The circle’s competent authority adopts rules separately.

[Download the draft standard, version 0.1](https://halaqa.io/standards/objective-intake-0.1.md) · [SHA-256 digest](https://halaqa.io/standards/objective-intake-0.1.sha256)

## From clause to candidate

Give each source clause an address and a proposed mapping. An objective records the intended outcome and a criterion. A concern records who is affected, what can go wrong, and which objectives are at risk. A rule links those concerns to conditions and impediments in a named scope. Every mapping retains its source reference. Unresolved clauses stay in a review queue.

In a reminder policy, learner follow-through is an objective. Missing support is a concern that informs the choice among authorized actions. Contact after consent is withdrawn is a guard. The rule gives that guard operational force by requiring current consent at delivery.

## Which theory answers which question?

Halaqa’s context theory ties these questions together. The intake standard gives each one its own record, operation, or proof obligation.

[See how these theories compare with practices in fiqh and uṣūl al-fiqh.](https://halaqa.io/mathematics-and-fiqh.html)

[See how context and duties change across agent interactions.](https://halaqa.io/protocol-verification.html)

[Compare three models of dependent contexts and substitution.](https://halaqa.io/objective-intake.html#cwfs)

Theories and their roles in Halaqa

| Theory | Question | Role in Halaqa |
| --- | --- | --- |
| Taxonomy | What kinds can we name, and how are they related? | Act kinds, verdict vocabulary, and concern roles. |
| Classification | Which descriptions apply to this occurrence? | A proposed label or an evidence-supported classification under a profile. |
| Type theory | Which records and judgments are well formed? | Lean gives authorization, normative rulings, and validity distinct proposal types. |
| Deontic logic | What follows about obligation, permission, or prohibition? | Rules supply normative constraints and an explicit authorization gate for the scoped act. |
| Context theory | What does a result depend on, and what survives a change? | The inquiry binds scope and evidence. The factorization test checks whether a summary retains enough detail. |
| Category theory | Which maps compose, and what do they preserve? | Typed substitutions compose. Reindexing a guard and pulling back its inputs give the same result. |
| Sheaf theory | Can local views agree and combine over a cover? | Aligned point verdicts can combine when they agree on shared situations. Gluing evidence-bearing receipts remains open. |
| Institution theory | Does satisfaction survive a translation of vocabulary? | Lean checks this for Boolean guard renaming. A profile migration needs its own interpretation and admission proofs. |

## Contextual categories, C-systems, and categories with families

A category with families (CwF) models how dependent types and terms change under substitution. For Halaqa’s intake draft, it gives a way to ask which evidence belongs to a case and how an evidence slot can be added to that case. This research draft presents a candidate model for comparison.

Three presentations of dependent contexts

| Feature | Cartmell’s contextual categories | Voevodsky’s C-systems | Dybjer’s CwFs |
| --- | --- | --- | --- |
| Contexts | The empty context has length zero. Each nonempty context has a unique parent ft one level up. | The same length grading and parent operation. | A category of contexts and substitutions with a chosen terminal context. A length grading is optional. |
| Types and terms | A type over Γ is a one-step extension of Γ. A term is a section of its projection. | The same interpretation, with a section operation s_f making the factorization of a map into an extension explicit. | Types and their term families are given separately. Comprehension recovers terms as sections. |
| Substitution | Chosen pullbacks reindex extensions. Identity and composition are strict on those choices. | The reindexed object f^*X and canonical map q(f, X) are specified explicitly. | A presheaf into the category of families of sets reindexes types and terms. Its action obeys the identity and composition laws. |

### The CwF laws

Write ◇ for the terminal context. A context Γ has types `Ty(Γ)`, and each type A has terms `Tm(Γ, A)`. A substitution `γ : Δ → Γ` sends A to `A[γ]` and t to `t[γ]` of type `A[γ]` over Δ. The type equations are `A[id] = A` and `A[γ ∘ δ] = A[γ][δ]`. The term equations compare terms over the same type using these equalities.

Comprehension chooses an extension `Γ.A`, a projection `p : Γ.A → Γ`, and a generic term q of type `A[p]` over `Γ.A`. Given γ and a term t of `A[γ]` over Δ, there is a unique `⟨γ, t⟩ : Δ → Γ.A` with `p ∘ ⟨γ, t⟩ = γ` and `q[⟨γ, t⟩] = t`. Taking γ to be the identity recovers the section corresponding to a term over Γ.

Cartmell’s contextual categories and Voevodsky’s C-systems describe the same structure in equivalent presentations. A contextual category gives a CwF by using its extensions and sections as types and terms. The reverse construction uses *contextuality*, so each context is uniquely a finite chain of extensions from ◇. *Democracy* asks for an isomorphism from each context to a single closed-type extension of ◇. The isomorphism supplies no unique parent or length grading. Unit and dependent pair types suffice to package a contextual telescope this way.

In Lean, a CwF presentation puts the primary substitution laws on types and terms, so those laws can be stated without first rewriting the objects of the base category. Dependent term equalities can still require transport along type equalities. The presentation follows an explicit substitution calculus, and the base category can also describe semantic contexts with no chosen order of construction.

[Cartmell](https://doi.org/10.1016/0168-0072%2886%2990053-9) · [Voevodsky, Proposition 2.3](https://doi.org/10.1090/conm/658/13124) · [Dybjer](https://doi.org/10.1007/3-540-61780-9_66) · [Castellan, Clairambault, and Dybjer, §2.2](https://doi.org/10.1007/978-3-030-66545-6_5)

### What this would model in Halaqa

Take a set Γ of case records at a fixed profile and revision. A type assigns a set of possible evidence records to each case. A term picks an evidence record for each case. Reindexing along a case map γ evaluates those choices at the cases selected by γ. The extended context consists of pairs of a case and a record of the specified type. The projection returns the case, the generic term returns the record, and pairing forms exactly that pair.

In School Ops, the type could index a recorded consent observation by learner, circle, and epoch. Reindexing can carry that observation into a view of the recorded case. Delivery still requires current admission, so a later withdrawal can block it. In the sale fixture, a type for evidence that a fault was present at sale records which sale the evidence concerns. An unknown observation leaves that evidence slot unfilled and the case open for review.

The research CwF specifies laws for substitution and comprehension, with checked results for dependent products and sums. The intake model proves guard renaming and stale-view refusal. Connecting the two models remains open, along with gluing evidence over a cover and preserving satisfaction across vocabularies. [Objective intake in Lean](https://github.com/larsbx/halaqa.io/blob/main/formal/ObjectiveIntake.lean) · [Ḥanbalī uṣūl comparison](https://halaqa.io/mathematics-and-fiqh.html#hanbali-cwf) · [Discharge proofs and countermodel](https://halaqa.io/mathematics-and-fiqh.html#discharge-evidence)

## Which guarantees travel with a rule?

A taxonomy ordered by specialization has the same order data as a category with one arrow for each comparable pair, directed from the narrower kind to the broader kind. The occurrence-to-kind judgment adds something new. Likewise, a presheaf of typed descriptions and its category of elements encode the same substitution data in different forms.

Other boundaries have their own tests. Substitution preserves a guard’s evaluation when its inputs are transported with it. Fresh admission checks whether the evidence view is current at the destination. Exact reuse tests whether equal summaries always give equal answers. Gluing tests overlap agreement. Satisfaction tests whether a translated sentence holds in the target model exactly when the original holds in its reduct.

At one scope and guard, the processor intersects the proposals’ answer sets across the whole group. Three proposals can agree in pairs and still have an empty common intersection. The review item keeps every contributing source. This check applies to identical guards. Overlap between different guards depends on the profile’s semantics.

[Lean model and theorems](https://github.com/larsbx/halaqa.io/blob/main/formal/ObjectiveIntake.lean) · [Sheaves](https://stacks.math.columbia.edu/tag/00VM) · [Institutions](https://www.lfcs.inf.ed.ac.uk/reports/90/ECS-LFCS-90-106/)

## What the two fixtures check

### School Ops

Two reminders can have identical consent histories at scheduling and different decisions at delivery. A later withdrawal denies the synthetic delivery rule. An old evidence view is refused. Missing and contested evidence have different results.

### A disputed sale

A buyer reports a fault. The fixture records separately whether it was found on the first day, whether the seller disputes it, and whether it was present at sale. It leaves two cases for review when the last observation is missing. Differing verdicts on the same situation yield a gluing obstruction. These are synthetic tests of the intake model.

The Lean proofs cover the stated model. The reference processor checks annotated JSON. Source interpretation, adoption, and live authorization remain with the circle and its host.

## Keep reading

[English source](https://halaqa.io/objective-intake.html) · [Web Profile 0.1 draft](https://halaqa.io/halaqa.json)
