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
  proofs := [⟨.restart, 1, 21⟩, ⟨.failOver, 1, 22⟩]
  weighs := fun advantage tier => advantage == 1 || tier == 2
  settled := fun _ => none
  order := taarud
  admits := fun r => r.member < 4

def onCall : Report Need := ⟨.onCall, true⟩
def released : Report Need := ⟨.recentRelease, true⟩
def migrated : Report Need := ⟨.dataMigrated, true⟩
def replica : Report Need := ⟨.replicaCurrent, true⟩

def preferFailOver : Response Nat Act Need := ⟨1, .restart, .prefer .failOver 1, 33, [7]⟩
def preferRestart : Response Nat Act Need := ⟨2, .failOver, .prefer .restart 1, 33, [8]⟩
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
-- An advantage that cannot weigh proofs of this tier settles nothing.
example : course incident [onCall, replica] [{ preferFailOver with stance := .prefer .failOver 5 }] =
    .choose [.restart, .failOver] := by decide
-- A drill is a higher tier than one past case, so no preference overturns it.
example : course { incident with proofs := ⟨.restart, 2, 23⟩ :: incident.proofs } [onCall, replica]
    [preferFailOver] = .choose [.restart] := by decide
-- An option that cites no proof is not chosen, even alone.
example : course { incident with proofs := [⟨.failOver, 1, 22⟩] } [onCall] [] = .refer := by decide
def conflicting : Inquiry Nat Act Need := { incident with
  settled := fun | .reconciled => some ⟨.failOver, 31⟩ | .later => some ⟨.restart, 32⟩ }
def superseded (o : Act) : Inquiry Nat Act Need :=
  { incident with settled := fun | .later => some ⟨o, 32⟩ | _ => none }
-- A procedure on record that reconciles the options is used before weighing them, and
-- before asking which is later.
example : course conflicting [onCall, replica] [preferRestart] =
    .settle .reconciled .failOver := by decide
-- A circle that keeps another order gets another answer from the same record.
example : course { conflicting with order := [.settled .later, .weighed, .settled .reconciled] }
    [onCall, replica] [] = .settle .later .restart := by decide
example : course { conflicting with order := [.weighed, .settled .reconciled] }
    [onCall, replica] [preferRestart] = .choose [.restart] := by decide
example : course (superseded .restart) [onCall, replica] [preferFailOver] =
    .settle .later .restart := by decide
-- If its act may not be done, the matter is referred. What it set aside does not return.
example : course (superseded .failOver) [onCall, replica] [staleReplica] =
    .refer := by decide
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
one rule may point at option 0. Advantage 1 weighs at any tier, advantage 5
only at tier 2. -/
def small (withRule : Bool) (proofs : List (Proof Nat))
    (settled : Option (Settlement Nat) × Option (Settlement Nat)) (order : List Step) : Inquiry Nat Nat Nat where
  rules := if withRule then [⟨0, [0], [(1, some ⟨11, false⟩)], 1⟩] else []
  options := [0, 1, 2]
  requires := fun n => [n % 2]
  inScope := fun _ => true
  proofs := proofs
  weighs := fun advantage tier => advantage == 1 || (advantage == 5 && tier == 2)
  settled := fun | .reconciled => settled.1 | .later => settled.2
  order := order
  admits := fun r => r.member != 9

/-- Equals, a stronger first, one without a proof, and equals by their best proof. -/
def citations : List (List (Proof Nat)) :=
  [[⟨0, 1, 0⟩, ⟨1, 1, 0⟩, ⟨2, 1, 0⟩], [⟨0, 1, 0⟩, ⟨0, 2, 0⟩, ⟨1, 1, 0⟩, ⟨2, 1, 0⟩],
   [⟨0, 1, 0⟩, ⟨2, 1, 0⟩], [⟨0, 2, 0⟩, ⟨1, 2, 0⟩, ⟨2, 2, 0⟩, ⟨2, 1, 0⟩]]

def settlements : List (Option (Settlement Nat) × Option (Settlement Nat)) :=
  [(none, none), (some ⟨1, 0⟩, none), (none, some ⟨2, 0⟩), (some ⟨1, 0⟩, some ⟨2, 0⟩)]

def orders : List (List Step) :=
  [taarud, [.settled .later, .weighed, .settled .reconciled]]

def bases : List (List (Report Nat)) :=
  [[], [⟨0, true⟩], [⟨1, true⟩], [⟨0, true⟩, ⟨1, true⟩], [⟨0, true⟩, ⟨1, false⟩],
   [⟨0, true⟩, ⟨0, false⟩, ⟨1, true⟩]]

def pool : List (Response Nat Nat Nat) :=
  [⟨1, 0, .concur, 0, []⟩, ⟨1, 0, .prefer 2 1, 33, [5]⟩, ⟨2, 2, .prefer 0 1, 33, [6]⟩,
   ⟨2, 1, .object 1, 10, [7]⟩, ⟨3, 1, .object 1, 10, []⟩, ⟨9, 0, .object 0, 10, [8]⟩,
   ⟨3, 2, .prefer 1 5, 33, [4]⟩]

def subsets {α : Type} : List α → List (List α)
  | [] => [[]]
  | x :: xs => subsets xs ++ (subsets xs).map (x :: ·)

def Course.key : Course Nat → String
  | .follow o => s!"follow {o}"
  | .settle .reconciled o => s!"reconciled {o}"
  | .settle .later o => s!"later {o}"
  | .choose os => "choose " ++ " ".intercalate (os.map toString)
  | .refer => "refer"

def table : List String :=
  orders.flatMap fun order => [false, true].flatMap fun withRule => citations.flatMap fun proofs =>
    settlements.flatMap fun settled => bases.flatMap fun base => (subsets pool).map fun rs =>
      Course.key (course (small withRule proofs settled order) base rs)

end Halaqa.Consultation.Cases

def main : IO Unit := Halaqa.Consultation.Cases.table.forM IO.println
