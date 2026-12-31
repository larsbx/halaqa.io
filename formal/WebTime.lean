import WebSync

/-! W6 offline model. W5 attribution, cryptographic checks, the trusted
anchor, action competence, clock, and the reader's prior memory are inputs.
A tag stands for a checked body identity. Ambiguities must be held separately. -/
namespace Halaqa.WebTime
open WebSync (ReportId Seconds)

inductive Event where
  | pulse
  | publish (id : ReportId)
  | withdraw (id : ReportId)
  | replace (old next : ReportId)
  deriving DecidableEq

inductive Life where
  | unseen
  | listed
  | withdrawn
  | replaced (next : ReportId)
  deriving DecidableEq

abbrev Ledger := ReportId → Life

def legal (l : Ledger) : Event → Bool
  | .pulse => true
  | .publish i => decide (l i = .unseen)
  | .withdraw i => decide (l i = .listed)
  | .replace i j => decide (l i = .listed ∧ l j = .unseen ∧ i ≠ j)

def record (l : Ledger) (e : Event) (r : ReportId) : Life :=
  match e with
  | .pulse => l r
  | .publish i => if r = i then .listed else l r
  | .withdraw i => if r = i then .withdrawn else l r
  | .replace i j => if r = i then .replaced j else if r = j then .listed else l r

def Retired (s : Life) : Prop := s ≠ .unseen ∧ s ≠ .listed

theorem terminal (l : Ledger) (e : Event) (r : ReportId) (ok : legal l e = true)
    (stop : Retired (l r)) : record l e r = l r := by
  cases e with
  | pulse => rfl
  | publish i =>
    have h : r ≠ i := by rintro rfl; exact stop.1 (of_decide_eq_true ok)
    simp [record, h]
  | withdraw i =>
    have h : r ≠ i := by rintro rfl; exact stop.2 (of_decide_eq_true ok)
    simp [record, h]
  | replace i j =>
    simp only [legal, decide_eq_true_eq] at ok
    have hi : r ≠ i := by rintro rfl; exact stop.2 ok.1
    have hj : r ≠ j := by rintro rfl; exact stop.1 ok.2.1
    simp [record, hi, hj]

theorem replacement (l : Ledger) (i j : ReportId) (h : legal l (.replace i j) = true) :
    record l (.replace i j) i = .replaced j ∧ record l (.replace i j) j = .listed := by
  simp only [legal, decide_eq_true_eq] at h
  simp [record, Ne.symm h.2.2]

structure Tip where
  stream : Nat
  height : Nat
  tag : Nat
  issued : Nat
  untilTime : Nat
  deriving DecidableEq

structure Link where
  tip : Tip
  parent : Nat
  event : Event
  deriving DecidableEq

structure State where
  tip : Tip
  life : Ledger

def continuous (a : Tip) (b : Link) : Bool :=
  decide (b.tip.stream = a.stream ∧ b.tip.height = a.height + 1 ∧
    b.parent = a.tag ∧ a.issued ≤ b.tip.issued ∧ b.tip.issued < b.tip.untilTime)

-- The reader resolves key recognition and competence separately for each event.
structure Policy where
  recognised : Link → Bool
  competent : Link → Bool

def advance (p : Policy) (s : State) (x : Link) : Option State :=
  if continuous s.tip x && p.recognised x && p.competent x && legal s.life x.event
  then some ⟨x.tip, record s.life x.event⟩ else none

theorem step_iff (p : Policy) (s t : State) (x : Link) :
    advance p s x = some t ↔ continuous s.tip x = true ∧ p.recognised x = true ∧
      p.competent x = true ∧ legal s.life x.event = true ∧
      (⟨x.tip, record s.life x.event⟩ : State) = t := by
  unfold advance
  split <;> simp_all [and_assoc]

theorem continuity (p : Policy) (s t : State) (x : Link) (ok : advance p s x = some t) :
    t.tip.stream = s.tip.stream ∧ t.tip.height = s.tip.height + 1 ∧
    x.parent = s.tip.tag ∧ s.tip.issued ≤ t.tip.issued ∧ t.tip.issued < t.tip.untilTime := by
  obtain ⟨h, _, _, _, rfl⟩ := (step_iff ..).mp ok
  exact of_decide_eq_true h

theorem signature_insufficient (p : Policy) (s : State) (x : Link)
    (no : p.competent x = false) : advance p s x = none := by
  simp [advance, no]

def run (p : Policy) (s : State) : List Link → Option State
  | [] => some s
  | x :: xs => (advance p s x).bind (fun t => run p t xs)

