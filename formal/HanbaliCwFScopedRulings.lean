import HanbaliCwFScopedDutiesCriteria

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

abbrev AuthorityRuling.evidenceType {Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (P : HanbaliPi C) : C.Hukm Γ :=
  r.promotion.evidenceType P

def AuthorityRuling.transferDischarge {Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (P : HanbaliPi C) (S : HanbaliSigma C)
    (d : r.duty.Discharged P S) : C.Dalil Γ (r.evidenceType P) :=
  r.promotion.communalToGeneric P S d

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

theorem AuthorityRuling.evidenceType_carry {Δ Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (charter : AuthorityCharter policy r.issuer)
    (γ : C.Subst Δ Γ) (inScope : charter.approval.inScope r.duty γ) (P : HanbaliPi C) :
    C.substHukm (r.evidenceType P) γ = (r.carry charter γ inScope).evidenceType P :=
  r.promotion.carried_evidence charter.approval γ inScope P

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
