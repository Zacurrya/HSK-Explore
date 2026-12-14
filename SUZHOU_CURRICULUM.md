# Suzhou: A bridge between friends

Draft chapter after Shanghai. Lin Tao invites the traveller to Suzhou and is waiting on a scenic stone canal bridge. The setting is a fictional compressed layout inspired by Pingjiang Road, not exact real-world navigation.

- **SZ01 An invitation**: Buy a ticket to Suzhou. New words: 苏州、去、买. Use 去 + destination; 买 + object; reuse 要.
- **SZ02 The right train**: Find your seat. New words: 火车、坐、在. 坐 + transport; 在 + place; reuse 吗 and 的.
- **SZ03 Finding the old town**: Ask for directions. New words: 请问、这里、那里. Polite opener 请问; contrast 这里 and 那里.
- **SZ04 Tea beside the water**: Choose a drink. New words: 茶、喝、面包. 喝 + drink; reuse 要 and 吗.
- **SZ05 The canal market**: Ask the price of a snack. New words: 多少、钱、块. 多少钱; number + 块; recall 买, 面包 and 三.
- **SZ06 Through the garden**: Explore and choose a favourite view. New words: 看、好看、喜欢. 看 + object; 好看; 喜欢 + noun or verb phrase.
- **SZ07 A friend across the canal**: Find the bridge from Lin Tao's photo. New words: 桥、朋友、再见. Ownership and location with a new landmark and person.
- **SZ08 Almost there**: Read Lin Tao's message. New words: 现在、明天、想. Time words; 想 + verb for wishes.
- **SZ09 A bridge between friends**: Meet Lin Tao and catch up in Mandarin. New words: none. No new targets; cumulative conversation; choices are ungraded.

## Finale
Lin Tao is the final conversation challenge, not a hostile opponent. Use a straight-on composition: static canal background, looping water, Lin Tao facing the camera, bridge railing foreground masking his lower body, dialogue UI. Use a normal orange story interaction, no forced teleport or lock on approach. Offer 6–8 short retrieval prompts sampled from the authored final pool; cover travel, market, drinks, scenery and tomorrow's plans. Prioritize weak words. Reveal support only when requested; all preferences are ungraded. Finish even after misses. Allow free exploration afterwards.

## Audio
The manifest includes dialogue and two voices for each target word. Lin Tao uses one consistent male voice. Generate with:
```sh
python -m pip install kokoro==0.9.4 'misaki[zh]' soundfile
python tools/generate_suzhou_speech.py --list
python tools/generate_suzhou_speech.py
```
Review all generated clips with a Mandarin speaker before shipping. Keep vocabulary pronunciation voice selection separate from character speech. Audio has not been rendered here.

## Integration
Use separate dialogue, vocabulary, grammar and recall cards. Add a controller for this data schema; it is not a drop-in replacement for pudong.json. Preserve the shared word book and teach missing prerequisite targets for older saves. No real fares or travel instructions are claimed. Actual Godot wiring, speech playback and asset integration remain pending.
