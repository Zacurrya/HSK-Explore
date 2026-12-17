"""Offline, whole-utterance Kokoro export. No network access during rendering.

Requires numpy, onnxruntime, misaki[zh], ffmpeg. Point --model-dir at the
pinned ONNX model/tokenizer and stock .bin voice files documented in VOICES.md.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys

import mandarin_audio as audio

VOICES={"female":"zf_001","male":"zm_010"}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model-dir",type=Path,required=True)
    parser.add_argument("--max-items",type=int,default=0)
    args=parser.parse_args()
    import numpy as np
    import onnxruntime as ort
    from misaki.zh import ZHG2P
    assets=args.model_dir
    tokens=audio.read(assets/"tokenizer.json")["model"]["vocab"]
    files={v:np.fromfile(assets/(v+".bin"),dtype="<f4").reshape(-1,256) for v in VOICES.values()}
    options=ort.SessionOptions()
    options.intra_op_num_threads=2
    options.inter_op_num_threads=1
    session=ort.InferenceSession(str(assets/"model_quantized.onnx"),options,providers=["CPUExecutionProvider"])
    g2p=ZHG2P(version="1.1")
    report=audio.report()
    d=audio.validate()
    missing={scope:{} for scope in ("word","sentence")}
    missing["word"].update({text:text for text,status in report["word_statuses"].items() if status=="missing"})
    for row in report["routes"].values():
        for text in row["missing_sentences"]:
            missing["sentence"][audio.key(text)]=text
    plan=[]
    for scope,texts in missing.items():
        for text in texts.values():
            for voice in (VOICES if scope=="word" else ("female",)):
                plan.append((scope,text,voice))
    print(f"Rendering {len(plan)} full clips",flush=True)
    if args.max_items:plan=plan[:args.max_items]
    for scope,text,voice in plan:
        phonemes,_=g2p(text)
        unknown=set(phonemes)-set(tokens)
        if unknown:
            print(f"Skipped unknown phonemes {unknown!r}: {text!r}",file=sys.stderr,flush=True)
            continue
        ids=[tokens[ch] for ch in phonemes]
        if not ids or len(ids)>508:
            print(f"Skipped unsupported length: {text!r}",file=sys.stderr,flush=True)
            continue
        style=files[VOICES[voice]][len(ids)-1:len(ids)]
        signal=session.run(["waveform"],{
            "input_ids":np.array([[0,*ids,0]],dtype=np.int64),
            "style":style.astype(np.float32),
            "speed":np.array([.91],dtype=np.float32),
        })[0]
        if len(signal)<4800 or not np.all(np.isfinite(signal)) or float(np.max(np.abs(signal))) < .01:
            raise ValueError(f"Silent or invalid waveform for {text!r}")
        pcm=(np.clip(signal,-1,1)*32767).astype("<i2")
        digest=hashlib.sha256(audio.key(text).encode()).hexdigest()[:16]
        relative=f"assets/audio/voice/additional/{scope}_{digest}_{voice}.ogg"
        target=audio.ROOT/relative
        tmp=target.with_suffix(".tmp.ogg")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","s16le","-ar","24000","-ac","1",
                        "-i","pipe:","-c:a","libvorbis","-q:a","4",str(tmp)],input=pcm.tobytes(),check=True)
        tmp.replace(target)
        d["clips"].append(dict(scope=scope,text=text,voice=voice,source="kokoro_zh",model_voice=VOICES[voice],path=relative))
        audio.SOURCE.write_text(json.dumps(d,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
        print(f"{scope}/{voice}: {text} ({len(signal)/24000:.2f}s)",flush=True)
    audio.resources()

if __name__=="__main__":
    main()
