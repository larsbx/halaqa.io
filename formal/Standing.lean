import Entry

/-!
# Standing: accepted, and not yet ended

PROPOSED, non-normative. The circle's acceptance is a signed record that names
one declaration. An agent has standing while that declaration passes the entry
check, the acceptance is good, and nothing has ended it.

Who may accept, who may end standing and on what grounds are for a circle to
decide. Here they are inputs: admitted support that the signer was empowered,
and that this acceptance was ended.
-/

namespace Halaqa.Standing

open Halaqa.ContextAlgebra Halaqa.Entry

/-- The circle's record of accepting. `accepts` stands for a digest of the exact
declaration, which already names the circle, charter and epoch. -/
structure Acceptance (P A : Type) where
  signer : P
  accepts : Declaration P A
  deriving DecidableEq, Repr

/-- Admitted support about one acceptance. -/
structure Grounds where
  signature : Support
  empowered : Support
  ended : Support
  deriving DecidableEq, Repr

/-- The points on which standing is checked. -/
inductive Point (A : Type)
  | entry (t : Term A)
  | accepts | signature | empowered | notEnded
  deriving DecidableEq, Repr

variable {P A : Type} [DecidableEq P] [DecidableEq A]

def points (c : Charter A) (d : Declaration P A) : List (Point A) :=
  (terms c d).map .entry ++ [.accepts, .signature, .empowered, .notEnded]

/-- An acceptance of another declaration is out of scope. An ending is an
impediment: silence about it is unresolved unless a cited default fills it. -/
def status (c : Charter A) (d : Declaration P A) (e : Evidence) (r : Acceptance P A)
    (g : Grounds) (silence : Option Default) : Point A → Status
  | .entry t => Entry.status c d e t
  | .accepts => if r.accepts = d then .holds else .outOfScope
  | .signature => (⟨true, g.signature⟩ : Wires).status
  | .empowered => (⟨true, g.empowered⟩ : Wires).status
  | .notEnded => ((⟨true, g.ended⟩ : Wires).presume silence).flip.status

/-- Does this agent have standing here now, on these records? -/
def standing (c : Charter A) (d : Declaration P A) (e : Evidence) (r : Acceptance P A)
    (g : Grounds) (silence : Option Default) : Outcome :=
  resolve ((points c d).map (status c d e r g silence))

/-- Shown not to have ended, or unreported and presumed so by a cited maxim. -/
def NotEnded (ended : Support) (silence : Option Default) : Prop :=
  ended = ⟨false, true⟩ ∨ ended = .silent ∧ ∃ n, silence = some ⟨n, false⟩

theorem notEnded_iff (s : Support) (silence : Option Default) :
    ((⟨true, s⟩ : Wires).presume silence).flip.status = .holds ↔ NotEnded s silence := by
  rw [flip_holds, presumed_absent_iff]
  rcases s with ⟨_ | _, _ | _⟩ <;> simp [NotEnded, Wires.status, Support.silent]

/-- E9. Standing needs all of it: a passing declaration, an acceptance of that
declaration, signed by someone empowered, and not ended. -/
theorem standing_iff (c : Charter A) (d : Declaration P A) (e : Evidence) (r : Acceptance P A)
    (g : Grounds) (silence : Option Default) :
    standing c d e r g silence = .permit ↔
      check c d e = .permit ∧ r.accepts = d ∧ g.signature = ⟨true, false⟩ ∧
        g.empowered = ⟨true, false⟩ ∧ NotEnded g.ended silence := by
  rw [standing, permit_iff, List.forall_mem_map, permit_iff_all_hold, ← shown_iff g.signature,
    ← shown_iff g.empowered, ← notEnded_iff]
  simp [points, or_imp, forall_and, status]

/-- Standing implies entry, so E1 to E8 carry over. -/
theorem standing_entered {c : Charter A} {d : Declaration P A} {e : Evidence}
    {r : Acceptance P A} {g : Grounds} {silence : Option Default}
    (h : standing c d e r g silence = .permit) : Entered c d e (some r.accepts) :=
  have hs := (standing_iff ..).mp h
  ⟨hs.1, congrArg some hs.2.1⟩

/-- E10. An acceptance of one declaration says nothing about another. -/
theorem other_acceptance_out_of_scope (c : Charter A) (d : Declaration P A) (e : Evidence)
    (r : Acceptance P A) (g : Grounds) (silence : Option Default) (h : r.accepts ≠ d) :
    standing c d e r g silence = .outOfScope := by
  simp [standing, resolve, points, status, h]

/-- E11. Once an ending is admitted, no later report and no default restores
standing under the same acceptance. -/
theorem ended_stays_ended (c : Charter A) (d : Declaration P A) (e : Evidence)
    (r : Acceptance P A) (g : Grounds) (silence : Option Default) (later : Support)
    (h : g.ended.pro = true) :
    standing c d e r { g with ended := g.ended.join later } silence ≠ .permit := by
  intro hs
  have hn := ((standing_iff ..).mp hs).2.2.2.2
  simp [NotEnded, Support.join, Support.silent, h] at hn

/-- E12. With no report of an ending, standing rests on a cited default. -/
theorem unreported_ending_needs_default (c : Charter A) (d : Declaration P A) (e : Evidence)
    (r : Acceptance P A) (g : Grounds) (h : g.ended = .silent) :
    standing c d e r g none ≠ .permit := by
  intro hs
  have hn := ((standing_iff ..).mp hs).2.2.2.2
  simp [NotEnded, h, Support.silent] at hn

/-! ## Synthetic vectors

Invented records, for testing only. No circle has adopted these terms. -/

namespace Vectors

open Halaqa.Entry.Vectors

def acceptance : Acceptance Nat Act := ⟨1, offer⟩
def good : Grounds := ⟨shown, shown, .silent⟩

/-- Working default, maxim 11: what was remains as it was. -/
def maxim11 : Option Default := some ⟨11, false⟩

def answer (r : Acceptance Nat Act) (g : Grounds) (silence : Option Default := maxim11) : Outcome :=
  standing charter offer known r g silence

example : answer acceptance good = .permit := by decide
example : answer acceptance { good with ended := ⟨false, true⟩ } none = .permit := by decide
example : answer acceptance good none = .unresolved := by decide
example : answer acceptance { good with ended := ⟨true, false⟩ } = .deny := by decide
example : answer acceptance { good with ended := ⟨true, true⟩ } = .conflict := by decide
example : answer acceptance { good with empowered := .silent } = .unresolved := by decide
example : answer acceptance { good with empowered := ⟨false, true⟩ } = .deny := by decide
example : answer acceptance { good with signature := ⟨false, true⟩ } = .deny := by decide
example : answer { acceptance with accepts := { offer with asks := [.keep] } } good =
    .outOfScope := by decide
/- A new epoch: the old declaration and its acceptance no longer count here. -/
example : standing { charter with place := ⟨1, 1, 2⟩ } offer known acceptance good maxim11 =
    .outOfScope := by decide

end Vectors

end Halaqa.Standing
