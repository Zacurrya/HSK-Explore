# Hanzi Shapes

Practice → Games gives three paths: Station Echo listens for words in order,
Lanterns recalls English meanings, and Hanzi Shapes practises written forms.
Hanzi Shapes shares the existing written-form lessons and the separate `[hanzi]` save
section; it does not add vocabulary attempts, mastery, grades or checkpoints.
The old Lessons → Hanzi entry still works.

A form lesson becomes available when all its required vocabulary has actually
been introduced. Only explicitly studied, still-eligible form records enter the
recognition deck; the oldest due form comes first. With one studied glyph, the
card asks for a plain-English choice without exposing any other glyph. With
more than one, choice buttons show only distinct studied characters. The
question never renders pinyin, picture, audio or a visible answer. Feedback can
show the model again; a separate Picture clue button opens an exact-codepoint
art/glyph pair when an asset exists. A picture is a memory aid, not writing
history or completion credit.

West Lake offers a short optional model for standalone 水 to players who already
know the spoken word. Huangshan shelter offers the delayed recognition only if
that form was studied. Both interactions focus the regular route continuation
by default, and “Keep walking” or “Skip” advances normally with no penalty.
The middle hook, left folded stroke and right strokes follow the [Education
Ministry dictionary's regular-script model](https://dict.variants.moe.edu.tw/dictView.jsp?ID=23284&la=0).

Run with fresh isolated user data:
```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hanzi_practice_path.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hanzi_lessons.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/practice_games.gd
```
