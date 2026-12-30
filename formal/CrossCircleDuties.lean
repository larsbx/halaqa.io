import CrossCircle

/-!
# ADR 0001 scoped duty ledger

Research draft. The original cross-circle model supplies current admission
and authority. A communal duty is keyed by context epoch. Personal orders
have separate slots in that epoch. Qualification, normative approval and
receipt observations are inputs supplied by the adapter.
-/

namespace Halaqa.CrossCircle.Duties

open Halaqa.ContextAlgebra.Temporal
open Halaqa.CrossCircle (Epoch Act)

inductive Agent
  | a | b
  deriving DecidableEq, Repr

inductive Slot
  | one | two
  deriving DecidableEq, Repr

abbrev Key := Epoch × Slot

inductive Basis
  | factual | executive
  deriving DecidableEq, Repr

inductive Work
  | perform | ensure
  deriving DecidableEq, Repr

structure Assignment where
  bearer : Agent
  basis : Basis
  work : Work
  deriving DecidableEq, Repr

structure Approval where
  assignment : Assignment
  approved : Bool
  indispensable : Bool
  deriving DecidableEq, Repr

def Approval.admissible (a : Approval) : Bool :=
  a.approved && (decide (a.assignment.basis = .executive) ||
    (a.indispensable && decide (a.assignment.work = .perform)))

structure PersonalReceipt where
  bearer : Agent
  work : Work
  deriving DecidableEq, Repr

structure State where
  context : CrossCircle.State := CrossCircle.initial
  communal : Epoch → Entry Unit Agent := fun _ => .absent
  personal : Key → Entry Assignment PersonalReceipt := fun _ => .absent

def initial : State := {}

inductive Event
  | context (event : CrossCircle.Event)
  | openCommunal (epoch : Epoch)
  | openPersonal (key : Key) (approval : Approval)
  | recordCommunal (epoch : Epoch) (actor : Agent) (sufficient : Bool)
  | recordPersonal (key : Key) (receipt : PersonalReceipt)
  | referCommunal (epoch : Epoch)
  | referPersonal (key : Key)
  deriving DecidableEq, Repr

inductive Change
  | context (state : CrossCircle.State)
  | rotate (state : CrossCircle.State)
  | openCommunal (epoch : Epoch)
  | openPersonal (key : Key) (assignment : Assignment)
  | recordCommunal (epoch : Epoch) (actor : Agent)
  | recordPersonal (key : Key) (receipt : PersonalReceipt)
  | referCommunal (epoch : Epoch)
  | referPersonal (key : Key)

private def update [DecidableEq K] (read : K → V) (target : K) (change : V → V) : K → V :=
  fun key => if key = target then change (read key) else read key

def State.applyChange (s : State) : Change → State
  | .context next => { s with context := next }
  | .rotate next =>
    { context := next
      communal := update s.communal s.context.epoch Entry.refer
      personal := fun key => if key.1 = s.context.epoch then (s.personal key).refer else s.personal key }
  | .openCommunal epoch => { s with communal := update s.communal epoch (Entry.start ()) }
  | .openPersonal key a => { s with personal := update s.personal key (Entry.start a) }
  | .recordCommunal epoch actor => { s with communal := update s.communal epoch (Entry.record actor) }
  | .recordPersonal key receipt => { s with personal := update s.personal key (Entry.record receipt) }
  | .referCommunal epoch => { s with communal := update s.communal epoch Entry.refer }
  | .referPersonal key => { s with personal := update s.personal key Entry.refer }

def State.authorized (s : State) : Bool :=
  decide (s.context.authorize .summary = .permit)

def State.communalRecorded (s : State) (epoch : Epoch) : Bool :=
  match s.communal epoch with
  | .completed _ _ => true
  | _ => false

