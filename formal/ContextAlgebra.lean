/-!
# An algebra of contexts for Halaqa

PROPOSED, non-normative. A small, self-contained core for the protocol's shared
concepts. It fixes structure only: which reports are admitted, which
requirements apply and what any act's ruling is are inputs, never results.

Drawn from the IDA context theory in `larsbx/usul-al-fiqh-deontic-circuits` at
`6df5be0b`. That repository stays canonical for the fuller theory (snapshots,
typed vocabularies, admission, substitution).
-/

namespace Halaqa.ContextAlgebra

/-! ## Evidence: reports join, in any order -/

/-- Admitted support for and against one premise. -/
structure Support where
  pro : Bool
  con : Bool
  deriving DecidableEq, Repr

namespace Support

def silent : Support := ⟨false, false⟩
def join (a b : Support) : Support := ⟨a.pro || b.pro, a.con || b.con⟩

theorem join_comm (a b : Support) : a.join b = b.join a := by
  simp [join, Bool.or_comm]
theorem join_assoc (a b c : Support) : (a.join b).join c = a.join (b.join c) := by
  simp [join, Bool.or_assoc]
theorem join_idem (a : Support) : a.join a = a := by simp [join]
theorem join_silent (a : Support) : a.join silent = a := by simp [join, silent]

end Support

/-- An admitted report on one requirement. -/
structure Report (R : Type) where
  about : R
  affirms : Bool
  deriving DecidableEq, Repr

variable {R : Type} [DecidableEq R]

def support (reports : List (Report R)) (r : R) : Support :=
  ⟨decide (⟨r, true⟩ ∈ reports), decide (⟨r, false⟩ ∈ reports)⟩

/-- Pooling two agents' reports is joining their evidence. -/
theorem support_append (xs ys : List (Report R)) (r : R) :
    support (xs ++ ys) r = (support xs r).join (support ys r) := by
  simp [support, Support.join, List.mem_append]

theorem support_congr {xs ys : List (Report R)} (h : ∀ x, x ∈ xs ↔ x ∈ ys) :
    support xs = support ys := by
  funext r; simp [support, h]

/-! ## Answers: a premise has five statuses, not two -/

inductive Status
  | holds | fails | contested | unresolved | outOfScope
  deriving DecidableEq, Repr

/-- The three wires of one premise. -/
structure Wires where
  inScope : Bool
  support : Support
  deriving DecidableEq, Repr

def Wires.status : Wires → Status
  | ⟨false, _⟩ => .outOfScope
  | ⟨true, ⟨true, false⟩⟩ => .holds
  | ⟨true, ⟨false, true⟩⟩ => .fails
  | ⟨true, ⟨true, true⟩⟩ => .contested
  | ⟨true, ⟨false, false⟩⟩ => .unresolved

inductive Outcome
  | permit | deny | conflict | unresolved | outOfScope
  deriving DecidableEq, Repr

/-- The decision rule. No requirement at all is out of scope, not permission. -/
def resolve (v : List Status) : Outcome :=
  if v = [] ∨ .outOfScope ∈ v then .outOfScope
  else if .fails ∈ v then .deny
  else if .contested ∈ v then .conflict
  else if .unresolved ∈ v then .unresolved
  else .permit

/-- P1. Permission needs a requirement, and every requirement must hold. -/
theorem permit_iff (v : List Status) :
    resolve v = .permit ↔ v ≠ [] ∧ ∀ s ∈ v, s = .holds := by
  constructor
  · intro h
    unfold resolve at h
    split at h <;> try contradiction
    split at h <;> try contradiction
    split at h <;> try contradiction
    split at h <;> try contradiction
    rename_i h1 h2 h3 h4
    refine ⟨fun e => h1 (.inl e), fun s hs => ?_⟩
    cases s
    · rfl
    · exact absurd hs h2
    · exact absurd hs h3
    · exact absurd hs h4
    · exact absurd (.inr hs) h1
  · rintro ⟨hne, hall⟩
    have no (s : Status) (hs : s ≠ .holds) : s ∉ v := fun hm => hs (hall s hm)
    simp [resolve, hne, no .outOfScope (by decide), no .fails (by decide),
      no .contested (by decide), no .unresolved (by decide)]

