import ObjectiveIntake
import Lean.Data.Json

/-! Two synthetic conformance cases. The profiles and authorities here are
fixture inputs. -/
namespace Halaqa.ObjectiveIntake.Cases

open ContextAlgebra (Wires Outcome Claim Agree)

def sourced (document clause : String) : SourceRef := ⟨document, "1", clause⟩

def known (fact : Bool) : Wires := ⟨true, ⟨fact, !fact⟩⟩
def missing : Wires := ⟨true, ⟨false, false⟩⟩
def contested : Wires := ⟨true, ⟨true, true⟩⟩

namespace SchoolOps

inductive Atom where
  | scheduled | grantRecorded | withdrawalInForce
  deriving DecidableEq

inductive Criterion where
  | checkInFollowThrough | consentAtDelivery

inductive Change where
  | grant | withdraw
  deriving DecidableEq

def scope : Scope :=
  ⟨"school-fixture", "charter-1", "school-ops", "1", "tutor", "send-reminder",
    "check-in", "learner-support", "delivery"⟩

def objectives : List (Objective Criterion) :=
  [⟨"follow-through", sourced "school" "follow-through", scope,
      "Help the learner follow through", .checkInFollowThrough⟩,
    ⟨"control-contact", sourced "school" "control-contact", scope,
      "Respect control over contact", .consentAtDelivery⟩]

def concerns : List Concern :=
  [⟨"missed-support", sourced "school" "missed-support", scope, "learner",
      "The learner misses planned support", .omission, ["follow-through"], .informs⟩,
    ⟨"contact-after-withdrawal", sourced "school" "contact-after-withdrawal", scope, "learner",
      "Contact overrides a withdrawal", .action, ["control-contact"], .guards⟩]

def basis : Basis :=
  ⟨sourced "school" "send-reminder", scope, ["follow-through", "control-contact"],
    [⟨"missed-support", .informs⟩, ⟨"contact-after-withdrawal", .guards⟩],
    "Require current consent at delivery", ["synthetic-consent-policy"]⟩

def guard : Guard Atom := ⟨[.scheduled, .grantRecorded], [.withdrawalInForce]⟩

def rule : CandidateRule Atom .authorization :=
  ⟨basis, .authorization guard (by decide) (by decide)⟩

theorem concern_links_valid : basis.Valid objectives concerns := by decide

example : ¬ ({basis with links :=
    [⟨"missed-support", .informs⟩, ⟨"contact-after-withdrawal", .informs⟩]}).Valid
      objectives concerns := by decide

example : ¬ ({basis with scope := {scope with phase := "scheduling"}}).Valid
    objectives concerns := by decide

def withdrawalInForce (ledger : List Change) : Bool :=
  ledger.foldl (fun _ event => event == .withdraw) false

def Criterion.evaluate (criterion : Criterion) (followedThrough : Option Bool)
    (ledger : List Change) : Option Bool :=
  match criterion with
  | .checkInFollowThrough => followedThrough
  | .consentAtDelivery => some (ledger.contains .grant && !withdrawalInForce ledger)

example : Criterion.evaluate .checkInFollowThrough none [.grant] = none := rfl
example : Criterion.evaluate .consentAtDelivery (some true) [.grant, .withdraw] = some false := rfl

def evidence (ledger : List Change) : Atom → Wires
  | .scheduled => known true
  | .grantRecorded => known (ledger.contains .grant)
  | .withdrawalInForce => known (withdrawalInForce ledger)

structure Trace where
  atScheduling : List Change
  sinceScheduling : List Change

def deliveryDecision (trace : Trace) : Outcome :=
  rule.guard.resolve (evidence (trace.atScheduling ++ trace.sinceScheduling))

theorem latest_withdrawal_denies (history : List Change) :
    rule.guard.resolve (evidence (history ++ [.withdraw])) = .deny := by
  have current : withdrawalInForce (history ++ [.withdraw]) = true := by
    simp [withdrawalInForce, List.foldl_append]
  have denied (grantRecorded : Bool) :
      ContextAlgebra.gate [known true, known grantRecorded] [known true] = .deny := by
    cases grantRecorded <;> decide
  change ContextAlgebra.gate [known true, known ((history ++ [Change.withdraw]).contains .grant)]
    [known (withdrawalInForce (history ++ [Change.withdraw]))] = .deny
  rw [current]
  exact denied _

example : deliveryDecision ⟨[.grant], []⟩ = .permit := by decide
example : deliveryDecision ⟨[.grant], [.withdraw, .grant]⟩ = .permit := by decide
example : guard.resolve (fun | .withdrawalInForce => missing | _ => known true) = .unresolved := rfl
example : guard.resolve (fun | .withdrawalInForce => contested | _ => known true) = .conflict := rfl

