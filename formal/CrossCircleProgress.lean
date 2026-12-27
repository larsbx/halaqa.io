import CrossCircle

/-! An explicitly scheduled service turn for the cross-circle pilot.
A turn runs existing model events without interleaving during its preparation
and commit. The fairness assumption concerns scheduling that turn. -/

namespace Halaqa.CrossCircle

def Disposed (d : Duty) : Prop := d = .discharged ∨ d = .referred

def State.dutyAt (s : State) (epoch : Epoch) : Duty :=
  if s.epoch = epoch then s.duty
  else if epoch = .first then s.priorDuty
  else .absent

def State.ReceiptSound (s : State) : Prop :=
  (s.hasReceipt = true → s.duty = .discharged) ∧
    (s.epoch = .first → ∀ r ∈ s.receipts, r.atCommit.epoch = .first)

theorem State.hasReceipt_true {s : State} :
    s.hasReceipt = true ↔ ∃ r ∈ s.receipts, r.atCommit.epoch = s.epoch := by
  simp [State.hasReceipt, List.any_eq_true]

private theorem receiptSound_unchanged {s t : State} (sound : s.ReceiptSound)
    (epoch : t.epoch = s.epoch) (receipts : t.receipts = s.receipts)
    (duty : t.duty = s.duty ∨ s.duty ≠ .discharged) : t.ReceiptSound := by
  constructor
  · intro existsReceipt
    have seen : t.hasReceipt = s.hasReceipt := by simp [State.hasReceipt, epoch, receipts]
    have discharged := sound.1 (seen ▸ existsReceipt)
    exact duty.elim (fun same => same.trans discharged) (fun notDischarged => False.elim (notDischarged discharged))
  · simpa only [epoch, receipts] using sound.2

theorem receiptSound_step {s t : State} {event : Event} (sound : s.ReceiptSound)
    (taken : step s event = some t) : t.ReceiptSound := by
  cases event
  case commit =>
    obtain ⟨p, _, _, _, _, _, rfl⟩ := commit_requires_current_authority taken
    refine ⟨fun _ => rfl, ?_⟩
    intro epoch receipt recorded
    simp only [State.issue, List.mem_append, List.mem_singleton] at recorded
    rcases recorded with old | rfl
    · exact sound.2 epoch receipt old
    · exact epoch
  case rotate =>
    obtain ⟨oldEpoch, newEpoch, _, _, _, _, _, receipts, _⟩ :=
      rotation_requires_fresh_admission taken
    constructor
    · intro seen
      obtain ⟨receipt, recorded, atNewEpoch⟩ := State.hasReceipt_true.mp seen
      rw [receipts] at recorded
      have atOldEpoch := sound.2 oldEpoch receipt recorded
      rw [newEpoch, atOldEpoch] at atNewEpoch
      contradiction
    · simp [newEpoch]
  case openReview =>
    simp only [step] at taken
    split at taken
    next enabled =>
      cases Option.some.inj taken
      apply receiptSound_unchanged (t := { s with duty := .pending }) sound rfl rfl
      exact .inr (by simp [enabled.1])
    next => simp at taken
  case refer =>
    simp only [step] at taken
    split at taken
    next enabled =>
      cases Option.some.inj taken
      apply receiptSound_unchanged (t := { s with duty := .referred }) sound rfl rfl
      exact .inr (by simp [enabled.1])
    next => simp at taken
  all_goals
    simp only [step] at taken
    first
    | have update := Option.some.inj taken
      split at update <;> cases update <;> exact receiptSound_unchanged sound rfl rfl (.inl rfl)
    | split at taken
      · cases Option.some.inj taken
        exact receiptSound_unchanged sound rfl rfl (.inl rfl)
      · simp at taken
    | cases Option.some.inj taken
      exact receiptSound_unchanged sound rfl rfl (.inl rfl)

theorem pending_can_be_served {s : State} (sound : s.ReceiptSound) (owed : s.duty = .pending) :
    s.hasReceipt = false := by
  cases seen : s.hasReceipt
  · rfl
  · have discharged := sound.1 seen
    simp [owed] at discharged

def service (s : State) : Option State :=
  if s.authorize .summary = .permit then
    match step s (.prepare .summary) with
    | some ready => step ready .commit
    | none => none
  else step s .refer

theorem service_refines_events {s t : State} (taken : service s = some t) :
    (∃ ready, step s (.prepare .summary) = some ready ∧ step ready .commit = some t) ∨
      step s .refer = some t := by
  unfold service at taken
  split at taken
  · split at taken
    next ready prepared => exact .inl ⟨ready, prepared, taken⟩
    next => simp at taken
  · exact .inr taken

