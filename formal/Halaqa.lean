/-!
# Halaqa CwF evidence and scoped rulings

Standalone research draft for Lean 4.34.1. The source modules below are
included in dependency order. The proof checks at the end report the axioms
for the central results. The examples check the formal model.

Run `lean -DwarningAsError=true Halaqa.lean`.
-/

-- Source formal/ContextAlgebra.lean at 035d4d5eeaf27aeb4447df7e29189b861dd48bca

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
  by_contra noDisposition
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

-- Source formal/HanbaliCwF.lean at 035d4d5eeaf27aeb4447df7e29189b861dd48bca

/-!
# A category with families for scoped Halaqa defaults

Research draft. The CwF is a signature for contexts, judgments, and
proof-relevant evidence. The policy below models draft preparation and protocol
admission. Its evidence and coverage premises are supplied by the governing
policy.
-/

namespace Halaqa
open ContextAlgebra (Outcome)

universe u v w z

structure HanbaliCwF where
  Ctx : Type u
  Subst : Ctx → Ctx → Type v
  id : (Γ : Ctx) → Subst Γ Γ
  comp : {Θ Δ Γ : Ctx} → Subst Δ Γ → Subst Θ Δ → Subst Θ Γ
  id_comp : ∀ {Δ Γ} (γ : Subst Δ Γ), comp (id Γ) γ = γ
  comp_id : ∀ {Δ Γ} (γ : Subst Δ Γ), comp γ (id Δ) = γ
  comp_assoc : ∀ {Ξ Θ Δ Γ} (γ : Subst Δ Γ) (δ : Subst Θ Δ) (σ : Subst Ξ Θ),
    comp (comp γ δ) σ = comp γ (comp δ σ)

  asl : Ctx
  toAsl : (Γ : Ctx) → Subst Γ asl
  toAsl_uniq : ∀ {Γ} (γ : Subst Γ asl), γ = toAsl Γ

  Hukm : Ctx → Type w
  Dalil : (Γ : Ctx) → Hukm Γ → Type z
  substHukm : {Δ Γ : Ctx} → Hukm Γ → Subst Δ Γ → Hukm Δ
  substDalil : {Δ Γ : Ctx} → {A : Hukm Γ} →
    Dalil Γ A → (γ : Subst Δ Γ) → Dalil Δ (substHukm A γ)
  substHukm_id : ∀ {Γ} (A : Hukm Γ), substHukm A (id Γ) = A
  substHukm_comp : ∀ {Θ Δ Γ} (A : Hukm Γ) (γ : Subst Δ Γ) (δ : Subst Θ Δ),
    substHukm A (comp γ δ) = substHukm (substHukm A γ) δ
  substDalil_id : ∀ {Γ} {A : Hukm Γ} (t : Dalil Γ A),
    cast (congrArg (Dalil Γ) (substHukm_id A)) (substDalil t (id Γ)) = t
  substDalil_comp : ∀ {Θ Δ Γ} {A : Hukm Γ} (t : Dalil Γ A)
    (γ : Subst Δ Γ) (δ : Subst Θ Δ),
    cast (congrArg (Dalil Θ) (substHukm_comp A γ δ)) (substDalil t (comp γ δ)) =
      substDalil (substDalil t γ) δ

  ext : (Γ : Ctx) → Hukm Γ → Ctx
  p : {Γ : Ctx} → {A : Hukm Γ} → Subst (ext Γ A) Γ
  q : {Γ : Ctx} → {A : Hukm Γ} → Dalil (ext Γ A) (substHukm A (@p Γ A))
  extSubst : {Δ Γ : Ctx} → {A : Hukm Γ} →
    (γ : Subst Δ Γ) → Dalil Δ (substHukm A γ) → Subst Δ (ext Γ A)
  p_comp_extSubst : ∀ {Δ Γ} {A : Hukm Γ}
    (γ : Subst Δ Γ) (t : Dalil Δ (substHukm A γ)),
    comp (@p Γ A) (extSubst (A := A) γ t) = γ
  q_subst_extSubst : ∀ {Δ Γ} {A : Hukm Γ}
    (γ : Subst Δ Γ) (t : Dalil Δ (substHukm A γ)),
    cast (congrArg (Dalil Δ)
      ((substHukm_comp A (@p Γ A) (extSubst (A := A) γ t)).symm.trans
        (congrArg (fun ρ : Subst Δ Γ => substHukm A ρ) (p_comp_extSubst (A := A) γ t))))
      (substDalil (@q Γ A) (extSubst (A := A) γ t)) = t
  extSubst_uniq : ∀ {Δ Γ} {A : Hukm Γ} (σ : Subst Δ (ext Γ A)),
    σ = extSubst (A := A) (comp (@p Γ A) σ)
      (cast (congrArg (Dalil Δ) (substHukm_comp A (@p Γ A) σ).symm)
        (substDalil (@q Γ A) σ))

namespace HanbaliCwF

inductive DefaultMode
  | presumedPermissible
  | authorizationRequired

inductive Effect
  /-- Preparing a candidate without committing an authoritative record. -/
  | ordinaryDraft
  /-- Adding an authoritative record to the protocol. -/
  | protocolCommit

def Effect.defaultMode : Effect → DefaultMode
  | .ordinaryDraft => .presumedPermissible
  | .protocolCommit => .authorizationRequired

/-- The rulings describe controlling evidence for the given context and effect.
Coverage certifies a complete review of the applicable policy for that query. -/
structure ScopedPolicy (C : HanbaliCwF) where
  permit : (Γ : C.Ctx) → Effect → C.Hukm Γ
  restrict : (Γ : C.Ctx) → Effect → C.Hukm Γ
  reviewComplete : C.Ctx → Effect → Prop

inductive Finding {C : HanbaliCwF} (policy : ScopedPolicy C)
    (Γ : C.Ctx) (effect : Effect) where
  | authorized : C.Dalil Γ (policy.permit Γ effect) →
      (C.Dalil Γ (policy.restrict Γ effect) → False) → Finding policy Γ effect
  | restricted : C.Dalil Γ (policy.restrict Γ effect) →
      (C.Dalil Γ (policy.permit Γ effect) → False) → Finding policy Γ effect
  | noRule : policy.reviewComplete Γ effect →
      (C.Dalil Γ (policy.permit Γ effect) → False) →
      (C.Dalil Γ (policy.restrict Γ effect) → False) → Finding policy Γ effect
  | unresolved : Finding policy Γ effect

/-- An unresolved result leaves the action pending. -/
def resolveScoped {C : HanbaliCwF} {policy : ScopedPolicy C}
    {Γ : C.Ctx} {effect : Effect} : Finding policy Γ effect → Outcome
  | .authorized _ _ => .permit
  | .restricted _ _ => .deny
  | .noRule _ _ _ =>
      match effect.defaultMode with
      | .presumedPermissible => .permit
      | .authorizationRequired => .deny
  | .unresolved => .unresolved

variable {C : HanbaliCwF} {policy : ScopedPolicy C} {Γ : C.Ctx}

theorem ordinary_draft_permitted_by_default
    (complete : policy.reviewComplete Γ .ordinaryDraft)
    (noPermit : C.Dalil Γ (policy.permit Γ .ordinaryDraft) → False)
    (noRestriction : C.Dalil Γ (policy.restrict Γ .ordinaryDraft) → False) :
    resolveScoped (Finding.noRule complete noPermit noRestriction) = .permit := rfl

theorem protocol_commit_denied_by_default
    (complete : policy.reviewComplete Γ .protocolCommit)
    (noPermit : C.Dalil Γ (policy.permit Γ .protocolCommit) → False)
    (noRestriction : C.Dalil Γ (policy.restrict Γ .protocolCommit) → False) :
    resolveScoped (Finding.noRule complete noPermit noRestriction) = .deny := rfl

theorem protocol_commit_requires_authorization
    (finding : Finding policy Γ .protocolCommit)
    (allowed : resolveScoped finding = .permit) :
    Nonempty (C.Dalil Γ (policy.permit Γ .protocolCommit)) := by
  cases finding with
  | authorized witness _ => exact ⟨witness⟩
  | restricted _ _ => simp [resolveScoped] at allowed
  | noRule _ _ _ => simp [resolveScoped, Effect.defaultMode] at allowed
  | unresolved => simp [resolveScoped] at allowed