theorem schedule_history_insufficient :
    ¬ ContextAlgebra.Descends deliveryDecision Trace.atScheduling :=
  ContextAlgebra.not_descends (s := ⟨[.grant], []⟩) (t := ⟨[.grant], [.withdraw]⟩)
    rfl (by decide)

def deliveryQuery : Inquiry := ⟨scope, "delivery-view"⟩
def schedulingView : EvidenceView Atom := ⟨⟨scope, "schedule-view"⟩, evidence [.grant]⟩
def currentView : EvidenceView Atom := ⟨deliveryQuery, evidence [.grant, .withdraw]⟩

-- True supplies the external witnesses only inside this synthetic example.
example : evaluateAuthorization rule deliveryQuery schedulingView
    (fun _ => True) (fun _ => True) trivial trivial = none := rfl

example : evaluateAuthorization rule deliveryQuery currentView
    (fun _ => True) (fun _ => True) trivial trivial = some .deny := rfl

example : evaluateAuthorization rule {deliveryQuery with scope := {scope with phase := "scheduling"}}
    currentView (fun _ => True) (fun _ => True) trivial trivial = none := rfl

inductive RenamedAtom where
  | booked | consent | withdrawn | irrelevant
  deriving DecidableEq

def rename : Atom → RenamedAtom
  | .scheduled => .booked
  | .grantRecorded => .consent
  | .withdrawalInForce => .withdrawn

example (valuation : RenamedAtom → Bool) :
    (guard.rename rename).Satisfies valuation ↔ guard.Satisfies (valuation ∘ rename) :=
  guard.satisfaction_rename rename valuation

example : (guard.rename rename).Valid :=
  guard.rename_valid rename (by intro a b eq; cases a <;> cases b <;> cases eq <;> rfl)
    (by decide)

example : ¬ (guard.rename (fun _ => RenamedAtom.booked)).Valid := by decide

end SchoolOps

namespace Sale

inductive Atom where
  | fault | foundFirstDay | sellerDisputes | presentAtSale
  deriving DecidableEq

inductive Criterion where
  | assessFaultUnderProfile | distinguishObservations

def scope : Scope :=
  ⟨"sale-fixture", "charter-1", "sale-study", "1", "reviewer", "assess-fault",
    "acceptance", "source-review", "assessment"⟩

def objectives : List (Objective Criterion) :=
  [⟨"assess-fault", sourced "sale" "assess-fault", scope,
      "Record the result under the fixture profile", .assessFaultUnderProfile⟩,
    ⟨"keep-observations-distinct", sourced "sale" "keep-observations-distinct", scope,
      "Record when the fault was found, whether the seller disputes it and whether it was present at sale separately", .distinguishObservations⟩]

def concerns : List Concern :=
  [⟨"conflation", sourced "sale" "conflation", scope, "source-reviewer",
      "An early find or an undisputed claim could be mistaken for a fault present at sale", .action,
      ["assess-fault", "keep-observations-distinct"], .guards⟩]

def basis : Basis :=
  ⟨sourced "sale" "fault-at-sale", scope, ["assess-fault", "keep-observations-distinct"],
    [⟨"conflation", .guards⟩], "Test presence at sale as its own premise",
    ["synthetic-sale-profile"]⟩

theorem concern_links_valid : basis.Valid objectives concerns := by decide

def guard : Guard Atom := ⟨[.fault, .presentAtSale], []⟩
def reverseGuard : Guard Atom := ⟨[.fault], [.presentAtSale]⟩

def nullifies : CandidateRule Atom .validity :=
  ⟨basis, .validity guard (by decide) [.nullifies] (by decide) (by decide)⟩

def preserves : CandidateRule Atom .validity :=
  ⟨{basis with source := sourced "sale" "fault-after-sale"},
    .validity reverseGuard (by decide) [.preserves] (by decide) (by decide)⟩

def evidence (firstDay disputed : Bool) (atSale : Option Bool) : Atom → Wires
  | .fault => known true
  | .foundFirstDay => known firstDay
  | .sellerDisputes => known disputed
  | .presentAtSale => atSale.elim missing known

def preview (rule : CandidateRule Atom .validity) (seen : Atom → Wires) : Option (List Validity) :=
  if rule.guard.resolve seen = .permit then some rule.verdicts else none

theorem present_at_sale_independent (i p i' p' : Bool) (atSale : Option Bool) :
    preview nullifies (evidence i p atSale) = preview nullifies (evidence i' p' atSale) :=
  rfl

