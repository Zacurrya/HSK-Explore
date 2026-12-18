"""Create two short, independent Jingdezhen ambience loops. Requires numpy and ffmpeg."""
from pathlib import Path
import argparse
import subprocess
import wave

import numpy as np

RATE = 22050
ROOT = Path(__file__).resolve().parents[2]


def roof():
    # Already bundled and used in-game at Pudong (first added in commit 918be2e).
    with wave.open(str(ROOT / "assets/audio/sfx/window_rain.wav"), "rb") as source:
        assert source.getframerate() == RATE
        signal = np.frombuffer(source.readframes(source.getnframes()),dtype="<i2").astype(np.float64)/32768
    # A short splice prevents a click at the loop point. Mute airborne highs,
    # retaining the lower, distinct surface taps from the original window recording.
    n = round(RATE*.22)
    x = np.linspace(0,np.pi/2,n)
    signal = np.r_[signal[n:-n],signal[-n:]*np.cos(x)**2 + signal[:n]*np.sin(x)**2]
    freq = np.fft.rfftfreq(len(signal),1/RATE)
    low = 1.0/(1.0+(freq/1420)**2.4)
    signal=np.fft.irfft(np.fft.rfft(signal)*low,n=len(signal))
    return (signal*(.23/np.sqrt(np.mean(signal**2)))).reshape((-1,1))


def outdoors():
    rng=np.random.default_rng(420719)
    count=RATE*12
    bins=np.fft.rfftfreq(count,1/RATE)
    # Broad open-air wash, mixed with close, crisp drops on wet tarmac.
    # All noise and taps are originally synthesized; no stock recordings.
    weighting=(bins/(bins+355))**1.5/(1+(bins/4900)**1.5)
    weight_close=(bins/(bins+620))**1.9/(1+(bins/6000)**1.6)
    def noise(w):
        x=np.fft.irfft(np.fft.rfft(rng.standard_normal(count))*w,n=count)
        return x/np.sqrt(np.mean(x*x))
    center=noise(weighting)
    t=np.arange(count)/RATE
    sway=.88+.1*np.cos(t*2*np.pi/4.0)+.07*np.sin(t*2*np.pi/6.0+.42)
    out=np.column_stack([(.13*center+.058*noise(weighting))*sway for _ in range(2)])
    for _ in range(520):
        length=int(rng.integers(RATE//420,RATE//165))
        onset=int(rng.integers(0,count))
        thud=rng.standard_normal(length)*np.exp(-np.arange(length)/(length*.32))
        ramp=np.minimum(np.arange(length)/max(1,length*.07),1)
        depth=rng.uniform(.018,.092)
        pan=rng.uniform(.15,.85)
        idx=(onset+np.arange(length))%count
        out[idx,0]+=depth*(1-pan)*thud*ramp
        out[idx,1]+=depth*pan*thud*ramp
    detail=noise(weight_close)*.014
    out+=np.column_stack((detail,-detail*.8))
    return np.tanh(out*1.27)*.82


def encode(samples, path):
    audio=np.rint(np.clip(samples,-1,1)*32767).astype("<i2")
    subprocess.run(["ffmpeg","-v","error","-y","-f","s16le","-ar",str(RATE),"-ac",str(audio.shape[1]),"-i","-","-c:a","libvorbis","-q:a","4",str(path)],input=audio.tobytes(),check=True)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--out",type=Path,required=True)
    a=cli.parse_args()
    a.out.mkdir(parents=True,exist_ok=True)
    for name,samples in (("jingdezhen_rain_outside",outdoors()),("jingdezhen_rain_roof",roof())):
        path=a.out/(name+".ogg")
        if path.exists():cli.error(f"Refusing to replace {path}")
        encode(samples,path)
