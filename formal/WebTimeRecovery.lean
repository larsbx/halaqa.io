import WebTimeReader

/-! W6 local persistence. The adapter provides decoded, signature-checked
copies from one stream. Tags identify exact bodies. Denials and observed
tags are local sets. The optional witness comes from independent storage. -/
namespace Halaqa.WebTime.Recovery
open WebSync (ReportId)
open Reader

structure Floor where
  stream : Nat
  anchor : Nat
  clock : Nat
  height : Nat
  tag : Nat
  seen : List Nat
  denied : List Nat

def genesis (f : Floor) : State :=
  ⟨⟨f.stream, 0, f.anchor, 0, 0⟩, fun _ => .unseen⟩

-- For historical reconstruction only. Current competence is checked afresh.
def historical : Policy := ⟨fun _ => true, fun _ => true⟩

def key (x : Link) := x.tip.tag

def unique (xs : List Link) : Prop :=
  ∀ a ∈ xs, ∀ b ∈ xs, key a = key b → a = b

instance (xs : List Link) : Decidable (unique xs) := by unfold unique; infer_instance

/-- Walk only the committed branch. A competing tag at the same height
must neither replace the stored branch nor make it impossible to audit. -/
def walk (xs : List Link) (anchor : Nat) : Nat → Nat → Option (List Link)
  | 0, tag => if tag = anchor then some [] else none
  | n+1, tag => do
    let x ← xs.find? (fun x => decide (key x = tag ∧ x.tip.height = n+1))
    let ys ← walk xs anchor n x.parent
    return ys ++ [x]

inductive Branch (xs : List Link) (anchor : Nat) : Nat → Nat → List Link → Prop
  | root : Branch xs anchor 0 anchor []
  | next {n ys x} : x ∈ xs → x.tip.height = n+1 → Branch xs anchor n x.parent ys →
      Branch xs anchor (n+1) (key x) (ys ++ [x])

theorem walk_iff (xs : List Link) (u : unique xs) (a n t : Nat) (ys : List Link) :
    walk xs a n t = some ys ↔ Branch xs a n t ys := by
  constructor
  · induction n generalizing t ys with
    | zero =>
      simp [walk]
      rintro rfl rfl
      exact .root
    | succ n ih =>
      cases h : xs.find? (fun x => decide (key x = t ∧ x.tip.height = n+1)) with
      | none => simp only [Bool.decide_and] at h; simp [walk, h]
      | some x =>
        have hit := List.find?_some h
        obtain ⟨eq, ht⟩ := of_decide_eq_true hit
        simp only [Bool.decide_and] at h
        cases e : walk xs a n x.parent with
        | none => simp [walk, h, e]
        | some zs =>
          simp [walk, h, e]
          rintro rfl
          rw [← eq]
          exact .next (List.mem_of_find?_eq_some h) ht (ih _ _ e)
  · intro b
    induction b with
    | root => simp [walk]
    | @next n zs x hx ht _ ih =>
      have found : xs.find? (fun y => decide (key y = key x ∧ y.tip.height = n+1)) = some x := by
        cases h : xs.find? (fun y => decide (key y = key x ∧ y.tip.height = n+1)) with
        | none => exact False.elim (List.find?_eq_none.mp h x hx (by simp [ht]))
        | some y =>
          have hit := List.find?_some h
          exact congrArg some (u y (List.mem_of_find?_eq_some h) x hx
            (of_decide_eq_true hit).1)
      simp only [Bool.decide_and] at found
      simp [walk, found, ih]

def stored (f : Floor) (xs : List Link) := xs.filter (fun x => decide (key x ∈ f.seen))

def Intact (f : Floor) (xs : List Link) : Prop :=
  unique xs ∧ (∀ x ∈ xs, x.tip.stream = f.stream ∧ key x ≠ f.anchor) ∧
    ∀ t ∈ f.seen, ∃ x ∈ xs, key x = t

instance (f : Floor) (xs : List Link) : Decidable (Intact f xs) := by
  unfold Intact; infer_instance

/-- A lower witness must identify an ancestor even on a fork or rollback.
Presence elsewhere in the inventory is insufficient. -/
def Extends (f w : Floor) (ys : List Link) : Prop :=
  f.stream = w.stream ∧ f.anchor = w.anchor ∧ w.clock ≤ f.clock ∧ w.height ≤ f.height ∧
  (∀ i ∈ w.seen, i ∈ f.seen) ∧ (∀ i ∈ w.denied, i ∈ f.denied) ∧
  (f.anchor :: ys.map key)[w.height]? = some w.tag

instance (f w : Floor) (ys : List Link) : Decidable (Extends f w ys) := by
  unfold Extends; infer_instance

def witnessed (f : Floor) (ys : List Link) : Option Floor → Prop
  | none => True
  | some w => Extends f w ys