/-- P2. Only which statuses occur matters, not their order or number. -/
theorem resolve_congr {v w : List Status} (h : ∀ s, s ∈ v ↔ s ∈ w) : resolve v = resolve w := by
  have he : v = [] ↔ w = [] := by
    simp only [List.eq_nil_iff_forall_not_mem, h]
  simp [resolve, he, h]

/-- The requirements that stop a permission, each with its status. -/
def diagnosis (status : R → Status) (req : List R) : List (R × Status) :=
  (req.map fun r => (r, status r)).filter fun p => p.2 ≠ .holds

omit [DecidableEq R] in
/-- P3. The diagnosis is exactly the requirements that do not hold. -/
theorem mem_diagnosis (status : R → Status) (req : List R) (r : R) (s : Status) :
    (r, s) ∈ diagnosis status req ↔ r ∈ req ∧ status r = s ∧ s ≠ .holds := by
  simp only [diagnosis, List.mem_filter, List.mem_map, Prod.mk.injEq, decide_eq_true_eq]
  constructor
  · rintro ⟨⟨a, ha, rfl, rfl⟩, h⟩; exact ⟨ha, rfl, h⟩
  · rintro ⟨hr, rfl, h⟩; exact ⟨⟨r, hr, rfl, rfl⟩, h⟩

/-! ## Circuits: the same rule, as gates -/

def scopeLine (ws : List Wires) : Bool := ws.isEmpty || ws.any fun w => !w.inScope
def failLine (ws : List Wires) : Bool :=
  ws.any fun w => w.inScope && !w.support.pro && w.support.con
def clashLine (ws : List Wires) : Bool :=
  ws.any fun w => w.inScope && w.support.pro && w.support.con
def openLine (ws : List Wires) : Bool :=
  ws.any fun w => w.inScope && !w.support.pro && !w.support.con

/-- One output lamp per outcome. -/
def circuit (ws : List Wires) : Outcome → Bool
  | .outOfScope => scopeLine ws
  | .deny => failLine ws && !scopeLine ws
  | .conflict => clashLine ws && !scopeLine ws && !failLine ws
  | .unresolved => openLine ws && !scopeLine ws && !failLine ws && !clashLine ws
  | .permit => !ws.isEmpty && ws.all fun w => w.inScope && w.support.pro && !w.support.con

theorem scopeLine_iff (ws : List Wires) :
    scopeLine ws = true ↔ ws.map Wires.status = [] ∨ .outOfScope ∈ ws.map Wires.status := by
  simp only [scopeLine, Bool.or_eq_true, List.isEmpty_iff, List.any_eq_true, List.map_eq_nil_iff,
    List.mem_map]
  refine or_congr Iff.rfl (exists_congr fun w => and_congr Iff.rfl ?_)
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> decide

theorem failLine_iff (ws : List Wires) :
    failLine ws = true ↔ .fails ∈ ws.map Wires.status := by
  simp only [failLine, List.any_eq_true, List.mem_map]
  refine exists_congr fun w => and_congr Iff.rfl ?_
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> decide

theorem clashLine_iff (ws : List Wires) :
    clashLine ws = true ↔ .contested ∈ ws.map Wires.status := by
  simp only [clashLine, List.any_eq_true, List.mem_map]
  refine exists_congr fun w => and_congr Iff.rfl ?_
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> decide

theorem openLine_iff (ws : List Wires) :
    openLine ws = true ↔ .unresolved ∈ ws.map Wires.status := by
  simp only [openLine, List.any_eq_true, List.mem_map]
  refine exists_congr fun w => and_congr Iff.rfl ?_
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> decide

