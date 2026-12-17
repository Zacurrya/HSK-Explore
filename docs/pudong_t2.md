# Pudong • Terminal 2 international arrivals

The player leaves the aircraft on the jet bridge immediately after the established
flight, window lessons and traveller setup. Walk right to the attendant and follow
the moving walkway to the water stop. The gallery detour and the direct route
both reach the arrivals guide. After talking, walk to **any** of the three M
landings and interact: escalator, lift or stairs. Each uses the same written-form
lesson and goes to its own matching entrance on 2F. Follow the arrows left to the
marshal and border. After immigration the retail hall leads to the baggage agent,
then the information desk, reclaim, customs, and the existing rail connection.

[Air China’s Shanghai guide](https://m.airchina.com.cn/c/invoke/bdgl/sha@pgzhcn)
(浦东机场 → 国际到达) describes the bridge, M international-arrivals level,
descent to 2F, checks, immigration, reclaim and customs in that order. The
[Shanghai municipal shopping guide](https://english.shanghai.gov.cn/en-Individuals-ShoppingandTaxRefund-Duty-freeshopping/20260918/0af1b3b24bf44438b7a8cbbb8dff6c23.html)
confirms arrival duty-free shopping at T2 before leaving customs. The side view,
shop mix, adjacent transport bank, one-way route, smaller distances, viewing
balcony and encounters are fictional game staging, not passenger directions.
Shops are displays with an optional clerk conversation, not a payment minigame.

## Editing

- Preserve S02 and S02-water as the opening save checkpoints. The welcome,
  passage, documents, inspection, balcony and claim stage IDs are unchanged.
- Use the chapter 1 scenes and **Environment/T2** subassemblies. The original
  airport TileSet IDs are untouched. The lightweight legacy floor remains as
  a substrate. Each new layer uses the separate pudong_t2.tres source 0.
  In a multi-cell layer the layer offset centres a piece over its top-left
  cell, rather than moving its painted footprint off the 32px grid.
- Move each landing via **day_welcome/Exits** and its paired marker in
  **day_documents/SpawnPoints**. The story bubble follows the person. The
  authored walking paths and collision groups set the crowd lanes and A* map.
- The atlas key in assets/art/tilesets/pudong_t2_index.json lists [x, y, w, h]
  in cells. The 1024 × 768 RGBA atlas has 32 columns by 24 rows, no margin or
  gutter, with 207 paintable tiles plus six reserved animation frames.
  N/E/S/W on tactile, inlay, barrier or conveyor names indicate connections;
  on stone or bridge they indicate the trimmed outer edges. Use inner corner
  overlays at re-entrant bends. Use the first escalator and traverse frames;
  the native TileSet plays the remaining frames. Use separate live labels.
- To redraw the original modular kit: python3 tools/draw_pudong_tiles.py
  (Pillow), then godot --headless --editor --import --quit. Run
  godot --headless --script tools/assemble_pudong.gd to generate missing
  subassemblies only. Append -- --replace to deliberately regenerate the four
  T2 visual parts after backing up any manual edits; the host scenes are never
  overwritten by that recipe.

## Tests

    PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_t2.gd
    PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/native_locations.gd
