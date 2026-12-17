# Chongqing: from Liziba to Hongyadong

Open **Scene Preview → Chapter drafts → Chongqing · From Liziba to Hongyadong**, or open `scenes/dev/chongqing_route.tscn` with F6 in Godot. This is an optional playable draft, not a released chapter or a new HSK 1 finale. It uses the saved traveller and voice, but the list, practice and scene progress disappear when you leave. Select **Scene list**, then **Back** to return to the main menu.

Use arrow keys, WASD, the touch stick, or tap/click a reachable path. Press E or select the prompt to use a nearby marked exit. In a dialogue use its buttons or Enter. The train ride and final view can be skipped.

1. **Liziba:** Watch Line 2 pass through the building. Follow either stairs or lift to the concourse and boarding platform.
2. **Jiaochangkou and Shibati:** Meet the courier and optionally carry Auntie Zhou’s order. Use the marked pedestrian crossing and descend the stone lanes. The optional direction check teaches and reviews two phrases, with captions and retry.
3. **Yuzhong food lane and family shop:** Look for the red awning. Xiao He can walk part of the lane with you. Talk to Auntie Zhou with or without the list, practice an order, then help the two tables. Sit down by the stool between the tables to dip and lift a portion of tofu skin. Nothing is timed. You can leave and re-enter without losing draft progress.
4. **Jiefangbei:** Walk to the square from the food lane. Cross by the gardens, ask a local about the four clocks, or meet the family at the lower stalls. The upper-right exit leads to Cangbai Road.
5. **Hongyadong:** Visit the balcony or take the 11F–1F lift to the river road. Cross at ground level to the evening view. The story payoff responds to the dinner orders, but you can also visit before helping. Retrace the route, including a compressed Line 2 return from Jiaochangkou.

The family errand and shop are fictional. Travel is intentionally compressed. See the [Liziba](CHONGQING_LIZIBA_RAIL.md), [street](CHONGQING_VERTICAL_STREETS.md), and [food](CHONGQING_FOOD_VISIT.md) notes for geographic references and provenance. Districts are native editable scenes. `assets/data/chapter_09_chongqing/preview_route.json` maps their authored return points and exits. The campaign registry is unchanged.

## QA

```sh
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/chongqing_preview.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/scene_preview.gd
```

Set `OUT` to an empty directory and run the full-route script with a graphical Godot display to capture the build. `PHONE_VIEW=1` exercises the scaled landscape phone layout; wider screens keep slim borders instead of stretching the character. `CINEMATIC_REQUIRED=1` asserts that the painted reveal is present. No physical phone or hardware controller was tested. Separate Liziba and food QA covers local rooms and both station connectors; the connected route verifies every handoff, wrong-answer recovery and the seeded story save bytes.

## Overnight in Yuzhong (optional)

On either pass through the square, look for the **bed sign to the right of the clock**, separate from the exit for Hongyadong. Talk to Mei at the bell, take the key, then use the lift. You can still go back out with the key. In room 806, look through the window or turn in beside the green quilt. Return the key at the desk in the morning. The street door lets you walk to Bayi Road or spend the day on your own.

In the morning lane, the striped awning marks the bamboo steamers. A player who learned portion orders at dinner can listen to Xiao He’s order, reveal captions or retry. Otherwise the seller packs breakfast without a quiz. Bring the second bag to Xiao He by the fruit carts. The eastern end of the lane returns to the square at dusk; the way back to the inn also stays open. The walk is a second day in this preview, not an additional numbered chapter. Leaving the preview discards all visit state.

The hotel, view and characters are fictional. [Jiefangbei’s shops, hotels and clock](https://www.ichongqing.info/attraction/jiefangbei-pedestrian-street/) and [Bayi Food Street](https://www.ichongqing.info/2026/11/11/jiefangbei-bayi-delicious-food-street) inform the location and short pedestrian link; it is not a surveyed walking map. The moped stays parked off the square. Paperwork happens off camera: handing over the room card is a story beat, not advice on checking in.

The new rooms, like the [Jingdezhen guest room](JINGDEZHEN_MAPS.md#optional-guest-room), use the original 32 px wayside inn tiles and the shared furniture atlas. Edit the native scenes directly. The offline tools are only for deliberately regenerating original resources: `python3 tools/paint_inn_fixtures.py` redraws the tiles and props, then `python3 tools/build_inn_rooms.py --replace` rewrites only the three new Chongqing scenes and the potter’s room. Omitting `--replace` protects existing authored layouts.

Run `PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/chongqing_stay.gd` and repeat with `PHONE_VIEW=1`. These runs check returning to the square, reversing through reception, the key gate, night and morning, two breakfast paths, and the handoff to Hongyadong. Use a graphical display and set `OUT` to an existing empty directory for screenshots.
