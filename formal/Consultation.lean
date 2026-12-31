import ContextAlgebra

/-!
# Following, weighing and consulting

PROPOSED, non-normative. How a circle decides without deriving anything new.
An established rule that plainly applies is followed, with no consultation.
Otherwise the circle takes its steps in the order its standards give: use a
reconciliation on record, use a later position on record, or weigh the options
by their cited proofs. Members may object or prefer, citing grounds. What none
of this settles is referred outside the circle.

This fixes structure only. Which rules are established, which options are on
record, what reconciles them or came later, the order of the steps, the tier of each proof, which
advantage weighs at which tier, what an act requires and whose responses are
admitted are inputs, never results.

The default order follows `Usul.Taarud`, and the weighing `Usul.Tarjih`, in the
uṣūl repository at `02f6d1c`. Other schools order the steps differently, so the
order is an input. A proof of a higher tier outweighs a lower one, and a
cited advantage decides only within one tier it can weigh, and only if none is
cited back. That repository stays canonical for the tiers and the advantages.
One difference is deliberate. Where nothing prevails, `Usul.Tarjih` suspends
the ruling; here the agent may take any of the acts left equal.
-/

namespace Halaqa.Consultation

open Halaqa.ContextAlgebra

/-- An established rule: when its conditions are shown and its impediments are
ruled out, or presumed absent on a cited maxim, take `option`. -/
structure Rule (O R : Type) where
  option : O
  conditions : List R
  impediments : List (R × Option Default)
  source : Nat

/-- What a member says of one option. -/
inductive Stance (O R : Type)
  | concur
  /-- It is acceptable, and `better` outweighs it by this advantage. -/
  | prefer (better : O) (advantage : Nat)
  /-- This requirement of it does not hold. -/
  | object (requirement : R)
  deriving DecidableEq, Repr

structure Response (M O R : Type) where
  member : M
  about : O
  stance : Stance O R
  maxim : Nat
  grounds : List Nat
  deriving DecidableEq, Repr

/-- A proof cited for an option. A higher tier is stronger. -/
structure Proof (O : Type) where
  option : O
  tier : Nat
  source : Nat

/-- How a conflict was already settled, before any weighing: the positions were
reconciled (*jamʿ*), or one is known to be later (*naskh*). -/
inductive How | reconciled | later
  deriving DecidableEq, Repr

/-- A settlement on record: the option it leaves, and where that is stated. -/
structure Settlement (O : Type) where
  option : O
  source : Nat

/-- One step of resolving a conflict. -/
inductive Step | settled (how : How) | weighed
  deriving DecidableEq, Repr

/-- The default order: reconcile, then ask which is later, then weigh. -/
def taarud : List Step := [.settled .reconciled, .settled .later, .weighed]

/-- What the circle is deciding, and what it already has on record. -/
structure Inquiry (M O R : Type) where
  rules : List (Rule O R)
  options : List O
  requires : O → List R
  inScope : R → Bool
  proofs : List (Proof O)
  /-- Whether an advantage can weigh two proofs of this tier. -/
  weighs : Nat → Nat → Bool
  settled : How → Option (Settlement O)
  order : List Step
  admits : Response M O R → Bool

/-- Follow one established rule, take what a settlement leaves, choose among
equals, or refer it. -/
inductive Course (O : Type)
  | follow (option : O)
  | settle (how : How) (option : O)
  | choose (among : List O)
  | refer
  deriving DecidableEq, Repr

variable {M O R : Type} [DecidableEq O] [DecidableEq R]

/-- A response other than plain concurrence counts only with grounds. -/
def counts (q : Inquiry M O R) (r : Response M O R) : Bool :=
  q.admits r && (r.stance == .concur || !r.grounds.isEmpty)

/-- The evidence an objection brings: a report against one requirement. -/
def objection (r : Response M O R) : Option (Report R) :=
  match r.stance with
  | .object x => some ⟨x, false⟩
  | _ => none

/-- The evidence on hand, joined with every objection that counts. -/
def pooled (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) :
    List (Report R) :=
  base ++ (rs.filter (counts q)).filterMap objection

/-- The act may be done, by the protocol's one decision rule. -/
def permitted (q : Inquiry M O R) (reports : List (Report R)) (o : O) : Bool :=
  answer (q.requires o) q.inScope reports == .permit

