# Main menu: editor-time generation

The playable `scenes/ui/main_menu.tscn` is a saved, editable Control scene. Open it in the Local 2D editor and save any manual adjustments normally. Runtime logic remains in `scripts/ui/main_menu.gd`.

To generate a fresh copy, open `tools/generate_main_menu.gd` in Godot's script editor, then select File > Run (Ctrl+Shift+X). The script writes `scenes/ui/main_menu_generated.tscn`, assigns ownership to every generated node and saves a PackedScene. It refuses to overwrite an existing copy. Review the generated copy before manually replacing the playable scene. No generation occurs on game launch or scene open.

The default editor view shows the saved-game button layout; the hidden FreshNewGameButton is used for a new player. The shared Actions group moves up 16 pixels for a fresh save. NewGameOverlay is hidden by default; toggle its visibility temporarily to edit the confirmation dialog, then hide it again. The game sets it to hidden on startup. Shanghai's animated shader and the clock retain their runtime behaviour. Theme resources under assets/art/ui control the two button styles.

Manual smoke tests: open the Local scene tree, move a button, save, reopen, run F6 with a fresh save and an existing save, test Practice/back, mute/voice, New Game cancel and confirm (with a disposable save), Continue and New Game flight transitions, and check 640x360 and 1920x1080. Run the generator separately and confirm a second run does not overwrite the output.