theorem service_enabled {s : State} (sound : s.ReceiptSound) (owed : s.duty = .pending) :
    ∃ t, service s = some t := by
  by_cases allowed : s.authorize .summary = .permit
  · let p : Plan := ⟨s.snapshot, .summary⟩
    let ready : State := { s with plan := some p }
    have prepared : step s (.prepare .summary) = some ready := by simp [step, owed, ready, p]
    have current : p.view = ready.snapshot := rfl
    have slot : ready.plan = some p := rfl
    have permission : ready.authorize p.act = .permit := allowed
    have fresh : ready.hasReceipt = false := pending_can_be_served sound owed
    have pending : ready.duty = .pending := owed
    have committed : step ready .commit = some (ready.issue p) := by
      simp [step, slot, pending, current, permission, fresh]
    exact ⟨ready.issue p, by simp [service, allowed, prepared, committed]⟩
  · simp [service, allowed, step, owed]

theorem service_disposes {s t : State} (taken : service s = some t) :
    t.epoch = s.epoch ∧ t.priorDuty = s.priorDuty ∧ Disposed t.duty := by
  unfold service at taken
  split at taken
  · split at taken
    next ready prepared =>
      have hp : ready = { s with plan := some ⟨s.snapshot, .summary⟩ } := by
        simp only [step] at prepared
        split at prepared
        · exact (Option.some.inj prepared).symm
        · simp at prepared
      obtain ⟨p, _, _, _, _, _, rfl⟩ := commit_requires_current_authority taken
      subst ready
      exact ⟨rfl, rfl, .inl rfl⟩
    next => simp at taken
  · simp only [step] at taken
    split at taken
    · cases Option.some.inj taken
      exact ⟨rfl, rfl, .inr rfl⟩
    · simp at taken

theorem receiptSound_service {s t : State} (sound : s.ReceiptSound)
    (taken : service s = some t) : t.ReceiptSound := by
  unfold service at taken
  split at taken
  · split at taken
    next ready prepared => exact receiptSound_step (receiptSound_step sound prepared) taken
    next => simp at taken
  · exact receiptSound_step sound taken

private theorem pending_event {s t : State} {event : Event} {epoch : Epoch}
    (taken : step s event = some t) (owed : s.dutyAt epoch = .pending) :
    t.dutyAt epoch = .pending ∨ Disposed (t.dutyAt epoch) := by
  cases event
  case commit =>
    obtain ⟨p, _, _, _, _, _, rfl⟩ := commit_requires_current_authority taken
    by_cases active : s.epoch = epoch
    · right
      exact .inl (by simp [State.dutyAt, State.issue, active])
    · left
      simpa [State.dutyAt, State.issue, active] using owed
  case refer =>
    simp only [step] at taken
    split at taken
    · cases Option.some.inj taken
      by_cases active : s.epoch = epoch
      · right
        exact .inr (by simp [State.dutyAt, active])
      · left
        simpa [State.dutyAt, active] using owed
    · simp at taken
  case openReview =>
    simp only [step] at taken
    split at taken
    · cases Option.some.inj taken
      left
      by_cases active : s.epoch = epoch
      · simp [State.dutyAt, active]
      · simpa [State.dutyAt, active] using owed
    · simp at taken
  case rotate =>
    obtain ⟨origin, destination, _, _, _, _, _, _, _⟩ :=
      rotation_requires_fresh_admission taken
    cases epoch
    case first =>
      have pending : s.duty = .pending := by simpa [State.dutyAt, origin] using owed
      right
      exact .inr (by simp [State.dutyAt, destination, rotation_refers_open_duty taken pending])
    case next => simp [State.dutyAt, origin] at owed
  all_goals
    left
    simp only [step] at taken
    first
    | have update := Option.some.inj taken
      split at update <;> cases update <;> exact owed
    | split at taken
      · cases Option.some.inj taken
        exact owed
      · simp at taken
    | cases Option.some.inj taken
      exact owed

inductive Turn
  | event (event : Event)
  | service

def doTurn (s : State) : Turn → Option State
  | .event event => step s event
  | .service => service s

structure Schedule where
  state : Nat → State
  turn : Nat → Turn
  starts : state 0 = initial
  follows : ∀ n, doTurn (state n) (turn n) = some (state (n + 1))

/-- Weak fairness of the review service. Continuous enablement on a suffix
forces a service turn somewhere on that suffix. -/
def Schedule.FairService (run : Schedule) : Prop :=
  ∀ n, (∀ m, n ≤ m → ∃ t, service (run.state m) = some t) →
    ∃ m, n ≤ m ∧ run.turn m = .service

