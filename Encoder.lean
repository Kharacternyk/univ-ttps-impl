import Std

namespace Codec

abbrev Audio := List Int16

def r₀ : Nat := 16_000

def W₀ : Nat := 16

/-- Output length for a convolution with stride s, kernel 2s and padding s. -/
def down (s n : Nat) : Nat := n / s + 1

/-- The residual blocks and projections preserve length. -/
def frameCount (n : Nat) : Nat := down 8 (down 5 (down 4 (down 2 n)))

/-- A frame packs 64 three-bit codes into 24 bytes. -/
def frameBytes : Nat := 64 * 3 / 8

/-- The proofs apply to any values produced by the learned quantizer. -/
abbrev PayloadEncoder := (A : Audio) → Vector UInt8 (frameCount A.length * frameBytes)

/-- Unsigned LEB128, least significant digit first.
    The high bit announces another byte. -/
def countHeader (n : Nat) : List UInt8 :=
  if n < 128 then [n.toUInt8]
  else (128 + n % 128).toUInt8 :: countHeader (n / 128)
termination_by n

def E₀ (payload : PayloadEncoder) (A : Audio) : List UInt8 :=
  countHeader A.length ++ (payload A).toList

/-- The bit length ‖E₀(A)‖ counts every byte sent to the decoder. -/
def encodedBits (payload : PayloadEncoder) (A : Audio) : Nat :=
  8 * (E₀ payload A).length

end Codec
