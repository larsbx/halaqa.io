import HanbaliCwFObligations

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
