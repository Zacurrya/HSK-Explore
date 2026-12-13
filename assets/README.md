# Asset library

All game art, audio, and authored content assets live under this directory. Keep source files here and use the existing Godot `.import` sidecars where Godot creates them.

- `art/backgrounds/` — locations, panoramas, sky and parallax layers.
- `art/characters/` — people and player sprites.
- `art/vehicles/` — aircraft and other vehicles.
- `art/props/` — objects used in scenes.
- `art/ui/` — icons and interface illustrations.
- `audio/music/` — music tracks.
- `audio/sfx/` — effects and voice clips.
- `data/` — authored content data that is not scene or script code.

Use descriptive lowercase names with underscores. Keep the original source art at full resolution and set nearest-neighbour filtering for pixel-art textures in Godot.

## Current assets

- `art/backgrounds/shanghai_skyline_pixel_art.png` — the new wide Shanghai skyline used in the opening flight.
- `art/backgrounds/pudong_window_night.png` — airport-window view used for the pilot dialogue after landing.
- `art/backgrounds/shanghai_maglev_night.png` — attached night Maglev scene, reserved for the airport-to-city arrival sequence.
- `art/characters/traveller_legacy.png` and `art/characters/keeper_legacy.png` — small pixel sprites used in the Shanghai exploration scene.
- `art/vehicles/passenger_jet_pixel.png` — the new plane sprite in the opening flight.
- `art/vehicles/passenger_jet_pixel_transparent.png` — transparent cutout used in the opening flight.
- `art/vehicles/a320_side.png` and `art/vehicles/a320_shadow.png` — earlier aircraft assets retained for reference.
- `art/ui/game_icon.png` — pixel-art application icon.
- `data/curriculum_act1.json` — rough Act 1 curriculum and dialogue guide; keep it as source reference and verify textbook-derived content before extending it.
- `audio/music/music_skyline_loop.wav`, `music_arrival_loop.wav`, `music_maglev_loop.wav` — scene music loops.

## Pudong journey

- `art/characters/pudong_people.png` uses 128×192 frames. Rows 0–2 are selectable travellers facing front, left, back and right. Row 3 contains the officer, attendant and two passengers.
- `art/backgrounds/shanghai_city.png` and `tilesets/shanghai_city.tres` contain the multi-cell streetscape and hotel.
- `data/pudong.json` is an original condensed route based on the Act 1 reference. Each card contains context, a new word (empty for review) and a prompt (a word key for review). The water choice is a special interaction. S09 uses the metro instead of the reference taxi.

## Sound and navigation

- The menu uses the original 24-second instrumental loop `audio/music/river_lights.wav`. The flight uses `audio/music/music_skyline_loop.wav` until landing or skip. Terminal and Maglev sequences retain their own music.
- `audio/sfx/` contains short synthesized cues for the cabin chime, water pour, ticket reader, passing train, advancing dialogue and correct recall. The Sound autoload saves the mute setting in `user://sound.cfg`.
- Continue resumes the current stop. Replay starts the flight again and preserves vocabulary history. Choosing a traveller starts a new route checkpoint.

## Terminal and travellers

- `scripts/player/traveller.gd` constructs a 4×4 atlas for the selected traveller from the character sheet. Columns represent facing, rows represent stride. Presets and custom travellers share the same six layers. The word book stores the name and palette selections, so old preset saves still work.
- Airport stop coordinates in `data/pudong.json` are local to each 640 px section. Convert to world coordinates once in Journey. Keep the HUD in screen coordinates and account for camera offset on taps.

## Mandarin pronunciation and rainy arrival

