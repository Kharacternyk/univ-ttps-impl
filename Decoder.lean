import Encoder

namespace Codec

/-- A transposed convolution on m frames has minimum length s(m − 1).
    Its output padding must lie between 0 and s − 1. -/
def up (s m target : Nat) : Option Nat :=
  let base := s * (m - 1)
  let padding := target - base
  if 0 < m ∧ base ≤ target ∧ padding < s then some (base + padding) else none

/-- Read the sample count and return the frame payload following the header. -/
def readCount : List UInt8 → Option (Nat × List UInt8)
  | [] => none
  | b :: rest => do
    if b.toNat < 128 then return (b.toNat, rest)
    let (high, frames) ← readCount rest
    return (128 * high + (b.toNat - 128), frames)

/-- Output sample count of D₀, using only the transmitted bytes. -/
def D₀ (data : List UInt8) : Option Nat := do
  let (n, frames) ← readCount data
  guard (frames.length % frameBytes = 0)
  let m := frames.length / frameBytes
  let n₁ := down 2 n
  let n₂ := down 4 n₁
  let n₃ := down 5 n₂
  let m₃ ← up 8 m n₃
  let m₂ ← up 5 m₃ n₂
  let m₁ ← up 4 m₂ n₁
  up 2 m₁ n

end Codec
