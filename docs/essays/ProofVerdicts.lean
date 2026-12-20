/-!
Companion to “One Proof, Two Verdicts”. Check with Lean 4.8.0:
  lean docs/essays/ProofVerdicts.lean
-/

namespace ProofVerdicts

variable {Argument : Type u}

inductive Origin where
  | human
  | machine

/-- Hold the submitted text fixed and change only who found it. -/
theorem noBlanketMachineVeto (accepts : Origin → Argument → Prop)
    (sameText : ∀ p, accepts .human p ↔ accepts .machine p)
    {p : Argument} (acceptedFromHuman : accepts .human p) :
    ¬ (∀ q, ¬ accepts .machine q) := by
  intro veto
  exact veto p ((sameText p).mp acceptedFromHuman)

/-- A single acceptance rule must admit every certified argument and
    require an explanation of every argument it admits. -/
def ServesBoth (certifies explains accepts : Argument → Prop) : Prop :=
  (∀ p, certifies p → accepts p) ∧ (∀ p, accepts p → explains p)

theorem commonRule_iff (certifies explains : Argument → Prop) :
    (∃ accepts, ServesBoth certifies explains accepts) ↔
      (∀ p, certifies p → explains p) := by
  constructor
  · rintro ⟨_, admit, explain⟩ p certified
    exact explain p (admit p certified)
  · intro h
    exact ⟨certifies, fun _ hp => hp, h⟩

/-- Whether a historical argument meets either criterion is an input. -/
theorem noCommonRule {certifies explains : Argument → Prop} {p : Argument}
    (certified : certifies p) (unexplained : ¬ explains p) :
    ¬ ∃ accepts, ServesBoth certifies explains accepts := by
  intro rule
  exact unexplained ((commonRule_iff certifies explains).mp rule p certified)

/-- Number of recorded responses contradicted by one verdict on one argument. -/
def dissent (yes no : Nat) : Bool → Nat
  | true => no
  | false => yes

theorem leastDissent (yes no : Nat) :
    (∀ verdict, min yes no ≤ dissent yes no verdict) ∧
    (∃ verdict, dissent yes no verdict = min yes no) := by
  constructor
  · intro verdict
    cases verdict with
    | false => exact Nat.min_le_left yes no
    | true => exact Nat.min_le_right yes no
  · rcases Nat.le_total yes no with h | h
    · exact ⟨false, (Nat.min_eq_left h).symm⟩
    · exact ⟨true, (Nat.min_eq_right h).symm⟩

/-- A reported split suffices even when the exact counts are unavailable. -/
theorem splitHasNoExactFit (otherYes otherNo : Nat) :
    ¬ ∃ verdict, dissent (otherYes + 1) (otherNo + 1) verdict = 0 := by
  rintro ⟨verdict, h⟩
  cases verdict <;> exact Nat.noConfusion h

/-- Inglis et al. (2013), §5.1: 29 accepted, 80 rejected the same text. -/
theorem calculusDissent (rule : Argument → Bool) (calculus : Argument) :
    29 ≤ dissent 29 80 (rule calculus) :=
  (leastDissent 29 80).1 (rule calculus)

end ProofVerdicts
