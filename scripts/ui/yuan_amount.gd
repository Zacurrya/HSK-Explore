extends RefCounted
## Display for the small, whole-yuan prices on the fare board and tea tags; no spending state.
const DIGITS := "零一二三四五六七八九"
const Ruby := preload("res://scripts/ui/pinyin_line.gd")

static func text(value:int) -> String:
	assert(value >= 0 and value < 100, "The whole-yuan sign supports amounts below one hundred.")
	if value < 10: return DIGITS[value]+"元"
	@warning_ignore("integer_division")
	var tens := value/10
	return ("" if tens==1 else DIGITS[tens])+"十"+("" if value%10==0 else DIGITS[value%10])+"元"

static func reading(value:int) -> String:
	var tones:=PackedStringArray()
	for character in text(value):
		tones.append(Ruby.SYLLABLES[character][0])
	return " ".join(tones)