theorem continued (p : Policy) (s t : State) (xs : List Link) (ok : run p s xs = some t) :
    t.tip.height = s.tip.height + xs.length ∧ t.tip.stream = s.tip.stream ∧
    s.tip.issued ≤ t.tip.issued ∧ ∀ r, Retired (s.life r) → t.life r = s.life r := by
  induction xs generalizing s with
  | nil => simp [run] at ok; subst t; simp
  | cons x xs ih =>
    cases hx : advance p s x with
    | none => simp [run, hx] at ok
    | some u =>
      have rest := ih u (by simpa [run, hx] using ok)
      obtain ⟨scope, height, _, time, _⟩ := continuity _ _ _ _ hx
      refine ⟨by rw [rest.1, height, List.length_cons]; omega,
              rest.2.1.trans scope, Nat.le_trans time rest.2.2.1, ?_⟩
      intro r stop
      have keep : u.life r = s.life r := by
        obtain ⟨_, _, _, good, rfl⟩ := (step_iff ..).mp hx
        exact terminal _ _ _ good stop
      exact (rest.2.2.2 r (keep.symm ▸ stop)).trans keep

theorem partition_replay (p : Policy) (s : State) (a b : List Link) :
    run p s (a ++ b) = (run p s a).bind (fun t => run p t b) := by
  induction a generalizing s with
  | nil => rfl
  | cons x xs ih => cases hx : advance p s x <;> simp [run, hx, ih]

theorem withdrawal_persists (p : Policy) (s u t : State) (x : Link) (xs : List Link)
    (r : ReportId) (kind : x.event = .withdraw r)
    (step : advance p s x = some u) (rest : run p u xs = some t) :
    t.life r = .withdrawn := by
  obtain ⟨_, _, _, _, rfl⟩ := (step_iff ..).mp step
  have h := (continued _ _ _ _ rest).2.2.2 r
  simpa [kind, record, Retired] using h

theorem replacement_persists (p : Policy) (s u t : State) (x : Link) (xs : List Link)
    (r n : ReportId) (kind : x.event = .replace r n)
    (step : advance p s x = some u) (rest : run p u xs = some t) :
    t.life r = .replaced n := by
  obtain ⟨_, _, _, _, rfl⟩ := (step_iff ..).mp step
  have h := (continued _ _ _ _ rest).2.2.2 r
  simpa [kind, record, Retired] using h

inductive Status where
  | rollback | fork | gap | future | stale | fresh
  deriving DecidableEq, Repr

-- floor is independently retained. 'conflict' includes earlier forks.
def check (floor head : Tip) (clockFloor : Nat) (now budget : Seconds)
    (conflict incomplete : Bool) : Status :=
  if now.value < clockFloor ∨ head.height < floor.height then .rollback
  else if conflict ∨ head.stream ≠ floor.stream ∨
      (head.height = floor.height ∧ head.tag ≠ floor.tag) then .fork
  else if incomplete then .gap
  else if now.value < head.issued then .future
  else if head.untilTime ≤ now.value ∨ head.issued + budget.value ≤ now.value then .stale
  else .fresh

theorem rollback (a b : Tip) (c : Nat) (n d : Seconds) (f g : Bool)
    (old : n.value < c ∨ b.height < a.height) : check a b c n d f g = .rollback := by
  simp [check, old]

theorem fork_hold (a b : Tip) (c : Nat) (n d : Seconds) (g : Bool) :
    check a b c n d true g ≠ .fresh := by
  simp [check]
  split <;> simp_all <;> split <;> simp_all

theorem gap_hold (a b : Tip) (c : Nat) (n d : Seconds) (f : Bool) :
    check a b c n d f true ≠ .fresh := by
  simp [check]
  split <;> simp_all <;> split <;> simp_all

theorem fresh_bounds (a b : Tip) (c : Nat) (n d : Seconds) (f g : Bool)
    (ok : check a b c n d f g = .fresh) :
    c ≤ n.value ∧ a.height ≤ b.height ∧ b.issued ≤ n.value ∧
    n.value < b.untilTime ∧ n.value < b.issued + d.value := by
  unfold check at ok
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  rename_i t _ _ early expiry
  exact ⟨Nat.le_of_not_lt (fun h => t (.inl h)), Nat.le_of_not_lt (fun h => t (.inr h)),
    Nat.le_of_not_lt early, Nat.lt_of_not_ge (fun h => expiry (.inl h)),
    Nat.lt_of_not_ge (fun h => expiry (.inr h))⟩

theorem replay_cannot_refresh (a b : Tip) (c : Nat) (n d : Seconds) (f g : Bool)
    (expired : b.untilTime ≤ n.value ∨ b.issued + d.value ≤ n.value) :
    check a b c n d f g ≠ .fresh := by
  intro ok
  obtain ⟨_, _, _, e, h⟩ := fresh_bounds _ _ _ _ _ _ _ ok
  exact expired.elim (Nat.not_le_of_lt e) (Nat.not_le_of_lt h)

