# Original traveller hair: fit and style choices

The original player body, face and preset illustrations are unchanged. The
extra hair bank used wider, differently cut silhouettes; several temple joins
left small enclosed transparent holes between hair and skin. For the player
only, the repaired bank narrows the side wings of the widest styles and closes
those gaps with the nearest existing hair shade, without painting over skin.
The NPC compositor still uses the untouched original banks.

The nine saved IDs stay in order. Appended styles are Side sweep, Low ponytail,
Curtains, Crew cut, Textured crop and Low bun. The neat parting, broken fringe and
tied-at-the-nape shapes draw loosely on observed contemporary street styling
around [Shanghai Fashion Week](https://www.vogue.com/slideshow/the-best-street-style-photos-from-the-spring-2026-shows-in-shanghai).
They are original pixel silhouettes, not portraits or nationality markers;
any traveller can choose any style. The same original head anchors apply
to all four directions and walk/idle rows.

Run `python3 tools/mend_original_traveller_hair.py --write` (Pillow) to regenerate
the two player-only banks deliberately. Run
`godot --headless --script tests/player_hair.gd` for the original preset byte
comparison, hairline checks, style variants, blink/stride fit and the full
original five skin tones and six hair colours. Hair colour does not recolour
the rest of the avatar.
