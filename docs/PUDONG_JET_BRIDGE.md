# Pudong T2: first playable jet bridge

First control remains at the aircraft threshold, at `SpawnPoints/JetBridge` in `scenes/chapter_01_arrival/pudong_terminal.tscn`. Follow the enclosed bridge east to the arrivals attendant. The existing flight, T2 floors, immigration, baggage and green-channel progression are separate and unchanged.

## References and interpretation

- [Shanghai municipal government: international arrivals corridor at Pudong](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20260424/88cde5e96ef242daa534102069450a03.html) and [T2 immigration arrival procedures](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20260827/c6a3ef22b7f244db99c5dda1aeaebaf0.html): the public arrival path continues toward arrivals services and immigration. The sign in-game is bilingual but not an exact sign transcription.
- [ShinMaywa / PAXWAY manufacturer bridge gallery](https://www.shinmaywa.co.jp/english/insight/paxway/paxway_mb.html): telescoping assembled tunnel, rubber seals and steel bridge variations. [Manufacturer bridge configurations in the Intertek directory](https://bpdirectory.intertek.com/pages/DLP_SearchDetail.aspx?SpecID=58199) distinguish steel and glass tunnels. This is an opaque steel bridge design, not a claim that every Pudong gate has opaque walls or a reconstruction of a particular gate. The walk is compressed for the first beginner interaction.

## Godot authoring

Open `scenes/chapter_01_arrival/parts/t2_jet_bridge.tscn` to edit its six native layers: sealed panels, ceiling lights, flooring, telescoping collars, aircraft threshold and terminal threshold. The shell uses matte warm-grey paneling and a near-shoulder-width walking aisle with two-way clearance only for passing. The drop soffit is about 1.4 in-game avatar heights above the walking surface. The compact arrival frame is ordinary flat tilework, not a separate 3D asset. There is no glazing, outside apron image or seating. Edit the bilingual sign separately. The atlas is native 32×32 with no margin/spacing; run `python tools/build_jet_bridge.py` (Pillow) if changing the palette or authored source composition. This rewrites the part, not the full airport. The native aisle metadata matches the depth of the drawn walking surface. In the parent terminal scene the two bridge routes point east; both can yield sideways and leave offscreen without looping or turning around.
