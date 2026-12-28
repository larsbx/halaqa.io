import ContextAlgebra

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
