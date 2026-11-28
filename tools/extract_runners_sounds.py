"""Rebuild the selected PCM one-shots from the recorded Sonic Runners sound bank.

Usage: python tools/extract_runners_sounds.py PATH_TO_SE_RUNNERS_ACB PATH_TO_VGMSTREAM
The bank and decoder stay local; sources.json records their provenance.
"""
import argparse
import array
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import wave


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bank", type=Path)
    parser.add_argument("decoder", type=Path)
    args = parser.parse_args()
    output = Path(__file__).resolve().parents[1] / "assets/audio/runners"
    manifest_path = output / "sources.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if hashlib.sha256(args.bank.read_bytes()).hexdigest() != manifest["bank_sha256"]:
        raise SystemExit("Sound bank does not match the recorded version; no clips written.")
    for clip in manifest["clips"]:
        path = output / clip["file"]
        subprocess.run([str(args.decoder.resolve()), "-i", "-s", str(clip["stream_index"]),
                        "-o", str(path), str(args.bank.resolve())], check=True, capture_output=True)
        # The original counting cue loops. Fade its one-shot edges to avoid a click.
        if clip["file"] == "score.wav":
            with wave.open(str(path), "rb") as wav:
                params = wav.getparams()
                assert params.nchannels == 1 and params.sampwidth == 2
                samples = array.array("h", wav.readframes(wav.getnframes()))
            if sys.byteorder != "little":
                samples.byteswap()
            fade = min(round(params.framerate * 0.004), len(samples) // 2)
            for i in range(fade):
                gain = i / (fade - 1)
                samples[i] = round(samples[i] * gain)
                samples[-1 - i] = round(samples[-1 - i] * gain)
            if sys.byteorder != "little":
                samples.byteswap()
            with wave.open(str(path), "wb") as wav:
                wav.setparams(params)
                wav.writeframes(samples.tobytes())
        clip["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
        print(path.name)
    manifest["processing"] = "Original PCM; score.wav has 4 ms fades at both edges. Runtime controls levels."
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