instance (f : Floor) (ys : List Link) (w : Option Floor) : Decidable (witnessed f ys w) := by
  cases w <;> simp only [witnessed] <;> infer_instance

def Verified (f : Floor) (w : Option Floor) (ys : List Link) (s : State) :=
  witnessed f ys w ∧ s.tip.height = f.height ∧ s.tip.tag = f.tag ∧ s.tip.issued ≤ f.clock

instance (f : Floor) (w : Option Floor) (ys : List Link) (s : State) :
    Decidable (Verified f w ys s) := by unfold Verified; infer_instance

def restore (f : Floor) (xs : List Link) (w : Option Floor) : Option (List Link × State) := do
  guard (Intact f xs)
  let ys ← walk (stored f xs) f.anchor f.height f.tag
  let s ← run historical (genesis f) ys
  guard (Verified f w ys s)
  return (ys, s)

theorem restore_iff (f : Floor) (xs : List Link) (w : Option Floor) (ys : List Link) (s : State) :
    restore f xs w = some (ys, s) ↔
    Intact f xs ∧ Branch (stored f xs) f.anchor f.height f.tag ys ∧
    run historical (genesis f) ys = some s ∧ Verified f w ys s := by
  by_cases intact : Intact f xs
  · have u : unique (stored f xs) := fun x hx y hy =>
      intact.1 x (List.mem_filter.mp hx).1 y (List.mem_filter.mp hy).1
    rw [← walk_iff _ u]
    cases h : walk (stored f xs) f.anchor f.height f.tag with
    | none => simp [restore, intact, h, guard, failure]
    | some path =>
      cases r : run historical (genesis f) path with
      | none => simp [restore, intact, h, r, guard, failure]; rintro rfl; simp [r]
      | some t =>
        by_cases valid : Verified f w path t <;> simp [restore, intact, h, r, guard, failure, valid]
        · rintro rfl
          rw [r, Option.some.injEq]
          exact ⟨fun e => ⟨e, e ▸ valid⟩, And.left⟩
        · rintro rfl hs
          exact Option.some.inj (r.symm.trans hs) ▸ valid
  · simp [restore, intact, guard, failure]

theorem witness_ancestor (f w : Floor) (xs ys : List Link) (s : State)
    (ok : restore f xs (some w) = some (ys, s)) :
    (f.anchor :: ys.map key)[w.height]? = some w.tag ∧
    w.clock ≤ f.clock ∧ w.height ≤ f.height ∧ w.seen ⊆ f.seen ∧ w.denied ⊆ f.denied := by
  have h : Extends f w ys := ((restore_iff ..).mp ok).2.2.2.1
  obtain ⟨_,_,c,n,a,b,t⟩ := h
  exact ⟨t,c,n,fun {_} => a _,fun {_} => b _⟩

structure Copy where
  body : Link
  signer : Nat
  deriving DecidableEq

structure Grant where
  signer : Nat
  first : Nat
  last : Nat
  actions : List String

def action : Event → String
  | .pulse => "pulse"
  | .publish _ => "publish"
  | .withdraw _ => "withdraw"
  | .replace .. => "replace"

structure Request where
  before : Floor
  witness : Option Floor
  copies : List Copy
  grants : List Grant
  now : Nat
  budget : Nat
  advertised : Option Nat
  visible : List ReportId

def Request.links (q : Request) := q.copies.map Copy.body

/-- A single non-denied copy must satisfy the entire grant. -/
def Supports (q : Request) (x : Link) : Prop :=
  ∃ p ∈ q.copies, p.body = x ∧ p.signer ∉ q.before.denied ∧
    ∃ g ∈ q.grants, g.signer = p.signer ∧ g.first ≤ x.tip.height ∧
      x.tip.height ≤ g.last ∧ action x.event ∈ g.actions

instance (q : Request) (x : Link) : Decidable (Supports q x) := by
  unfold Supports; infer_instance

def Request.pool (q : Request) :=
  q.links.filter fun x => decide (key x ∈ q.before.seen ∨ Supports q x)

theorem pool_iff (q : Request) (x : Link) : x ∈ q.pool ↔
    x ∈ q.links ∧ (key x ∈ q.before.seen ∨ Supports q x) := by simp [Request.pool]

def Request.context (q : Request) (prior : State) : Context :=
  ⟨q.before.stream, q.before.anchor, prior, q.before.clock, ⟨q.now⟩, ⟨q.budget⟩, q.advertised,
    ⟨fun x => q.copies.any (fun p => decide (p.body = x ∧ p.signer ∉ q.before.denied)),
     fun x => decide (Supports q x)⟩, fun r => decide (r ∈ q.visible)⟩