def Rule.applies (u : Rule O R) (inScope : R → Bool) (reports : List (Report R)) : Bool :=
  let wires := fun r => (⟨inScope r, support reports r⟩ : Wires)
  gate (u.conditions.map wires) (u.impediments.map fun m => (wires m.1).presume m.2) == .permit

/-- The established rules that apply here and whose act may be done. -/
def live (q : Inquiry M O R) (base : List (Report R)) : List (Rule O R) :=
  q.rules.filter fun u => u.applies q.inScope base && permitted q base u.option

/-- The highest tier any proof cited for `o` reaches; `none` if none is cited. -/
def top (q : Inquiry M O R) (o : O) : Option Nat :=
  ((q.proofs.filter fun p => p.option == o).map (·.tier)).max?

/-- Some response that counts prefers `a` to `b`, by an advantage that weighs
proofs of tier `n`. -/
def favours (q : Inquiry M O R) (rs : List (Response M O R)) (n : Nat) (a b : O) : Bool :=
  rs.any fun r => counts q r && r.about == b && match r.stance with
    | .prefer c k => c == a && q.weighs k n
    | _ => false

/-- `a` outweighs `b`: by a proof of a higher tier, or within one tier by a
cited advantage with none cited back. Without a proof nothing is outweighed. -/
def outweighs (q : Inquiry M O R) (rs : List (Response M O R)) (a b : O) : Bool :=
  match top q a, top q b with
  | some _, none => true
  | some m, some n => decide (n < m) || (m == n && favours q rs m a b && !favours q rs m b a)
  | none, _ => false

