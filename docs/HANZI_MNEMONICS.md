# Hanzi memory pictures

Optional illustrated overlays for a written-form teaching or review **reveal**. The pictures are modern memory cues, not reconstructions of how the forms were invented. Do not show them during assessment or use the catalog to award writing or vocabulary credit.

## Rendering and accessibility

Read `assets/data/hanzi_mnemonics.json` by exact Unicode character. `女` and `人` are separate keys; `人`, `亻` and `入` are not aliases. Unsupported keys return nothing, so keep the normal text. An asset match does not mean the learner has seen or learned the character. `亻` and `氵` are supported only as component shapes, with no standalone pinyin or audio label.

Place the optional *art* region behind the *glyph* region in the same destination rect. Use nearest texture filtering for both. The glyph overlay uses bundled SC Fusion Pixel, the same font as the annotation renderer. Its cream stroke with a dark rim stays visible above the artwork. The 96 px tiles use a 48 px logical grid. At 640×360, 48 px or 96 px gives a clean integer-scale image; keep live pinyin above the Hanzi and label the image as a memory picture. Use `cue` for a short text alternative or `alt` for an explicit visual description. Don't duplicate both in a small card.

The helper `scripts/ui/hanzi_mnemonics.gd` exposes `lookup(character)`, `label()`, and `texture(character, illustrated)`. Both textures use the same cell: `true` is the artwork, `false` the glyph. The base game does not require the helper to play or render ordinary text.

## Atlas and coverage

Read across each row of the atlas, cell dimensions 96×96. The JSON is authoritative for exact codepoints and integer crop regions.

| Row | A | B | C | D |
| --- | --- | --- | --- | --- |
| 0 | 女 U+5973 | 人 U+4EBA | 大 U+5927 | 小 U+5C0F |
| 1 | 木 U+6728 | 山 U+5C71 | 水 U+6C34 | 火 U+706B |
| 2 | 日 U+65E5 | 月 U+6708 | 口 U+53E3 | 亻 U+4EBB |
| 3 | 氵 U+6C35 | 中 U+4E2D | 入 U+5165 | 明 U+660E |

Prioritised forms reused by the existing written lessons: person, water, mouth, fire, wood, woman, centre, sun and entrance. Added early contrasts and recurring components: 大/小, 山, 月, 明, and the narrow forms 亻/氵. These illustrations teach recognition of the present-day form, not stroke order. Prioritise new entries only for a taught word or recurring component (e.g. 看/目, 茶/艹, 问/门, or 上/下). Choose one feature that distinguishes the target, use a short cue and add a separate atlas region. A generic vocabulary icon without a visible link to the shape is not a written-form picture.

Generate the cells and the catalog together with `python tools/draw_hanzi_mnemonics.py --replace` (Pillow). Append new slots to the source list to preserve existing coordinates. Check the rendered art in Godot and run `godot --headless --script tests/hanzi_mnemonic_assets.gd`.

## Form references, not art sources

- [Academia Sinica’s Xiaoxuetang](https://xiaoxue.iis.sinica.edu.tw/guide/) and the [Chinese University of Hong Kong’s Multi-function Chinese Character Database](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/) document early forms. The drawings and cues here are original.
- [女 in CUHK’s early-form index](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/oraclePiece.php?piece=%E5%A5%B3&sub=1) is described as a seated/kneeling woman, not dancing. [人 in the same index](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/oraclePiece.php?piece=%E4%BA%BA) is described as a standing side-profile figure, not taking the depicted stride. The dancer and walker are to remember the **modern** forms.
- [木](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%9C%A8), [山](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%B1%B1), [水](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%B0%B4) and [火](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E7%81%AB) have documented early pictorial forms. Our branch angles, valley, stream and campfire are not copies of the inscriptions.
- CUHK's [form-reference guide](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/guide.php) describes the early sun and crescent shapes for 日 and 月. The horizon in 日, seedling in 小, doorway in 入 and plumb line in 中 are memory devices, not origin claims.
