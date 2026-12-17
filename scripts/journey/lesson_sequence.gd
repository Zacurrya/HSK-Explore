extends RefCounted
## Common authored lesson beats; location scripts retain world-specific actions.
const Cards := preload("res://scripts/ui/lesson_cards.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")

static func dispatch(game, beat: Array, next: Callable) -> bool:
	match beat[0]:
		"thought": game._note("",beat[1],next,"Continue",game.THOUGHT,beat[2] if beat.size()>2 else [])
		"say":
			game._note(beat[1],beat[2],next)
			Cards.speech(game,beat[2],Rect2(491,241,29,26))
		"words": game._queue_vocab(beat.slice(1),0,next)
		"blank": game._fill_blank(beat[1],beat.slice(2),next)
		"recall": game._recall(beat[1],beat[2],next)
		"vocab_recall": game.vocabulary_review.vocab_card(beat[1],beat[2],next)
		"compose": SentenceInput.compose(game,beat,next)
		"order":
			game._bag_response_order(beat[1],beat[2],beat[3],next)
			if beat.size()>4:
				game.exercise["alternatives"] = beat[4]
		"line": Cards.dialogue(game,beat,next)
		"hanzi": game.hanzi.teach(game,beat[1],next)
		"hanzi_review": game.hanzi.review(game,beat[1],beat[2],next)
		"hanzi_offer": game.hanzi.offer(game,beat[1],beat[2],next)
		"hanzi_offer_review": game.hanzi.offer_review(game,beat[1],beat[2],beat[3],next)
		"written": Cards.written(game,beat,next)
		_: return false
	return true
