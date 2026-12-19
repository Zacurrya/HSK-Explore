extends RefCounted
## Common authored lesson beats; location scripts retain world-specific actions.
const Listening := preload("res://scripts/ui/listening_card.gd")
const Cards := preload("res://scripts/ui/lesson_cards.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")

static func dispatch(game, beat: Array, next: Callable) -> bool:
	match beat[0]:
		"thought": game._note("",beat[1],next,"Continue",game.THOUGHT,beat[2] if beat.size()>2 else [])
		"say":
			if beat.size() > 3 and beat[3] is Dictionary and beat[3].has("teaches_rule"):
				game.book.view_grammar_rule(beat[3].teaches_rule)
			game._note(beat[1],beat[2],next)
			Cards.speech(game,beat[2],Rect2(491,241,29,26))
		"words": game._queue_vocab(beat.slice(1),0,next)
		"blank": game._fill_blank(beat[1],beat.slice(2),next)
		"recall": game._recall(beat[1],beat[2],next)
		"vocab_recall": game.vocabulary_review.vocab_card(beat[1],beat[2],next)
		"compose": SentenceInput.compose(game,beat,next)
		"order":
			game._bag_response_order(beat[1],beat[2],beat[3],next,beat[4] if beat.size()>4 else [])
		"line":
			# A model can carry its own missing prerequisite. Old saves that
			# resume after its first use get the same lesson before the example.
			if beat.size()>5 and beat[5] is String and game.book.route.line_support.has(beat[5]):
				var cue: Dictionary = game.book.route.line_support[beat[5]]
				if not game.book.records.has(cue.word):
					var model := Cards.dialogue.bind(game,beat,next)
					game._queue_vocab([cue.word],0,func():
						if cue.has("teaches_rule"): game.book.view_grammar_rule(cue.teaches_rule)
						game._note(beat[1],cue.rule,model))
					return true
			Cards.dialogue(game,beat,next)
		"reading_stop": preload("res://scripts/ui/early_written_lesson.gd").start(game,beat[1],next)
		"hanzi": game.hanzi.teach(game,beat[1],next)
		"hanzi_review": game.hanzi.review(game,beat[1],beat[2],next)
		"hanzi_required": game.hanzi.required_study(game,beat[1],next)
		"hanzi_required_review": game.hanzi.required_review(game,beat[1],beat[2],next)
		"hanzi_offer": game.hanzi.offer(game,beat[1],beat[2],next)
		"hanzi_offer_review": game.hanzi.offer_review(game,beat[1],beat[2],beat[3],next)
		"listen": Listening.story(game,beat[1],next)
		"written": Cards.written(game,beat,next)
		_: return false
	return true
