# Main menu: editor and chapter reel

The playable `scenes/ui/main_menu.tscn` is a saved, editable Control scene. Open it in Godot's Local 2D editor. The reusable ChapterReel slate and its two buttons are authored in `scenes/ui/chapter_reel_controls.tscn`; runtime behaviour lives in `scripts/ui/main_menu.gd`.

To generate a fresh copy, open `tools/generate_main_menu.gd` in Godot's script editor, then select File > Run (Ctrl+Shift+X). It writes `scenes/ui/main_menu_generated.tscn` and refuses to overwrite an existing copy. Review the generated copy before replacing the playable scene. No generation takes place at launch.

The editor shows the saved-game controls; fresh saves use the hidden FreshNewGameButton and move the shared Actions group up 16 pixels. NewGameOverlay is hidden in the editor, then shown only on confirmation. The clock shows local time in China. The two button styles live in `assets/art/ui`.

## Chapter reel

The reel opens on the saved chapter when available or Pudong for a new player. The previous/next controls browse the seven implemented chapters, wrap at both ends, and **never** choose a starting level or edit the save. Each still loads only when selected. There is no autoplay, motion, campaign scene running behind the menu, or plate for the chapter 8–9 drafts. Keep the visual subject on the right, clear of the title, scrim and lower-right controls. Commit a 640×360 PNG with no baked text or UI.

The image sources are all project art or original pixel work:

| Plate | Composition and reference |
| --- | --- |
| Pudong | Existing arrival cutscene window and cloud bank, reframed toward the window. |
| Shanghai | Existing Shanghai Bund cutscene panorama, framed to give the illuminated Huangpu skyline most of the spread. |
| Suzhou | Existing Pingjiang canal art, framed around black-roofed white houses and the water. |
| Hangzhou | **West Lake at dawn**. Original 96-colour pixel illustration: Jixian Pavilion, its stone approach and open red bays, a passing skiff and misty western hills. References: [Stefan Fussan’s pavilion photograph](https://commons.wikimedia.org/wiki/File:Jixianting,_West_Lake,_Hangzhou,_China.jpg) and [Hangzhou’s summer lotus guide](https://eng.hangzhou.gov.cn/col/col811217/art/2026/art_c0ec5a9502aa4c4c9a5972e2427595f0.html). |
| Huangshan | Existing mountain sunrise plus original foreground cliffs, cloud contours and wind-shaped pines. Geography: [UNESCO, Mount Huangshan](https://whc.unesco.org/en/list/547/). |
| Jingdezhen | Original working porcelain-kiln view with an egg-shaped wood kiln and blue-and-white vessels. Reference: [Jingdezhen city government, ancient ceramic kiln traditions](https://www.jdz.gov.cn/zwzx/jrcd/t1056776.shtml). |
| Wuhan | The game's Yellow Crane Tower render above a painted Yangtze with a river crossing. Geography: [Wuhan city government, Yellow Crane Tower](https://english.wuhan.gov.cn/H_1/NWP/202511/t20251109_2674173.shtml). |

The committed `assets/art/backgrounds/chapter_menus/hangzhou_menu.png` is the finished menu illustration. Keep it independent of the live West Lake pavilion and retain its import UID. The reel uses the existing Hangzhou music cue.

To rebuild the **other six** PNGs, run `godot --rendering-method gl_compatibility --script tools/render_menu_landmarks.gd -- /absolute/path/to/stills` on a display, then `python3 tools/compose_chapter_reel.py /absolute/path/to/stills` from the repository root. The bake only renders the Wuhan tower in 3D, and neither tool is loaded during gameplay.

Visual regression: capture the fresh and saved menus before and after visual edits at 640×360, a wide mobile aspect, and any size materially affected. Inspect scene framing, text contrast, button positions and confirmation. Check every chapter, input/focus in both directions, Practice/back, mute/voice, Exit, and save-sensitive New Game and Continue. Run the headless behavioural regression in `tests/chapter_reel.gd` with an isolated `XDG_DATA_HOME` (the fixture writes a disposable save).
