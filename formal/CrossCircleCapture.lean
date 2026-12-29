import Lean
import CrossCircle

/-! Serialization shared by the legacy pilot and scoped duty replay. -/
namespace Halaqa.CrossCircle.Cases

open Lean (Json toJson)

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

end Halaqa.CrossCircle.Cases
