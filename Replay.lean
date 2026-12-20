import Mathlib.MeasureTheory.Measure.Prod
import Mathlib.MeasureTheory.Integral.Lebesgue.Markov
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/- Query-Replay. All probability inequalities below use actual measures.
   No atomicity, discreteness of the posteriors or independence between
   candidate sets is required. -/
open MeasureTheory Set
open scoped ENNReal
namespace Replay
noncomputable section

variable {S Z W I : Type} [MeasurableSpace S] [MeasurableSpace Z] [MeasurableSpace W]
variable (μ : Measure S) (ν : Measure Z) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
variable (H : Set (Z × S))

def sectionZ (s : S) := {z | (z,s) ∈ H}
def sectionS (z : Z) := {s | (z,s) ∈ H}
def heavy (b : ℝ≥0∞) := {z | b + b ≤ μ (sectionS H z)}

lemma msS (h : MeasurableSet H) (z : Z) : MeasurableSet (sectionS H z) :=
  h.preimage (measurable_const.prodMk measurable_id)
lemma msZ (h : MeasurableSet H) (s : S) : MeasurableSet (sectionZ H s) :=
  h.preimage (measurable_id.prodMk measurable_const)

lemma msHeavy (h : MeasurableSet H) (b : ℝ≥0∞) :
    MeasurableSet (heavy μ H b) := by
  have q : Measurable (H.indicator (fun _ => (1 : ℝ≥0∞))) := measurable_const.indicator h
  have u : Measurable fun z => μ (sectionS H z) := by
    convert (Measurable.lintegral_prod_right' (ν := μ) q) using 1
    funext z
    exact (lintegral_indicator_one (msS H h z)).symm
  exact measurableSet_le measurable_const u

-- After excluding a tube, each heavy query still hits mass at least b.
-- Integrating in reverse order transfers a bound from one more witness.
theorem advance {D : Set Z} {T : Set S} {b c : ℝ≥0∞} {j : ℕ}
    (h : MeasurableSet H) (d : MeasurableSet D) (t : MeasurableSet T)
    (hb : b ≠ ∞) (ht : μ T ≤ b) (hd : D ⊆ heavy μ H b)
    (child : ∀ s ∉ T, b^j * ν (D ∩ sectionZ H s) ≤ c) :
    b^(j+1) * ν D ≤ c := by
  let A := (D ×ˢ Tᶜ) ∩ H
  have ha : MeasurableSet A := (d.prod t.compl).inter h
  let f := A.indicator (fun _ => (1 : ℝ≥0∞))
  have hf : Measurable f := measurable_const.indicator ha
  have hz (z : Z) : D.indicator (fun _ => b) z ≤ ∫⁻ s, f (z,s) ∂μ := by
    by_cases dz : z ∈ D
    · rw [indicator_of_mem dz]
      change b ≤ ∫⁻ s, (sectionS A z).indicator 1 s ∂μ
      rw [lintegral_indicator_one (msS A ha z)]
      apply ENNReal.le_of_add_le_add_left hb
      have sub : sectionS H z ⊆ T ∪ sectionS A z := by
        intro s hs
        by_cases st : s ∈ T
        · exact Or.inl st
        · exact Or.inr ⟨⟨dz,st⟩,hs⟩
      exact (show b+b ≤ μ (sectionS H z) from hd dz).trans
        ((measure_mono sub).trans ((measure_union_le _ _).trans (add_le_add_left ht _)))
    · rw [indicator_of_notMem dz]
      exact zero_le
  have hs (s : S) : b^j * (∫⁻ z, f (z,s) ∂ν) ≤ c := by
    change b^j * (∫⁻ z, (sectionZ A s).indicator 1 z ∂ν) ≤ c
    rw [lintegral_indicator_one (msZ A ha s)]
    by_cases st : s ∈ T
    · have he : sectionZ A s = ∅ :=
        eq_empty_of_forall_notMem fun _ hh => hh.1.2 st
      rw [he,measure_empty,mul_zero]
      exact zero_le
    · have sub : sectionZ A s ⊆ D ∩ sectionZ H s := fun _ hh => ⟨hh.1.1,hh.2⟩
      exact (mul_le_mul_right (measure_mono sub) _).trans (child s st)
  rw [pow_succ, mul_assoc, ← lintegral_indicator_const d]
  refine (mul_le_mul_right (lintegral_mono hz) _).trans ?_
  rw [lintegral_lintegral_swap (f := fun z s => f (z,s)) hf.aemeasurable,
      ← lintegral_const_mul _ (Measurable.lintegral_prod_left' hf)]
  exact (lintegral_mono hs).trans (by simp)

-- A certificate describes the geometry only. At each extension the excluded
-- tube has a cover by K balls. After all extensions the query set is small.
def Fan (ball : S → Set S) (K : ℕ) (c : ℝ≥0∞) : ℕ → Set Z → Prop
  | 0,D => ν D ≤ c
  | j+1,D => ∃ T : Set S, MeasurableSet T ∧
      (∃ centers : Fin K → S, T ⊆ ⋃ i, ball (centers i)) ∧
      ∀ s ∉ T, Fan ball K c j (D ∩ sectionZ H s)

theorem fan_bound {ball : S → Set S} {K j : ℕ} {c b B : ℝ≥0∞} {D : Set Z}
    (h : MeasurableSet H) (d : MeasurableSet D) (hb : b ≠ ∞)
    (hd : D ⊆ heavy μ H b) (mass : ∀ s, μ (ball s) ≤ B)
    (budget : (K : ℝ≥0∞)*B ≤ b) (cert : Fan ν H ball K c j D) :
    b^j * ν D ≤ c := by
  induction j generalizing D with
  | zero => rw [pow_zero,one_mul]; exact cert
  | succ j ih =>
    rw [Fan] at cert
    obtain ⟨T,t,⟨a,cover⟩,next⟩ := cert
    have cost : μ T ≤ b := by
      refine (measure_mono cover).trans ((measure_iUnion_fintype_le μ _).trans ?_)
      refine (Finset.sum_le_sum (fun i _ => mass (a i))).trans ?_
      simpa using budget
    exact advance μ ν H h d t hb cost hd fun s out =>
      ih (d.inter (msZ H h s)) (inter_subset_left.trans hd) (next s out)

-- Restrict the actual decoder to its selected path. Charge the baseline only
-- on that event. A bad posterior can always be paid for by K*B.
def hits (V : Set Z) := ∫⁻ z, V.indicator (fun t => μ (sectionS H t)) z ∂ν

theorem branch {ball : S → Set S} {K j : ℕ} {c b B : ℝ≥0∞} {V : Set Z}
    (h : MeasurableSet H) (v : MeasurableSet V) (hb : b ≠ ∞) (hp : b ≠ 0)
    (mass : ∀ s, μ (ball s) ≤ B)
    (cert : Fan ν H ball K c j (heavy μ H b)) :
    hits μ ν H V ≤ (b+b)*ν V + (K*B / b + c / b^j) := by
  have hu (z : Z) : μ (sectionS H z) ≤ 1 := prob_le_one
  by_cases hk : (K : ℝ≥0∞)*B ≤ b
  · have tail : ν (heavy μ H b) ≤ c / b^j := by
      rw [ENNReal.le_div_iff_mul_le (Or.inl (pow_ne_zero _ hp)) (Or.inl (ENNReal.pow_ne_top hb)),mul_comm]
      exact fan_bound μ ν H h (msHeavy μ H h b) hb (Subset.rfl) mass hk cert
    have point (z : Z) : V.indicator (fun t => μ (sectionS H t)) z ≤
        V.indicator (fun _ => b+b) z + (heavy μ H b).indicator 1 z := by
      by_cases zv : z ∈ V
      · rw [indicator_of_mem zv,indicator_of_mem zv]
        by_cases zh : z ∈ heavy μ H b
        · rw [indicator_of_mem zh]
          exact (hu z).trans le_add_self
        · exact (le_of_not_ge zh).trans le_self_add
      · rw [indicator_of_notMem zv]
        exact zero_le
    refine (lintegral_mono point).trans ?_
    rw [lintegral_add_left (measurable_const.indicator v),
        lintegral_indicator_const v, lintegral_indicator_one (msHeavy μ H h b)]
    exact add_le_add le_rfl (tail.trans le_add_self)
  · have one : (1 : ℝ≥0∞) ≤ K*B/b := by
      rw [ENNReal.le_div_iff_mul_le (Or.inl hp) (Or.inl hb),one_mul]
      exact le_of_not_ge hk
    have hi : hits μ ν H V ≤ 1 := by
      refine (lintegral_mono fun z => ((indicator_le_self V _) z).trans (hu z)).trans ?_
      simp
    exact (hi.trans one).trans (le_self_add.trans le_add_self)

variable (P : Measure W) [IsProbabilityMeasure P]

-- W may be the full experiment before the query. Each index uses only its
-- own projection to the information revealed for that fixed set.
theorem adaptive [Fintype I] (post : I → W → Measure S)
    [∀ i w, IsProbabilityMeasure (post i w)] (hit : I → W → Set (Z × S))
    (visit : I → W → Set Z) (ball : S → Set S) (B : I → W → ℝ≥0∞)
    (K j : ℕ) (c b L : ℝ≥0∞) (hb : b ≠ ∞) (hp : b ≠ 0)
    (hm : ∀ i w, MeasurableSet (hit i w)) (vm : ∀ i w, MeasurableSet (visit i w))
    (vmeas : ∀ i, Measurable fun w => ν (visit i w))
    (bm : ∀ i, Measurable (B i))
    (mass : ∀ i w s, post i w (ball s) ≤ B i w)
    (avg : ∀ i, (∫⁻ w, B i w ∂P) ≤ L)
    (partition : ∀ w, ∑ i, ν (visit i w) = 1)
    (cert : ∀ i w, Fan ν (hit i w) ball K c j (heavy (post i w) (hit i w) b)) :
    (∑ i, ∫⁻ w, hits (post i w) ν (hit i w) (visit i w) ∂P) ≤
      b+b + Fintype.card I * (K*L / b + c/b^j) := by
  have step (i : I) :
      (∫⁻ w, hits (post i w) ν (hit i w) (visit i w) ∂P) ≤
      (b+b)*(∫⁻ w, ν (visit i w) ∂P) + (K*L/b + c/b^j) := by
    refine (lintegral_mono (fun w => branch (post i w) ν (hit i w)
      (hm i w) (vm i w) hb hp (mass i w) (cert i w))).trans ?_
    have mv : Measurable fun w => (b+b)*ν (visit i w) := measurable_const.mul (vmeas i)
    have mb : Measurable fun w => (K : ℝ≥0∞)*B i w := measurable_const.mul (bm i)
    rw [lintegral_add_left mv,
        lintegral_const_mul _ (vmeas i), lintegral_add_right _ measurable_const,
        lintegral_const, measure_univ, mul_one]
    simp only [div_eq_mul_inv]
    rw [lintegral_mul_const _ mb, lintegral_const_mul _ (bm i)]
    exact add_le_add le_rfl (add_le_add (mul_le_mul_left (mul_le_mul_right (avg i) _) _) le_rfl)
  refine (Finset.sum_le_sum (s := Finset.univ) (fun i _ => step i)).trans ?_
  rw [Finset.sum_add_distrib, ← Finset.mul_sum, Finset.sum_const,
      ← lintegral_finsetSum _ (fun i _ => vmeas i)]
  simp [partition,nsmul_eq_mul,mul_add]


-- A triangular strip step. Resampling the last independent scalar
-- with law g preserves ν. The preceding event depends only on z.
omit [IsProbabilityMeasure ν] in
theorem strip {A D : Set Z} (g : Measure ℝ) [IsProbabilityMeasure g]
    (F : Z × ℝ → Z) (fm : Measurable F) (law : (ν.prod g).map F = ν)
    (am : MeasurableSet A) (dm : MeasurableSet D)
    (u v : Z → ℝ) (r e : ℝ) (ρ : ℝ≥0∞)
    (hr : 0 < r) (he : 0 ≤ e)
    (small : ∀ x : ℝ, g (Icc (x-e/r) (x+e/r)) ≤ ρ)
    (slope : ∀ z, r ≤ u z)
    (sub : ∀ z t, F (z,t) ∈ D → z ∈ A ∧ |u z * t + v z| ≤ e) :
    ν D ≤ ρ * ν A := by
  have step (z : Z) :
      g (Prod.mk z ⁻¹' (F ⁻¹' D)) ≤ A.indicator (fun _ => ρ) z := by
    by_cases hz : z ∈ A
    · rw [indicator_of_mem hz]
      refine (measure_mono ?_).trans (small (-v z / u z))
      intro t ht
      have a := (sub z t ht).2
      have pu := hr.trans_le (slope z)
      have b : |t - -v z / u z| ≤ e / r := by
        have id : t - -v z / u z = (u z * t + v z) / u z := by
          apply (eq_div_iff pu.ne').2
          rw [sub_mul,div_mul_cancel₀ _ pu.ne']
          ring
        rw [id,abs_div,abs_of_pos pu]
        exact div_le_div₀ he a hr (slope z)
      exact ⟨by linarith [(abs_le.mp b).1],by linarith [(abs_le.mp b).2]⟩
    · have empty : Prod.mk z ⁻¹' (F ⁻¹' D) = ∅ :=
        eq_empty_of_forall_notMem fun t ht => hz (sub z t ht).1
      rw [empty,measure_empty]
      exact zero_le
  calc
    ν D = ((ν.prod g).map F) D := by rw [law]
    _ = _ := Measure.map_apply fm dm
    _ ≤ ρ * ν A := by
      rw [Measure.prod_apply (dm.preimage fm), ← lintegral_indicator_const am]
      exact lintegral_mono step

-- Every joint hit gives the narrow strip used above, even for nonlinear answers.
theorem cancelAnswer (x y a e : ℝ) (hx : |x-a| ≤ e) (hy : |y-a| ≤ e) :
    |x-y| ≤ 2*e := by
  rw [abs_le] at *
  constructor <;> linarith

-- The Gram-Schmidt coefficient is positive after orienting the new coordinate.
-- To chain strips it suffices to provide their one-step certificates.
inductive Chain (ρ : ℝ≥0∞) : ℕ → Set Z → Prop
  | start (A : Set Z) : Chain ρ 0 A
  | extend {n : ℕ} {A D : Set Z} (prev : Chain ρ n A)
      (step : ν D ≤ ρ * ν A) : Chain ρ (n+1) D

theorem chain_bound {ρ : ℝ≥0∞} {n : ℕ} {D : Set Z}
    (ch : Chain ν ρ n D) : ν D ≤ ρ^n := by
  induction ch with
  | start => rw [pow_zero]; exact prob_le_one
  | extend prev step ih =>
    rw [pow_succ']
    exact step.trans (mul_le_mul_right ih _)


-- Build Fan from covers of forbidden extensions and joint strip bounds.
-- The first witness is included in the count. Only subsequent ones
-- contribute factors of ρ.
def joint (xs : List S) : Set Z := {z | ∀ s ∈ xs, (z,s) ∈ H}

theorem makeFan {ball : S → Set S} {K m : ℕ} {ρ : ℝ≥0∞}
    (good : List S → Prop) (empty : good [])
    (tube : List S → Set S)
    (cover : ∀ xs, good xs → xs.length ≤ m →
      MeasurableSet (tube xs) ∧ ∃ a : Fin K → S, tube xs ⊆ ⋃ i, ball (a i))
    (extend : ∀ xs, good xs → xs.length ≤ m → ∀ s ∉ tube xs, good (s::xs))
    (terminal : ∀ xs, good xs → xs.length = m+1 →
       Chain ν ρ m (joint H xs)) (D : Set Z) :
    Fan ν H ball K (ρ^m) (m+1) D := by
  suffices ∀ j : ℕ, ∀ xs : List S, good xs → xs.length+j=m+1 →
      ∀ E, E ⊆ joint H xs → Fan ν H ball K (ρ^m) j E by
    exact this _ [] empty (by simp) D (by simp [joint])
  intro j
  induction j with
  | zero =>
    intro xs g l E sub
    rw [Fan]
    exact (measure_mono sub).trans (chain_bound ν (terminal xs g (by omega)))
  | succ j ih =>
    intro xs g l E sub
    have len : xs.length ≤ m := by omega
    obtain ⟨ms,cv⟩ := cover xs g len
    rw [Fan]
    refine ⟨tube xs,ms,cv,?_⟩
    intro s free
    refine ih (s::xs) (extend xs g len s free) (by simp; omega) _ ?_
    intro z hz y hy
    rcases List.mem_cons.mp hy with e|e
    · subst y; exact hz.2
    · exact sub hz.1 y e

-- The division by the innovation scale is made only for σ > 0.
theorem residual (pred label truth c σ e : ℝ) (hs : 0 < σ) :
    |pred - (c*label + σ*truth)| ≤ e ↔
    |(pred-c*label)/σ - truth| ≤ e/σ := by
  have h : (pred-c*label)/σ - truth = (pred - (c*label + σ*truth))/σ := by
    apply (eq_div_iff hs.ne').2
    rw [sub_mul,div_mul_cancel₀ _ hs.ne']
    ring
  rw [h,abs_div,abs_of_pos hs,div_le_div_iff_of_pos_right hs]

-- Two-point endpoint check, including the equality case.
theorem twoPoint (a b y e : ℝ) (hab : a ≤ b) :
    (|a-y| ≤ e ∧ |b-y| ≤ e) → b-a ≤ 2*e := by
  intro h
  have p := cancelAnswer b a y e h.2 h.1
  rwa [abs_of_nonneg (sub_nonneg.mpr hab)] at p

#print axioms makeFan
#print axioms residual
#print axioms twoPoint


-- Zero replay. For a fixed candidate state, X is a hypothetical list of
-- questions, H its incidence relation with the prior. The probability that
-- two prior signals both fit controls the single-signal probability.
theorem twoCopies (h : MeasurableSet H) :
    (∫⁻ z, μ (sectionS H z) * μ (sectionS H z) ∂ν) =
     ∫⁻ p, ν (sectionZ H p.1 ∩ sectionZ H p.2) ∂(μ.prod μ) := by
  let A : Set (Z × (S × S)) := {t | (t.1,t.2.1) ∈ H ∧ (t.1,t.2.2) ∈ H}
  have ha : MeasurableSet A :=
    (h.preimage (measurable_fst.prodMk measurable_snd.fst)).inter
      (h.preimage (measurable_fst.prodMk measurable_snd.snd))
  have e (z : Z) : (μ.prod μ) (Prod.mk z ⁻¹' A) =
      μ (sectionS H z) * μ (sectionS H z) := by
    change (μ.prod μ) (sectionS H z ×ˢ sectionS H z) = _
    rw [Measure.prod_prod]
  have ep (p : S × S) : ν ((fun z => (z,p)) ⁻¹' A) =
      ν (sectionZ H p.1 ∩ sectionZ H p.2) := rfl
  simp only [← e,← ep]
  rw [← Measure.prod_apply ha,← Measure.prod_apply_symm ha]

theorem noReplay (h : MeasurableSet H) (t : ℝ≥0∞) (ht : t ≠ 0) (ht' : t ≠ ∞)
    (collide : (∫⁻ p, ν (sectionZ H p.1 ∩ sectionZ H p.2) ∂(μ.prod μ)) ≤ t*t) :
    (∫⁻ z, μ (sectionS H z) ∂ν) ≤ t + t := by
  rw [← twoCopies μ ν H h] at collide
  have bound (x : ℝ≥0∞) : x ≤ t + x*x*t⁻¹ := by
    rcases le_total x t with hx|hx
    · exact hx.trans le_self_add
    · have u : x ≤ x*x/t := (ENNReal.le_div_iff_mul_le (Or.inl ht) (Or.inl ht')).mpr
        (mul_le_mul_right hx x)
      rw [div_eq_mul_inv] at u
      exact u.trans le_add_self
  refine (lintegral_mono fun z => bound (μ (sectionS H z))).trans ?_
  rw [lintegral_add_left measurable_const,lintegral_const,measure_univ,mul_one,
    lintegral_mul_const' _ _ (ENNReal.inv_ne_top.mpr ht)]
  refine add_le_add le_rfl ((mul_le_mul_left collide _).trans ?_)
  rw [mul_assoc,ENNReal.mul_inv_cancel ht ht',mul_one]

#print axioms twoCopies
#print axioms noReplay


-- Quantitative vector recovery bounds the expectation of a countable
-- supremum, even if a best center is not attained.
def best (f : ℕ → W → ℝ≥0∞) : ℕ → W → ℕ
  | 0, _ => 0
  | n+1, w => if f (best f n w) w ≤ f (n+1) w then n+1 else best f n w

omit [IsProbabilityMeasure P] in
theorem capSup (f : ℕ → W → ℝ≥0∞) (mf : ∀ i, Measurable (f i))
    (L : ℝ≥0∞) (tail : ∀ u : W → ℕ, Measurable u → (∫⁻ w, f (u w) w ∂P) ≤ L) :
    (∫⁻ w, ⨆ i, f i w ∂P) ≤ L := by
  let g := fun n w => f (best f n w) w
  have gm : ∀ n, Measurable (best f n) ∧ Measurable (g n) := by
    intro n
    induction n with
    | zero => exact ⟨measurable_const, mf 0⟩
    | succ n ih =>
      have h := measurableSet_le ih.2 (mf (n+1))
      constructor
      · change Measurable (Set.piecewise {w | g n w ≤ f (n+1) w}
          (fun _ => n+1) (best f n))
        exact Measurable.piecewise h measurable_const ih.1
      · have eq : g (n+1) = Set.piecewise {w | g n w ≤ f (n+1) w} (f (n+1)) (g n) := by
          funext w
          simp only [g,best,Set.piecewise,Set.mem_ofPred_eq]
          split <;> rfl
        rw [eq]
        exact Measurable.piecewise h (mf _) ih.2
  have mono : Monotone g := by
    apply monotone_nat_of_le_succ
    intro n w
    simp only [g,best]
    split
    · assumption
    · exact le_rfl
  have dom (w : W) : (⨆ i, f i w) ≤ ⨆ n, g n w := by
    apply iSup_le
    intro i
    refine le_trans ?_ (le_iSup (fun n => g n w) i)
    cases i with
    | zero => exact le_rfl
    | succ n =>
      simp only [g,best]
      split
      · exact le_rfl
      · exact le_of_not_ge (by assumption)
  refine (lintegral_mono dom).trans ?_
  rw [lintegral_iSup (fun n => (gm n).2) mono]
  exact iSup_le fun n => tail _ (gm n).1

#print axioms capSup

#print axioms strip
#print axioms cancelAnswer
#print axioms chain_bound

#print axioms advance
#print axioms fan_bound
#print axioms branch
#print axioms adaptive
end
end Replay

