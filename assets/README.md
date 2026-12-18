# Asset library

All game art, audio, and authored content assets live under this directory. Keep source files here and use the existing Godot `.import` sidecars where Godot creates them.

- `art/backgrounds/` — playable locations, shared panoramas, sky and parallax layers.
- `art/cinematics/` — cutscene-only backgrounds, close-ups, animation layers and reference artwork, grouped by chapter (`arrival/`, `suzhou/`). Shared gameplay tiles, props, characters and UI stay in their existing asset folders.
- `art/characters/` — people and player sprites.
- `art/vehicles/` — aircraft and other vehicles.
- `art/props/` — objects used in scenes.
- `art/ui/` — icons and interface illustrations.
- `audio/music/` — music tracks.
- `audio/sfx/` — effects and voice clips.
- `data/` — shared authored content and chapter-specific data in `chapter_NN_name/`. Editor-only recipes live in `../tools/recipes/`.

Use descriptive lowercase names with underscores. Keep the original source art at full resolution and set nearest-neighbour filtering for pixel-art textures in Godot.

## Current assets

- `art/cinematics/arrival/chapter_one.png` — the active opening-flight skyline; `river_jet.png` supplies the aircraft. Superseded, unreferenced skyline and aircraft artwork was removed from the working tree (available in Git history).
- `art/cinematics/arrival/pudong_window_night.png` — airport-window view used for the pilot dialogue after landing.
- `art/cinematics/arrival/shanghai_maglev_night.png` — night Maglev cinematic plate, also sampled for the train vocabulary card.
- `art/characters/story/keeper_legacy.png` — small pixel sprite for the tea keeper, used by `scripts/journey/china_map_art.gd`.
- `art/cinematics/arrival/a320_shadow.png` — retained because the original curriculum guide references it.
- `art/ui/game_icon.png` — pixel-art application icon (Chinese gateway and open book).
- `data/curriculum_act1.json` — rough Act 1 curriculum and dialogue guide; keep it as source reference and verify textbook-derived content before extending it.
- `audio/music/` holds the scene music loops: `river_lights.wav` (flight), `music_night_gate_loop.wav`, `music_rain_loop.wav`, `music_maglev_loop.wav`, `music_riverside_loop.wav`, `music_arrival_loop.wav` and `canal_letters.ogg`. The superseded skyline loop is available in Git history; its name in the original curriculum guide is historical, not a runtime asset path.

## Pudong journey

- `art/characters/crowds/pudong_people.png` uses 128×192 frames. Rows 0–2 are selectable travellers facing front, left, back and right. Row 3 contains the officer, attendant and two passengers.
- `art/backgrounds/shanghai_city.png` holds the multi-cell streetscape and hotel. `tilesets/shanghai_city.tres` is retained for tile editing.
- `data/chapter_01_arrival/arrival_route.json` contains the arrival stops. Each card contains context, a word (empty for review) and a prompt (a word key for review). The water choice is a special interaction.

## Sound and navigation

- The main menu uses seven original menu-only loops in `audio/music/chapter_menu/`; the saved chapter controls the background and music. Onward chapters use their existing cinematic art and have no dedicated menu score. The flight keeps `audio/music/river_lights.wav` until landing or skip. Terminal and Maglev sequences retain their own music.
- `audio/sfx/` contains short synthesized cues for the cabin chime, water pour, ticket reader, passing train, advancing dialogue and correct recall. The Sound autoload saves the mute setting in `user://sound.cfg`.
- Continue resumes the current stop. Replay starts the flight again and preserves vocabulary history. Choosing a traveller starts a new route checkpoint.

## Terminal and travellers

- `scripts/characters/traveller.gd` constructs a 4×4 atlas for the selected traveller from the character sheet. Columns represent facing, rows represent stride. Presets and custom travellers share the same six layers. The word book stores the name and palette selections, so old preset saves still work.
- Airport stop coordinates in `data/chapter_01_arrival/arrival_route.json` are local to each 640 px section. Convert to world coordinates once in Journey. Keep the HUD in screen coordinates and account for camera offset on taps.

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