theorem protocol_commit_with_authorization_permitted
    (witness : C.Dalil Γ (policy.permit Γ .protocolCommit))
    (noRestriction : C.Dalil Γ (policy.restrict Γ .protocolCommit) → False) :
    resolveScoped (Finding.authorized witness noRestriction) = .permit := rfl

theorem unresolved_authority_stays_pending (effect : Effect) :
    resolveScoped (Finding.unresolved : Finding policy Γ effect) = .unresolved := rfl

end HanbaliCwF
end Halaqa

-- Source formal/HanbaliCwFObligations.lean at 171c02d4afdb74a1419a0b8b2cae78ae7e2b8e5d

/-!
# Dependent discharge evidence

Research draft. The product represents a derivation at the generic qualified
witness. The sum records a qualified witness together with discharge evidence.
A scoped duty rule supplies the criterion for discharge.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

/-- Transport a derivation within the judgment family of a fixed context. -/
def transport {Γ : C.Ctx} {A B : C.Hukm Γ} (eq : A = B)
    (term : C.Dalil Γ A) : C.Dalil Γ B :=
  cast (congrArg (C.Dalil Γ) eq) term

/-- Transport changes the judgment index of a derivation. -/
theorem transport_heq {Γ : C.Ctx} {A B : C.Hukm Γ} (eq : A = B)
    (t : C.Dalil Γ A) : transport eq t ≍ t := by
  cases eq
  rfl

/-- Iterated and composed term substitutions, with their respective indices. -/
theorem substDalil_comp_heq {Θ Δ Γ : C.Ctx} {A : C.Hukm Γ}
    (t : C.Dalil Γ A) (τ : C.Subst Δ Γ) (γ : C.Subst Θ Δ) :
    C.substDalil (C.substDalil t τ) γ ≍ C.substDalil t (C.comp τ γ) :=
  (heq_of_eq (C.substDalil_comp t τ γ).symm).trans
    (transport_heq (C.substHukm_comp A τ γ) (C.substDalil t (C.comp τ γ)))

private theorem transport_symm_cancel {Γ : C.Ctx} {A B : C.Hukm Γ}
    (eq : A = B) (term : C.Dalil Γ B) :
    transport eq (transport eq.symm term) = term := by
  cases eq
  rfl

private theorem transport_trans {Γ : C.Ctx} {A B D : C.Hukm Γ}
    (ab : A = B) (bd : B = D) (t : C.Dalil Γ A) :
    transport (ab.trans bd) t = transport bd (transport ab t) := by
  cases ab
  cases bd
  rfl

private theorem transport_substDalil {Δ Γ : C.Ctx} {A : C.Hukm Γ}
    (a : C.Dalil Γ A) {γ δ : C.Subst Δ Γ} (eq : γ = δ) :
    transport (congrArg (fun ρ => C.substHukm A ρ) eq) (C.substDalil a γ) =
      C.substDalil a δ := by
  cases eq
  rfl

def liftSubst (C : Halaqa.HanbaliCwF) {Δ Γ : C.Ctx} {A : C.Hukm Γ} (γ : C.Subst Δ Γ) :
    C.Subst (C.ext Δ (C.substHukm A γ)) (C.ext Γ A) :=
  C.extSubst (A := A) (C.comp γ (C.p (A := C.substHukm A γ)))
    (transport (C.substHukm_comp A γ C.p).symm C.q)

/-- The projection of a lifted substitution is the original substitution
after forgetting the reindexed witness. -/
theorem p_liftSubst {Δ Γ : C.Ctx} {A : C.Hukm Γ} (γ : C.Subst Δ Γ) :
    C.comp (C.p (A := A)) (C.liftSubst (A := A) γ) =
      C.comp γ (C.p (A := C.substHukm A γ)) :=
  C.p_comp_extSubst (A := A) _ _

/-- Pulling the generic witness along a lifted substitution recovers the
generic witness in the refined extension. -/
theorem q_liftSubst_heq {Δ Γ : C.Ctx} {A : C.Hukm Γ} (γ : C.Subst Δ Γ) :
    C.substDalil (C.q (A := A)) (C.liftSubst (A := A) γ) ≍
      C.q (A := C.substHukm A γ) := by
  let p := C.p (A := C.substHukm A γ)
  let q := C.q (A := C.substHukm A γ)
  let eq := (C.substHukm_comp A γ p).symm
  let lift := C.liftSubst (A := A) γ
  let raw := C.substDalil (C.q (A := A)) lift
  let indexEq := (C.substHukm_comp A C.p lift).symm.trans
    (congrArg (fun δ => C.substHukm A δ) (p_liftSubst (A := A) γ))
  have beta : transport indexEq raw = transport eq q :=
    C.q_subst_extSubst (A := A) (C.comp γ p) (transport eq q)
  exact ((transport_heq indexEq raw).symm.trans (heq_of_eq beta)).trans
    (transport_heq eq q)

def singleSubst (C : Halaqa.HanbaliCwF) {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) :
    C.Subst Γ (C.ext Γ A) :=
  C.extSubst (A := A) (C.id Γ) (transport (C.substHukm_id A).symm a)

theorem p_singleSubst {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) :
    C.comp (C.p (A := A)) (C.singleSubst a) = C.id Γ :=
  C.p_comp_extSubst (A := A) _ _

/-- The chosen dependent products of a CwF, with evaluation at the generic term. -/
structure HanbaliPi (C : Halaqa.HanbaliCwF) where
  pi : {Γ : C.Ctx} → (A : C.Hukm Γ) → C.Hukm (C.ext Γ A) → C.Hukm Γ
  lam : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    C.Dalil (C.ext Γ A) B → C.Dalil Γ (pi A B)
  eval : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    C.Dalil Γ (pi A B) → C.Dalil (C.ext Γ A) B
  beta : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (b : C.Dalil (C.ext Γ A) B), eval (lam b) = b
  eta : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (f : C.Dalil Γ (pi A B)), lam (eval f) = f
  pi_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) (A : C.Hukm Γ) (B : C.Hukm (C.ext Γ A)),
    C.substHukm (pi A B) γ =
      pi (C.substHukm A γ) (C.substHukm B (C.liftSubst (A := A) γ))
  lam_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (b : C.Dalil (C.ext Γ A) B),
    transport (pi_subst γ A B) (C.substDalil (lam b) γ) =
      lam (C.substDalil b (C.liftSubst (A := A) γ))

/-- Evaluation inherits substitution stability from abstraction and its inverse laws. -/
theorem HanbaliPi.eval_subst (P : HanbaliPi C) {Δ Γ : C.Ctx}
    (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (f : C.Dalil Γ (P.pi A B)) :
    P.eval (transport (P.pi_subst γ A B) (C.substDalil f γ)) =
      C.substDalil (P.eval f) (C.liftSubst (A := A) γ) := by
  calc
    _ = P.eval (transport (P.pi_subst γ A B) (C.substDalil (P.lam (P.eval f)) γ)) :=
      congrArg (fun t => P.eval (transport (P.pi_subst γ A B) (C.substDalil t γ)))
        (P.eta f).symm
    _ = P.eval (P.lam (C.substDalil (P.eval f) (C.liftSubst (A := A) γ))) :=
      congrArg (fun t => P.eval t) (P.lam_subst γ (P.eval f))
    _ = _ := P.beta _

def HanbaliPi.app (P : HanbaliPi C) {Γ : C.Ctx} {A : C.Hukm Γ}
    {B : C.Hukm (C.ext Γ A)} (f : C.Dalil Γ (P.pi A B)) (a : C.Dalil Γ A) :
    C.Dalil Γ (C.substHukm B (C.singleSubst a)) :=
  C.substDalil (P.eval f) (C.singleSubst a)

theorem HanbaliPi.app_lam (P : HanbaliPi C) {Γ : C.Ctx} {A : C.Hukm Γ}
    {B : C.Hukm (C.ext Γ A)} (b : C.Dalil (C.ext Γ A) B) (a : C.Dalil Γ A) :
    P.app (P.lam (A := A) b) a = C.substDalil b (C.singleSubst a) :=
  congrArg (fun t => C.substDalil t (C.singleSubst a)) (P.beta b)

/-- The chosen dependent sums of a CwF. The second projection's coherence is
heterogeneous because the selected first witness indexes its judgment. -/
structure HanbaliSigma (C : Halaqa.HanbaliCwF) where
  sigma : {Γ : C.Ctx} → (A : C.Hukm Γ) → C.Hukm (C.ext Γ A) → C.Hukm Γ
  pair : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    (a : C.Dalil Γ A) → C.Dalil Γ (C.substHukm B (C.singleSubst a)) →
    C.Dalil Γ (sigma A B)
  fst : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    C.Dalil Γ (sigma A B) → C.Dalil Γ A
  snd : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    (s : C.Dalil Γ (sigma A B)) → C.Dalil Γ (C.substHukm B (C.singleSubst (fst s)))
  beta_fst : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (b : C.Dalil Γ (C.substHukm B (C.singleSubst a))),
    fst (pair (B := B) a b) = a
  beta_snd : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (b : C.Dalil Γ (C.substHukm B (C.singleSubst a))),
    transport (congrArg (fun x => C.substHukm B (C.singleSubst x)) (beta_fst a b))
      (snd (pair (B := B) a b)) = b
  eta : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)} (s : C.Dalil Γ (sigma A B)),
    pair (B := B) (fst s) (snd s) = s
  sigma_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) (A : C.Hukm Γ) (B : C.Hukm (C.ext Γ A)),
    C.substHukm (sigma A B) γ =
      sigma (C.substHukm A γ) (C.substHukm B (C.liftSubst (A := A) γ))
  fst_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (s : C.Dalil Γ (sigma A B)),
    fst (transport (sigma_subst γ A B) (C.substDalil s γ)) = C.substDalil (fst s) γ
  snd_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (s : C.Dalil Γ (sigma A B)),
    HEq (snd (transport (sigma_subst γ A B) (C.substDalil s γ))) (C.substDalil (snd s) γ)

