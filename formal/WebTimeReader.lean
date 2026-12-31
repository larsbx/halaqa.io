import WebTime

/-! W6 reader for a complete local snapshot. The input is the union of
previously observed and currently supported bodies in one journal. A body
may have several signed copies. Policy and W5 support are resolved locally.
No supplied tip or remote verdict can supply time or lifecycle data. -/
namespace Halaqa.WebTime.Reader
open WebSync (ReportId Seconds)

structure Context where
  stream : Nat
  anchor : Nat
  prior : State
  clock : Nat
  now : Seconds
  budget : Seconds
  advertised : Option Nat
  policy : Policy
  visible : ReportId → Bool

def root (c : Context) : State :=
  ⟨⟨c.stream, 0, c.anchor, 0, 0⟩, fun _ => .unseen⟩

/-- The previous tip must still be in this snapshot. Scan *all* heights,
including those beyond a gap. Reject inconsistent identity assignments. -/
def Coherent (c : Context) (xs : List Link) : Prop :=
  (c.prior.tip = (root c).tip ∨ ∃ x ∈ xs, x.tip = c.prior.tip) ∧
  ∀ x ∈ xs, x.tip.stream = c.stream ∧ x.tip.tag ≠ c.anchor ∧
    ∀ y ∈ xs, x.tip.height = y.tip.height ∨ x.tip.tag = y.tip.tag → x = y

instance (c : Context) (xs : List Link) : Decidable (Coherent c xs) := by
  unfold Coherent
  infer_instance

private def dedup : List Link → List Link
  | [] => []
  | x :: xs => if x ∈ xs then dedup xs else x :: dedup xs

private theorem mem_dedup (x : Link) (xs : List Link) : x ∈ dedup xs ↔ x ∈ xs := by
  induction xs with
  | nil => simp [dedup]
  | cons y ys ih =>
    simp only [dedup]
    split
    · rename_i h
      rw [ih, List.mem_cons]
      exact ⟨Or.inr, fun p => p.elim (fun e => e.symm ▸ h) id⟩
    · simp [ih]

private theorem nodup (xs : List Link) : (dedup xs).Nodup := by
  induction xs with
  | nil => simp [dedup]
  | cons x xs ih =>
    simp only [dedup]
    split <;> simp_all [mem_dedup]

private def le (x y : Link) := decide (x.tip.height ≤ y.tip.height)
def ordered (xs : List Link) := (dedup xs).mergeSort le

theorem mem_ordered (x : Link) (xs : List Link) : x ∈ ordered xs ↔ x ∈ xs := by
  rw [ordered, List.mem_mergeSort, mem_dedup]

private theorem sorted (xs : List Link) :
    (ordered xs).Pairwise (fun x y => x.tip.height ≤ y.tip.height) := by
  have h := List.pairwise_mergeSort (le := le)
    (by simp [le]; exact fun _ _ _ => Nat.le_trans)
    (by simp [le]; exact fun _ _ => Nat.le_total ..) (dedup xs)
  simpa [ordered, le] using h

-- Compare the two least heights directly. This only needs decidable
-- equality of links and antisymmetry within this snapshot.
private theorem sorted_unique (as bs : List Link) (da : as.Nodup) (db : bs.Nodup)
    (sa : as.Pairwise (fun x y => x.tip.height ≤ y.tip.height))
    (sb : bs.Pairwise (fun x y => x.tip.height ≤ y.tip.height))
    (same : ∀ x, x ∈ as ↔ x ∈ bs)
    (unique : ∀ x ∈ as, ∀ y ∈ bs, x.tip.height = y.tip.height → x = y) : as = bs := by
  induction as generalizing bs with
  | nil =>
    cases bs with
    | nil => rfl
    | cons b bs => simp at same; exact False.elim ((same b).1 rfl)
  | cons a as ih =>
    cases bs with
    | nil => simp at same; exact False.elim ((same a).1 rfl)
    | cons b bs =>
      obtain ⟨ha,saTail⟩ := List.pairwise_cons.mp sa
      obtain ⟨hb,sbTail⟩ := List.pairwise_cons.mp sb
      have eq : a = b := by
        apply unique a (by simp) b (by simp)
        apply Nat.le_antisymm
        · rcases List.mem_cons.mp ((same b).mpr (by simp)) with e | h
          · simp [e]
          · exact ha _ h
        · rcases List.mem_cons.mp ((same a).mp (by simp)) with e | h
          · simp [e]
          · exact hb _ h
      subst b
      obtain ⟨na,da⟩ := List.nodup_cons.mp da
      obtain ⟨nb,db⟩ := List.nodup_cons.mp db
      congr 1
      apply ih bs da db saTail sbTail
      · intro x
        by_cases e : x = a
        · simp [e, na, nb]
        · simpa [e] using same x
      · exact fun x hx y hy => unique x (by simp [hx]) y (by simp [hy])

