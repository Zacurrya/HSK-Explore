# Original exploration audio

Six distinct instrumental scores, seven ambient beds and four short Foley cues are generated from original note sequences, filtered noise and modal synthesis. They are game interpretations with plucked strings, airy flute and bowed-string colours, not recordings of traditional performances or real streets.

| Exploration area | score | background sound |
| --- | --- | --- |
| Shanghai | D-centred qin-like strings, soft flute answers | Huangpu wash, city or bazaar; quieter inside the ferry |
| Suzhou | a lilting three-beat zither motif, bowed answers | shallow canal wash, market wood clatter, garden birds |
| Hangzhou | unhurried flute over a sparse zither | lake ripples and occasional birds |
| Huangshan | open low fifths and high breathy fragments | soft bands of ridge wind and occasional calls |
| Jingdezhen | brighter plucked lead and offbeat response | light workshop resonance and ceramic handling |
| Wuhan | broad bowed theme and plucked pulse | distant civic streets, softer indoor plaza beds |

A ferry boarding latch, electric moped relay, pair of porcelain taps and quiet summit figure are tied to their actual route events. Returning from a saved checkpoint does not fire a new-arrival effect. Same-zone stops reuse the score without restarting it; nearby rooms can share an ambience or change its level. Regional changes use a short score crossfade and ambient fade-outs. Lessons continue to duck music by 9 dB and now duck the regional bed as well. The existing Master mute, lesson pronunciation, opening/menu, train and rain cues remain in place.

## Rebuild

Requires Python + NumPy/SciPy and FFmpeg with libvorbis enabled.

```sh
python3 tools/compose_regional_audio.py /path/to/new-audio
# Review, then copy the new .ogg files to the corresponding exploration/ directories.
godot --headless --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/regional_audio.gd
```

The score, ambience and effects total about 4.2 MB. Music and beds loop via the committed Godot import settings. Effects are single-play. The mix check decodes assets independently with FFmpeg before checking loop edges and peaks. The route test checks actual Ogg stream progress under Godot and confirms scene changes, crossfades, quiet indoors, lesson ducking and mute.
