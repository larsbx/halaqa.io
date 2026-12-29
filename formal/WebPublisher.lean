import ContextAlgebra

/-! W3 reader model. Identities, reader pins, time and signature results
are inputs. There is no key governance, parser or cryptography in this model. -/

namespace Halaqa.WebPublisher
open Halaqa.ContextAlgebra

structure Bundle where
  publisher : Nat
  epoch : Nat
  key : Nat
  signaturesValid : Prop

structure Reader where
  publisher : Nat
  epoch : Nat
  pinned : Nat → Prop
  revoked : Nat → Prop
  starts : Nat → Nat
  expires : Nat → Nat

def Recognised (r : Reader) (b : Bundle) (now : Nat) : Prop :=
  b.signaturesValid ∧ r.publisher = b.publisher ∧ r.epoch = b.epoch ∧
  r.pinned b.key ∧ ¬ r.revoked b.key ∧ r.starts b.key ≤ now ∧ now < r.expires b.key

variable {r : Reader} {b : Bundle} {now : Nat}

theorem recognised_requires_pin (h : Recognised r b now) :
    b.signaturesValid ∧ r.pinned b.key := ⟨h.1, h.2.2.2.1⟩

theorem rotation_blocks_replay (changed : r.epoch ≠ b.epoch) :
    ¬ Recognised r b now := fun h => changed h.2.2.1

theorem revocation_blocks_recognition (revoked : r.revoked b.key) :
    ¬ Recognised r b now := fun h => h.2.2.2.2.1 revoked

theorem expired_stays_expired (expired : r.expires b.key ≤ now) {later : Nat}
    (elapsed : now ≤ later) : ¬ Recognised r b later :=
  fun h => Nat.not_lt_of_ge (Nat.le_trans expired elapsed) h.2.2.2.2.2.2

/-- A reader can require a recognised publisher in addition to an independent
authority check. No acceptance criteria for evidence are supplied here. -/
def MayRelay (r : Reader) (b : Bundle) (now : Nat) (authority : List Status) : Prop :=
  Recognised r b now ∧ resolve authority = .permit

theorem recognition_cannot_supply_authority (authority : List Status)
    (missing : authority = [] ∨ ∃ s ∈ authority, s ≠ .holds) :
    ¬ MayRelay r b now authority := by
  intro h
  obtain ⟨nonempty, allHold⟩ := (permit_iff authority).mp h.2
  rcases missing with empty | ⟨s, member, failed⟩
  · exact nonempty empty
  · exact failed (allHold s member)

end Halaqa.WebPublisher
