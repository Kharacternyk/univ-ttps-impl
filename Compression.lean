import Encoder

namespace Codec

def compressionAbove20 (payload : PayloadEncoder) (A : Audio) : Prop :=
  20 * encodedBits payload A < W₀ * A.length

private theorem encoded_size (payload : PayloadEncoder) (A : Audio) :
    encodedBits payload A = 8 * ((countHeader A.length).length + frameCount A.length * 24) := by
  rw [encodedBits, E₀, List.length_append, Vector.length_toList]
  rfl

private theorem header_le_count (n : Nat) (hn : 0 < n) :
    (countHeader n).length ≤ n := by
  rw [countHeader]
  split
  · simpa using (show 1 ≤ n by omega)
  · have := header_le_count (n / 128) (by omega)
    simp only [List.length_cons]
    omega
termination_by n

/-- Two base-128 digits cover all sample counts below 16,384. -/
private theorem header_bound (n : Nat) : (countHeader n).length ≤ 2 + n / 16384 := by
  rw [countHeader]
  split
  · simp only [List.length_singleton]
    omega
  · rw [countHeader]
    split
    · simp
    · have := header_le_count (n / 128 / 128) (by omega)
      simp only [List.length_cons]
      omega

/-- A recording longer than 100 ms has K > 20.
    Its duration in milliseconds is 1000 · A.length / r₀. -/
theorem compression_above_20_of_longer_than_100ms (payload : PayloadEncoder) (A : Audio)
    (h : 100 * r₀ < 1000 * A.length) : compressionAbove20 payload A := by
  unfold r₀ at h
  have header := header_bound A.length
  simp only [compressionAbove20, encoded_size, frameCount, down, W₀]
  omega

end Codec