The menu displays the full 16:9 `art/backgrounds/shanghai_menu.png` behind the HSK Explore wordmark. The flight pans across `art/cinematics/arrival/chapter_one.png`. The gameplay camera keeps a 16:9 frame, with a 640×360 layout at 3× for Full HD. The platform sprite starts at x=56 and its doors align with world x=286, 425 and 560. The 640×360 Maglev interior uses separate scenery, forward-facing seats, moving windows and seated characters. The forward taxi view uses its own windscreen mask for rain. The three cases in `art/props/rollers.png` share 22×32 frames across the carousel, player, bag picker and word cards.

Pixelify Sans is distributed with its SIL Open Font License in `art/ui/fonts/`. The HSK Explore wordmark uses Pixelify Sans. Menu controls, clock and lesson cards share the default UI font at game resolution. Environmental signs use a subset of Noto Sans CJK SC Regular (Adobe, SIL OFL 1.1, see `art/ui/fonts/noto_ofl.txt`). The subset includes the GB 2312 Hanzi set, project text and pinyin. Check coverage when adding words.

### Pudong arrivals

The passport, terminal fixtures, rail panorama, character layers and cabin profile sprites are original raster art. The traveller sheets use four columns (front, left, back, right) and four stride rows. Each frame measures 64 × 96 pixels.

