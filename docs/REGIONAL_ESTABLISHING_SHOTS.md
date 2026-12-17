# Regional cut audit and first approaches

The New York-to-Shanghai opening, Pudong landing and cabin already establish travel; preserve them. Shanghai already has its distinct Dongjin ferry crossing, a view from the Pearl observation deck, and visual continuity between the two banks. Suzhou already has a canal approach and a bespoke bridge sequence. A repeat shot placed at those same thresholds would lengthen the game without adding much. The restaurant sequence has its own design and does not use this change.

Two later chapters now get a short establishing view at an actual location boundary:

| First approach | Geography and composition |
| --- | --- |
| Trail clinic → Huangshan summit | A lateral reveal moves past a low stone rail and wind-shaped pine, opening onto layered granite spires and a cloud sea. This is a compressed ridge composition, not a claimed view from a named summit. [UNESCO’s Mount Huangshan profile](https://whc.unesco.org/en/list/547/) documents the granite pinnacles above clouds. |
| Road → Jingdezhen ceramics district | A low glide moves past open pottery tables to the red-brick industrial court, dark sawtooth roofs and conserved factory chimney. The [city’s Taoxichuan description](https://jdz.gov.cn/zjcd/mljdz/tscd/t932897.shtml) documents the former Yuzhou Porcelain Factory, retained industrial forms and new ceramic studios. [UNESCO’s porcelain industry profile](https://whc.unesco.org/en/list/1765/) grounds the cobalt-and-white ceramic colors. |

The original playfield, collision shapes, NPCs, travel chapters, interaction markers and dialogue are untouched. These short sets are native editable 3D scenes. The same focus/fade controller runs camera motion but each shot has separate static geometry and a separate paired-entry condition. Skip, Escape/E or controller accept/cancel hands off to the original spawn; automatic completion does the same. Restore and revisit do not replay, and no vocabulary record is written by a shot. To regenerate the initial sets intentionally, use `python3 tools/build_regional_establishing_shots.py`.

Verification: `PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/landmark_establishing_shots.gd`. Inspect live 640×360 frames throughout each reveal, and compare the original and resulting playable entrances at the same spawn.
