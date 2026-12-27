import ContextAlgebra

/-! ADR 0001 pilot: a single source report and destination reviewer in two
successive destination contexts. The trusted inputs to this transition model
are abstract events, including authentication, interpretation and admission. -/

namespace Halaqa.CrossCircle

open ContextAlgebra (Support Wires Status Outcome gate)

inductive Epoch
  | first | next
  deriving DecidableEq, Repr

inductive Transport
  | absent | received | authenticated
  deriving DecidableEq, Repr

inductive Act
  | summary | full
  deriving DecidableEq, Repr

inductive Duty
  | absent | pending | discharged | referred
  deriving DecidableEq, Repr

structure Snapshot where
  epoch : Epoch
  aligned : Bool
  evidence : Support
  deriving DecidableEq, Repr

structure Plan where
  view : Snapshot
  act : Act
  deriving DecidableEq, Repr

structure Receipt where
  plan : Plan
  atCommit : Snapshot
  hadGrant : Bool
  restricted : Bool
  deriving DecidableEq, Repr

structure State where
  epoch : Epoch := .first
  transport : Transport := .absent
  aligned : Bool := false
  evidence : Support := Support.silent
  grant : Bool := false
  restricted : Bool := false
  duty : Duty := .absent
  priorDuty : Duty := .absent
  plan : Option Plan := none
  receipts : List Receipt := []
  deriving DecidableEq, Repr

def initial : State := {}

def State.snapshot (s : State) : Snapshot := ⟨s.epoch, s.aligned, s.evidence⟩

def State.wires (s : State) : Wires := ⟨s.aligned, s.evidence⟩

def known (b : Bool) : Wires := ⟨true, ⟨b, !b⟩⟩

/-- The parent scope for this report includes only a summary. A duty is
neither a premise nor a grant in this authorization judgment. -/
def State.authorize (s : State) (act : Act) : Outcome :=
  gate [s.wires, known s.grant, known (decide (act = .summary))] [known s.restricted]

def State.hasReceipt (s : State) : Bool :=
  s.receipts.any (fun r => decide (r.atCommit.epoch = s.epoch))

def State.issue (s : State) (p : Plan) : State :=
  { s with
    duty := .discharged
    receipts := s.receipts ++ [⟨p, s.snapshot, s.grant, s.restricted⟩] }

/-- Keep source transport and previously committed receipts. The current
destination context starts with fresh interpretation, admission and authority. -/
def State.rotate (s : State) : State :=
  { s with
    epoch := .next
    aligned := false
    evidence := Support.silent
    grant := false
    restricted := false
    duty := .absent
    priorDuty := if s.duty = .pending then .referred else s.duty }

inductive Event
  | receive | authenticate | align | admitFor | admitAgainst
  | grantSummary | revokeSummary | restrictSummary | openReview
  | prepare (act : Act) | commit | refer | rotate
  deriving DecidableEq, Repr

/-- `none` refuses the attempted event. A repeated receipt of the same source
record can stutter. An opposing input denotes a distinct admitted finding. -/
def step (s : State) : Event → Option State
  | .receive =>
      some (if s.transport = .absent then { s with transport := .received } else s)
  | .authenticate =>
      if s.transport = .received then some { s with transport := .authenticated } else none
  | .align =>
      if s.transport = .authenticated then some { s with aligned := true } else none
  | .admitFor =>
      if s.aligned then some { s with evidence := s.evidence.join ⟨true, false⟩ } else none
  | .admitAgainst =>
      if s.aligned then some { s with evidence := s.evidence.join ⟨false, true⟩ } else none
  | .grantSummary => some { s with grant := true }
  | .revokeSummary => some { s with grant := false }
  | .restrictSummary =>
      if s.aligned then some { s with restricted := true } else none
  | .openReview =>
      if s.duty = .absent ∧ s.wires.status = .holds then some { s with duty := .pending } else none
  | .prepare act =>
      if s.duty = .pending then some { s with plan := some ⟨s.snapshot, act⟩ } else none
  | .commit =>
      match s.plan with
      | none => none
      | some p =>
          if s.duty = .pending ∧ p.view = s.snapshot ∧ s.authorize p.act = .permit ∧
              s.hasReceipt = false then some (s.issue p) else none
  | .refer =>
      if s.duty = .pending ∧ s.authorize .summary ≠ .permit then
        some { s with duty := .referred }
      else none
  | .rotate =>
      if s.epoch = .first then some s.rotate else none

theorem commit_requires_current_authority {s t : State} (h : step s .commit = some t) :
    ∃ p, s.plan = some p ∧ s.duty = .pending ∧ p.view = s.snapshot ∧
      s.authorize p.act = .permit ∧ s.hasReceipt = false ∧ t = s.issue p := by
  cases hp : s.plan with
  | none => simp [step, hp] at h
  | some p =>
      simp only [step, hp] at h
      split at h
      next ok =>
        obtain ⟨pending, current, permitted, fresh⟩ := ok
        exact ⟨p, rfl, pending, current, permitted, fresh, (Option.some.inj h).symm⟩
      next => simp at h

