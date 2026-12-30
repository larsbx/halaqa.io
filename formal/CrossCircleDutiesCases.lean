import CrossCircleDuties
import CrossCircleCapture

namespace Halaqa.CrossCircle.Duties.Cases

open Halaqa.ContextAlgebra.Temporal (Entry)
open Lean (Json toJson fromJson?)

def epochOf : String → Except String CrossCircle.Epoch
  | "First" => .ok .first
  | "Next" => .ok .next
  | other => .error s!"unknown epoch {other}"

def slotOf : String → Except String Slot
  | "One" => .ok .one
  | "Two" => .ok .two
  | other => .error s!"unknown slot {other}"

def agentOf : String → Except String Agent
  | "A" => .ok .a
  | "B" => .ok .b
  | other => .error s!"unknown bearer {other}"

def basisOf : String → Except String Basis
  | "Factual" => .ok .factual
  | "Executive" => .ok .executive
  | other => .error s!"unknown basis {other}"

def workOf : String → Except String Work
  | "Perform" => .ok .perform
  | "Ensure" => .ok .ensure
  | other => .error s!"unknown act {other}"

def boolOf : String → Except String Bool
  | "true" => .ok true
  | "false" => .ok false
  | other => .error s!"unknown flag {other}"

def eventOf (input : String) : Except String Event := do
  match input.splitOn ":" with
  | [name] => return .context (← CrossCircle.Cases.eventOfName name)
  | ["open", epoch] => return .openCommunal (← epochOf epoch)
  | ["assign", epoch, slot, agent, basis, work, approval, indispensable] =>
    return .openPersonal (← epochOf epoch, ← slotOf slot)
      ⟨⟨← agentOf agent, ← basisOf basis, ← workOf work⟩,
        ← boolOf approval, ← boolOf indispensable⟩
  | ["community", epoch, agent, sufficient] =>
    return .recordCommunal (← epochOf epoch) (← agentOf agent) (← boolOf sufficient)
  | ["personal", epoch, slot, agent, work] =>
    return .recordPersonal (← epochOf epoch, ← slotOf slot) ⟨← agentOf agent, ← workOf work⟩
  | ["refer", epoch] => return .referCommunal (← epochOf epoch)
  | ["refer", epoch, slot] => return .referPersonal (← epochOf epoch, ← slotOf slot)
  | _ => .error s!"unknown ledger event {input}"

def agentName : Agent → String
  | .a => "A"
  | .b => "B"

def basisName : Basis → String
  | .factual => "Factual"
  | .executive => "Executive"

def workName : Work → String
  | .perform => "Perform"
  | .ensure => "Ensure"

def cell (phase : String) (assignment : Option Assignment := none)
    (actor : String := "") : Json :=
  .mkObj [("phase", toJson phase), ("bearer", toJson ((assignment.map (agentName ∘ Assignment.bearer)).getD "")),
    ("basis", toJson ((assignment.map (basisName ∘ Assignment.basis)).getD "")),
    ("work", toJson ((assignment.map (workName ∘ Assignment.work)).getD "")), ("actor", toJson actor)]

def communalCell : Entry Unit Agent → Json
  | .absent => cell "Absent"
  | .pending _ => cell "Pending"
  | .completed _ actor => cell "Completed" none (agentName actor)
  | .referred _ => cell "Referred"

def personalCell : Entry Assignment PersonalReceipt → Json
  | .absent => cell "Absent"
  | .pending a => cell "Pending" (some a)
  | .completed a r => cell "Completed" (some a) (agentName r.bearer)
  | .referred a => cell "Referred" (some a)

def stateJson (s : State) : Json :=
  .mkObj [("context", CrossCircle.Cases.stateJson s.context),
    ("communal", toJson ([.first, .next].map (communalCell ∘ s.communal))),
    ("personal", toJson ([(.first, .one), (.first, .two), (.next, .one), (.next, .two)]
      |>.map (personalCell ∘ s.personal)))]

def replay (s : State) : List Event → List Json
  | [] => []
  | event :: remaining =>
    let attempted := step s event
    let next := attempted.getD s
    .mkObj [("accepted", toJson attempted.isSome), ("ledger", stateJson next)] :: replay next remaining

def fromInput (input : String) : Except String Json := do
  let names : List (List String) ← (Json.parse input).bind fromJson?
  let scenarios ← names.mapM (List.mapM eventOf)
  return toJson (scenarios.map (replay initial))

end Halaqa.CrossCircle.Duties.Cases

def main : IO Unit := do
  match Halaqa.CrossCircle.Duties.Cases.fromInput (← (← IO.getStdin).readToEnd) with
  | .ok result => IO.println result.compress
  | .error reason => throw (IO.userError reason)
