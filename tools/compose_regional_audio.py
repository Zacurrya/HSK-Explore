"""Original HSK Explore exploration score and Foley. Python with NumPy/SciPy, ffmpeg.

Usage: python3 tools/compose_regional_audio.py EMPTY_OUTPUT_DIR
No samples, training data, copyrighted melodies or third-party audio inputs.
The stylised instruments suggest string, flute and reed timbres; they do not
claim to reproduce historical music or the acoustics of these cities.
"""
import argparse
import math
from pathlib import Path
import re
import subprocess
import wave

import numpy as np
from scipy import signal

RATE = 32000
RNG = np.random.default_rng(826115)

SCORE = {
    # Separate themes, meters, accompaniments and palette. One token = one
    # beat, '-' extends the preceding note; '.' leaves room for the scenery.
    "shanghai": (86, 4, "qin", "flute", "D3 D3 F3 C3 Bb2 Bb2 G2 C3 F3 F3 Bb2 C3 D3 G2 D3 D3",
        """D5 A4 C5 D5 | F5 - G5 F5 | C5 A4 G4 A4 | C5 - - .
        A4 C5 D5 F5 | G5 F5 D5 - | Bb4 A4 G4 D5 | C5 G4 A4 .
        F5 - A5 G5 | F5 C5 D5 F5 | D5 F5 D5 Bb4 | G4 C5 - .
        D5 F5 E5 C5 | Bb4 A4 G4 A4 | C5 A4 D5 - | A4 D5 - ."""),
    "suzhou": (73, 3, "zither", "bow", "G2 G2 C3 D3 G2 B2 C3 D3 E3 G2 C3 D3 G2 E3 D3 G2",
        """G4 B4 D5 | E5 - D5 | G5 E5 B4 | A4 - .
        B4 D5 G5 | F#5 E5 D5 | B4 G4 E4 | D4 - .
        E5 G5 B5 | A5 G5 D5 | E5 D5 B4 | A4 D5 -
        G4 A4 B4 | D5 E5 G5 | A5 F#5 D5 | B4 G4 -"""),
    "hangzhou": (68, 4, "flute", "zither", "A2 E3 A2 E3 D3 A2 B2 E3 A2 C3 D3 E3 F3 D3 E3 A2",
        """A4 - C5 E5 | G5 - - . | E5 D5 C5 A4 | B4 - - .
        D5 F5 E5 D5 | C5 A4 - . | A4 B4 D5 - | B4 - E5 .
        A5 - G5 - | E5 G5 E5 C5 | D5 A4 C5 D5 | B4 - - .
        C5 E5 F5 E5 | D5 - A4 . | B4 - G#4 . | A4 - - ."""),
    "huangshan": (60, 3, "flute", "qin", "E2 E2 G2 D3 E2 B2 G2 E2 G2 D3 E2 B2 E2 G2 D3 E2",
        """E5 - . | B4 D5 E5 | G5 - . | A5 G5 D5
        E5 - B4 | F#4 A4 B4 | D5 - . | E5 - -
        G5 A5 G5 | F#5 - D5 | E5 B4 D5 | F#5 - .
        E5 - G5 | B5 A5 G5 | D5 F#5 G5 | E5 - ."""),
    "jingdezhen": (91, 3, "pipa", "flute", "D3 G3 D3 A2 G3 D3 A2 D3 B2 G3 D3 A2 G3 A2 D3 D3",
        """A4 D5 F#5 | G5 B5 G5 | F#5 E5 D5 | A4 C#5 E5
        D5 B4 G4 | A4 D5 F#5 | E5 C#5 A4 | D5 - .
        B4 D5 B4 | G4 B4 D5 | F#5 A5 F#5 | E5 C#5 A4
        B4 D5 G5 | E5 C#5 B4 | A4 F#4 E4 | D4 - ."""),
    "wuhan": (84, 4, "bow", "zither", "C3 C3 F2 G2 C3 A2 D3 G2 E3 A2 F2 G2 C3 F2 G2 C3",
        """C5 G4 A4 C5 | D5 - E5 D5 | F5 E5 C5 A4 | G4 D5 - .
        C5 E5 G5 - | A5 G5 E5 C5 | D5 F5 D5 A4 | B4 G4 - .
        E5 G5 B5 - | A5 E5 D5 C5 | F5 E5 D5 C5 | D5 - G5 .
        E5 G5 E5 C5 | F5 - C5 . | D5 B4 A4 G4 | C5 - - ."""),
}


def hz(name):
    letter,acc,octave=re.fullmatch(r"([A-G])([#b]?)([1-7])",name).groups()
    base = "C D EF G A B".index(letter)
    midi = base+12*(int(octave)+1)+(acc=="#")-(acc=="b")
    return 440.0*2**((midi-69)/12.0)


