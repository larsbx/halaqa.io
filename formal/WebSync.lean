import WebPublisher
import WebReportAuth

/-! Proposed W5. Each row is a verified copy. A release row requires verification
of the entire pair before projection. Codecs, signature checks and permission
to exchange the fixed slice are external. No assumed digest injectivity. -/
namespace Halaqa.WebSync
open WebReportAuth (Bytes Scope Body Copy Codec Pin)

structure Seconds where
  value : Nat
structure Milliseconds where
  value : Nat
structure RawKey where
  bytes : Bytes
structure SpkiFingerprint where
  label : Nat

inductive ReportId where
  | individual (id : Bytes)
  | release (publisher epoch : Nat) (manifest w2 : Bytes)
  deriving DecidableEq

inductive CopyId where
  | individual (id : Bytes)
  | release (pair : Bytes) (position : Nat)
  deriving DecidableEq

inductive Report where
  | individual (id : Bytes) (body : Body)
  | release (publisher epoch : Nat) (manifest w2 manifestWire : Bytes)
  deriving DecidableEq

def Report.id : Report → ReportId
  | .individual i _ => .individual i
  | .release p e m w _ => .release p e m w

inductive Signed where
  | individual (rid cid wire : Bytes) (copy : Copy)
  | release (publisher epoch : Nat) (manifest w2 manifestWire detached pair : Bytes)
      (position : Nat) (key : SpkiFingerprint) (verified : Prop)

def report : Signed → Report
  | .individual i _ _ c => .individual i c.body
  | .release p e m w raw .. => .release p e m w raw

def copyId : Signed → CopyId
  | .individual _ i .. => .individual i
  | .release _ _ _ _ _ _ i n .. => .release i n

def evidence : Signed → Bytes × Bytes
  | .individual _ _ wire _ => (wire, [])
  | .release _ _ _ _ raw sig .. => (raw, sig)

-- A report index is derived. No unattached report can arrive through it.
abbrev Store := Signed → Prop
def reports (s : Store) (r : Report) := ∃ x, s x ∧ report x = r
def join (a b : Store) : Store := fun x => a x ∨ b x
def missing (src dst : Store) : Store := fun x => src x ∧ ¬ dst x

theorem join_comm (a b : Store) : join a b = join b a := by
  funext x
  exact propext or_comm

theorem join_assoc (a b c : Store) : join (join a b) c = join a (join b c) := by
  funext x
  exact propext or_assoc

theorem retry (a : Store) : join a a = a := by
  funext x
  exact or_self (a x)

theorem index_union (a b : Store) (r : Report) :
    reports (join a b) r ↔ reports a r ∨ reports b r := by
  simp only [reports, join, or_and_right, exists_or]

-- Delta planning assumes decidable membership, as in the finite byte store.
theorem repair (a b : Store) [DecidablePred a] : join a (missing b a) = join a b := by
  funext x
  apply propext
  constructor
  · exact fun h => h.imp_right And.left
  · intro h
    by_cases ha : a x
    · exact .inl ha
    · exact .inr ⟨h.resolve_left ha, ha⟩

theorem both_repaired (a b : Store) [DecidablePred a] [DecidablePred b] :
    join a (missing b a) = join b (missing a b) := by
  rw [repair, repair, join_comm]

theorem reordered_delivery (a b d : Store) [DecidablePred a] :
    join (join a d) (missing b a) = join (join a b) d := by
  rw [join_assoc, join_comm d, ← join_assoc, repair]

def restrict (permit s : Store) : Store := fun x => permit x ∧ s x
def receive (permit a b : Store) := join a (missing (restrict permit b) (restrict permit a))

theorem slice_repair (permit a b : Store) [DecidablePred (restrict permit a)] :
    restrict permit (receive permit a b) = join (restrict permit a) (restrict permit b) := by
  rw [← repair]
  funext x
  simp only [receive, restrict, join, missing]
  exact propext (by
    constructor
    · rintro ⟨hp, ha | hb⟩
      · exact .inl ⟨hp,ha⟩
      · exact .inr hb
    · rintro (⟨hp, ha⟩ | hb)
      · exact ⟨hp, .inl ha⟩
      · exact ⟨hb.1.1, .inr hb⟩)

theorem withheld (permit a b : Store) (x : Signed) (no : ¬ permit x) :
    receive permit a b x ↔ a x :=
  ⟨fun h => h.elim id (fun h' => (no h'.1.1).elim), Or.inl⟩