/-- The options that cite a proof and meet every requirement. -/
def candidates (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : List O :=
  q.options.filter fun o => (top q o).isSome && permitted q (pooled q base rs) o

/-- The acceptable options that no other acceptable option outweighs. -/
def unbeaten (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : List O :=
  (candidates q base rs).filter fun o => (candidates q base rs).all fun p => !outweighs q rs p o

def weigh (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : Course O :=
  match unbeaten q base rs with
  | [] => .refer
  | o :: os => .choose (o :: os)

/-- Only one option is left. -/
def sole : List O → Bool
  | [] => false
  | o :: os => os.all (· == o)

/-- What a step settles, if anything. A settlement whose act may not be done
is referred: what it set aside does not return. Weighing settles the matter
when one option is left. -/
def offers (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) :
    Step → Option (Course O)
  | .settled h => (q.settled h).map fun s =>
      if permitted q (pooled q base rs) s.option then .settle h s.option else .refer
  | .weighed => if sole (unbeaten q base rs) then some (weigh q base rs) else none

/-- The first step that settles it. If none does, the equals that are left. -/
def resolved (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : Course O :=
  (q.order.findSome? (offers q base rs)).getD (weigh q base rs)

/-- Follow when the live rules name one act. If there is none, or they
disagree, resolve. -/
def course (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : Course O :=
  match live q base with
  | [] => resolved q base rs
  | u :: us => if us.all fun v => v.option == u.option then .follow u.option else resolved q base rs

/-- What an agent may take under a course. Among equals the choice is its own. -/
def Course.allows : Course O → O → Prop
  | .follow o, p => p = o
  | .settle _ o, p => p = o
  | .choose os, p => p ∈ os
  | .refer, _ => False

/-! ## Following: settled once, applied without asking -/

/-- `resolved` gives what some step offers, or else what weighing leaves. -/
theorem resolved_cases (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) :
    (∃ h s, q.settled h = some s ∧ resolved q base rs =
      if permitted q (pooled q base rs) s.option then .settle h s.option else .refer) ∨
      resolved q base rs = weigh q base rs := by
  unfold resolved
  cases hf : q.order.findSome? (offers q base rs) with
  | none => exact .inr rfl
  | some c =>
    obtain ⟨st, _, hst⟩ := List.exists_of_findSome?_eq_some hf
    cases st with
    | settled h =>
      obtain ⟨s, hs, e⟩ := Option.map_eq_some_iff.mp hst
      exact .inl ⟨h, s, hs, e.symm⟩
    | weighed =>
      simp only [offers] at hst
      split at hst
      · exact .inr (Option.some.inj hst).symm
      · contradiction

theorem resolved_ne_follow {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} : resolved q base rs ≠ .follow o := by
  rcases resolved_cases q base rs with ⟨_, _, _, e⟩ | e <;> rw [e]
  · split <;> simp
  · unfold weigh; split <;> simp

/-- A course is either a followed live rule or what `resolved` gives. -/
theorem course_cases (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) :
    (∃ u ∈ live q base, course q base rs = .follow u.option) ∨
      course q base rs = resolved q base rs := by
  unfold course
  cases hl : live q base with
  | nil => exact .inr rfl
  | cons u us =>
    simp only
    split
    · exact .inl ⟨u, List.mem_cons_self, rfl⟩
    · exact .inr rfl

/-- L1. When a rule is followed, no response could have changed it. -/
theorem follow_needs_no_consultation {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : course q base rs = .follow o)
    (rs' : List (Response M O R)) : course q base rs' = .follow o := by
  unfold course at h ⊢
  cases hl : live q base with
  | nil => simp only [hl] at h; exact absurd h resolved_ne_follow
  | cons u us =>
    simp only [hl] at h ⊢
    split at h
    · rename_i ha; simpa [ha] using h
    · exact absurd h resolved_ne_follow

theorem follow_is_live {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : course q base rs = .follow o) :
    ∃ u ∈ live q base, u.option = o := by
  rcases course_cases q base rs with ⟨u, hu, e⟩ | e
  · exact ⟨u, hu, Course.follow.inj (e.symm.trans h)⟩
  · exact absurd (e.symm.trans h) resolved_ne_follow

theorem settle_is_recorded {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {w : How} {o : O} (h : course q base rs = .settle w o) :
    ∃ s, q.settled w = some s ∧ s.option = o ∧ permitted q (pooled q base rs) o = true := by
  rcases course_cases q base rs with ⟨u, _, e⟩ | e
  · rw [e] at h; contradiction
  · rw [e] at h
    rcases resolved_cases q base rs with ⟨w', s, hs, e'⟩ | e' <;> rw [e'] at h
    · split at h
      · rename_i hp
        obtain ⟨rfl, rfl⟩ := Course.settle.inj h
        exact ⟨s, hs, rfl, hp⟩
      · contradiction
    · unfold weigh at h; split at h <;> contradiction

theorem choose_is_unbeaten {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {os : List O} (h : course q base rs = .choose os) :
    os = unbeaten q base rs := by
  rcases course_cases q base rs with ⟨u, _, e⟩ | e
  · rw [e] at h; contradiction
  · rw [e] at h
    rcases resolved_cases q base rs with ⟨_, _, _, e'⟩ | e' <;> rw [e'] at h
    · split at h <;> contradiction
    · unfold weigh at h
      split at h
      · contradiction
      · rename_i heq; rw [heq]; exact (Course.choose.inj h).symm

/-! ## The order of the steps -/

/-- L14. Whatever order a circle keeps, a step decides once every step before
it has settled nothing, and no later step can change that. -/
theorem first_step_decides {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {before after : List Step} {st : Step} {c : Course O}
    (ho : q.order = before ++ st :: after) (hb : ∀ s ∈ before, offers q base rs s = none)
    (hs : offers q base rs st = some c) : resolved q base rs = c := by
  have : before.findSome? (offers q base rs) = none := List.findSome?_eq_none_iff.mpr hb
  simp [resolved, ho, List.findSome?_append, this, hs]

/-- L15. In the default order, options are weighed only when nothing on record
reconciles them and none is known to be later. -/
theorem weighing_is_last {q : Inquiry M O R} (ho : q.order = taarud) {base : List (Report R)}
    {rs : List (Response M O R)} {os : List O} (h : course q base rs = .choose os) :
    ∀ w, q.settled w = none := by
  have hr : resolved q base rs = .choose os := by
    rcases course_cases q base rs with ⟨u, _, e⟩ | e
    · rw [e] at h; contradiction
    · exact e ▸ h
  have hj : q.settled .reconciled = none := by
    cases hq : q.settled .reconciled with
    | none => rfl
    | some s =>
      rw [first_step_decides (before := []) ho (by simp) (by simp [offers, hq]; rfl)] at hr
      split at hr <;> contradiction
  have hn : q.settled .later = none := by
    cases hq : q.settled .later with
    | none => rfl
    | some s =>
      rw [first_step_decides (before := [.settled .reconciled]) ho (by simp [offers, hj])
        (by simp [offers, hq]; rfl)] at hr
      split at hr <;> contradiction
  intro w; cases w
  · exact hj
  · exact hn

/-- L16. In the default order, a reconciliation on record is used even if one
position is later or has the stronger proof, whatever is preferred. -/
theorem reconciliation_is_first {q : Inquiry M O R} (ho : q.order = taarud)
    {s : Settlement O} (hs : q.settled .reconciled = some s) (base : List (Report R))
    (rs : List (Response M O R)) : resolved q base rs =
      if permitted q (pooled q base rs) s.option then .settle .reconciled s.option else .refer :=
  first_step_decides (before := []) ho (by simp) (by simp [offers, hs])

/-! ## Nothing new is derived -/

/-- L2. Every act allowed was already on record: an established rule's, a
settlement's or an option. The circle never makes one up. -/
theorem never_invents {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : (course q base rs).allows o) :
    (∃ u ∈ q.rules, u.option = o) ∨ (∃ w s, q.settled w = some s ∧ s.option = o) ∨
      o ∈ q.options := by
  cases hc : course q base rs with
  | follow p =>
    rw [hc] at h
    obtain ⟨u, hu, e⟩ := follow_is_live hc
    exact .inl ⟨u, (List.mem_filter.mp hu).1, e.trans h.symm⟩
  | settle w p =>
    rw [hc] at h
    obtain ⟨s, hs, e, _⟩ := settle_is_recorded hc
    exact .inr (.inl ⟨w, s, hs, e.trans h.symm⟩)
  | choose os =>
    rw [hc] at h
    have hm : o ∈ unbeaten q base rs := choose_is_unbeaten hc ▸ h
    exact .inr (.inr (List.mem_filter.mp (List.mem_filter.mp hm).1).1)
  | refer => rw [hc] at h; exact h.elim

/-! ## Consultation narrows, and never authorizes -/

theorem objections_only_oppose {q : Inquiry M O R} {rs : List (Response M O R)} {x : Report R}
    (h : x ∈ (rs.filter (counts q)).filterMap objection) : x.affirms = false := by
  obtain ⟨r, _, hr⟩ := List.mem_filterMap.mp h
  unfold objection at hr
  split at hr
  · exact (Option.some.inj hr) ▸ rfl
  · contradiction

/-- L3. An act permitted after consultation was permitted before it. -/
theorem consultation_never_widens {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : permitted q (pooled q base rs) o = true) :
    permitted q base o = true := by
  simp only [permitted, answer, beq_iff_eq, permit_iff] at h ⊢
  refine ⟨by simpa using h.1, fun s hs => ?_⟩
  obtain ⟨r, hr, rfl⟩ := List.mem_map.mp hs
  have hp := h.2 _ (List.mem_map.mpr ⟨r, hr, rfl⟩)
  have hpro : (⟨r, true⟩ : Report R) ∈ pooled q base rs ↔ (⟨r, true⟩ : Report R) ∈ base := by
    constructor
    · intro hm
      rcases List.mem_append.mp hm with hb | ho
      · exact hb
      · exact absurd (objections_only_oppose ho) (by simp)
    · exact List.mem_append_left _
  have hcon : (⟨r, false⟩ : Report R) ∈ base → (⟨r, false⟩ : Report R) ∈ pooled q base rs :=
    List.mem_append_left _
  by_cases a : (⟨r, true⟩ : Report R) ∈ base <;> by_cases b : (⟨r, false⟩ : Report R) ∈ base <;>
    by_cases c : (⟨r, false⟩ : Report R) ∈ pooled q base rs <;>
    cases hs : q.inScope r <;> simp_all [support, Wires.status]

/-- L4. Whatever the course, an act it allows met every requirement on the
evidence held before anyone was consulted. -/
theorem allowed_is_permitted {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : (course q base rs).allows o) :
    permitted q base o = true := by
  cases hc : course q base rs with
  | follow p =>
    rw [hc] at h
    obtain ⟨u, hu, e⟩ := follow_is_live hc
    have := (List.mem_filter.mp hu).2
    simp only [Bool.and_eq_true] at this
    have hp : o = u.option := Eq.trans h e.symm
    exact hp ▸ this.2
  | settle w p =>
    rw [hc] at h
    obtain ⟨_, _, _, hp⟩ := settle_is_recorded hc
    have e : o = p := h
    exact e ▸ consultation_never_widens hp
  | choose os =>
    rw [hc] at h
    have hm : o ∈ unbeaten q base rs := choose_is_unbeaten hc ▸ h
    have hp := (List.mem_filter.mp (List.mem_filter.mp hm).1).2
    simp only [Bool.and_eq_true] at hp
    exact consultation_never_widens hp.2
  | refer => rw [hc] at h; exact h.elim

/-- L5. Preferring another option is not an objection: it leaves every act as
permitted as it was. -/
theorem preference_never_forbids {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} (h : ∀ r ∈ rs, ∀ x, r.stance ≠ .object x) (o : O) :
    permitted q (pooled q base rs) o = permitted q base o := by
  have : (rs.filter (counts q)).filterMap objection = [] := by
    rw [List.filterMap_eq_nil_iff]
    intro r hr
    have hn := h r (List.mem_filter.mp hr).1
    unfold objection
    split
    · rename_i x hx; exact absurd hx (hn x)
    · rfl
  simp [pooled, this]

/-- L6. Whoever departs must cite: without grounds, only concurrence counts. -/
theorem uncited_departure_is_inert (q : Inquiry M O R) (r : Response M O R)
    (hs : r.stance ≠ .concur) (hg : r.grounds = []) : counts q r = false := by
  simp [counts, hs, hg]

/-! ## Convergence: the same responses give the same course -/

/-- L7. Members holding the same responses reach the same course, whatever
order the responses came in and however often. -/
theorem same_responses_same_course (q : Inquiry M O R) (base : List (Report R))
    {rs rs' : List (Response M O R)} (h : ∀ r, r ∈ rs ↔ r ∈ rs') :
    course q base rs = course q base rs' := by
  have hp : ∀ x, x ∈ pooled q base rs ↔ x ∈ pooled q base rs' := fun x => by
    simp only [pooled, List.mem_append, List.mem_filterMap, List.mem_filter, h]
  have hpm : permitted q (pooled q base rs) = permitted q (pooled q base rs') := by
    funext o; simp only [permitted, same_reports_same_answer (q.requires o) q.inScope hp]
  have hf : favours q rs = favours q rs' := by
    funext n a b
    rw [Bool.eq_iff_iff]
    simp only [favours, List.any_eq_true, h]
  have hu : unbeaten q base rs = unbeaten q base rs' := by
    simp only [unbeaten, candidates, outweighs, hpm, hf]
  have ho : offers q base rs = offers q base rs' := by
    funext st; cases st <;> simp only [offers, weigh, hu, hpm]
  simp only [course, resolved, weigh, hu, ho]

theorem outweighs_asymm {q : Inquiry M O R} {rs : List (Response M O R)} {a b : O}
    (h : outweighs q rs a b = true) : outweighs q rs b a = false := by
  unfold outweighs at *
  cases ha : top q a <;> cases hb : top q b <;> simp_all
  rename_i m n
  rcases h with h | ⟨⟨rfl, h1⟩, h2⟩
  · exact ⟨Nat.le_of_lt h, fun e => absurd h (e ▸ Nat.lt_irrefl _)⟩
  · simp_all

/-- L17. A proof of a higher tier decides, whatever is preferred. -/
theorem higher_tier_decides {q : Inquiry M O R} {a b : O} {m n : Nat} (ha : top q a = some m)
    (hb : top q b = some n) (h : n < m) (rs : List (Response M O R)) :
    outweighs q rs a b = true ∧ outweighs q rs b a = false := by
  have : outweighs q rs a b = true := by simp [outweighs, ha, hb, h]
  exact ⟨this, outweighs_asymm this⟩

/-- L18. An advantage that cannot weigh proofs of this tier decides nothing. -/
theorem unfit_advantage_is_inert {q : Inquiry M O R} {rs : List (Response M O R)} {n : Nat} {a b : O}
    (h : ∀ r ∈ rs, ∀ c k, r.stance = .prefer c k → q.weighs k n = false) :
    favours q rs n a b = false := by
  simp only [favours, List.any_eq_false]
  intro r hr
  cases hs : r.stance with
  | prefer c k => simp [h r hr c k hs]
  | _ => simp

/-- L8. Whatever may be chosen cites a proof, and no acceptable option cites a
stronger one. The latitude left is only within one tier. -/
theorem choice_is_among_strongest {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {os : List O} (h : course q base rs = .choose os) {o : O}
    (ho : o ∈ os) : ∃ m, top q o = some m ∧
      ∀ p ∈ candidates q base rs, ∀ n, top q p = some n → n ≤ m := by
  have hm : o ∈ unbeaten q base rs := choose_is_unbeaten h ▸ ho
  have hc := (List.mem_filter.mp (List.mem_filter.mp hm).1).2
  simp only [Bool.and_eq_true] at hc
  obtain ⟨m, hm'⟩ := Option.isSome_iff_exists.mp hc.1
  refine ⟨m, hm', fun p hp n hn => ?_⟩
  have := List.all_eq_true.mp (List.mem_filter.mp hm).2 p hp
  simp only [outweighs, hn, hm', Bool.not_eq_true', Bool.or_eq_false_iff,
    decide_eq_false_iff_not] at this
  omega

/-- L19. If one acceptable option outweighs every other, it is all that is
left. So with nothing settled on record, wherever weighing prevails the circle
gives that same answer, in any order of steps. -/
theorem what_prevails_is_chosen {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (hs : ∀ w, q.settled w = none)
    (ho : o ∈ candidates q base rs)
    (hw : ∀ p ∈ candidates q base rs, p ≠ o → outweighs q rs o p = true) :
    o ∈ unbeaten q base rs ∧ (∀ p ∈ unbeaten q base rs, p = o) ∧
      resolved q base rs = .choose (unbeaten q base rs) := by
  have hmem : o ∈ unbeaten q base rs := by
    refine List.mem_filter.mpr ⟨ho, List.all_eq_true.mpr fun p hp => ?_⟩
    by_cases e : p = o
    · subst e
      cases hx : outweighs q rs p p with
      | false => rfl
      | true => exact absurd (outweighs_asymm hx) (by simp [hx])
    · simp [outweighs_asymm (hw p hp e)]
  refine ⟨hmem, fun p hp => ?_, ?_⟩
  · by_cases e : p = o
    · exact e
    · have hp' := List.mem_filter.mp hp
      have := List.all_eq_true.mp hp'.2 o ho
      simp [hw p hp'.1 e] at this
  · have hw' : weigh q base rs = .choose (unbeaten q base rs) := by
      unfold weigh
      cases hu : unbeaten q base rs with
      | nil => rw [hu] at hmem; exact absurd hmem (by simp)
      | cons _ _ => rfl
    rcases resolved_cases q base rs with ⟨w, s, h, _⟩ | e
    · rw [hs w] at h; contradiction
    · exact e.trans hw'

/-! ## The record: dissent stays, and silence is not assent -/

def dissent (rs : List (Response M O R)) : List (Response M O R) :=
  rs.filter fun r => r.stance != .concur

/-- L9. Merging records never loses a disagreement. -/
theorem dissent_is_kept (rs rs' : List (Response M O R)) (r : Response M O R)
    (h : r ∈ dissent rs) : r ∈ dissent (rs ++ rs') ∧ r ∈ dissent (rs' ++ rs) := by
  simp only [dissent, List.filter_append, List.mem_append]
  exact ⟨.inl h, .inr h⟩

/-- A member stands behind `o` who concurs, or finds it acceptable and prefers another. -/
def standsBehind (q : Inquiry M O R) (o : O) (r : Response M O R) : Bool :=
  counts q r && r.about == o && match r.stance with
    | .object _ => false
    | _ => true

variable {G : Type} [DecidableEq G]

/-- The independent origins asked that have someone standing behind `o`. An
origin asked more than once is still one origin. -/
def backers (q : Inquiry M O R) (origin : M → G) (asked : List G) (o : O)
    (rs : List (Response M O R)) : List G :=
  asked.eraseDups.filter fun g =>
    rs.any fun r => decide (origin r.member = g) && standsBehind q o r

def concurrence (q : Inquiry M O R) (origin : M → G) (asked : List G) (o : O)
    (rs : List (Response M O R)) : Nat :=
  (backers q origin asked o rs).length

/-- L10. Silence is never counted as assent. -/
theorem silence_is_not_assent (q : Inquiry M O R) (origin : M → G) (asked : List G) (o : O) :
    concurrence q origin asked o [] = 0 := by
  simp [concurrence, backers]

/-- L11. A second voice of one origin adds nothing. -/
theorem same_origin_counts_once (q : Inquiry M O R) (origin : M → G) (asked : List G) (o : O)
    {r r' : Response M O R} {rs : List (Response M O R)} (hr : r ∈ rs)
    (hb : standsBehind q o r = true) (hg : origin r'.member = origin r.member) :
    concurrence q origin asked o (r' :: rs) = concurrence q origin asked o rs := by
  unfold concurrence backers
  congr 1
  apply List.filter_congr
  intro g _
  rw [Bool.eq_iff_iff]
  simp only [List.any_cons, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq,
    List.any_eq_true]
  constructor
  · rintro (⟨h, _⟩ | h)
    · exact ⟨r, hr, hg.symm.trans h, hb⟩
    · exact h
  · exact .inr

theorem eraseDups_nodup : ∀ (n : Nat) (gs : List G), gs.length ≤ n → gs.eraseDups.Nodup
  | _, [], _ => by simp
  | n + 1, g :: gs, h => by
    rw [List.eraseDups_cons, List.nodup_cons]
    have shorter : (gs.filter fun b => !b == g).length ≤ n :=
      Nat.le_trans (List.length_filter_le _ _) (by simpa using h)
    exact ⟨by simp [List.mem_eraseDups], eraseDups_nodup n _ shorter⟩

/-- L11, for asking. Concurrence counts distinct origins, however often each was asked. -/
theorem backers_are_distinct (q : Inquiry M O R) (origin : M → G) (asked : List G) (o : O)
    (rs : List (Response M O R)) : (backers q origin asked o rs).Nodup :=
  (eraseDups_nodup _ asked (Nat.le_refl _)).filter _

/-- The circle stands behind doing `o`. Following needs no one's concurrence. -/
def Accepted (q : Inquiry M O R) (base : List (Report R)) (origin : M → G) (asked : List G)
    (needed : Nat) (rs : List (Response M O R)) (o : O) : Prop :=
  (course q base rs).allows o ∧
    (course q base rs = .follow o ∨ needed ≤ concurrence q origin asked o rs)

/-- L12. No number of voices makes an act acceptable that did not meet its
requirements. -/
theorem concurrence_is_not_authority {q : Inquiry M O R} {base : List (Report R)}
    {origin : M → G} {asked : List G} {needed : Nat} {rs : List (Response M O R)} {o : O}
    (h : permitted q base o = false) : ¬ Accepted q base origin asked needed rs o :=
  fun ha => by simp [allowed_is_permitted ha.1] at h

/-! ## Expectation: how doubt in the premises bounds doubt in the answer -/

omit [DecidableEq R] in
/-- L13. Over any finite list of equally weighted cases, a conclusion that needs
every premise fails in no more cases than its premises do, added up. The
premises need not be independent. -/
theorem expectation_bound {W : Type} (cases : List W) (req : List R) (holds : R → W → Bool) :
    (cases.filter fun w => !req.all fun r => holds r w).length ≤
      (req.map fun r => (cases.filter fun w => !holds r w).length).sum := by
  induction req with
  | nil => simp
  | cons r rs ih =>
    have split : ∀ ws : List W, (ws.filter fun w => !(r :: rs).all fun s => holds s w).length ≤
        (ws.filter fun w => !holds r w).length +
          (ws.filter fun w => !rs.all fun s => holds s w).length := by
      intro ws
      induction ws with
      | nil => simp
      | cons w ws iw =>
        simp only [List.all_cons] at iw ⊢
        cases h1 : holds r w <;> cases h2 : (rs.all fun s => holds s w) <;>
          simp [h1, h2] at iw ⊢ <;> omega
    have := split cases
    simp only [List.map_cons, List.sum_cons]
    omega

end Halaqa.Consultation
