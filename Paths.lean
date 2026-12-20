import Init
/- Finite checks for the adaptive rereading reduction. No Gaussian or measure assumptions here. -/
namespace ReRead
universe u
variable {A B : Type}
inductive Plan (A B : Type) where
  | done : B → Plan A B
  | ask : Nat → (A → Plan A B) → Plan A B

def answer (p : Plan A B) (x : Nat → A) : B × List Nat :=
  match p with
  | .done b => (b, [])
  | .ask j next =>
    let tail := answer (next (x j)) x
    (tail.1, j :: tail.2)

-- Matching only the rows visited in the first run forces both paths and outputs to coincide.
theorem replay (p : Plan A B) (x y : Nat → A)
    (agree : ∀ j ∈ (answer p x).2, x j = y j) :
    answer p x = answer p y := by
  induction p with
  | done b => rfl
  | ask j next ih =>
    have hj : x j = y j := agree j (by simp [answer])
    have ht : answer (next (x j)) x = answer (next (x j)) y := by
      apply ih (x j)
      intro k hk
      exact agree k (by simp [answer, hk])
    simp only [answer, ← hj, ht]

-- Membership in the event of reading exactly a particular set is decided by those rows.
def picked (p : Plan A B) (x : Nat → A) (S : Nat → Prop) :=
  ∀ j, j ∈ (answer p x).2 ↔ S j

theorem fiber (p : Plan A B) (x y : Nat → A) (S : Nat → Prop)
    (agree : ∀ j, S j → x j = y j) : picked p x S ↔ picked p y S := by
  constructor
  · intro h j
    have same := replay p x y (fun k hk => agree k ((h k).mp hk))
    rw [← same]
    exact h j
  · intro h j
    have same := replay p y x (fun k hk => (agree k ((h k).mp hk)).symm)
    rw [← same]
    exact h j

-- A deterministic padding convention can include one free record.
-- The padded run need not actually query the dummy entries.
theorem padded (p : Plan A B) (x y : Nat → A) (pad : List Nat → Nat → Prop)
    (covers : ∀ l j, j ∈ l → pad l j)
    (agree : ∀ j, pad (answer p x).2 j → x j = y j) :
    answer p x = answer p y ∧ pad (answer p x).2 = pad (answer p y).2 := by
  have same := replay p x y (fun j hj => agree j (covers _ _ hj))
  exact ⟨same, by rw [same]⟩

#print axioms replay
#print axioms fiber
#print axioms padded
end ReRead
