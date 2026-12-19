---
name: tileset-design
description: Design, generate, validate, normalize and import genuinely modular pixel-art tilesets for Godot, including floors, terrain transitions, walls, roofs, water, corridors, plants and repeatable architecture. Use whenever asked to create a tileset, tile atlas, terrain library or a tile-based level's art.
---

# Tileset design

## 1. Inspect the game first

Read AGENTS.md, DESIGN_RULES.md, docs/models.md, assets/README.md, the native target scene, the existing TileSet resources and their actual raster textures. Inspect rendered examples at native scale. Do not assume a grid because a reference image looks square. HSK Explore uses a 32 × 32 world grid, nearest-neighbour filtering, a 640 × 360 native viewport and adults roughly 36–40 px wide by 54–60 px tall. Preserve the established 3/4 top-down perspective, outlines, palette, detail density and lighting. Other projects may specify different dimensions; use their verified grid.

## 2. Tiles are not a props collection

Before producing art, list the tiles needed to construct the actual map, from its floor plan and gameplay routes. Prioritize walkable surfaces and connected construction pieces. For each surface or architecture family, identify interiors, repeatable middles, all usable sides, end caps, inner and outer corners, joins, intersections and transitions. Include variants only after structural coverage is complete. A beautiful collection of complete buildings, furniture, gates and trees is a prop sheet, not a sufficient tileset.

For outdoor classical Chinese gardens, require stone and brick paving, gravel, dirt, grass, wood decking, stairs, path-to-grass transitions, open water, four shoreline edges, inner/outer shoreline corners, pond-to-bridge transitions, white plaster wall runs and returns, roof caps and corners, corridor roof segments, posts, walkable covered floor, railing starts/middles/ends, gates/openings, hedge edges and modular vegetation. Use separate props for unique large rockeries, pavilions, halls, sculpture, signage and large trees; align multi-cell footprints to the grid and keep each prop intact. Do not bake shadows, background panoramas, NPCs, a completed level or other nonrepeatable scenery into floor tiles.

## 3. Specify the raster contract before generation

- Choose explicit columns × rows. Output dimensions must equal columns × cell size and rows × cell size. A 16 × 12 atlas at 32 px must be exactly 512 × 384 px.
- Uniform 32 × 32 cells, zero margin and zero spacing for this project. Start the first cell at pixel (0,0). No drawn grid lines, rulers, labels, borders, frames, gutters, or decorative padding.
- Terrain fills the whole cell, with repeatable edges. Background/empty spaces around walls and props use actual RGBA alpha, never drawn checkerboard, white backdrop, or opaque coloured fill.
- Keep perspective, scale and palette consistent across all cells. Match adjoining edges in the same family; don't use arbitrary 90-degree rotation of perspective-sensitive art. Use flat, even lighting for terrain; avoid tile-specific gradients and obvious repeating highlights.
- A multi-cell asset occupies an explicit integer rectangle of cells. Do not cut unique artwork arbitrarily into pieces or resize whole sprites independently to incompatible proportions.
- For image generation, ask for a regular modular tile grid, not a beautiful sprite collage. Separate terrain, architecture and standalone props into separate sheets when that improves usability. Generation is a draft, not evidence of compliance.

## 4. Validate the actual PNG, not the prompt

Inspect actual pixel dimensions, alpha channel and occupied cells. Check for drawn separator lines and painted transparency; a checkerboard displayed by an editor is not evidence of alpha. Verify cell boundaries visually and numerically. If the generated source has irregular rows, margins, or painted lines, measure real boundaries, crop away separators, reconstruct a uniform atlas with nearest-neighbour sampling, and preserve the original source. Remove painted backgrounds conservatively, retaining legitimate pale plaster, stone and flowers; inspect on both light and dark backgrounds. Do not use blanket white-to-alpha. If cleanup damages the art or pieces cannot be extracted reliably, regenerate rather than declaring success.

Use a repeat test: paint at least a 5 × 5 area of each main ground/water tile, connect all necessary path/pond edge and corner pieces, construct a corridor with a turn and open entrance, and place plants/props on terrain. Check seams at native resolution and zoomed nearest-neighbour scale. Check ground is opaque, cutouts are transparent, roof/column joins align, and the player can walk through openings rather than through walls. Require all necessary directions; if a generated sheet lacks some, create missing pieces deliberately or clearly flag them. A sheet having the right dimensions is not enough to call it seamless.

## 5. Integrate into Godot

Keep raw reference PNGs separate from clean import-ready rasters. Put clean gameplay PNGs in assets/art/tilesets/ (or the established folder), TileSet .tres in assets/tilesets/. Set texture_region_size and tile_size to the verified cell size, margins/spacing to zero, nearest filtering on world rendering, and define occupied atlas cells only. Register multi-cell extents only when appropriate. Provide an atlas key with row/column coordinates and intended use; don't assign unverified terrain peering bits or collision polygons automatically. For this project, preserve the authored collision rectangles used by LocationHost and add/adjust blockers alongside world geometry, not just in art. If modifying a live resource, preserve existing source IDs, coordinates, resource UID and scene references; add a new source or migrate all referencing layers explicitly. Never replace an atlas under a different coordinate system silently.

Place tiles directly in saved native TileMapLayers using Godot’s 2D editor. Layouts belong to the .tscn, not an editor-side generator or a JSON recipe. Keep terrain, water, structures, roofs, vegetation and props in separate layers as appropriate. Set draw order/occlusion so a player can actually pass under a covered corridor, behind posts and through gates. No runtime static layout generation. Do not overwrite manual scene edits.

## 6. Shipping checklist

- [ ] Existing project grid/style and real scene requirements inspected.
- [ ] Walkable floor and terrain coverage precede standalone props.
- [ ] Actual PNG dimensions, true alpha, zero margins/gutters and occupied cells verified.
- [ ] All required joins/corners/edge directions and repeated surfaces visually checked.
- [ ] Multi-cell props intact and layer ordering/collision tested at player scale.
- [ ] Saved .tres atlas sources and references resolve; existing source IDs remain compatible.
- [ ] Editor-import preview, assembled test patch and gameplay navigation checked.
- [ ] Original source, clean atlas, resource, atlas index and reproducible texture normalization steps retained as appropriate.
- [ ] Clearly report any untested Godot import, visible seams, missing transitions or unfinished scene migration. Do not claim a collage or irregular generated sheet is game-ready.