The Hanzi face in `art/ui/fonts/fusion` is the Simplified Chinese 12px [Fusion Pixel Font](https://github.com/TakWolf/fusion-pixel-font), release 2026.11.10. The SIL Open Font License and upstream notices accompany the font.

### Layered views and outfits

- The menu frames Lujiazui from the Bund. The panorama shader scrolls the transparent `shanghai_clouds.png` strip independently and adds fine stars and river highlights.
- Terminal windows draw the evening sky and runway, repeating `airport_skyline.png`, control towers, aircraft, floodlights and service carts, then window frames.
- `shirt_styles.png` holds four 256×384 overlay sheets stacked vertically. Keep each style aligned to the jacket in `tops.png`. Appearance index 4 selects the shirt. Older four-value appearances default to the jacket.

## Where to edit a lesson

Runtime content lives in [data/](data), with chapter-specific files in their chapter folders. Shared curriculum and cross-chapter route data stay at the data root. Keep stable IDs for saved stops. Add learner-facing text here so it can be reviewed without running the game.

| File | Owns |
| --- | --- |
| `curriculum_act1.json` | Original curriculum reference and base dictionary, read from each scene’s new words |
| `npc_dialogue.json` | Earlier NPC reference material. The active airport uses the encounters below |
| `chapter_01_arrival/pudong.json` | Flight basics, captain, chapter heading and first arrival dialogue |
| `chapter_01_arrival/arrival_route.json` | Ordered airport and transfer stops, gallery objectives, fare amounts and arrival cues |
| `neighbours.json` | Optional airport and street contacts, positions, prompts and replies |
| `vocabulary.json` | Additions and corrections to the base dictionary. Each value contains pinyin followed by meaning |
| `word_parts.json` | Compound word → two independently teachable words and a short note on their combined meaning |
| `language.json` | Grammar, sentence patterns and particles |
| `counters.json` | Bag counting, the boarding pass discount and Maglev ticket measure words |
| `services.json` | Phone apps and prices, the hotel call, train service, taxi conversation and contextual review prompts |
| `crossings.json` | Extra playable rooms inserted into the route, including arrivals and breakfast |
| `jiangnan.json` | Bedtime, dream, Shanghai day trip, high-speed rail and meeting Tao |

[WordBook](../scripts/journey/word_book.gd) merges the flight and arrival data by top-level key. Give each key one owner. The supplement overrides the base dictionary. For each new word add a tone-marked reading in [PinyinLine](../scripts/ui/pinyin_line.gd), an appropriate picture in [VocabFlashcard](../scripts/ui/vocab_flashcard.gd) and both voices in [PronunciationLibrary](../scripts/ui/pronunciation_library.gd). Compound definitions must have no cycles. A part with a different meaning in context needs an explicit note.

[Journey](../scripts/journey/game_session.gd) handles input, the original stops and lesson cards. [Jiangnan](../scripts/journey/chapter_route.gd) reads the two room files. A room has an area, objective, target and next ID. Set a spawn when changing rooms. The optional intro runs on arrival. Beats run at the target. Use `words` to introduce, `line` with authored tokens and both translations to demonstrate, `recall` or `order` to test. Keep new vocabulary to three or fewer including unseen parts. Use a second encounter when a lesson would exceed the budget.

Use a `blank` beat with the answer, sentence with full-width blanks, pinyin with underscores for the missing syllables and an English translation. Reserve direct recall in conversations for in-context responses. Room exits can queue one optional phone reminder for a due missed answer, using an already-practised sentence when available. The required route continues without opening the phone.

## New artwork and audio

- [River Hotel](art/props/river_hotel.png) supplies the lobby, 5F lounge, 17F corridor and room 1708. [HotelArt](../scripts/chapter_02_shanghai/hotel_art.gd) combines shared walls, lift, runner, doors and furniture with the room’s window view and interactive props.
- [Line 10](art/props/line_ten.png) uses 128 × 96 wall and carriage modules, with separate machines, gates and map. [Waterfront](art/props/waterfront.png) has three six-row groups for Yu Garden, the Bund and Pingjiang Road. Each has five rail segments and a paving layer. The matching TileSets live in [tilesets/](tilesets).

- [Airport atlas](art/props/airport_native.png) uses a 32 px grid. The top five fixture rows preserve older IDs. Rows 15–18 in grid coordinates contain automatic doors, balcony glass, decking, a welcome panel, lockers and wall panels. [TerminalTiles](../scripts/chapter_01_arrival/terminal_tiles.gd) also resolves larger fixture sheets for the in-game view.
- [Shanghai Metro](art/props/shanghai_metro.png) and [hotel and shops](art/props/hotel_and_shop.png) have matching resources in [tilesets/](tilesets). The window openings accept a separate backdrop. [JiangnanArt](../scripts/journey/regional_world_renderer.gd) composes the new rooms and draws the moving scenery.
- [Lin Tao](art/characters/story/lin_tao.png) has four directions, four walking phases and two rows of expressions in 128 × 192 frames. [His rides](art/characters/story/lin_tao_rides.png) use eight 224 × 224 frames per row. The [rental bike](art/vehicles/shared_cycle.png) is a separate sprite for the selected traveller.
- [Shop windows](art/props/shop_displays.png) contain two 45 × 65 panes per storefront. [Minibar](art/props/minibar.png) contains two 48 × 56 frames for the cabinet under the kettle.
- [Canal Letters](audio/music/canal_letters.ogg) is an original piano and violin cue for the dream, rendered with FluidSynth and TimGM6mb. The game includes the recording only. The reference MP3 is absent from the distribution.

### Checkpoints and object discovery

- [Interaction cues](../docs/INTERACTION_CUES.md) use the objective HUD heading and contextual action label. World fixtures and routes do not have floating marker textures.

- `data/checkpoints.json` maps a route source or `J-` stage ID to a boss. Each entry supplies the world position, traveller appearance, introduction and five sentence builders. Each round contains the English prompt, ordered word tiles, literal gloss and optional alternate orders. Use distinct tiles within each round and words introduced before the checkpoint. Three correct sentences unlock the exit. The `bosses` save section lasts for the current journey.
- `data/object_words.json` maps a rendered room ID to lists of `[word, world_x, pointer_y, approach_y]`. The closest eligible fixture within 42 pixels of its approach point gets an Inspect action in the HUD when no story or conversation prompt is active. Each word must appear in the curriculum’s HSK 1 list and have a flashcard and both pronunciation clips.
- Run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/checkpoints.gd` to check the vocabulary list, object discovery, baggage handoff, retries and saved unlocks.

## Suzhou tile libraries

Use the Godot TileSet resources in `assets/tilesets` with nearest filtering on a 32 px grid. Keep the PNGs in `assets/art/props` at their original paths. Multi-cell pieces retain their full size. The game draws the same atlas regions through the journey renderer. Collisions are handled by the level scripts.

| Library | Pieces |
| --- | --- |
| pingjiang_stone | The playable district’s two paving variants, four horizontal quay pieces and two vertical embankments. Run `python3 tools/draw_pingjiang_stone.py` to rebuild the PNG in `art/tilesets` and matching resource. |
| pingjiang | Stone paving, quay, stone crossing, willow, four shop and gate variants, fruit stall, planter, planks, lantern reflection and four river frames |
| suzhou_routes | Station locker bank, road, windows, canal embankment and east–west bridge |
| shuangta_noodles | Wooden floor, table with seats, counter, lattice wall, pantry, cooking range, utensils, rug, lantern, plant and four steam frames |

Use river frames 0–3 at 5 fps and steam frames 0–3 at 6 fps. Shop names are added by the game. The separate sampan, koi and suzhou_bowl props allow movement and serving without redrawing the scenery.

Run `python3 tools/draw_suzhou_tiles.py` with Pillow installed to rebuild the original atlases and resources. Add `--pieces /tmp/suzhou-pieces` to export the 35 PNG pieces separately.

The original pixel-art establishing shot in `art/cinematics/suzhou/pingjiang_entrance.png` is shown on arrival by taxi. The old town combines native atlas tiles with the [live 3D district](../docs/SUZHOU.md#pingjiang-25d-scenery).

## Modular workwear

Open the cashier in `chapter_02_shanghai/convenience_store.tscn` or the cook in `chapter_03_suzhou/day_suzhou_market.tscn`. Edit Uniform, Hat, Facing and appearance fields in the Inspector. For a new worker use a TextureRect with Expand Mode set to Ignore Size, attach `scripts/characters/worker_preview.gd`, and set the desired dimensions (38×57 for these shop workers). Preserve the parent actor's interaction and dialogue ID. Moving characters can pass `Workwear.sheet(role, look)` to WalkingPassenger, using the same seven appearance indices as Traveller.

Under `art/characters/`, the categories are body, eyes, eyebrows, hair, tops, bottoms, footwear, traditional, uniforms, headwear, crowds, story and npcs. The last three contain existing complete sprites. Workwear shares a 64×96 cell grid, columns down/left/up/right, four strides per role. Headwear uses one row per style. Regenerate the two PNGs explicitly with `godot --headless --script tools/build_workwear.gd`, reimport, and run `godot --headless --script tests/workwear.gd`. Set WORKWEAR_PREVIEW to an absolute PNG path for a contact sheet.

Preview rows (left / right), read from the top:

1. 7-Eleven / Lawson
2. FamilyMart / barista
3. Restaurant server / chef
4. Janitor / construction
5. Florist / courier
6. Gardener / housekeeping
7. Hotel porter / railway staff
8. Bakery / tea shop

The shop colours are stylised for readability. These layers cover standing and walking only.

### Courtesy expressions

The playable journey teaches 不客气 (reply to thanks), 请问 (polite lead-in to a question), 欢迎 (welcoming a guest), and 对不起 (apology). The first two have both bundled voice clips already. Generate the two new expressions' missing recordings with `python tools/generate_courtesy_speech.py` using the same Mandarin Kokoro voices; the script registers both clips for selected-scene export. Until generated, their flashcards retain written Hanzi and pinyin, and listening-only practice excludes them.
