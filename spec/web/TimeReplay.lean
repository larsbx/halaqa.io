import WebTime

/-! Symbolic W6 fixture replay. Signatures, grants and W5 visibility of
both fixture reports are assumed. Python verifies the actual fixture bytes. -/
open Halaqa.WebTime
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

private def life : Life → String
  | .listed => "listed"
  | .unseen => "unseen"
  | .withdrawn => "withdrawn"
  | .replaced n => if n = b then "replaced-b" else "other"

private def status : Status → String
  | .fresh => "fresh"
  | .stale => "stale"
  | .rollback => "rollback"
  | .gap => "gap"
  | .fork => "fork"
  | .future => "future"

def main : IO Unit := do
  let rows : List (String × Nat × List Link × Option Tip) := [
    ("start",1200,[start],none), ("partition",1229,[],none),
    ("expiry",1230,[start],none), ("gap",1230,[stop],none),
    ("repair",1230,[change],none), ("retry",1230,[start],none),
    ("rollback",1230,[],some start.tip), ("clock",1229,[],none),
    ("pulse",1231,[beat],none), ("fork",1232,[fork],none)]
  let mut pool : List Link := []
  let mut committed := genesis
  let mut clock := 0
  for (name, now, incoming, advertised) in rows do
    pool := (incoming ++ pool).eraseDups
    let mut s := genesis
    let mut conflict := false
    let mut gap := false
    for h in List.range pool.length do
      match pool.filter (fun x => x.tip.height == h + 1) with
      | [x] =>
        match advance p s x with
        | some next => s := next
        | none => conflict := true; break
      | [] => gap := true; break
      | _ => conflict := true; break
    committed := commitPrefix committed s conflict
    let floor := committed.tip
    let st := check floor (advertised.getD floor) clock ⟨now⟩ ⟨30⟩ conflict gap
    clock := max clock now
    let yes := fun r => if st = .fresh ∧ committed.life r = .listed then 1 else 0
    IO.println s!"{name} {status st} {floor.height} {life (committed.life a)} {life (committed.life b)} {yes a} {yes b}"