private theorem canonical {c : Context} {xs ys : List Link} (ok : Coherent c xs)
    (same : ∀ x, x ∈ xs ↔ x ∈ ys) (nd : ys.Nodup)
    (ord : ys.Pairwise (fun x y => x.tip.height ≤ y.tip.height)) : ordered xs = ys := by
  have d : (ordered xs).Nodup := (List.mergeSort_perm _ le).nodup_iff.mpr (nodup xs)
  apply sorted_unique _ _ d nd (sorted xs) ord (fun x => (mem_ordered x xs).trans (same x))
  intro x hx y hy e
  exact (ok.2 x ((mem_ordered ..).mp hx)).2.2 y ((same y).mpr hy)
    (.inl e)

private theorem run_order {p : Policy} {s t : State} {xs : List Link}
    (h : run p s xs = some t) :
    (∀ x ∈ xs, s.tip.height < x.tip.height) ∧
      xs.Pairwise (fun x y => x.tip.height < y.tip.height) := by
  induction xs generalizing s with
  | nil => simp
  | cons x xs ih =>
    cases step : advance p s x with
    | none => simp [run, step] at h
    | some u =>
      obtain ⟨after, rest⟩ := ih (s := u) (by simpa [run, step] using h)
      have height := (continuity _ _ _ _ step).2.1
      obtain ⟨_,_,_,_,rfl⟩ := (step_iff ..).mp step
      refine ⟨?_, List.pairwise_cons.mpr ⟨after, rest⟩⟩
      change x.tip.height = _ at height
      intro y hy
      rcases List.mem_cons.mp hy with rfl | hy
      · omega
      · exact Nat.lt_trans (by show s.tip.height < x.tip.height; omega) (after y hy)

theorem canonical_run (c : Context) (xs ys : List Link) (t : State)
    (ok : Coherent c xs) (same : ∀ x, x ∈ xs ↔ x ∈ ys)
    (h : run c.policy (root c) ys = some t) : ordered xs = ys := by
  have ord := (run_order h).2
  exact canonical ok same (ord.imp (fun {_ _} lt e => by subst e; exact Nat.lt_irrefl _ lt))
    (ord.imp (fun lt => Nat.le_of_lt lt))

inductive Cause where
  | gap | future | fork
  deriving DecidableEq

inductive Scan where
  | done (s : State)
  | stop (reason : Cause) (last : State)

/-- Replay only the contiguous prefix whose issuance time has arrived. -/
def scan (p : Policy) (bound : Nat) (s : State) : List Link → Scan
  | [] => .done s
  | x :: xs =>
    if x.tip.height ≠ s.tip.height + 1 then .stop .gap s
    else if !continuous s.tip x then .stop .fork s
    else if bound < x.tip.issued then .stop .future s
    else match advance p s x with
      | none => .stop .fork s
      | some u => scan p bound u xs

theorem scan_iff (p : Policy) (bound : Nat) (s t : State) (xs : List Link)
    (start : s.tip.issued ≤ bound) :
    scan p bound s xs = .done t ↔ run p s xs = some t ∧ t.tip.issued ≤ bound := by
  induction xs generalizing s with
  | nil => simp [scan, run]; rintro rfl; exact start
  | cons x xs ih =>
    cases step : advance p s x with
    | none => simp only [scan, run, step]; split <;> simp_all <;> split <;> simp_all <;> split <;> simp_all
    | some u =>
      obtain ⟨cont,_,_,_,eq⟩ := (step_iff ..).mp step
      have hh := (continuity _ _ _ _ step).2.1
      subst u
      change x.tip.height = _ at hh
      by_cases early : bound < x.tip.issued
      · simp [scan, hh, cont, early, run, step]
        intro h
        exact Nat.lt_of_lt_of_le early (continued _ _ _ _ h).2.2.1
      · simpa [scan, hh, cont, early, run, step] using
          ih (⟨x.tip, record s.life x.event⟩ : State) (Nat.le_of_not_lt early)


