import Decoder

namespace Codec

private theorem up_down (s n : Nat) (hs : 0 < s) :
    up s (down s n) n = some n := by
  have h := Nat.div_add_mod n s
  have hr := Nat.mod_lt n hs
  simp only [up, down, Nat.add_sub_cancel, Nat.zero_lt_succ, true_and]
  split <;> simp_all <;> omega

private theorem readCount_header (n : Nat) (frames : List UInt8) :
    readCount (countHeader n ++ frames) = some (n, frames) := by
  rw [countHeader]
  split
  · rename_i h
    simp [readCount, Nat.mod_eq_of_lt (by omega : n < 256), h]
  · have digit : 128 + n % 128 < 256 := by omega
    simp [readCount, Nat.mod_eq_of_lt digit, show ¬128 + n % 128 < 128 by omega,
      readCount_header (n / 128) frames, Nat.div_add_mod]
termination_by n

/-- The modeled roundtrip preserves the sample count, including partial frames. -/
theorem roundtrip_length (payload : PayloadEncoder) (A : Audio) :
    D₀ (E₀ payload A) = some A.length := by
  simp [D₀, E₀, readCount_header]
  simp (disch := decide) [guard, frameCount, frameBytes, up_down]

end Codec
