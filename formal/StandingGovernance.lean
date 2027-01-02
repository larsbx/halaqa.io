import Standing

/-!
Charter-scoped standing, proposed for review (Q6, Q7). One serialized
admission history per circle and author, newest first. Inputs are admitted
evidence at the point of decision. No wire format or trust root is chosen.
-/
namespace Halaqa.Standing.Governance
open Halaqa.ContextAlgebra Halaqa.Entry

inductive Reason
  | leave
  | remove (ground : Nat)
  deriving DecidableEq, Repr

inductive Power
  | accept
  | terminate (reason : Reason)
  | readmit
  deriving DecidableEq, Repr

structure Key (P : Type) where
  place : Place
  actor : P
  power : Power
  deriving DecidableEq, Repr

structure Order (P A : Type) where
  target : Acceptance P A
  actor : P
  reason : Reason
  deriving DecidableEq, Repr

structure Policy (P A : Type) where
  place : Place
  allows : P → Power → Bool
  mayReturn : Acceptance P A → Acceptance P A → Bool
  silence : Option Default

/-- The adapter binds each observation to the exact object checked. -/
structure EvidenceAt (P A : Type) where
  entry : Declaration P A → Evidence
  signature : Acceptance P A → Support
  returnSignature : Acceptance P A → Acceptance P A → Support
  orderSignature : Order P A → Support
  grounds : Order P A → Support

/-- Only admitted reports are pooled. Withdrawal is a separate, sticky
fact. An ending in this view refers to its original acceptance. -/
structure View (P A : Type) where
  grants : Key P → Support
  withdrawn : Key P → Bool
  endings : Acceptance P A → Support

variable {P A : Type}

def View.pool (v w : View P A) : View P A :=
  ⟨fun k => (v.grants k).join (w.grants k),
   fun k => v.withdrawn k || w.withdrawn k,
   fun r => (v.endings r).join (w.endings r)⟩

theorem pool_comm (v w : View P A) : v.pool w = w.pool v := by
  simp [View.pool, Support.join_comm, Bool.or_comm]

theorem pool_assoc (u v w : View P A) : (u.pool v).pool w = u.pool (v.pool w) := by
  simp [View.pool, Support.join_assoc, Bool.or_assoc]

theorem pool_idem (v : View P A) : v.pool v = v := by
  simp [View.pool, Support.join_idem]

abbrev positive : Support := ⟨true, false⟩

def power (p : Policy P A) (v : View P A) (actor : P) (op : Power) : Support :=
  let k := Key.mk p.place actor op
  if p.allows actor op && !v.withdrawn k then v.grants k else ⟨false, true⟩

theorem power_iff (p : Policy P A) (v : View P A) (actor : P) (op : Power) :
    power p v actor op = positive ↔
      p.allows actor op = true ∧ v.withdrawn ⟨p.place, actor, op⟩ = false ∧
      v.grants ⟨p.place, actor, op⟩ = positive := by
  cases ha : p.allows actor op <;> cases hw : v.withdrawn ⟨p.place, actor, op⟩ <;>
    simp [power, positive, ha, hw]

theorem withdrawal_dominates (p : Policy P A) (v w : View P A) (a : P) (op : Power)
    (h : w.withdrawn ⟨p.place, a, op⟩ = true) :
    power p (v.pool w) a op = ⟨false, true⟩ := by
  simp [power, View.pool, h]

theorem conflict_blocks (p : Policy P A) (v w : View P A) (a : P) (op : Power)
    (h : (w.grants ⟨p.place, a, op⟩).con = true) :
    power p (v.pool w) a op ≠ positive := by
  simp [power_iff, View.pool, Support.join, h, positive]

def asStatus : Outcome → Status
  | .permit => .holds
  | .deny => .fails
  | .conflict => .contested
  | .unresolved => .unresolved
  | .outOfScope => .outOfScope

theorem asStatus_iff (o : Outcome) : asStatus o = .holds ↔ o = .permit := by
  cases o <;> decide

def test (b : Bool) : Status := if b then .holds else .fails
def scope (b : Bool) : Status := if b then .holds else .outOfScope
def observed (s : Support) : Status := (⟨true, s⟩ : Wires).status

theorem test_iff (b : Bool) : test b = .holds ↔ b = true := by cases b <;> decide
theorem scope_iff (b : Bool) : scope b = .holds ↔ b = true := by cases b <;> decide
theorem observed_iff (s : Support) : observed s = .holds ↔ s = positive := shown_iff s

variable [DecidableEq P] [DecidableEq A]

