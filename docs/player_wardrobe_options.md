# Travel wardrobe on the original playable traveller

The custom traveller’s **Wardrobe** page adds four original tops (Utility, Track
top, Knit and Rain shell), two glasses frames (Round and Square), and two
independent bag shapes (Sling and Daypack). The page has Front, Side and Back
full-body views using the same composite as gameplay. **Face & hair** returns
to the existing seven-field customisation page. The three preset choices and
their art remain as before.

These layers follow the original 64×96 rig. The tops preserve each of the four
animated sleeve boundaries; the bag follows the pose without including a
background or redrawing the player. Glasses have transparent lenses, render
above open or blinking eyes, and sit beneath foreground hair. Only the player
uses these options. NPC uniforms and the original clothing atlases are not
modified.

The five existing shirt choice indices remain at 0–4. The seven previous
save values keep their positions; eyewear and bag are appended as optional
indices 7 and 8, with **None** as the default when loaded from older saves.

- Art regeneration: `python3 tools/build_original_traveller_wardrobe.py --write`
  (Pillow).
- Regression: `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/original_player_wardrobe.gd`.
- Visual review: actual Godot passport selection, native wardrobe page and
  Journey walking on desktop and a landscape phone viewport. Check the front
  straps, side lenses, back carry body and the turn/reload with long tied hair.
