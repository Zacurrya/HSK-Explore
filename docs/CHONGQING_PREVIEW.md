# Chongqing: from Liziba to Hongyadong

Open **Scene Preview → Chapter drafts → Chongqing · From Liziba to Hongyadong**, or open `scenes/dev/chongqing_route.tscn` with F6 in Godot. This is an optional playable draft, not a released chapter or a new HSK 1 finale. It uses the saved traveller and voice, but the list, practice and scene progress disappear when you leave. Select **Scene list**, then **Back** to return to the main menu.

Use arrow keys, WASD, the touch stick, or tap/click a reachable path. Press E or select the prompt to use a nearby marked exit. In a dialogue use its buttons or Enter. The train ride and final view can be skipped.

1. **Liziba:** Watch Line 2 pass through the building. Follow either stairs or lift to the concourse and boarding platform.
2. **Jiaochangkou and Shibati:** Use the marked pedestrian crossing and descend the stone lanes. The optional direction check teaches and reviews two phrases, with captions and retry.
3. **Yuzhong food lane and family shop:** Look for the red awning. Xiao He can walk part of the lane with you. Deliver the list to Auntie Zhou, practice an order, then help the two tables. You can leave and re-enter without losing draft progress.
4. **Hongyadong:** Follow the Jiefangbei sign to the upper street. Visit the balcony or take the signed descent to the river road. Cross at ground level to the evening view. The story payoff responds to the dinner orders, but you can also visit before helping. Retrace the route, including a compressed Line 2 return from Jiaochangkou.

The family errand and shop are fictional. Travel is intentionally compressed. See the [Liziba](CHONGQING_LIZIBA_RAIL.md), [street](CHONGQING_VERTICAL_STREETS.md), and [food](CHONGQING_FOOD_VISIT.md) notes for geographic references and provenance. Districts are native editable scenes. `assets/data/chapter_09_chongqing/preview_route.json` maps their authored return points and exits. The campaign registry is unchanged.

## QA

```sh
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/chongqing_preview.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/scene_preview.gd
```

Set `OUT` to an empty directory and run the full-route script with a graphical Godot display to capture the build. `PHONE_VIEW=1` exercises the scaled landscape phone layout; wider screens keep slim borders instead of stretching the character. `CINEMATIC_REQUIRED=1` asserts that the painted reveal is present. No physical phone or hardware controller was tested. Separate Liziba and food QA covers local rooms and both station connectors; the connected route verifies every handoff, wrong-answer recovery and the seeded story save bytes.
