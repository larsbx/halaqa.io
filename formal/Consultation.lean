import ContextAlgebra

/-!
# Following, weighing and consulting

PROPOSED, non-normative. How a circle decides without deriving anything new.
An established rule that plainly applies is followed, with no consultation.
Otherwise the circle weighs options already on record, and members may object
or prefer, citing grounds. What neither settles is referred outside the circle.

This fixes structure only. Which rules are established, which options are on
record, how strong each one's proof is, what an act requires and whose
responses are admitted are inputs, never results.

The weighing follows `Usul.Tarjih` in the uṣūl repository at `02f6d1c`: a
stronger proof outweighs a weaker one, and a cited advantage decides only
between equals and only if nothing is cited back. That repository stays
canonical for the tiers of proof and the advantages themselves.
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
  /-- It is acceptable, and `better` outweighs it. -/
  | prefer (better : O)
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

/-- What the circle is deciding, and what it already has on record. -/
structure Inquiry (M O R : Type) where
  rules : List (Rule O R)
  options : List O
  requires : O → List R
  inScope : R → Bool
  strength : O → Nat
  admits : Response M O R → Bool

/-- Follow one established rule, choose among equals, or refer it. -/
inductive Course (O : Type)
  | follow (option : O)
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

/-- Some response that counts prefers `a` to `b`. -/
def favours (q : Inquiry M O R) (rs : List (Response M O R)) (a b : O) : Bool :=
  rs.any fun r => counts q r && r.about == b && r.stance == .prefer a

/-- `a` outweighs `b`: by a stronger proof, or between equals by a cited
preference with none cited back. -/
def outweighs (q : Inquiry M O R) (rs : List (Response M O R)) (a b : O) : Bool :=
  decide (q.strength b < q.strength a) ||
    (q.strength a == q.strength b && favours q rs a b && !favours q rs b a)

def candidates (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : List O :=
  q.options.filter (permitted q (pooled q base rs))

/-- The acceptable options that no other acceptable option outweighs. -/
def unbeaten (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : List O :=
  (candidates q base rs).filter fun o => (candidates q base rs).all fun p => !outweighs q rs p o

def weigh (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : Course O :=
  match unbeaten q base rs with
  | [] => .refer
  | o :: os => .choose (o :: os)

/-- Follow when the live rules name one act. If there is none, or they
disagree, weigh. -/
def course (q : Inquiry M O R) (base : List (Report R)) (rs : List (Response M O R)) : Course O :=
  match live q base with
  | [] => weigh q base rs
  | u :: us => if us.all fun v => v.option == u.option then .follow u.option else weigh q base rs

/-- What an agent may take under a course. Among equals the choice is its own. -/
def Course.allows : Course O → O → Prop
  | .follow o, p => p = o
  | .choose os, p => p ∈ os
  | .refer, _ => False

/-! ## Following: settled once, applied without asking -/

/-- L1. When a rule is followed, no response could have changed it. -/
theorem follow_needs_no_consultation {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : course q base rs = .follow o)
    (rs' : List (Response M O R)) : course q base rs' = .follow o := by
  unfold course at h ⊢
  cases hl : live q base with
  | nil => simp only [hl, weigh] at h; split at h <;> contradiction
  | cons u us =>
    simp only [hl] at h ⊢
    split at h
    · rename_i ha; simpa [ha] using h
    · simp only [weigh] at h; split at h <;> contradiction

theorem follow_is_live {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : course q base rs = .follow o) :
    ∃ u ∈ live q base, u.option = o := by
  unfold course at h
  cases hl : live q base with
  | nil => simp only [hl, weigh] at h; split at h <;> contradiction
  | cons u us =>
    simp only [hl] at h
    split at h
    · exact ⟨u, List.mem_cons_self, by simpa using h⟩
    · simp only [weigh] at h; split at h <;> contradiction

theorem choose_is_unbeaten {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {os : List O} (h : course q base rs = .choose os) :
    os = unbeaten q base rs := by
  have hw : weigh q base rs = .choose os := by
    unfold course at h
    cases hl : live q base with
    | nil => simpa only [hl] using h
    | cons u us =>
      simp only [hl] at h
      split at h
      · contradiction
      · exact h
  unfold weigh at hw
  split at hw
  · contradiction
  · rename_i heq; rw [heq]; exact (Course.choose.inj hw).symm

/-! ## Nothing new is derived -/

/-- L2. Every act allowed was already on record, as an established rule's or as
an option. The circle never makes one up. -/
theorem never_invents {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {o : O} (h : (course q base rs).allows o) :
    (∃ u ∈ q.rules, u.option = o) ∨ o ∈ q.options := by
  cases hc : course q base rs with
  | follow p =>
    rw [hc] at h
    obtain ⟨u, hu, e⟩ := follow_is_live hc
    exact .inl ⟨u, (List.mem_filter.mp hu).1, e.trans h.symm⟩
  | choose os =>
    rw [hc] at h
    have hm : o ∈ unbeaten q base rs := choose_is_unbeaten hc ▸ h
    exact .inr (List.mem_filter.mp (List.mem_filter.mp hm).1).1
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
  | choose os =>
    rw [hc] at h
    have hm : o ∈ unbeaten q base rs := choose_is_unbeaten hc ▸ h
    exact consultation_never_widens (List.mem_filter.mp (List.mem_filter.mp hm).1).2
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
    funext a b
    rw [Bool.eq_iff_iff]
    simp only [favours, List.any_eq_true, h]
  have hu : unbeaten q base rs = unbeaten q base rs' := by
    simp only [unbeaten, candidates, outweighs, hpm, hf]
  simp only [course, weigh, hu]

theorem outweighs_asymm {q : Inquiry M O R} {rs : List (Response M O R)} {a b : O}
    (h : outweighs q rs a b = true) : outweighs q rs b a = false := by
  simp only [outweighs, Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq,
    Bool.not_eq_true'] at h
  rcases h with h | ⟨⟨he, h1⟩, h2⟩
  · have h1 : ¬ q.strength a < q.strength b := by omega
    have h2 : q.strength b ≠ q.strength a := by omega
    simp [outweighs, h1, h2]
  · simp [outweighs, he, h1, h2]

/-- L8. Whatever may be chosen has the strongest proof among the acceptable
options. The latitude left is only between equals. -/
theorem choice_is_among_strongest {q : Inquiry M O R} {base : List (Report R)}
    {rs : List (Response M O R)} {os : List O} (h : course q base rs = .choose os) {o p : O}
    (ho : o ∈ os) (hp : p ∈ candidates q base rs) : q.strength p ≤ q.strength o := by
  have hm : o ∈ unbeaten q base rs := choose_is_unbeaten h ▸ ho
  have := List.all_eq_true.mp (List.mem_filter.mp hm).2 p hp
  simp only [outweighs, Bool.not_eq_true', Bool.or_eq_false_iff, decide_eq_false_iff_not] at this
  omega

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
