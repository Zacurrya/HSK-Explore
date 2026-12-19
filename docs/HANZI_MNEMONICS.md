# Hanzi memory pictures

Optional illustrated overlays for a written-form teaching or review **reveal**. The pictures are modern memory cues, not reconstructions of how the forms were invented. Do not show them during assessment or use the catalog to award writing or vocabulary credit.

## Rendering and accessibility

Read `assets/data/hanzi_mnemonics.json` by exact Unicode character. `女` and `人` are separate keys; `人`, `亻` and `入` are not aliases. Unsupported keys return nothing, so keep the normal text. An asset match does not mean the learner has seen or learned the character. `亻` and `氵` are supported only as component shapes, with no standalone pinyin or audio label.

The existing HanziCard places the illustration beside (not on top of) the genuine Fusion Pixel glyph. Show tone-marked pinyin above the character on word study; omit it for radical/component comparisons. Keep the mnemonic disclaimer secondary. `cue` is the teaching text, `alt` the screen-reader equivalent. A missing illustration never uses a generic word icon as a character mnemonic.

`scripts/ui/hanzi_mnemonics.gd` exposes exact lookup and aligned artwork/glyph atlas regions. A word, e.g. 妈妈, yields **one** clue for each distinct illustrated character. Picture clue is an optional aid on the shared teaching card, not optional curriculum credit. Back restores the original word and its callback. Bare recognition never shows a picture. The travel notebook unlocks shapes only for words in the player's personal record.

## Authored artwork and honest coverage

The original 16 drawings retain their exact atlas coordinates and pixels. This pass adds 26 distinct paintings including a sapling for 未, the younger sister beside it for 妹, a hand shading an eye for 看, a mouth inside a door for 问 and the head-to-head 上/下 orientation contrast. 妹 is a real supplementary target in the Golden Whip Stream encounter; 未 is an **optional picture anchor only**, never extra HSK or spoken credit. The original dancing woman and walker remain. The pictures are modern aids, not historical or moral explanations.

In [CUHK’s dictionary entry for 妹](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%A6%B9), 女 supplies the semantic category and 未 is the historical sound component. Treating 未 as a growing shoot and 女 as a dancer is a memory story, **not** the definition or etymology of “younger sister”. Compare the upper and lower bars of [未](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%9C%AA). [看](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E7%9C%8B) combines hand and eye; the illustrated lookout is original. For [問 / simplified 问](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%95%8F), the doorway is an image of the modern surrounding component, not a proposed semantic origin. No picture is copied or traced from an app.

[Exact-codepoint inventory](HANZI_PICTURE_INVENTORY.tsv) is computed from the 150 printed headwords, actual notebook shapes, explicit Hanzi examples, dictionary radicals and the runtime vocabulary registry. Its `sources` column lists overlaps. `dictionary_only` means available as a vocabulary entry, **not** necessarily taught on a playable route. It is never a writing target by implication. Unillustrated forms are explicitly **pending**, including the bulk of the classic set. Look up the live counts, validate nonempty unique cells, or update the inventory:

```sh
python tools/draw_hanzi_mnemonics.py --replace
python tools/audit_hanzi_picture_coverage.py --write
python tools/audit_hanzi_picture_coverage.py
```

Extend the original native pixel-art plates in `tools/hanzi_picture_studies.py` with a specific stroke/component story, exact form reference, English alternative and original painted silhouettes. Reference modern component geometry; do not guess historical roles. Append entries to preserve stable regions. Each 96×96 atlas cell is painted on a 48 px logical grid; exact glyphs come from the same bundled SC font as Ruby. Artwork and glyph remain separate. Test with `tests/hanzi_mnemonic_assets.gd`, `tests/hanzi_picture_clues.gd` and `tests/hanzi_practice_path.gd`; the latter two take an isolated PUDONG_TEST save and support rendered keyboard or simulated-touch evidence. These picture studies do not certify stroke order or pronunciation of untaught words.

## Form references, not art sources

- [Academia Sinica’s Xiaoxuetang](https://xiaoxue.iis.sinica.edu.tw/guide/) and the [Chinese University of Hong Kong’s Multi-function Chinese Character Database](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/) document early forms. The drawings and cues here are original.
- [女 in CUHK’s early-form index](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/oraclePiece.php?piece=%E5%A5%B3&sub=1) is described as a seated/kneeling woman, not dancing. [人 in the same index](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/oraclePiece.php?piece=%E4%BA%BA) is described as a standing side-profile figure, not taking the depicted stride. The dancer and walker are to remember the **modern** forms.
- [木](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%9C%A8), [山](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%B1%B1), [水](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%B0%B4) and [火](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E7%81%AB) have documented early pictorial forms. Our branch angles, valley, stream and campfire are not copies of the inscriptions.
- CUHK's [form-reference guide](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/guide.php) describes the early sun and crescent shapes for 日 and 月. The horizon in 日, seedling in 小, doorway in 入 and plumb line in 中 are memory devices, not origin claims.
