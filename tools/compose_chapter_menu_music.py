#!/usr/bin/env python3
"""Compose the seven HSK Explore chapter reel loops (NumPy and ffmpeg).

Only mathematical instruments and original scores. All note tails and delay
returns wrap on the musical bar so this is a real loop, not a fade-out MP3.
"""
from pathlib import Path
import argparse
import re
import subprocess

import numpy as np

RATE = 44100
OUTPUT = Path(__file__).resolve().parents[1] / "assets/audio/music/chapter_menu"
TAU = 2 * np.pi
TARGET = -24.0  # LUFS before the title screen's existing -13 dB gain.


class Score:
    def __init__(self, slug, bpm, beats, seed, space=.2):
        self.slug, self.beat, self.space = slug, 60 / bpm, space
        self.frames = round(beats * RATE * self.beat)
        self.rng = np.random.default_rng(seed)
        self.mix = np.zeros((self.frames, 2), dtype=np.float64)

    def line(self, voice, events, level, pan=0):
        for beat, key, length in events:
            self.note(voice, beat, key, length, level, pan)

    def blocks(self, voice, events, level, pan=0):
        for beat, keys, length in events:
            for i, key in enumerate(keys):
                self.note(voice, beat + i * .026, key, length, level, pan + ((i % 3) - 1) * .14)

    def note(self, voice, beat, key, length, level, pan):
        f = 440.0 * 2 ** ((key - 69) / 12)
        d = self.beat * length
        attack, release = {
            "felt": (.018, .55), "silk": (.35, 1.35), "xiao": (.15, .55),
            "yangqin": (.007, .45), "pipa": (.007, .39), "qin": (.022, .75),
            "harmonic": (.035, 1.1), "clay": (.011, .16), "bell": (.018, 1.9),
            "wood": (.009, .22), "warm": (.075, .75)
        }[voice]
        frames = round((d + release) * RATE)
        t = np.arange(frames) / RATE
        fade_in = np.sin(np.clip(t / attack, 0, 1) * np.pi / 2) ** 2
        fade_out = np.cos(np.clip((t - d) / release, 0, 1) * np.pi / 2) ** 2
        env = fade_in * fade_out
        phase = self.rng.uniform(0, TAU)
        p = TAU * f * t
        wave = lambda ratio, shift=0: np.sin(p * ratio + phase + shift)
        decay = lambda s: np.exp(-t / s)

        if voice == "felt":
            y = wave(1) * .80 + wave(2.002, 1) * .23 * decay(.2) + wave(3.01) * .11 * decay(.08)
            y *= decay(.7)
        elif voice == "silk":
            drift = .14 * np.sin(TAU * 4.4 * t) * (1 - decay(.6))
            y = (.53 * np.sin(p + drift + phase) + .24 * wave(1.004, 1.3)
                 + .14 * np.sin(2 * p + drift * 2 + phase) + .055 * wave(3))
            y *= .91 + .09 * np.sin(TAU * .56 * t + phase)
        elif voice == "xiao":
            # Breath is filtered and subtle; there is no white-noise hiss.
            n = self.rng.normal(0, 1, frames)
            smoothed = np.convolve(n, np.ones(20) / 20, "same")
            vib = .19 * np.sin(TAU * (4.3 + phase * .11) * t) * (1 - decay(.44))
            y = (.71 * np.sin(p + phase + vib) + .18 * np.sin(2 * p + phase + .55 + 2 * vib)
                 + .08 * np.sin(3 * p + phase + 3 * vib) + .065 * smoothed)
            y *= .94 + .05 * np.sin(TAU * 2.1 * t + phase)
        elif voice == "yangqin":
            y = (.43 * wave(1) + .37 * wave(1.006, 1.8) + .22 * wave(2.004, .4) * decay(.2)
                 + .13 * wave(3.006) * decay(.13) + .09 * wave(4.02, 1.2) * decay(.08))
            y *= decay(.47)
        elif voice == "pipa":
            bend = .65 * decay(.10)
            y = (.62 * np.sin(p + phase + bend) + .24 * wave(2, .3) * decay(.22)
                 + .19 * wave(3, phase - .4) * decay(.16) + .12 * wave(5) * decay(.066))
            y *= decay(.45)
        elif voice == "qin":
            bend = .46 * (1 - decay(.32))
            y = (.85 * np.sin(p + phase + bend) * decay(1.1)
                 + .23 * wave(2, .4) * decay(.45) + .11 * wave(3) * decay(.15))
        elif voice == "harmonic":
            y = (.74 * wave(2) + .17 * wave(3, .5) * decay(.19)
                 + .17 * wave(2.006, 2) + .06 * wave(5) * decay(.13)) * decay(.85)
        elif voice == "clay":
            y = (.68 * wave(1) * decay(.13) + .39 * wave(2.39, 1.3) * decay(.06)
                 + .19 * wave(4.62, .1) * decay(.033))
        elif voice == "bell":
            y = (.53 * wave(1) * decay(1.4) + .33 * wave(2.006, .4) * decay(.74)
                 + .19 * wave(3.065, 1.9) * decay(.42) + .08 * wave(5.33) * decay(.21))
        elif voice == "wood":
            y = (.62 * wave(1) * decay(.12) + .31 * wave(1.68, 1.1) * decay(.08)
                 + .19 * wave(2.77) * decay(.035))
        else:  # warmer low plucked support, without a synth-brass attack
            y = (.82 * wave(1) + .23 * wave(2, .9) * decay(.66) + .13 * wave(3) * decay(.38))
            y *= decay(1.15)
        amp = y * env * level * self.rng.uniform(.95, 1.05)
        left, right = np.cos((np.clip(pan, -.8, .8) + 1) * np.pi / 4), np.sin((np.clip(pan, -.8, .8) + 1) * np.pi / 4)
        idx = (round(beat * RATE * self.beat) + np.arange(frames)) % self.frames
        self.mix[idx, 0] += amp * left
        self.mix[idx, 1] += amp * right

    def process(self):
        dry = self.mix
        wet = np.zeros_like(dry)
        for delay, gain, high_cut, place in (
            (.037, .24, 3300, 1), (.068, .20, 2850, -1), (.094, .15, 2900, 1),
            (.127, .18, 2400, -1), (.221, .13, 2000, 1), (.277, .11, 1800, -1),
            (.404, .09, 1400, -1), (.535, .08, 1300, 1), (.701, .06, 1100, -1),
        ):
            pole = np.exp(-TAU * high_cut / RATE)
            spectrum = np.fft.rfft(dry[:, ::place], axis=0)
            omega = TAU * np.fft.rfftfreq(len(dry))
            response = ((1 - pole) / (1 - pole * np.exp(-1j * omega)))[:, None]
            reflected = np.fft.irfft(spectrum * response, len(dry), axis=0)
            wet += np.roll(reflected, round(delay * RATE), axis=0) * gain
        music = dry + wet * self.space
        music -= music.mean(axis=0)
        # Choose the calmest zero-ish crossing near the authored downbeat.
        # Ogg's decoder seek and tail now meet at a near-zero, smooth sample.
        idx = np.arange(-380, 381)
        local = music[idx % len(music)]
        change = np.roll(local, 1, axis=0) - local
        k = int(idx[np.argmin(np.max(abs(local) + abs(change) * 3.0, axis=1)[1:-1]) + 1])
        return np.roll(music, -k, axis=0)