/-- Uniqueness holds after every refinement, with the reindexed term as center. -/
def StableUnique {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) : Prop :=
  ∀ {Δ : C.Ctx} (γ : C.Subst Δ Γ) (t : C.Dalil Δ (C.substHukm A γ)),
    t = C.substDalil a γ

/-- Testing the generic witness suffices for uniqueness after every refinement. -/
theorem stableUnique_iff_generic {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) :
    StableUnique a ↔ C.q (A := A) = C.substDalil a C.p := by
  constructor
  · intro unique
    exact unique C.p C.q
  · intro generic Δ γ t
    let s := C.extSubst (A := A) γ t
    have hp : C.comp C.p s = γ := C.p_comp_extSubst (A := A) γ t
    have hcomp := C.substHukm_comp A C.p s
    let eq := hcomp.symm.trans (congrArg (fun ρ => C.substHukm A ρ) hp)
    have reindex : transport hcomp (C.substDalil a (C.comp C.p s)) =
        C.substDalil (C.substDalil a C.p) s :=
      C.substDalil_comp a C.p s
    calc
      t = transport eq (C.substDalil C.q s) := (C.q_subst_extSubst (A := A) γ t).symm
      _ = transport eq (C.substDalil (C.substDalil a C.p) s) :=
        congrArg (fun b => transport eq (C.substDalil b s)) generic
      _ = C.substDalil a γ := by
        let baseEq := congrArg (fun ρ => C.substHukm A ρ) hp
        have uncompose : transport hcomp.symm (C.substDalil (C.substDalil a C.p) s) =
            C.substDalil a (C.comp C.p s) :=
          (congrArg (transport hcomp.symm) reindex.symm).trans
            (transport_symm_cancel hcomp.symm _)
        exact (transport_trans hcomp.symm baseEq _).trans
          ((congrArg (transport baseEq) uncompose).trans (transport_substDalil a hp))

