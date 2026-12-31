import WebTimeRecovery
import Lean.Data.Json

/-! Private process adapter. These values are local test inputs, never
accepted from peers. Malformed input terminates the checker. -/
open Lean Halaqa.WebTime Halaqa.WebTime.Recovery Halaqa.WebSync

instance : FromJson UInt8 := ⟨fun j => do
  let n ← j.getNat?
  if n < 256 then return n.toUInt8 else throw "invalid byte"⟩

deriving instance FromJson for ReportId, Event, Tip, Link, Reader.Hold
deriving instance FromJson for Floor, Copy, Grant, Request, Receipt

private def verify (j : Json) : Except String Bool := do
  match ← j.getObjValAs? String "op" with
  | "read" =>
    return check (← j.getObjValAs? Request "request") (← j.getObjValAs? (Option Receipt) "result")
  | "deliver" =>
    return delivery (← j.getObjValAs? Floor "before") (← j.getObjValAs? Floor "after")
      (← j.getObjValAs? (List String) "old") (← j.getObjValAs? (List String) "incoming")
      (← j.getObjValAs? (List String) "result")
  | "deny" =>
    let f ← j.getObjValAs? Floor "before"
    let keys ← j.getObjValAs? (List Nat) "keys"
    let g ← j.getObjValAs? Floor "after"
    return decide (Unchanged {f with denied := keys ++ f.denied} g)
  | _ => throw "unknown operation"

def main : IO Unit := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    match Json.parse line >>= verify with
    | .error msg => throw (IO.userError msg)
    | .ok b => stdout.putStrLn (if b then "ok" else "mismatch")
    stdout.flush
