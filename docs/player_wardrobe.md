# Playable traveller art

Indigo, Coral and Sunflower use distinct garments: a field overshirt, an
anorak and a longer travel coat. The custom traveller keeps all seven existing
wardrobe selections and their saved indices. The old avatar indices (0–3) and
name/save format are unchanged. These are offline, original layered sprites,
drawn as crisp native pixel clusters, with small facial features, articulated
limbs and clear hairstyle silhouettes. There is no imported character or
runtime shape generator.

- **Rig:** 64×96 pixels per cel, south/west/north/east columns and four strip
  rows beginning with the settled idle pose. The walking foot reaches the same
  ground line throughout. The passport and cabin cutaway reuse the same rig
  and letterboxed head/torso crops. The one-row blink and mounted poses are
  additional variants; they do not move the player or change vehicle handling.
- **Assets:** `assets/art/characters/traveller/` only. The head banks crop
  their transparent bottom rows to reduce texture size. A hair colour changes
  only the hair bank, never the outline, eyebrows, clothing or skin underneath.
  Older NPCs and their uniform/hat offsets still use `traveller.gd` unchanged.
- **Editing:** Shape and palette source is `tools/build_player_avatar_atlases.py`;
  the checked-in PNGs are the actual Godot inputs. With Pillow installed:
  `python tools/build_player_avatar_atlases.py --write --proof /tmp/traveller.png`.
  Without `--write`, the art tool makes no atlas changes.

Run the wardrobe regression on a disposable save:

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/player_wardrobe.gd
```

It tests every option, all four avatars and direction/phase combinations, skin
and hair boundaries, old short save arrays, seat/idle overlays, keyboard and
joystick direction, and Journey save/reload.
