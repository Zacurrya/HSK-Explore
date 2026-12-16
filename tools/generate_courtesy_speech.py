#!/usr/bin/env python3
"""Generate the two new courtesy expressions with the game's existing Kokoro voices.

Install: python -m pip install kokoro==0.9.4 'misaki[zh]' soundfile
Run: python tools/generate_courtesy_speech.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORDS = ("欢迎", "对不起")
VOICES = {"female": "zf_xiaoxiao", "male": "zm_yunxi"}

def main():
    import numpy as np
    import soundfile as sf
    from kokoro import KPipeline

    pipeline = KPipeline(lang_code="z", repo_id="hexgrad/Kokoro-82M")
    library = ROOT / "scripts/ui/pronunciation_library.gd"
    text = library.read_text(encoding="utf-8")
    for word in WORDS:
        key = "-".join(f"{ord(ch):x}" for ch in word)
        resources = []
        for gender, voice in VOICES.items():
            relative = f"assets/audio/voice/vocab/{key}_{gender}.wav"
            output = ROOT / relative
            if not output.exists():
                pieces = [np.asarray(audio, dtype=np.float32).reshape(-1)
                          for _, _, audio in pipeline(word, voice=voice, speed=1.0)
                          if audio is not None]
                if not pieces:
                    raise RuntimeError(f"No pronunciation generated for {word} ({voice})")
                temp = output.with_suffix(".tmp.wav")
                sf.write(temp, np.concatenate(pieces), 24000, subtype="PCM_16")
                temp.replace(output)
            print(relative)
            resources.append(f'preload("res://{relative}")')
        # Register explicit dependencies only after both files exist, so selected
        # scene exports include both pronunciation choices.
        if f'\t"{key}":' not in text:
            entry = f'\n\t"{key}": [{", ".join(resources)}],'
            text = text.replace("const CLIPS := {", "const CLIPS := {" + entry, 1)
    library.write_text(text, encoding="utf-8")

if __name__ == "__main__":
    main()