/-- The older pilot's context events are shared. Its old review actions
do not take part in the duty ledger. -/
def contextChange (s : State) : CrossCircle.Event → Option Change
  | .rotate => (CrossCircle.step s.context .rotate).map Change.rotate
  | .receive => (CrossCircle.step s.context .receive).map Change.context
  | .authenticate => (CrossCircle.step s.context .authenticate).map Change.context
  | .align => (CrossCircle.step s.context .align).map Change.context
  | .admitFor => (CrossCircle.step s.context .admitFor).map Change.context
  | .admitAgainst => (CrossCircle.step s.context .admitAgainst).map Change.context
  | .grantSummary => (CrossCircle.step s.context .grantSummary).map Change.context
  | .revokeSummary => (CrossCircle.step s.context .revokeSummary).map Change.context
  | .restrictSummary => (CrossCircle.step s.context .restrictSummary).map Change.context
  | _ => none

def decideChange (s : State) : Event → Option Change
  | .context event => contextChange s event
  | .openCommunal epoch =>
    if epoch = s.context.epoch ∧ s.context.wires.status = .holds ∧ s.communal epoch = .absent
    then some (.openCommunal epoch) else none
  | .openPersonal key approval =>
    if key.1 = s.context.epoch ∧ (s.communal key.1).isPending = true ∧
      s.authorized = true ∧ s.personal key = .absent ∧ approval.admissible = true
    then some (.openPersonal key approval.assignment) else none
  | .recordCommunal epoch actor sufficient =>
    if epoch = s.context.epoch ∧ s.authorized = true ∧
      (s.communal epoch).isPending = true ∧ sufficient = true
    then some (.recordCommunal epoch actor) else none
  | .recordPersonal key receipt =>
    match s.personal key with
    | .pending a =>
      if key.1 = s.context.epoch ∧ s.authorized = true ∧ receipt.bearer = a.bearer ∧
        receipt.work = a.work ∧ (a.work = .perform ∨ s.communalRecorded key.1 = true)
      then some (.recordPersonal key receipt) else none
    | _ => none
  | .referCommunal epoch =>
    if epoch = s.context.epoch ∧ (s.communal epoch).isPending = true
    then some (.referCommunal epoch) else none
  | .referPersonal key =>
    if key.1 = s.context.epoch ∧ (s.personal key).isPending = true
    then some (.referPersonal key) else none

def step (s : State) (e : Event) : Option State :=
  (decideChange s e).map s.applyChange

private theorem update_advances {K A R : Type} [DecidableEq K]
    (read : K → Entry A R) (target key : K) (change : Entry A R → Entry A R)
    (advances : ∀ e, Entry.Advances e (change e)) :
    Entry.Advances (read key) (update read target change key) := by
  unfold update
  split
  · exact advances _
  · exact .same _

theorem applyChange_communal_advances (s : State) (c : Change) (epoch : Epoch) :
    Entry.Advances (s.communal epoch) ((s.applyChange c).communal epoch) := by
  cases c <;> simp only [State.applyChange]
  all_goals first
    | exact .same _
    | exact update_advances _ _ _ _ Entry.advances_refer
    | exact update_advances _ _ _ _ (Entry.advances_start ())
    | exact update_advances _ _ _ _ (Entry.advances_record _)

theorem applyChange_personal_advances (s : State) (c : Change) (key : Key) :
    Entry.Advances (s.personal key) ((s.applyChange c).personal key) := by
  cases c <;> simp only [State.applyChange]
  all_goals first
    | exact .same _
    | exact update_advances _ _ _ _ Entry.advances_refer
    | exact update_advances _ _ _ _ (Entry.advances_start _)
    | exact update_advances _ _ _ _ (Entry.advances_record _)
    | split
      · exact Entry.advances_refer _
      · exact .same _

theorem personal_advances {s t : State} {event : Event} (h : step s event = some t) (key : Key) :
    Entry.Advances (s.personal key) (t.personal key) := by
  unfold step at h
  cases result : decideChange s event with
  | none => simp [result] at h
  | some change =>
    simp only [result, Option.map_some, Option.some.injEq] at h
    exact h ▸ applyChange_personal_advances s change key

theorem communal_advances {s t : State} {event : Event} (h : step s event = some t)
    (epoch : Epoch) : Entry.Advances (s.communal epoch) (t.communal epoch) := by
  unfold step at h
  cases result : decideChange s event with
  | none => simp [result] at h
  | some change =>
    simp only [result, Option.map_some, Option.some.injEq] at h
    exact h ▸ applyChange_communal_advances s change epoch

