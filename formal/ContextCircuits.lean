import ContextAlgebra
import Lean.Data.Json

/-!
# Circuit scenes: what the site may draw, and every frame of it

PROPOSED, non-normative. Each scene is a netlist. This file proves that its
lamps give the answer `ContextAlgebra` defines, and that no frame of its
animation shows a value the settled circuit takes back. The site draws the
netlists generated from here (`lean --run`) and has no circuit of its own.

These are theorems about the netlists. That the drawing and the player match
the netlists is tested, not proved (`tests/circuit.test.js`).
-/

namespace Halaqa.ContextCircuits

open Halaqa.ContextAlgebra

/-! ## Netlists, one step at a time -/

/-- A part. Numbers name earlier cells, except in `input`, which names a switch. -/
inductive Cell
  | input (k : Nat)
  | not (a : Nat)
  | and (as : List Nat)
  | or (as : List Nat)
  deriving DecidableEq, Repr

def Cell.reads : Cell → List Nat
  | .input _ => []
  | .not a => [a]
  | .and as | .or as => as

abbrev Netlist := List Cell

/-- What is showing: nothing yet, or a value. -/
abbrev Frame := Nat → Option Bool

/-- The values of some cells, once all of them are showing. -/
def readAll (f : Frame) : List Nat → Option (List Bool)
  | [] => some []
  | a :: as => match f a, readAll f as with
    | some v, some vs => some (v :: vs)
    | _, _ => none

/-- A part waits for all its inputs. -/
def Cell.step (x : List Bool) (f : Frame) : Cell → Option Bool
  | .input k => x[k]?
  | .not a => (f a).map (!·)
  | .and as => (readAll f as).map (·.all id)
  | .or as => (readAll f as).map (·.any id)

/-- Frame 0 is blank. In each later frame every part reads the frame before. -/
def frame (net : Netlist) (x : List Bool) : Nat → Frame
  | 0 => fun _ => none
  | n + 1 => fun i => net[i]?.bind (Cell.step x (frame net x n))

theorem readAll_mono {f g : Frame} (h : ∀ i v, f i = some v → g i = some v) :
    ∀ as vs, readAll f as = some vs → readAll g as = some vs
  | [], _, e => e
  | a :: as, vs, e => by
    unfold readAll at e ⊢
    split at e <;> try contradiction
    rename_i v ws ha has
    rw [h a v ha, readAll_mono h as ws has]
    exact e

theorem step_mono {f g : Frame} (x : List Bool) (h : ∀ i v, f i = some v → g i = some v)
    (c : Cell) (v : Bool) (e : c.step x f = some v) : c.step x g = some v := by
  cases c with
  | input k => exact e
  | not a =>
    obtain ⟨w, hw, rfl⟩ := Option.map_eq_some_iff.mp e
    simp [Cell.step, h a w hw]
  | and as =>
    obtain ⟨w, hw, rfl⟩ := Option.map_eq_some_iff.mp e
    simp [Cell.step, readAll_mono h as w hw]
  | or as =>
    obtain ⟨w, hw, rfl⟩ := Option.map_eq_some_iff.mp e
    simp [Cell.step, readAll_mono h as w hw]

theorem frame_succ (net : Netlist) (x : List Bool) : ∀ n i v,
    frame net x n i = some v → frame net x (n + 1) i = some v
  | 0, _, _, e => by simp [frame] at e
  | n + 1, i, v, e => by
    obtain ⟨c, hc, hv⟩ := Option.bind_eq_some_iff.mp e
    exact Option.bind_eq_some_iff.mpr ⟨c, hc, step_mono x (frame_succ net x n) c v hv⟩

/-- A1. Once a part shows a value, every later frame shows the same value. -/
theorem no_frame_is_taken_back (net : Netlist) (x : List Bool) {n m i : Nat} {v : Bool}
    (le : n ≤ m) (h : frame net x n i = some v) : frame net x m i = some v := by
  induction le with
  | refl => exact h
  | step _ ih => exact frame_succ net x _ i v ih

/-! ## Scenes -/

/-- Every setting of `n` switches. -/
def settings : Nat → List (List Bool)
  | 0 => [[]]
  | n + 1 => (settings n).flatMap fun x => [false :: x, true :: x]

theorem mem_settings : ∀ (n : Nat) (x : List Bool), x ∈ settings n ↔ x.length = n
  | 0, x => by simp [settings]
  | n + 1, [] => by simp [settings]
  | n + 1, b :: x => by
    have := mem_settings n x
    cases b <;> simp [settings, this]

structure Scene where
  id : String
  /-- The definitions and laws in `ContextAlgebra` it draws. -/
  laws : List String
  net : Netlist
  lamps : List (String × Nat)
  /-- The last frame. -/
  steps : Nat
  domain : List (List Bool)
  /-- What each lamp should show, by the definitions in `ContextAlgebra`. -/
  means : List Bool → List Bool
  /-- The full answer beside the lamps, when the lamps alone don't give it. -/
  answer : List Bool → Option Outcome := fun _ => none

