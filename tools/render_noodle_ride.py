"""Render original Foley (+ optional stock Kokoro Mandarin). See docs/SUZHOU_NOODLE_ALLEY.md."""
from pathlib import Path
import argparse
import json
import subprocess
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
T = 24000
R = np.random.default_rng(167)
DATA = json.loads((ROOT/'assets/data/chapter_03_suzhou/noodle_alley.json').read_text(encoding="utf8"))


def ogg(f, signal, db):
    f.parent.mkdir(exist_ok=True, parents=True)
    signal *= (10**(db/20))/max(1e-8, np.max(abs(signal)))
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le',
                    '-ar',str(T),'-ac','1','-i','pipe:','-c:a','libvorbis','-q:a','5',str(f)],
                    check=True,input=signal.astype('<f4').tobytes())


def noise(t, lo, hi):
    from scipy.signal import butter, sosfilt
    return sosfilt(butter(2,[lo,hi],fs=T,btype='band',output='sos'),R.normal(size=len(t)))


def foley():
    # Cross-join each bed's extra second into the first one, including its events.
    for name,secs in [('spokes',4),('kitchen',13),('lane',15)]:
        t = np.arange(T*(secs+1))/T
        pcm = np.zeros_like(t)
        def strike(at, amp, decay, pitch=0, low=180, high=4200):
            i = int(T*at)
            a = t[:min(len(t)-i,int(T*decay*6))]
            sound = np.sin(2*np.pi*a*pitch) if pitch else noise(a,low,high)
            pcm[i:i+len(a)] += amp*sound*np.exp(-a/decay)*(1-np.exp(-a*1300))
        if name=='spokes':
            # Broad, soft rolling contact; individual slab seams and quiet freewheel pawls.
            pcm += .15*noise(t,110,670) + .018*noise(t,600,3350)
            for j in range(5*secs+5):
                at = j/5
                strike(at,.26,.027,0,100,550)
                strike(at+.046,.07,.012,0,650,2650)
                for k in range(3):
                    strike(at+.066*k+.01,R.uniform(.04,.12),.005,0,2700,6200)
        elif name=='kitchen':
            # Oil hiss, little bursts of spatter, a wok lift and pairs of porcelain bowls.
            pcm += (.022+.012*np.sin(t*1.45))*noise(t,700,5000)
            for a in R.uniform(0,secs+1,420):
                strike(a,R.uniform(.015,.07),R.uniform(.005,.02),0,1400,6000)
            for a in [1.5,1.74,5.8,6.4,8.95,9.45,9.61,12.8]:
                pitch=R.uniform(1030,1300)
                strike(a,.14,.023,0,320,6000)
                for ratio,gain in [(1,.09),(1.57,.05),(2.32,.03),(3.15,.025)]:
                    strike(a,gain,.1/ratio,pitch*ratio)
            for a in [2.35,2.98,4.1,7.33,11.0]:
                strike(a,.13,.21,0,195,900)
                strike(a,.09,.125,320)
        else:
            # Distant slippers on the embankment and indistinct, non-verbal crowd formants.
            pcm += .03*noise(t,100,720)
            for j in range(12):
                at = 2+j*.44+R.uniform(-.06,.06)
                gain=.32*np.sin((j+.2)/12*np.pi)
                strike(at,gain,.045,0,125,670)
                strike(at+.045,gain/5,.06,0,600,2300)
            for start,f in [(1,173),(3.6,132),(7.2,212),(9.4,120),(12,178)]:
                for j in range(R.integers(2,6)):
                    i = int(T*(start+j*.226))
                    a = t[:int(.21*T)]
                    f0=f*R.uniform(.85,1.16)
                    theta=2*np.pi*(f0*a+R.uniform(-98,100)*a*a)
                    for k in range(1,8):
                        pcm[i:i+len(a)] += .009*np.sin(theta*k)*np.sin(a*np.pi/.21)**1.5/(.9+abs(k-3))
        fade = np.arange(T)/T
        pcm[:T]=pcm[-T:]*(1-fade)+pcm[:T]*fade
        ogg(ROOT/'assets/audio/ambience/noodle_ride'/f'{name}.ogg',pcm[:-T],-3)


def lines(folder):
    import onnxruntime as ort
    from misaki.zh import ZHG2P
    tokens=json.loads((folder/'tokenizer.json').read_text())['model']['vocab']
    style=np.fromfile(folder/'zm_010.bin',dtype='<f4').reshape(-1,256)
    opt=ort.SessionOptions()
    opt.intra_op_num_threads=2
    opt.inter_op_num_threads=1
    session=ort.InferenceSession(str(folder/'model_quantized.onnx'),opt,providers=['CPUExecutionProvider'])
    g2p=ZHG2P(version="1.1")
    for row in DATA['cues'] + DATA['asides']:
        phonemes,_=g2p(row['voice'])
        ids=[tokens[ch] for ch in phonemes]
        signal=session.run(['waveform'],{
            'input_ids':np.array([[0,*ids,0]],dtype=np.int64),
            'style':style[len(ids)-1:len(ids)],
            'speed':np.array([1.06],dtype=np.float32),
        })[0].reshape(-1)
        on=np.flatnonzero(abs(signal)>.015)
        signal=signal[max(0,on[0]-850):on[-1]+2200].copy()
        assert len(signal)>T*.36 and np.isfinite(signal).all()
        print(row['voice'],phonemes,len(signal)/T)
        ogg(ROOT/'assets/audio/voice/suzhou/ride'/(row['id']+'.ogg'),signal,-2)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--model-dir',type=Path,help='Optional: also render whole utterances, offline')
    parser.add_argument('--voice-only',action='store_true')
    args=parser.parse_args()
    if args.voice_only and not args.model_dir: parser.error('--voice-only needs --model-dir')
    if not args.voice_only: foley()
    if args.model_dir: lines(args.model_dir)
