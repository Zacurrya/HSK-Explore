extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## A Wuhan checkpoint, not a certificate for the unseen chapters beyond it.
const SOURCE := "chapter_07_wuhan/finale"
const SAVE := "wuhan_finale"
const DRAFT := "wuhan_tower_bookmark"
const REPLAY := "wuhan_tower_replay"
const VERSION := 2
const STAGE := "yellow_crane_floor_05"
const SPEAKER := "MS HE"
const REVEALED := "HE XIANGU"
var rounds: Array = []
var rules: Dictionary
var game
var then: Callable
var correct := 0
var replaying := false

func _init() -> void:
	rules = DialogueData.document(SOURCE)

func _word_pool(index: int) -> Array:
	return rules.rounds[index].filter(func(p): return game.book.words.has(p[0]) and game.book.records.has(p[0]))

func _practised_word(word: String) -> bool:
	var record: Dictionary = game.book.records.get(word,{})
	if record.get("hits",0)>0 or record.get("lapsed",false):
		return true
	if game.book.file.has_section("sentence_practice"):
		for key in game.book.file.get_section_keys("sentence_practice"):
			if word in key.split("|") and game.book.sentence_practised(Array(key.split("|"))):
				return true
	return false

func _select(pool: Array) -> Array:
	if pool.is_empty(): return []
	var weak: String = game.book.contextual_review(pool.map(func(row): return row[0]))
	for row: Array in pool:
		if row[0]==weak: return row
	return pool.front()

func _word_round(index: int, allow_personal := false) -> Array:
	var rows := _word_pool(index)
	var worked := rows.filter(func(row): return _practised_word(row[0]))
	return _select(rows if worked.is_empty() and allow_personal else worked)

func _safe_frame(row: Array) -> bool:
	var tokens: Array = row[2]
	return row[0] in tokens and game.book.records.has_all(tokens) and game.book.sentence_practised(tokens) and "?" not in game.book.understood(tokens).reading

func _memory_round(index: int, skip_lines: Array = []) -> Array:
	var candidates: Array = rules.memories[index].filter(func(row): return _safe_frame(row) and row[2] not in skip_lines)
	var row := _select(candidates)
	if row.is_empty(): return []
	return _gap(row)

func _gap(row: Array) -> Array:
	var hidden: Array = row[2].duplicate()
	hidden[hidden.find(row[0])] = "＿".repeat(String(row[0]).length())
	var gap: Dictionary = game.book.understood(hidden)
	return [row[0],row[1],[gap.line,gap.reading.replace("?","_")],"gap",row[2]]

func _order_round(index: int, skip_lines: Array = []) -> Array:
	var row := _select(rules.orders[index].filter(func(item): return _safe_frame(item) and item[2] not in skip_lines))
	if row.is_empty(): return []
	return _order(row)

func _order(row: Array) -> Array:
	return [row[0],row[1],row[2],"order",row[2],row[3] if row.size()>3 else []]

func _plan() -> Array:
	var plan: Array = []
	var used_lines: Array = []
	for index in 5:
		var item := _word_round(index,true)
		if not item.is_empty():
			plan.append(item if _practised_word(item[0]) else [item[0],item[1],[],"guided"])
	for tier in [1,2]:
		for index in 5:
			var item := _memory_round(index,used_lines) if tier==1 else _order_round(index,used_lines)
			if not item.is_empty():
				plan.append(item)
				used_lines.append(item[4])
	return plan

func start(host, done: Callable) -> void:
	game = host
	then = done
	replaying = game.book.file.get_value(SAVE,"complete",false)
	if replaying:
		# Old and new results stand; taking the new/repeat challenge is voluntary.
		if _plan().is_empty():
			game._note(REVEALED,rules.already_complete,then)
		else:
			_offer_frame(REVEALED,rules.already_complete)
			game._button("Resume review" if game.book.file.has_section(DRAFT) else "Try tower review",Rect2(118,286,166,33),_begin)
			game._button("Continue",Rect2(342,286,166,33),_leave,true)
		return
	_begin()

func _leave() -> void:
	var done:=then
	then=Callable()
	done.call()

