/-!
Companion to “Should You Try to Prove It?”  •  Lean 4.8.0  •  no imports

The conjecture has the same truth value in every history. The event that
varies is the discovery of a sound proof of precisely that conjecture.
-/
namespace ProofVerdicts

/-! ## What must the researcher be able to distinguish? -/

variable {World Evidence : Type}

def CanAdvise (seen : World → Evidence) (mustAllow mustDecline : World → Prop) : Prop :=
  ∃ permit : Evidence → Prop,
    (∀ w, mustAllow w → permit (seen w)) ∧
    (∀ w, mustDecline w → ¬ permit (seen w))

/-- A verdict exists precisely when opposite obligations never share an
observation. The witness is a predicate. No computability is assumed. -/
theorem policyExists_iff_separated (seen : World → Evidence)
    (mustAllow mustDecline : World → Prop) :
    CanAdvise seen mustAllow mustDecline ↔
    (∀ a b, mustAllow a → mustDecline b → seen a ≠ seen b) := by
  constructor
  · rintro ⟨permit, yes, no⟩ a b ha hb same
    exact no b hb (same ▸ yes a ha)
  · intro separated
    refine ⟨fun e => ∃ w, mustAllow w ∧ seen w = e, ?_, ?_⟩
    · exact fun w h => ⟨w, h, rfl⟩
    · rintro b hb ⟨a, ha, same⟩
      exact separated a b ha hb same

/-- Even one possible false positive indistinguishable from a true notice
defeats a requirement to get the verdict right in every history. -/
theorem ambiguityBlocksGuarantee (seen : World → Evidence) (solved : World → Prop)
    (a b : World) (ha : ¬ solved a) (hb : solved b) (same : seen a = seen b) :
    ¬ CanAdvise seen (fun w => ¬ solved w) solved :=
  fun h => (policyExists_iff_separated seen _ _).mp h a b ha hb same

/-! ## The race for priority -/

inductive History where
  | openProblem | privateMachineProof

/-- The verdicts are initially allowed to depend on the whole history.
Rule 4 will require that they can be given using only the observation. -/
structure Policy where
  creditsMachine : Bool
  allow : History → Prop

inductive Rule where
  | discovery | equalCredit | noBlindDuplication | availableEvidence

/-- A human proof gets priority by convention. For the first-proof race,
the machine's discovery takes priority exactly when the policy credits it. -/
def firstProof (p : Policy) : Prop := p.creditsMachine = true

/-- The project is open in the first history. In the second, 'taken p'
says whether someone has secured the distinction the researcher seeks. -/
def Holds (p : Policy) (taken : Policy → Prop) (seen : History → Evidence) : Rule → Prop
  | .discovery => p.allow .openProblem
  | .equalCredit => p.creditsMachine = true
  | .noBlindDuplication => taken p → ¬ p.allow .privateMachineProof
  | .availableEvidence => ∃ permit : Evidence → Prop, ∀ w, p.allow w ↔ permit (seen w)

/-- Axioms 1, 3 and 4 force separation whenever priority has been taken. -/
theorem separationRequired {p : Policy} {taken : Policy → Prop} {seen : History → Evidence}
    (yes : Holds p taken seen .discovery) (secured : taken p)
    (no : Holds p taken seen .noBlindDuplication)
    (evidence : Holds p taken seen .availableEvidence) :
    seen .openProblem ≠ seen .privateMachineProof := by
  obtain ⟨permit, agrees⟩ := evidence
  intro same
  exact no secured ((agrees _).mpr (same ▸ (agrees _).mp yes))

/-- With equal credit, the first-proof problem is exactly a separation problem. -/
theorem firstProof_iff_separated (seen : History → Evidence) :
    (∃ p, ∀ r, Holds p firstProof seen r) ↔
    seen .openProblem ≠ seen .privateMachineProof := by
  constructor
  · rintro ⟨p, h⟩
    exact separationRequired (h .discovery) (h .equalCredit)
      (h .noBlindDuplication) (h .availableEvidence)
  · intro different
    have advice : CanAdvise seen (· = .openProblem) (· = .privateMachineProof) := by
      apply (policyExists_iff_separated seen _ _).mpr
      rintro a b rfl rfl
      exact different
    obtain ⟨permit, yes, no⟩ := advice
    refine ⟨⟨true, fun w => permit (seen w)⟩, ?_⟩
    intro r
    cases r with
    | discovery => exact yes _ rfl
    | equalCredit => rfl
    | noBlindDuplication => exact fun _ => no _ rfl
    | availableEvidence => exact ⟨permit, fun _ => Iff.rfl⟩