theorem permitLine_iff (ws : List Wires) :
    circuit ws .permit = true ↔ resolve (ws.map Wires.status) = .permit := by
  rw [permit_iff]
  simp only [circuit, Bool.and_eq_true, Bool.not_eq_true', List.isEmpty_eq_false_iff,
    List.all_eq_true, ne_eq, List.map_eq_nil_iff, List.mem_map, forall_exists_index, and_imp,
    forall_apply_eq_imp_iff₂]
  refine and_congr Iff.rfl (forall_congr' fun w => imp_congr Iff.rfl ?_)
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> decide

/-- C1. For any number of premises, exactly the lamp the rule names is lit. -/
theorem circuit_correct (ws : List Wires) (o : Outcome) :
    circuit ws o = true ↔ resolve (ws.map Wires.status) = o := by
  have hs := scopeLine_iff ws
  have hf := failLine_iff ws
  have hc := clashLine_iff ws
  have hu := openLine_iff ws
  cases o
  case permit => exact permitLine_iff ws
  all_goals
    simp only [circuit, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, hs, hf, hc, hu,
      resolve]
    repeat' split
    all_goals simp_all

/-! ## Maxims: conditions present, impediments absent

The gate shape (S3) of the maxims bank, with evidence for each input instead of
a known truth value. Here `permit` means only that the rule's gate is open. -/

/-- An impediment is a premise read the other way round. -/
def Wires.flip (w : Wires) : Wires := ⟨w.inScope, w.support.con, w.support.pro⟩

theorem flip_holds (w : Wires) : w.flip.status = .holds ↔ w.status = .fails := by
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> decide

def gate (conditions impediments : List Wires) : Outcome :=
  resolve ((conditions ++ impediments.map Wires.flip).map Wires.status)

/-- The gate opens exactly when every condition is established and every
impediment is ruled out. -/
theorem gate_open_iff (cs ms : List Wires) :
    gate cs ms = .permit ↔ cs ++ ms ≠ [] ∧ (∀ c ∈ cs, c.status = .holds) ∧
      ∀ m ∈ ms, m.status = .fails := by
  simp only [gate, permit_iff, List.map_append, List.map_map, List.mem_append, List.mem_map,
    Function.comp, or_imp, forall_and, forall_exists_index, and_imp,
    forall_apply_eq_imp_iff₂, flip_holds]
  simp

/-- An impediment nobody has ruled out keeps the gate shut. -/
theorem unknown_impediment_blocks (cs ms : List Wires) {m : Wires} (hm : m ∈ ms)
    (hu : m.status = .unresolved) : gate cs ms ≠ .permit := fun h => by
  have := ((gate_open_iff cs ms).mp h).2.2 m hm
  rw [hu] at this; contradiction

/-! ## Inquiry: the same reports give the same answer -/

/-- One agent's answer: the requirements, what is in scope, and admitted reports. -/
def answer (req : List R) (inScope : R → Bool) (reports : List (Report R)) : Outcome :=
  resolve (req.map fun r => (⟨inScope r, support reports r⟩ : Wires).status)

/-- M3, in this model. Agents that hold the same reports agree, whatever order
the reports arrived in and however often. -/
theorem same_reports_same_answer (req : List R) (inScope : R → Bool)
    {xs ys : List (Report R)} (h : ∀ x, x ∈ xs ↔ x ∈ ys) :
    answer req inScope xs = answer req inScope ys := by
  simp [answer, support_congr h]

/-- M5, in this model. Hearing a report again corroborates nothing. -/
theorem repetition_adds_nothing (req : List R) (inScope : R → Bool)
    {x : Report R} {xs : List (Report R)} (h : x ∈ xs) :
    answer req inScope (x :: xs) = answer req inScope xs :=
  same_reports_same_answer req inScope fun y => by
    simp only [List.mem_cons]
    exact ⟨fun hy => hy.elim (fun e => e ▸ h) id, .inr⟩

/-- Silence is not permission. -/
theorem silence_is_not_permission (req : List R) (inScope : R → Bool) :
    answer req inScope [] ≠ .permit := by
  intro h
  obtain ⟨hne, hall⟩ := (permit_iff _).mp h
  cases req with
  | nil => exact hne rfl
  | cons r rs =>
    have := hall _ (List.mem_map.mpr ⟨r, List.mem_cons_self, rfl⟩)
    cases hs : inScope r <;> simp [support, Wires.status, hs] at this

/-! ## Defaults: silence may be filled, but only from a cited maxim

`maxim` numbers a rule in the bank of al-Saʿdī's qawāʿid. Which maxim answers
which question is an input, chosen outside this file. -/

structure Default where
  maxim : Nat
  holds : Bool
  deriving DecidableEq, Repr

/-- Fill an in-scope premise that nobody has reported on. Evidence is untouched. -/
def Wires.presume : Option Default → Wires → Wires
  | some d, ⟨true, ⟨false, false⟩⟩ => ⟨true, ⟨d.holds, !d.holds⟩⟩
  | _, w => w

/-- Any evidence, even disputed evidence, displaces the default. -/
theorem evidence_beats_default (d : Option Default) (w : Wires) (h : w.status ≠ .unresolved) :
    w.presume d = w := by
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> cases d <;> first | rfl | exact absurd rfl h

theorem presumed_absent_iff (d : Option Default) (w : Wires) :
    (w.presume d).status = .fails ↔
      w.status = .fails ∨ w.status = .unresolved ∧ ∃ n, d = some ⟨n, false⟩ := by
  rcases w with ⟨_ | _, ⟨_ | _, _ | _⟩⟩ <;> rcases d with _ | ⟨n, _ | _⟩ <;>
    simp [Wires.presume, Wires.status]

/-- With defaults, the gate opens exactly when every condition is shown and each
impediment is ruled out by evidence, or unreported and presumed absent. -/
theorem gate_open_with_defaults (cs : List Wires) (ms : List (Wires × Option Default)) :
    gate cs (ms.map fun m => m.1.presume m.2) = .permit ↔
      (cs ≠ [] ∨ ms ≠ []) ∧ (∀ c ∈ cs, c.status = .holds) ∧
      ∀ m ∈ ms, m.1.status = .fails ∨
        m.1.status = .unresolved ∧ ∃ n, m.2 = some ⟨n, false⟩ := by
  rw [gate_open_iff]
  simp only [List.mem_map, forall_exists_index, and_imp, forall_apply_eq_imp_iff₂,
    presumed_absent_iff, ne_eq, List.append_eq_nil_iff, List.map_eq_nil_iff, Classical.not_and_iff_not_or_not]

/-- If silence alone ever permits, every requirement carries a cited default. -/
theorem silence_needs_defaults (ds : List (Option Default))
    (h : resolve (ds.map fun d => ((⟨true, .silent⟩ : Wires).presume d).status) = .permit) :
    ∀ d ∈ ds, ∃ n, d = some ⟨n, true⟩ := by
  intro d hd
  have := ((permit_iff _).mp h).2 _ (List.mem_map.mpr ⟨d, hd, rfl⟩)
  rcases d with _ | ⟨n, _ | _⟩ <;> simp_all [Wires.presume, Wires.status, Support.silent]

/-! ## Carrying: what a summary of a context may forget -/

/-- `f` can be computed from the summary `k` alone. -/
def Descends {S K A : Type} (f : S → A) (k : S → K) : Prop := ∃ g : K → A, ∀ s, f s = g (k s)

/-- P5, in general form. An answer survives a summary exactly when contexts with
the same summary never differ in their answer. -/
theorem descends_iff {S K A : Type} [Nonempty A] (f : S → A) (k : S → K) :
    Descends f k ↔ ∀ s t, k s = k t → f s = f t := by
  classical
  constructor
  · rintro ⟨g, hg⟩ s t h; rw [hg, hg, h]
  · intro h
    refine ⟨fun c => if hc : ∃ s, k s = c then f hc.choose else Classical.choice ‹_›, fun s => ?_⟩
    have hs : ∃ t, k t = k s := ⟨s, rfl⟩
    simp only [hs, ↓reduceDIte]
    exact h _ _ hs.choose_spec.symm

/-- One pair of contexts is enough to show that a summary forgets too much. -/
theorem not_descends {S K A : Type} {f : S → A} {k : S → K} {s t : S}
    (hk : k s = k t) (hf : f s ≠ f t) : ¬ Descends f k := by
  rintro ⟨g, hg⟩; exact hf (by rw [hg, hg, hk])

/-! ## Authority: passing it on only narrows it -/

/-- What one delegation allows, in which context. -/
def Grant (S A : Type) := S → A → Prop

/-- A chain allows what every delegation in it allows. -/
def Authority {S A : Type} (chain : List (Grant S A)) (s : S) (a : A) : Prop :=
  ∀ g ∈ chain, g s a

/-- P8, for scope. The last delegate never holds more than anyone before it. -/
theorem authority_narrows {S A : Type} (earlier later : List (Grant S A)) (s : S) (a : A)
    (h : Authority (earlier ++ later) s a) : Authority earlier s a :=
  fun g hg => h g (List.mem_append_left _ hg)

structure Link (P : Type) where
  giver : P
  receiver : P
  mayPassOn : Nat

/-- Each delegate is the next giver, with strictly fewer steps left. -/
def Linked {P : Type} : List (Link P) → Prop
  | a :: b :: rest => b.giver = a.receiver ∧ b.mayPassOn < a.mayPassOn ∧ Linked (b :: rest)
  | _ => True

/-- D2, for length. A chain cannot outgrow the limit its first giver set. -/
theorem linked_length {P : Type} : ∀ (a : Link P) (rest : List (Link P)),
    Linked (a :: rest) → rest.length ≤ a.mayPassOn
  | _, [], _ => Nat.zero_le _
  | a, b :: rest, h => by
    have := linked_length b rest h.2.2
    have := h.2.1
    simp only [List.length_cons]; omega

/-! ## Agreement: verdicts combine, or name their clash -/

structure Claim (X V : Type) where
  issuer : Nat
  situation : X
  verdict : V

/-- One verdict per situation that every claim matches. -/
def Agree {X V : Type} (cs : List (Claim X V)) : Prop :=
  ∃ g : X → Option V, ∀ c ∈ cs, g c.situation = some c.verdict

/-- Two claims about one situation with different verdicts. -/
def Clash {X V : Type} (cs : List (Claim X V)) : Prop :=
  ∃ a ∈ cs, ∃ b ∈ cs, a.situation = b.situation ∧ a.verdict ≠ b.verdict

/-- C3, for point verdicts. Claims combine exactly when no two of them clash. -/
theorem agree_iff_no_clash {X V : Type} [DecidableEq X] (cs : List (Claim X V)) :
    Agree cs ↔ ¬ Clash cs := by
  constructor
  · rintro ⟨g, hg⟩ ⟨a, ha, b, hb, hs, hv⟩
    exact hv (Option.some.inj (by rw [← hg a ha, ← hg b hb, hs]))
  · intro h
    refine ⟨fun x => (cs.find? fun c => decide (c.situation = x)).map Claim.verdict, fun c hc => ?_⟩
    cases hf : cs.find? fun d => decide (d.situation = c.situation) with
    | none => exact absurd (List.find?_eq_none.mp hf c hc) (by simp)
    | some d =>
      have hd := List.find?_some hf
      simp only [decide_eq_true_eq] at hd
      have hv : d.verdict = c.verdict := Classical.byContradiction fun hv =>
        h ⟨d, List.mem_of_find?_eq_some hf, c, hc, hd, hv⟩
      simp [hf, hv]


/-! ## Temporal histories and duty transitions -/

namespace Temporal

abbrev Trace (State : Type) := Nat → State

def Always {State : Type} (trace : Trace State) (holds : State → Prop) : Prop :=
  ∀ n, holds (trace n)

def LeadsTo {State : Type} (trace : Trace State) (starts ends : State → Prop) : Prop :=
  ∀ n, starts (trace n) → ∃ m, n ≤ m ∧ ends (trace m)

def WeakFair {State : Type} (trace : Trace State)
    (enabled : State → Prop) (taken : State → State → Prop) : Prop :=
  ∀ n, (∀ m, n ≤ m → enabled (trace m)) →
    ∃ m, n ≤ m ∧ taken (trace m) (trace (m + 1))

theorem leadsTo_of_fair_service {State : Type} {trace : Trace State}
    {pending disposed : State → Prop} {service : State → State → Prop}
    (fair : WeakFair trace pending service)
    (continues : ∀ n, pending (trace n) → pending (trace (n + 1)) ∨ disposed (trace (n + 1)))
    (finishes : ∀ n, service (trace n) (trace (n + 1)) → disposed (trace (n + 1))) :
    LeadsTo trace pending disposed := by
  classical
  intro n opened
  apply Classical.byContradiction
  intro noDisposition
  have absent : ∀ m, n ≤ m → ¬ disposed (trace m) :=
    fun m hm done => noDisposition ⟨m, hm, done⟩
  have stays : ∀ offset, pending (trace (n + offset)) := by
    intro offset
    induction offset with
    | zero => exact opened
    | succ offset ih =>
      rcases continues (n + offset) ih with still | done
      · exact still
      · exact False.elim (absent (n + offset + 1) (by omega) done)
  have ready : ∀ m, n ≤ m → pending (trace m) := by
    intro m hm
    have same : n + (m - n) = m := by omega
    exact same ▸ stays (m - n)
  obtain ⟨m, hm, taken⟩ := fair n ready
  exact absent (m + 1) (by omega) (finishes m taken)

/-- An earlier verified observation remains available in the history. -/
def EstablishedBy (observed : Nat → Prop) (n : Nat) : Prop :=
  ∃ m, m ≤ n ∧ observed m

theorem establishedBy_mono {observed : Nat → Prop} {n k : Nat} (le : n ≤ k) :
    EstablishedBy observed n → EstablishedBy observed k :=
  fun ⟨m, hm, evidence⟩ => ⟨m, Nat.le_trans hm le, evidence⟩

inductive Entry (Assignment Receipt : Type)
  | absent
  | pending (assignment : Assignment)
  | completed (assignment : Assignment) (receipt : Receipt)
  | referred (assignment : Assignment)
  deriving DecidableEq, Repr

namespace Entry

variable {A R : Type}

def start (a : A) : Entry A R → Entry A R
  | .absent => .pending a
  | entry => entry

def record (receipt : R) : Entry A R → Entry A R
  | .pending a => .completed a receipt
  | entry => entry

def refer : Entry A R → Entry A R
  | .pending a => .referred a
  | entry => entry

def isPending : Entry A R → Bool
  | .pending _ => true
  | _ => false

def isDisposed : Entry A R → Bool
  | .completed _ _ | .referred _ => true
  | _ => false

inductive Advances : Entry A R → Entry A R → Prop where
  | same (e : Entry A R) : Advances e e
  | opened (a : A) : Advances .absent (.pending a)
  | recorded (a : A) (r : R) : Advances (.pending a) (.completed a r)
  | referred (a : A) : Advances (.pending a) (.referred a)

theorem advances_start (a : A) (e : Entry A R) : Advances e (start a e) := by
  cases e <;> first | exact .opened _ | exact .same _

theorem advances_record (r : R) (e : Entry A R) : Advances e (record r e) := by
  cases e <;> first | exact .recorded _ _ | exact .same _

theorem advances_refer (e : Entry A R) : Advances e (refer e) := by
  cases e <;> first | exact .referred _ | exact .same _

theorem pending_continues {before after : Entry A R} (h : Advances before after)
    (active : before.isPending = true) : after.isPending = true ∨ after.isDisposed = true := by
  cases h <;> simp_all [isPending, isDisposed]

theorem completed_persists {before after : Entry A R} {a : A} {r : R}
    (h : Advances before after) (done : before = .completed a r) :
    after = .completed a r := by
  cases h <;> simp_all

end Entry
end Temporal

end Halaqa.ContextAlgebra
