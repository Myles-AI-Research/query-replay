import Mathlib.Analysis.Normed.Group.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Positivity

namespace Replay

-- Deterministic final step in Lemma 4. Both predicted vectors include the
-- same affine offset. A, D are applied to the fitted parameter difference.
theorem perturbedFit {Y : Type} [NormedAddCommGroup Y]
    (A D fitted truth label : Y) (radius gap noise : ℝ)
    (gap_pos : 0 < gap)
    (lower : 2 * gap * radius ≤ ‖A‖)
    (perturb : ‖D‖ ≤ gap * radius)
    (relation : A + D = fitted - truth)
    (objective : ‖fitted - label‖ ≤ ‖truth - label‖)
    (residual : ‖truth - label‖ ≤ noise) :
    radius ≤ 2 * noise / gap := by
  have h := norm_add_le (fitted-label) (label-truth)
  rw [sub_add_sub_cancel, norm_sub_rev label] at h
  have v := norm_sub_le (A+D) D
  rw [add_sub_cancel_right,relation] at v
  apply (le_div_iff₀ gap_pos).mpr
  nlinarith

-- An ambient ball hit after projection and normalization.
theorem normalize {Y : Type} [NormedAddCommGroup Y]
    (u v w : Y) (r e : ℝ)
    (hr : 0 < r) (hu : ‖u‖ = r) (huv : ‖u-v‖ ≤ e)
    (normalize_dist : ‖v-w‖ = |‖v‖-r|) :
    ‖u-w‖ / r ≤ 2*e/r := by
  have h : |‖v‖-r| ≤ e := by
    rw [← hu,abs_sub_comm]
    exact (abs_norm_sub_norm_le u v).trans huv
  have g := norm_add_le (u-v) (v-w)
  rw [sub_add_sub_cancel,normalize_dist] at g
  exact div_le_div_of_nonneg_right (by linarith) hr.le

-- The two sources of decay have to pay for the same family of possible sets.
theorem endgame (p N K L t : ℝ) (m : ℕ)
    (hn : 0 ≤ N) (ht : 0 < t) (ho : t ≤ 1) (hk : 0 ≤ K)
    (hK : K ≤ (16/t)^m) (hL : L ≤ t^(4*m))
    (sets : N*(64*t)^m ≤ 1/64)
    (branch : p ≤ 1/2 + N*(K*L/(1/4) + (8*t)^m/(1/4:ℝ)^(m+1))) :
    p < 2/3 := by
  have a : K*L ≤ (64*t)^m := by
    refine (mul_le_mul_of_nonneg_left hL hk).trans ?_
    refine (mul_le_mul_of_nonneg_right hK (by positivity)).trans ?_
    rw [pow_mul,← mul_pow]
    apply pow_le_pow_left₀ (by positivity)
    have h : t^2 ≤ 1 := by nlinarith
    have g : t^4 ≤ t^2 := by nlinarith [mul_le_mul_of_nonneg_left h (sq_nonneg t)]
    field_simp
    nlinarith [sq_nonneg t]
  have d : (8*t)^m/(1/4:ℝ)^(m+1) ≤ 4*(64*t)^m := by
    calc
      _ = 4*(32*t)^m := by
        rw [pow_succ,div_eq_mul_inv,mul_inv_rev,← inv_pow]
        rw [show (1/4:ℝ)⁻¹ = 4 by norm_num,show 32*t = 8*t*4 by ring,mul_pow (8*t)]
        ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (by positivity) (by linarith) m) (by norm_num)
  have e : K*L/(1/4) + (8*t)^m/(1/4:ℝ)^(m+1) ≤ 8*(64*t)^m := by linarith
  linarith [mul_le_mul_of_nonneg_left e hn]

-- For normalized rows the removed component is the current scalar error
-- times the row. Expansion of the squared norm gives this contraction.
theorem rowStep (old cross coeff newSq : ℝ)
    (identify : cross = coeff)
    (expand : newSq = old - 2*coeff*cross + coeff^2) :
    newSq = old - cross^2 := by rw [identify,expand,identify]; ring

-- Rounding after a nonexpansive update at each row.
theorem accumulation (err : ℕ → ℝ) (step : ℝ) (n : ℕ)
    (start : err 0 = 0) (update : ∀ j < n, err (j+1) ≤ err j + step) :
    err n ≤ n*step := by
  induction n with
  | zero => simp [start]
  | succ j ih =>
    have g := ih (fun i h => update i (by omega))
    push_cast
    linarith [update j (by omega)]

-- The relative variance of the product of independent contractions.
theorem secondFactor (d : ℝ) (hd : 1 < d) :
    1 - 2/d + 3/(d*(d+2)) =
    (1-1/d)^2 * (1 + 2/((d-1)*(d+2))) := by
  have h₁ : 0 < d := by linarith
  have h₂ : 0 < d-1 := by linarith
  have h₃ : 0 < d+2 := by linarith
  field_simp
  ring

#print axioms rowStep
#print axioms accumulation
#print axioms secondFactor
#print axioms perturbedFit
#print axioms normalize
#print axioms endgame
end Replay
