extends "res://tests/check.gd"
## The client's state after input that came at an awkward time, each case a bug found
## and fixed:
## 1. a double click on a board node leaves its card open, and on the date the report (the second
##    press shut them);
## 2. the mouse wheel over a policy's slider scrolls the card and changes no setting (it put a bill);
## 3. a card open while the window shrinks is placed inside the window again;
## 4. a sheet whose keyboard owner was freed while it was open still closes (a script error kept
##    it open: the question's sheet after election night was replaced);
## 5. the end of the term waits for election night to close (it replaced it unseen);
## 6. Parliament's tables built again after a game of another model keep no freed scale (an error each time);
## 7. a save loaded while a question is put closes that question, and the report of the game left
##    is gone (R opened it);
## 8. Undo of a change waiting takes away its year ahead (it stayed);
## 9. the end of the term's New game asks first about months not saved, as the Menu's does;
## 10. a press of Next month (a key, a click) while the engine is busy runs once it is free;
## 11. the board after a load is laid out as it was before the save (a policy introduced had
##    been fitted in among the others, and a load laid the board out afresh, so the nodes and
##    their names stood in other places). Six months run between, so the figures have changed
##    since the policy came in.
## 12. a press of Next month while the last month of the term runs does not run past the end of the
##    term.
## 13. a card opened from a Budget line starts below the strip.
## 14. a node pointed at while the effects table comes in shows its name and detail only (it added
##    "measuring its effects…").
## 15. Two new games with other seeds meet their chances in other months (seed 30 puts
##     the investor's question in month 3, seed 34 the floods' in month 2), and the same seed gives
##     the same game again;
## 16. a saved game, loaded, goes on month for month as the game it was saved from (its seed is in
##     the save: the scenario's is another);
## 17. a game built over several frames, as on a player's screen, has its board, its nodes and
##     their names where a game built at once has them, and so has one loaded over several frames;
## 18. the 2017 game's save, with its whole table of effects, is under SAVE_MOST and loads with it;
## 19. an area open while that game is loaded lights the statistics it lit before;
## 20. a 2017 game loaded once exit day has passed, with a policy the player brought in, has every node, name,
##    area and line where they stood before the save (the statistics on Brexit, off the board by then, kept no
##    room for their figures, and the rest was laid out otherwise).
## 21. the end of the term comes with the election that ends it, also one called early (it came three years after
##     it, in a month with no election).
## 22. a figure that only keeps to its course is not under "Most affected" while another has news, and one line is always left.
## 23. pledges renewed at an election called early are judged a parliament later, not at the election it came before.
## Run: godot --headless --path client --script res://tests/state_check.gd -- --scenario=models/uk/scenarios/2025.toml

const SAVE_MOST := 2000000  # bytes; it is about 1.65 million in the second month
const GAME_2017 := "models/uk2017/scenarios/2017_conservative.toml"

var _failed := false


func _initialize() -> void:
	await _open_game()
	root.size = Vector2i(1366, 768)  # after the first frames (a window made headless is 64 across until then)
	await _settle()
	main.save_path = ProjectSettings.globalize_path("user://state_check.psave")
	main.advance(1)
	await _settle()
	await _press_while_busy()
	await _press_at_term_end(300)
	await _card_below_strip()
	_no_measuring_words()
	_term_over()
	_most_affected()
	for case: Array in [[true, 38, 38, 60], [true, 0, 0, 60], [false, 61, 1, 61], [false, 38, 38, 38], [false, null, 0, 60], [false, null, 12, 12], [false, null, null, null]]:
		if main.months_to_judged(case[0], case[1], case[2], 60) != case[3]:
			_fail("23. pledges are judged in %s months, not %s: %s" % [main.months_to_judged(case[0], case[1], case[2], 60), case[3], case])
	await _double_click()
	await _wheel()
	await _undo()
	await _resize()
	await _freed_focus()
	await _term_after_election()
	await _term_new_game()
	await _load_during_question()
	await _scales()
	await _layout_after_load()
	await _seeds()
	await _in_steps()
	await _save_size()
	await _loaded_late()
	DirAccess.remove_absolute(main.save_path)
	if _failed:
		quit(1)
		return
	print("state: a press of Next month while the engine is busy is kept, and runs no month past the end of the term; the board is laid out the same after a load; a double click keeps a card and the report open; the wheel over a slider changes nothing; a card stays in a shrunk window; a sheet closes after its keyboard owner is freed; the end of the term waits for election night; Parliament keeps no freed scale; a load closes the question and the report of the game left; Undo takes the year ahead away; the end of the term asks before a game not saved is left; a card from a Budget line starts below the strip; a node pointed at says nothing of measuring; two seeds give two games and the same seed the same; a loaded game goes on as the game saved; a board laid out over several frames, for a new game or a load, stands as one laid out at once; the 2017 game's save is small, an area open over a load lights what it lit, and a game loaded after exit day has the board it was saved with")
	quit(0)


