"""Render exact draft lesson utterances offline; no released audit/word ledger edits."""
import argparse
import json
from pathlib import Path
import subprocess
import numpy as np
import onnxruntime as ort
from misaki.zh import ZHG2P

PHRASES={"down":"往下走。", "up":"往上走。", "one":"一份豆皮，谢谢。", "two":"两份豆皮，谢谢。"}
STOCK={"female":"zf_001","male":"zm_010"}
OUTPUT=Path(__file__).resolve().parents[1]/"assets/audio/voice/chongqing"

def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("model",type=Path)
    model=cli.parse_args().model
    OUTPUT.mkdir(exist_ok=True,parents=True)
    vocab=json.loads((model/"tokenizer.json").read_text())["model"]["vocab"]
    options=ort.SessionOptions()
    options.enable_cpu_mem_arena=False
    options.enable_mem_pattern=False
    options.intra_op_num_threads=2
    options.inter_op_num_threads=1
    session=ort.InferenceSession(str(model/"model_quantized.onnx"),options,providers=["CPUExecutionProvider"])
    phonemize=ZHG2P(version="1.1")
    for voice, stock in STOCK.items():
        styles=np.fromfile(model/(stock+".bin"),dtype="<f4").reshape(-1,256)
        for key, phrase in PHRASES.items():
            phones,_=phonemize(phrase)
            ids=[vocab[c] for c in phones]
            (signal,)=session.run(["waveform"],{
                "input_ids":np.array([[0,*ids,0]],dtype=np.int64),
                "style":styles[len(ids)-1:len(ids)],
                "speed":np.array([.91],dtype=np.float32)})
            assert len(signal)>12000 and np.all(np.isfinite(signal)) and np.max(np.abs(signal))>.01
            pcm=(np.clip(signal,-1,1)*28000).astype("<i2")
            subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","s16le","-ar","24000","-ac","1",
                "-i","pipe:","-c:a","libvorbis","-q:a","4",str(OUTPUT/f"{key}_{voice}.ogg")],input=pcm.tobytes(),check=True)
            print(key,voice,round(len(signal)/24000,2),flush=True)
if __name__=="__main__":
    main()