/-! ## What can the lab disclose? -/

inductive Filing where
  | silence | notice | certificate | explainedPaper

/-- A notice carries no proof. Both other public filings identify the
conjecture and provide a proof that can be checked by computer. -/
def Filing.publishesProof : Filing → Bool
  | .silence | .notice => false
  | .certificate | .explainedPaper => true

def Filing.available (f : Filing) (ready : Bool) : Prop :=
  f = .explainedPaper → ready = true

/-- Axiom 5 requires an explanation to be ready when a proof is made public. -/
def explainBeforePublication (ready : Bool) (f : Filing) : Prop :=
  f.publishesProof = true → ready = true

/-- The essay's channel assumption, separate from rule 4. The lab files
nothing in the open history. Only a public proof changes usable evidence. -/
def proofOnly (f : Filing) : History → Bool
  | .openProblem => false
  | .privateMachineProof => f.publishesProof

theorem noFirstProofPolicy : ¬ ∃ p, ∀ r, Holds p firstProof (proofOnly .silence) r :=
  fun h => (firstProof_iff_separated _).mp h rfl

theorem timelyPublication_iff (f : Filing) :
    (∃ p, ∀ r, Holds p firstProof (proofOnly f) r) ↔ f.publishesProof = true := by
  rw [firstProof_iff_separated]
  cases f <;> decide

def AllFive (seen : Filing → History → Evidence) (ready : Bool) : Prop :=
  ∃ f, f.available ready ∧ explainBeforePublication ready f ∧
    ∃ p, ∀ r, Holds p firstProof (seen f) r

/-- The general criterion allows any channel for the lab's announcement. -/
theorem allFive_iff_separated (seen : Filing → History → Evidence) (ready : Bool) :
    AllFive seen ready ↔
      ∃ f, f.available ready ∧ explainBeforePublication ready f ∧
        seen f .openProblem ≠ seen f .privateMachineProof := by
  simp only [AllFive, firstProof_iff_separated]

theorem allFive_iff_explanationReady (ready : Bool) :
    AllFive proofOnly ready ↔ ready = true := by
  constructor
  · rintro ⟨f, _, explain, advice⟩
    exact explain ((timelyPublication_iff f).mp advice)
  · intro h
    exact ⟨.explainedPaper, fun _ => h, fun _ => h,
      (timelyPublication_iff .explainedPaper).mpr rfl⟩

theorem noPublicationPolicyOnMonday : ¬ AllFive proofOnly false := by
  intro h
  cases (allFive_iff_explanationReady false).mp h

/-- Suppose instead a trusted checker sends a reliable bit about this
conjecture. The notice is sent on discovery and never in the open history. -/
def trustedNotice (f : Filing) : History → Bool
  | .openProblem => false
  | .privateMachineProof => match f with
    | .silence => false
    | .notice | .certificate | .explainedPaper => true

theorem oneBitSuffices : AllFive trustedNotice false := by
  apply (allFive_iff_separated _ _).mpr
  exact ⟨.notice, by simp [Filing.available],
    by simp [explainBeforePublication, Filing.publishesProof], by decide⟩

/-! ## Which assumptions are necessary under the essay's channel? -/

/-- Each row gives up the rule that names it. Dropping equal credit
changes who gets priority, while the machine's discovery remains a fact. -/
def policyDropping : Rule → Policy
  | .discovery => ⟨true, fun _ => False⟩
  | .equalCredit => ⟨false, fun _ => True⟩
  | .noBlindDuplication => ⟨true, fun _ => True⟩
  | .availableEvidence => ⟨true, (· = .openProblem)⟩

theorem eachRuleNecessary (drop keep : Rule) (different : keep ≠ drop) :
    Holds (policyDropping drop) firstProof (proofOnly .silence) keep := by
  cases drop <;> cases keep <;> simp_all [Holds, firstProof, policyDropping]
  · exact ⟨fun _ => False, by simp⟩
  · exact ⟨fun _ => True, by simp⟩
  · exact ⟨fun _ => True, by simp⟩

