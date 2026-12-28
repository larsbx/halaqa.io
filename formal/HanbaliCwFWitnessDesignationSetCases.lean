import HanbaliCwFWitnessDesignation

namespace Halaqa.HanbaliCwF.FiniteSetCases

/-- Contexts are small types and judgments are families of small types.
Finite fixtures therefore use ordinary finite types as fibers. -/
def SetCwF : Halaqa.HanbaliCwF where
  Ctx := Type
  Subst := fun Δ Γ => Δ → Γ
  id := fun _ x => x
  comp := fun σ τ x => σ (τ x)
  id_comp := fun _ => rfl
  comp_id := fun _ => rfl
  comp_assoc := fun _ _ _ => rfl
  asl := Unit
  toAsl := fun _ _ => ()
  toAsl_uniq := fun _ => rfl
  Hukm := fun Γ => Γ → Type
  Dalil := fun Γ A => (γ : Γ) → A γ
  substHukm := fun A σ x => A (σ x)
  substDalil := fun t σ x => t (σ x)
  substHukm_id := fun _ => rfl
  substHukm_comp := fun _ _ _ => rfl
  substDalil_id := fun _ => rfl
  substDalil_comp := fun _ _ _ => rfl
  ext := fun Γ A => (x : Γ) × A x
  p := Sigma.fst
  q := Sigma.snd
  extSubst := fun σ t x => ⟨σ x, t x⟩
  p_comp_extSubst := fun _ _ => rfl
  q_subst_extSubst := fun _ _ => rfl
  extSubst_uniq := fun _ => rfl

def SetPi : HanbaliPi SetCwF where
  pi := fun A B γ => (a : A γ) → B ⟨γ, a⟩
  lam := fun b γ a => b ⟨γ, a⟩
  eval := fun f point => f point.1 point.2
  beta := fun _ => rfl
  eta := fun _ => rfl
  pi_subst := fun _ _ _ => rfl
  lam_subst := by intros; rfl

def SetSigma : HanbaliSigma SetCwF where
  sigma := fun A B γ => (a : A γ) × B ⟨γ, a⟩
  pair := fun a b γ => ⟨a γ, b γ⟩
  fst := fun t γ => (t γ).1
  snd := fun t γ => (t γ).2
  beta_fst := fun _ _ => rfl
  beta_snd := fun _ _ => rfl
  eta := fun _ => rfl
  sigma_subst := fun _ _ _ => rfl
  fst_subst := by intros; rfl
  snd_subst := by intros; rfl

def SetUnit : UnitStructure SetCwF where
  unit := fun _ => Unit
  tt := fun _ => ()
  unit_subst := fun _ => rfl

/-- The fixture supplies standing and approvals as separate judgments. -/
def policy : AuthorityPolicy SetCwF where
  Issuer := Unit
  Standing := fun _ _ _ => Unit
  approved := fun _ duty => duty.mode = .fardKifayah

def designates : ExecutiveApproval policy :=
  fun _ duty _ => duty.mode = .fardKifayah

section Factual

def soloDuty : Duty SetCwF Unit where
  mode := .fardKifayah
  Liable := fun _ => Fin 1
  Qualified := fun _ => Fin 1
  Discharge := fun _ => Unit

def soloWitness : TaayyunWitness SetCwF soloDuty.Qualified where
  unit := fun _ => (0 : Fin 1)
  generic := by
    funext point
    apply Fin.ext
    have bound := (point.2 : Fin 1).isLt
    change (point.2 : Fin 1).val = 0
    omega

def factualRuling : ScopedRuling policy designates Unit where
  issuer := ()
  duty := soloDuty
  standing := fun _ => ()
  communal := rfl
  basis := .factual soloWitness
  approved := rfl

def soloCommunalEvidence : soloDuty.Discharged SetPi SetSigma :=
  fun _ => ⟨(0 : Fin 1), ()⟩

def soloActiveEvidence : (factualRuling.activeDuty SetUnit).Discharged SetPi SetSigma :=
  factualRuling.communalToActive_of_factual SetUnit SetPi SetSigma soloWitness rfl
    soloCommunalEvidence

def soloRoundTrip : soloDuty.Discharged SetPi SetSigma :=
  factualRuling.activeToCommunal SetUnit SetPi SetSigma soloActiveEvidence

theorem solo_round_trip : soloRoundTrip = soloCommunalEvidence := rfl

end Factual

section Executive

/-- Three qualified agents, with performance evidence at agent zero. -/
def multiAgentDuty : Duty SetCwF Unit where
  mode := .fardKifayah
  Liable := fun _ => Fin 3
  Qualified := fun _ => Fin 3
  Discharge := fun point => if (point.2 : Fin 3).val = 0 then Unit else Empty

def agent (who : Fin 3) : multiAgentDuty.Unit := fun _ => who

def executiveRuling (who : Fin 3) : ScopedRuling policy designates Unit where
  issuer := ()
  duty := multiAgentDuty
  standing := fun _ => ()
  communal := rfl
  basis := .executive ⟨agent who, agent who⟩
  approved := rfl

def agentZeroActive : ((executiveRuling 0).activeDuty SetUnit).Discharged SetPi SetSigma :=
  fun _ _ => ()

def executiveClearsCommunal : multiAgentDuty.Discharged SetPi SetSigma :=
  (executiveRuling 0).activeToCommunal SetUnit SetPi SetSigma agentZeroActive

theorem communal_witness_is_agent_zero :
    (executiveClearsCommunal ()).1 = (0 : Fin 3) := rfl

def communityRelease : ReleaseRule multiAgentDuty := ⟨fun _ _ => False, fun _ => True⟩

def communityCoverage : FullReleaseCoverage communityRelease where
  individual := fun impossible => nomatch impossible
  communal := fun _ _ => True.intro

def otherAgentsReleased :
    Released communityRelease SetSigma (agent 1) ×
    Released communityRelease SetSigma (agent 2) :=
  ⟨fullDischargeReleasesAll SetPi SetSigma communityCoverage executiveClearsCommunal (agent 1),
    fullDischargeReleasesAll SetPi SetSigma communityCoverage executiveClearsCommunal (agent 2)⟩

theorem no_factual_taayyun (w : TaayyunWitness SetCwF multiAgentDuty.Qualified) : False := by
  have unique : StableUnique (C := SetCwF) w.unit :=
    (stableUnique_iff_generic w.unit).mpr w.generic
  have equal := (witness_eq_of_stableUnique unique (agent 0)).trans
    (witness_eq_of_stableUnique unique (agent 1)).symm
  have atPoint : (0 : Fin 3) = 1 := congrFun equal ()
  exact (show (0 : Fin 3) ≠ 1 from by decide) atPoint

theorem other_performance_leaves_order_outstanding
    (ev : ((executiveRuling 1).activeDuty SetUnit).Discharged SetPi SetSigma) : False :=
  (ev () () : Empty).elim

end Executive
end Halaqa.HanbaliCwF.FiniteSetCases