def competing (xs : List Link) (x : Link) :=
  xs.any fun y => decide (x.tip.height = y.tip.height ∧ x ≠ y)

-- Every competing height, plus the first structural fault in the
-- unambiguous due prefix. No grant or clock can select a fork winner.
def fault (now : Nat) (xs : List Link) (s : State) : List Link → List Nat
  | [] => []
  | x :: rest =>
    if x.tip.height != s.tip.height + 1 || competing xs x then []
    else if !continuous s.tip x then [key x]
    else if now < x.tip.issued then []
    else match advance historical s x with
      | none => [key x]
      | some t => fault now xs t rest

def Request.conflicts (q : Request) : List Nat :=
  let xs := ordered q.pool
  (xs.filter (competing xs)).map key ++ fault q.now xs (genesis q.before) xs

def ids : Event → List ReportId
  | .pulse => []
  | .publish i | .withdraw i => [i]
  | .replace i j => [i,j]

structure Receipt where
  «after» : Floor
  hold : Option Hold
  listed : List ReportId
  retired : List (ReportId × Option ReportId)
  candidates : List ReportId
  pending : List Nat
  conflicts : List Nat

def Same {α : Type} (xs ys : List α) : Prop :=
  (∀ x ∈ xs, x ∈ ys) ∧ (∀ y ∈ ys, y ∈ xs)

instance {α : Type} [DecidableEq α] (xs ys : List α) : Decidable (Same xs ys) := by
  unfold Same; infer_instance

theorem same_iff {α : Type} {xs ys : List α} (h : Same xs ys) (x : α) :
    x ∈ xs ↔ x ∈ ys := ⟨h.1 x, h.2 x⟩

def retiredRow (l : Ledger) (i : ReportId) : Option (ReportId × Option ReportId) :=
  match l i with
  | .withdrawn => some (i, none)
  | .replaced j => some (i, some j)
  | _ => none

def Exact (q : Request) (o : Reading) (r : Receipt) (path : List Link) (reopened : State) : Prop :=
  let f := r.after
  let domain := q.links.flatMap fun x => ids x.event
  f.stream = q.before.stream ∧ f.anchor = q.before.anchor ∧
  f.clock = max q.before.clock q.now ∧ f.height = o.state.tip.height ∧
  f.tag = o.state.tip.tag ∧ Same f.seen (q.pool.map key) ∧ Same f.denied q.before.denied ∧
  r.hold = o.hold ∧ reopened.tip = o.state.tip ∧
  (∀ i ∈ domain, reopened.life i = o.state.life i) ∧
  Same r.listed (domain.filter fun i => decide (o.state.life i = .listed)) ∧
  Same r.retired (domain.filterMap (retiredRow o.state.life)) ∧
  Same r.pending (f.seen.filter fun t => decide (t ∉ path.map key)) ∧
  Same r.conflicts q.conflicts ∧ Same r.candidates (q.visible.filter o.offers)

instance (q : Request) (o : Reading) (r : Receipt) (path : List Link) (s : State) :
    Decidable (Exact q o r path s) := by unfold Exact; dsimp only; infer_instance

/-- Check both the recovered input and a restart from the proposed SQL
rows. A refusal matches only failed input recovery. -/
def check (q : Request) (proposed : Option Receipt) : Bool :=
  match restore q.before q.links q.witness, proposed with
  | none, none => true
  | some (_, prior), some r =>
    match restore r.after q.links (some q.before) with
    | none => false
    | some (path, s) => decide (Exact q (observe (q.context prior) q.pool) r path s)
  | _, _ => false

theorem refused_iff (q : Request) : check q none = true ↔ restore q.before q.links q.witness = none := by
  unfold check
  cases restore q.before q.links q.witness <;> simp

theorem check_iff (q : Request) (r : Receipt) :
    check q (some r) = true ↔ ∃ ys prior path s,
      restore q.before q.links q.witness = some (ys, prior) ∧
      restore r.after q.links (some q.before) = some (path, s) ∧
      Exact q (observe (q.context prior) q.pool) r path s := by
  unfold check
  cases h : restore q.before q.links q.witness with
  | none => simp
  | some pair =>
    obtain ⟨ys, prior⟩ := pair
    cases e : restore r.after q.links (some q.before) with
    | none => simp [e]
    | some pair =>
      obtain ⟨path,s⟩ := pair
      simp [e, and_assoc]