def Scene.shows (s : Scene) (x : List Bool) : List (Option Bool) :=
  s.lamps.map fun l => frame s.net x s.steps l.2

def outcomes : List (String × Outcome) :=
  [("permit", .permit), ("deny", .deny), ("conflict", .conflict),
    ("unresolved", .unresolved), ("out_of_scope", .outOfScope)]

/-- In scope, with the evidence on these two switches. -/
def wires (x : List Bool) (k : Nat) : Wires := ⟨true, ⟨x.getD k false, x.getD (k + 1) false⟩⟩

def maxim11 : Option Default := some ⟨11, false⟩

/-- One premise: the circuit of C1, for a single premise. -/
def premise : Scene where
  id := "premise"
  laws := ["Wires.status", "circuit_correct"]
  net := [.input 0, .input 1, .input 2, .not 0, .not 1, .not 2,
    .and [0, 1, 5], .and [0, 4, 2], .and [0, 1, 2], .and [0, 4, 5]]
  lamps := [("permit", 6), ("deny", 7), ("conflict", 8), ("unresolved", 9), ("out_of_scope", 3)]
  steps := 3
  domain := settings 3
  means := fun x => outcomes.map fun o =>
    circuit [⟨x.getD 0 false, ⟨x.getD 1 false, x.getD 2 false⟩⟩] o.2

def statuses : List Status := [.holds, .fails, .contested, .unresolved, .outOfScope]

/-- One wire per status, the lamps of `premise`. -/
def lampsOf (s : Status) : List Bool := statuses.map fun t => decide (s = t)

/-- The status whose wire is lit. -/
def statusAt (x : List Bool) (k : Nat) : Status :=
  (statuses.zipIdx.find? fun t => x.getD (k + t.2) false).elim .unresolved (·.1)

/-- Two premises: the worst status decides. -/
def verdict : Scene where
  id := "verdict"
  laws := ["resolve", "circuit_correct", "permit_iff"]
  net := (List.range 10).map .input ++
    [.and [0, 5], .or [1, 6], .or [2, 7], .or [3, 8], .or [4, 9],
      .not 14, .not 11, .not 12,
      .and [11, 15], .and [12, 15, 16], .and [13, 15, 16, 17]]
  lamps := [("permit", 10), ("deny", 18), ("conflict", 19), ("unresolved", 20), ("out_of_scope", 14)]
  steps := 4
  domain := statuses.flatMap fun a => statuses.map fun b => lampsOf a ++ lampsOf b
  means := fun x => outcomes.map fun o => decide (resolve [statusAt x 0, statusAt x 5] = o.2)

def gateAnswer (conditions impediments : List Nat) (x : List Bool) : Outcome :=
  gate (conditions.map (wires x)) (impediments.map fun k => (wires x k).presume maxim11)

def gateScene (id : String) (conditions impediments : List Nat) (net : Netlist)
    (lamp steps : Nat) : Scene where
  id := id
  laws := ["gate", "Wires.presume", "gate_open_with_defaults"]
  net := net
  lamps := [("open", lamp)]
  steps := steps
  domain := settings (2 * (conditions.length + impediments.length))
  means := fun x => [decide (gateAnswer conditions impediments x = .permit)]
  answer := fun x => some (gateAnswer conditions impediments x)

/-- Two conditions and an impediment. Cell 10 is the presumption of maxim 11. -/
def gate21 : Scene := gateScene "gate-2-1" [0, 2] [4]
  [.input 0, .input 1, .input 2, .input 3, .input 4, .input 5,
    .not 1, .not 3, .not 4, .not 5, .and [8, 9], .or [5, 10], .and [0, 6, 2, 7, 11, 8]] 12 5

def gate20 : Scene := gateScene "gate-2-0" [0, 2] []
  [.input 0, .input 1, .input 2, .input 3, .not 1, .not 3, .and [0, 4, 2, 5]] 6 3

/-- A condition and an impediment. Cell 7 is the presumption of maxim 11. -/
def gate11 : Scene := gateScene "gate-1-1" [0] [2]
  [.input 0, .input 1, .input 2, .input 3, .not 1, .not 2, .not 3,
    .and [5, 6], .or [3, 7], .and [0, 4, 8, 5]] 9 5

/-- One impediment, with or without a cited default. Cell 5 is the presumption. -/
def presumption : Scene where
  id := "presumption"
  laws := ["Wires.presume", "presumed_absent_iff", "evidence_beats_default", "unknown_impediment_blocks"]
  net := [.input 0, .input 1, .input 2, .not 0, .not 1, .and [3, 4, 2], .or [1, 5], .and [6, 3]]
  lamps := [("absent", 7)]
  steps := 5
  domain := settings 3
  means := fun x =>
    [decide (((wires x 0).presume (if x.getD 2 false then maxim11 else none)).status = .fails)]

/-- Two agents pool what they hold. -/
def pooling : Scene where
  id := "pooling"
  laws := ["Support.join", "support_append"]
  net := [.input 0, .input 1, .input 2, .input 3, .or [0, 2], .or [1, 3]]
  lamps := [("pro", 4), ("con", 5)]
  steps := 2
  domain := settings 4
  means := fun x => let s := (wires x 0).support.join (wires x 2).support; [s.pro, s.con]

