import ContextAlgebra

/-! The typed review model for the objective-intake draft. Wire parsing, source
fidelity, evidence verification and adoption are external to this model. -/
namespace Halaqa.ObjectiveIntake

open ContextAlgebra (Wires Outcome)

structure SourceRef where
  document : String
  revision : String
  clause : String
  deriving DecidableEq

structure Scope where
  circle : String
  charter : String
  profile : String
  profileRevision : String
  actor : String
  action : String
  objectId : String
  purpose : String
  phase : String
  deriving DecidableEq

inductive Role where
  | guards | informs | requiresReview
  deriving DecidableEq

inductive Exposure where
  | action | omission | either
  deriving DecidableEq

structure Objective (Criterion : Type) where
  id : String
  source : SourceRef
  scope : Scope
  aim : String
  criterion : Criterion

structure Concern where
  id : String
  source : SourceRef
  scope : Scope
  affected : String
  risk : String
  exposure : Exposure
  objectives : List String
  role : Role

structure Link where
  concern : String
  role : Role
  deriving DecidableEq

structure Basis where
  source : SourceRef
  scope : Scope
  objectives : List String
  links : List Link
  principle : String
  authorityRefs : List String

def Basis.Valid (basis : Basis) (objectives : List (Objective Criterion))
    (concerns : List Concern) : Prop :=
  basis.objectives ≠ [] ∧ basis.objectives.Nodup ∧
  basis.links ≠ [] ∧ (basis.links.map Link.concern).Nodup ∧
  (∀ id ∈ basis.objectives, ∃ o ∈ objectives, o.id = id ∧ o.scope = basis.scope) ∧
  (∀ link ∈ basis.links, ∃ c ∈ concerns,
    c.id = link.concern ∧ c.scope = basis.scope ∧ c.role = link.role ∧
    c.objectives ≠ [] ∧ c.objectives.Nodup ∧
    (∀ id ∈ c.objectives, ∃ o ∈ objectives, o.id = id ∧ o.scope = c.scope) ∧
    ∃ id ∈ basis.objectives, id ∈ c.objectives) ∧
  (∀ id ∈ basis.objectives, ∃ link ∈ basis.links, ∃ c ∈ concerns,
    c.id = link.concern ∧ c.scope = basis.scope ∧ c.role = link.role ∧ id ∈ c.objectives)

instance (basis : Basis) (objectives : List (Objective Criterion)) (concerns : List Concern) :
    Decidable (basis.Valid objectives concerns) := by
  unfold Basis.Valid
  infer_instance

theorem valid_link_respects_scope_and_role
    {basis : Basis} {objectives : List (Objective Criterion)} {concerns : List Concern}
    (valid : basis.Valid objectives concerns) {link : Link} (present : link ∈ basis.links) :
    ∃ c ∈ concerns, c.id = link.concern ∧ c.scope = basis.scope ∧ c.role = link.role := by
  obtain ⟨c, mem, id, scope, role, _⟩ := valid.2.2.2.2.2.1 link present
  exact ⟨c, mem, id, scope, role⟩

inductive Plane where
  | authorization | normative | validity

inductive Ruling where
  | w | n | m | k | h
  deriving DecidableEq

inductive Validity where
  | preserves | nullifies
  deriving DecidableEq

structure Guard (Atom : Type) where
  conditions : List Atom
  impediments : List Atom
  deriving DecidableEq

def Guard.Valid (g : Guard Atom) : Prop :=
  g.conditions.Nodup ∧ g.impediments.Nodup ∧
  ∀ a ∈ g.conditions, a ∉ g.impediments

instance [DecidableEq Atom] (g : Guard Atom) : Decidable g.Valid := by
  unfold Guard.Valid
  infer_instance

inductive Proposal (Atom : Type) : Plane → Type where
  | authorization (guard : Guard Atom) (valid : guard.Valid)
      (nonempty : guard.conditions ≠ [] ∨ guard.impediments ≠ []) :
      Proposal Atom .authorization
  | normative (guard : Guard Atom) (valid : guard.Valid) (rulings : List Ruling)
      (nonempty : rulings ≠ []) (unique : rulings.Nodup) : Proposal Atom .normative
  | validity (guard : Guard Atom) (valid : guard.Valid) (verdicts : List Validity)
      (nonempty : verdicts ≠ []) (unique : verdicts.Nodup) : Proposal Atom .validity

structure CandidateRule (Atom : Type) (plane : Plane) where
  basis : Basis
  proposal : Proposal Atom plane

def CandidateRule.guard (rule : CandidateRule Atom plane) : Guard Atom :=
  match rule.proposal with
  | .authorization guard _ _ => guard
  | .normative guard _ _ _ _ => guard
  | .validity guard _ _ _ _ => guard

