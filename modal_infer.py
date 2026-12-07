from pathlib import Path
from tempfile import TemporaryDirectory

import modal

from checkpoint import find_checkpoint
from modal_train import checkpoints, datasets, image

app = modal.App("univ-ttps-infer")


def load_model():
    from torch import load

    from codec import Codec

    checkpoints.reload()
    checkpoint = find_checkpoint(
        Path("/checkpoints/here-we-go-again"), None, files=("model.pt",)
    )
    model = Codec(channel_count=64).cuda().eval()
    model.load_state_dict(load(checkpoint, map_location="cpu", weights_only=True))
    return model


@app.function(
    image=image,
    gpu="L40S",
    volumes={"/checkpoints": checkpoints, "/datasets": datasets},
    include_source=False,
)
def reconstruct(index: int) -> tuple[bytes, bytes]:
    from torch import inference_mode
    from torchaudio import save

    from dataset import MAD

    datasets.reload()
    waveform, sample_rate, _ = MAD("/datasets/mad", split="test")[index]
    model = load_model()
    with inference_mode():
        output, _ = model(waveform.unsqueeze(0).cuda())

    with TemporaryDirectory() as directory:
        original = Path(directory) / "original.wav"
        reconstruction = Path(directory) / "reconstruction.wav"
        save(original, waveform, sample_rate)
        save(reconstruction, output[0].cpu(), sample_rate)
        return original.read_bytes(), reconstruction.read_bytes()


@app.local_entrypoint()
def main(index: int):
    original, reconstruction = reconstruct.remote(index)
    Path(f"mad-{index}-original.wav").write_bytes(original)
    Path(f"mad-{index}-reconstruction.wav").write_bytes(reconstruction)