func _begin() -> void:
	rounds = _plan()
	correct = 0
	var index := 0
	var file: ConfigFile = game.book.file
	if int(file.get_value(DRAFT,"version",0))==VERSION:
		var saved: Array = file.get_value(DRAFT,"questions",[])
		# Preserve the original ticket order even when yesterday's due words changed.
		# Wording isn't part of a learned skill. Keep the earned score and exact
		# bookmark, but refresh the display copy from the current authored row.
		var restored:Array=[]
		if saved.size()<=15:
			for old:Variant in saved:
				var current:=_restore_saved(old)
				if current.is_empty():break
				restored.append(current)
		if not saved.is_empty() and restored.size()==saved.size():
			rounds=restored
			index=clampi(int(file.get_value(DRAFT,"next",0)),0,rounds.size())
			correct=clampi(int(file.get_value(DRAFT,"correct",0)),0,index)
	if rounds.is_empty():
		game._note(SPEAKER,rules.empty,game.chapter.hud if game.chapter.active and game.chapter.stage==STAGE else then)
		return
	if index==rounds.size():
		_finish()
		return
	var description: String = rules.resume if index>0 else (rules.ready if _full() else rules.short)
	game._note(REVEALED if replaying else SPEAKER,rules.welcome if index==0 and not replaying else description,_round.bind(index))

func _restore_saved(item: Variant) -> Array:
	if not item is Array or item.size()<2 or not game.book.records.has(item[0]) or not game.book.words.has(item[0]): return []
	if item.size()==2 or (item.size()==4 and item[3]=="guided" and item[2]==[]):
		for pool:Array in rules.rounds:
			for row:Array in pool:
				if row[0]==item[0]: return row.duplicate(true) if item.size()==2 else [row[0],row[1],[],"guided"]
	elif item.size() in [5,6] and item[3] in ["order","gap"]:
		for pool:Array in (rules.orders if item[3]=="order" else rules.memories):
			for row:Array in pool:
				if row[0]!=item[0] or row[2]!=item[4] or not _safe_frame(row):continue
				var canonical:=_order(row) if item[3]=="order" else _gap(row)
				# Ignore ONLY the old display phrase, never tokens, gaps or alternatives.
				if item.slice(2)==canonical.slice(2):return canonical
	return []

func _full() -> bool:
	return rounds.size()==15 and not rounds.any(func(q): return q.size()>3 and q[3]=="guided")

func _bookmark(index: int) -> void:
	var file: ConfigFile = game.book.file
	file.set_value(DRAFT,"version",VERSION)
	file.set_value(DRAFT,"questions",rounds.duplicate(true))
	file.set_value(DRAFT,"next",index)
	file.set_value(DRAFT,"correct",correct)
	game.book.save()

func _round(index: int) -> void:
	if index==rounds.size():
		_finish()
		return
	_bookmark(index)
	var item: Array = rounds[index]
	# Connect only the current prompt. Store the score before saving its grade:
	# closing during a correction cannot grade an already-answered prompt twice.
	var mark := _answered.bind(index)
	var finish := func():
		if game.book.prompt_graded.is_connected(mark): game.book.prompt_graded.disconnect(mark)
		if int(game.book.file.get_value(DRAFT,"next",-1))==index: _bookmark(index+1) # correct hint: no independent mark
		if _full() and index+1 in [5,10]: _rest(index+1)
		else: _round(index+1)
	var ask := func():
		_play(item,"%d/%d · " % [index+1,rounds.size()],finish)
		game.book.prompt_graded.connect(mark)
	if item.size()>3 and item[3]=="guided":
		game._show_vocab_card(item[0],"Try it",ask)
	else: ask.call()

func _answered(id: int, independently_correct: bool, index: int) -> void:
	if id!=game.learning_prompt_id or int(game.book.file.get_value(DRAFT,"next",-1))!=index: return
	var item: Array = rounds[index]
	if independently_correct and not (item.size()>3 and item[3]=="guided"): correct += 1
	game.book.file.set_value(DRAFT,"next",index+1)
	game.book.file.set_value(DRAFT,"correct",correct)

