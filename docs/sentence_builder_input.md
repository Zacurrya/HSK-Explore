# Sentence-builder input

Tap or drag the blocks as usual, or just start typing on the same card. **Space** puts the highlighted word into the first empty slot. **Backspace** edits the current word, then returns the last placed tile when the field is empty. Tap a filled slot to undo it, or **Reset** to clear the row and pending text. **Enter** or **Check** submits a complete row. Space never submits, even if pressed twice.

Only remaining blocks are searched, not the solution. Hanzi, learned pinyin (plain, accented or numbered) and unique prefixes work. A longer spelling with a single typo can also suggest a block. For example, type `mianbao` or `mian4bao1` for a bread block. When more than one distinct word is highlighted, keep typing, supply a tone or tap the one you want. Identical tiles can be used independently. No match, an ambiguous choice, clearing the field, or opening the keyboard never costs an attempt. A character-only prompt can set `"allow_pinyin": false`.

On a phone, tap the word field to raise the card and use the game's own pinyin keyboard. **Hide** preserves the current word. Native operating-system keyboard popups are disabled on this card. Desktop text entry uses a standard LineEdit; Space during active IME composition is reserved for selecting a candidate. No answer is graded from the text field itself. Full-sentence free recall and composition remain separate exercises.

Run with separate disposable saves:
~~~sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/sentence_builder_typing.gd
PUDONG_TEST=1 SENTENCE_PHONE=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/sentence_builder_typing.gd
~~~

For visual checks, set `SENTENCE_CAPTURE` to an existing directory on a real Godot display. Inspect the bank, match, no-match and complete states at 640×360, with `SENTENCE_PHONE=1` for 844×390 or `SENTENCE_PHONE=2` for 1920×1080. The phone test also captures the raised card and checkpoint stars.