/-- An interpretation of the atoms of one vocabulary as atoms of another. -/
def Guard.rename (g : Guard Atom) (σ : Atom → Target) : Guard Target :=
  ⟨g.conditions.map σ, g.impediments.map σ⟩

@[simp] theorem Guard.rename_id (g : Guard Atom) : g.rename id = g := by
  cases g
  simp [rename]

theorem Guard.rename_comp (g : Guard Atom) (σ : Atom → Target) (τ : Target → Third) :
    (g.rename σ).rename τ = g.rename (τ ∘ σ) := by
  cases g
  simp [rename, List.map_map]

theorem Guard.rename_valid (g : Guard Atom) (σ : Atom → Target)
    (injective : Function.Injective σ) (valid : g.Valid) : (g.rename σ).Valid := by
  simp only [rename, Valid, List.Nodup, List.pairwise_map] at valid ⊢
  refine ⟨valid.1.imp (fun neq eq => neq (injective eq)),
    valid.2.1.imp (fun neq eq => neq (injective eq)), ?_⟩
  intro atom fromConditions fromImpediments
  obtain ⟨condition, hc, rfl⟩ := List.mem_map.mp fromConditions
  obtain ⟨impediment, hi, imageEq⟩ := List.mem_map.mp fromImpediments
  exact valid.2.2 condition hc ((injective imageEq : impediment = condition) ▸ hi)

def Guard.resolve (g : Guard Atom) (evidence : Atom → Wires) : Outcome :=
  ContextAlgebra.gate (g.conditions.map evidence) (g.impediments.map evidence)

theorem Guard.resolve_rename (g : Guard Atom) (σ : Atom → Target) (evidence : Target → Wires) :
    (g.rename σ).resolve evidence = g.resolve (evidence ∘ σ) := by
  simp [rename, resolve, List.map_map]

/-- Total model semantics for the conjunctive guard fragment. -/
def Guard.Satisfies (g : Guard Atom) (valuation : Atom → Bool) : Prop :=
  g.conditions.all valuation = true ∧ g.impediments.all (fun a => !valuation a) = true

theorem Guard.satisfaction_rename (g : Guard Atom) (σ : Atom → Target)
    (valuation : Target → Bool) :
    (g.rename σ).Satisfies valuation ↔ g.Satisfies (valuation ∘ σ) := by
  simp [rename, Satisfies, List.all_map, Function.comp_def]

structure Inquiry where
  scope : Scope
  snapshot : String
  deriving DecidableEq

structure EvidenceView (Atom : Type) where
  binding : Inquiry
  wires : Atom → Wires

/-- The host supplies an adoption predicate and an admission predicate. The
    latter applies to the exact view including its wires, not just its ID. -/
def evaluateAuthorization
    (rule : CandidateRule Atom .authorization) (query : Inquiry) (view : EvidenceView Atom)
    (Adopted : CandidateRule Atom .authorization → Prop) (Admitted : EvidenceView Atom → Prop)
    (_ : Adopted rule) (_ : Admitted view) : Option Outcome :=
  if query.scope = rule.basis.scope ∧ view.binding = query then
    some (rule.guard.resolve view.wires)
  else none

theorem evaluated_requires_binding
    {rule : CandidateRule Atom .authorization} {query : Inquiry} {view : EvidenceView Atom}
    {Adopted : CandidateRule Atom .authorization → Prop} {Admitted : EvidenceView Atom → Prop}
    (adopted : Adopted rule) (admitted : Admitted view) {outcome : Outcome}
    (evaluated : evaluateAuthorization rule query view Adopted Admitted adopted admitted =
      some outcome) :
    query.scope = rule.basis.scope ∧ view.binding = query := by
  by_cases bound : query.scope = rule.basis.scope ∧ view.binding = query
  · exact bound
  · simp [evaluateAuthorization, bound] at evaluated

theorem stale_view_refused
    (rule : CandidateRule Atom .authorization) (query : Inquiry) (view : EvidenceView Atom)
    (Adopted : CandidateRule Atom .authorization → Prop) (Admitted : EvidenceView Atom → Prop)
    (adopted : Adopted rule) (admitted : Admitted view)
    (stale : view.binding.snapshot ≠ query.snapshot) :
    evaluateAuthorization rule query view Adopted Admitted adopted admitted = none := by
  have mismatch : view.binding ≠ query := fun eq => stale (congrArg Inquiry.snapshot eq)
  simp [evaluateAuthorization, mismatch]