inductive Hold where
  | missing | rollback | fork | gap | future | stale | unknownHead | unrecognised
  deriving DecidableEq

structure Reading where
  state : State
  hold : Option Hold
  visible : ReportId → Bool

def Reading.offers (out : Reading) (r : ReportId) : Bool :=
  decide (out.hold = none ∧ out.state.life r = .listed ∧ out.visible r = true)

def Supported (c : Context) (xs : List Link) : Prop :=
  ∀ x ∈ xs, c.policy.recognised x = true ∧ c.policy.competent x = true

instance (c : Context) (xs : List Link) : Decidable (Supported c xs) := by
  unfold Supported
  infer_instance

/-- The advertised value is a tag, never a tip. An absent advertisement
means evaluate the local head. No clock or lifecycle comes from the peer. -/
def claims (c : Context) (t : State) : Prop :=
  c.advertised = none ∨ c.advertised = some t.tip.tag

instance (c : Context) (t : State) : Decidable (claims c t) := by
  unfold claims
  infer_instance

def behind (c : Context) (xs : List Link) (h : Nat) : Bool :=
  match c.advertised with
  | none => false
  | some tag => decide (tag = c.anchor ∧ 0 < h) ||
      xs.any (fun x => decide (x.tip.tag = tag ∧ x.tip.height < h))

private def reject (c : Context) (xs : List Link) (s : State) (reason : Hold) : Reading :=
  ⟨s, some (if c.now.value < c.clock || behind c xs s.tip.height then .rollback else reason), c.visible⟩

private def partialRead (c : Context) (xs : List Link) (s : State) (reason : Hold) : Reading :=
  let kept := commitPrefix c.prior s false
  let unknown := c.advertised.any (fun tag => !xs.any (fun x => x.tip.tag == tag))
  reject c xs kept (if unknown then .unknownHead else reason)

private def finish (c : Context) (xs : List Link) (t : State) : Reading :=
  if t.tip.height < c.prior.tip.height then reject c xs c.prior .rollback
  else if c.now.value < c.clock then reject c xs t .rollback
  else if ¬ claims c t then reject c xs t .unknownHead
  else if t.tip.height = 0 then
    reject c xs t (if c.advertised.isSome then .unknownHead else .missing)
  else if t.tip.untilTime ≤ c.now.value ∨ t.tip.issued + c.budget.value ≤ c.now.value then
    reject c xs t .stale
  else ⟨t, none, c.visible⟩

private def readScan (c : Context) (xs : List Link) : Scan → Reading
  | .stop .fork _ => reject c xs c.prior .fork
  | .stop .gap t => partialRead c xs t .gap
  | .stop .future t => partialRead c xs t .future
  | .done t => finish c xs t

/-- Preserve a structural fork diagnostic when support is later lost.
Only the reason is used. This replay cannot commit or offer anything. -/
private def unsupportedReason (c : Context) (history : List Link) : Hold :=
  match scan ⟨fun _ => true, fun _ => true⟩ c.now.value (root c) history with
  | .stop .fork _ => .fork
  | _ => .unrecognised

def observe (c : Context) (xs : List Link) : Reading :=
  if ¬ Coherent c xs then reject c xs c.prior .fork
  else if ¬ Supported c xs then reject c xs c.prior (unsupportedReason c (ordered xs))
  else readScan c (ordered xs) (scan c.policy c.now.value (root c) (ordered xs))

/-- Independent of the sorting and scanning algorithms. Some ordering of
exactly these bodies must replay from the anchor through the retained tip.
No caller-supplied freshness, gap, conflict or selected-ledger flags. -/
def ReadyStar (c : Context) (xs : List Link) (r : ReportId) : Prop :=
  Coherent c xs ∧
  ∃ ys t, (∀ x, x ∈ xs ↔ x ∈ ys) ∧ run c.policy (root c) ys = some t ∧
    c.prior.tip.height ≤ t.tip.height ∧ 0 < t.tip.height ∧
    c.clock ≤ c.now.value ∧ t.tip.issued ≤ c.now.value ∧
    c.now.value < t.tip.untilTime ∧ c.now.value < t.tip.issued + c.budget.value ∧
    claims c t ∧ t.life r = .listed ∧ c.visible r = true