theorem omitOneResearchRule (drop : Rule) :
    ∃ f, f.available false ∧ explainBeforePublication false f ∧
      ∃ p, ∀ r, r ≠ drop → Holds p firstProof (proofOnly f) r :=
  ⟨.silence, by simp [Filing.available],
    by simp [explainBeforePublication, Filing.publishesProof],
    policyDropping drop, eachRuleNecessary drop⟩

/-- Dropping axiom 5 permits immediate release of the certificate. -/
theorem certificateBeforeExplanation :
    Filing.certificate.available false ∧
    ∃ p, ∀ r, Holds p firstProof (proofOnly .certificate) r :=
  ⟨by simp [Filing.available], (timelyPublication_iff .certificate).mpr rfl⟩

/-- Alternative reading of axiom 3. The mere existence of a prior proof
requires a refusal regardless of credit. Axiom 2 is then redundant. -/
def priorProofExists (_ : Policy) : Prop := True

theorem fourEnough :
    ¬ ∃ (f : Filing) (p : Policy), f.available false ∧ explainBeforePublication false f ∧
      Holds p priorProofExists (proofOnly f) .discovery ∧
      Holds p priorProofExists (proofOnly f) .noBlindDuplication ∧
      Holds p priorProofExists (proofOnly f) .availableEvidence := by
  rintro ⟨f, p, _, explain, yes, no, evidence⟩
  have different := separationRequired yes trivial no evidence
  cases f <;> simp_all [explainBeforePublication, Filing.publishesProof, proofOnly]

/-- With no filing and no explanation, either alternative prize remains open. -/
def firstHumanExplanation (ready : Bool) (_ : Policy) : Prop := ready = true
def firstPublishedProof (f : Filing) (_ : Policy) : Prop := f.publishesProof = true

theorem openProjectPolicy (taken : Policy → Prop) (free : ∀ p, ¬ taken p) :
    ∃ p, ∀ r, Holds p taken (proofOnly .silence) r := by
  refine ⟨⟨true, fun _ => True⟩, ?_⟩
  intro r
  cases r with
  | discovery => trivial
  | equalCredit => rfl
  | noBlindDuplication => exact fun h => (free _ h).elim
  | availableEvidence => exact ⟨fun _ => True, fun _ => Iff.rfl⟩

theorem explanationPolicy :
    ∃ p, ∀ r, Holds p (firstHumanExplanation false) (proofOnly .silence) r :=
  openProjectPolicy _ (by simp [firstHumanExplanation])

theorem publicationPriorityPolicy :
    ∃ p, ∀ r, Holds p (firstPublishedProof .silence) (proofOnly .silence) r :=
  openProjectPolicy _ (by simp [firstPublishedProof, Filing.publishesProof])

/-! ## Four dates for priority

A correct discovery can happen offline. An automatic timestamp records a
private version without a voluntary claim. A priority filing is an explicit
request for credit and may remain confidential. Publication makes the proof
public. These are four possible conventions for a mathematical prize.
-/
namespace Priority

inductive Claimant where
  | labMachine | ada | ben | cleo

inductive Clock where
  | discovery | autoSave | priorityFiling | publication

/-- The audit checks whether the version at the recorded date already
contained a correct proof. A later correction cannot validate an old draft. -/
structure Entry where
  clock : Clock
  who : Claimant
  day : Nat
  verified : Bool

/-- The winning entry must strictly precede every other qualifying entry
on its clock. Simultaneous rival entries do not give a unique winner. -/
def Wins (log : List Entry) (clock : Clock) (who : Claimant) (day : Nat) : Prop :=
  ⟨clock, who, day, true⟩ ∈ log ∧
  ∀ e ∈ log, e.clock = clock → e.verified = true →
    (e.day = day ∧ e.who = who) ∨ day < e.day

/-- At the day 5 audit the four independent proofs check. Cleo's day 1
draft was incomplete. The machine worked offline. Ada never filed.
Ben filed confidentially. Cleo posted the first public proof on day 4. -/
def audited : List Entry := [
  ⟨.discovery, .labMachine, 1, true⟩,
  ⟨.autoSave, .cleo, 1, false⟩,
  ⟨.discovery, .ada, 2, true⟩, ⟨.autoSave, .ada, 2, true⟩,
  ⟨.discovery, .ben, 3, true⟩, ⟨.autoSave, .ben, 3, true⟩,
  ⟨.priorityFiling, .ben, 3, true⟩,
  ⟨.discovery, .cleo, 4, true⟩, ⟨.publication, .cleo, 4, true⟩]

