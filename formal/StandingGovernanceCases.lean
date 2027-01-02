import Lean
import StandingGovernance

/-! Synthetic charter variants for joint replay. No adopted roles or defaults. -/
namespace Halaqa.Standing.Governance.Cases
open Halaqa.ContextAlgebra Halaqa.Entry Halaqa.Entry.Vectors Halaqa.Standing.Vectors
open Lean (Json toJson fromJson?)

abbrev Record := Acceptance Nat Act
abbrev Reports := View Nat Act

def place (n : Nat) : Place := ⟨1, 1, n⟩
def termsAt (n : Nat) := { charter with place := place n }

def policy (mode : String) (n : Nat) : Policy Nat Act where
  place := if mode == "wrongCharter" then ⟨1, 2, n⟩ else place n
  allows a op := match op with
    | .accept => a == 1 || a == 4
    | .readmit => (a == 1 || a == 4) && mode != "noRole"
    | .terminate .leave => mode != "noLeave"
    | .terminate (.remove g) => a == 2 && g == 5
  mayReturn _ _ := mode != "closed"
  silence := if mode == "noDefault" then none else maxim11

def evidence (mode : String) : EvidenceAt Nat Act where
  entry d := if mode == "badKey" && d.place.epoch == 2 then { known with key := .silent } else known
  signature _ := if mode == "unsigned" then .silent else shown
  returnSignature _ _ := if mode == "missingLink" then .silent else shown
  orderSignature _ := if mode == "unsignedOrder" then .silent else shown
  grounds _ := if mode == "dispute" then ⟨true, true⟩ else shown

def record (i : Nat) : Record :=
  ⟨1, { offer with place := place (i / 10), asks := if i % 10 == 2 then [.keep] else [.relay] }⟩

def code (r : Record) := r.accepts.place.epoch * 10 + if r.accepts.asks == [.keep] then 2 else 1

def empty : Reports := ⟨fun _ => .silent, fun _ => false, fun _ => .silent⟩

def initial (mode : String) : Reports :=
  { empty with grants := fun k =>
    if mode == "oldGrant" && k.place.epoch == 2 then .silent else shown }

def revoke (k : Key Nat) : Reports := { empty with withdrawn := fun j => j == k }
def against : Support := ⟨false, true⟩

structure State where
  epoch : Nat := 1
  log : List Record := []
  facts : Reports
  peer : Reports := empty
  peerLog : List Record := []
  split : Bool := false
  blocked : Bool := false

def step (mode : String) (s : State) (event : String) : Except String (Outcome × State) := do
  let c := termsAt s.epoch
  let p := policy mode s.epoch
  let e := evidence mode
  let propose := fun (prior : Option Record) (d : Declaration Nat Act) (r : Record) =>
    (review c p e s.facts s.log prior d r,
     { s with log := admit c p e s.facts s.log prior d r })
  let close := fun (o : Order Nat Act) =>
    (termination c p e s.facts s.log o, { s with facts := finish c p e s.facts s.log o })
  let report := fun (w : Reports) => (Outcome.permit, { s with facts := s.facts.pool w })
  let old := record 11
  let next := record 21
  let remove : Order Nat Act := ⟨old, 2, .remove 5⟩
  let dissent : Reports := { empty with grants := fun k =>
    if k = ⟨place 1, 1, .accept⟩ then against else .silent }
  let lost := revoke ⟨place 1, 1, .accept⟩
  if s.blocked then return (.conflict, s)
  match event with
  | "accept" => return propose none old.accepts old
  | "mismatch" => return propose none (record 12).accepts old
  | "outsider" => return propose none old.accepts { old with signer := 3 }
  | "repeat" => return propose s.log.head? old.accepts { old with signer := 4 }
  | "sameEpoch" => return propose (some old) (record 12).accepts (record 12)
  | "return" => return propose (some old) next.accepts next
  | "bypass" => return propose none next.accepts next
  | "rotate" => return (.permit, { s with epoch := 2 })
  | "close" => return close remove
  | "closeNew" => return close { remove with target := next }
  | "otherTarget" => return close { remove with target := { old with signer := 4 } }
  | "wrongRole" => return close { remove with actor := 1 }
  | "wrongGround" => return close { remove with reason := .remove 6 }
  | "leave" => return close ⟨old, 7, .leave⟩
  | "proxyLeave" => return close ⟨old, 2, .leave⟩
  | "withdrawAccept" => return report lost
  | "withdrawEnd" => return report (revoke ⟨place 1, 2, .terminate (.remove 5)⟩)
  | "withdrawReturn" => return report (revoke ⟨place 2, 1, .readmit⟩)
  | "againstEnd" => return report { empty with endings := fun r => if r = old then against else .silent }
  | "contest" => return report dissent
  | "partition" =>
    if s.split then throw "already split"
    return (.permit, { s with split := true, peer := s.facts, peerLog := s.log })
  | "remoteOther" =>
    if !s.split then throw "no peer"
    let other := record 12
    return (review c p e s.peer s.peerLog none other.accepts other,
      { s with peerLog := admit c p e s.peer s.peerLog none other.accepts other })
  | "remoteClose" =>
    if !s.split then throw "no peer"
    return (termination c p e s.peer s.peerLog remove,
      { s with peer := finish c p e s.peer s.peerLog remove })
  | "remoteContest" =>
    if !s.split then throw "no peer"
    return (.permit, { s with peer := s.peer.pool dissent })
  | "remoteWithdraw" =>
    if !s.split then throw "no peer"
    return (.permit, { s with peer := s.peer.pool lost })
  | "recover" =>
    if !s.split then throw "no peer"
    match recover s.log s.peerLog s.facts s.peer with
    | some v => return (.permit, { s with facts := v, split := false })
    | none => return (.conflict, { s with blocked := true })
  | _ => throw s!"unknown event {event}"

def name : Outcome → String
  | .permit => "permit"
  | .deny => "deny"
  | .conflict => "conflict"
  | .unresolved => "unresolved"
  | .outOfScope => "outOfScope"

def snapshot (mode : String) (o : Outcome) (s : State) : Json :=
  let now := if s.blocked then Outcome.conflict else
    live (termsAt s.epoch) (policy mode s.epoch) (evidence mode) s.facts s.log
  let ended := s.facts.endings (record 11)
  .mkObj [("result", toJson (name o)), ("standing", toJson (name now)),
    ("history", toJson (s.log.map code)), ("charterEpoch", toJson s.epoch),
    ("ended", toJson ended.pro), ("opposed", toJson ended.con),
    ("endedNew", toJson (s.facts.endings (record 21)).pro),
    ("split", toJson s.split), ("blocked", toJson s.blocked),
    ("withdrawn", toJson (s.facts.withdrawn ⟨place 1, 1, .accept⟩))]

def replay (xs : List String) : Except String (List Json) := do
  let mode :: events := xs | throw "missing charter variant"
  let mut s : State := { facts := initial mode }
  let mut rows := []
  for event in events do
    let (o, next) ← step mode s event
    s := next
    rows := snapshot mode o s :: rows
  return rows.reverse

def readTraces (input : String) : Except String Json := do
  let traces : List (List String) ← (Json.parse input).bind fromJson?
  return toJson (← traces.mapM replay)

end Halaqa.Standing.Governance.Cases

def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  match Halaqa.Standing.Governance.Cases.readTraces input with
  | .ok result => IO.println result.compress
  | .error reason => throw (IO.userError reason)