theorem Schedule.receiptSound (run : Schedule) (n : Nat) : (run.state n).ReceiptSound := by
  induction n with
  | zero => simp [run.starts, State.ReceiptSound, initial, State.hasReceipt]
  | succ n ih =>
      have followed := run.follows n
      cases choice : run.turn n with
      | event e => exact receiptSound_step ih (by simpa [choice, doTurn] using followed)
      | service => exact receiptSound_service ih (by simpa [choice, doTurn] using followed)

private theorem pending_turn {s t : State} {turn : Turn} {epoch : Epoch}
    (taken : doTurn s turn = some t) (owed : s.dutyAt epoch = .pending) :
    t.dutyAt epoch = .pending ∨ Disposed (t.dutyAt epoch) := by
  cases turn
  case event e => exact pending_event taken owed
  case service =>
    obtain ⟨sameEpoch, samePrior, disposed⟩ := service_disposes taken
    by_cases active : s.epoch = epoch
    · right
      simpa [State.dutyAt, sameEpoch, active] using disposed
    · left
      simpa [State.dutyAt, sameEpoch, samePrior, active] using owed

private theorem pending_is_current {s : State} {epoch : Epoch}
    (old : s.priorDuty ≠ .pending) (owed : s.dutyAt epoch = .pending) :
    s.epoch = epoch ∧ s.duty = .pending := by
  by_cases active : s.epoch = epoch
  · exact ⟨active, by simpa [State.dutyAt, active] using owed⟩
  · cases epoch <;> simp_all [State.dutyAt]

private theorem step_does_not_archive_pending {s t : State} {event : Event}
    (old : s.priorDuty ≠ .pending) (taken : step s event = some t) :
    t.priorDuty ≠ .pending := by
  cases event
  case commit =>
    obtain ⟨p, _, _, _, _, _, rfl⟩ := commit_requires_current_authority taken
    exact old
  case rotate =>
    simp only [step] at taken
    split at taken
    · cases Option.some.inj taken
      simp only [State.rotate]
      split <;> simp_all
    · simp at taken
  all_goals
    simp only [step] at taken
    first
    | have update := Option.some.inj taken
      split at update <;> cases update <;> exact old
    | split at taken
      · cases Option.some.inj taken
        exact old
      · simp at taken
    | cases Option.some.inj taken
      exact old

private theorem Schedule.noArchivedPending (run : Schedule) (n : Nat) :
    (run.state n).priorDuty ≠ .pending := by
  induction n with
  | zero => simp [run.starts, initial]
  | succ n ih =>
      have followed := run.follows n
      cases choice : run.turn n with
      | event e => exact step_does_not_archive_pending ih (by simpa [choice, doTurn] using followed)
      | service =>
          have taken : service (run.state n) = some (run.state (n + 1)) := by
            simpa [choice, doTurn] using followed
          rw [(service_disposes taken).2.1]
          exact ih

theorem Schedule.eventual_disposition (run : Schedule) (fair : run.FairService)
    (n : Nat) (epoch : Epoch) (owed : (run.state n).dutyAt epoch = .pending) :
    ∃ m, n ≤ m ∧ Disposed ((run.state m).dutyAt epoch) := by
  apply Classical.byContradiction
  intro never
  have pending (k : Nat) : (run.state (n + k)).dutyAt epoch = .pending := by
    induction k with
    | zero => exact owed
    | succ k ih =>
        have progress := pending_turn (run.follows (n + k)) ih
        exact progress.resolve_right (fun disposed => never ⟨n + (k + 1), by omega, disposed⟩)
  have staysEnabled (m : Nat) (after : n ≤ m) : ∃ t, service (run.state m) = some t := by
    obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le after
    have active := pending_is_current (run.noArchivedPending (n + k)) (pending k)
    exact service_enabled (run.receiptSound (n + k)) active.2
  obtain ⟨m, after, scheduled⟩ := fair n staysEnabled
  obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le after
  have current := pending_is_current (run.noArchivedPending (n + k)) (pending k)
  have serviced : service (run.state (n + k)) = some (run.state (n + k + 1)) := by
    simpa [scheduled, doTurn] using run.follows (n + k)
  obtain ⟨sameEpoch, _, disposed⟩ := service_disposes serviced
  exact never ⟨n + k + 1, by omega, by simpa [State.dutyAt, sameEpoch, current.1] using disposed⟩

end Halaqa.CrossCircle
