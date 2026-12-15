# Main menu: editor-time generation

The playable `scenes/ui/main_menu.tscn` is a saved, editable Control scene. Open it in the Local 2D editor and save any manual adjustments normally. Runtime logic remains in `scripts/ui/main_menu.gd`.

To generate a fresh copy, open `tools/generate_main_menu.gd` in Godot's script editor, then select File > Run (Ctrl+Shift+X). The script writes `scenes/ui/main_menu_generated.tscn`, assigns ownership to every generated node and saves a PackedScene. It refuses to overwrite an existing copy. Review the generated copy before manually replacing the playable scene. No generation occurs on game launch or scene open.

The default editor view shows the saved-game button layout; the hidden FreshNewGameButton is used for a new player. The shared Actions group moves up 16 pixels for a fresh save. NewGameOverlay is hidden by default; toggle its visibility temporarily to edit the confirmation dialog, then hide it again. The game sets it to hidden on startup. Shanghai's animated shader and the clock retain their runtime behaviour. Theme resources under assets/art/ui control the two button styles.

Manual smoke tests: open the Local scene tree, move a button, save, reopen, run F6 with a fresh save and an existing save, test Practice/back, mute/voice, New Game cancel and confirm (with a disposable save), Continue and New Game flight transitions, and check 640x360 and 1920x1080. Run the generator separately and confirm a second run does not overwrite the output.

## Chapter backgrounds and gradient

The runtime controller chooses the menu location from the existing save. Fresh saves use Pudong, settled/Shanghai saves use Shanghai, and the express/Suzhou route uses Suzhou. Future implemented chapters set `book.chapter` (4–8; Beijing is a reserved theme slot, not chapter 8 gameplay). No future chapter is unlocked just by this theme table. The controller changes the existing Panorama texture, location label, wordmark accent and Shade shader color without rebuilding the native scene. New textures use aspect-covered display and disable the old Shanghai-specific sky shader; missing textures safely use current art or the saved Shanghai base. Original Shanghai animated sky remains the fallback. The menu generator still creates the same editable base layout.

Add the PNGs below under `assets/art/backgrounds/chapter_menus/`; Godot imports them normally. Art is not assumed present until the PNGs are committed. Use 16:9, no baked-in UI, nearest filtering and a composition legible with the left gradient.

| File | Location | Gradient |
| --- | --- | --- |
| pudong_menu.png | Pudong airport | Indigo |
| shanghai_menu.png | Shanghai Bund | Violet |
| suzhou_menu.png | Pingjiang Road canal | Plum |
| hangzhou_menu.png | West Lake | Deep jade |
| huangshan_menu.png | Huangshan | Slate blue |
| jingdezhen_menu.png | Taoxichuan | Porcelain blue |
| wuhan_menu.png | Yellow Crane Tower | Burgundy |
| beijing_menu.png | Forbidden City | Imperial red |

Verify with a fresh save and real saves from each implemented chapter; check 640×360 and widescreen, new-game confirmation, practice and return to menu, missing assets and save migration. Future theme slots can be tested with a disposable save. No static node positions are changed.
