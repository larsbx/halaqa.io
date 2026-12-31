import WebSync

/-! Finite projection for #47 fixtures, assuming successful signature checks.
IDs and keys are symbolic. The Python side verifies actual fixture bytes. -/
open Halaqa.WebSync Halaqa.WebReportAuth

private def scope : Scope := ⟨"example.publisher", "https://example.invalid/", ⟨1, 2, 4⟩⟩
private def item (rid cid key : UInt8) : Signed :=
  .individual [rid] [cid] [cid] ⟨⟨scope, "issue.7", 1100, [rid], []⟩, [key], []⟩

private def first := item 1 1 1
private def rotated := item 1 2 2
private def fork := item 2 3 1
private def pin (key : UInt8) (revoked := false) : Pin :=
  ⟨scope, [key], ⟨true, false⟩, revoked, 1000, 2000, 1200, 1500⟩

private def holds (ps : List Pin) (t : Nat) : Signed → Bool
  | .individual _ _ _ c =>
    let p := ps.find? (fun p => p.scope == c.body.scope && p.key == c.key)
    decide (recognition p t c = .holds)
  | _ => false

private def step (label : String) (rows : List Signed) (ps : List Pin)
    (hist : List Report := []) (t : Nat := 1250) : IO (List Report) := do
  let copies := rows.eraseDupsBy (fun a b => copyId a == copyId b && evidence a == evidence b)
  let all := (copies.map report).eraseDups
  let now := ((copies.filter (holds ps t)).map report).eraseDups
  let seen := (hist ++ now).eraseDups
  let blocked := seen.filter fun r => seen.any (fun other => decide (slotFork r other))
  let visible := now.filter fun r => !(blocked.contains r)
  IO.println s!"{label} {all.length} {copies.length} {visible.length} {blocked.length}"
  return seen

def main : IO Unit := do
  let healed := [first, rotated]
  let branched := healed ++ [fork]
  let _ ← step "partition" [first] [pin 2]
  let a ← step "rotated" healed [pin 2]
  let _ ← step "noPin" healed []
  let b ← step "both" healed [pin 1, pin 2] a
  let c ← step "fork" branched [pin 1, pin 2] b
  let d ← step "withdrawn" branched [pin 1 true, pin 2] c
  let _ ← step "stale" branched [pin 1 true, pin 2] d 1500
