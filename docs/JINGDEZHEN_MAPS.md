# Jingdezhen: the bent pine

## A walk through Chapter 6

The ceramics district is a fictionalized interpretation of Taoxichuan, not a surveyed copy. [The Jingdezhen municipal description](https://jdz.gov.cn/zjcd/mljdz/tscd/t932897.shtml) describes a public square and ceramics studios in the former Yuzhou Porcelain Factory, with historic industrial buildings and kilns conserved. This informed the red-brick façades, capped chimney, broad courtyard, and smaller lanes. The workshop distinguishes throwing, drying, tool storage, and packing; the blue-and-white pieces and cobalt accent use [UNESCO's Jingdezhen porcelain industry reference](https://whc.unesco.org/en/list/1765/), not a claim about a particular surviving interior or operating factory.

- `assets/tilesets/jingdezhen_market.tres` imports `assets/art/tilesets/jingdezhen_market.png` at 32×32 px with zero margins or spacing; `jingdezhen_market.json` is the atlas key.
- The same tile kit provides separate tone families for the paved outdoor market and the workshop rooms. Floor variants are opaque; curbs, detail overlays, roofs and fixtures use real alpha. The two-tile chimney sits outside the walkable footprint.
- The five walkable stops share native TileMapLayers and separate editable props. The arrival road frames the sawtooth halls and stacks between wooded ridges. Its scenery and the kiln yard compress separate places into one story route; they are not directions or a claim that the historic kiln stands inside the modern arts district.
- From the market, the red lanterns and red runners lead forward; the indigo runners lead back. The four return doors have separate `SpawnPoints/FromNext` so a return does not put the traveller inside the next trigger. A moped arrival must not reverse to the disused station.
- A wheel and damp cups lead to the drying racks and brush bench. The pine on Wen’s cup reappears in the blue-and-white showroom mural and on the paving. At lunch, the cook serves **饺子粑**: [the city’s account of this rice-flour snack](https://www.jdz.gov.cn/zjcd/mljdz/ms/t932930.shtml) informed the translucent skins and the green and orange fillings. In the yard, the apprentice explains how [saggars protect the porcelain](https://www.vam.ac.uk/articles/ceramics-a-risky-business). Wen waits beside the framed photo at the orange checkpoint, not at a second, unmarked interaction.
- One optional blue conversation per room retrieves **看 / 水 / 茶 / 三 / 碗** respectively, only if known. A first visit without those words is conversation only. White bubbles are not compulsory steps. Keep the authored NPC artwork and the named contacts; the chapter checkpoint text is in `moped_journey.json`.
- `python3 tools/draw_jingdezhen_passage.py` redraws `assets/art/props/jingdezhen/porcelain_passage.png` and its rectangle index (Pillow). The atlas uses 32 px multiples, no padding. Preserve the named rectangles and their positions when editing: scene sprites use saved regions, not runtime lookups. Edit paths, props, collisions and depth origins in the scene, not in a runtime builder.
- Regenerate only the reusable art with `python3 tools/author_jingdezhen_market.py` (Pillow). The optional `--apply-layout` is a one-time migration for original greyboxes: it refuses to replace scenes with the new native layout. Edit those scenes directly in Godot.
- Run `godot --headless --script tests/jingdezhen_market_layout.gd` to validate the actual atlas and the connected original walking network.

## Kiln courtyard

The final Jingdezhen courtyard is an invented, compressed heritage exhibit. Its larger front chamber, pinched waist, lower rear chamber, wedge-brick firemouth and dark recess are informed by [UNESCO's photograph of the Imperial Kiln Factory gourd-shaped kiln remains](https://whc.unesco.org/en/documents/225876), [the Palace Museum excavation summary](https://www.dpm.org.cn/journal/247142.html) and [the culture ministry's description of Ming kiln chambers and wedge-shaped bricks](https://en.chinaculture.org/library/2008-01/15/content_46844.htm). It's not an operating kiln or a surveyed reconstruction. A sheltered timber work area, refractory saggar stacks, a sorting bench, cobalt-banded porcelain, and split wood give the existing lesson stops distinct contexts. The blue-and-white display is original artwork, not a copied historic vessel.

The existing 32 px Jingdezhen kit carries the courtyard brick, reclaimed stone paths, drainage and display kerbs. The kiln, kiln-house and other props share one transparent orthographic live 3D view. The view is rendered once per room load for stable scrolling. A one-texel silhouette shader samples only alpha edges, preserving the orthographic projection and authored materials. All model roots match the existing named collision footprint anchors; the original switchbacks, NPCs, speaker IDs, entry, exit and checkpoint remain authoritative.

- Art sources: `tools/draw_jingdezhen_kiln_materials.py` (original brick texture and distant ridge), `tools/build_jingdezhen_kiln.gd` and `tools/recipes/jingdezhen_kiln_courtyard.json` (editable model meshes and positions). Use `-- --replace` with the builder only when intentionally replacing authored resources.
- `tools/refine_jingdezhen_kiln_courtyard.py` is a one-time migration for the original ColorRect draft. Open the saved location and its NativeKilnExhibits part directly in the editor for ordinary edits.
- `godot --headless --script tests/jingdezhen_kiln.gd` verifies the live courtyard and eight NPC, goal and exit access points.

## Route checks

Use fresh profiles only. The journey test checks the current maps from the Huangshan road into Wuhan, legacy save arrivals, click paths, reverse doors, the five conversations, repeat credit and the final checkpoint. The joystick run uses simulated touch at 844×390, not a physical phone.

```sh
for mode in tap keys stick; do
  PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" JINGDEZHEN_CONTROL="$mode" godot --headless --script tests/jingdezhen_journey.gd
done
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" JINGDEZHEN_UNSEEN=1 godot --headless --script tests/jingdezhen_journey.gd
```

For visual comparison, use the same avatar and feet positions at 640×360 and 844×390: road (729,272), market (477,410), studio (488,197), showroom (477,147), lunch (258,188) and courtyard (874,132). Check the wall mural, steam, bench edges, NPC feet and photo at actual play scale. The two new showroom and lunch entries in Scene Preview do not change the campaign save.

## Optional guest room

After the Huangshan ride, the yellow double doors beneath a bed pictogram in the ceramics district lead to a room for the night. The workshop route still runs directly across the market. Leave by the rug to change your mind, or sleep by the blue quilt and take the pine sketch to Wen in the morning. Night and morning are separate resumable stops in the **same** room. You cannot repeat the night after checking out. Scene Preview also has a direct entry under Jingdezhen, independent of the campaign.

[The district’s former factories and modern hotels](https://davidchipperfield.com/projects/cultural-district-jingdezhen) inspired the fictional guest room, sawtooth roofs and chimney view. The blue-and-white shelf, ink drawing and tea ring tie the room to the story. For the shared art sources, see [the Chongqing overnight notes](CHONGQING_PREVIEW.md#overnight-in-yuzhong-optional).

Run `PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/potters_room.gd` with and without `PHONE_VIEW=1` for click paths and simulated joystick. Use a graphical display with `OUT` set to an existing directory for captures.

## A playable showroom table

The three blue-and-white vases at the north-east bench are voluntary instruments made by the fictional workshop, not artifacts to handle. Ring them with the regular action and replay the last four notes from the right end. See [optional-play audit and test coverage](OPTIONAL_PLAY_AUDIT.md). No lesson, mastery award, story flag or saved sequence is attached to the table.
