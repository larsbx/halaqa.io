import ContextAlgebra

/-! A source-attribution and review model for the synthetic spouse-contact case.
The input readings come from the draft source note. This model adopts no ruling. -/

namespace Halaqa.PassiveBarrierReview

open Halaqa.ContextAlgebra

structure Contact where
  bareSkin : Bool
  recipientShahwah : Bool
  initiatorShahwah : Bool
  deriving DecidableEq

def bare : Contact := ⟨true, true, true⟩
def gloved : Contact := ⟨false, true, true⟩

/-- The recipient-invalidation report in the ʿUmda exposition, where
qualifying touch requires direct contact. -/
def umdaRecipientNullifier (contact : Contact) : Bool :=
  contact.bareSkin && contact.recipientShahwah

def desireOnly (contact : Contact) : Bool × Bool :=
  (contact.recipientShahwah, contact.initiatorShahwah)

theorem umda_barrier_preserves (recipient initiator : Bool) :
    umdaRecipientNullifier ⟨false, recipient, initiator⟩ = false := rfl

/-- Matching both spouses' observations is insufficient to reuse the answer. -/
theorem umda_cannot_erase_barrier :
    ¬ Descends umdaRecipientNullifier desireOnly := by
  intro reuse
  have equal := (descends_iff umdaRecipientNullifier desireOnly).mp reuse bare gloved rfl
  exact Bool.noConfusion equal

inductive Coverage where
  | attributedPreservation | disputed | clear
  deriving DecidableEq

inductive ReviewOutcome where
  | extantPreservation | sourceReview | causeWithheld | scholarlyReview
  deriving DecidableEq

/-- A proposed transfer never substitutes for an attributed result. Clear
source coverage and a matching cause only make a candidate reviewable. -/
def review : Coverage → Bool → ReviewOutcome
  | .attributedPreservation, _ => .extantPreservation
  | .disputed, _ => .sourceReview
  | .clear, false => .causeWithheld
  | .clear, true => .scholarlyReview

theorem disputed_blocks_transfer (candidateCause : Bool) :
    review .disputed candidateCause = .sourceReview := rfl

theorem attributed_preservation_takes_precedence (candidateCause : Bool) :
    review .attributedPreservation candidateCause = .extantPreservation := rfl

-- The bare base, the actual disputed fixture, and hypothetical controls.
example : umdaRecipientNullifier bare = true := rfl
example : review .disputed gloved.recipientShahwah = .sourceReview := rfl
example : review .clear (umdaRecipientNullifier gloved) = .causeWithheld := rfl
example : review .clear gloved.recipientShahwah = .scholarlyReview := rfl

#print axioms umda_barrier_preserves
#print axioms umda_cannot_erase_barrier
#print axioms disputed_blocks_transfer
#print axioms attributed_preservation_takes_precedence

end Halaqa.PassiveBarrierReview
