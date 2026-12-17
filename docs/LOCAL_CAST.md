# Local residents and their workwear

In ordinary town scenes the name in a native actor’s `local_resident` metadata is the character’s identity in the local Chinese cast. Cast by story, family and job, not by eye shape or skin tone. The editor name is not an onscreen label, progress key or replacement for a dialogue ID. Use the same costume and name for a recurring resident, e.g. Fang Lin in the Longjing village and shop.

- Cast the Suzhou station, noodle shop and garage; Hangzhou families and tea workers; Huangshan foothill staff; Jingdezhen trades and customers; Wuhan shops, streets and mall; and Chongqing city neighbourhoods and family restaurant.
- Keep Shanghai and visitor attractions such as the classical gardens, West Lake, mountain trails, Yellow Crane Tower, Zhangjiajie, Liziba and Hongyadong independent. Keep named guests, tourists and guides on their existing sheets, even when sharing a room with local staff. Lin Tao and the playable traveller keep their own art.
- Preserve existing actor transforms, foot positions, interaction IDs and paths. Bake the costume using the approved traveller base. Don't alter the player or regenerate the older guest sheet. There is no runtime assignment by chapter or by appearance.

## Adding a costume

`tools/bake_local_cast.gd` is an offline assembler. Its `STILL` rows are indexed in `crowds/local_residents.png`; `WALKING` rows in `crowds/local_walkers.png`. Keep existing indices stable. A stationary NPC uses a 64×96 region at (64 × direction, 96 × row). A walker gets a separate 256×384 AtlasTexture region at (0, 384 × row), then a 64×96 Sprite2D region inside it. Enable region filter clipping and use nearest sampling. Keep textures within 4096 px; start a second atlas if needed.

The reusable `uniforms/local_trades.png` layers in order are indigo and clay potter aprons, pepper bib, garage overalls, clinic coat and reception jacket. Each is a 256×384 layer compatible with the base actor. The assembler preserves four directions and four stride frames even when the character currently stands at a counter.

After an initial Godot import:

```sh
godot --headless --script tools/bake_local_cast.gd
godot --headless --editor --import --quit
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/local_cast.gd
```

Inspect native casts in Godot at 640×360 and a wide phone size. Check feet, head clearance, marker alignment and mobile actors after they bind to their paths. Rerun the relevant chapter journeys, NPC placement and pedestrian footing tests in disposable profiles.