def pudong():
    s = Score("pudong", 64, 20, 134, .34)
    s.blocks("silk", [(0, [50,57,64,66], 4.5), (5, [47,54,62,64], 4.5),
                      (10, [43,55,62,69], 4.6), (15, [45,57,64,71], 4.2)], .105, .13)
    s.line("felt", [(0,62,1.3),(1.5,69,.7),(2.5,71,.8),(4,66,.5),(5,59,1.3),
                    (6.5,66,.7),(7.5,69,.9),(9,64,.45),(10,55,1.5),(12,62,.8),
                    (13,66,.7),(14.25,69,.55),(15,57,1.4),(16.5,64,.76),(18,69,.85)], .31, -.26)
    s.line("xiao", [(3,74,1.5),(8,73,1.2),(11,71,1.3),(13.5,74,.85),(17,76,1.25),
                    (18.4,74,1.15)], .19, .22)
    return s


def shanghai():
    s = Score("shanghai", 103, 32, 237, .24)
    harmony = [(0,[45,52,60],7),(8,[41,48,57],7),(16,[48,55,64],7),(24,[43,50,62],6.7)]
    s.blocks("silk", harmony, .055, .05)
    s.line("warm", [(b + q, keys[0] + delta, length) for b,keys,_ in harmony
                    for q,delta,length in [(0,0,1.27),(2.75,7,.58),(4,0,1.3),(6.5,12,.36)]], .28, -.11)
    s.line("yangqin", [
        (.75,69,.42),(1.5,72,.35),(2,76,.61),(3.65,72,.37),(4.5,74,.36),(5.25,76,.53),
        (6.6,79,.43),(7.35,76,.43),(8.65,77,.55),(9.6,76,.35),(10.25,72,.53),
        (12,69,.64),(13.5,72,.5),(14.25,74,.62),(15.35,76,.3),
        (16.75,76,.45),(17.5,79,.39),(18,81,.61),(19.55,79,.48),(20.45,76,.35),
        (21.25,74,.49),(22.75,72,.53),(24.5,74,.46),(25.25,76,.6),
        (27,72,.53),(28.5,71,.48),(30,69,.85)], .34, .23)
    s.line("wood", [(b + q, 45 if q == 0 else 59, .23) for b in range(0, 32, 4)
                    for q in (0, 1.75, 2.5)], .10, -.33)
    return s