def bp(y, a, b):
    return signal.sosfilt(signal.butter(2,[a,b],btype="bandpass",fs=RATE,output="sos"),y)


def player(name, note, length, gain, articulated=False):
    time = np.arange(int((length+0.54)*RATE))/RATE
    f=hz(note)
    fundamental=2*np.pi*f
    hiss=RNG.normal(0,1,len(time))
    if name in ("flute","bow"):
        bend = 1-.008*np.exp(-time*39)
        bend += (.0019 if name=="flute" else .004)*np.sin(2*np.pi*(4.8 if name=="flute" else 5.35)*time)*(1-np.exp(-time*7))
        phase=np.cumsum(fundamental*bend/RATE)
        if name=="flute":
            y=(np.sin(phase)+.22*np.sin(2*phase+.3)+.08*np.sin(3*phase+1.1)
               +.034*np.sin(5*phase)+.055*bp(hiss,1200,5200))
            y*=1+.034*np.sin(2*np.pi*3.1*time+1.3)
        else:
            y=0.0
            for harmonic in range(1,min(12,int(4800/f))):
                y+=np.sin(harmonic*phase+.18*harmonic)/(harmonic**1.2)
            y=.78*y+.047*bp(hiss,600,2600)
            y*=.95+.04*np.sin(2*np.pi*2.1*time)
        a=.046 if articulated else (.075 if name=="flute" else .15)
        release=np.exp(-np.maximum(time-length,0)*14)
        envelope=np.clip(time/a,0,1)**1.4*release
        return y*envelope*gain*.53
    # Dispersive modal string with a short, resonant soundboard impulse.
    # Individual harmonics decay at different rates instead of a sine beep.
    y=np.zeros_like(time)
    formant={"qin":(490,1050,.98), "pipa":(740,1330,.73), "zither":(590,1740,1.28)}[name]
    p1,p2,ring=formant
    fundamental *= 1+.0017*np.exp(-time*55)
    for k in range(1,min(13,int(7500/f))):
        position = 0.185 if name=="zither" else (0.267 if name=="qin" else 0.127)
        magnitude=(.48+.7*np.exp(-((k*f-p1)/550)**2)+.22*np.exp(-((k*f-p2)/570)**2))
        magnitude*=np.sin(np.pi*k*position)/(k**.96)
        damping=np.exp(-time*(2.1+.21*k*k)/ring)
        y+=np.sin(k*fundamental*time*(1+.00013*k*k)+.13*k)*magnitude*damping
        if name=="zither" and k<5:
            y+=.23*np.sin(k*fundamental*time*.997+np.pi/3)*magnitude*damping
    y+=.105*bp(hiss,650,3900)*np.exp(-time*63)
    y*=(1-np.exp(-time*270))*np.exp(-np.maximum(time-length-.1,0)*7.5)
    return y*gain


def add(dst, at, sample, pan=0.0):
    i=(np.arange(len(sample))+round(at*RATE))%len(dst)
    if sample.ndim==1:
        dst[i,0]+=sample*np.sqrt(.5*(1-pan))
        dst[i,1]+=sample*np.sqrt(.5*(1+pan))
    else:
        dst[i]+=sample


