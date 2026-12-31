import WebTimeRecovery

/-! Restart and repair laws for the checked transaction boundary. -/
namespace Halaqa.WebTime.Recovery
open WebSync (ReportId)

variable {xs ys zs : List Link} {a n t : Nat}

theorem Branch.weaken (h : Branch xs a n t ys) (sub : xs ⊆ zs) :
    Branch zs a n t ys := by
  induction h with
  | root => exact .root
  | next hx ht _ ih => exact .next (sub hx) ht ih

theorem Branch.size (h : Branch xs a n t ys) : ys.length = n := by
  induction h with
  | root => rfl
  | next _ _ _ ih => simp [ih]

theorem Branch.ancestor (h : Branch xs a n t ys) (k tag : Nat) (le : k ≤ n)
    (hit : (a :: ys.map key)[k]? = some tag) :
    ∃ past rest, ys = past ++ rest ∧ Branch xs a k tag past := by
  induction h with
  | root =>
    have z := Nat.eq_zero_of_le_zero le
    subst k
    simp at hit
    subst tag
    exact ⟨[],[],rfl,.root⟩
  | @next m path x hx ht b ih =>
    rw [List.map_append, ← List.cons_append] at hit
    have len : (a :: path.map key).length = m+1 := by simp [b.size]
    by_cases eq : k = m+1
    · subst k
      rw [List.getElem?_append_right (by omega), len] at hit
      simp at hit
      subst tag
      exact ⟨_,[],(List.append_nil _).symm,.next hx ht b⟩
    · rw [List.getElem?_append_left (by omega)] at hit
      obtain ⟨past,rest,e,hp⟩ := ih (by omega) hit
      exact ⟨past,rest ++ [x],by rw [e, List.append_assoc],hp⟩

-- Restoring the same floor after receiving new copies retains its
-- precise branch even when the new copies include a competing history.
theorem restore_after_delivery (f : Floor) (w : Option Floor) (s : State)
    (old : restore f xs w = some (ys,s)) (sub : xs ⊆ zs) (clean : Intact f zs) :
    restore f zs w = some (ys,s) := by
  obtain ⟨_,branch,runOld,valid⟩ := (restore_iff ..).mp old
  refine (restore_iff ..).mpr ⟨clean, branch.weaken ?_, runOld, valid⟩
  intro x hx
  obtain ⟨mem,seen⟩ := List.mem_filter.mp hx
  exact List.mem_filter.mpr ⟨sub mem,seen⟩

theorem checked_extension (q : Request) (r : Receipt) (ok : check q (some r) = true)
    (prior : State) (old : restore q.before q.links q.witness = some (ys,prior)) :
    ∃ suffix next, restore r.after q.links none = some (ys ++ suffix, next) ∧
      run historical prior suffix = some next := by
  obtain ⟨path,next,reopened,extendsOld,rerun⟩ := checked_restart _ _ ok
  obtain ⟨_,past,ran,_⟩ := (restore_iff ..).mp old
  obtain ⟨clean,branch,_⟩ := (restore_iff ..).mp reopened
  obtain ⟨stream,anchor,_,le,_,_,hit⟩ := extendsOld
  obtain ⟨prefixPath,suffix,e,short⟩ := branch.ancestor _ _ le hit
  rw [anchor] at short
  have sub (f : Floor) : stored f q.links ⊆ q.links :=
    fun {_} h => (List.mem_filter.mp h).1
  have u := walk_iff q.links clean.1 q.before.anchor q.before.height q.before.tag
  have eq := Option.some.inj (((u _).mpr (short.weaken (sub _))).symm.trans
    ((u _).mpr (past.weaken (sub _))))
  subst prefixPath
  subst path
  have base : genesis r.after = genesis q.before := by simp [genesis, stream, anchor]
  rw [base, partition_replay, ran] at rerun
  exact ⟨_,_,reopened,rerun⟩

theorem checked_retirement (q : Request) (r : Receipt) (ok : check q (some r) = true)
    (prior : State) (old : restore q.before q.links q.witness = some (ys,prior))
    (i : ReportId) (retired : Retired (prior.life i)) :
    ∃ path next, restore r.after q.links none = some (path,next) ∧ next.life i = prior.life i := by
  obtain ⟨suffix,next,reopened,ran⟩ := checked_extension q r ok prior old
  exact ⟨_,next,reopened,(continued _ _ _ _ ran).2.2.2 i retired⟩

def missingPackets (src dst : List String) := src.filter fun p => decide (p ∉ dst)

/-- A permitted complete round exchanges only missing packets. The two
local memories can differ, including what each reader has already seen. -/
theorem partition_round (a b a' b' : Floor) (left right left' right' : List String)
    (l : delivery a a' left (missingPackets right left) left' = true)
    (r : delivery b b' right (missingPackets left right) right' = true) :
    Unchanged a a' ∧ Unchanged b b' ∧ ∀ p, p ∈ left' ↔ p ∈ right' := by
  obtain ⟨la,lp⟩ := (delivery_iff ..).mp l
  obtain ⟨rb,rp⟩ := (delivery_iff ..).mp r
  refine ⟨la,rb,fun p => ?_⟩
  rw [lp,rp]
  simp only [missingPackets, List.mem_filter, decide_eq_true_eq]
  by_cases x : p ∈ left <;> by_cases y : p ∈ right <;> simp [x,y]

end Halaqa.WebTime.Recovery