def candidate (status : Status) (s : State) (w5 : ReportId → Prop) (r : ReportId) :=
  status = .fresh ∧ s.life r = .listed ∧ w5 r

theorem still_needs_w5 (st : Status) (s : State) (w5 : ReportId → Prop) (r : ReportId)
    (h : candidate st s w5 r) : w5 r := h.2.2

theorem no_retired_candidate (st : Status) (s : State) (w5 : ReportId → Prop) (r : ReportId)
    (stop : Retired (s.life r)) : ¬ candidate st s w5 r := fun h => stop.2 h.2.1

-- A reader can have a recent head while a remote partition has a withdrawal.
theorem unseen_withdrawal :
    ∃ (p : Policy) (s t : State) (x : Link) (r : ReportId),
      check s.tip s.tip 10 ⟨11⟩ ⟨4⟩ false false = .fresh ∧
      candidate .fresh s (fun _ => True) r ∧ advance p s x = some t ∧ t.life r = .withdrawn := by
  let i : ReportId := .individual [1]
  let s : State := ⟨⟨1, 1, 10, 10, 20⟩, fun _ => .listed⟩
  let x : Link := ⟨⟨1, 2, 11, 11, 20⟩, 10, .withdraw i⟩
  exact ⟨⟨fun _ => true, fun _ => true⟩, s, ⟨x.tip, record s.life x.event⟩, x, i,
    rfl, ⟨rfl,rfl,trivial⟩, rfl, rfl⟩

-- An input witness must be retained independently of the database it checks.
structure Memory where
  tip : Tip
  clock : Nat
  seen : List Nat
  denied : List Nat

def covers (stored witness : Memory) : Prop :=
  stored.tip.stream = witness.tip.stream ∧ witness.clock ≤ stored.clock ∧
  witness.tip.height ≤ stored.tip.height ∧
  (witness.tip.height = stored.tip.height → witness.tip.tag = stored.tip.tag) ∧
  (∀ i ∈ witness.seen, i ∈ stored.seen) ∧ (∀ k ∈ witness.denied, k ∈ stored.denied)

theorem lost_history (s w : Memory)
    (lost : s.clock < w.clock ∨ s.tip.height < w.tip.height ∨
      (∃ i ∈ w.seen, i ∉ s.seen) ∨ (∃ k ∈ w.denied, k ∉ s.denied)) :
    ¬ covers s w := by
  rintro ⟨_, hc, hh, _, hs, hd⟩
  rcases lost with h | h | ⟨i, hi, no⟩ | ⟨k, hk, no⟩
  · exact Nat.not_lt_of_ge hc h
  · exact Nat.not_lt_of_ge hh h
  · exact no (hs i hi)
  · exact no (hd k hk)

theorem substituted_head (s w : Memory) (same : w.tip.height = s.tip.height)
    (diff : w.tip.tag ≠ s.tip.tag) : ¬ covers s w :=
  fun h => diff (h.2.2.2.1 same)

-- Appending a validated suffix can only raise the reader's floors.
def remember (m : Memory) (t : Tip) (now : Nat) (tags keys : List Nat) : Memory :=
  ⟨t, max m.clock now, tags ++ m.seen, keys ++ m.denied⟩

theorem floor_preserved (m : Memory) (s t : State) (xs : List Link) (p : Policy)
    (base : m.tip = s.tip) (ok : run p s xs = some t) (now : Nat) (tags keys : List Nat) :
    covers (remember m t.tip now tags keys) m := by
  obtain ⟨h, same, _, _⟩ := continued _ _ _ _ ok
  refine ⟨same.trans (congrArg Tip.stream base.symm), Nat.le_max_left .., ?_, ?_, ?_, ?_⟩
  · simp [remember, base, h]
  · simp only [remember, base]
    intro he
    have hz : xs.length = 0 := by omega
    have hn : xs = [] := List.eq_nil_of_length_eq_zero hz
    simp [hn, run] at ok
    rw [ok]
  · exact fun i hi => List.mem_append_right _ hi
  · exact fun i hi => List.mem_append_right _ hi

abbrev Evidence := Link → Prop

def Fork (pool : Evidence) : Prop :=
  ∃ a b, pool a ∧ pool b ∧ a.tip.stream = b.tip.stream ∧
    a.tip.height = b.tip.height ∧ a ≠ b

theorem fork_survives_repair (a b : Evidence) (h : Fork a) :
    Fork (fun x => a x ∨ b x) := by
  obtain ⟨x,y,l,r,rest⟩ := h
  exact ⟨x,y,.inl l,.inl r,rest⟩

