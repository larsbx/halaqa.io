import WebReportAuth

/-! Project the synthetic vector to recognition inputs. The key and charter
are represented by distinct labels. Python separately checks the actual signature. -/
open Halaqa.WebReportAuth Halaqa.ContextAlgebra

private def target : Scope := ⟨"example.publisher", "https://example.invalid/", ⟨1, 2, 4⟩⟩
private def copy : Copy := ⟨⟨target, "issue.7", 1100, [], []⟩, [1], []⟩
private def pin : Pin := ⟨target, [1], ⟨true, false⟩, false, 1000, 2000, 1200, 1500⟩

private def label : Status → String
  | .holds => "holds"
  | .fails => "fails"
  | .unresolved => "unresolved"
  | .contested => "contested"
  | .outOfScope => "outOfScope"

def main : IO Unit := do
  let cases : List (String × Option Pin × Nat) := [
    ("matching", some pin, 1250),
    ("missing", none, 1250),
    ("silent", some {pin with ownership := ⟨false, false⟩}, 1250),
    ("denied", some {pin with ownership := ⟨false, true⟩}, 1250),
    ("conflict", some {pin with ownership := ⟨true, true⟩}, 1250),
    ("rotation", some {pin with key := [2]}, 1250),
    ("epoch", some {pin with scope := {target with place := ⟨1, 2, 5⟩}}, 1250),
    ("revoked", some {pin with revoked := true}, 1250),
    ("staleRevoked", some {pin with revoked := true}, 1500),
    ("stale", some pin, 1500),
    ("beforeCheck", some pin, 1199),
    ("atCheck", some pin, 1200),
    ("expired", some {pin with validUntil := 1250}, 1250),
    ("predatesKey", some {pin with validFrom := 1101}, 1250),
    ("future", some {pin with checkedAt := 900}, 1099)]
  for (name, p, now) in cases do
    IO.println s!"{name} {label (recognition p now copy)}"