- [AISHELL-3](https://www.openslr.org/93/) is an Apache-2.0 corpus of 218 native Mandarin speakers and includes both men and women. Its transcripts are full utterances. An isolated-word workflow would need exact transcript matching or reviewed segment boundaries.
- The bundled isolated vocabulary pronunciations are synthesized offline from [Kokoro-82M v1.0](https://huggingface.co/hexgrad/Kokoro-82M), Apache-2.0, using the Mandarin voices `zf_xiaoxiao` and `zm_yunxi`. The [ONNX conversion](https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX) runs during asset production only. Files in `audio/voice/vocab/` use hyphen-separated hexadecimal Hanzi code points followed by the voice label.
- The original quiet cue in `audio/music/music_rain_loop.wav` accompanies the journey from Longyang Road to the hotel entrance. The taxi window and hotel use separate static backgrounds and a shared animated rain layer. `art/props/rainy_street_tiles.png` packs six 32 px road, paving and grass tiles.

- Use the phone to open vocabulary practice, return to the main menu, or choose the pronunciation voice. The choice is saved in `user://pronunciation.cfg`. The captain’s announcement is text-only. The hotel checkpoint resumes in the guest room after the player settles in.


## Airport atlas and practice

- `art/props/airport_native.png` and `art/props/airport_carousel.png` contain the native-size airport tiles and fixtures. Draw floors at 32 px, repeat window and walkway modules, and place counters and seats at their authored size. Character sprites remain the scale reference.
- The arrival data lists orange story objectives, optional blue vocabulary encounters and white traveller tips. Stop data also defines the missing-word, sentence-order and translation-match cards.

The night opening pans over the Bund before cutting to the gate at Pudong. The walk to the Maglev uses a simplified connector between T1 and T2 and a separate upper-level station platform, modelled on the published boarding location. [Pudong Airport transport and boarding information](https://www.travelchinaguide.com/cityguides/shanghai/pudong-airport.htm)


The nighttime flight uses a 3840×1600 panorama, a fixed vertical framing and a centred aircraft. Canvas Items scaling keeps source detail available at 1920×1080. The gate view uses a 1920×1080 raster plate. The original `music_night_gate_loop.wav` plays at the gate and in the terminal, with an additional 9 dB reduction when terminal lesson cards are open.

Compose both presets and custom travellers from custom_body.png (five skin tints), trousers.png, shoes.png, tops.png, eye_shapes.png, eyebrows.png and custom_hair.png in that order. Keep these sheets aligned and avoid baking whole outfits into the body. Each direction and walking phase is drawn in the same 64×96 frame. Hair styles are stacked vertically in blocks of 16 frames. The at-gate wardrobe preview can rotate through all four directions.

## Shanghai transit scenes

The menu displays the full 16:9 `art/backgrounds/shanghai_menu.png` behind the HSK Explore wordmark. The flight pans across `art/backgrounds/chapter_one.png`. The gameplay camera keeps a 16:9 frame, with a 640×360 layout at 3× for Full HD. The platform sprite starts at x=56 and its doors align with world x=286, 425 and 560. The 640×360 Maglev interior uses separate scenery, forward-facing seats, moving windows and seated characters. The forward taxi view uses its own windscreen mask for rain. The three cases in `art/props/rollers.png` share 22×32 frames across the carousel, player, bag picker and word cards.

Pixelify Sans is distributed with its SIL Open Font License in `art/ui/fonts/`. The HSK Explore wordmark uses Pixelify Sans. Menu controls, clock and lesson cards share the default UI font at game resolution. Environmental signs use a subset of Noto Sans CJK SC Regular (Adobe, SIL OFL 1.1, see `art/ui/fonts/noto_ofl.txt`). The subset includes the GB 2312 Hanzi set, project text and pinyin. Check coverage when adding words.

### Pudong arrivals

The passport, terminal fixtures, rail panorama, character layers and cabin profile sprites are original raster art. The traveller sheets use four columns (front, left, back, right) and four stride rows. Each frame measures 64 × 96 pixels.

The Hanzi face in `art/ui/fonts/fusion` is the Simplified Chinese 12px [Fusion Pixel Font](https://github.com/TakWolf/fusion-pixel-font), release 2026.11.10. The SIL Open Font License and upstream notices accompany the font.

### Layered views and outfits

- The menu frames Lujiazui from the Bund. The panorama shader scrolls the transparent `shanghai_clouds.png` strip independently and adds fine stars and river highlights.
- Terminal windows draw the evening sky and runway, repeating `airport_skyline.png`, control towers, aircraft, floodlights and service carts, then window frames.
- `shirt_styles.png` holds four 256×384 overlay sheets stacked vertically. Keep each style aligned to the jacket in `tops.png`. Appearance index 4 selects the shirt. Older four-value appearances default to the jacket.