private theorem run_supported (c : Context) (s t : State) (ys : List Link)
    (h : run c.policy s ys = some t) : Supported c ys := by
  induction ys generalizing s with
  | nil => simp [Supported]
  | cons y ys ih =>
    cases st : advance c.policy s y with
    | none => simp [run, st] at h
    | some u =>
      have rest := ih u (by simpa [run, st] using h)
      obtain ⟨_, a, b, _⟩ := (step_iff ..).mp st
      intro x hx
      rcases List.mem_cons.mp hx with rfl | hx
      · exact ⟨a,b⟩
      · exact rest x hx

private theorem finish_iff (c : Context) (xs : List Link) (t : State) (r : ReportId) :
    (finish c xs t).offers r = true ↔
    c.prior.tip.height ≤ t.tip.height ∧ 0 < t.tip.height ∧ c.clock ≤ c.now.value ∧
    c.now.value < t.tip.untilTime ∧ c.now.value < t.tip.issued + c.budget.value ∧
    claims c t ∧ t.life r = .listed ∧ c.visible r = true := by
  unfold finish
  split
  · rename_i h; simp [Reading.offers, reject, Nat.not_le_of_lt h]
  split
  · rename_i h; simp [Reading.offers, reject, Nat.not_le_of_lt h]
  split
  · rename_i h; simp [Reading.offers, reject, h]
  split
  · rename_i h; simp [Reading.offers, reject, h]
  split
  · rename_i h
    rcases h with h | h <;> simp [Reading.offers, reject, Nat.not_lt_of_ge h]
  · rename_i h₁ h₂ h₃ h₄ h₅
    simp [Reading.offers, Nat.le_of_not_lt h₁, Nat.le_of_not_lt h₂, Decidable.of_not_not h₃,
      Nat.pos_of_ne_zero h₄, Nat.lt_of_not_ge (fun h => h₅ (.inl h)),
      Nat.lt_of_not_ge (fun h => h₅ (.inr h))]

theorem sound (c : Context) (xs : List Link) (r : ReportId)
    (ok : (observe c xs).offers r = true) : ReadyStar c xs r := by
  unfold observe at ok
  split at ok
  · simp [reject, Reading.offers] at ok
  rename_i clean
  split at ok
  · simp [reject, Reading.offers] at ok
  cases h : scan c.policy c.now.value (root c) (ordered xs) with
  | stop cause t =>
    cases cause <;> simp [h, readScan, partialRead, reject, Reading.offers] at ok
  | done t =>
    rw [h, readScan, finish_iff] at ok
    obtain ⟨height, pos, clock, expiry, age, head, active, visible⟩ := ok
    obtain ⟨ran, issued⟩ := (scan_iff _ _ _ _ _ (Nat.zero_le _)).mp h
    exact ⟨Decidable.of_not_not clean, ordered xs, t, fun x => (mem_ordered x xs).symm,
      ran, height, pos, clock, issued, expiry, age, head, active, visible⟩

theorem complete (c : Context) (xs : List Link) (r : ReportId)
    (ok : ReadyStar c xs r) : (observe c xs).offers r = true := by
  obtain ⟨clean, ys, t, same, ran, height, pos, clock, issued, expiry, age, head, active, visible⟩ := ok
  have support : Supported c xs := fun x hx => run_supported c _ _ _ ran x ((same x).mp hx)
  have done := (scan_iff c.policy c.now.value (root c) t ys (Nat.zero_le _)).mpr ⟨ran, issued⟩
  rw [observe, ite_eq_right (not_not_intro clean), ite_eq_right (not_not_intro support),
      canonical_run c xs ys t clean same ran, done, readScan, finish_iff]
  exact ⟨height, pos, clock, expiry, age, head, active, visible⟩

theorem offers_iff (c : Context) (xs : List Link) (r : ReportId) :
    (observe c xs).offers r = true ↔ ReadyStar c xs r :=
  ⟨sound c xs r, complete c xs r⟩