theorem checked_candidates (q : Request) (r : Receipt) (ok : check q (some r) = true)
    (ys : List Link) (prior : State) (old : restore q.before q.links q.witness = some (ys,prior))
    (i : ReportId) : i ∈ r.candidates ↔ ReadyStar (q.context prior) q.pool i := by
  obtain ⟨_, p, _, _, before, _, exactRows⟩ := (check_iff ..).mp ok
  have e : p = prior := (Prod.mk.inj (Option.some.inj (before.symm.trans old))).2
  subst p
  obtain ⟨_,_,_,_,_,_,_,_,_,_,_,_,_,_,cand⟩ := exactRows
  rw [same_iff cand, List.mem_filter, offers_iff]
  refine ⟨And.right, fun h => ⟨?_,h⟩⟩
  obtain ⟨_,_,_,_,_,_,_,_,_,_,_,_,_,vis⟩ := h
  exact of_decide_eq_true vis

theorem checked_restart (q : Request) (r : Receipt) (ok : check q (some r) = true) :
    ∃ path s, restore r.after q.links none = some (path, s) ∧
      Extends r.after q.before path ∧ run historical (genesis r.after) path = some s := by
  obtain ⟨_,_,path,s,_,post,_⟩ := (check_iff ..).mp ok
  obtain ⟨intact,b,ran,w,h,t,c⟩ := (restore_iff ..).mp post
  exact ⟨path,s,(restore_iff ..).mpr ⟨intact,b,ran,trivial,h,t,c⟩,w,ran⟩

/-- Exact local transaction boundary. Packets are opaque, losslessly
encoded bytes. The sender never supplies a floor or a denial. -/
def Unchanged (a b : Floor) :=
  a.stream = b.stream ∧ a.anchor = b.anchor ∧ a.clock = b.clock ∧
  a.height = b.height ∧ a.tag = b.tag ∧ Same a.seen b.seen ∧ Same a.denied b.denied

instance (a b : Floor) : Decidable (Unchanged a b) := by unfold Unchanged; infer_instance

def delivery (a b : Floor) (old incoming result : List String) : Bool :=
  decide (Unchanged a b ∧ Same result (old ++ incoming))

theorem delivery_iff (a b : Floor) (old incoming result : List String) :
    delivery a b old incoming result = true ↔ Unchanged a b ∧
      ∀ x, x ∈ result ↔ x ∈ old ∨ x ∈ incoming := by
  simp only [delivery, decide_eq_true_eq, ← List.mem_append]
  exact and_congr_right fun _ => ⟨same_iff, fun h =>
    ⟨fun x => (h x).mp, fun x => (h x).mpr⟩⟩

theorem repair (a b c : Floor) (old partialBatch all mid result : List String)
    (first : delivery a b old partialBatch mid = true)
    (second : delivery b c mid all result = true) (subset : partialBatch ⊆ all) :
    delivery a c old all result = true := by
  obtain ⟨⟨s,t,u,v,w,h,i⟩,h₁⟩ := (delivery_iff ..).mp first
  obtain ⟨⟨j,k,l,m,n,p,q⟩,h₂⟩ := (delivery_iff ..).mp second
  refine (delivery_iff ..).mpr ⟨⟨s.trans j,t.trans k,u.trans l,v.trans m,w.trans n,
    ⟨fun x hx => p.1 x (h.1 x hx),fun x hx => h.2 x (p.2 x hx)⟩,
    ⟨fun x hx => q.1 x (i.1 x hx),fun x hx => i.2 x (q.2 x hx)⟩⟩,?_⟩
  intro x
  rw [h₂, h₁, or_assoc, or_iff_right_of_imp (show x ∈ partialBatch → x ∈ all from fun h => subset h)]

-- Same local memory, visibility, grants, clock and recovered prior.
-- Copy order and multiplicity, including re-signed bodies, are immaterial.
theorem replay_same_copies (q : Request) (xs : List Copy) (prior : State)
    (same : ∀ x, x ∈ q.copies ↔ x ∈ xs) :
    let q' := {q with copies := xs}
    observe (q.context prior) q.pool = observe (q'.context prior) q'.pool := by
  let q' := {q with copies := xs}
  have support (x : Link) : Supports q x ↔ Supports q' x := by
    simp only [Supports, q', same]
  have ctx : q.context prior = q'.context prior := by
    have recEq : (fun x => q.copies.any (fun p => decide (p.body = x ∧ p.signer ∉ q.before.denied))) =
        (fun x => xs.any (fun p => decide (p.body = x ∧ p.signer ∉ q.before.denied))) := by
      funext x
      apply Bool.eq_iff_iff.mpr
      simp only [List.any_eq_true, same]
    have compEq : (fun x => decide (Supports q x)) = (fun x => decide (Supports q' x)) := by
      funext x
      apply Bool.eq_iff_iff.mpr
      simp only [decide_eq_true_eq, support]
    unfold Request.context
    rw [recEq, compEq]
  change _ = observe (q'.context prior) q'.pool
  rw [ctx]
  apply reconstruction
  intro x
  rw [pool_iff, pool_iff, support]
  simp only [Request.links, List.mem_map, same, q']

end Halaqa.WebTime.Recovery
