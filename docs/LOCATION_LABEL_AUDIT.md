# Location and landmark text audit

Default: let a recognizable place speak for itself. Change redundant world
text, not movement, lesson, access or location context. A functional name or
direction may remain. Use real Chinese where a sign belongs on the physical
asset, and a brief English gloss when it helps a beginner navigate. Optional
names can teach pinyin above Hanzi above the exact gloss in an existing fact
dialogue. They are not compulsory vocabulary or progression gates.

## Visible changes: Yu Garden

The following decorative labels were removed from `scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn`: `Environment/Sign1` (Grand Rockery), `Depth/DragonWallJadeGate/Sign3` (Dragon Wall), and `Depth/ExquisiteJadeRock/Sign4` (Exquisite Jade Rock). These were names projected across scenic space, not route markers or licensed exhibit panels. Their slots are left empty in `tools/recipes/yu_garden.json`; `tools/generate_yu_garden.gd` keeps the authored numbering without recreating the missing signs.

`Environment/Sign0`, `Sign2`, `Sign5` and `Sign6` are physical, lintel-aligned
plaques, now proportioned to 三穗堂, 万花楼, 点春堂 and 内园. The original
stonework, dragon ornament, door positions, and feet/collision geometry are
unchanged. The names are based on [Shanghai's official account of the six
garden areas](https://www.shwm.gov.cn/TrueCMS/shwmw/wmyw/content/00f4b481-2ab5-48fb-a61f-30595576c96b.html).
[Yuyuan's municipal account](https://www.shanghai.gov.cn/nw4411/20250809/d6fa49c8960f450397cb9805212e24e0.html) uses 穿云龙墙 for the ornamented wall; [the district's garden notes](https://yptimes.shyp.gov.cn/html/2013-08/06/content_7_7.htm) name 大假山 and 玉玲珑.

`assets/data/chapter_02_shanghai/dialogue.json` (record `table/chapter_02_shanghai/cultural_npcs`) uses the existing optional
facts `shanghai.fact.{garden_origin,rockery,dragon_wall,jade_rock,wanhua,dianchun,inner_garden}`
to show one relevant name. Each remains a single white-bubble reading, no
new word records, lessons, tour stops, recall prompts or new unlocks.
`scripts/journey/game_session.gd::_location_bar` and all objective copy, keys and
interaction points still provide place/route context.

## Where a second pass would pay off

| Area | Exact selectors and recommendation |
| --- | --- |
| Ch. 1, Pudong | Keep levels, queues, refill, baggage, customs, gates and rail directions. `parts/t2_arrivals_m.tscn::Sign7` is a useful terminal identity; check `Sign8–9` and `parts/t2_arrivals_2f.tscn::Sign1,Sign10` for small Chinese-first bilingual information, not removal. `world_renderer.gd::_terminal_fixtures` and `regional_world_renderer.gd` have legacy sign calls that must be tested with their native-chunk guards before editing. |
| Ch. 2, Bund and central Shanghai | `parts/bund_promenade_expansion.tscn::Environment/BundSign` is an English identity-only label worth checking in the live promenade; keep `parts/bund_city.tscn::Environment/FerrySign` as boarding wayfinding. `day_yuyuan_bazaar.tscn::Environment/BazaarSign,BridgeSign` are already Chinese-first area/travel names; verify that the plaques read as mounted, not projected into the path. |
| Ch. 2, Pearl Tower/Metro/hotel | `day_pearl_deck.tscn::Environment/ViewSign` and `GlassSign` are secondary identity/context candidates; remove or mount the former only if it duplicates the view, keep the latter if it directs visitors. Keep `DeckTitle` where it explains the 259 m level, `ReturnLiftSign` and gates, escalators, line colors, fares and exits. `day_pearl_lobby.tscn::LobbyTitle,EntrySign` and `parts/hotel_street_district.tscn::ShopNames/*` should be physical signs, with shop/brand categories preserved. |
| Ch. 3, Suzhou | `day_pingjiang.tscn::Environment/ShopName{,_2…_8}` and `SideShopName{,_2…_6}` are the biggest follow-up set. Keep named working storefronts, replace English-only façade text with compact local forms where useful (茶馆, 面馆), and remove any generic text that is actually floating. `day_suzhou_garden.tscn::Environment/GardenSign/Text` is real garden access; keep 拙政园/entrance. Preserve station wait, route and exit signs. |
| Ch. 4, Hangzhou | `west_lake_walk.tscn::Environment/LocationLabel,Zone0…` are already hidden editor annotations, not a reason to remove scenic room metadata. Check the visible `NextSign`/`PreviousSign` nodes in the guesthouse/tea-village route in the actual game; replace generic previous/next only with plausible neighborhood directions. |
| Ch. 5, Huangshan | Most native trail scene text is hidden greybox planning data. The actual introductory `cinematics/huangshan_ridge.tscn::Location,Detail` is an establishing title, not a floating world label. Keep trail, medical and lodge routing cues; verify any future directional artwork before replacing it. |
| Ch. 6, Jingdezhen | `ceramics_district.tscn` and `porcelain_workshop.tscn::Environment/PreviousSign,NextSign,Zone*`: remove only visible English notes that don't signpost an actual door/work area. `kiln_courtyard.tscn::Environment/KilnExhibitPlaque,WorkshopShelterPlaque,ReturnPlaque` distinguish a real exhibit, doorway and return leg. Keep the return sign, consider Chinese-first kiln identification with its current descriptive fact. |
| Ch. 7, Wuhan | Verify `dream_plaza_ground_floor.tscn::Environment/Zone0,Zone1`, plaza floor scenes' `Zone*`, and `optics_valley_pedestrian_street.tscn::Environment/Zone1,Zone2` decoded planning copy in actual playable views. Some already have `visible=false`; leave those editorial aids. `yellow_crane_approach.tscn::PreviousSign,NextSign` still carry real route intent. Replace `GREYBOX` notes only if visible outside development. |
| Ch. 8, Zhangjiajie preview | `golden_whip_stream.tscn::Environment/{South,Hub}/Lettering`, `shuirao_simen.tscn::Environment/{Stop,Path}/Lettering`, and `bailong_station.tscn::Environment/{Bus,LiftEntry}/Lettering` are functional directions. Keep the arrows; convert text to concise Chinese-first with subtitle English only alongside route verification. Keep preview titles out of in-world scenery. |
| Ch. 9, Chongqing preview | `cq_hongyadong_upper.tscn::Environment/Wayfinding1` and `cq_liziba_viewpoint.tscn::Signage/Jialing` are identity signs to review for attachment. `cq_hongyadong_river.tscn::Wayfinding3` identifies an actual authored view point, `cq_jiaochangkou_upper.tscn::Wayfinding2,Wayfinding3` together identify the stairs, and `cq_liziba_viewpoint.tscn::Signage/TrainFilm` advertises a real interaction. Keep these directions and the transit signs. Keep the existing title on the separate cinematic. |
| Shared UI and lessons | `game_session.gd::_location_bar`, `scene_preview_catalog.gd`, `scene_preview_picker.tscn`, menu chapter/location cards, chapter route objective fields, caption/arrival films and optional facts are presentation, not geographical props. Keep accessible location context and all control instructions. Keep lesson examples and glosses legible; they intentionally repeat words when teaching or recalling. |

The general Shanghai recipe no longer exists. The live Yu Garden labels are in the native garden scene; assess them there, not in a historical layout description.

## Exact inventory and verification

```sh
mkdir -p label-audit
python3 tools/audit_location_labels.py . label-audit
```

The generated TSV provides file, line, node or JSON selector, classification,
and literal content. The original audit snapshot covered 956 saved text/metadata entries,
69 renderer sign/caption call sites, five relevant dynamic-label builders,
165 route/HUD values, and 274 editor recipe entries. Re-running on a newer checkout counts only surviving legacy files; the native scene inventory does not require recipe files. Labels declared hidden
along their own or authored ancestor chain are flagged separately. Classifiers
triage candidates; they do not prove a proposed sign is physically attached or
always visible. Labels baked into texture pixels and nested scene runtime
visibility need the visual pass, not text-search assumptions. No automatic
source-wide removal accompanies the audit.

Verified the first visible scope in the actual garden at the same desktop and
landscape phone-shaped viewport positions, including opened Dragon Wall and
Jade Rock facts to check line ordering and wrapping. Regression:
`yu_garden_landmark_labels.gd`, `yu_garden_tileset.gd`, `yu_garden_walk.gd`,
`shanghai_exploration.gd` in an isolated save directory.