func _double_click() -> void:
	var key: String = main.board.keys_of("indicator")[0]
	var at: Vector2 = main.board.nodes[key]["pos"] + main.board.global_position
	await _point_and_click(at)
	await _point_and_click(at, true)
	await _settle()
	if not main.popup.is_open():
		_fail("1. a double click on %s shut the card the first click opened" % key)
	main.close_popup()
	await _settle()
	# The date, which opens the month's report: a double click leaves it open.
	if not main.report.has_report():
		main.report.set_report("A month", [])
	main.report.dismiss()
	var date: Control = main.get("_date")
	await _point_and_click(date.get_global_rect().get_center())
	await _point_and_click(date.get_global_rect().get_center(), true)
	await _settle()
	if not main.report.visible:
		_fail("1. a double click on the date shut the report the first click opened")
	main.report.dismiss()
	await _settle()


func _wheel() -> void:
	var key: String = main.board.policy_of("basic_rate")
	main.open_node(key)
	await _settle()
	var slider: HSlider = main.policy_card().find_child("slider_basic_rate", true, false)
	var before: float = slider.value
	var at := slider.get_global_rect().get_center()
	for i in 3:
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_DOWN
			e.pressed = pressed
			e.position = at
			e.global_position = at
			root.push_input(e)
		await process_frame
	await _settle()
	if not main.game.pending().is_empty() or not is_equal_approx(slider.value, before):
		_fail("2. the wheel over the basic rate's slider moved it to %s and put %s" % [slider.value, main.game.pending()])
		main.game.cancel_lever("basic_rate")
	main.close_popup()
	await _settle()


func _undo() -> void:
	main.type_lever("basic_rate", 25.0)
	await _settle()
	var card = main.policy_card()
	var waited := 0
	while card._year_rows.get_child_count() == 0 and waited < 100:
		await create_timer(0.05).timeout
		waited += 1
	if card._year_rows.get_child_count() == 0:
		_fail("8. no year ahead came for a change of the basic rate")
		return
	card.lever_cancelled.emit("basic_rate")
	await _settle()
	await create_timer(0.3).timeout
	await _settle()
	if card._year.visible:
		_fail("8. after Undo, \"In a year\" still shows the change withdrawn (%d rows)" % card._year_rows.get_child_count())
	main.close_popup()
	await _settle()


func _resize() -> void:
	root.size = Vector2i(1920, 1080)
	await _settle()
	var key := ""
	var best := 1e9
	for k in main.board.keys_of("indicator"):  # the node furthest left: its card opens on the right
		if float(main.board.nodes[k]["pos"].x) < best:
			best = float(main.board.nodes[k]["pos"].x)
			key = k
	main.open_node(key)
	await _settle()
	root.size = Vector2i(1280, 720)
	await _settle()
	await _frames(10)
	var card: Rect2 = main.popup.card.get_global_rect()
	if not Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(card):
		_fail("3. a card open as the window shrank to 1280x720 stands at %s" % card)
	main.close_popup()
	root.size = Vector2i(1366, 768)
	await _settle()


func _freed_focus() -> void:
	var holder := Button.new()
	holder.text = "x"
	main.add_child(holder)
	holder.grab_focus()
	var sheet = main._new_sheet("A sheet", 560.0)
	sheet.add_action("Done", sheet.close, true)
	sheet.open()
	await _frames(3)
	holder.free()
	sheet.close()
	await _frames(2)
	if sheet.visible:
		_fail("4. a sheet whose keyboard owner was freed stayed open after Close")
	sheet.queue_free()
	main._update_input()
	await _frames(2)


