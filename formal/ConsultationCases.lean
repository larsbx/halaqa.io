import Consultation

/-!
# Cases for following, weighing and consulting

Synthetic. The first group is a software incident: a service is failing and an
agent must act before anyone can write a new policy. It shows the same
structure at work outside jurisprudence. The last definition enumerates small
inquiries so the reference code can be compared with this model.
-/

namespace Halaqa.Consultation.Cases

open Halaqa.ContextAlgebra

inductive Act | rollBack | restart | failOver
  deriving DecidableEq, Repr

inductive Need | onCall | recentRelease | dataMigrated | replicaCurrent
  deriving DecidableEq, Repr

/-- The runbook: a failure just after a release is rolled back, unless data was
migrated. No report of a migration is presumed to mean none, on maxim 11. -/
def runbook : Rule Act Need :=
  ⟨.rollBack, [.recentRelease], [(.dataMigrated, some ⟨11, false⟩)], 1⟩

def incident : Inquiry Nat Act Need where
  rules := [runbook]
  options := [.restart, .failOver]
  requires := fun
    | .failOver => [.onCall, .replicaCurrent]
    | _ => [.onCall]
  inScope := fun _ => true
  strength := fun _ => 1
  admits := fun r => r.member < 4

def onCall : Report Need := ⟨.onCall, true⟩
def released : Report Need := ⟨.recentRelease, true⟩
def migrated : Report Need := ⟨.dataMigrated, true⟩
def replica : Report Need := ⟨.replicaCurrent, true⟩

def preferFailOver : Response Nat Act Need := ⟨1, .restart, .prefer .failOver, 33, [7]⟩
def preferRestart : Response Nat Act Need := ⟨2, .failOver, .prefer .restart, 33, [8]⟩
def staleReplica : Response Nat Act Need := ⟨3, .failOver, .object .replicaCurrent, 10, [9]⟩
def bareObjection : Response Nat Act Need := ⟨3, .failOver, .object .replicaCurrent, 10, []⟩
def agree : Response Nat Act Need := ⟨0, .restart, .concur, 0, []⟩

-- The runbook plainly applies: follow it.
example : course incident [onCall, released] [] = .follow .rollBack := by decide
-- Data was migrated, so it does not apply: weigh what is left.
example : course incident [onCall, released, migrated, replica] [] =
    .choose [.restart, .failOver] := by decide
-- A cited preference settles equals; one cited back unsettles them again.
example : course incident [onCall, replica] [preferFailOver] = .choose [.failOver] := by decide
example : course incident [onCall, replica] [preferFailOver, preferRestart] =
    .choose [.restart, .failOver] := by decide
-- A cited objection removes that option only. Without grounds it changes nothing.
example : course incident [onCall, replica] [preferFailOver, staleReplica] =
    .choose [.restart] := by decide
example : course incident [onCall, replica] [bareObjection] =
    .choose [.restart, .failOver] := by decide
-- Nobody showed the agent is on call: no rule and no consultation supplies that.
example : course incident [released, replica] [agree, preferRestart] = .refer := by decide
-- A late objection can unsettle what was chosen, so the course is recomputed at commitment.
example : (course incident [onCall, replica] [preferFailOver]).allows .failOver ∧
    ¬ (course incident [onCall, replica] [preferFailOver, staleReplica]).allows .failOver := by
  constructor
  · show Act.failOver ∈ [Act.failOver]; decide
  · show ¬ Act.failOver ∈ [Act.restart]; decide
-- Members 0 and 2 share an origin, so their two voices count once.
example : concurrence incident (· % 2) [0, 1] .restart
    [agree, { agree with member := 2 }] = 1 := by decide
-- Asking one origin twice does not double its voice.
example : concurrence incident (· % 2) [0, 0] .restart [agree] = 1 := by decide

/-! ## Enumeration, for the reference code -/

/-- Three options, two requirements. Option `n` needs requirement `n % 2`, and
one rule may point at option 0. -/
def small (withRule strongFirst : Bool) : Inquiry Nat Nat Nat where
  rules := if withRule then [⟨0, [0], [(1, some ⟨11, false⟩)], 1⟩] else []
  options := [0, 1, 2]
  requires := fun n => [n % 2]
  inScope := fun _ => true
  strength := fun n => if strongFirst && n == 0 then 2 else 1
  admits := fun r => r.member != 9

def bases : List (List (Report Nat)) :=
  [[], [⟨0, true⟩], [⟨1, true⟩], [⟨0, true⟩, ⟨1, true⟩], [⟨0, true⟩, ⟨1, false⟩],
   [⟨0, true⟩, ⟨0, false⟩, ⟨1, true⟩]]

def pool : List (Response Nat Nat Nat) :=
  [⟨1, 0, .concur, 0, []⟩, ⟨1, 0, .prefer 2, 33, [5]⟩, ⟨2, 2, .prefer 0, 33, [6]⟩,
   ⟨2, 1, .object 1, 10, [7]⟩, ⟨3, 1, .object 1, 10, []⟩, ⟨9, 0, .object 0, 10, [8]⟩,
   ⟨3, 2, .prefer 1, 33, [4]⟩]

def subsets {α : Type} : List α → List (List α)
  | [] => [[]]
  | x :: xs => subsets xs ++ (subsets xs).map (x :: ·)

def Course.key : Course Nat → String
  | .follow o => s!"follow {o}"
  | .choose os => "choose " ++ " ".intercalate (os.map toString)
  | .refer => "refer"

def table : List String :=
  [false, true].flatMap fun withRule => [false, true].flatMap fun strongFirst =>
    bases.flatMap fun base => (subsets pool).map fun rs =>
      Course.key (course (small withRule strongFirst) base rs)

end Halaqa.Consultation.Cases

def main : IO Unit := Halaqa.Consultation.Cases.table.forM IO.println