-- Equal report inventories can still require an exchange after rotation.
theorem rotation_gap (x y : Signed) (same : report x = report y) (diff : copyId x ≠ copyId y) :
    reports (· = x) = reports (· = y) ∧ missing (· = y) (· = x) y := by
  refine ⟨?_, rfl, fun h => diff (congrArg copyId h.symm)⟩
  funext r
  simp [reports, same]

structure Local where
  codec : Codec
  pin : Scope → RawKey → Option Pin
  seconds : Seconds
  reader : WebPublisher.Reader
  millis : Milliseconds

def recognises (l : Local) : Signed → Prop
  | .individual _ _ _ c =>
    WebReportAuth.authenticated l.codec (l.pin c.body.scope ⟨c.key⟩) l.seconds.value c
  | .release p e _ _ _ _ _ _ k valid =>
    WebPublisher.Recognised l.reader ⟨p, e, k.label, valid⟩ l.millis.value

def current (l : Local) (s : Store) (r : Report) : Prop :=
  ∃ x, s x ∧ report x = r ∧ recognises l x

theorem reassess (l : Local) (a b : Store) [DecidablePred a] [DecidablePred b] :
    current l (join a (missing b a)) = current l (join b (missing a b)) := by
  rw [both_repaired]

theorem rotation_recovers (l : Local) (a b : Store) [DecidablePred a]
    (x y : Signed) (same : report x = report y)
    (received : b y) (ok : recognises l y) : current l (join a (missing b a)) (report x) := by
  rw [repair]
  exact ⟨y, .inr received, same.symm, ok⟩

theorem raw_revoked (l : Local) (i j w : Bytes) (c : Copy) (p : Pin)
    (lookup : l.pin c.body.scope ⟨c.key⟩ = some p) (stop : p.revoked = true) :
    ¬ recognises l (.individual i j w c) := by
  simp only [recognises, lookup]
  exact WebReportAuth.revocation_blocks _ _ _ _ stop

theorem spki_revoked (l : Local) (p e : Nat) (m w raw sig pair : Bytes)
    (n : Nat) (k : SpkiFingerprint) (v : Prop) (stop : l.reader.revoked k.label) :
    ¬ recognises l (.release p e m w raw sig pair n k v) :=
  WebPublisher.revocation_blocks_recognition stop

theorem release_epoch (l : Local) (p e : Nat) (m w raw sig pair : Bytes)
    (n : Nat) (k : SpkiFingerprint) (v : Prop) (changed : l.reader.epoch ≠ e) :
    ¬ recognises l (.release p e m w raw sig pair n k v) :=
  WebPublisher.rotation_blocks_replay changed

-- A slot is meaningful only for individual reports. Both endpoints must
-- have been recognised here at some time. History is never taken from peers.
def slotFork (a b : Report) : Prop :=
  match a, b with
  | .individual i x, .individual j y =>
    x.scope = y.scope ∧ x.slot = y.slot ∧ i ≠ j
  | _, _ => False

instance (a b : Report) : Decidable (slotFork a b) := by
  cases a <;> cases b <;> unfold slotFork <;> infer_instance

abbrev History := Report → Prop
def remember (h : History) (l : Local) (s : Store) : History := fun r => h r ∨ current l s r

def conflict (h : History) (x y : Signed) : Prop :=
  (copyId x = copyId y ∧ evidence x ≠ evidence y) ∨
  ((report x).id = (report y).id ∧ report x ≠ report y) ∨
  (h (report x) ∧ h (report y) ∧ slotFork (report x) (report y))

def blocked (s : Store) (h : History) (i : ReportId) :=
  ∃ x y, s x ∧ s y ∧ (report x).id = i ∧ conflict h x y

def visible (l : Local) (s : Store) (h : History) (r : Report) :=
  current l s r ∧ ¬ blocked s (remember h l s) r.id

theorem visible_converges (l : Local) (h : History) (a b : Store) [DecidablePred a] [DecidablePred b] :
    visible l (join a (missing b a)) h = visible l (join b (missing a b)) h := by
  rw [both_repaired]

theorem local_only (l : Local) (s : Store) (h : History) (r : Report)
    (none : ∀ x, s x → report x = r → ¬ recognises l x) : ¬ visible l s h r := by
  rintro ⟨⟨x, hx, hr, ok⟩, _⟩
  exact none x hx hr ok