/-- Same snapshot, including pending evidence, prior observation and policy.
No order or multiplicity hypothesis on deliveries. -/
theorem reconstruction (c : Context) (xs ys : List Link)
    (same : ∀ x, x ∈ xs ↔ x ∈ ys) : observe c xs = observe c ys := by
  have co : Coherent c xs ↔ Coherent c ys := by simp only [Coherent, same]
  have su : Supported c xs ↔ Supported c ys := by simp only [Supported, same]
  have rej : ∀ h, reject c xs c.prior h = reject c ys c.prior h := by
    intro h
    have e : behind c xs c.prior.tip.height = behind c ys c.prior.tip.height := by
      apply Bool.eq_iff_iff.mpr
      unfold behind
      cases c.advertised <;> simp only [Bool.or_eq_true, List.any_eq_true, same]
    simp only [reject, e]
  by_cases clean : Coherent c xs
  · have canon : ordered xs = ordered ys := by
      apply canonical clean
      · exact fun x => (same x).trans (mem_ordered x ys).symm
      · exact (List.mergeSort_perm _ le).nodup_iff.mpr (nodup ys)
      · exact sorted ys
    by_cases supported : Supported c xs
    · simp [observe, clean, co.mp clean, supported, su.mp supported, canon]
    · simpa [observe, clean, co.mp clean, supported, mt su.mpr supported, canon] using
        rej (unsupportedReason c (ordered ys))
  · simpa [observe, clean, mt co.mpr clean] using rej .fork

theorem delivery_perm (c : Context) {xs ys : List Link} (p : xs.Perm ys) :
    observe c xs = observe c ys :=
  reconstruction c xs ys (fun _ => p.mem_iff)

theorem retry (c : Context) (xs : List Link) : observe c (xs ++ xs) = observe c xs :=
  reconstruction _ _ _ (by simp)

/-- Two successful enumerations of the same complete evidence have the
same sequence, hence the same ledger and issuance time. -/
theorem unique_replay (c : Context) (xs ys zs : List Link) (s t : State)
    (ok : Coherent c xs) (a : ∀ x, x ∈ xs ↔ x ∈ ys) (b : ∀ x, x ∈ xs ↔ x ∈ zs)
    (left : run c.policy (root c) ys = some s) (right : run c.policy (root c) zs = some t) :
    ys = zs ∧ s = t := by
  have eq := (canonical_run c xs ys s ok a left).symm.trans (canonical_run c xs zs t ok b right)
  subst zs
  exact ⟨rfl, Option.some.inj (left.symm.trans right)⟩

/-- The exact ledger used for eligibility was obtained by replay, and
the advertised tag (if present) identifies that very ledger's tip. -/
theorem bound_head (c : Context) (xs : List Link) (r : ReportId)
    (ok : (observe c xs).offers r = true) :
    run c.policy (root c) (ordered xs) = some (observe c xs).state ∧
    claims c (observe c xs).state ∧ (observe c xs).state.tip.issued ≤ c.now.value := by
  obtain ⟨clean, ys, t, same, ran, height, pos, clock, issued, expiry, age, head, _, _⟩ :=
    sound c xs r ok
  have support : Supported c xs := fun x hx => run_supported c _ _ _ ran x ((same x).mp hx)
  have done := (scan_iff c.policy c.now.value (root c) t ys (Nat.zero_le _)).mpr ⟨ran, issued⟩
  simp [observe, clean, support, canonical_run c xs ys t clean same ran, done, readScan,
    finish, Nat.not_lt_of_ge height, Nat.not_lt_of_ge clock, head, Nat.ne_of_gt pos,
    Nat.not_le_of_lt expiry, Nat.not_le_of_lt age, ran, issued]

theorem fork_anywhere (c : Context) (xs : List Link) (a b : Link)
    (ha : a ∈ xs) (hb : b ∈ xs) (height : a.tip.height = b.tip.height) (diff : a ≠ b) :
    observe c xs = reject c xs c.prior .fork := by
  have bad : ¬ Coherent c xs := fun h => diff ((h.2 a ha).2.2 b hb (.inl height))
  simp [observe, bad]