def secondary(note, semis):
    names=["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
    n=round(69+12*np.log2(hz(note)/440.))+semis
    return names[n%12]+str(n//12-1)


def notes(theme):
    return [word for word in re.sub(r"\s*\|\s*"," ",theme.strip()).split()]


def regional(zone, spec):
    tempo, meter, lead, ally, roots, score=spec
    dt=60./tempo
    roots=roots.split()
    melody=notes(score)
    assert len(melody)==len(roots)*meter,(zone,len(melody))
    count=round(len(melody)*dt*RATE)
    out=np.zeros((count,2),dtype=np.float64)
    for i,note in enumerate(melody):
        if note in (".","-"):
            continue
        duration=1
        while i+duration<len(melody) and melody[i+duration]=="-":
            duration+=1
        figure=(i//meter+i)%7
        at=dt*i+(0.012 if i%meter else 0.)
        accent=0.21 if i%meter==0 else .176
        if zone in ("hangzhou","huangshan") and figure in (2,5) and duration>=2:
            grace=secondary(note,-2 if zone=="hangzhou" else -3)
            add(out,at+.025,player(lead,grace,.095,accent*.53,True),-.12)
            at+=.10
        add(out,at,player(lead,note,dt*(duration-.18),accent),-.12)
        if zone in ("suzhou","wuhan") and duration>=2 and i>meter:
            add(out,at+dt*.45,player(ally,secondary(note,-12),dt*(duration-.61),.053,True),.42)
    for i,note in enumerate(roots):
        at=i*dt*meter
        bass="qin" if zone!="jingdezhen" else "zither"
        add(out,at+.025,player(bass,note,dt*meter*.77,.151),.22)
        fifth=secondary(note,7)
        octave=secondary(note,12)
        figures={
            "shanghai":[(1.0,fifth,.051),(2.25,octave,.059),(3.4,fifth,.040)],
            "suzhou":[(.65,fifth,.063),(1.45,octave,.076),(2.28,fifth,.049)],
            "hangzhou":[(1.0,octave,.067),(2.45,fifth,.058)],
            "huangshan":[(1.25,octave,.059)],
            "jingdezhen":[(.5,octave,.091),(1.25,fifth,.052),(1.75,octave,.080),(2.55,fifth,.061)],
            "wuhan":[(.65,octave,.082),(1.6,fifth,.063),(2.25,octave,.068),(3.21,fifth,.049)],
        }
        for beat, pitch, vol in figures[zone]:
            add(out,at+beat*dt,player("zither" if zone in ("suzhou","hangzhou","wuhan") else "pipa",pitch,dt*.63,vol,True),.38)
        if zone in ("shanghai","jingdezhen","wuhan") and i not in (0,7,15):
            add(out,at+dt*(meter-.5),wood(.17,zone=="jingdezhen")*.08,-.39)
        if i%4 in (1,3) and zone in ("huangshan","suzhou","hangzhou","wuhan"):
            add(out,at+dt*.26,player("bow",secondary(note,12),dt*(meter-.75),.036),-.42)
    # Early room reflections and a quiet, broad tail; cyclic convolution
    # means no artificial decay-to-silence or jarring seam at the loop point.
    size=int(RATE*.84)
    t=np.arange(size)/RATE
    room=RNG.normal(size=size)*np.exp(-t*6.0)*.003
    room[:int(.055*RATE)]=0
    dry=out.copy()
    for channel in [0,1]:
        for d,g in [(0.034,.13),(.058,.09),(.092,.07),(.148,.042)]:
            out[:,channel]+=np.roll(dry[:,1-channel],round((d+channel*.002)*RATE))*g
        rev=signal.fftconvolve(dry[:,channel],room)
        out[:,channel]+=rev[:len(out)]
        out[:len(rev)-len(out),channel]+=rev[len(out):]
    return out


def period_noise(n, low, high, tilt=0.5):
    z=np.fft.rfft(RNG.normal(size=n))
    f=np.fft.rfftfreq(n,1/RATE)
    filt=(1/(1+((f+1)/high)**6))*(1/(1+(low/(f+1))**5))
    out=np.fft.irfft(z*filt/(np.maximum(f,50)**tilt),n)
    return out/(np.sqrt(np.mean(out**2))+1e-8)


def wood(length,bright=False):
    t=np.arange(int(RATE*length))/RATE
    attack=(1-np.exp(-t*2600))
    poles=np.sin(2*np.pi*(830 if bright else 430)*t)*np.exp(-t*57)
    poles+=.44*np.sin(2*np.pi*1193*t)*np.exp(-t*84)+.22*np.sin(2*np.pi*1884*t)*np.exp(-t*125)
    return attack*(poles+.68*bp(RNG.normal(size=len(t)),300,3200)*np.exp(-t*170))


def foley(name):
    spec={
        # Distinct abstract ambiences, not recordings or located voiceovers.
        "waterfront": [(45,270,.33),(230,1600,.11)],
        "canal": [(59,320,.17),(550,3750,.10)],
        "lake": [(65,370,.18),(870,4200,.07)],
        "mountain": [(120,990,.17),(880,3850,.12)],
        "kiln": [(58,270,.23),(380,1240,.085)],
        "city": [(58,420,.29),(410,1750,.08)],
        "market": [(105,930,.23),(720,3000,.075)],
    }
    dur=19
    n=RATE*dur
    t=np.arange(n)/RATE
    result=np.zeros((n,2))
    for i,(low,hi,volume) in enumerate(spec[name]):
        wave=period_noise(n,low,hi)
        swell=.70+.20*np.sin(2*np.pi*(i+1)*t/dur+1.2)+.075*np.sin(2*np.pi*5*t/dur)
        x=wave*swell*volume
        result[:,i]+=.90*x
        result[:,1-i]+=.60*np.roll(x,int(.042*RATE))
    if name in ["waterfront","canal","lake"]:
        for i,at in enumerate([1.3,3.05,6.7,9.3,10.5,13.6,17.6]):
            length=.85 if name=="canal" else 1.27
            num=int(length*RATE)
            core=bp(RNG.normal(size=num),430,3200)*np.sin(np.pi*np.arange(num)/num)**2
            add(result,at,core*(.09 if name=="lake" else .17),.57 if i%3 else -.45)
    if name in ["lake","mountain","canal"]:
        for i,at in enumerate([2.15,2.55,8.2,12.8,13.02,16.4]):
            x=np.arange(int(.22*RATE))/RATE
            f=1480+(i%3)*240 if name!="mountain" else 1830+(i%4)*190
            chirp=signal.chirp(x,f,x[-1],f*.77+85,method="quadratic")
            chirp*=np.sin(np.pi*x/x[-1])**2*(.09 if name=="canal" else .106)
            add(result,at,chirp,.45 if i%2 else -.47)
    if name in ["market","kiln","city"]:
        for i,at in enumerate([1.5,4.4,6.3,10.0,12.2,14.1,16.2]):
            add(result,at,wood(.24,name=="kiln")*(.16 if name=="kiln" else .117),.44 if i%2 else -.49)
    return result


def effect(name):
    n=int(RATE*1.8)
    t=np.arange(n)/RATE
    x=np.zeros((n,2))
    if name=="ferry_board":
        # A dull hinge settling into a short deck ring.
        curve=np.exp(-np.abs(t-.21)*17)*np.clip(t*90,0,1)
        clack=bp(RNG.normal(size=n),220,2300)*curve*.16
        add(x,0,clack,-.30)
        add(x,.23,wood(.32)*.57,.15)
        add(x,.27,np.sin(2*np.pi*158*t)*np.exp(-t*7.6)*.18,.15)
    elif name=="moped_ready":
        # E-bike relay and soft electric rise, no petrol start-up.
        add(x,.022,wood(.18)*.40,-.23)
        f=100+260*(1-np.exp(-t*8))
        phase=np.cumsum(f*2*np.pi/RATE)
        spin=(np.sin(phase)+.33*np.sin(phase*2.0))*np.clip(t*18,0,1)*np.exp(-np.maximum(t-.24,0)*8)*.16
        add(x,.10,spin[:int(.95*RATE)],.15)
    elif name=="porcelain":
        for delay,scale in [(0,.43),(.137,.27)]:
            y=(np.sin(2*np.pi*1220*t)+.41*np.sin(2*np.pi*1963*t)+.11*np.sin(2*np.pi*3045*t))
            y*=np.clip(t*280,0,1)*np.exp(-t*22)*scale
            add(x,delay,y[:int(.7*RATE)],.25 if delay else -.25)
    elif name=="viewpoint":
        add(x,.014,player("zither","G4",.27,.34),-.30)
        add(x,.13,player("zither","D5",.4,.21),.36)
        add(x,.30,player("qin","A4",.32,.15),.12)
    return x


def export(path, data, rms, quality, loop=True):
    mono=np.sqrt(np.mean(data**2))
    data=data*(rms/max(mono,1e-8))
    # Preserve headroom for tutorial voice and avoid hard clipping.
    data=np.tanh(data*.9)/.9
    cap=max(abs(data.min()),abs(data.max()))
    ceiling = .86 if loop else .66
    if cap>ceiling:
        data*=ceiling/cap
    if loop:
        jump=np.max(np.abs(data[0]-data[-1]))
        print(path.stem,f"{len(data)/RATE:.1f}s peak {20*np.log10(cap):.1f}dBFS seam {jump:.4f}")
    stem=path.with_suffix(".wav")
    with wave.open(str(stem),"wb") as file:
        file.setparams((2,2,RATE,0,"NONE",""))
        file.writeframes((data*32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-n","-i",str(stem),"-c:a","libvorbis","-q:a",str(quality),str(path)],check=True)
    stem.unlink()


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("output",type=Path)
    folder=cli.parse_args().output
    if folder.exists() and any(folder.iterdir()):
        cli.error("output directory must be empty")
    for child in ["music","ambience","sfx"]:
        (folder/child).mkdir(parents=True,exist_ok=True)
    for name,spec in SCORE.items():
        export(folder/"music"/(name+".ogg"),regional(name,spec),.094,4)
    for name in ["waterfront","canal","lake","mountain","kiln","city","market"]:
        export(folder/"ambience"/(name+".ogg"),foley(name),.073,3)
    for name in ["ferry_board","moped_ready","porcelain","viewpoint"]:
        export(folder/"sfx"/(name+".ogg"),effect(name),.085,4,False)


if __name__=="__main__":
    main()