example : preview nullifies (evidence true false none) = none := rfl
example : preview nullifies (evidence false true none) = none := rfl
example : preview nullifies (evidence false false (some true)) = some [.nullifies] := rfl
example : preview preserves (evidence true true (some false)) = some [.preserves] := rfl
example : validityIntersection scope guard [nullifies, preserves] = none := by decide

def conflicting : CandidateRule Atom .validity :=
  ⟨{basis with source := sourced "sale" "counterproposal"},
    .validity guard (by decide) [.preserves] (by decide) (by decide)⟩

example : validityIntersection scope guard [nullifies, conflicting] = some [] := by decide

def otherProfile : CandidateRule Atom .validity :=
  {conflicting with basis := {conflicting.basis with scope := {scope with profileRevision := "2"}}}

example : validityIntersection scope guard [nullifies, otherProfile] = none := by decide

-- Here the two attributed point claims have already been aligned to one situation.
def sameSituationClaims : List (Claim Unit Validity) :=
  [⟨0, (), .nullifies⟩, ⟨1, (), .preserves⟩]

theorem aligned_conflict_has_no_glue : ¬ Agree sameSituationClaims := by
  intro glued
  exact (point_claims_glue_iff _).1 glued
    ⟨⟨0, (), .nullifies⟩, by simp [sameSituationClaims],
      ⟨1, (), .preserves⟩, by simp [sameSituationClaims], rfl, by decide⟩

-- Every pair agrees on a possible ruling, but the whole group has no common ruling.
example : common allRulings [[.w, .n], [.n, .m], [.w, .m]] = [] := by decide

end Sale

/-! The reference processor checks these projections against the same JSON
fixtures. Descriptive text, hashes and the wire parser remain outside Lean. -/
open Lean (Json toJson)

def Role.key : ObjectiveIntake.Role → String
  | .guards => "guards"
  | .informs => "informs"
  | .requiresReview => "requires-review"

def Scope.fixtureJson (scope : ObjectiveIntake.Scope) : Json :=
  Json.mkObj [
    ("circle", toJson scope.circle), ("charter", toJson scope.charter),
    ("profile", toJson scope.profile), ("profile_revision", toJson scope.profileRevision),
    ("actor", toJson scope.actor), ("action", toJson scope.action),
    ("object", toJson scope.objectId), ("purpose", toJson scope.purpose),
    ("phase", toJson scope.phase)]

def rulingKey : Ruling → String
  | .w => "W" | .n => "N" | .m => "M" | .k => "K" | .h => "H"

def validityKey : Validity → String
  | .preserves => "preserves" | .nullifies => "nullifies"

def sortedIds (ids : List String) : List String :=
  ids.mergeSort (fun a b => decide (a ≤ b))

def ruleJson (atomName : Atom → String) (rule : CandidateRule Atom plane) : Json :=
  let (planeName, answers) := match rule.proposal with
    | .authorization .. => ("authorization", [])
    | .normative _ _ rulings _ _ => ("normative", [("rulings", toJson (rulings.map rulingKey))])
    | .validity _ _ verdicts _ _ => ("validity", [("verdicts", toJson (verdicts.map validityKey))])
  let links := rule.basis.links.mergeSort (fun a b => decide (a.concern ≤ b.concern))
  Json.mkObj [
    ("document", toJson rule.basis.source.document),
    ("revision", toJson rule.basis.source.revision),
    ("clause", toJson rule.basis.source.clause),
    ("scope", Scope.fixtureJson rule.basis.scope),
    ("objectives", toJson (sortedIds rule.basis.objectives)),
    ("links", toJson (links.map fun (link : Link) =>
      Json.mkObj [("concern", toJson link.concern), ("role", toJson (Role.key link.role))])),
    ("authority_refs", toJson (sortedIds rule.basis.authorityRefs)),
    ("deontic", Json.mkObj ([
      ("plane", toJson planeName),
      ("conditions", toJson (sortedIds (rule.guard.conditions.map atomName))),
      ("impediments", toJson (sortedIds (rule.guard.impediments.map atomName)))] ++ answers))]

def schoolAtom : SchoolOps.Atom → String
  | .scheduled => "scheduled"
  | .grantRecorded => "grant-recorded"
  | .withdrawalInForce => "withdrawal-in-force"

def saleAtom : Sale.Atom → String
  | .fault => "fault"
  | .foundFirstDay => "found-first-day"
  | .sellerDisputes => "seller-disputes"
  | .presentAtSale => "present-at-sale"

def ruleFixtures : List Json :=
  [ruleJson schoolAtom SchoolOps.rule, ruleJson saleAtom Sale.nullifies,
    ruleJson saleAtom Sale.preserves]

end Halaqa.ObjectiveIntake.Cases

def main : IO Unit :=
  IO.println (Lean.toJson Halaqa.ObjectiveIntake.Cases.ruleFixtures).compress