theorem exact_reuse_iff {S K A : Type} [Nonempty A] (answer : S → A) (summary : S → K) :
    ContextAlgebra.Descends answer summary ↔
      ∀ x y, summary x = summary y → answer x = answer y :=
  ContextAlgebra.descends_iff answer summary

def common [DecidableEq A] (values : List A) (proposals : List (List A)) : List A :=
  values.filter (fun value => proposals.all (·.contains value))

theorem mem_common [DecidableEq A] (values : List A) (proposals : List (List A)) (a : A) :
    a ∈ common values proposals ↔ a ∈ values ∧ ∀ proposal ∈ proposals, a ∈ proposal := by
  simp [common, List.all_eq_true]

/-- The check is about the entire collection, including conflicts invisible in pairwise tests. -/
theorem no_common_iff [DecidableEq A] (values : List A) (proposals : List (List A)) :
    common values proposals = [] ↔ ¬ ∃ a ∈ values, ∀ p ∈ proposals, a ∈ p := by
  constructor
  · intro empty ⟨a, inValues, inProposals⟩
    have mem := (mem_common values proposals a).2 ⟨inValues, inProposals⟩
    simp [empty] at mem
  · intro none
    cases h : common values proposals with
    | nil => rfl
    | cons head tail =>
      exact False.elim (none ⟨head, (mem_common values proposals head).1
        (by simp [h])⟩)

def CandidateRule.rulings (rule : CandidateRule Atom .normative) : List Ruling :=
  match rule.proposal with
  | .normative _ _ rulings _ _ => rulings

def CandidateRule.verdicts (rule : CandidateRule Atom .validity) : List Validity :=
  match rule.proposal with
  | .validity _ _ verdicts _ _ => verdicts

/-- Combine a nonempty group of rules sharing one exact scope and guard. -/
def scopedIntersection [DecidableEq Atom] [DecidableEq A] (scope : Scope) (guard : Guard Atom)
    (values : List A) (answers : CandidateRule Atom plane → List A)
    (rules : List (CandidateRule Atom plane)) : Option (List A) :=
  if rules ≠ [] ∧ ∀ rule ∈ rules, rule.basis.scope = scope ∧ rule.guard = guard then
    some (common values (rules.map answers))
  else none

theorem scoped_conflict_iff [DecidableEq Atom] [DecidableEq A]
    (scope : Scope) (guard : Guard Atom) (values : List A)
    (answers : CandidateRule Atom plane → List A) (rules : List (CandidateRule Atom plane)) :
    scopedIntersection scope guard values answers rules = some [] ↔
      (rules ≠ [] ∧ ∀ rule ∈ rules, rule.basis.scope = scope ∧ rule.guard = guard) ∧
      ¬ ∃ a ∈ values, ∀ rule ∈ rules, a ∈ answers rule := by
  let sameGroup := rules ≠ [] ∧ ∀ rule ∈ rules, rule.basis.scope = scope ∧ rule.guard = guard
  by_cases matching : sameGroup
  · have same : rules ≠ [] ∧ ∀ rule ∈ rules, rule.basis.scope = scope ∧ rule.guard = guard :=
      matching
    simp [scopedIntersection, same, no_common_iff]
  · have mismatched : ¬ (rules ≠ [] ∧ ∀ rule ∈ rules, rule.basis.scope = scope ∧
      rule.guard = guard) := matching
    simp [scopedIntersection, mismatched]

def allRulings : List Ruling := [.w, .n, .m, .k, .h]
def allValidity : List Validity := [.preserves, .nullifies]

def normativeIntersection [DecidableEq Atom] (scope : Scope) (guard : Guard Atom) :=
  scopedIntersection scope guard allRulings CandidateRule.rulings

def validityIntersection [DecidableEq Atom] (scope : Scope) (guard : Guard Atom) :=
  scopedIntersection scope guard allValidity CandidateRule.verdicts

theorem point_claims_glue_iff {X V : Type} [DecidableEq X]
    (claims : List (ContextAlgebra.Claim X V)) :
    ContextAlgebra.Agree claims ↔ ¬ ContextAlgebra.Clash claims :=
  ContextAlgebra.agree_iff_no_clash claims

theorem point_glue_unique_on_coverage {X V : Type} {claims : List (ContextAlgebra.Claim X V)}
    {g h : X → Option V}
    (hg : ∀ c ∈ claims, g c.situation = some c.verdict)
    (hh : ∀ c ∈ claims, h c.situation = some c.verdict)
    {x : X} (covered : ∃ c ∈ claims, c.situation = x) : g x = h x := by
  obtain ⟨claim, present, rfl⟩ := covered
  rw [hg claim present, hh claim present]

end Halaqa.ObjectiveIntake
