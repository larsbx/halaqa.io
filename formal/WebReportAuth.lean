import Entry

/-!
Offline W3 proposal. The parser, hashing, key evidence and signature checker are
inputs. No conversion from a signed publication to ContextAlgebra.Report.
-/
namespace Halaqa.WebReportAuth
open Halaqa.ContextAlgebra

abbrev Bytes := List UInt8

structure Scope where
  author : String
  site : String
  place : Entry.Place
  deriving DecidableEq

structure Body where
  scope : Scope
  slot : String
  writtenAt : Nat
  content : Bytes
  qualifiers : List Bytes
  deriving DecidableEq

structure Copy where
  body : Body
  key : Bytes
  signature : Bytes

/-- Parsing and derived identifier checks precede this interface. -/
structure Codec where
  transcript : Bytes → Body → Bytes
  verify : Bytes → Bytes → Bytes → Bool
  reportId : Body → Bytes

/-- Supplied by the reader for the exact key and scope, never by the copy. -/
structure Pin where
  scope : Scope
  key : Bytes
  ownership : Support
  revoked : Bool
  validFrom : Nat
  validUntil : Nat
  checkedAt : Nat
  reviewBy : Nat

def valid (c : Codec) (r : Copy) : Bool :=
  c.verify r.key (c.transcript r.key r.body) r.signature

def current (p : Pin) (now written : Nat) : Prop :=
  p.validFrom ≤ written ∧ written ≤ now ∧ now < p.validUntil ∧
  p.checkedAt ≤ now ∧ now < p.reviewBy

instance (p : Pin) (now written : Nat) : Decidable (current p now written) := by
  unfold current
  infer_instance

/-- Only called on a signature-valid copy. A missing pin is unresolved. -/
def recognition (pin : Option Pin) (now : Nat) (r : Copy) : Status :=
  match pin with
  | none => .unresolved
  | some p =>
    if r.body.scope ≠ p.scope then .outOfScope
    else if r.key ≠ p.key then .unresolved
    else if p.revoked then .fails
    else if current p now r.body.writtenAt then (⟨true, p.ownership⟩ : Wires).status
    else .unresolved

def authenticated (c : Codec) (pin : Option Pin) (now : Nat) (r : Copy) : Prop :=
  valid c r = true ∧ recognition pin now r = .holds

theorem authentic_iff (c : Codec) (p : Pin) (now : Nat) (r : Copy) :
    authenticated c (some p) now r ↔
      valid c r = true ∧ r.body.scope = p.scope ∧ r.key = p.key ∧
      p.revoked = false ∧ current p now r.body.writtenAt ∧
      p.ownership = ⟨true, false⟩ := by
  unfold authenticated recognition
  by_cases hs : r.body.scope = p.scope
  · by_cases hk : r.key = p.key
    · cases hr : p.revoked <;> by_cases ht : current p now r.body.writtenAt <;>
        simp [hs, hk, hr, ht, Entry.shown_iff]
    · simp [hs, hk]
  · simp [hs]

theorem valid_key_alone_insufficient (c : Codec) (r : Copy) (now : Nat)
    (h : valid c r = true) :
    valid c r = true ∧ ¬ authenticated c none now r :=
  ⟨h, fun ha => by cases ha.2⟩

theorem revocation_blocks (c : Codec) (p : Pin) (now : Nat) (r : Copy)
    (h : p.revoked = true) : ¬ authenticated c (some p) now r := by
  simp [authentic_iff, h]

theorem stale_blocks (c : Codec) (p : Pin) (now : Nat) (r : Copy)
    (h : p.reviewBy ≤ now) : ¬ authenticated c (some p) now r := by
  intro ha
  obtain ⟨_, _, _, _, ⟨_, _, _, _, fresh⟩, _⟩ := (authentic_iff c p now r).mp ha
  exact Nat.not_lt_of_ge h fresh

