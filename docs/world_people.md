# World cast art

NPCs now have their own original, nearest-filtered 64 × 96 layers. Do not use the player customisation sprites as a source for new NPCs. All four views and four stride rows use the native foot anchor and remain compatible with Sprite2D regions, movement and collision. The case study is the Pudong arrivals hall: smaller heads and narrower outlines make the guide recognisable next to the adult and child passengers, even at the 36 × 54 on-screen size.

- `people_body.png` holds five skin palettes with independently posed hands and feet. `people_hair.png` packs six colour columns × nine style rows; each panel contains a full four-direction, four-pose atlas. `people_tops.png` holds five civilian outfits, with different collars, side seams and trousers. Eyes, brows and blinks sit on their own layer; the back of the head has no facial features.
- World appearance indices remain skin / iris / hair style / hair colour / top / eyes / brows. Optional build and age fields are appended, not inserted: build is slim / medium / broad and age is adult / child / elder. Existing seven-element looks still work. Arms, feet, collision boxes, bubble anchors, NPC assignments and player saves are unchanged.
- All 16 workwear IDs keep their order and default hats. Workwear stands apart by cut and silhouette: warm bakery apron, Lawson stripes, FamilyMart panels, 7-Eleven bands and name tag, construction vest, steam-kitchen coat and porter's shoulder trim. The named story/cinematic assets (including Lin Tao, the flight profiles and traditional garden clothing) are not regenerated.
- `residents.png` stores 32 fixed identities in the same row slots consumed by native scenes. `pudong_people.png` keeps the old 128 × 192 source bounds and the officer, attendant and two passenger slots. These are compatibility atlases, not player presets.

## Explicit rebuild

Run from the Godot project root. The generator needs Python with Pillow. The two generators require fresh outputs and do not modify a level or user save.

```sh
python3 tools/draw_npc_cast.py /path/to/new-npc-layers
# Review and copy matching layer PNGs into body/, hair/, tops/, uniforms/ and headwear/.
godot --headless --import
mkdir /path/to/new-npc-atlases
godot --headless -s tools/bake_cast.gd -- /path/to/new-npc-atlases
# Review and copy the two atlas PNGs into assets/art/characters/crowds/.
godot --headless --import
godot --headless -s tests/world_people.gd
godot --headless -s tests/workwear.gd
```

Review at actual character height. Matched live Godot views: Pudong moving arrivals and guide; Bund promenade crowd and inland bookseller; 7-Eleven cashier. The first live preview had too many dark similar-looking profiles, so civilian side silhouettes, jacket trim, trousers and the hair shapes were revised. The final render keeps the NPC feet on the same walk lanes and the uniforms readable from the sides.
