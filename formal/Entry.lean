import ContextAlgebra

/-!
# Entering a circle

PROPOSED, non-normative. An agent enters by offering a declaration against the
circle's charter; the circle checks it and accepts that exact declaration. The
declaration is data. The circle never runs a file the agent sent.

Each side first authenticates the other. A key proves only control of that key,
so someone the circle recognises must also vouch for whose it is.

This fixes structure only. What a charter allows or requires, whether a session
or signature verifies, who may vouch for a key and whether the circle accepted are inputs, never results.
Entry gives standing. It authorizes no act.
-/

namespace Halaqa.Entry

open Halaqa.ContextAlgebra

/-- Whose rules, in which revision. `charter` stands for a digest. -/
structure Place where
  circle : Nat
  charter : Nat
  epoch : Nat
  deriving DecidableEq, Repr

/-- The circle's terms for entry. -/
structure Charter (A : Type) where
  place : Place
  allows : List A
  requires : List A
  maxPassOn : Nat

/-- What an agent offers: what it asks to do and what it undertakes. -/
structure Declaration (P A : Type) where
  author : P
  place : Place
  asks : List A
  undertakes : List A
  mayPassOn : Nat
  deriving DecidableEq, Repr

/-- Admitted support for who is declaring: both ends of the session are
authenticated, the key is vouched for, and the declaration is signed with it. -/
structure Evidence where
  session : Support
  key : Support
  signature : Support
  deriving DecidableEq, Repr

/-- The points on which a declaration is checked. -/
inductive Term (A : Type)
  | place | session | key | signature | passOn
  | ask (a : A)
  | undertaking (a : A)
  deriving DecidableEq, Repr

variable {P A : Type} [DecidableEq A]

def terms (c : Charter A) (d : Declaration P A) : List (Term A) :=
  [.place, .session, .key, .signature, .passOn] ++ d.asks.map .ask ++ c.requires.map .undertaking

/-- Another place is out of scope. Asking too much fails. An undertaking the
agent did not mention is unresolved: silence is neither consent nor refusal. -/
def status (c : Charter A) (d : Declaration P A) (e : Evidence) : Term A → Status
  | .place => if d.place = c.place then .holds else .outOfScope
  | .session => (⟨true, e.session⟩ : Wires).status
  | .key => (⟨true, e.key⟩ : Wires).status
  | .signature => (⟨true, e.signature⟩ : Wires).status
  | .passOn => if d.mayPassOn ≤ c.maxPassOn then .holds else .fails
  | .ask a => if a ∈ c.allows then .holds else .fails
  | .undertaking a => if a ∈ d.undertakes then .holds else .unresolved

/-- The answer to an offer, by the protocol's one decision rule. -/
def check (c : Charter A) (d : Declaration P A) (e : Evidence) : Outcome :=
  resolve ((terms c d).map (status c d e))

/-- Every term that stands in the way, for the agent to answer. -/
def objections (c : Charter A) (d : Declaration P A) (e : Evidence) : List (Term A × Status) :=
  diagnosis (status c d e) (terms c d)

/-- The declaration fits the charter, and who is declaring is established. -/
structure Conforms (c : Charter A) (d : Declaration P A) (e : Evidence) : Prop where
  place : d.place = c.place
  session : e.session = ⟨true, false⟩
  key : e.key = ⟨true, false⟩
  signed : e.signature = ⟨true, false⟩
  passOn : d.mayPassOn ≤ c.maxPassOn
  asks : ∀ a ∈ d.asks, a ∈ c.allows
  undertakes : ∀ a ∈ c.requires, a ∈ d.undertakes

theorem shown_iff (s : Support) :
    (⟨true, s⟩ : Wires).status = .holds ↔ s = ⟨true, false⟩ := by
  rcases s with ⟨_ | _, _ | _⟩ <;> decide

theorem permit_iff_all_hold (c : Charter A) (d : Declaration P A) (e : Evidence) :
    check c d e = .permit ↔ ∀ t ∈ terms c d, status c d e t = .holds := by
  rw [check, permit_iff, List.forall_mem_map]
  exact and_iff_right (by simp [terms])

/-- E1. The check permits exactly the authenticated, signed
declarations that fit the charter. -/
theorem check_permit_iff (c : Charter A) (d : Declaration P A) (e : Evidence) :
    check c d e = .permit ↔ Conforms c d e := by
  have hs : (∀ t ∈ terms c d, status c d e t = .holds) ↔ Conforms c d e := by
    constructor
    · intro h
      have hp := h .place (by simp [terms])
      have hs := h .session (by simp [terms])
      have hk := h .key (by simp [terms])
      have hg := h .signature (by simp [terms])
      have hn := h .passOn (by simp [terms])
      refine ⟨?_, (shown_iff _).mp hs, (shown_iff _).mp hk, (shown_iff _).mp hg, ?_, fun a ha => ?_, fun a ha => ?_⟩
      · simpa [status] using hp
      · simpa [status] using hn
      · simpa [status] using h (.ask a) (by simp [terms, ha])
      · simpa [status] using h (.undertaking a) (by simp [terms, ha])
    · intro h t ht
      cases t with
      | place => simp [status, h.place]
      | session => exact (shown_iff _).mpr h.session
      | key => exact (shown_iff _).mpr h.key
      | signature => exact (shown_iff _).mpr h.signed
      | passOn => simp [status, h.passOn]
      | ask a => simp [status, h.asks a (by simpa [terms] using ht)]
      | undertaking a => simp [status, h.undertakes a (by simpa [terms] using ht)]
  rw [permit_iff_all_hold, hs]

