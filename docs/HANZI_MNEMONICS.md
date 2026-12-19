# Hanzi memory pictures

Optional illustrated overlays for a written-form teaching or review **reveal**. The pictures are modern memory cues, not reconstructions of how the forms were invented. Do not show them during assessment or use the catalog to award writing or vocabulary credit.

## Reading the visual construction

The shared native HanziCard contains an editable equation row. Show two or three
authored components in visual reading order with their exact Simplified Chinese
forms, small pictures when available and short English meanings below. The
result uses the genuine Fusion Pixel character, with tone-marked pinyin above
and its own meaning underneath. For example, 女 “woman” + 未 “not yet” leads to
妹 **mèi**, “younger sister”. An optional short cue can make the association
memorable; the plus signs show assembly, not a literal equation of meanings or
a claim about character history. Do not invent semantic interpretations for
sound components. No repeated footer disclaimer. The first actual written
study marks the distinction briefly, without adding a modal or a new gate.

The separate `assets/data/hanzi_structure.json` uses exact Unicode keys and has
a short written-form model for all 178 classic glyphs and all 246 travel notebook
glyphs (251 distinct union), plus selected anchors. Modern visual structures are
authored where useful; common primary script references include
[CHISE](https://www.chise.org/ids/) and [CUHK](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/).
Component names may describe the visible shape rather than give a false word
definition. Position-specific forms stay distinct in the teaching copy: compare
the left hill and right settlement forms of 阝. Word-specific readings are
explicit overrides, such as jué in a “feel” context but jiào in 睡觉. For radical
comparisons, omit readings; 亻 and 氵 cannot earn standalone pinyin or credit.

A one-piece shape with a useful mnemonic retains its original picture and a
short caption. A character without a useful illustration or a clear beginner
split still has its reading and meaning: “Learn this shape as a whole.” No fake
decomposition or fallback generic icon. The separate painted-atlas inventory
does not imply that every structure has a picture. Keep the evidence separate.

The “See shapes” button is offered only on actual teaching/reveal models, never
on a blind assessment. Duplicate characters in the authored study word appear
once. Next shape means the next character of that word, not a fabricated new
standalone word. Back restores the same study model; opening these hints earns
no character, word, or chapter credit.

## Authored artwork and honest coverage

The original 16 drawings retain their exact atlas coordinates and pixels. The first wave adds 26 distinct paintings including a sapling for 未, the younger sister beside it for 妹, a hand shading an eye for 看, a mouth inside a door for 问 and the head-to-head 上/下 orientation contrast. 妹 is a real supplementary target in the Golden Whip Stream encounter; 未 is an **optional picture anchor only**, never extra HSK or spoken credit. The original dancing woman and walker remain. The pictures are modern aids, not historical or moral explanations.

In [CUHK’s dictionary entry for 妹](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%A6%B9), 女 supplies the semantic category and 未 is the historical sound component. Treating 未 as a growing shoot and 女 as a dancer is a memory story, **not** the definition or etymology of “younger sister”. Compare the upper and lower bars of [未](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%9C%AA). [看](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E7%9C%8B) combines hand and eye; the illustrated lookout is original. For [問 / simplified 问](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%95%8F), the doorway is an image of the modern surrounding component, not a proposed semantic origin. No picture is copied or traced from an app.

[Exact-codepoint inventory](HANZI_PICTURE_INVENTORY.tsv) is computed from the 150 printed headwords, actual notebook shapes, explicit Hanzi examples, dictionary radicals and the runtime vocabulary registry. Its `sources` column lists overlaps. `dictionary_only` means available as a vocabulary entry, **not** necessarily taught on a playable route. It is never a writing target by implication. Unillustrated forms are explicitly **pending**, including the bulk of the classic set. Look up the live counts, validate nonempty unique cells, or update the inventory:

```sh
python tools/draw_hanzi_mnemonics.py --replace
python tools/audit_hanzi_picture_coverage.py --write
python tools/audit_hanzi_picture_coverage.py
```

Extend the original native pixel-art plates in `tools/hanzi_picture_studies.py` with a specific stroke/component story, exact form reference, English alternative and original painted silhouettes. Reference modern component geometry; do not guess historical roles. Append entries to preserve stable regions. Each 96×96 atlas cell is painted on a 48 px logical grid; exact glyphs come from the same bundled SC font as Ruby. Artwork and glyph remain separate. Test with `tests/hanzi_mnemonic_assets.gd`, `tests/hanzi_picture_clues.gd` and `tests/hanzi_practice_path.gd`; the latter two take an isolated PUDONG_TEST save and support rendered keyboard or simulated-touch evidence. These picture studies do not certify stroke order or pronunciation of untaught words.

A second set of 36 original plates uses repeated visual anchors only where the written shape repeats: the mouth in 吗/吃/听, the wood form in 杯/机/椅, and the child under the cover in 字/学. Compare those last two: only 学 has the three short marks above the cover. Figures for 猫 and 狗 have distinct ears, muzzles and tails as well as different right-hand components. The painter is `tools/hanzi_picture_neighbourhood.py`; its small-grid shapes are editable project-native artwork. Exact file-level coverage after these two waves is 78 illustrations total, 65/178 core, plus 13 written extras/components. Remaining classic glyphs are marked pending; expanding this file does not by itself make a new picture.

## Form references, not art sources

- [Academia Sinica’s Xiaoxuetang](https://xiaoxue.iis.sinica.edu.tw/guide/) and the [Chinese University of Hong Kong’s Multi-function Chinese Character Database](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/) document early forms. The drawings and cues here are original.
- [女 in CUHK’s early-form index](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/oraclePiece.php?piece=%E5%A5%B3&sub=1) is described as a seated/kneeling woman, not dancing. [人 in the same index](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/oraclePiece.php?piece=%E4%BA%BA) is described as a standing side-profile figure, not taking the depicted stride. The dancer and walker are to remember the **modern** forms.
- [木](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%9C%A8), [山](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E5%B1%B1), [水](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E6%B0%B4) and [火](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/search.php?word=%E7%81%AB) have documented early pictorial forms. Our branch angles, valley, stream and campfire are not copies of the inscriptions.
- CUHK's [form-reference guide](https://humanum.arts.cuhk.edu.hk/Lexis/lexi-mf/guide.php) describes the early sun and crescent shapes for 日 and 月. The horizon in 日, seedling in 小, doorway in 入 and plumb line in 中 are memory devices, not origin claims.