/-- A re-entry needs a new declaration, even if the signer changes.
Bind the extra endorsement to both ends of this particular succession. -/
def succession (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (r : Acceptance P A) : List (Acceptance P A) → List Status
  | [] => []
  | old :: rest =>
    [scope (decide (old.accepts.author = r.accepts.author ∧
       old.accepts.place.circle = r.accepts.place.circle)),
     test (decide (old.accepts.place.epoch ≤ r.accepts.place.epoch)),
     test (decide (r.accepts ∉ (old :: rest).map Acceptance.accepts)),
     observed (v.endings old), test (p.mayReturn old r),
     observed (power p v r.signer .readmit), observed (e.returnSignature old r)]

/-- E9–E12 still decide the base standing question. An initial request
cannot skip succession by omitting the predecessor from a nonempty log. -/
def review (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (history : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A) : Outcome :=
  let g : Grounds := ⟨e.signature r, power p v r.signer .accept, v.endings r⟩
  resolve (scope (decide (p.place = c.place ∧ prior = history.head?)) ::
    asStatus (standing c d (e.entry d) r g p.silence) :: succession p e v r history)

theorem review_iff (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A) :
    review c p e v h prior d r = .permit ↔
      (p.place = c.place ∧ prior = h.head?) ∧
      (check c d (e.entry d) = .permit ∧ r.accepts = d ∧ e.signature r = positive ∧
        power p v r.signer .accept = positive ∧ NotEnded (v.endings r) p.silence) ∧
      ∀ s ∈ succession p e v r h, s = .holds := by
  simp [review, permit_iff, or_imp, forall_and, scope_iff, asStatus_iff, standing_iff, positive]

theorem readmit_iff (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (old r : Acceptance P A) (rest : List (Acceptance P A)) :
    (∀ s ∈ succession p e v r (old :: rest), s = .holds) ↔
      (old.accepts.author = r.accepts.author ∧ old.accepts.place.circle = r.accepts.place.circle) ∧
      old.accepts.place.epoch ≤ r.accepts.place.epoch ∧
      r.accepts ∉ (old :: rest).map Acceptance.accepts ∧ v.endings old = positive ∧
      p.mayReturn old r = true ∧ power p v r.signer .readmit = positive ∧
      e.returnSignature old r = positive := by
  simp [succession, or_imp, forall_and, scope_iff, test_iff, observed_iff]

/-- A successful admission extends the log. Failure is a stutter. -/
def admit (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A) :=
  if review c p e v h prior d r = .permit then r :: h else h

def live (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A) :
    List (Acceptance P A) → Outcome
  | [] => .outOfScope
  | r :: rest => review c p e v rest rest.head? r.accepts r

theorem admission_live (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A)
    (ok : review c p e v h prior d r = .permit) :
    live c p e v (admit c p e v h prior d r) = .permit := by
  have hs := (review_iff ..).mp ok
  simp [admit, ok, live, ← hs.1.2, hs.2.1.2.1]

theorem stale_review (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A)
    (bad : p.place ≠ c.place ∨ d.place ≠ c.place ∨ r.accepts ≠ d ∨ prior ≠ h.head?) :
    review c p e v h prior d r = .outOfScope := by
  rcases bad with hp | hd | hr | hh
  · simp [review, resolve, scope, hp]
  · simp [review, standing, points, terms, Standing.status, Entry.status, resolve, hd, asStatus]
  · simp [review, other_acceptance_out_of_scope _ _ _ _ _ _ hr, resolve, asStatus]
  · simp [review, resolve, scope, hh]

/-- Termination authority is independent of the accepting signer.
A request to leave also has to be the subject's own. -/
def subject (o : Order P A) : Bool :=
  match o.reason with
  | .leave => decide (o.actor = o.target.accepts.author)
  | .remove _ => true

def termination (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (o : Order P A) : Outcome :=
  resolve [scope (decide (p.place = c.place ∧ o.target.accepts.place = c.place ∧
      h.head? = some o.target)), test (subject o),
    observed (power p v o.actor (.terminate o.reason)),
    observed (e.orderSignature o), observed (e.grounds o)]

theorem termination_iff (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (o : Order P A) :
    termination c p e v h o = .permit ↔
      (p.place = c.place ∧ o.target.accepts.place = c.place ∧ h.head? = some o.target) ∧
      subject o = true ∧ power p v o.actor (.terminate o.reason) = positive ∧
      e.orderSignature o = positive ∧ e.grounds o = positive := by
  simp [termination, permit_iff, or_imp, forall_and, scope_iff, test_iff, observed_iff]

def finish (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (o : Order P A) : View P A :=
  if termination c p e v h o = .permit then
    { v with endings := fun r => if r = o.target then (v.endings r).join positive else v.endings r }
  else v

theorem finish_exact (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v : View P A)
    (h : List (Acceptance P A)) (o : Order P A) (r : Acceptance P A) :
    ((finish c p e v h o).endings r).pro = true ↔
      (v.endings r).pro = true ∨ (r = o.target ∧ termination c p e v h o = .permit) := by
  by_cases ht : termination c p e v h o = .permit <;>
    by_cases hr : r = o.target <;> simp [finish, ht, hr, Support.join]

/-- Even changing the policy, default, or all signature evidence cannot
revive this acceptance after receiving an admitted ending. -/
theorem recovery_final (c : Charter A) (p : Policy P A) (e : EvidenceAt P A) (v w : View P A)
    (r : Acceptance P A) (h : List (Acceptance P A)) (ended : (w.endings r).pro = true) :
    live c p e (v.pool w) (r :: h) ≠ .permit := by
  intro ok
  have hn := ((review_iff ..).mp ok).2.1.2.2.2.2
  simp [View.pool, Support.join, ended, NotEnded, Support.silent] at hn

theorem stale_termination (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v : View P A) (h : List (Acceptance P A)) (o : Order P A)
    (bad : p.place ≠ c.place ∨ o.target.accepts.place ≠ c.place ∨ h.head? ≠ some o.target) :
    termination c p e v h o = .outOfScope := by
  rcases bad with hp | ht | hh
  · simp [termination, resolve, scope, hp]
  · simp [termination, resolve, scope, ht]
  · simp [termination, resolve, scope, hh]

theorem no_repeat (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v : View P A) (h : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A)
    (seen : d ∈ h.map Acceptance.accepts) : admit c p e v h prior d r = h := by
  unfold admit
  split
  · rename_i ok
    cases h with
    | nil => simp at seen
    | cons old rest =>
      have hs := (review_iff ..).mp ok
      have fresh := ((readmit_iff ..).mp hs.2.2).2.2.1
      exact False.elim (fresh (hs.2.1.2.1.symm ▸ seen))
  · rfl

theorem withdrawn_acceptance (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v w : View P A) (h : List (Acceptance P A)) (r : Acceptance P A)
    (gone : w.withdrawn ⟨p.place, r.signer, .accept⟩ = true) :
    live c p e (v.pool w) (r :: h) ≠ .permit := by
  intro ok
  have ha := ((review_iff ..).mp ok).2.1.2.2.2.1
  rw [withdrawal_dominates p v w _ _ gone] at ha
  contradiction

theorem withdrawn_order (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v w : View P A) (h : List (Acceptance P A)) (o : Order P A)
    (gone : w.withdrawn ⟨p.place, o.actor, .terminate o.reason⟩ = true) :
    finish c p e (v.pool w) h o = v.pool w := by
  have no : termination c p e (v.pool w) h o ≠ .permit := by
    intro ok
    have hg := ((termination_iff ..).mp ok).2.2.1
    rw [withdrawal_dominates p v w _ _ gone] at hg
    contradiction
  simp [finish, no]

theorem withdrawn_return (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v w : View P A) (old r : Acceptance P A) (rest : List (Acceptance P A))
    (gone : w.withdrawn ⟨p.place, r.signer, .readmit⟩ = true) :
    live c p e (v.pool w) (r :: old :: rest) ≠ .permit := by
  intro ok
  have hr := ((readmit_iff ..).mp ((review_iff ..).mp ok).2.2).2.2.2.2.2.1
  rw [withdrawal_dominates p v w _ _ gone] at hr
  contradiction

/-- Partition recovery assumes a shared, ordered admission history. A
divergent log yields no usable view. Neither branch wins by arrival order. -/
def recover (h k : List (Acceptance P A)) (v w : View P A) : Option (View P A) :=
  if h = k then some (v.pool w) else none

theorem recovery_agrees (h k : List (Acceptance P A)) (v w : View P A) :
    recover h k v w = recover k h w v := by
  simp [recover, eq_comm, pool_comm]

theorem fork_blocks (h k : List (Acceptance P A)) (v w : View P A) (fork : h ≠ k) :
    recover h k v w = none := by simp [recover, fork]

/-- Freshness is an invariant of the whole admission log, including
chains of returns. Re-signing a used declaration does not help. -/
theorem unique_admissions (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v : View P A) (h : List (Acceptance P A)) (prior : Option (Acceptance P A))
    (d : Declaration P A) (r : Acceptance P A)
    (clean : (h.map Acceptance.accepts).Nodup) :
    ((admit c p e v h prior d r).map Acceptance.accepts).Nodup := by
  by_cases seen : d ∈ h.map Acceptance.accepts
  · rw [no_repeat c p e v h prior d r seen]
    exact clean
  · unfold admit
    split
    · rename_i ok
      have exactOffer := ((review_iff ..).mp ok).2.1.2.1
      simp [exactOffer, seen, clean]
    · exact clean

/-- Connect checked termination directly to E11 after reconnection. -/
theorem finished_stays_ended (c c' : Charter A) (p p' : Policy P A)
    (e e' : EvidenceAt P A) (v w : View P A) (rest : List (Acceptance P A))
    (o : Order P A) (ok : termination c p e v (o.target :: rest) o = .permit) :
    live c' p' e' (w.pool (finish c p e v (o.target :: rest) o)) (o.target :: rest) ≠ .permit :=
  recovery_final _ _ _ _ _ _ _ ((finish_exact ..).mpr (.inr ⟨rfl, ok⟩))

theorem silence_still_blocks (c : Charter A) (p : Policy P A) (e : EvidenceAt P A)
    (v : View P A) (rest : List (Acceptance P A)) (r : Acceptance P A)
    (silent : v.endings r = .silent) (uncited : p.silence = none) :
    live c p e v (r :: rest) ≠ .permit := by
  intro ok
  have hn := ((review_iff ..).mp ok).2.1.2.2.2.2
  simp [NotEnded, silent, uncited, Support.silent] at hn

end Halaqa.Standing.Governance