/-- A chain in which each delegation either covers one act or doesn't. -/
def chain (x : List Bool) : List (Grant Unit Unit) := x.map fun b _ _ => b = true

instance (x : List Bool) : Decidable (Authority (chain x) () ()) :=
  decidable_of_iff (∀ b ∈ x, b = true) ⟨
    fun h g hg => by obtain ⟨b, hb, rfl⟩ := List.mem_map.mp hg; exact h b hb,
    fun h b hb => h _ (List.mem_map.mpr ⟨b, hb, rfl⟩)⟩

/-- Three delegations. Lamp `n` is what the `n`th delegate may do. -/
def delegation : Scene where
  id := "delegation"
  laws := ["Authority", "authority_narrows"]
  net := [.input 0, .input 1, .input 2, .and [0, 1], .and [3, 2]]
  lamps := [("first", 0), ("second", 3), ("third", 4)]
  steps := 3
  domain := settings 3
  means := fun x => [1, 2, 3].map fun n => decide (Authority (chain (x.take n)) () ())

def scenes : List Scene :=
  [premise, verdict, gate21, gate20, gate11, presumption, pooling, delegation]

/-! ## What is proved of them -/

set_option maxRecDepth 100000 in
/-- A2. In every setting, the last frame of every scene lights exactly the lamps
that `ContextAlgebra` says it should. -/
theorem scenes_correct : ∀ s ∈ scenes, ∀ x ∈ s.domain, s.shows x = (s.means x).map some := by
  decide

/-- A3. With A1: whatever a lamp shows, in any frame, is already the answer. -/
theorem no_lamp_misleads {s : Scene} (hs : s ∈ scenes) {x : List Bool} (hx : x ∈ s.domain)
    {n : Nat} (le : n ≤ s.steps) {k : Nat} {l : String × Nat} (hl : s.lamps[k]? = some l)
    {v : Bool} (h : frame s.net x n l.2 = some v) : (s.means x)[k]? = some v := by
  have e := congrArg (·[k]?) (scenes_correct s hs x hx)
  simp only [Scene.shows, List.getElem?_map, hl, Option.map_some,
    no_frame_is_taken_back s.net x le h] at e
  cases hm : (s.means x)[k]? <;> simp_all

set_option maxRecDepth 100000 in
/-- A4. By the last frame nothing is still waiting. -/
theorem scenes_settle : ∀ s ∈ scenes, ∀ x ∈ s.domain,
    ∀ i ∈ List.range s.net.length, (frame s.net x s.steps i).isSome := by
  decide

/-- The two premises of `verdict` can have any statuses. -/
theorem verdict_covers (a b : Status) :
    lampsOf a ++ lampsOf b ∈ verdict.domain ∧
      statusAt (lampsOf a ++ lampsOf b) 0 = a ∧ statusAt (lampsOf a ++ lampsOf b) 5 = b := by
  cases a <;> cases b <;> decide

/-! ## Export -/

open Lean (Json toJson)

def Cell.json : Cell → Json
  | .input k => toJson ["in", toString k]
  | .not a => toJson ("not" :: [toString a])
  | .and as => toJson ("and" :: as.map toString)
  | .or as => toJson ("or" :: as.map toString)

def Scene.json (s : Scene) : Json := Json.mkObj [
  ("id", s.id), ("laws", toJson s.laws), ("steps", s.steps),
  ("net", .arr (s.net.map Cell.json).toArray),
  ("lamps", .arr (s.lamps.map fun l => .arr #[.str l.1, toJson l.2]).toArray)]

def bits (x : List Bool) : String := String.ofList (x.map fun b => if b then '1' else '0')

def frameText (s : Scene) (x : List Bool) (n : Nat) : String :=
  String.ofList <| (List.range s.net.length).map fun i =>
    match frame s.net x n i with | none => '.' | some true => '1' | some false => '0'

/-- Every frame of every setting, for the site's tests. -/
def Scene.frames (s : Scene) : Json := Json.mkObj <| s.domain.map fun x =>
  (bits x, Json.mkObj <|
    ("frames", toJson ((List.range (s.steps + 1)).map (frameText s x))) ::
    match s.answer x with
    | none => []
    | some a => [("answer", toJson (((outcomes.find? (·.2 = a)).map (·.1)).getD ""))])

end Halaqa.ContextCircuits

open Halaqa.ContextCircuits in
/-- `nets` prints the module the site draws from, `frames` the test fixture. -/
def main : List String → IO UInt32
  | ["nets"] => do
    IO.println "// Generated from formal/ContextCircuits.lean by formal/circuits.sh. Do not edit."
    IO.println "export default ["
    for s in scenes do IO.println s!"  {s.json.compress},"
    IO.println "];"
    return 0
  | ["frames"] => do
    IO.println (Lean.Json.mkObj (scenes.map fun s => (s.id, s.frames))).compress
    return 0
  | _ => do
    IO.eprintln "usage: ContextCircuits.lean nets|frames"
    return 2