theorem refines_ready (c : Context) (xs : List Link) (r : ReportId)
    (ok : (observe c xs).offers r = true) :
    Ready c.policy (root c) (observe c xs).state (fun x => x ∈ xs)
      c.clock c.now c.budget (fun i => c.visible i = true) r := by
  obtain ⟨clean, ys, t, same, ran, _, pos, clock, issued, expiry, age, _, active, visible⟩ :=
    sound c xs r ok
  have eq := (unique_replay c xs ys _ t _ clean same (fun x => (mem_ordered x xs).symm)
    ran (bound_head c xs r ok).1).2
  rw [← eq]
  have stream := (continued _ _ _ _ ran).2.1
  refine ⟨?_, ⟨ys, same, ran⟩, ?_, active, visible⟩
  · rintro ⟨a,b,ha,hb,_,e,d⟩
    exact d ((clean.2 a ha).2.2 b hb (.inl e))
  · simp [check, stream, root, Nat.not_lt_of_ge clock, Nat.ne_of_gt pos,
      Nat.not_lt_of_ge issued, Nat.not_le_of_lt expiry, Nat.not_le_of_lt age]

private theorem last_link (p : Policy) (s t : State) (xs : List Link)
    (h : run p s xs = some t) : t.tip = s.tip ∨ ∃ x ∈ xs, x.tip = t.tip := by
  induction xs generalizing s with
  | nil => simp [run] at h; subst t; exact .inl rfl
  | cons x xs ih =>
    cases st : advance p s x with
    | none => simp [run, st] at h
    | some u =>
      have rest := ih u (by simpa [run, st] using h)
      obtain ⟨_, _, _, _, rfl⟩ := (step_iff ..).mp st
      right
      rcases rest with e | ⟨y, hy, e⟩
      · exact ⟨x, by simp, e.symm⟩
      · exact ⟨y, List.mem_cons_of_mem _ hy, e⟩

theorem advertised_member (c : Context) (xs : List Link) (r : ReportId) (tag : Nat)
    (claim : c.advertised = some tag) (ok : (observe c xs).offers r = true) :
    ∃ x ∈ xs, x.tip = (observe c xs).state.tip ∧ x.tip.tag = tag := by
  obtain ⟨clean, ys, t, same, ran, _, pos, _⟩ := sound c xs r ok
  obtain ⟨replay, head, _⟩ := bound_head c xs r ok
  have eq := (unique_replay c xs ys _ t _ clean same (fun x => (mem_ordered x xs).symm)
    ran replay).2
  rw [← eq] at head ⊢
  rcases last_link _ _ _ _ ran with e | ⟨x, hx, e⟩
  · simp [e, root] at pos
  · exact ⟨x, (same x).mpr hx, e, by rw [e]; simpa [claims, claim, eq_comm] using head⟩

def Scan.last : Scan → State
  | .done s | .stop _ s => s

theorem scan_due (p : Policy) (bound : Nat) (s : State) (xs : List Link)
    (start : s.tip.issued ≤ bound) : (scan p bound s xs).last.tip.issued ≤ bound := by
  induction xs generalizing s with
  | nil => exact start
  | cons x xs ih =>
    rw [scan]
    split
    · exact start
    split
    · exact start
    split
    · exact start
    rename_i due
    cases h : advance p s x with
    | none => exact start
    | some u =>
      obtain ⟨_, _, _, _, rfl⟩ := (step_iff ..).mp h
      exact ih _ (Nat.le_of_not_lt due)

/-- A partial observation may keep history. Every *advance*, even before
a gap or a future checkpoint, is bounded by the current clock. -/
theorem no_future_commit (c : Context) (xs : List Link)
    (grew : c.prior.tip.height < (observe c xs).state.tip.height) :
    (observe c xs).state.tip.issued ≤ c.now.value := by
  have due := scan_due c.policy c.now.value (root c) (ordered xs) (Nat.zero_le _)
  revert grew
  unfold observe
  split
  · exact fun h => absurd h (Nat.lt_irrefl _)
  split
  · exact fun h => absurd h (Nat.lt_irrefl _)
  cases h : scan c.policy c.now.value (root c) (ordered xs) with
  | done t =>
    rw [h] at due
    simp only [readScan, finish]
    split
    · exact fun lt => absurd lt (Nat.lt_irrefl _)
    repeat' first | exact fun _ => due | split
  | stop reason t =>
    rw [h] at due
    cases reason <;> simp only [readScan, partialRead, reject, commitPrefix]
    all_goals first
      | exact fun lt => absurd lt (Nat.lt_irrefl _)
      | split
        · exact fun lt => absurd lt (Nat.lt_irrefl _)
        · exact fun _ => due

end Halaqa.WebTime.Reader
