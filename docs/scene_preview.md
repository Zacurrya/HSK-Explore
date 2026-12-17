# Scene preview

Choose **Scene preview** on the main menu, pick a chapter and a released
location, then choose **Enter scene**. The preview enters the actual native
Journey location at its usual entrance. Use the normal movement and interaction
controls. **Scene list** (or Esc) returns to the picker; **Main menu** takes
you back to the original **Continue journey** option. In the editor, you can
also run `scenes/ui/scene_preview_picker.tscn` directly.

- The picker lists 41 tested walkable entries across the seven released
  chapters. It doesn't list standalone films, scripted transfers or
  unreleased maps. Several scene-specific exits require their normal local
  interactions; the Scene list button is always a way out.
- Existing travellers keep their saved look, name and known words. If there
  is no passport save, preview uses the default traveller.
- Outer scene loading and movement use the normal game. Automatic arrival
  introductions and transition films are suppressed in previews so you can
  see the location immediately. The route can still respond to local
  interactions. Save writes within a preview are to its in-memory session
  only, and phone settings are hidden there.
- The list accepts arrow-key selection and activation, click/tap, mouse
  scrolling, and a touch drag. The remembered list selection exists for this
  launch only.

Run the sandbox/entry regression in a disposable data directory:

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/scene_preview.gd
```

It seeds a mid-journey passport, opens the picker with keyboard input,
checks the scroll gesture, launches every listed entry, walks in the Bund,
uses the Suzhou waiting-room exit, returns to Continue, and verifies that
the campaign file is byte-for-byte unchanged. Runtime review used the actual
Godot menu, picker and maps at native 640×360 and a simulated landscape phone
viewport.
