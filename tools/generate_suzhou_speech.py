#!/usr/bin/env python3
"""Render Suzhou speech to 24kHz WAV using Kokoro Mandarin voices.
Install: python -m pip install kokoro==0.9.4 'misaki[zh]' soundfile
"""
import argparse
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def main():
    p = argparse.ArgumentParser()
    p.add_argument("--list", action="store_true")
    p.add_argument("--force", action="store_true")
    args = p.parse_args()
    manifest = json.loads((ROOT / "assets/data/chapter_03_suzhou/suzhou_voice_manifest.json").read_text(encoding="utf-8"))
    clips = manifest["clips"]
    assert len({c["id"] for c in clips}) == len(clips)
    for c in clips:
        assert (ROOT / c["path"]).resolve().parent == ROOT / "assets/audio/voice/suzhou"
        if args.list:
            print(c["id"], c["voice"], c["text"], c["path"])
    if args.list:
        return
    from kokoro import KPipeline
    import numpy as np
    import soundfile as sf
    pipeline = KPipeline(lang_code=manifest["lang_code"], repo_id=manifest["model"])
    for c in clips:
        out = ROOT / c["path"]
        if out.exists() and not args.force:
            continue
        parts = [np.asarray(a, dtype=np.float32).reshape(-1) for _, _, a in pipeline(c["text"], voice=c["voice"], speed=c["speed"]) if a is not None]
        if not parts:
            raise RuntimeError("No audio: " + c["id"])
        out.parent.mkdir(parents=True, exist_ok=True)
        tmp = out.with_suffix(".tmp.wav")
        sf.write(tmp, np.concatenate(parts), manifest["sample_rate"], subtype="PCM_16")
        tmp.replace(out)
        print(out.relative_to(ROOT))
if __name__ == "__main__":
    main()