private theorem factor_of_stableUnique {Γ Δ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (unique : StableUnique a) (s : C.Subst Δ (C.ext Γ A)) :
    s = C.extSubst (A := A) (C.comp C.p s) (C.substDalil a (C.comp C.p s)) := by
  let γ := C.comp (C.p (A := A)) s
  let t := transport (C.substHukm_comp A C.p s).symm (C.substDalil C.q s)
  exact (C.extSubst_uniq s).trans
    (congrArg (fun b => C.extSubst (A := A) γ b) (unique γ t))

theorem single_comp_p_of_stableUnique {Γ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (unique : StableUnique a) :
    C.comp (C.singleSubst a) C.p = C.id (C.ext Γ A) := by
  have h : C.comp C.p (C.comp (C.singleSubst a) C.p) = C.comp C.p (C.id (C.ext Γ A)) := by
    rw [← C.comp_assoc, p_singleSubst, C.id_comp, C.comp_id]
  exact (factor_of_stableUnique unique _).trans
    ((congrArg (fun γ => C.extSubst (A := A) γ (C.substDalil a γ)) h).trans
      (factor_of_stableUnique unique _).symm)

theorem single_comp_p_of_generic {Γ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (generic : C.q (A := A) = C.substDalil a C.p) :
    C.comp (C.singleSubst a) C.p = C.id (C.ext Γ A) :=
  single_comp_p_of_stableUnique ((stableUnique_iff_generic a).mpr generic)

theorem witness_eq_of_stableUnique {Γ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (unique : StableUnique a) (t : C.Dalil Γ A) : t = a := by
  let e := C.substHukm_id A
  have ht := unique (C.id Γ) (transport e.symm t)
  have ht' := congrArg (transport e) ht
  exact (by
    have hcancel : transport e (transport e.symm t) = t := by
      exact transport_symm_cancel e t
    exact hcancel.symm.trans (ht'.trans (C.substDalil_id a)))

/-- Stable uniqueness turns a communal discharge into generic discharge. -/
def communalToIndividual (P : HanbaliPi C) (S : HanbaliSigma C)
    {Γ : C.Ctx} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (unique : StableUnique a) (witness : C.Dalil Γ (S.sigma A B)) :
    C.Dalil Γ (P.pi A B) := by
  have h := witness_eq_of_stableUnique unique (S.fst witness)
  have b := transport (congrArg (fun x => C.substHukm B (C.singleSubst x)) h) (S.snd witness)
  let s := C.singleSubst a
  let p := C.p (A := A)
  have eq : C.substHukm (C.substHukm B s) p = B :=
    (C.substHukm_comp B s p).symm.trans
      ((congrArg (fun γ => C.substHukm B γ) (single_comp_p_of_stableUnique unique)).trans
        (C.substHukm_id B))
  exact P.lam (transport eq (C.substDalil b p))

/-- The generic equation supplies the full uniqueness premise of discharge. -/
def communalToIndividualOfGeneric (P : HanbaliPi C) (S : HanbaliSigma C)
    {Γ : C.Ctx} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (generic : C.q (A := A) = C.substDalil a C.p)
    (witness : C.Dalil Γ (S.sigma A B)) : C.Dalil Γ (P.pi A B) :=
  communalToIndividual P S a ((stableUnique_iff_generic a).mpr generic) witness

def individualToCommunal (P : HanbaliPi C) (S : HanbaliSigma C)
    {Γ : C.Ctx} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (f : C.Dalil Γ (P.pi A B)) : C.Dalil Γ (S.sigma A B) :=
  S.pair (B := B) a (P.app f a)

end Halaqa.HanbaliCwF

-- Source formal/HanbaliCwFObligationsCases.lean at 035d4d5eeaf27aeb4447df7e29189b861dd48bca

/-!
# Countermodel for base-context uniqueness

Contexts are types with distinguished points. Substitutions preserve those
points. A judgment can have local witnesses that do not give global terms.
This model implements the same CwF, product, and sum interfaces used by the
discharge theorem.
-/

namespace Halaqa.HanbaliCwF.DischargeCases

structure Context where
  Point : Type
  marked : Point → Prop

structure Judgment (Γ : Context) where
  Witness : Γ.Point → Type
  marked : (x : Γ.Point) → Witness x → Prop

def Hom (Δ Γ : Context) :=
  { f : Δ.Point → Γ.Point // ∀ x, Δ.marked x → Γ.marked (f x) }

def Term (Γ : Context) (A : Judgment Γ) :=
  { t : (x : Γ.Point) → A.Witness x // ∀ x, Γ.marked x → A.marked x (t x) }

def terminal : Context := ⟨Unit, fun _ => True⟩

def pull {Δ Γ : Context} (A : Judgment Γ) (γ : Hom Δ Γ) : Judgment Δ :=
  ⟨fun x => A.Witness (γ.val x), fun x => A.marked (γ.val x)⟩

def extend (Γ : Context) (A : Judgment Γ) : Context :=
  ⟨(x : Γ.Point) × A.Witness x, fun xa => Γ.marked xa.1 ∧ A.marked xa.1 xa.2⟩

def model : Halaqa.HanbaliCwF where
  Ctx := Context
  Subst := Hom
  id := fun _ => ⟨fun x => x, fun _ h => h⟩
  comp := fun f g => ⟨fun x => f.val (g.val x), fun x h => f.property _ (g.property x h)⟩
  id_comp := fun _ => rfl
  comp_id := fun _ => rfl
  comp_assoc := fun _ _ _ => rfl
  asl := terminal
  toAsl := fun _ => ⟨fun _ => (), fun _ _ => True.intro⟩
  toAsl_uniq := fun f => Subtype.ext (funext fun x => by
    exact @Subsingleton.elim Unit inferInstance (f.val x) ())
  Hukm := Judgment
  Dalil := Term
  substHukm := pull
  substDalil := fun t γ => ⟨fun x => t.val (γ.val x), fun x h => t.property _ (γ.property x h)⟩
  substHukm_id := fun _ => rfl
  substHukm_comp := fun _ _ _ => rfl
  substDalil_id := fun _ => rfl
  substDalil_comp := fun _ _ _ => rfl
  ext := extend
  p := ⟨fun xa => xa.1, fun _ h => h.1⟩
  q := ⟨fun xa => xa.2, fun _ h => h.2⟩
  extSubst := fun γ t => ⟨fun x => ⟨γ.val x, t.val x⟩,
    fun x h => ⟨γ.property x h, t.property x h⟩⟩
  p_comp_extSubst := fun _ _ => rfl
  q_subst_extSubst := fun _ _ => rfl
  extSubst_uniq := fun s => Subtype.ext (funext fun x => by
    change s.val x = ⟨(s.val x).1, (s.val x).2⟩
    cases s.val x <;> rfl)

def products : HanbaliPi model where
  pi := fun A B => ⟨fun x => (a : A.Witness x) → B.Witness ⟨x, a⟩,
    fun x f => ∀ a, A.marked x a → B.marked ⟨x, a⟩ (f a)⟩
  lam := fun b => ⟨fun x a => b.val ⟨x, a⟩,
    fun x hx a ha => b.property ⟨x, a⟩ ⟨hx, ha⟩⟩
  eval := fun f => ⟨fun xa => f.val xa.1 xa.2,
    fun xa h => f.property xa.1 h.1 xa.2 h.2⟩
  beta := fun b => Subtype.ext (funext fun xa => by cases xa <;> rfl)
  eta := fun _ => rfl
  pi_subst := fun _ _ _ => rfl
  lam_subst := by intros; rfl

def sums : HanbaliSigma model where
  sigma := fun A B => ⟨fun x => (a : A.Witness x) × B.Witness ⟨x, a⟩,
    fun x ab => A.marked x ab.1 ∧ B.marked ⟨x, ab.1⟩ ab.2⟩
  pair := fun a b => ⟨fun x => ⟨a.val x, b.val x⟩,
    fun x h => ⟨a.property x h, b.property x h⟩⟩
  fst := fun s => ⟨fun x => (s.val x).1, fun x h => (s.property x h).1⟩
  snd := fun s => ⟨fun x => (s.val x).2, fun x h => (s.property x h).2⟩
  beta_fst := fun _ _ => rfl
  beta_snd := fun _ _ => rfl
  eta := fun s => Subtype.ext (funext fun x => by cases s.val x <;> rfl)
  sigma_subst := fun _ _ _ => rfl
  fst_subst := by intros; rfl
  snd_subst := by intros; rfl

/-- At the terminal context, only false defines a term. At the generic
extension, the local witness true is also present. -/
def qualification : Judgment terminal := ⟨fun _ => Bool, fun _ a => a = false⟩

def discharge : Judgment (extend terminal qualification) :=
  ⟨fun xa => PLift (xa.2 = false), fun _ _ => True⟩

def onlyGlobal : Term terminal qualification :=
  ⟨fun _ => false, fun _ _ => rfl⟩

theorem unique_in_base (a : Term terminal qualification) : a = onlyGlobal :=
  Subtype.ext (funext fun x => a.property x True.intro)

def communal : model.Dalil model.asl (sums.sigma qualification discharge) :=
  sums.pair (B := discharge) onlyGlobal ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩

theorem no_individual
    (f : model.Dalil model.asl (products.pi qualification discharge)) : False :=
  Bool.noConfusion ((products.eval f).val ⟨(), true⟩).down

theorem uniqueness_is_not_stable : ¬ StableUnique (C := model) onlyGlobal := by
  intro unique
  have h := unique (model.p (A := qualification)) (model.q (A := qualification))
  exact Bool.noConfusion (congrArg
    (fun t : Term (extend terminal qualification) (pull qualification model.p) =>
      t.val ⟨(), true⟩) h)

theorem generic_equation_fails :
    model.q (A := qualification) ≠ model.substDalil onlyGlobal model.p :=
  fun generic => uniqueness_is_not_stable ((stableUnique_iff_generic (C := model) onlyGlobal).mpr generic)

/-- All three facts hold in one instance of the abstract CwF interfaces. -/
theorem base_uniqueness_insufficient :
    (∀ a : Term terminal qualification, a = onlyGlobal) ∧
      Nonempty (model.Dalil model.asl (sums.sigma qualification discharge)) ∧
      (model.Dalil model.asl (products.pi qualification discharge) → False) :=
  ⟨unique_in_base, ⟨communal⟩, no_individual⟩

end Halaqa.HanbaliCwF.DischargeCases

-- Source formal/HanbaliCwFScopedDuties.lean at 171c02d4afdb74a1419a0b8b2cae78ae7e2b8e5d

/-!
# Scoped duties above CwF performance evidence

Research draft. The governing rule supplies the incidence of liability, the
release conditions, and the scope of an adopted mode change.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

inductive DutyMode
  | fardAyn
  | fardKifayah
  deriving DecidableEq, Repr

structure Duty (C : Halaqa.HanbaliCwF) (Γ : C.Ctx) where
  mode : DutyMode
  Liable : C.Hukm Γ
  Qualified : C.Hukm Γ
  Discharge : C.Hukm (C.ext Γ Qualified)

abbrev Duty.Bearer {Γ : C.Ctx} (D : Duty C Γ) := C.Dalil Γ D.Liable
abbrev Duty.Unit {Γ : C.Ctx} (D : Duty C Γ) := C.Dalil Γ D.Qualified

abbrev Duty.Performance {Γ : C.Ctx} (D : Duty C Γ) (unit : D.Unit) :=
  C.Dalil Γ (C.substHukm D.Discharge (C.singleSubst unit))

def Duty.EvidenceType {Γ : C.Ctx} (D : Duty C Γ) (P : HanbaliPi C)
    (S : HanbaliSigma C) : C.Hukm Γ :=
  match D.mode with
  | .fardAyn => P.pi D.Qualified D.Discharge
  | .fardKifayah => S.sigma D.Qualified D.Discharge

theorem Duty.evidenceType_of_communal {Γ : C.Ctx} (D : Duty C Γ)
    (P : HanbaliPi C) (S : HanbaliSigma C) (mode : D.mode = .fardKifayah) :
    D.EvidenceType P S = S.sigma D.Qualified D.Discharge := by
  unfold Duty.EvidenceType
  rw [mode]

abbrev Duty.Discharged {Γ : C.Ctx} (D : Duty C Γ) (P : HanbaliPi C)
    (S : HanbaliSigma C) := C.Dalil Γ (D.EvidenceType P S)

/-- The adopted rule relates bearers to their own performing units and
specifies which bearers share a communal discharge. -/
structure ReleaseRule {Γ : C.Ctx} (D : Duty C Γ) where
  direct : D.Bearer → D.Unit → Prop
  communal : D.Bearer → Prop

inductive Released {Γ : C.Ctx} {D : Duty C Γ} (rule : ReleaseRule D)
    (S : HanbaliSigma C) (x : D.Bearer) where
  | byDirect (unit : D.Unit) (own : rule.direct x unit) (b : D.Performance unit) :
      Released rule S x
  | byCommunal (mode : D.mode = .fardKifayah) (covered : rule.communal x)
      (d : C.Dalil Γ (S.sigma D.Qualified D.Discharge)) :
      Released rule S x

/-- Coverage is a premise of the release theorem. In individual mode it
identifies each bearer's own unit. In communal mode it identifies the people
whose liability the sufficient performance clears. -/
structure FullReleaseCoverage {Γ : C.Ctx} {D : Duty C Γ} (rule : ReleaseRule D) where
  individual : D.mode = .fardAyn → (x : D.Bearer) → { unit : D.Unit // rule.direct x unit }
  communal : D.mode = .fardKifayah → ∀ x, rule.communal x

def fullDischargeReleasesAll {Γ : C.Ctx} {D : Duty C Γ} {rule : ReleaseRule D}
    (P : HanbaliPi C) (S : HanbaliSigma C) (coverage : FullReleaseCoverage rule)
    (ev : D.Discharged P S) (x : D.Bearer) : Released rule S x := by
  cases mode : D.mode with
  | fardAyn =>
    let own := coverage.individual mode x
    have f : C.Dalil Γ (P.pi D.Qualified D.Discharge) :=
      transport (by simp only [Duty.EvidenceType, mode]) ev
    exact .byDirect own.val own.property (P.app f own.val)
  | fardKifayah =>
    have d : C.Dalil Γ (S.sigma D.Qualified D.Discharge) :=
      transport (D.evidenceType_of_communal P S mode) ev
    exact .byCommunal mode (coverage.communal mode x) d

theorem individual_release_has_direct_evidence {Γ : C.Ctx} {D : Duty C Γ}
    {rule : ReleaseRule D} {S : HanbaliSigma C} {x : D.Bearer}
    (mode : D.mode = .fardAyn) (r : Released rule S x) :
    ∃ unit, rule.direct x unit ∧ Nonempty (D.Performance unit) := by
  cases r with
  | byDirect unit own b => exact ⟨unit, own, ⟨b⟩⟩
  | byCommunal communal _ _ => cases mode.symm.trans communal

theorem release_requires_coverage {Γ : C.Ctx} {D : Duty C Γ}
    {rule : ReleaseRule D} {S : HanbaliSigma C} {x : D.Bearer}
    (noDirect : ∀ unit, ¬ rule.direct x unit) (noCommunal : ¬ rule.communal x)
    (r : Released rule S x) : False := by
  cases r with
  | byDirect unit own _ => exact noDirect unit own
  | byCommunal _ covered _ => exact noCommunal covered

def Duty.subst {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ) : Duty C Δ where
  mode := D.mode
  Liable := C.substHukm D.Liable γ
  Qualified := C.substHukm D.Qualified γ
  Discharge := C.substHukm D.Discharge (C.liftSubst (A := D.Qualified) γ)

theorem Duty.evidence_subst {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ)
    (P : HanbaliPi C) (S : HanbaliSigma C) :
    C.substHukm (D.EvidenceType P S) γ = (D.subst γ).EvidenceType P S := by
  cases mode : D.mode with
  | fardAyn =>
    simpa only [Duty.EvidenceType, Duty.subst, mode] using P.pi_subst γ D.Qualified D.Discharge
  | fardKifayah =>
    simpa only [Duty.EvidenceType, Duty.subst, mode] using S.sigma_subst γ D.Qualified D.Discharge

def Duty.reindexDischarge {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ)
    (P : HanbaliPi C) (S : HanbaliSigma C) (ev : D.Discharged P S) :
    (D.subst γ).Discharged P S :=
  transport (D.evidence_subst γ P S) (C.substDalil ev γ)

structure TaayyunWitness (C : Halaqa.HanbaliCwF) {Γ : C.Ctx} (A : C.Hukm Γ) where
  unit : C.Dalil Γ A
  generic : C.q (A := A) = C.substDalil unit C.p

private theorem cancelTransport {Γ : C.Ctx} {A B : C.Hukm Γ} (eq : A = B)
    (t : C.Dalil Γ B) : transport eq (transport eq.symm t) = t := by
  cases eq
  rfl

theorem stableUnique_subst {Δ Γ : C.Ctx} {A : C.Hukm Γ} {a : C.Dalil Γ A}
    (unique : StableUnique a) (γ : C.Subst Δ Γ) : StableUnique (C.substDalil a γ) := by
  intro Θ δ t
  let eq := C.substHukm_comp A γ δ
  calc
    t = transport eq (transport eq.symm t) := (cancelTransport eq t).symm
    _ = transport eq (C.substDalil a (C.comp γ δ)) :=
      congrArg (transport eq) (unique (C.comp γ δ) (transport eq.symm t))
    _ = C.substDalil (C.substDalil a γ) δ := C.substDalil_comp a γ δ

def TaayyunWitness.subst {Δ Γ : C.Ctx} {A : C.Hukm Γ} (w : TaayyunWitness C A)
    (γ : C.Subst Δ Γ) : TaayyunWitness C (C.substHukm A γ) where
  unit := C.substDalil w.unit γ
  generic := by
    let p := C.p (A := A)
    let pPull := C.p (A := C.substHukm A γ)
    let lift := C.liftSubst (A := A) γ
    have project : C.comp p lift = C.comp γ pPull := p_liftSubst γ
    have lifted : C.substDalil (C.q (A := A)) lift ≍
        C.substDalil (C.substDalil w.unit p) lift :=
      heq_of_eq (congrArg (fun t => C.substDalil t lift) w.generic)
    have reindex {ρ τ : C.Subst (C.ext Δ (C.substHukm A γ)) Γ} (eq : ρ = τ) :
        C.substDalil w.unit ρ ≍ C.substDalil w.unit τ := by
      cases eq
      rfl
    have throughLift := (q_liftSubst_heq (A := A) γ).symm.trans lifted
    have alongProjection := (substDalil_comp_heq w.unit p lift).trans (reindex project)
    exact eq_of_heq
      (throughLift.trans (alongProjection.trans (substDalil_comp_heq w.unit γ pPull).symm))

/-- A governing rule approves a promotion for the particular duty and context. -/
structure Taayyun {Γ : C.Ctx} (D : Duty C Γ)
    (adopted : {Δ : C.Ctx} → Duty C Δ → Prop) where
  communal : D.mode = .fardKifayah
  witness : TaayyunWitness C D.Qualified
  approved : adopted D

def Taayyun.promoted {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (_r : Taayyun D adopted) : Duty C Γ :=
  { D with mode := .fardAyn }

def Taayyun.communalToPromotedAyn {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (r : Taayyun D adopted)
    (P : HanbaliPi C) (S : HanbaliSigma C) (d : D.Discharged P S) :
    r.promoted.Discharged P S := by
  have ev : C.Dalil Γ (S.sigma D.Qualified D.Discharge) :=
    transport (D.evidenceType_of_communal P S r.communal) d
  exact communalToIndividualOfGeneric P S r.witness.unit r.witness.generic ev

def Taayyun.promotedAynToCommunal {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (r : Taayyun D adopted)
    (P : HanbaliPi C) (S : HanbaliSigma C) (f : r.promoted.Discharged P S) :
    D.Discharged P S :=
  transport (D.evidenceType_of_communal P S r.communal).symm
    (individualToCommunal P S r.witness.unit f)

/-- Performance and uniqueness reindex structurally. Promotion at the new
scope uses the governing rule's approval for that scope. -/
def Taayyun.subst {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop} (r : Taayyun D adopted)
    (γ : C.Subst Δ Γ) (approved : adopted (D.subst γ)) :
    Taayyun (D.subst γ) adopted :=
  ⟨r.communal, r.witness.subst γ, approved⟩

theorem Taayyun.promoted_subst {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop} (r : Taayyun D adopted)
    (γ : C.Subst Δ Γ) (approved : adopted (D.subst γ)) :
    (r.subst γ approved).promoted = r.promoted.subst γ := by
  cases D
  rfl

theorem no_promotion_without_approval {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (refused : ¬ adopted D)
    (r : Taayyun D adopted) : False :=
  refused r.approved

end Halaqa.HanbaliCwF

-- Source formal/HanbaliCwFScopedDutiesCases.lean at 035d4d5eeaf27aeb4447df7e29189b861dd48bca

namespace Halaqa.HanbaliCwF.ScopedDutyCases

open DischargeCases (Judgment Term terminal extend model products sums)

def residents : Judgment terminal := ⟨fun _ => Bool, fun _ _ => True⟩

/-- A pair records which of the two residents participated. Both are needed. -/
def quorum : Judgment terminal :=
  ⟨fun _ => Bool × Bool, fun _ participation => participation = (true, true)⟩

def performed : Judgment (extend terminal quorum) :=
  ⟨fun x => PLift (x.2 = (true, true)), fun _ _ => True⟩

def duty (mode : DutyMode) : Duty model terminal := ⟨mode, residents, quorum, performed⟩

def resident (who : Bool) : Term terminal residents :=
  ⟨fun _ => who, fun _ _ => True.intro⟩

def both : Term terminal quorum := ⟨fun _ => (true, true), fun _ _ => rfl⟩

def discharge : (duty .fardKifayah).Discharged products sums :=
  sums.pair (B := performed) both ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩

def releaseRule (mode : DutyMode) : ReleaseRule (duty mode) :=
  ⟨fun _ _ => False, fun _ => True⟩

def communalCoverage : FullReleaseCoverage (releaseRule .fardKifayah) where
  individual := fun impossible => nomatch impossible
  communal := fun _ _ => True.intro

def quorum_releases_either_bearer (who : Bool) :
    Released (releaseRule .fardKifayah) sums (resident who) :=
  fullDischargeReleasesAll products sums communalCoverage discharge (resident who)

theorem one_person_fails_quorum
    (one : Term terminal quorum) (onlyFirst : one.val () = (true, false)) : False := by
  have h := (one.property () True.intro).symm.trans onlyFirst
  exact Bool.noConfusion (congrArg Prod.snd h)

theorem communal_route_cannot_release_an_individual_duty (who : Bool)
    (r : Released (releaseRule .fardAyn) sums (resident who)) : False := by
  obtain ⟨_, own, _⟩ := individual_release_has_direct_evidence rfl r
  exact own

def outsideReleaseScope : ReleaseRule (duty .fardKifayah) :=
  ⟨fun _ _ => False, fun _ => False⟩

theorem communal_evidence_needs_release_scope (who : Bool)
    (r : Released outsideReleaseScope sums (resident who)) : False :=
  release_requires_coverage (fun _ h => h) (fun h => h) r

end Halaqa.HanbaliCwF.ScopedDutyCases

-- Source formal/HanbaliCwFScopedDutiesCriteria.lean at 035d4d5eeaf27aeb4447df7e29189b861dd48bca

/-!
# Charter scope and sufficient performing units

Research draft. A charter supplies an approval predicate and a proof that
approval carries along its declared refinements. Sufficiency criteria build
the performance type consumed by a duty, with a separate participation type.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

/-- A preservation law for existing approvals along charter-scoped refinements. -/
structure CharterApproval (C : Halaqa.HanbaliCwF)
    (adopted : {Γ : C.Ctx} → Duty C Γ → Prop) where
  inScope : {Δ Γ : C.Ctx} → Duty C Γ → C.Subst Δ Γ → Prop
  preserves : ∀ {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ),
    adopted D → inScope D γ → adopted (D.subst γ)

/-- A source approval can be cited at the destination along a scoped refinement. -/
def Taayyun.carry {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop}
    (r : Taayyun D adopted) (charter : CharterApproval C adopted) (γ : C.Subst Δ Γ)
    (inScope : charter.inScope D γ) : Taayyun (D.subst γ) adopted :=
  r.subst γ (charter.preserves D γ r.approved inScope)

theorem Taayyun.carried_promotion {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop}
    (r : Taayyun D adopted) (charter : CharterApproval C adopted) (γ : C.Subst Δ Γ)
    (inScope : charter.inScope D γ) :
    (r.carry charter γ inScope).promoted = r.promoted.subst γ :=
  r.promoted_subst γ (charter.preserves D γ r.approved inScope)

/-- Participation is available to clients that need it. Constructing a duty
uses the type of sufficient units and its performance evidence. -/
structure SufficiencyCriterion (C : Halaqa.HanbaliCwF) (Γ : C.Ctx) where
  Agent : C.Hukm Γ
  Qualified : C.Hukm Γ
  Member : C.Hukm (C.ext (C.ext Γ Qualified) (C.substHukm Agent (C.p (A := Qualified))))

def SufficiencyCriterion.toDuty {Γ : C.Ctx} (criterion : SufficiencyCriterion C Γ)
    (mode : DutyMode) (liable : C.Hukm Γ)
    (discharge : C.Hukm (C.ext Γ criterion.Qualified)) : Duty C Γ :=
  ⟨mode, liable, criterion.Qualified, discharge⟩

/-- The equality judgment for the selected individual is supplied by the model. -/
def singleAgentCriterion {Γ : C.Ctx} (Agent : C.Hukm Γ)
    (equality : C.Hukm (C.ext (C.ext Γ Agent) (C.substHukm Agent (C.p (A := Agent))))) :
    SufficiencyCriterion C Γ :=
  ⟨Agent, Agent, equality⟩

/-- Qualify a candidate coalition by pairing it with its threshold evidence.
Membership is reindexed along the map that projects out the coalition. -/
def coalitionQuorumCriterion (S : HanbaliSigma C) {Γ : C.Ctx}
    (Agent Coalition : C.Hukm Γ) (MeetsQuorum : C.Hukm (C.ext Γ Coalition))
    (InCoalition :
      C.Hukm (C.ext (C.ext Γ Coalition) (C.substHukm Agent (C.p (A := Coalition))))) :
    SufficiencyCriterion C Γ := by
  let Q := S.sigma Coalition MeetsQuorum
  let pQ := C.p (A := Q)
  let pCoalition := C.p (A := Coalition)
  let witness := transport (S.sigma_subst pQ Coalition MeetsQuorum) (C.q (A := Q))
  let project := C.extSubst (A := Coalition) pQ (S.fst witness)
  have base : C.comp pCoalition project = pQ := C.p_comp_extSubst pQ (S.fst witness)
  have agents : C.substHukm (C.substHukm Agent pCoalition) project = C.substHukm Agent pQ :=
    (C.substHukm_comp Agent pCoalition project).symm.trans
      (congrArg (fun γ => C.substHukm Agent γ) base)
  let A := C.substHukm Agent pQ
  let pAgent := C.p (A := A)
  have eq : C.substHukm (C.substHukm Agent pCoalition) (C.comp project pAgent) =
      C.substHukm A pAgent :=
    (C.substHukm_comp (C.substHukm Agent pCoalition) project pAgent).trans
      (congrArg (fun B => C.substHukm B pAgent) agents)
  let projectWithAgent := C.extSubst (A := C.substHukm Agent pCoalition)
    (C.comp project pAgent) (transport eq.symm (C.q (A := A)))
  exact ⟨Agent, Q, C.substHukm InCoalition projectWithAgent⟩

/-- Unpack the generic pair in the sum extension to evaluate the supplied
two-agent eligibility criterion. -/
def pairQuorumType (S : HanbaliSigma C) {Γ : C.Ctx} (Agent : C.Hukm Γ)
    (Distinct : C.Hukm (C.ext (C.ext Γ Agent) (C.substHukm Agent (C.p (A := Agent))))) :
    C.Hukm Γ := by
  let Second := C.substHukm Agent (C.p (A := Agent))
  let Pairs := S.sigma Agent Second
  let γ := C.p (A := Pairs)
  let pair := transport (S.sigma_subst γ Agent Second) (C.q (A := Pairs))
  let lift := C.liftSubst (A := Agent) γ
  let first := C.singleSubst (S.fst pair)
  let second := transport (C.substHukm_comp Second lift first).symm (S.snd pair)
  let unpack := C.extSubst (A := Second) (C.comp lift first) second
  exact S.sigma Pairs (C.substHukm Distinct unpack)

def pairQuorumCriterion (S : HanbaliSigma C) {Γ : C.Ctx} (Agent : C.Hukm Γ)
    (Distinct : C.Hukm (C.ext (C.ext Γ Agent) (C.substHukm Agent (C.p (A := Agent)))))
    (InPair : C.Hukm (C.ext (C.ext Γ (pairQuorumType S Agent Distinct))
      (C.substHukm Agent (C.p (A := pairQuorumType S Agent Distinct))))) :
    SufficiencyCriterion C Γ :=
  ⟨Agent, pairQuorumType S Agent Distinct, InPair⟩

end Halaqa.HanbaliCwF

-- Source formal/HanbaliCwFScopedDutiesCriteriaCases.lean at 035d4d5eeaf27aeb4447df7e29189b861dd48bca

namespace Halaqa.HanbaliCwF.CharterScopeCases

open DischargeCases (Context Judgment Term terminal extend pull model sums products)
open ScopedDutyCases (residents)

def soleAgent : Judgment terminal := ⟨fun _ => Unit, fun _ _ => True⟩

def sameAgent : Judgment (extend (extend terminal soleAgent) (pull soleAgent model.p)) :=
  ⟨fun x => PLift (x.1.2 = x.2), fun _ _ => True⟩

def single : SufficiencyCriterion model terminal := singleAgentCriterion soleAgent sameAgent

def performed : Judgment (extend terminal single.Qualified) :=
  ⟨fun _ => Unit, fun _ _ => True⟩

def original : Duty model terminal :=
  single.toDuty .fardKifayah soleAgent performed

def sole : Term terminal single.Qualified := ⟨fun _ => (), fun _ _ => True.intro⟩

def uniqueUnit : TaayyunWitness model original.Qualified where
  unit := sole
  generic := Subtype.ext (funext fun _ => @Subsingleton.elim Unit inferInstance _ _)

/-- The fixture permits carrying a communal approval to a context with exactly
one marked point. The original approval also supplies the communal mode. -/
def oneMarked (Γ : Context) : Prop :=
  ∃ a, Γ.marked a ∧ ∀ b, Γ.marked b → b = a

def approved {Γ : model.Ctx} (D : Duty model Γ) : Prop :=
  D.mode = .fardKifayah ∧ ∀ a b, Γ.marked a → Γ.marked b → a = b

def charter : CharterApproval model approved where
  inScope := fun {Δ} {_} _ _ => oneMarked Δ
  preserves := fun _ _ prior ⟨_, _, only⟩ =>
    ⟨prior.1, fun a b ha hb => (only a ha).trans (only b hb).symm⟩

def originalRuling : Taayyun original approved :=
  ⟨rfl, uniqueUnit, ⟨rfl, fun a b _ _ => @Subsingleton.elim Unit inferInstance a b⟩⟩

def within : Context := ⟨Bool, fun b => b = false⟩
def outside : Context := ⟨Bool, fun _ => True⟩

def withinRefinement : model.Subst within terminal := model.toAsl within
def outsideRefinement : model.Subst outside terminal := model.toAsl outside

theorem within_scope : charter.inScope original withinRefinement :=
  ⟨false, rfl, fun _ h => h⟩

def withinRuling : Taayyun (original.subst withinRefinement) approved :=
  originalRuling.carry charter withinRefinement within_scope

theorem promotion_carries_within_scope :
    withinRuling.promoted = originalRuling.promoted.subst withinRefinement :=
  originalRuling.carried_promotion charter withinRefinement within_scope

theorem outside_scope : ¬ charter.inScope original outsideRefinement := by
  intro scope
  obtain ⟨_, _, only⟩ := scope
  exact Bool.noConfusion ((only false True.intro).trans (only true True.intro).symm)

theorem outside_approval_refused : ¬ approved (original.subst outsideRefinement) :=
  fun h => Bool.noConfusion (h.2 false true True.intro True.intro)

def originalDischarge : original.Discharged products sums :=
  sums.pair (B := performed) sole ⟨fun _ => (), fun _ _ => True.intro⟩

/-- The same original ruling, uniqueness witness and performance evidence have
a refinement where the charter's approval is unavailable. -/
theorem uniqueness_and_performance_do_not_carry_approval :
    Nonempty (TaayyunWitness model (original.subst outsideRefinement).Qualified) ∧
    Nonempty ((original.subst outsideRefinement).Discharged products sums) ∧
    (Taayyun (original.subst outsideRefinement) approved → False) :=
  ⟨⟨uniqueUnit.subst outsideRefinement⟩,
    ⟨original.reindexDischarge outsideRefinement products sums originalDischarge⟩,
    no_promotion_without_approval outside_approval_refused⟩

def candidates : Judgment terminal :=
  ⟨fun _ => Bool × Bool, fun _ _ => True⟩

def threshold : Judgment (extend terminal candidates) :=
  ⟨fun x => PLift (x.2 = (true, true)), fun _ _ => True⟩

def participates : Judgment (extend (extend terminal candidates) (pull residents model.p)) :=
  ⟨fun x => PLift ((match (x.2 : Bool) with
    | false => (x.1.2.1 : Bool)
    | true => (x.1.2.2 : Bool)) = true), fun _ _ => True⟩

def coalition : SufficiencyCriterion model terminal :=
  coalitionQuorumCriterion sums residents candidates threshold participates

def both : Term terminal coalition.Qualified :=
  ⟨fun _ => ⟨(true, true), ⟨rfl⟩⟩, fun _ _ => ⟨True.intro, True.intro⟩⟩

def both_participate (who : Bool) :
    coalition.Member.Witness ⟨⟨(), both.val ()⟩, who⟩ :=
  ⟨by cases who <;> rfl⟩

theorem solo_candidate_not_sufficient
    (unit : Term terminal coalition.Qualified) (solo : (unit.val ()).1 = (true, false)) : False :=
  Bool.noConfusion (congrArg Prod.snd (solo.symm.trans (unit.val ()).2.down))

def distinct : Judgment (extend (extend terminal residents) (pull residents model.p)) :=
  ⟨fun x => PLift (x.1.2 ≠ x.2), fun _ _ => True⟩

def orderedUnits : Judgment terminal := pairQuorumType sums residents distinct

def listed : Judgment (extend (extend terminal orderedUnits) (pull residents model.p)) :=
  ⟨fun x => PLift (x.2 = x.1.2.1.1 ∨ x.2 = x.1.2.1.2), fun _ _ => True⟩

def pairCriterion : SufficiencyCriterion model terminal :=
  pairQuorumCriterion sums residents distinct listed

def firstThenSecond : Term terminal pairCriterion.Qualified :=
  ⟨fun _ => ⟨⟨false, true⟩, ⟨fun h => Bool.noConfusion h⟩⟩,
    fun _ _ => ⟨⟨True.intro, True.intro⟩, True.intro⟩⟩

def secondThenFirst : Term terminal pairCriterion.Qualified :=
  ⟨fun _ => ⟨⟨true, false⟩, ⟨fun h => Bool.noConfusion h⟩⟩,
    fun _ _ => ⟨⟨True.intro, True.intro⟩, True.intro⟩⟩

theorem repeated_agent_fails_pair
    (unit : Term terminal pairCriterion.Qualified)
    (repeated : (unit.val ()).1.1 = (unit.val ()).1.2) : False :=
  (unit.val ()).2.down repeated

/-- Two eligible people can give two distinct witnesses in an ordered representation. -/
theorem swapping_pair_changes_witness : firstThenSecond ≠ secondThenFirst := by
  intro equal
  exact Bool.noConfusion (congrArg
    (fun unit : Term terminal pairCriterion.Qualified => (unit.val ()).1.1) equal)

end Halaqa.HanbaliCwF.CharterScopeCases

-- Source formal/HanbaliCwFScopedRulings.lean at 171c02d4afdb74a1419a0b8b2cae78ae7e2b8e5d

/-!
# Scoped authority rulings

Research draft. The governing policy supplies the standing judgment and
approval for an issuer and duty. A charter states where those premises can be
carried. Performance and uniqueness stay in the evidence layer.
-/

namespace Halaqa.HanbaliCwF

universe u

variable {C : Halaqa.HanbaliCwF}

structure AuthorityPolicy (C : Halaqa.HanbaliCwF) where
  Issuer : Type u
  Standing : {Γ : C.Ctx} → Issuer → Duty C Γ → C.Hukm Γ
  approved : {Γ : C.Ctx} → Issuer → Duty C Γ → Prop

/-- Standing and approval are indexed by the same issuer and target duty. -/
structure AuthorityRuling (policy : AuthorityPolicy C) (Γ : C.Ctx) where
  issuer : policy.Issuer
  duty : Duty C Γ
  standing : C.Dalil Γ (policy.Standing issuer duty)
  promotion : Taayyun duty (policy.approved issuer)

def AuthorityRuling.activeDuty {Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) : Duty C Γ :=
  r.promotion.promoted

def AuthorityRuling.transferDischarge {Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (P : HanbaliPi C) (S : HanbaliSigma C)
    (d : r.duty.Discharged P S) : r.activeDuty.Discharged P S :=
  r.promotion.communalToPromotedAyn P S d

/-- A release names the bearer's own performing unit and its direct evidence. -/
def AuthorityRuling.extractDirectDischarge {Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) {S : HanbaliSigma C} {rule : ReleaseRule r.activeDuty}
    {x : r.activeDuty.Bearer} (rel : Released rule S x) :
    (unit : r.activeDuty.Unit) × { _e : r.activeDuty.Performance unit // rule.direct x unit } :=
  match rel with
  | .byDirect unit own e => ⟨unit, ⟨e, own⟩⟩
  | .byCommunal mode _ _ => nomatch mode

/-- An issuer's charter carries both premises within the declared scope. -/
structure AuthorityCharter (policy : AuthorityPolicy C) (issuer : policy.Issuer) where
  approval : CharterApproval C (policy.approved issuer)
  standing_subst : ∀ {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ),
    approval.inScope D γ →
    C.substHukm (policy.Standing issuer D) γ = policy.Standing issuer (D.subst γ)

/-- Reissue in a destination context with the premises required there. -/
def AuthorityRuling.subst {Δ Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (γ : C.Subst Δ Γ)
    (standing : C.Dalil Δ (policy.Standing r.issuer (r.duty.subst γ)))
    (approved : policy.approved r.issuer (r.duty.subst γ)) :
    AuthorityRuling policy Δ :=
  ⟨r.issuer, r.duty.subst γ, standing, r.promotion.subst γ approved⟩

def AuthorityRuling.carry {Δ Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (charter : AuthorityCharter policy r.issuer)
    (γ : C.Subst Δ Γ) (inScope : charter.approval.inScope r.duty γ) :
    AuthorityRuling policy Δ :=
  ⟨r.issuer, r.duty.subst γ,
    transport (charter.standing_subst r.duty γ inScope) (C.substDalil r.standing γ),
    r.promotion.carry charter.approval γ inScope⟩

theorem AuthorityRuling.activeDuty_carry {Δ Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (charter : AuthorityCharter policy r.issuer)
    (γ : C.Subst Δ Γ) (inScope : charter.approval.inScope r.duty γ) :
    (r.carry charter γ inScope).activeDuty = r.activeDuty.subst γ :=
  r.promotion.carried_promotion charter.approval γ inScope

/-- A morphism into an extension supplies evidence of its condition. -/
def conditionOfRefinement {Δ Γ : C.Ctx} {Cond : C.Hukm Γ}
    (γ : C.Subst Δ (C.ext Γ Cond)) :
    C.Dalil Δ (C.substHukm Cond (C.comp (C.p (A := Cond)) γ)) :=
  transport (C.substHukm_comp Cond C.p γ).symm (C.substDalil (C.q (A := Cond)) γ)

/-- Refuting the condition along every base substitution excludes all
refinements into the gated context. -/
theorem no_refinement_through_refuted_condition {Δ Γ : C.Ctx} {Cond : C.Hukm Γ}
    (refuted : ∀ γ : C.Subst Δ Γ, C.Dalil Δ (C.substHukm Cond γ) → False)
    (γ : C.Subst Δ (C.ext Γ Cond)) : False :=
  refuted (C.comp (C.p (A := Cond)) γ) (conditionOfRefinement γ)

end Halaqa.HanbaliCwF

-- Source formal/HanbaliCwFScopedRulingsCases.lean at 171c02d4afdb74a1419a0b8b2cae78ae7e2b8e5d

namespace Halaqa.HanbaliCwF.AuthorityRulingCases

open DischargeCases (Judgment terminal extend model products sums)
open CharterScopeCases
  (original originalRuling originalDischarge sole within withinRefinement within_scope
    outside outsideRefinement outside_approval_refused)

/-- In this fixture, only the named issuer holds standing, and the charter's
approval predicate checks the particular duty and destination independently. -/
def policy : AuthorityPolicy model where
  Issuer := Bool
  Standing := fun issuer _ => ⟨fun _ => PLift (issuer = true), fun _ _ => True⟩
  approved := fun _ duty => CharterScopeCases.approved duty

def issued : AuthorityRuling policy terminal where
  issuer := true
  duty := original
  standing := ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩
  promotion := originalRuling

def governingCharter (issuer : policy.Issuer) : AuthorityCharter policy issuer where
  approval := {
    inScope := fun duty γ => CharterScopeCases.charter.inScope duty γ
    preserves := fun duty γ root scope =>
      CharterScopeCases.charter.preserves duty γ root scope }
  standing_subst := by intros; rfl

def carried : AuthorityRuling policy within :=
  issued.carry (governingCharter issued.issuer) withinRefinement within_scope

theorem active_duty_carries_within_scope :
    carried.activeDuty = issued.activeDuty.subst withinRefinement :=
  issued.activeDuty_carry (governingCharter issued.issuer) withinRefinement within_scope

def promotedDischarge : issued.activeDuty.Discharged products sums :=
  issued.transferDischarge products sums originalDischarge

def release : ReleaseRule issued.activeDuty := ⟨fun _ _ => True, fun _ => True⟩

def coverage : FullReleaseCoverage release where
  individual := fun _ _ => ⟨sole, True.intro⟩
  communal := fun _ _ => True.intro

def directEvidence :
    (unit : issued.activeDuty.Unit) ×
      { _e : issued.activeDuty.Performance unit // release.direct sole unit } :=
  issued.extractDirectDischarge (fullDischargeReleasesAll products sums coverage promotedDischarge sole)

theorem wrong_issuer_lacks_standing
    (evidence : model.Dalil terminal (policy.Standing false original)) : False :=
  Bool.noConfusion (evidence.val ()).down

theorem approval_for_unqualified_issuer : policy.approved false original :=
  originalRuling.approved

/-- An approved duty still requires standing from its named issuer. -/
theorem approval_without_standing_cannot_activate
    (r : AuthorityRuling policy terminal) (issuer : r.issuer = false)
    (sameDuty : r.duty = original) : False := by
  apply wrong_issuer_lacks_standing
  rw [← issuer, ← sameDuty]
  exact r.standing

theorem outside_refinement_retains_evidence :
    Nonempty (model.Dalil outside (policy.Standing issued.issuer (issued.duty.subst outsideRefinement))) ∧
    Nonempty (TaayyunWitness model (issued.duty.subst outsideRefinement).Qualified) :=
  ⟨⟨model.substDalil issued.standing outsideRefinement⟩,
    ⟨issued.promotion.witness.subst outsideRefinement⟩⟩

theorem outside_refinement_cannot_activate_duty
    (r : AuthorityRuling policy outside) (sameDuty : r.duty = original.subst outsideRefinement) :
    False := by
  have accepted : CharterScopeCases.approved r.duty := r.promotion.approved
  exact outside_approval_refused (sameDuty ▸ accepted)

def emergencyCondition : Judgment terminal := ⟨fun _ => Empty, fun _ _ => True⟩

theorem refuted_emergency_blocks_refinement
    (γ : model.Subst terminal (extend terminal emergencyCondition)) : False :=
  no_refinement_through_refuted_condition (C := model) (Cond := emergencyCondition)
    (fun _ evidence => (evidence.val () : Empty).elim) γ

end Halaqa.HanbaliCwF.AuthorityRulingCases

#print axioms Halaqa.HanbaliCwF.stableUnique_iff_generic
#print axioms Halaqa.HanbaliCwF.TaayyunWitness.subst
#print axioms Halaqa.HanbaliCwF.AuthorityRuling.activeDuty_carry
#print axioms Halaqa.HanbaliCwF.AuthorityRuling.extractDirectDischarge
#print axioms Halaqa.HanbaliCwF.AuthorityRulingCases.approval_without_standing_cannot_activate
#print axioms Halaqa.HanbaliCwF.AuthorityRulingCases.outside_refinement_cannot_activate_duty
#print axioms Halaqa.HanbaliCwF.AuthorityRulingCases.refuted_emergency_blocks_refinement