func _term_over() -> void:
	# Months 2 and 23 held an election, of the 61 the term was to have.
	var held := PackedFloat64Array()
	held.resize(61)
	held[1] = 1.0
	for case: Array in [[60, false], [61, true]]:
		if main.term_over(held, case[0], 61) != case[1]:
			_fail("21. with no election called early, the term is %sover after %d months" % ["not " if case[1] else "", case[0]])
	held[22] = 1.0
	for case: Array in [[2, false], [22, false], [23, true], [61, true]]:
		if main.term_over(held, case[0], 61) != case[1]:
			_fail("21. with an election in month 23, the term is %sover after %d months" % ["not " if case[1] else "", case[0]])
	# The 2025 game: the planned election is in month 55 of 60.
	held.fill(0.0)
	held[54] = 1.0
	for case: Array in [[55, false], [59, false], [60, true]]:
		if main.term_over(held, case[0], 60) != case[1]:
			_fail("21. with the planned election in month 55, the term is %sover after %d months" % ["not " if case[1] else "", case[0]])


func _most_affected() -> void:
	for case: Array in [[[[9.0, "news"], [1.4, "more"], [1.0, "rail journeys"], [0.6, "bills"]], ["news", "more"]],
			[[[1.0, "rail journeys"], [0.6, "bills"]], ["rail journeys"]],
			[[[5.0, "a"], [4.0, "b"], [3.0, "c"], [2.0, "d"], [1.5, "e"]], ["a", "b", "c", "d"]], [[], []]]:
		if main.most_affected(case[0]) != case[1]:
			_fail("22. \"Most affected\" has %s, not %s" % [main.most_affected(case[0]), case[1]])


func _term_after_election() -> void:
	var term_was: int = main.term
	main._show_dialog("Election night", "")
	await _frames(3)
	var night: Control = main._dialog
	main.term = main.game.steps_done()
	main._announce_term()
	await _frames(3)
	if not is_instance_valid(night) or not night.visible or main._dialog != night:
		_fail("5. the end of the term replaced election night before it was closed")
	else:
		night.close()
		await _frames(4)
		if main._dialog == null or not is_instance_valid(main._dialog) or str(main._dialog.title) != "End of term" or not main._dialog.visible:
			_fail("5. the end of the term did not come once election night closed")
	if is_instance_valid(main._dialog):
		main._dialog.close()
	main.term = term_was
	main.term_announced = false
	await _settle()


func _term_new_game() -> void:
	# 9. The end of the term's New game asks first about the months not saved, as the Menu's does.
	if not main.unsaved():
		_fail("9. the game has no months to save")
		return
	var term_was: int = main.term
	main.term = main.game.steps_done()
	main._announce_term()
	await _frames(3)
	var new_button: Button = main._dialog.find_child("new_game", true, false)
	new_button.pressed.emit()
	await _frames(3)
	if not main.started or not _is_up(main.leave_sheet):
		_fail("9. New game at the end of the term left a game with months not saved without asking")
		if not main.started:  # back into a game for the cases after
			main.start_screen.queue_free()
			main.start_screen = null
			main._behind_start_screen(false)
			main.start(main.scenario_path)
			await _settle()
			main.save_path = ProjectSettings.globalize_path("user://state_check.psave")
			main.advance(1)
			await _settle()
	else:
		(main.leave_sheet.find_child("stay", true, false) as Button).pressed.emit()
		await _frames(3)
	if is_instance_valid(main._dialog):
		main._dialog.close()
	main.term = term_was
	main.term_announced = false
	await _settle()


func _scales() -> void:
	# A game of a model whose Parliament has no table of groups or places (Valmora's), then the UK's.
	var base: String = main.find_folder("models")
	for path in ["valmora/scenarios/dock_strike.toml", "uk/scenarios/2025.toml"]:
		main.new_game()
		await _settle()
		main.start_screen.chosen.emit(base.path_join(path), PackedStringArray(), false, "")
		await _settle()
	main.set_text_size(1.15, false)
	await _settle()
	main.set_text_size(1.0, false)
	await _settle()
	var scales: Array = main.politics.get("_scales")
	var gone := scales.filter(func(c): return not is_instance_valid(c))
	if not gone.is_empty():
		_fail("6. Parliament keeps %d freed scales of %d after a game of another model" % [gone.size(), scales.size()])


func _load_during_question() -> void:
	main.save_game()
	await _settle()
	var n := 0
	while main.unanswered_dilemmas().is_empty() and n < 24:
		main.advance(1)
		await _settle()
		n += 1
	if main.dilemma_title() == "":
		_fail("7. no question was put in %d months" % n)
		return
	if not main.report.has_report():
		main.report.set_report("A month", [])
	main.load_game()
	await _settle()
	# A game just loaded has no month to save (the leave sheet counted them all).
	if main.unsaved():
		_fail("7. a game just loaded counts %d months as not saved" % (main.game.steps_done() - main._saved_at))
	if main.dilemma_title() != "" and main.unanswered_dilemmas().is_empty():
		_fail("7. the question '%s' stayed open over a loaded game that asks none" % main.dilemma_title())
	if main.report.has_report():
		_fail("7. the report of the game left (%s) can still be opened after a load" % main.report.title)