def suzhou():
    s = Score("suzhou", 76, 24, 451, .32)
    s.line("qin", [(0,43,2.1),(3,50,1.1),(6,47,2.1),(9,55,1.1),(12,48,2.1),
                   (15,55,1.1),(18,50,2.1),(21,57,1.1)], .25, .14)
    s.line("pipa", [(0,67,.66),(.66,69,.52),(1.33,71,1.05),(3.05,74,.8),
                    (4.05,71,.90),(5.35,69,.52),(6,67,.64),(7,64,.7),(8.5,62,1.2),
                    (10,64,.65),(11,67,.75),(12,71,.66),(12.66,74,.53),(13.33,76,1.25),
                    (15.05,74,.91),(16.25,71,1.0),(18.15,69,.74),(19.08,67,.65),
                    (20,64,.62),(21,62,.83),(22.15,67,1.0)], .40, -.26)
    s.line("xiao", [(3.85,79,1.18),(6.8,74,1.72),(11,76,.83),(15.4,79,1.35),
                    (18.5,74,1.27),(21.45,71,1.22)], .16, .34)
    return s


def hangzhou():
    s = Score("hangzhou", 56, 16, 763, .48)
    s.blocks("silk", [(0,[50,57,62,69],3.5),(4,[47,54,62,64],3.4),
                     (8,[43,55,59,66],3.5),(12,[45,57,64,74],3.4)], .12, -.19)
    s.line("xiao", [(.45,69,1.35),(2.0,71,.54),(2.72,74,1.05),
                    (4.5,76,1.75),(6.45,74,1.15),(8.55,71,.72),(9.42,66,.98),
                    (11.1,69,.76),(12.5,74,1.75),(14.55,69,.85)], .36, .13)
    s.line("harmonic", [(0,50,1.1),(3.5,57,.68),(5.8,54,.72),(8,55,1.01),
                        (10.7,59,.68),(12,57,.92),(15.25,62,.5)], .13, .4)
    return s


def huangshan():
    s = Score("huangshan", 52, 16, 909, .67)
    s.line("qin", [(0,40,2.8),(4.75,47,1.9),(8,43,1.8),(12,45,2.4)], .34, -.29)
    s.line("harmonic", [(.83,52,1.0),(2.35,59,1.05),(3.78,62,.78),(5.8,59,.95),
                       (7.1,57,.66),(8.75,55,.95),(10.18,62,1.17),(12.9,57,.8),
                       (14.4,52,.87)], .24, .13)
    s.blocks("silk", [(1,[52,59],2.6),(6,[47,57],1.1),(8.7,[43,55],2.4),(13,[45,52],2.0)], .07)
    s.line("xiao", [(3.5,71,1.1),(9.75,74,1.22),(14.9,71,.7)], .15, .36)
    return s


def jingdezhen():
    s = Score("jingdezhen", 102, 32, 1082, .22)
    chords = [(0,[41,48,57],7),(8,[38,45,53],7),(16,[46,53,62],7),(24,[48,55,64],7)]
    s.blocks("silk", chords, .060, -.06)
    s.line("warm", [(b+q, keys[0]+d,.65) for b,keys,_ in chords for q,d in
                    [(0,0),(1.5,7),(3,0),(4,12),(5.5,7),(7,12)]], .22, -.13)
    s.line("clay", [(i + q, key, .21) for i in range(0,32,4)
                    for q,key in [(0,59),(1.5,70),(3,64),(3.57,76)]], .19, -.37)
    s.line("pipa", [(0,65,.55),(1,69,.43),(1.75,72,.39),(3,74,.53),(4,72,.55),
                   (5.5,69,.66),(6.9,67,.54),(8,65,.53),(9.5,69,.59),(10.5,72,.53),
                   (11.35,77,.54),(12.5,76,.51),(14,74,.64),(15,72,.65),
                   (16,70,.60),(17.5,74,.52),(19,77,.70),(20.5,74,.62),(22,72,.6),
                   (23.5,70,.38),(24,67,.57),(25,72,.54),(25.75,76,.44),
                   (27,79,.64),(28,76,.56),(29.5,72,1.1),(31,67,.48)], .35, .26)
    return s


