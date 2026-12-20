/-!
Companion to “Should You Try to Prove It?” • Lean 4.8.0 • no external imports.
The histories differ in a discovery event, not in the truth of the theorem.
The researcher has received no news of the discovery in either history.
-/
namespace ProofVerdicts

inductive Goal where
  | mathematicalKnowledge | humanUnderstanding

/-- These are positions about ends, independent of the four axioms below.
    A view may give mathematics more than one end. -/
def understandingIsAnEnd (isEnd : Goal → Prop) : Prop :=
  isEnd .humanUnderstanding

def knowledgeIsTheEnd (isEnd : Goal → Prop) : Prop :=
  isEnd .mathematicalKnowledge ∧ ¬ isEnd .humanUnderstanding

theorem incompatibleAccountsOfEnds (isEnd : Goal → Prop) :
    ¬ (understandingIsAnEnd isEnd ∧ knowledgeIsTheEnd isEnd) :=
  fun ⟨understanding, knowledge⟩ => knowledge.2 understanding

/-- The traditional surveyability criterion discussed by Tymoczko. -/
def everyProofHumanReadable {Argument : Type} (counts readable : Argument → Prop) : Prop :=
  ∀ p, counts p → readable p

/-- A single checked derivation that nobody can survey separates two standards.
    Here checked means accepted by a sound checker for the intended statement.
    The witness concerns this derivation, not all proofs of its theorem. -/
theorem incompatibleProofStandards {Argument : Type} (checked readable : Argument → Prop)
    (opaqueProof : ∃ p, checked p ∧ ¬ readable p) :
    ¬ ∃ counts : Argument → Prop,
        (∀ p, checked p → counts p) ∧ everyProofHumanReadable counts readable := by
  rintro ⟨counts, acceptChecked, requireReadable⟩
  obtain ⟨p, verified, unreadable⟩ := opaqueProof
  exact unreadable (requireReadable p (acceptChecked p verified))

inductive Origin where
  | human | machine

inductive History where
  | openProblem | privateMachineProof

inductive Project where
  | firstProof | firstHumanExplanation

inductive Rule where
  | discovery | equalCredit | noBlindDuplication | availableEvidence
  deriving DecidableEq

/-- The three decisions left free in the two histories of the note. -/
structure Policy where
  creditsMachine : Bool
  permitWhenOpen : Bool
  permitAfterPrivateProof : Bool

/-- We fix a theorem and sound proofs of exactly its intended statement.
    By convention a valid human proof gets credit for settling it. -/
def credits (policy : Policy) : Origin → Bool
  | .human => true
  | .machine => policy.creditsMachine

/-- Neither history contains an explanation for the intended human audience. -/
def alreadyDone (policy : Policy) : Project → History → Bool
  | .firstProof, .privateMachineProof => credits policy .machine
  | _, _ => false

def Holds (policy : Policy) (project : Project) : Rule → Prop
  | .discovery => policy.permitWhenOpen = true
  | .equalCredit => credits policy .machine = credits policy .human
  | .noBlindDuplication =>
      (alreadyDone policy project .openProblem = true → policy.permitWhenOpen = false) ∧
      (alreadyDone policy project .privateMachineProof = true → policy.permitAfterPrivateProof = false)
  | .availableEvidence => policy.permitWhenOpen = policy.permitAfterPrivateProof

theorem noFirstProofPolicy : ¬ ∃ policy, ∀ r, Holds policy .firstProof r := by
  rintro ⟨policy, obeys⟩
  have openYes : policy.permitWhenOpen = true := obeys .discovery
  have same : policy.permitWhenOpen = policy.permitAfterPrivateProof := obeys .availableEvidence
  have doneAlready : alreadyDone policy .firstProof .privateMachineProof = true := obeys .equalCredit
  have hiddenNo : policy.permitAfterPrivateProof = false := (obeys .noBlindDuplication).2 doneAlready
  have impossible : true = false := openYes.symm.trans (same.trans hiddenNo)
  cases impossible

/-- Columns: credit the machine, permit in the open history, permit in the
    private-proof history. Each row gives up exactly the rule that names it. -/
def policyDropping : Rule → Policy
  | .discovery => ⟨true, false, false⟩
  | .equalCredit => ⟨false, true, true⟩
  | .noBlindDuplication => ⟨true, true, true⟩
  | .availableEvidence => ⟨true, true, false⟩

theorem eachRuleNecessary (drop keep : Rule) (different : keep ≠ drop) :
    Holds (policyDropping drop) .firstProof keep := by
  cases drop <;> cases keep <;> simp_all [Holds, policyDropping, alreadyDone, credits]

/-- A human explanation is a different project. Credit the machine and let
    the researcher undertake this project in both histories. -/
theorem explanationPolicy : ∃ policy, ∀ r, Holds policy .firstHumanExplanation r := by
  refine ⟨⟨true, true, true⟩, ?_⟩
  intro r
  cases r <;> simp [Holds, alreadyDone, credits]

/-- For arbitrary histories, an evidence-based verdict exists exactly when
    the observations distinguish every required yes from every required no.
    The converse constructs the verdict as a predicate on observations. -/
theorem policyExists_iff_separated {World Evidence : Type}
    (seen : World → Evidence) (mustAllow mustDecline : World → Prop) :
    (∃ permit : Evidence → Prop,
      (∀ w, mustAllow w → permit (seen w)) ∧
      (∀ w, mustDecline w → ¬ permit (seen w))) ↔
    (∀ a b, mustAllow a → mustDecline b → seen a ≠ seen b) := by
  constructor
  · rintro ⟨permit, allow, decline⟩ a b ha hb same
    exact decline b hb (same ▸ allow a ha)
  · intro separated
    refine ⟨fun e => ∃ w, mustAllow w ∧ seen w = e, ?_, ?_⟩
    · exact fun w h => ⟨w, h, rfl⟩
    · rintro b hb ⟨a, ha, same⟩
      exact separated a b ha hb same

end ProofVerdicts