func _press_while_busy() -> void:
	var from: int = main.game.steps_done()
	main.advance(1)
	var busy: bool = main.game.is_busy()
	main._month_key()  # Space
	var button: Button = main._advance[0]
	await _point_and_click(button.global_position + button.size / 2.0)
	await _settle()
	await _frames(10)
	await _settle()
	if not main.unanswered_dilemmas().is_empty():
		print("state: case 10 not tested: a question was put")
		return
	if main.game.steps_done() != from + 3:
		_fail("10. three presses of Next month (the engine busy: %s) ran %d months" % [busy, main.game.steps_done() - from])


func _press_at_term_end(held: int) -> void:
	# The main thread is held before Space, so the engine has most often finished the month but
	# the month is not yet shown; on a slow machine the engine is still busy. Both must hold.
	# (One term end only: the cases after this one count on the month the game is in.)
	var term_was: int = main.term
	var from: int = main.game.steps_done()
	main.term = from + 1  # the month asked for ends the term
	main.advance(1)
	if held > 0:
		OS.delay_msec(held)
	main._month_key()
	await _settle()
	var shown: bool = _is_up(main._dialog) and str(main._dialog.title) == "End of term"
	if main.game.steps_done() != from + 1 or not (shown or not main.unanswered_dilemmas().is_empty()):
		_fail("12. a press while the term's last month ran (held %d ms): %d months ran, the end of the term shown %s" % [held, main.game.steps_done() - from, shown])
	if is_instance_valid(main._dialog):
		main._dialog.close()
	main.term = term_was
	main.term_announced = false
	await _settle()


func _no_measuring_words() -> void:
	var was: bool = main.board.measuring
	main.board.measuring = true
	for key in ["indicator:gdp", main.board.policy_of("basic_rate")]:
		var frame: Dictionary = main.board._label_frame(main.board.nodes[key], true)
		if str(frame["after"]) != "":
			_fail("14. %s pointed at while the effects come in adds '%s'" % [key, frame["after"]])
	main.board.measuring = was


func _card_below_strip() -> void:
	main.open_overlay("budget")
	await _frames(4)
	var line: Button = main.budget.find_child("line_income_tax_receipts", true, false)
	if line == null:
		var lines: Array = main.budget.find_children("line_*", "Button", true, false)
		line = lines[0] if not lines.is_empty() else null
	if line == null:
		_fail("13. the Budget has no line to open")
		return
	line.pressed.emit()
	await _settle()
	await _frames(20)  # the card grows open
	var card: Control = main.popup.card
	var strip_bottom: float = main.strip.get_global_rect().end.y
	if not main.popup.is_open() or card.get_global_rect().position.y < strip_bottom - 0.5:
		_fail("13. a card opened from a Budget line: open %s, its top at %.0f, the strip's bottom at %.0f" % [main.popup.is_open(), card.get_global_rect().position.y, strip_bottom])
	main.close_popup()
	main.close_overlay()
	await _settle()


func _layout_after_load() -> void:
	if main.introduce_policy("policy:ev_grant", 2500.0) == "":
		_fail("11. the grant for electric cars could not be introduced")
		return
	main.close_popup()
	main.advance(6)
	await _settle()
	await _frames(30)  # a glide, if any
	var before := _layout()
	main.save_game()
	await _settle()
	main.load_game()
	await _settle()
	await _frames(30)
	var after := _layout()
	var moved := PackedStringArray()
	for key in before:
		if str(before[key]) != str(after.get(key, "gone")):
			moved.append("%s %s / %s" % [key, before[key], after.get(key, "gone")])
	for key in after:
		if not before.has(key):
			moved.append(key + " new")
	if not moved.is_empty():
		_fail("11. after a load %d nodes or names stand elsewhere: %s" % [moved.size(), "; ".join(moved.slice(0, 4))])