func _play(item: Array, prefix: String, done: Callable) -> void:
	if item.size()>3 and item[3]=="order":
		game._bag_response_order(prefix+item[1],item[2],item[0],done,item[5])
	else:
		game._recall(item[0],prefix+item[1],done,item[2] if item.size()>2 else [])
		game.vocabulary_review.hint_pool = rules.hints.get(item[0],[])

func _rest(index: int) -> void:
	_offer_frame("%s · %d/15" % [SPEAKER,index],rules.breaks[0 if index==5 else 1])
	game._button("Rest here",Rect2(118,286,165,33),game.chapter.hud)
	game._button("Continue",Rect2(343,286,165,33),_round.bind(index),true)

func _finish() -> void:
	var section := REPLAY if replaying else SAVE
	var file: ConfigFile = game.book.file
	file.set_value(section,"complete",true)
	file.set_value(section,"correct",correct)
	file.set_value(section,"questions",rounds.size())
	file.set_value(section,"version",VERSION)
	file.set_value(section,"format","full" if _full() else "personal")
	if not replaying: file.set_value("moped_checkpoints",STAGE,true)
	if file.has_section(DRAFT): file.erase_section(DRAFT)
	game.book.save()
	var report := "%d/%d without hints. " % [correct,rounds.size()] if _full() else "Personal review: %d/%d without hints. " % [correct,rounds.size()]
	game._note(REVEALED,report+("Your first tower result is unchanged." if replaying else rules.complete),_leave)

func rehearse(host, level: int, done: Callable) -> void:
	game=host
	var info: Array=rules.coaches[level]
	var kind: int=info[2]
	var items: Array=[]
	for option in info[3]:
		var item: Array = []
		if kind==0:
			if not host.book.records.has(option) or not host.book.words.has(option): continue
			if rules.coach_words.has(option): item=[option,rules.coach_words[option]]
			else:
				for pool: Array in rules.rounds:
					for row: Array in pool:
						if row[0]==option: item=row
		else: item = _order_round(int(option)) if kind==2 else _memory_round(int(option))
		if not item.is_empty(): items.append(item)
	var invite: String=info[1]
	if items.is_empty() and kind>0:
		# No sentence practice on this save? Offer an actual familiar word, not an unseen rule.
		for i in 5:
			var word:=_word_round(i,true)
			if not word.is_empty():
				items.append(word)
				invite="We can go over a word from your notebook before you climb the next flight."
				break
	if items.is_empty():
		game._note(info[0],DialogueData.text_line("line/chapter_07_wuhan/wuhan_finale/rehearse/enjoy_the_climb_we_can_a8750471"),done)
		return
	_offer_frame(info[0],invite)
	game._button("Keep walking",Rect2(117,286,164,33),done,true)
	game._button("Practise together",Rect2(320,286,200,33),_practice_item.bind(info[0],items,0,done))

func _practice_item(speaker: String, items: Array, index: int, done: Callable) -> void:
	if index>=items.size():
		done.call()
		return
	var item: Array=items[index]
	var send := _play.bind(item,"",_practice_item.bind(speaker,items,index+1,done))
	if index==0:
		if item.size()<3:
			game._show_vocab_card(item[0],"Try it",send)
		else:
			var line: Dictionary=game.book.understood(item[4])
			game._clear()
			game._frame(speaker,DialogueData.text_line("line/chapter_07_wuhan/wuhan_finale/_practice_item/let_s_say_this_one_deb26d3d"))
			game._ruby(line.line,Rect2(95,237,450,44),20,13,line.reading)
			game._button("Try it",Rect2(389,290,155,33),send,true)
	elif item.size()<3 and not _practised_word(item[0]):
		game._show_vocab_card(item[0],"Try it",send)
	else: send.call()


# Leave the residents and skyline visible above the invitation.
func _offer_frame(speaker: String, text: String) -> void:
	game._clear()
	game._panel(Rect2(74,210,492,125))
	game._label(speaker,Rect2(89,216,462,18),12,game.MINT)
	game._label(text,Rect2(90,237,460,42),13)
