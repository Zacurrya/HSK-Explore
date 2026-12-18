# Wuhan departure: the First Bridge

After Yellow Crane Tower, **Stay** leaves the player in Wuhan. **Ride to Zhangjiajie** plays a skippable, schematic crossing from Snake Hill in Wuchang toward Tortoise Hill in Hanyang. It represents the first leg of a longer road journey, not a bridge directly to Zhangjiajie. The moped tracks the outside of the road, rather than the center stripe. [Wuhan traffic police’s account of the bridge’s cycle lanes and the approaches on both banks](https://gaj.wuhan.gov.cn/jmzx/jfts/202505/t20250515_2581777.html).

The arrival-film host owns the overlay and fades. Only the existing onward handoff writes the Chapter 8 checkpoint, after playback or a skip. Reusing it keeps the finale score, appearance and earlier lessons unchanged. Pressing skip twice must not award anything or create a second handoff.

**Isolated regression:** `PUDONG_TEST=1` and a fresh `XDG_DATA_HOME`; run `godot --headless --script res://tests/wuhan_bridge_departure.gd`. Set `BRIDGE_AUTOPLAY=1` for automatic completion; on a graphical display add `SHOTDIR=<output>` and optionally `PHONE_VIEW=1` for the phone-sized layout. This fixture seeds a prior Wuhan victory; it is not a full campaign playthrough.