-- A usable projection needs the *whole* observed suffix in a single replay.
-- Its base is a previously checked prefix. Earlier forks are checked separately.
def Ready (p : Policy) (base t : State) (pool : Evidence) (clock : Nat)
    (now budget : Seconds) (w5 : ReportId → Prop) (r : ReportId) : Prop :=
  ¬ Fork pool ∧ (∃ xs, (∀ x, pool x ↔ x ∈ xs) ∧ run p base xs = some t) ∧
    candidate (check base.tip t.tip clock now budget false false) t w5 r

theorem partition_safety (p : Policy) (s t : State) (pool : Evidence)
    (clock : Nat) (now budget : Seconds) (w5 : ReportId → Prop) (r : ReportId)
    (ok : Ready p s t pool clock now budget w5 r) :
    ¬ Fork pool ∧ s.tip.height ≤ t.tip.height ∧ now.value < t.tip.untilTime ∧
    now.value < t.tip.issued + budget.value ∧ ¬ Retired (s.life r) ∧ w5 r := by
  obtain ⟨no, ⟨xs, _, ran⟩, fresh, active, seen⟩ := ok
  obtain ⟨_, h, _, e, d⟩ := fresh_bounds _ _ _ _ _ _ _ fresh
  exact ⟨no,h,e,d,fun stop => stop.2 (((continued _ _ _ _ ran).2.2.2 r stop).symm.trans active),seen⟩

theorem missing_successor (p : Policy) (s t : State) (pool : Evidence)
    (higher : ∃ x, pool x) (gap : ∀ x, pool x → x.tip.height ≠ s.tip.height + 1)
    (clock : Nat) (now budget : Seconds) (w5 : ReportId → Prop) (r : ReportId) :
    ¬ Ready p s t pool clock now budget w5 r := by
  rintro ⟨_, ⟨xs, allSeen, ok⟩, _⟩
  cases xs with
  | nil =>
    obtain ⟨x,hx⟩ := higher
    exact List.not_mem_nil ((allSeen x).mp hx)
  | cons x xs =>
    cases hx : advance p s x with
    | none => simp [run, hx] at ok
    | some u =>
      have step := (continuity _ _ _ _ hx).2.1
      obtain ⟨_, _, _, _, rfl⟩ := (step_iff ..).mp hx
      exact gap x ((allSeen x).mpr (by simp)) step

-- Preserve the prior lifecycle when a competing history is held.
def commitPrefix (prior proposed : State) (hold : Bool) : State :=
  if hold || proposed.tip.height ≤ prior.tip.height then prior else proposed

theorem hold_preserves_history (prior proposed : State) :
    commitPrefix prior proposed true = prior := rfl

theorem no_downgrade (prior proposed : State) (hold : Bool) :
    prior.tip.height ≤ (commitPrefix prior proposed hold).tip.height := by
  unfold commitPrefix
  split
  · exact Nat.le_refl _
  · rename_i h
    simp at h
    exact Nat.le_of_lt h.2

theorem fork_after_partition (p : Policy) (s t : State) (a b : Evidence) (x y : Link)
    (hx : a x) (hy : b y) (scope : x.tip.stream = y.tip.stream)
    (same : x.tip.height = y.tip.height) (diff : x ≠ y)
    (clock : Nat) (now budget : Seconds) (w5 : ReportId → Prop) (r : ReportId) :
    ¬ Ready p s t (fun z => a z ∨ b z) clock now budget w5 r :=
  fun ok => ok.1 ⟨x, y, .inl hx, .inr hy, scope, same, diff⟩

-- Instantiate the W5 predicate with exact scoped, currently visible reports.
def fromW5 (l : WebSync.Local) (store : WebSync.Store) (history : WebSync.History)
    (scope : WebSync.Report → Prop) (i : ReportId) : Prop :=
  ∃ r, scope r ∧ r.id = i ∧ WebSync.visible l store history r

theorem replacement_needs_own_copy (l : WebSync.Local) (store : WebSync.Store)
    (history : WebSync.History) (scope : WebSync.Report → Prop) (i : ReportId)
    (s : State) (st : Status) (ok : candidate st s (fromW5 l store history scope) i) :
    ∃ x, store x ∧ scope (WebSync.report x) ∧ (WebSync.report x).id = i ∧
      WebSync.recognises l x := by
  obtain ⟨r, hs, hi, ⟨x,hx,hr,recognised⟩, _⟩ := ok.2.2
  exact ⟨x, hx, hr.symm ▸ hs, hr.symm ▸ hi, recognised⟩

end Halaqa.WebTime
