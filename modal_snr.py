from subprocess import PIPE, run

import modal

from modal_infer import load_model
from modal_train import checkpoints, datasets, image

app = modal.App("univ-ttps-snr")


def opus_roundtrip(waveform, sample_rate):
    from torch import float32, frombuffer
    from torch.nn.functional import pad

    length = waveform.size(-1)
    padded = pad(waveform, (0, -length % (sample_rate // 50)))
    rate = str(sample_rate)
    ffmpeg = ["ffmpeg", "-v", "error"]
    encoded = run(
        ffmpeg
        + [
            "-f",
            "f32le",
            "-ar",
            rate,
            "-ac",
            "1",
            "-i",
            "pipe:0",
            "-c:a",
            "libopus",
            "-b:a",
            "9600",
            "-vbr",
            "off",
            "-f",
            "opus",
            "pipe:1",
        ],
        input=padded.numpy().tobytes(),
        stdout=PIPE,
        check=True,
    )
    decoded = run(
        ffmpeg
        + [
            "-i",
            "pipe:0",
            "-af",
            f"aresample={rate},asetpts=N/SR/TB",
            "-f",
            "f32le",
            "pipe:1",
        ],
        input=encoded.stdout,
        stdout=PIPE,
        check=True,
    )
    samples = frombuffer(bytearray(decoded.stdout), dtype=float32).reshape_as(padded)
    return samples[..., :length]


@app.function(
    image=image,
    gpu="L40S",
    volumes={"/checkpoints": checkpoints, "/datasets": datasets},
    timeout=24 * 60 * 60,
    include_source=False,
)
def evaluate():
    from torch import inference_mode

    from dataset import MAD

    datasets.reload()
    validation = MAD("/datasets/mad", split="test")
    model = load_model()

    with inference_mode():
        for waveform, sample_rate, _ in validation:
            output, _ = model(waveform.unsqueeze(0).cuda())
            opus = opus_roundtrip(waveform, sample_rate)
            signal = waveform.double()
            energy = signal.square().sum()
            model_snr = energy / (output[0].cpu() - signal).square().sum()
            opus_snr = energy / (opus - signal).square().sum()
            yield model_snr.item(), opus_snr.item()


@app.local_entrypoint()
def main():
    print("index,model_snr,opus_snr")
    for index, (model_snr, opus_snr) in enumerate(evaluate.remote_gen()):
        print(index, model_snr, opus_snr, sep=",", flush=True)
