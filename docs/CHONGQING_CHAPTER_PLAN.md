# Chongqing: chapter production draft

Working slot: Chapter 9, following Zhangjiajie, not a permanent chapter number. Deliver an authored vertical slice first, then expand. Do not register this as a released chapter or modify story saves until the entry and exits are tested. Preserve the existing HSK 1 finale and original-style avatars/NPCs.

## Story and connected playable route

A friend helping at a family hotpot supper asks the player to bring a handwritten list to the shop before the evening rush. Teach navigating levels by doing it, not by reading a tutorial. The wrong exit gives a clear landmark cue and a walkable way back. A local guide can optionally walk the first stretch alongside the player. Keep the fictional characters and errand distinct from the real place.

1. **Liziba (李子坝), Jialing riverbank and Line 2:** Open at a human-scale riverside viewpoint; reveal the straddle-beam monorail visibly passing through the building. Separate curb, public stairs/lift, concourse and platform into reachable places. Board the train to Jiaochangkou using one clear station cue. Test the route from either vertical connector.
2. **Jiaochangkou (较场口) → Shibati (十八梯):** From the upper street descend stone steps and switchback landings to a lower pedestrian lane. Add tiny side alleys, vendors, stairs above/behind retaining walls, and a real crossing where pedestrian routes intersect local roads. Compress distances, not elevation; don't pretend everything is next door. First mini-boss: follow and confirm a route through two levels with already taught directions. Replay on a missed turn with a hint, no lockout.
3. **Yuzhong food lane and family hotpot shop:** A playable market lane and compact shop, with local Chongqing hotpot and street food in a broader Sichuan culinary tradition. The cook lets players overhear a short order before asking for one of their own. Introduce only the words needed in the scene, with sentence audio, optional Hanzi support, and previous ordering/quantity recall. Second mini-boss: fill two table orders accurately using only taught material; captions and retry are always available.
4. **Jiefangbei → Hongyadong (洪崖洞), dusk:** Use a brief travel transition where needed. Upper street and lower river road are distinct and each appears at grade from its own entrance. A balcony, stair/lift connection and riverside promenade make the grade change playable. Pay off the supper story; give a painted night reveal from the lower bank with stacked warm windows and a readable horizon. Scope stretch: optional cliffside walk or separate cableway chapter beat, never at the expense of the preceding areas.

## Work packages

- **Rail and arrival:** Liziba massing, real running clearances and aligned platform doors, moving native 3D monorail/building, street and safe viewing area; signed exits, travel handoff and optional painted exterior establishing shot.
- **Vertical streets and skyline:** Jiaochangkou and Shibati traversal, roads/crossings, street kit, vertically separated Hongyadong scenes, evening reveal. Retaining walls, railing endcaps, drainage, stairs/top/bottom transitions, occluders and walkable collision boundaries are part of the tilesets, not a separate cleanup job.
- **Food, NPCs and encounters:** Build the market and restaurant, cook/guide/vendor routines, dialogue/voice plan, two short noncombat language encounters and progression validation. Coordinate the first encounter on the hillside via a stable trigger agreed with that owner rather than modifying their scene.
- **Integration and playtest:** Independent pass after each district is playable. Keep production owners separate; no simultaneous edits to chapter registry, save, controller, or shared tests. The integrator wires the final handoffs, isolated preview and eventual menu entry.

## Art and release criteria

Calibrate with the actual in-game player placed beside each new door, chair, step, roadside barrier and railing; compare both idle and moving poses. Let terraces, perspective and skyline sell scale. Use matching painted 32×32 walkable tiles with zero margins/seams where the project uses that grid. Model landmarks, moving vehicles, key fixtures and foreground depth as editable live 3D with painted materials and outlines; use original-style 2D NPCs, planted details and painted cinematics where the shot reads better. Preserve collision, handholds and traversal cues across depth layers.

For each district iterate on rendered gameplay, not isolated model previews. Capture desktop and phone framing with the player visible, including crossings, upper/lower overlaps, entry/exit frames, and the train fully entering/exiting. Review clips frame by frame for train/mesh intersections, stray background layers, foot sliding, blocked landings, unreachable NPCs, occlusion, invalid tile seams, unreadable labels and jitter. Walk both directions where supported; test desktop and touch, input interruption and skipping cinematics, wrong-answer recovery, re-entry, backtracking, save/reload and older saves; verify complete chapter flow plus independent Scene Preview. Ship only with no known visual or progression blockers in the reviewed routes; list anything not verified. Work through reversible blockers and test through the entry points a player actually uses.

## Reference set

- [Chongqing municipal gazetteer: Liziba monorail and viewing plaza](https://dfz.cq.gov.cn/zqlswh/rwby_417819/202408/t20240823_13548128.html)
- [Municipal transport network map](https://jtj.cq.gov.cn/zwgk_240/zfxxgkml/gggs/tzgg/202302/W020230223418270380839.pdf)
- [Municipal planning bureau: landmarks and Shibati topography](https://ghzrzyj.cq.gov.cn/bsfw_186/dtfw/mzyt/202307/t20230719_12164577.html)
- [Municipal government: Line 2, stepped lanes, and Hongyadong's two street levels](https://www.cq.gov.cn/zwgk/zfxxgkml/zdlyxxgk/ggwh/ly/zxdt/202408/t20240826_13556747.html)
- [Municipal tourism: Hongyadong](https://whlyw.cq.gov.cn/zjwl/yzq/jqjd_1/202203/t20220304_10463056.html) and [Chongqing hotpot](https://english.cq.gov.cn/specials/Eat/DiscoverLocalFood/202608/t20260818_15947625.html)