/-- E2. A declaration made for another circle, charter or epoch says nothing
here. When the charter changes, an agent has to declare again. -/
theorem other_place_out_of_scope (c : Charter A) (d : Declaration P A) (e : Evidence)
    (h : d.place ≠ c.place) : check c d e = .outOfScope := by
  simp [check, resolve, terms, status, h]

/-- E3. The objections are empty exactly when the check permits. -/
theorem no_objections_iff (c : Charter A) (d : Declaration P A) (e : Evidence) :
    objections c d e = [] ↔ check c d e = .permit := by
  rw [permit_iff_all_hold, List.eq_nil_iff_forall_not_mem]
  constructor
  · intro h t ht
    exact Classical.byContradiction fun hn =>
      h (t, _) ((mem_diagnosis _ _ _ _).mpr ⟨ht, rfl, hn⟩)
  · rintro h ⟨t, s⟩ hm
    obtain ⟨ht, rfl, hn⟩ := (mem_diagnosis _ _ _ _).mp hm
    exact hn (h t ht)

/-- E8. No declaration passes until the session is authenticated and the key is
vouched for, whatever else is in order. -/
theorem authentication_required (c : Charter A) (d : Declaration P A) (e : Evidence)
    (h : check c d e = .permit) : e.session = ⟨true, false⟩ ∧ e.key = ⟨true, false⟩ :=
  have hc := (check_permit_iff c d e).mp h
  ⟨hc.session, hc.key⟩

/-! ## Acceptance: an offer alone is not entry -/

/-- The circle accepted this exact declaration, and it passed the check. -/
def Entered (c : Charter A) (d : Declaration P A) (e : Evidence)
    (accepted : Option (Declaration P A)) : Prop :=
  check c d e = .permit ∧ accepted = some d

/-- E4. However well it fits, an unaccepted offer is not entry. -/
theorem offer_alone_is_not_entry (c : Charter A) (d : Declaration P A) (e : Evidence) :
    ¬ Entered c d e none := fun h => nomatch h.2

/-- E5. Accepting other terms is not accepting this offer. -/
theorem changed_terms_are_not_entry (c : Charter A) {d d' : Declaration P A} (e : Evidence)
    (h : d' ≠ d) : ¬ Entered c d e (some d') := fun he => h (Option.some.inj he.2)

/-! ## Standing: a ceiling on later authority, and never a grant -/

/-- The most an entered agent may do: what it asked for, within the charter.
Later delegations are read below it. -/
def ceiling {S : Type} (c : Charter A) (d : Declaration P A) : List (Grant S A) :=
  [fun _ a => a ∈ c.allows, fun _ a => a ∈ d.asks]

omit [DecidableEq A] in
/-- E6. No later delegation lifts an agent above its declaration or the charter. -/
theorem delegation_stays_under_ceiling {S : Type} (c : Charter A) (d : Declaration P A)
    (chain : List (Grant S A)) (s : S) (a : A) (h : Authority (ceiling c d ++ chain) s a) :
    a ∈ c.allows ∧ a ∈ d.asks :=
  have hc := authority_narrows _ _ s a h
  ⟨hc _ (.head _), hc _ (.tail _ (.head _))⟩

/-- E7. With standing established, an act still waits on its other requirements. -/
theorem standing_does_not_authorize {others : List Status} {s : Status}
    (hs : s ∈ others) (hn : s ≠ .holds) : resolve (.holds :: others) ≠ .permit :=
  fun h => hn (((permit_iff _).mp h).2 s (.tail _ hs))

/-! ## Synthetic vectors

Invented acts, for testing only. No circle has adopted these terms. -/

namespace Vectors

inductive Act | relay | keep | publish | cite
  deriving DecidableEq, Repr

def charter : Charter Act := ⟨⟨1, 1, 1⟩, [.relay, .keep], [.cite], 1⟩
def offer : Declaration Nat Act := ⟨7, ⟨1, 1, 1⟩, [.relay], [.cite], 0⟩
def shown : Support := ⟨true, false⟩
def known : Evidence := ⟨shown, shown, shown⟩

example : check charter offer known = .permit := by decide
example : check charter { offer with asks := [.relay, .publish] } known = .deny := by decide
example : check charter { offer with mayPassOn := 2 } known = .deny := by decide
example : check charter { offer with undertakes := [] } known = .unresolved := by decide
example : check charter { offer with place := ⟨1, 1, 2⟩ } known = .outOfScope := by decide
example : check charter offer { known with signature := .silent } = .unresolved := by decide
example : check charter offer { known with signature := ⟨false, true⟩ } = .deny := by decide
example : check charter offer { known with signature := ⟨true, true⟩ } = .conflict := by decide
example : check charter offer { known with session := .silent } = .unresolved := by decide
example : check charter offer { known with key := .silent } = .unresolved := by decide
example : objections charter { offer with asks := [.publish], undertakes := [] } known =
    [(.ask .publish, .fails), (.undertaking .cite, .unresolved)] := by decide

end Vectors

end Halaqa.Entry
