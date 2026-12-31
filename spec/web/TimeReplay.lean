import WebTimeReader

/-! Symbolic W6 fixture replay. Signatures, grants and W5 visibility of
both fixture reports use symbolic inputs. Python verifies the actual fixture bytes. -/
open Halaqa.WebTime
open Halaqa.WebTime.Reader
open Halaqa.WebSync (ReportId)
private def a : ReportId := .individual [1]
private def b : ReportId := .individual [2]
private def genesis : State := ⟨⟨1,0,0,0,0⟩, fun _ => .unseen⟩
private def p : Policy := ⟨fun _ => true, fun _ => true⟩
private def link (h tag : Nat) (e : Event) : Link :=
  let atTime := 1190 + 10 * h
  ⟨⟨1,h,tag,atTime,atTime+50⟩, h-1, e⟩
private def start := link 1 1 (.publish a)
private def change := link 2 2 (.replace a b)
private def stop := link 3 3 (.withdraw b)
private def beat := link 4 4 .pulse
private def fork := link 2 5 (.withdraw a)

private def wrongParent : Link := {link 2 6 .pulse with parent := 0}

private def life : Life → String
  | .listed => "listed"
  | .unseen => "unseen"
  | .withdrawn => "withdrawn"
  | .replaced n => if n = b then "replaced-b" else "other"

private def status : Option Hold → String
  | none => "fresh"
  | some .rollback => "rollback"
  | some .fork => "fork"
  | some .gap => "gap"
  | some .future => "future"
  | some .stale => "stale"
  | some .missing => "missing"
  | some .unknownHead => "unknownHead"
  | some .unrecognised => "unrecognised"

private abbrev Row := String × Nat × List Link × Option Nat

private def traceRows (rows : List Row) : IO Unit := do
  let mut pool : List Link := []
  let mut committed := genesis
  let mut clock := 0
  for (name, now, incoming, advertised) in rows do
    pool := incoming ++ pool
    let policy := if name == "lostGrant" || name == "lostFork" then {p with competent := fun _ => false} else p
    let c : Context := ⟨1, 0, committed, clock, ⟨now⟩, ⟨30⟩, advertised, policy,
      fun _ => name != "noW5"⟩
    let out := observe c pool
    committed := out.state
    clock := max clock now
    let yes := fun r => if out.offers r then 1 else 0
    IO.println s!"{name} {status out.hold} {committed.tip.height} {committed.tip.tag} {life (committed.life a)} {life (committed.life b)} {yes a} {yes b}"

def main : IO Unit := do
  traceRows [
    ("start",1200,[start],none), ("partition",1229,[],none),
    ("expiry",1230,[start],none), ("gap",1230,[stop],none),
    ("repair",1230,[change],none), ("retry",1230,[start],none),
    ("rollback",1230,[],some 1), ("clock",1229,[],none),
    ("pulse",1231,[beat],none), ("fork",1232,[fork],none)]
  traceRows [("early",1219,[start,change,stop],none), ("due",1220,[],some 3),
    ("clockAfterWithdrawal",1219,[],none)]
  traceRows [("forkBeyondGap",1220,[change,fork],none), ("forkFilled",1221,[start],none)]
  traceRows [("unseenHead",1220,[start],some 3), ("matched",1220,[],some 1),
    ("noW5",1220,[],none), ("lostGrant",1220,[],none)]
  traceRows [("empty",1200,[],none), ("anchorOnly",1200,[],some 0),
    ("permuted",1220,[stop,start,change,start],some 3)]
  traceRows [("clockHigh",1230,[start],none), ("clockEarly",1205,[change],none)]
  traceRows [("invalidParent",1220,[start,wrongParent],none), ("lostFork",1220,[],none)]