## 15 and 16. A new game's seed.
func _seeds() -> void:
	var path: String = main.find_file("models/uk/scenarios/2025.toml")
	var a: Dictionary = await _seeded_game(path, 30, 4)
	var b: Dictionary = await _seeded_game(path, 34, 4)
	if a["asked"] == b["asked"] or a["asked"].is_empty() or b["asked"].is_empty():
		_fail("15. seeds 30 and 34 put their questions alike: %s / %s" % [a["asked"], b["asked"]])
	# 16. Seed 30's game saved in its first month, before its question; run to month 4, and loaded
	# and run to month 4 again. Both are the game seed 30 gave above (the scenario's seed puts no
	# question by then).
	main.start_from_screen(path, PackedStringArray(), false, "", 30)
	await _settle()
	main.save_path = ProjectSettings.globalize_path("user://state_check.psave")
	main.save_game()
	await _settle()
	var straight: Dictionary = {"asked": await _months(3), "hashes": main.game.hashes()}
	main.load_game()
	await _settle()
	if main.game.steps_done() != 1:
		_fail("16. the loaded game stands at month %d, not 1" % main.game.steps_done())
		return
	var loaded: Dictionary = {"asked": await _months(3), "hashes": main.game.hashes()}
	if straight["asked"] != a["asked"] or straight["hashes"] != a["hashes"]:
		_fail("15. seed 30 twice gave two games: %s / %s" % [a["asked"], straight["asked"]])
	if loaded["asked"] != straight["asked"] or loaded["hashes"] != straight["hashes"]:
		var at := 0
		var l: PackedStringArray = loaded["hashes"]
		var t: PackedStringArray = straight["hashes"]
		while at < mini(l.size(), t.size()) and l[at] == t[at]:
			at += 1
		_fail("16. the loaded game parts from the game saved at month %d: questions %s / %s" % [at + 1, loaded["asked"], straight["asked"]])


## 17. The 2017 game built at once and in steps, and loaded in steps.
func _in_steps() -> void:
	var stood := []
	for steps in [false, true]:
		main.in_steps = steps
		var before: int = main.board.layouts
		main.board._kept_for = ""  # laid out afresh, not taken from the game before
		main.start_from_screen(main.find_file(GAME_2017), PackedStringArray(), false)
		if not await _until(func() -> bool: return main.started and not (main._starting or main._board_waits or main.board.laying)):
			_fail("17. the game does not come up %s" % ("in steps" if steps else "at once"))
		await _settle()
		if main.board.layouts != before + 1:
			_fail("17. the board was laid out %d times" % (main.board.layouts - before))
		stood.append(_layout())
	# The game loaded in steps: the same board, taken as it was, and its figures.
	main.save_path = ProjectSettings.globalize_path("user://state_check.psave")
	main.save_game()
	await _settle()
	var laid: int = main.board.layouts
	var figures := _figures()
	var game: int = main._game_serial
	main.load_game()
	if not await _until(func() -> bool: return main._game_serial != game and not (main._starting or main.board.laying)):
		_fail("17. the game does not load in steps")
	await _settle()
	stood.append(_layout())
	if main.board.layouts != laid:
		_fail("17. a load in steps laid the board out afresh")
	if _figures() != figures:
		_fail("17. a load in steps shows other figures on the board")
	main.in_steps = false
	for i in [1, 2]:
		if stood[0].is_empty() or stood[0] != stood[i]:
			var other: Array = stood[0].keys().filter(func(key: String) -> bool: return stood[0][key] != stood[i].get(key))
			_fail("17. %s in steps, %d nodes or names stand elsewhere: %s" % [["built", "loaded"][i - 1], other.size(), other.slice(0, 5)])


## Every node's figure on the board, as its name or its tag gives it.
func _figures() -> Dictionary:
	var out := {}
	for key in main.board.nodes:
		out[key] = [main.board.nodes[key].get("value"), main.board.nodes[key].get("change")]
	return out


