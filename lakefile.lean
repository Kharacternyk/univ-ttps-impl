import Lake
open Lake DSL

package codec where
  leanOptions := #[⟨`warningAsError, true⟩]

@[default_target]
lean_lib Codec where
  roots := #[`Encoder, `Decoder, `Roundtrip, `Compression]