/-- Conditional M1. Evidence of signing is an external event. Soundness
and faithful encoding are explicit hypotheses, never cryptographic axioms. -/
theorem origin_binding (c : Codec) (r : Copy) (signed : Bytes → Body → Prop)
    (sound : ∀ k bytes sig, c.verify k bytes sig = true →
      ∃ b, signed k b ∧ c.transcript k b = bytes)
    (faithful : ∀ k a b, c.transcript k a = c.transcript k b → a = b)
    (h : valid c r = true) : signed r.key r.body := by
  obtain ⟨b, hb, he⟩ := sound r.key _ r.signature h
  exact faithful r.key b r.body he ▸ hb

theorem resign_same_report (c : Codec) (a b : Copy) (h : a.body = b.body) :
    c.reportId a.body = c.reportId b.body := congrArg c.reportId h

/-- A typed separation boundary. The authenticator can only update the copy
observation. The caller supplies all independent review and admission data. -/
structure Review (R : Type) where
  truth : Prop
  routes : List Bytes
  findings : List Status
  proofEvidence : List Bytes
  admitted : List (Report R)
  authorized : Prop

structure Reader (R : Type) where
  observation : Option Status
  review : Review R

variable {R : Type}

def observe (c : Codec) (p : Option Pin) (now : Nat) (r : Copy) (s : Reader R) :
    Reader R :=
  { s with observation := if valid c r then some (recognition p now r) else none }

theorem review_unchanged (c : Codec) (p : Option Pin) (t : Nat) (r : Copy) (s : Reader R) :
    (observe c p t r s).review = s.review := rfl

theorem review_cannot_authenticate (c : Codec) (p : Option Pin) (t : Nat) (r : Copy)
    (s u : Reader R) :
    (observe c p t r s).observation = (observe c p t r u).observation := rfl

theorem answer_unchanged [DecidableEq R] (c : Codec) (p : Option Pin) (t : Nat)
    (r : Copy) (s : Reader R) (req : List R) (scope : R → Bool) :
    answer req scope (observe c p t r s).review.admitted =
    answer req scope s.review.admitted := rfl

/-- A concrete countermodel to deriving truth, admission or authority. -/
theorem signed_false_possible :
    ∃ (c : Codec) (p : Pin) (r : Copy) (s : Reader Nat),
      authenticated c (some p) 10 r ∧ ¬ s.review.truth ∧
      s.review.admitted = [] ∧ ¬ s.review.authorized := by
  let scope : Scope := ⟨"fixture", "https://example.invalid/", ⟨1, 2, 3⟩⟩
  let c : Codec := ⟨fun _ b => b.content,
    fun k m s => decide (k = [1] ∧ m = [0] ∧ s = [2]), fun b => b.content⟩
  let p : Pin := ⟨scope, [1], ⟨true, false⟩, false, 0, 20, 9, 11⟩
  let r : Copy := ⟨⟨scope, "A", 8, [0], []⟩, [1], [2]⟩
  exact ⟨c, p, r, ⟨none, False, [], [], [], [], False⟩, ⟨rfl, rfl⟩, id, rfl, id⟩

/-- W5 inventory over immutable bytes. Exchange permissions are external. -/
abbrev Inventory := Bytes → Prop
def merge (a b : Inventory) : Inventory := fun x => a x ∨ b x

theorem merge_idem (a : Inventory) : merge a a = a := by
  funext x
  exact or_self (a x)

theorem merge_comm (a b : Inventory) : merge a b = merge b a := by
  funext x
  exact propext or_comm

theorem merge_assoc (a b d : Inventory) : merge (merge a b) d = merge a (merge b d) := by
  funext x
  exact propext or_assoc

theorem partition_repair (a b : Inventory) :
    merge (merge a b) a = merge (merge b a) b := by
  rw [merge_comm a b, merge_assoc, merge_idem, merge_comm b a, merge_assoc, merge_idem]

end Halaqa.WebReportAuth