theorem communal_record_leaves_personal {s t : State} {epoch : Epoch} {actor : Agent}
    {sufficient : Bool} (h : step s (.recordCommunal epoch actor sufficient) = some t) :
    t.personal = s.personal := by
  simp only [step, decideChange] at h
  split at h
  · cases Option.some.inj h
    rfl
  · simp at h

theorem personal_record_uses_current_authority {s t : State}
    {key : Key} {receipt : PersonalReceipt} (h : step s (.recordPersonal key receipt) = some t) :
    key.1 = s.context.epoch ∧ s.authorized = true ∧ ∃ a, s.personal key = .pending a ∧
      receipt.bearer = a.bearer ∧ receipt.work = a.work := by
  cases entry : s.personal key with
  | pending a =>
    simp only [step, decideChange, entry] at h
    split at h
    next accepted =>
      exact ⟨accepted.1, accepted.2.1, a, rfl, accepted.2.2.1, accepted.2.2.2.1⟩
    next => simp at h
  | absent | completed | referred => simp [step, decideChange, entry] at h

/-- A trace includes refused attempts or idle turns as stuttering. -/
def Follows (trace : Trace State) : Prop :=
  ∀ n, trace (n + 1) = trace n ∨ ∃ e, step (trace n) e = some (trace (n + 1))

theorem personal_receipt_persists {trace : Trace State} (follows : Follows trace)
    (key : Key) {n : Nat} {a : Assignment} {receipt : PersonalReceipt}
    (recorded : (trace n).personal key = .completed a receipt) :
    ∀ m, (trace (n + m)).personal key = .completed a receipt := by
  intro m
  induction m with
  | zero => exact recorded
  | succ m ih =>
    rcases follows (n + m) with idle | ⟨e, moved⟩
    · exact idle.symm ▸ ih
    · exact Entry.completed_persists (personal_advances moved key) ih

theorem communal_receipt_persists {trace : Trace State} (follows : Follows trace)
    (epoch : Epoch) {n : Nat} {actor : Agent}
    (recorded : (trace n).communal epoch = .completed () actor) :
    ∀ m, (trace (n + m)).communal epoch = .completed () actor := by
  intro m
  induction m with
  | zero => exact recorded
  | succ m ih =>
    rcases follows (n + m) with idle | ⟨e, moved⟩
    · exact idle.symm ▸ ih
    · exact Entry.completed_persists (communal_advances moved epoch) ih

/-- A review turn may dispose of a pending order by its receipt, or by referral.
This is a scheduling premise about a host trace. -/
def personalService (key : Key) (before after : State) : Prop :=
  (∃ r, step before (.recordPersonal key r) = some after) ∨
    step before (.referPersonal key) = some after

theorem personal_service_disposes {key : Key} {s t : State}
    (serviced : personalService key s t) : (t.personal key).isDisposed = true := by
  rcases serviced with ⟨receipt, moved⟩ | moved
  · cases entry : s.personal key with
    | pending a =>
      simp only [step, decideChange, entry] at moved
      split at moved
      · cases Option.some.inj moved
        simp [State.applyChange, update, entry, Entry.record, Entry.isDisposed]
      · simp at moved
    | absent | completed | referred => simp [step, decideChange, entry] at moved
  · simp only [step, decideChange] at moved
    split at moved
    next ready =>
      cases Option.some.inj moved
      cases entry : s.personal key <;>
        simp_all [State.applyChange, update, Entry.refer, Entry.isPending, Entry.isDisposed]
    next => simp at moved

theorem eventual_personal_disposition {trace : Trace State} (follows : Follows trace) (key : Key)
    (fair : WeakFair trace (fun s => (s.personal key).isPending = true) (personalService key)) :
    LeadsTo trace (fun s => (s.personal key).isPending = true)
      (fun s => (s.personal key).isDisposed = true) := by
  apply leadsTo_of_fair_service fair
  · intro n active
    rcases follows n with idle | ⟨e, moved⟩
    · exact Or.inl (idle.symm ▸ active)
    · exact Entry.pending_continues (personal_advances moved key) active
  · intro n serviced
    exact personal_service_disposes serviced

end Halaqa.CrossCircle.Duties