theorem fourDifferentWinners :
    Wins audited .discovery .labMachine 1 ∧
    Wins audited .autoSave .ada 2 ∧
    Wins audited .priorityFiling .ben 3 ∧
    Wins audited .publication .cleo 4 ∧
    (∀ e ∈ audited, e.who = .ada → e.clock ≠ .priorityFiling) := by
  simp [Wins, audited]

/-- In the separate Sunday case the lab saves the first correct version.
A later audit establishes priority as of Sunday. The researcher need not
have access to the log on Monday. -/
def timestampTaken (log : List Entry) (p : Policy) : Prop :=
  p.creditsMachine = true ∧ ∃ day, Wins log .autoSave .labMachine day

theorem privateTimestampCannotGuide (log : List Entry) (day : Nat)
    (savedFirst : Wins log .autoSave .labMachine day)
    (seen : History → Evidence) (same : seen .openProblem = seen .privateMachineProof) :
    ¬ ∃ p, ∀ r, Holds p (timestampTaken log) seen r := by
  rintro ⟨p, h⟩
  have taken : timestampTaken log p := ⟨h .equalCredit, day, savedFirst⟩
  exact separationRequired (h .discovery) taken (h .noBlindDuplication)
    (h .availableEvidence) same

end Priority

/-! ## If an occasional wrong verdict is allowed

List each observation once. The two weights at e count histories with
observation e requiring yes and no respectively. They can also encode
joint probabilities scaled to a common denominator, including error costs.
-/
namespace Finite

def total (weight : Evidence → Nat) : List Evidence → Nat
  | [] => 0
  | e :: es => weight e + total weight es

variable (yes no : Evidence → Nat)

def mistake (permit : Evidence → Bool) (e : Evidence) : Nat :=
  if permit e then no e else yes e

def best (e : Evidence) : Bool := decide (no e ≤ yes e)

def overlap (e : Evidence) : Nat := min (yes e) (no e)

/-- The minimum weighted error equals the sum of the smaller weights.
The rule 'best' attains this bound, permitting in a tie. -/
theorem optimalLoss (es : List Evidence) :
    total (mistake yes no (best yes no)) es = total (overlap yes no) es ∧
    ∀ permit, total (overlap yes no) es ≤ total (mistake yes no permit) es := by
  induction es with
  | nil => exact ⟨rfl, fun _ => Nat.le_refl _⟩
  | cons e es ih =>
    constructor
    · rw [total, total, ih.1]
      by_cases h : no e ≤ yes e
      · simp [mistake, best, h, overlap, Nat.min_eq_right h]
      · simp [mistake, best, h, overlap, Nat.min_eq_left (Nat.le_of_not_le h)]
    · intro permit
      apply Nat.add_le_add _ (ih.2 permit)
      cases h : permit e with
      | false => simpa [mistake, h, overlap] using Nat.min_le_left (yes e) (no e)
      | true => simpa [mistake, h, overlap] using Nat.min_le_right (yes e) (no e)

/-- The optimum is zero exactly when the two kinds of obligation
have disjoint support on the listed observations. -/
theorem zeroLoss_iff_separated (es : List Evidence) :
    total (mistake yes no (best yes no)) es = 0 ↔
    ∀ e ∈ es, yes e = 0 ∨ no e = 0 := by
  rw [(optimalLoss yes no es).1]
  induction es with
  | nil => simp [total]
  | cons e es ih =>
    have zero : overlap yes no e = 0 ↔ yes e = 0 ∨ no e = 0 := by
      unfold overlap
      constructor
      · intro h
        by_cases le : yes e ≤ no e
        · exact Or.inl ((Nat.min_eq_left le).symm.trans h)
        · exact Or.inr ((Nat.min_eq_right (Nat.le_of_not_le le)).symm.trans h)
      · rintro (h | h) <;> simp [h]
    rw [total, Nat.add_eq_zero_iff, zero, ih]
    simp

end Finite
end ProofVerdicts
