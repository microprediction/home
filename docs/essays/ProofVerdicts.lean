/-!
Companion to “Should You Try to Prove It?” • Lean 4.8.0 • no external imports.
The histories differ in a discovery event, not in the truth of the theorem.
The private-proof case comes first. The publication model below lets the lab
choose what to disclose before the researcher decides.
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
  | firstProof | firstHumanExplanation | firstPublishedProof

inductive Rule where
  | discovery | equalCredit | noBlindDuplication | availableEvidence
  deriving DecidableEq

/-- First-proof credit, and advice in the histories without and with a lab discovery. -/
structure Policy where
  creditsMachine : Bool
  permitWhenOpen : Bool
  permitAfterPrivateProof : Bool

/-- We fix a theorem and sound proofs of exactly its intended statement.
    By convention a valid human proof gets credit for settling it. -/
def credits (policy : Policy) : Origin → Bool
  | .human => true
  | .machine => policy.creditsMachine

/-- Before disclosure, neither history has a published proof or a human explanation. -/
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

/-- A private discovery leaves both of these projects open. -/
theorem explanationPolicy : ∃ policy, ∀ r, Holds policy .firstHumanExplanation r := by
  refine ⟨⟨true, true, true⟩, ?_⟩
  intro r
  cases r <;> simp [Holds, alreadyDone, credits]

theorem publicationPriorityPolicy : ∃ policy, ∀ r, Holds policy .firstPublishedProof r := by
  refine ⟨⟨true, true, true⟩, ?_⟩
  intro r
  cases r <;> simp [Holds, alreadyDone, credits]

/-! Publication before the decision. In the open history there is no filing.
In the discovery history the lab chooses a filing. Only a statement that the
researcher recognizes, backed by a proof she can check, changes her evidence.
A sound proof of the intended statement is available throughout this case. -/
inductive Filing where
  | silence | bareClaim | certificate | explainedPaper
  deriving DecidableEq

/-- Both substantive filings identify the theorem intelligibly and supply
    its checkable proof. The paper also explains why the theorem holds. -/
def Filing.informs : Filing → Bool
  | .certificate | .explainedPaper => true
  | .silence | .bareClaim => false

def Filing.available (filing : Filing) (explanationReady : Bool) : Prop :=
  filing = .explainedPaper → explanationReady = true

/-- Silence and a bare claim give the same usable evidence as the open case. -/
def HoldsAfterFiling (p : Policy) (f : Filing) : Rule → Prop
  | .availableEvidence => f.informs = false → Holds p .firstProof .availableEvidence
  | r => Holds p .firstProof r

theorem timelyPublication_iff (f : Filing) :
    (∃ p, ∀ r, HoldsAfterFiling p f r) ↔ f.informs = true := by
  constructor
  · rintro ⟨p, h⟩
    cases news : f.informs with
    | true => rfl
    | false =>
      apply False.elim
      apply noFirstProofPolicy
      refine ⟨p, ?_⟩
      intro r
      cases r with
      | discovery => exact h .discovery
      | equalCredit => exact h .equalCredit
      | noBlindDuplication => exact h .noBlindDuplication
      | availableEvidence => exact h .availableEvidence news
  · intro news
    refine ⟨⟨true, true, false⟩, ?_⟩
    intro r
    cases r <;> simp [HoldsAfterFiling, Holds, credits, alreadyDone, news]

/-- The fifth axiom governs any substantive public disclosure, including
    a preprint. It leaves a lab free to work in private. -/
def explainBeforePublication (f : Filing) : Prop :=
  f.informs = true → f = .explainedPaper

theorem allFive_iff_explanationReady (ready : Bool) :
    (∃ f, f.available ready ∧ explainBeforePublication f ∧
      ∃ p, ∀ r, HoldsAfterFiling p f r) ↔ ready = true := by
  constructor
  · rintro ⟨f, available, explainFirst, advice⟩
    exact available (explainFirst ((timelyPublication_iff f).mp advice))
  · intro h
    refine ⟨.explainedPaper, fun _ => h, fun _ => rfl, ?_⟩
    exact (timelyPublication_iff .explainedPaper).mpr rfl

theorem noPublicationPolicyOnMonday :
    ¬ ∃ f, f.available false ∧ explainBeforePublication f ∧
      ∃ p, ∀ r, HoldsAfterFiling p f r := by
  intro h
  cases (allFive_iff_explanationReady false).mp h

/-- Drop only the fifth axiom: release a checkable proof even on Monday. -/
theorem certificateBeforeExplanation :
    Filing.certificate.available false ∧
      ∃ p, ∀ r, HoldsAfterFiling p .certificate r := by
  exact ⟨by simp [Filing.available], (timelyPublication_iff .certificate).mpr rfl⟩

/-- Alternatively keep the fifth axiom and drop any one research rule.
    The four witnesses from the private-proof case all work with silence. -/
theorem omitOneResearchRule (drop : Rule) :
    ∃ f, f.available false ∧ explainBeforePublication f ∧
      ∃ p, ∀ r, r ≠ drop → HoldsAfterFiling p f r := by
  refine ⟨.silence, by simp [Filing.available], by simp [explainBeforePublication, Filing.informs],
    policyDropping drop, ?_⟩
  intro r different
  have retained := eachRuleNecessary drop r different
  cases r <;> simpa [HoldsAfterFiling, Filing.informs] using retained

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
