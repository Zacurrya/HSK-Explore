# Sentence-builder input

The ordinary word-block card now has **Type instead**. The block order and partial typing draft are preserved if the player switches back; a new prompt gets a clean draft. Neither switching nor punctuation-only input is an attempt. The typing card hides answer blocks and starts with an empty field. Use **Check** or Enter.

Both editors submit one of the authored token arrays, through the same ordinary lesson or checkpoint. Hanzi ignores normal punctuation and spaces. Pinyin uses the course's existing tone/case normalization but is still an exact match of the whole authored order; it is offered only when the vocabulary already has established readings and the prompt permits it. Mark an explicitly character-only builder with `"allow_pinyin": false`. The phone's built-in keyboard can type plain pinyin without opening the operating system keyboard. If a phone prompt does not accept pinyin, its original word blocks stay available; no custom Hanzi IME or answer list is injected. Desktop typing retains the operating system's IME via Godot's standard LineEdit.

On an ordinary lesson, the first wrong submission records the usual recall miss. The player can retry without revealing the answer, return to blocks, or request the standard correction. A successful retry continues but does not turn the initial miss into a hit or discard its saved sentence review. Checkpoint rounds keep their single graded attempt and existing correction, round count and star requirements.

Run the new keyboard, phone, typing and grading regression with a disposable save directory:
~~~sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/sentence_builder_typing.gd
PUDONG_TEST=1 SENTENCE_PHONE=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/sentence_builder_typing.gd
~~~

For visual checks, set `SENTENCE_CAPTURE` to an existing directory on a real Godot display. Compare desktop and wide-phone block, typing and error states, preserving the same world and lesson prompt.