theorem commit_discharges_with_receipt {s t : State} (h : step s .commit = some t) :
    t.duty = .discharged ∧ ∃ p,
      t.receipts = s.receipts ++ [⟨p, s.snapshot, s.grant, s.restricted⟩] := by
  obtain ⟨p, _, _, _, _, _, rfl⟩ := commit_requires_current_authority h
  exact ⟨rfl, p, rfl⟩

theorem authorization_requires_summary {s : State} {act : Act}
    (h : s.authorize act = .permit) :
    act = .summary ∧ s.grant = true ∧ s.restricted = false ∧ s.wires.status = .holds := by
  have ok := (ContextAlgebra.gate_open_iff _ _).mp h
  have permittedAct := ok.2.1 (known (decide (act = .summary))) (by simp)
  have currentGrant := ok.2.1 (known s.grant) (by simp)
  have unblocked := ok.2.2 (known s.restricted) (by simp)
  have holds (b : Bool) : (known b).status = .holds ↔ b = true := by cases b <;> decide
  have fails (b : Bool) : (known b).status = .fails ↔ b = false := by cases b <;> decide
  exact ⟨of_decide_eq_true ((holds _).mp permittedAct),
    (holds _).mp currentGrant, (fails _).mp unblocked,
    ok.2.1 s.wires (by simp)⟩

theorem stale_plan_refused {s : State} {p : Plan}
    (hp : s.plan = some p) (stale : p.view ≠ s.snapshot) : step s .commit = none := by
  simp [step, hp, stale]

theorem plan_from_other_epoch_refused {s : State} {p : Plan}
    (hp : s.plan = some p) (different : p.view.epoch ≠ s.epoch) : step s .commit = none :=
  stale_plan_refused hp (fun h => different (congrArg Snapshot.epoch h))

theorem opening_duty_preserves_authorization {s t : State} (act : Act)
    (opened : step s .openReview = some t) :
    t.duty = .pending ∧ t.authorize act = s.authorize act := by
  simp only [step] at opened
  split at opened
  · cases Option.some.inj opened
    exact ⟨rfl, rfl⟩
  · simp at opened

theorem replay_after_receipt_refused {s : State} (seen : s.hasReceipt = true) :
    step s .commit = none := by
  cases hp : s.plan <;> simp [step, hp, seen]

theorem receive_replay_is_inert {s : State} (seen : s.transport ≠ .absent) :
    step s .receive = some s := by simp [step, seen]

theorem repeated_admission_is_inert {s : State} (aligned : s.aligned = true)
    (admitted : s.evidence.pro = true) : step s .admitFor = some s := by
  rcases s with ⟨_, _, _, ⟨_, _⟩, _, _, _, _, _, _⟩
  simp_all [step, Support.join]

theorem conflict_blocks_summary {s : State} (conflict : s.wires.status = .contested) :
    s.authorize .summary ≠ .permit := fun h => by
  have := (authorization_requires_summary h).2.2.2
  simp [conflict] at this

theorem rotation_requires_fresh_admission {s t : State} (h : step s .rotate = some t) :
    s.epoch = .first ∧ t.epoch = .next ∧ t.aligned = false ∧
      t.evidence = Support.silent ∧ t.grant = false ∧ t.plan = s.plan ∧
      t.transport = s.transport ∧ t.receipts = s.receipts ∧ t.duty = .absent := by
  simp only [step] at h
  split at h
  next he =>
    cases Option.some.inj h
    exact ⟨he, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
  next => simp at h

theorem rotation_refers_open_duty {s t : State}
    (rotate : step s .rotate = some t) (pending : s.duty = .pending) :
    t.priorDuty = .referred := by
  simp only [step] at rotate
  split at rotate
  next =>
    cases Option.some.inj rotate
    simp [State.rotate, pending]
  next => simp at rotate

theorem receipt_persists {s t : State} {event : Event} {r : Receipt}
    (transition : step s event = some t) (recorded : r ∈ s.receipts) : r ∈ t.receipts := by
  cases event
  case commit =>
    obtain ⟨p, _, _, _, _, _, rfl⟩ := commit_requires_current_authority transition
    simp [State.issue, recorded]
  case rotate =>
    obtain ⟨_, _, _, _, _, _, _, preserved, _⟩ := rotation_requires_fresh_admission transition
    rwa [preserved]
  all_goals
    simp only [step] at transition
    first
    | have update := Option.some.inj transition
      split at update <;> rw [← update] <;> exact recorded
    | split at transition
      · rw [← Option.some.inj transition]
        exact recorded
      · simp at transition
    | rw [← Option.some.inj transition]
      exact recorded

def run : State → List Event → State
  | s, [] => s
  | s, e :: es => run ((step s e).getD s) es

theorem receipt_persists_through_history (s : State) (events : List Event)
    {r : Receipt} (h : r ∈ s.receipts) : r ∈ (run s events).receipts := by
  induction events generalizing s with
  | nil => exact h
  | cons e es ih =>
      simp only [run]
      cases hs : step s e with
      | none => exact ih s h
      | some t => exact ih t (receipt_persists hs h)

end Halaqa.CrossCircle