-- Same singleton store, different ownership. One reader has no voucher.
theorem readers_can_differ :
    ∃ (l u : Local) (s : Store) (r : Report), current l s r ∧ ¬ current u s r := by
  let scope : Scope := ⟨"fixture", "https://example.invalid/", ⟨1, 2, 3⟩⟩
  let c : Copy := ⟨⟨scope, "A", 8, [0], []⟩, [1], [2]⟩
  let x : Signed := .individual [0] [3] [4] c
  let p : Pin := ⟨scope, [1], ⟨true, false⟩, false, 0, 20, 9, 11⟩
  let codec : Codec := ⟨fun _ b => b.content, fun _ _ _ => true, fun b => b.content⟩
  let l : Local := ⟨codec, fun _ _ => some p, ⟨10⟩,
    ⟨0, 0, fun _ => False, fun _ => False, fun _ => 0, fun _ => 0⟩, ⟨0⟩⟩
  refine ⟨l, { l with pin := fun _ _ => none }, (· = x), report x, ⟨x, rfl, rfl, ?_⟩, ?_⟩
  · exact ⟨rfl, rfl⟩
  · rintro ⟨y, rfl, _, ok⟩
    cases ok.2

theorem preserve (s t : Store) (h g : History) (i : ReportId)
    (grow : ∀ r, h r → g r) (old : blocked s h i) : blocked (join s t) g i := by
  obtain ⟨x,y,a,b,e,c⟩ := old
  refine ⟨x,y,.inl a,.inl b,e,?_⟩
  rcases c with c | c | ⟨u,v,f⟩
  · exact .inl c
  · exact .inr (.inl c)
  · exact .inr (.inr ⟨grow _ u, grow _ v, f⟩)

theorem no_revival (s t : Store) (l : Local) (h : History) (r : Report)
    (old : blocked s h r.id) : ¬ visible l (join s t) h r :=
  fun ok => ok.2 (preserve s t h _ _ (fun _ a => .inl a) old)

theorem both_blocked (s : Store) (h : History) (x y : Signed)
    (a : s x) (b : s y) (c : conflict h x y) :
    blocked s h (report x).id ∧ blocked s h (report y).id := by
  refine ⟨⟨x,y,a,b,rfl,c⟩, y,x,b,a,rfl,?_⟩
  rcases c with ⟨e,d⟩ | ⟨e,d⟩ | ⟨u,v,f⟩
  · exact .inl ⟨e.symm, Ne.symm d⟩
  · exact .inr (.inl ⟨e.symm, Ne.symm d⟩)
  · refine .inr (.inr ⟨v,u,?_⟩)
    generalize report x = rx, report y = ry at f ⊢
    cases rx <;> cases ry <;> simp [slotFork] at f ⊢
    exact ⟨f.1.symm, f.2.1.symm, Ne.symm f.2.2⟩

-- Finite, quiescent target. Eventual receipt of every member and retention
-- suffice for a common finite catch-up time. No fairness is inferred.
theorem catch_up (target : List Signed) (a b : Nat → Store)
    (deliver : ∀ x ∈ target, ∃ n, ∀ k ≥ n, a k x ∧ b k x) :
    ∃ n, ∀ k ≥ n, ∀ x ∈ target, a k x ∧ b k x := by
  induction target with
  | nil => exact ⟨0, by simp⟩
  | cons x xs ih =>
    obtain ⟨n, hn⟩ := deliver x (by simp)
    obtain ⟨m, hm⟩ := ih (fun y h => deliver y (by simp [h]))
    refine ⟨max n m, ?_⟩
    intro k hk y hy
    rcases List.mem_cons.mp hy with rfl | hy
    · exact hn k (Nat.le_trans (Nat.le_max_left ..) hk)
    · exact hm k (Nat.le_trans (Nat.le_max_right ..) hk) y hy

theorem quiescent_convergence (target : List Signed) (a b : Nat → Store)
    (within : ∀ k x, a k x ∨ b k x → x ∈ target)
    (deliver : ∀ x ∈ target, ∃ n, ∀ k ≥ n, a k x ∧ b k x) :
    ∃ n, ∀ k ≥ n, a k = b k := by
  obtain ⟨n,h⟩ := catch_up target a b deliver
  refine ⟨n, ?_⟩
  intro k hk
  funext x
  exact propext ⟨fun ha => (h k hk x (within k x (.inl ha))).2,
    fun hb => (h k hk x (within k x (.inr hb))).1⟩

end Halaqa.WebSync
