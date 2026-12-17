# Chapter reel music

Seven original instrumental loops belong only to the title-screen gallery. The cue
changes with the displayed shot, not the save file. Cutscenes, world cues, voice
settings and the existing Sound switch are separate. Draft chapters get no track.
The gallery opens on the saved chapter if present; departing for Continue or New
Game drops all title voices together during the existing 0.32-second handoff.

| Chapter / image | Score color | Seconds |
|---|---|---:|
| Pudong / window on arrival | Long warm strings, soft felt attacks, a high breath tone | 18.75 |
| Shanghai / Huangpu after dark | Syncopated struck strings, low pluck and restrained wood taps | 18.64 |
| Suzhou / Pingjiang Road | Lilting pipa-like phrase with a breathy answer and lower strings | 18.95 |
| Hangzhou / West Lake | Long flute melody above slow changing string notes | 17.14 |
| Huangshan / cloud sea | Decaying guqin-like open notes and harmonics; quiet airy distance | 18.46 |
| Jingdezhen / kiln | Low warm pluck and pitched clay-like taps around a brighter melody | 18.82 |
| Wuhan / dusk on Snake Hill | A spacious low bell pattern answered in the upper register | 17.56 |

The colors are creative synth approximations, not samples or reconstructions of
regional performances. Jiangnan flute-and-string balance refers loosely to
[Shanghai's Jiangnan Sizhu description](https://english.shanghai.gov.cn/en-CultureHeritage/20240723/40afe6eae26642b88b82a0bba55c756f.html);
quiet open harmonics to [UNESCO's guqin entry](https://ich.unesco.org/en/RL/guqin-and-its-music-00061);
and Wuhan's bell palette to the [Hubei Provincial Museum exhibition](https://www.huangpi.gov.cn/English/Living/TouristAttractions/202111/t20211117_1836077.shtml).
The Jingdezhen percussion evokes pottery and does not mimic a claimed local instrument tradition.

## Reproduce and verify

Run `python3 tools/compose_chapter_menu_music.py --proof /tmp/hsk-title-audio-proof.ogg`
with NumPy and ffmpeg to render the bundled 44.1 kHz stereo Ogg files and a short
comparison excerpt. Editor-import each track with loop enabled and offset zero.
The arranger writes note tails and stereo reflections across the wrap so the
phrase need not stop at the file boundary. Each decode returned the exact written
sample count. Integrated levels were −24.0 to −23.9 LUFS at source (the menu
retains the old −13 dB gain), peaks ≤ −11.4 dBTP, and the single-sample decoder
boundary was at or below −58.9 dBFS. Seven tracks total about 1 MB.

Rapid chapter changes blend from the currently audible gains. After the 0.62
second equal-power fade, old decoders stop. Nothing is preloaded until a chapter
is shown. Run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chapter_menu_music.gd`
to exercise the actual chapter reel buttons, loop, mute, save-derived track and
flight handoff. The separate `tests/chapter_reel.gd` covers the menu's usual
controls and save preservation.
