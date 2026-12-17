# Mandarin speech coverage

For the required Chapters 4–9 resident curriculum, **163/300** target words and **15/115** distinct whole model lines now have exact offline clips. Of those, **11 words and 1 whole line** have explicitly native provenance. Most of the remainder are legacy voices or generated speech. The [recording queue](mandarin_recording_queue.json) lists every unvoiced target with the first speaking role, location, tone-marked pinyin and gloss. Generate it with `python3 tools/road_audio_queue.py --write` and check it with `--check`. Do not replace a whole line with a chain of words.

## Historical pre-resident catalogue snapshot

This earlier audit counted the pre-resident WordBook and identified complete authored Mandarin utterances in the chapter and shared lesson data, including the luggage and checkout updates. Routes overlap. A route with no modeled Mandarin lines is reported as 0/0, not as a fully voiced route: ambient English dialogue, signs, future-only curriculum entries, and player-generated text are outside this inventory. The table counts source matches, not individual replay buttons or native speakers.

| Route | Vocab with audio | Full lines with audio | Existing character | New synthesized full line |
| --- | ---: | ---: | ---: | ---: |
| Arrival | 96/96 | 40/40 | 0 | 31 |
| Shanghai | 109/109 | 111/111 | 0 | 100 |
| Suzhou | 71/71 | 40/40 | 18 | 19 |
| Hangzhou | 2/2 | 0/0 | 0 | 0 |
| Huangshan | 2/2 | 0/0 | 0 | 0 |
| Jingdezhen | 2/2 | 0/0 | 0 | 0 |
| Wuhan | 64/64 | 13/13 | 0 | 13 |

All words in that earlier catalogue: 232/232 (2 new native, 49 new synthetic). Route sets overlap.

The addition contains **172 exact whole-utterance Ogg recordings** and **98 vocabulary recordings** synthesized using the licensed stock model, totaling about 3.1 MB. This is not a native voice corpus. The two native Beijing Mandarin repairs (认识 and 找) are separate unmodified recordings with per-clip credits. See [source and reuse details](VOICES.md).

Verification: the Godot runtime test resolves every covered WordBook entry, checks current airport lines and their source labels, and activates replay in an actual dialogue and in sentence feedback. Whole utterances were rendered once each, never concatenated from vocabulary.