## 18. The size of the 2017 game's save, its table of effects done.
func _save_size() -> void:
	main.save_path = ProjectSettings.globalize_path("user://state_check.psave")
	main.advance(1)
	await _settle()
	# Until the engine says the table is done, however long this machine takes: the runner's own limit
	# ends a game that never does.
	main._want_effects()
	while main.effects_running or main._measured.is_empty() or not main._effects_timer.is_stopped():
		if main.failed:
			_fail("18. the game stopped before its table of effects was done")
			return
		await process_frame
	await _settle()
	var area: String = main.board.areas[0]["name"]
	main.board.open_the_area(area)
	var lit := _sorted(main.board.open_lit())
	main.board.close_area()
	var lines: int = main._measured.size()
	main.save_game()
	await _settle()
	var bytes := FileAccess.get_file_as_bytes(main.save_path).size()
	if bytes == 0 or bytes > SAVE_MOST:
		_fail("18. the save takes %d bytes, over %d" % [bytes, SAVE_MOST])
	var at: int = main.game.steps_done()
	if not await _load(at) or main._measured.size() != lines:
		_fail("18. the loaded game has %d lines of the table at month %d, not %d at %d" % [main._measured.size(), main.game.steps_done(), lines, at])
	main.board.open_the_area(area)
	await _load(at)
	if lit.is_empty() or _sorted(main.board.open_lit()) != lit:
		_fail("19. %s open over a load lights %s, not %s" % [area, _sorted(main.board.open_lit()), lit])


static func _sorted(keys: Array) -> Array:
	keys.sort()
	return keys


## A new game of `path` with `seed`, run to month `months` (each question answered with
## its first answer): the questions put, by month, and the months' hashes.
func _seeded_game(path: String, seed: int, months: int) -> Dictionary:
	main.start_from_screen(path, PackedStringArray(), false, "", seed)
	await _settle()
	var asked: Dictionary = await _months(months - main.game.steps_done())
	return {"asked": asked, "hashes": main.game.hashes()}


## Runs `n` months, answering every question put with its first answer; the questions put, by name
## and the month they were put in.
func _months(n: int) -> Dictionary:
	var asked := {}
	for i in n + 1:
		for d in main.unanswered_dilemmas():
			asked[str(d["name"])] = main.game.steps_done()
			main.answer_dilemma(str(d["name"]), 1)
		await _settle()
		if i == n:
			break
		main.advance(1)
		await _settle()
	return asked


## 20. The board of a game loaded after exit day, taken as it was and laid out afresh (as a page just opened does).
func _loaded_late() -> void:
	for seed in [1, 2, 3]:
		main.start_from_screen(main.find_file(GAME_2017), PackedStringArray(), false, "", seed, {"events_force_ending": 1, "side_swing": -0.4})
		await _settle()
		await _months(2)
		if main.introduce_policy("policy:ev_grant", 2500.0) == "":
			_fail("20. the grant for electric cars could not be introduced")
			return
		main.close_popup()
		main.board.close_area()
		await _months(23)
		main.report.dismiss()
		var gone: Array = main.board._over.keys()
		if gone.is_empty() or not main.board.nodes.has("policy:ev_grant"):
			_fail("20. at month %d no statistic is over, or the grant is not on the board" % main.game.steps_done())
			return
		var before := await _whole_board()
		main.save_game()
		await _settle()
		for afresh in [false, true]:
			if afresh:
				main.board._kept_for = ""
			var game: int = main._game_serial
			main.load_game()
			await _until(func() -> bool: return main._game_serial != game and not main.game.is_busy())
			await _settle()
			var after := await _whole_board()
			var other: Array = before.keys().filter(func(key: String) -> bool: return before[key] != after.get(key))
			if not other.is_empty() or before.size() != after.size():
				_fail("20. seed %d, loaded%s, %d of the board's parts stand elsewhere: %s" % [seed, " afresh" if afresh else "", other.size(), other.slice(0, 5)])


## Every node and name (_layout), the areas' names along the rim, and the lines a tax and a statistic show.
func _whole_board() -> Dictionary:
	var out := _layout()
	var board = main.board
	for a in board.areas:
		out["area " + str(a["name"])] = board._rim.slice(int(a["rim_from"]), int(a["rim_to"])).map(func(letter): return (letter[1] as Vector2).round())
	for key in ["policy:income_tax", "indicator:gdp"]:
		board.select(key)
		await _frames(4)
		for link in board._links:
			out["line %s to %s" % [link["from"], link["to"]]] = Array(link["points"]).map(func(at: Vector2) -> Vector2: return at.round())
		board.select("")
	return out


## Each node's place and size, and where its name stands, to the pixel.
func _layout() -> Dictionary:
	var out := {}
	var board = main.board
	for key in board.order:
		var n: Dictionary = board.nodes[key]
		out[key] = [(n["pos"] as Vector2).round(), roundf(float(n["r"])), (n.get("label_rect", Rect2()) as Rect2).position.round(), n.get("lines", PackedStringArray())]
	return out


func _fail(message: String) -> void:
	printerr("state check failed: " + message)
	_failed = true