def wuhan():
    s = Score("wuhan", 82, 24, 1247, .41)
    s.blocks("silk", [(0,[38,45,53,64],5.15),(6,[46,53,57,62],5.4),
                     (12,[43,50,57,65],5.3),(18,[45,52,62,67],5.15)], .11, .04)
    s.line("bell", [(0,50,1.55),(1.5,62,1.1),(3,65,1.24),(4.75,69,.92),
                    (6,46,1.42),(7.5,62,1.15),(9,65,1.17),(10.45,72,1.0),
                    (12,43,1.35),(13.5,62,1.02),(15,67,1.31),(16.8,65,.82),
                    (18,45,1.38),(19.5,64,1.22),(21,67,1.13),(22.5,62,.58)], .36, -.24)
    s.line("warm", [(0,38,2.0),(6,46,2.0),(12,43,2.0),(18,45,2.0)], .20, .05)
    s.line("xiao", [(4.25,74,1.06),(9.75,77,1.36),(14.5,74,1.04),(20,76,.94),(21.5,74,.96)],
            .12, .34)
    return s


def ffmpeg(args, raw=None):
    return subprocess.run(["ffmpeg", "-hide_banner", *args], input=raw,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)


def measure(raw):
    f = ffmpeg(["-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "pipe:0",
                "-af", "ebur128=peak=true", "-f", "null", "-"], raw)
    report = f.stderr.decode().split("Summary:")[-1]
    return (float(re.search(r"I:\s+(-?[0-9.]+) LUFS", report)[1]),
            float(re.search(r"Peak:\s+(-?[0-9.]+) dBFS", report)[1]))


def read_ogg(path):
    decoded = ffmpeg(["-i", str(path), "-f", "f32le", "pipe:1"]).stdout
    return np.frombuffer(decoded, "<f4").reshape(-1, 2)


def save(s, out):
    wave = s.process().astype("<f4")
    lufs, peak = measure(wave.tobytes())
    gain = min(TARGET - lufs, -5.0 - peak)
    wave *= 10 ** (gain / 20)
    path = out / (s.slug + ".ogg")
    ffmpeg(["-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2",
            "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "5", "-metadata",
            "title=HSK Explore / " + s.slug.title(), str(path)], wave.tobytes())
    decoded = read_ogg(path)
    lufs, peak = measure(decoded.tobytes())
    seam_db = 20 * np.log10(max(1e-9, float(np.max(abs(decoded[0] - decoded[-1])))))
    print(f"{s.slug:10} {len(decoded)/RATE:6.2f}s  {len(decoded):6d}/{len(wave):6d} frames "
          f" {lufs:5.1f} LUFS  {peak:5.1f} dBTP  seam {seam_db:6.1f} dBFS")
    return decoded


def proof(loops, path):
    # Four seconds of each cue and the actual equal-power chapter handoff.
    frames = int(RATE * 4)
    cross = round(RATE * .62)
    t = (np.sin(np.arange(cross) / (cross - 1) * np.pi / 2) ** 2).reshape(-1, 1)
    excerpt = loops[0][:frames]
    for other in loops[1:]:
        mixed = excerpt[-cross:] * np.sqrt(1 - t) + other[:cross] * np.sqrt(t)
        excerpt = np.vstack((excerpt[:-cross], mixed, other[cross:frames]))
    ffmpeg(["-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2",
            "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "4", str(path)], excerpt.astype("<f4").tobytes())


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, default=OUTPUT)
    p.add_argument("--proof", type=Path)
    args = p.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    loops = [save(cue(), args.out) for cue in (pudong, shanghai, suzhou, hangzhou, huangshan, jingdezhen, wuhan)]
    if args.proof:
        proof(loops, args.proof)


if __name__ == "__main__":
    main()
