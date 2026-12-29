import CrossCircleCapture

/-! Project the full pilot state and its semantic answers for shared replay. -/
namespace Halaqa.CrossCircle.Cases

open Lean (Json toJson fromJson?)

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
