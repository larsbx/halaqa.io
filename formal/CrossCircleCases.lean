import Lean
import CrossCircle

/-! Project the full pilot state and its semantic answers for shared replay. -/
namespace Halaqa.CrossCircle.Cases

open Lean (Json toJson fromJson?)

def eventOfName : String → Except String Event
  | "Receive" => .ok .receive
  | "Authenticate" => .ok .authenticate
  | "Align" => .ok .align
  | "AdmitFor" => .ok .admitFor
  | "AdmitAgainst" => .ok .admitAgainst
  | "GrantSummary" => .ok .grantSummary
  | "RevokeSummary" => .ok .revokeSummary
  | "RestrictSummary" => .ok .restrictSummary
  | "OpenReview" => .ok .openReview
  | "PrepareSummary" => .ok (.prepare .summary)
  | "PrepareFull" => .ok (.prepare .full)
  | "Commit" => .ok .commit
  | "Refer" => .ok .refer
  | "Rotate" => .ok .rotate
  | name => .error s!"unknown event {name}"

def epochName : Epoch → String
  | .first => "First"
  | .next => "Next"

def transportName : Transport → String
  | .absent => "Absent"
  | .received => "Received"
  | .authenticated => "Authenticated"

def actName : Act → String
  | .summary => "Summary"
  | .full => "Full"

def dutyName : Duty → String
  | .absent => "NoDuty"
  | .pending => "Pending"
  | .discharged => "Discharged"
  | .referred => "Referred"

def outcomeName : ContextAlgebra.Outcome → String
  | .permit => "permit"
  | .deny => "deny"
  | .conflict => "conflict"
  | .unresolved => "unresolved"
  | .outOfScope => "outOfScope"

def statusName : ContextAlgebra.Status → String
  | .holds => "holds"
  | .fails => "fails"
  | .contested => "contested"
  | .unresolved => "unresolved"
  | .outOfScope => "outOfScope"

def evidenceJson (e : ContextAlgebra.Support) : Json :=
  .mkObj [("pro", toJson e.pro), ("con", toJson e.con)]

def snapshotJson (s : Snapshot) : Json :=
  .mkObj [("epoch", toJson (epochName s.epoch)), ("aligned", toJson s.aligned),
    ("evidence", evidenceJson s.evidence)]

def planJson (p : Plan) : Json :=
  .mkObj [("view", snapshotJson p.view), ("act", toJson (actName p.act))]

def receiptJson (r : Receipt) : Json :=
  .mkObj [("plan", planJson r.plan), ("atCommit", snapshotJson r.atCommit),
    ("hadGrant", toJson r.hadGrant), ("restricted", toJson r.restricted)]

def stateJson (s : State) : Json :=
  .mkObj [("epoch", toJson (epochName s.epoch)), ("transport", toJson (transportName s.transport)),
    ("aligned", toJson s.aligned), ("evidence", evidenceJson s.evidence),
    ("grant", toJson s.grant), ("restricted", toJson s.restricted),
    ("duty", toJson (dutyName s.duty)), ("priorDuty", toJson (dutyName s.priorDuty)),
    ("plan", (s.plan.map planJson).getD .null), ("receipts", toJson (s.receipts.map receiptJson))]

def replay (s : State) : List Event → List Json
  | [] => []
  | e :: es =>
      let result := step s e
      let next := result.getD s
      .mkObj [("accepted", toJson result.isSome), ("state", stateJson next),
        ("status", toJson (statusName next.wires.status)),
        ("summaryAuth", toJson (outcomeName (next.authorize .summary))),
        ("fullAuth", toJson (outcomeName (next.authorize .full)))] :: replay next es

def fromInput (input : String) : Except String Json := do
  let names : List (List String) ← (Json.parse input).bind fromJson?
  let scenarios ← names.mapM (List.mapM eventOfName)
  pure (toJson (scenarios.map (replay initial)))

end Halaqa.CrossCircle.Cases

def main (args : List String) : IO Unit := do
  match args with
  | ["--initial"] => IO.println (Halaqa.CrossCircle.Cases.stateJson Halaqa.CrossCircle.initial).compress
  | [] =>
      let input ← (← IO.getStdin).readToEnd
      match Halaqa.CrossCircle.Cases.fromInput input with
      | .ok result => IO.println result.compress
      | .error reason => throw (IO.userError reason)
  | _ => throw (IO.userError "Usage: CrossCircleCases [--initial]")
