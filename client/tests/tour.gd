extends SceneTree
## Stage S20: a tour of the first ten minutes, for a person to look at, not a check. It plays a
## new game as a first-time player meets it and saves one numbered picture of the whole screen
## at each step, named for the step: the start screen; the United Kingdom started from it; the
## board at rest; the pointer on a policy, a statistic and
## a group of voters; income tax's popup, its basic rate raised three points; Add policy, one
## chosen, put to the Commons; a search; Next month, the month's report and a line of it opened;
## months run until a question is put, the question and the strip after it; a year in one go;
## Parliament and each of its folds, the pointer on the map; the Budget and a line of it; the
## key, the keys, the menu; a game saved and loaded. With --part=election, the scenario
## models/uk/scenarios/early_election.toml run to election night instead. A step that cannot be
## reached is photographed all the same, "MISSED" in its name, and the tour goes on; it ends
## with exit 0. Not in tools/check_client.py.
## Stage S20, beyond the first ten minutes: --part=term plays the UK's whole term briskly (each
## question its first answer, two or three changes a year, two policies brought in from Add
## policy and one repealed, a bill refused for want of capital), photographing a month's
## report, a situation's start, the board in years two, three and five, a statistic's long
## history and a compared series, a group's every section and a household, the Budget and
## Parliament late on, the election of 2029, the end of the term and what follows it.
## --part=hung: models/uk/scenarios/hung_parliament.toml, a change the Commons votes down.
## --part=other: a mod ticked on the start screen and its policy; Valmora, started by its path.
## --part=sizes: the board, a popup with a change waiting, Parliament and Add policy at the
## smallest window (1200x700) and at 2560x1440 (the screen must be at least that large).
## Stage S21: the first part photographs each of Parliament's sections by its tab; the sizes part
## gives each window the interface scale the game gives it (main.gd's _apply_scale, Automatic).
##
## Run with a display (on a server, under xvfb), and with no --scenario, so the start screen shows:
##   xvfb-run -a -s "-screen 0 2800x1600x24" $G --rendering-driver opengl3 --resolution 1440x900 \
##     --path client --script res://tests/tour.gd -- --shots=DIR [--w=1440 --h=900] \
##     [--part=election|term|hung|other|sizes]

var main: Control
var shots := ""
var part := "first"
var view := Vector2i(1440, 900)
var _n := 0
var _digits := 2  # a picture's number, in this many figures (the term takes more than 99)
var _missed := PackedStringArray()
## Stage S43.10: --part=2017, a first term of the 2017 game from the start screen. --side=conservative
## or labour; --wing=N (the row, from 0); --answers=first, careful or a seed for random answers;
## --ending=deal, no_deal or election (what the player aims at the crossroads); --months=N to stop early.
var side := "conservative"
var wing_row := 1
var answers := "careful"
var ending := "deal"
var months_most := 61
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
		elif arg.begins_with("--w="):
			view.x = int(arg.substr(4))
		elif arg.begins_with("--h="):
			view.y = int(arg.substr(4))
		elif arg.begins_with("--part="):
			part = arg.substr(7)
		elif arg.begins_with("--side="):
			side = arg.substr(7)
		elif arg.begins_with("--wing="):
			wing_row = int(arg.substr(7))
		elif arg.begins_with("--answers="):
			answers = arg.substr(10)
		elif arg.begins_with("--ending="):
			ending = arg.substr(9)
		elif arg.begins_with("--months="):
			months_most = int(arg.substr(9))
	if shots == "":
		shots = ProjectSettings.globalize_path("user://tour")
	DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(view)
	root.size = view
	root.content_scale_factor = 1.0
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	match part:
		"election":
			await _election()
		"term":
			await _term()
		"hung":
			await _hung()
		"other":
			await _other()
		"sizes":
			await _sizes()
		"2017":
			await _year_2017()
		_:
			await _first_minutes()
	# The effects table may still be running: let it end before quitting.
	var until := Time.get_ticks_msec() + 60000
	while main.effects_running and Time.get_ticks_msec() < until:
		await process_frame
	print("tour: %d pictures in %s at %dx%d%s" % [_n, shots, view.x, view.y,
		"" if _missed.is_empty() else "; missed: " + ", ".join(_missed)])
	quit(0)


# ---------------------------------------------------------------------------- the tour

func _first_minutes() -> void:
	# 1. The start screen, then the United Kingdom started from it.
	var screen = main.start_screen
	await _shot("start-screen", screen != null and screen.visible)
	if screen != null:
		for i in screen.scenarios.size():
			if str(screen.scenarios[i].get("title", "")).contains("United Kingdom"):
				screen._choice.select(i)
				screen._choice.item_selected.emit(i)
		await _frames(4)
		await _shot("start-screen-uk-chosen")
		screen._new.pressed.emit()
	else:
		main.start_from_screen(main.find_file("models/uk/scenarios/2025.toml"), PackedStringArray(), false)
	await _settle()
	# Stage S31: no guide: the board is at once in view.
	# 3. The board at rest.
	await _shot("board-at-rest", main.started)
	# 4. The pointer on a policy, a statistic and a group of voters.
	var board = main.board
	await _point_node("policy:income_tax", "pointer-on-policy-income-tax")
	await _point_node(_first(board, "indicator", "indicator:gdp"), "pointer-on-statistic")
	await _point_node(_first(board, "group", "group:pensioner"), "pointer-on-group")
	_pointer(Vector2(8, view.y - 8))
	board.set_hover("")
	await _frames(20)
	# 5. Income tax's popup; its basic rate up three points; the board behind it.
	await _click_node("policy:income_tax")
	await _open()
	await _shot("policy-popup-income-tax", main.policy_card() != null)
	var card = main.policy_card()
	var typed := false
	if card != null:
		var field: LineEdit = card.find_child("lever_basic_rate", true, false)
		var now := 20.0
		if field != null and field.text.strip_edges().trim_suffix("%").is_valid_float():
			now = float(field.text.strip_edges().trim_suffix("%"))
		main.type_lever("basic_rate", now + 3.0)
		typed = true
		await _year()
	await _shot("policy-popup-basic-rate-up-3", typed)
	main.close_popup()
	await _settle()
	await _frames(12)
	await _shot("board-with-change-waiting")
	# 6. Add policy; one chosen; its popup; put to the Commons.
	main._add_button.pressed.emit()
	await _open()
	await _shot("add-policy-open", main.add_sheet_open())
	var chosen := ""
	if main.add_sheet_open():
		for a in board.areas:
			var keys: PackedStringArray = board.available_in(str(a["name"]))
			if not keys.is_empty():
				main.add_list.show_area(str(a["name"]))
				await _frames(8)
				await _shot("add-policy-area-" + _slug(str(a["name"])))
				chosen = keys[0]
				break
	if chosen != "":
		main.add_list.chosen.emit(chosen)
		await _open()
		if main.policy_card() != null:
			await _year()
	await _shot("add-policy-chosen-popup", chosen != "" and main.policy_card() != null)
	var put := false
	card = main.policy_card()
	if card != null and card.put_button != null and not card.put_button.disabled:
		card.put_button.pressed.emit()
		put = true
		await _open()
	await _shot("add-policy-put-to-the-commons", put)
	main.close_popup()
	await _settle()
	await _shot("board-after-put")
	# 7. Search: "tax" typed, then Enter.
	main.search.grab_focus()
	main.search.type_query("tax")
	await _frames(12)
	await _shot("search-tax", not main.search.found.is_empty())
	_key(KEY_ENTER)
	await _open()
	if main.search.results.visible and main.search.has_focus():
		main.search.open_chosen()
		await _open()
	await _shot("search-tax-enter", main.popup.is_open() or main.overlay_open() != "")
	main.close_popup()
	main.close_overlay()
	main.search.clear_search()
	main.search.release_focus()
	await _settle()
	# 8. Next month: the board while it runs, then the report.
	main._advance[0].pressed.emit()
	await _frames(2)
	await RenderingServer.frame_post_draw
	await _shot("next-month-running", main.game.is_busy(), 0)
	await _settle()
	await _frames(20)
	await _shot("next-month-report", main.report.visible)
	# 9. A line of the report opened: a statistic's popup, its history and why it moved.
	var line := _report_line()
	if line != null:
		line.pressed.emit()
		await _open()
		await _wait(func() -> bool: return main.indicator_card() != null, 3000)
		await _frames(40)
	await _shot("report-line-opened", line != null and main.popup.is_open())
	if main.popup.is_open():
		for box in _fold_boxes(main.popup.card):
			await _unfold(box)
			await _frames(30)
			await _shot("report-line-popup-" + str(box.name).trim_prefix("fold_"))
	main.close_popup()
	await _settle()
	# 10. Months until a question is put; its sheet; after answering it, the strip.
	var asked := false
	for i in 24:
		if main.dilemma_title() != "":
			asked = true
			break
		if not main.unanswered_dilemmas().is_empty():
			main.ask_dilemma()
			await _open()
			asked = main.dilemma_title() != ""
			break
		main.advance(1)
		await _settle()
		await _frames(6)
	await _open()
	await _shot("question-put", asked)
	if asked:
		# The sheet's first answer button, pressed as a player would.
		var answer: Button = null
		var row = main.dilemma_dialog.get("_buttons")
		if row != null and row.get_child_count() > 0:
			answer = row.get_child(0) as Button
		if answer != null:
			answer.pressed.emit()
		else:
			main.answer_dilemma(str(main.unanswered_dilemmas()[0]["name"]), 1)
		await _settle()
		await _frames(10)
	await _shot("after-answer-strip", asked)
	main.report.dismiss()
	# 11. A year in one go: the report of several months.
	await _answer_all()
	main._advance[2].pressed.emit()
	await _settle()
	await _answer_all()
	await _frames(20)
	await _shot("year-report", main.report.visible)
	if main.dilemma_title() != "":
		await _answer_all()
	# 12. Parliament, each of its folds; the pointer on the map.
	main.report.dismiss()
	main._parliament_button.pressed.emit()
	await _open()
	await _shot("parliament-open", main.overlay_open() == "parliament")
	# Stage S21: each section by its tab, as the later parts do (its folds gave way to tabs, and
	# a section not chosen is hidden, so the folds in view were only the one open).
	await _parliament_tabs("parliament-")
	var mapped := false
	for tab in main._parliament_sheet.find_children("tab_*", "Button", true, false):
		if mapped or not (tab as Button).is_visible_in_tree():
			continue
		(tab as Button).pressed.emit()
		await _open()
		var map = main.politics.place_map
		if map != null and map.is_visible_in_tree():
			var at: Vector2 = map.point_in(0)
			if at.x >= 0.0:
				_pointer(map.get_global_transform() * at)
				await _frames(40)
				await _shot("parliament-pointer-on-map")
				mapped = true
	if not mapped:
		await _shot("parliament-pointer-on-map", false)
	main.close_overlay()
	await _settle()
	# 13. The Budget; a line of it opened.
	main.get_node("top_bar").find_child("open_budget", true, false).pressed.emit()
	await _open()
	await _shot("budget-open", main.overlay_open() == "budget")
	var budget_line: Button = null
	for b in main._budget_sheet.card.find_children("*", "Button", true, false):
		if (b as Button).theme_type_variation == "LinkRow" and (b as Button).is_visible_in_tree():
			budget_line = b
			break
	if budget_line != null:
		budget_line.pressed.emit()
		await _open()
		await _frames(30)
	await _shot("budget-line-opened", budget_line != null and main.popup.is_open())
	main.close_popup()
	main.close_overlay()
	await _settle()
	# 14. The key, the keys, the menu.
	main.get_node("top_bar").find_child("open_key", true, false).pressed.emit()
	await _open()
	await _shot("key", main._key_sheet != null and main._key_sheet.visible)
	if main._key_sheet != null:
		main._key_sheet.close()
	await _settle()
	main.menu_action("help")
	await _open()
	await _shot("keys", main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible)
	if main._dialog != null and is_instance_valid(main._dialog):
		main._dialog.close()
	await _settle()
	main._menu.show_popup()
	await _frames(12)
	await _shot("menu-open", main._menu.get_popup().visible)
	main._menu.get_popup().hide()
	await _frames(6)
	# 15. Saved and loaded from the menu (to a file of the tour's own).
	var kept_path: String = main.save_path
	main.save_path = ProjectSettings.globalize_path("user://tour_save.psave")
	main.menu_action("save")
	await _settle()
	await _frames(10)
	await _shot("saved", main.notice_text() != "" or main.strip.line_visible())
	main.menu_action("load")
	await _settle()
	await _frames(20)
	await _shot("loaded", main.started)
	await _frames(90)
	await _shot("loaded-later")
	DirAccess.remove_absolute(main.save_path)
	main.save_path = kept_path


## 16. The early election: months run to election night; its sheet; the screen after it.
func _election() -> void:
	var path: String = main.find_file("models/uk/scenarios/early_election.toml")
	var screen = main.start_screen
	if screen != null:
		screen.chosen.emit(path, PackedStringArray(), false, "")
	else:
		main.start_from_screen(path, PackedStringArray(), false)
	await _settle()
	await _frames(6)
	await _shot("election-board", main.started)
	var night := false
	for i in 18:
		if _election_open():
			night = true
			break
		await _answer_all()
		main.advance(1)
		await _settle()
		await _frames(8)
		if _election_open():
			night = true
			break
		if i % 3 == 2:
			await _shot("election-month-%d" % main.game.steps_done())
	await _open()
	await _shot("election-night", night)
	if night:
		var sheet = main._dialog
		var scroll: Array = sheet.find_children("*", "ScrollContainer", true, false)
		if not scroll.is_empty():
			(scroll[0] as ScrollContainer).scroll_vertical = 100000
			await _frames(10)
			await _shot("election-night-scrolled")
		sheet.close()
		await _settle()
		await _frames(20)
	await _shot("after-election-night", night)
	if night:
		await _answer_all()
		main.advance(1)
		await _settle()
		await _frames(20)
		await _shot("month-after-election")


## Stage S43.10: --part=2017. A first term of the 2017 game as a player meets it: the start screen,
## the side and its wings, the pledges, election night, then every month to the end of the term (or
## --months): each question's sheet before and after the answer, the month's report after an
## answer, the exit clock's card now and then, each Brexit ending's card, every election night and
## the end of the term.
func _year_2017() -> void:
	_digits = 3
	if answers.is_valid_int():
		_rng.seed = int(answers)
	var screen = main.start_screen
	await _shot("start", screen != null)
	if screen == null:
		return
	var found := false
	for k in screen._choice.item_count:
		if screen._choice.get_item_text(k).contains("Conservative" if side == "conservative" else "Labour"):
			screen._choice.select(k)
			screen._choice.item_selected.emit(k)
			found = true
	await _frames(10)
	await _shot("start-side", found)
	screen.choose_wing(wing_row)
	await _frames(10)
	await _shot("start-wing")
	main.pledges_in_scripts = true
	screen._new.pressed.emit()
	await _settle()
	await _wait(func() -> bool: return main.pledge_sheet != null and is_instance_valid(main.pledge_sheet) and main.pledge_sheet.visible, 30000)
	var sheet_up: bool = main.pledge_sheet != null and is_instance_valid(main.pledge_sheet)
	await _wait(func() -> bool: return false, 3000)  # the rows' forecasts
	await _shot("pledges", sheet_up)
	if sheet_up:
		var offered: Array = main.offered_pledges()
		for p in offered.slice(0, 3):
			main.pledge_choice.pick(str(p["row"]))
		await _frames(6)
		await _shot("pledges-picked")
		(main.pledge_sheet.find_child("make_pledges", true, false) as Button).pressed.emit()
		await _settle()
		await _wait(func() -> bool: return main.game.steps_done() >= 1 and main.pledge_sheet == null, 60000)
	await _settle()
	await _shot("board-start")
	# The Credits sheet, with the note on who in the game is real.
	main._show_dialog("Credits", main.CREDITS % main.map_credit())
	await _frames(10)
	await _shot("credits")
	if main._dialog != null and is_instance_valid(main._dialog):
		main._dialog.close()
	await _settle()
	var stage := 0
	var guard := 0
	while main.started and int(main.game.steps_done()) < months_most and not main.lost and guard < 90:
		guard += 1
		var month: int = main.game.steps_done()
		var when := _when(month)
		var asked := await _ask_and_answer(when)
		if month in [3, 13, 19] or (month > 19 and int(main.game.latest("events_brexit_stage")) == 0 and month % 4 == 0):
			main.open_situation("events_exit_clock")
			await _open()
			await _shot("clock-" + when, main.popup.is_open())
			main.close_popup()
			await _settle()
		if main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
			main._dialog.close()
			await _settle()
		main.advance(1)
		await _settle()
		await _frames(8)
		var now_when := _when(int(main.game.steps_done()))
		if _election_open():
			await _shot("election-night-" + now_when)
			await _scroll_dialog("election-night-scrolled-" + now_when)
			if main.lost:
				await _shot("election-lost-" + now_when)
				break
			main._dialog.close()
			await _settle()
			await _frames(10)
			if month >= int(main.term) - 2:
				break
		if main.report.visible and (asked or month < 3 or month % 6 == 0 or main.game.latest("events_passed_now") or main.game.latest("events_lost_now")):
			await _shot("report-" + now_when)
			await _scroll_report("report-scrolled-" + now_when)
		var now_stage := int(main.game.latest("events_brexit_stage"))
		if now_stage != stage:
			stage = now_stage
			var ended := {1: "events_left_deal", 2: "events_left_no_deal", 4: "events_stayed"}
			if ended.has(stage):
				main.report.dismiss()
				main.open_situation(str(ended[stage]))
				await _open()
				await _shot("ending-" + str(ended[stage]).trim_prefix("events_") + "-" + now_when, main.popup.is_open())
				main.close_popup()
				await _settle()
		main.report.dismiss()
		await _frames(4)
	print("tour 2017: month %d, lost %s, brexit stage %s, governs %s, approval %s" % [main.game.steps_done(), main.lost,
		main.game.latest("events_brexit_stage"), main.game.latest("player_governs"), main.game.latest("government_support")])
	await _wait(func() -> bool: return _dialog_titled("End of term"), 3000)
	if _dialog_titled("End of term"):
		await _open()
		await _shot("term-end")
		await _scroll_dialog("term-end-scrolled")
	await _shot("board-last")


func _when(month: int) -> String:
	return "%d-%02d" % [2017 + (month + 4) / 12, (month + 4) % 12 + 1]


## Each question waiting: its sheet once its figures are in, the answer chosen, the sheet answered.
func _ask_and_answer(when: String) -> bool:
	var asked := false
	for i in 4:
		var waiting: Array = main.unanswered_dilemmas()
		if waiting.is_empty():
			break
		var d: Dictionary = waiting[0]
		var name := str(d["name"])
		main.ask_dilemma()
		await _settle()
		await _wait(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60000)
		await _open()
		await _shot("q-%s-%s" % [when, name.trim_prefix("events_")])
		var k := _pick(name, (d["options"] as Array).size())
		print("tour 2017: %s %s answer %d" % [when, name, k])
		main.answer_dilemma(name, k)
		await _settle()
		await _frames(8)
		if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
			await _shot("a-%s-%s" % [when, name.trim_prefix("events_")])
			main.dilemma_dialog.close()
			await _settle()
		asked = true
	return asked


## The answer a player of --answers would give: the first; one at random; or, played with care,
## the answer that gives the deal its best count (or, aiming at no deal, its worst), and otherwise
## a middle answer. An answer that costs more capital than there is cannot be given.
const CAREFUL := {"events_supply_dup": 1, "events_supply_partners": 1, "events_cladding": 1, "events_credit_wait": 2,
	"events_contractor": 1, "events_nhs_birthday": 2, "events_building_safety": 2, "events_budget_2018": 1,
	"events_conference": 2, "events_winter": 1, "events_rail_strikes": 2, "events_net_zero": 2,
	"events_future_talks": 2, "events_repair_talks": 2, "events_transition_ends": 2}


func _pick(name: String, count: int) -> int:
	var k := 1
	if answers.is_valid_int():
		k = _rng.randi_range(1, count)
	elif answers == "careful":
		k = int(CAREFUL.get(name, 1))
		var counts := []
		for j in range(1, count + 1):
			var v: Variant = main.game.latest("%s_majority_%d" % [name, j])
			counts.append(float(v) if v != null else 0.0)
		match name:
			"events_deal_vote":
				k = 4
				for j in 3:
					if counts[j] > 0.0 and ending == "deal":
						k = j + 1
						break
			"events_crossroads", "events_deadline":
				k = {"no_deal": 4, "election": 3}.get(ending, 1 if counts[0] > 0.0 else 2)
			"events_talks_open", "events_money_border", "events_transition", "events_final_text":
				if main.game.latest(name + "_majority_1") != null:
					var best := 0
					for j in count:
						if (counts[j] > counts[best]) if ending == "deal" else (counts[j] < counts[best]):
							best = j
					k = best + 1
	while k > 1 and k - 1 < main.answer_buttons.size() and (main.answer_buttons[k - 1] as Button).disabled:
		k -= 1
	return k


func _scroll_report(name: String) -> void:
	var scroll: Array = main.report.find_children("*", "ScrollContainer", true, false)
	if scroll.is_empty():
		return
	var box := scroll[0] as ScrollContainer
	if box.get_v_scroll_bar().max_value <= box.size.y + 1.0:
		return
	box.scroll_vertical = 100000
	await _frames(10)
	await _shot(name)


## Stage S20: the decisions of --part=term, by the months run when they are made: ["type",
## lever, value in the lever's own terms], ["scale", lever, factor] (a money lever times
## factor), ["bring_in"] (the next policy, through Add policy), ["repeal"] (the first brought
## in), ["short"] (a bill asked for beyond the capital, after a cheap one).
const TERM_PLAN := {
	1: [["type", "basic_rate", 21.0], ["scale", "spending_health", 1.03], ["bring_in"]],
	3: [["short"]],
	13: [["type", "fuel_duty", 57.95], ["scale", "spending_defence", 1.05], ["bring_in"]],
	25: [["type", "personal_allowance", 13000.0], ["scale", "benefits_bill", 1.03]],
	37: [["repeal"], ["scale", "spending_health", 1.03]],
	49: [["type", "vat_rate", 19.0], ["type", "personal_allowance", 13500.0]],
}
## Policies brought in first, where they are not in force (they pass in the full-term check).
const BRING_IN := ["policy:ev_grant", "policy:insulation_programme", "policy:social_housing"]

var _brought: PackedStringArray = []
var _situations_seen := {}
var _most_flags := 2


## 17. A whole term of the UK, played briskly.
func _term() -> void:
	_digits = 3
	await _begin("models/uk/scenarios/2025.toml")
	await _shot("term-board-start", main.started)
	var reported := false
	var refused_shot := false
	var guard := 0
	while main.started and main.game.steps_done() < main.term and not main.lost and guard < 90:
		guard += 1
		var month: int = main.game.steps_done()
		var short := false
		for action in TERM_PLAN.get(month, []):
			match str(action[0]):
				"type":
					main.type_lever(action[1], action[2])
				"scale":
					main.type_lever(action[1], float(main.game.latest(action[1])) / main.fmt.minor * float(action[2]))
				"bring_in":
					var key := await _bring_in(not _brought.is_empty())
					if key != "":
						_brought.append(key)
				"repeal":
					if not _brought.is_empty():
						main.repeal_policy(_brought[0])
						await _open()
						await _shot("term-repeal-waiting", main.policy_card() != null)
				"short":
					short = await _ask_beyond_capital()
			await _settle()
			main.close_popup()
		if not TERM_PLAN.get(month, []).is_empty():
			await _frames(10)
			await _shot("term-month-%d-changes-waiting" % month)
		await _run_month()
		var now: int = main.game.steps_done()
		# The first report with bills passed in it; the one with a bill refused.
		if not reported and month == 1:
			reported = true
			await _shot("term-report-bills-passed", main.report.visible and _report_says(": passed"))
		if short and not refused_shot:
			refused_shot = true
			await _shot("term-report-bill-refused", main.report.visible and _report_says("refused"))
		await _watch_strip()
		if _election_open():
			await _shot("term-election-night", true)
			await _scroll_dialog("term-election-night-scrolled")
			var lost: bool = main.lost
			if lost:
				await _shot("term-election-lost-offers")
				break
			main._dialog.close()
			await _settle()
			await _frames(20)
			await _shot("term-after-election-night")
		main.report.dismiss()
		await _frames(6)
		match now:
			13, 25, 49:
				await _shot("term-board-year-%d" % (now / 12 + 1))
			40:
				await _statistic_tour()
			42:
				await _group_tour()
			52:
				await _late_sheets()
	if main.lost:
		await _shot("term-lost-board")
		return
	# The end of the term: its sheet, then what the game offers after it.
	await _wait(func() -> bool: return _dialog_titled("End of term"), 3000)
	await _open()
	var ended := _dialog_titled("End of term")
	await _shot("term-end-sheet", ended)
	if ended:
		await _scroll_dialog("term-end-sheet-scrolled")
		main._dialog.close()
		await _settle()
		await _frames(20)
	await _shot("term-after-end-board")
	main._menu.show_popup()
	await _frames(12)
	await _shot("term-after-end-menu", main._menu.get_popup().visible)
	main._menu.get_popup().hide()
	await _frames(6)
	var before: int = main.game.steps_done()
	await _run_month()
	await _shot("term-after-end-next-month", main.game.steps_done() > before)


## One month run, every question waiting answered with its first answer, before and after.
func _run_month() -> void:
	await _answer_all()
	if main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
		main._dialog.close()
		await _settle()
	main.advance(1)
	await _settle()
	await _frames(8)
	await _answer_all()
	await _frames(6)


## Brings a policy in through Add policy as a player would: the sheet, its area, the policy,
## its popup, "Put to the Commons". Returns its key, or "". `quiet`: no pictures.
func _bring_in(quiet: bool) -> String:
	main._add_button.pressed.emit()
	await _open()
	var chosen := ""
	var area := ""
	for want in BRING_IN:
		for a in main.board.areas:
			if chosen == "" and main.board.available_in(str(a["name"])).has(want):
				chosen = want
				area = str(a["name"])
	for a in main.board.areas:
		var keys: PackedStringArray = main.board.available_in(str(a["name"]))
		if chosen == "" and not keys.is_empty():
			chosen = keys[0]
			area = str(a["name"])
	if chosen == "" or not main.add_sheet_open():
		main.close_overlay()
		await _shot("term-bring-in", false)
		return ""
	main.add_list.show_area(area)
	await _frames(8)
	if not quiet:
		await _shot("term-add-policy-" + _slug(area))
	main.add_list.chosen.emit(chosen)
	await _open()
	await _year()
	var card = main.policy_card()
	if card == null or card.put_button == null or card.put_button.disabled:
		await _shot("term-bring-in-" + _slug(chosen), false)
		main.close_popup()
		return ""
	card.put_button.pressed.emit()
	await _open()
	if not quiet:
		await _shot("term-put-to-the-commons-" + _slug(chosen.trim_prefix("policy:")))
	main.close_popup()
	await _settle()
	return chosen


## A cheap bill, then one dearer than the capital left (VAT at 35%); the popup as it warns.
## Taken back, unasked, when the capital would cover it after all. True when it stands.
func _ask_beyond_capital() -> bool:
	main.type_lever("corporation_tax_rate", 24.0)
	await _settle()
	main.type_lever("vat_rate", 35.0)
	await _settle()
	await _year()
	var short: bool = main._capital_short
	await _shot("term-capital-short-popup", short)
	if not short:
		main.type_lever("vat_rate", 20.0)
		await _settle()
	main.close_popup()
	await _settle()
	return short


func _report_says(words: String) -> bool:
	return Array(main.report.lines_shown).any(func(l): return str(l).contains(words))


## A situation's start (the strip, the flag on its node, its popup), twice at most; the strip
## each time it holds more flags than it has yet (from three).
func _watch_strip() -> void:
	var flags: Array = main.strip.flags
	for flag in flags:
		var key := str(flag.get("key", ""))
		if not key.begins_with("situation_") or _situations_seen.has(key):
			continue
		_situations_seen[key] = true
		if _situations_seen.size() > 2:
			continue
		var slug := _slug(str(flag.get("name", key)))
		await _shot("term-situation-began-%s-report" % slug, main.report.visible)
		main.report.dismiss()
		await _frames(10)
		await _shot("term-situation-began-%s-board" % slug)
		main.open_situation(str(flag.get("name", "")))
		await _open()
		await _frames(20)
		await _shot("term-situation-%s-popup" % slug, main.popup.is_open())
		main.close_popup()
		await _settle()
	if flags.size() > _most_flags:
		_most_flags = flags.size()
		main.report.dismiss()
		await _frames(6)
		await _shot("term-strip-%d-flags" % flags.size())


## A statistic's popup late in the term: its folds; a second series compared.
func _statistic_tour() -> void:
	var key := _first(main.board, "indicator", "indicator:gdp")
	main.open_node(key)
	await _open()
	await _frames(30)
	await _shot("term-statistic-popup", main.indicator_card() != null)
	var card = main.indicator_card()
	if card == null:
		return
	var compare: OptionButton = card._compare
	var compared := compare != null and compare.visible and compare.item_count > 1
	if compared:
		compare.select(1)
		compare.item_selected.emit(1)
		await _frames(30)
	await _shot("term-statistic-compared", compared)
	for box in _fold_boxes(main.popup.card):
		await _unfold(box)
		await _frames(30)
		await _shot("term-statistic-" + str(box.name).trim_prefix("fold_"))
	main.close_popup()
	await _settle()


## A group's popup: each section; one of its households.
func _group_tour() -> void:
	var key := _first(main.board, "group", "group:pensioner")
	main.open_node(key)
	await _open()
	var card = main.group_card()
	await _shot("term-group-popup", card != null)
	if card == null:
		return
	await _wait(func() -> bool: return not card.records.is_empty(), 20000)
	await _frames(10)
	for box in _fold_boxes(main.popup.card):
		await _unfold(box)
		await _frames(20)
		var wanted: Control = box
		main.popup.get_viewport().gui_release_focus()
		for scroll in main.popup.card.find_children("*", "ScrollContainer", true, false):
			(scroll as ScrollContainer).ensure_control_visible(wanted)
		await _frames(10)
		await _shot("term-group-" + str(box.name).trim_prefix("fold_"))
	var opened: bool = not card.records.is_empty()
	if opened:
		card.household_opened.emit(card.records[0])
		await _open()
		await _frames(20)
	await _shot("term-group-household-opened", opened and main.popup_kind() == "household")
	main.close_popup()
	await _settle()


## The Budget and Parliament late in the term, each section.
func _late_sheets() -> void:
	main.open_overlay("budget")
	await _open()
	await _shot("term-budget-late", main.overlay_open() == "budget")
	for scroll in main._budget_sheet.find_children("*", "ScrollContainer", true, false):
		(scroll as ScrollContainer).scroll_vertical = 100000
	await _frames(10)
	await _shot("term-budget-late-scrolled")
	main.close_overlay()
	await _settle()
	main.open_overlay("parliament")
	await _open()
	await _shot("term-parliament-late", main.overlay_open() == "parliament")
	await _parliament_tabs("term-parliament-late-")
	main.close_overlay()
	await _settle()


## Stage S20: each of Parliament's sections, by its tab (a section not chosen is hidden, so
## the folds in view are only the one open).
func _parliament_tabs(prefix: String) -> void:
	var tabs: Array = main._parliament_sheet.find_children("tab_*", "Button", true, false)
	for tab in tabs.filter(func(t): return (t as Button).is_visible_in_tree()):
		(tab as Button).pressed.emit()
		await _open()
		await _shot(prefix + str(tab.name).trim_prefix("tab_"))
	if tabs.is_empty():
		await _shot(prefix + "tabs", false)


func _dialog_titled(words: String) -> bool:
	return main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible \
		and str(main._dialog.title).begins_with(words)


func _scroll_dialog(name: String) -> void:
	if main._dialog == null or not is_instance_valid(main._dialog):
		return
	var scroll: Array = main._dialog.find_children("*", "ScrollContainer", true, false)
	if scroll.is_empty():
		return
	(scroll[0] as ScrollContainer).scroll_vertical = 100000
	await _frames(10)
	await _shot(name)


## Starts a scenario from the start screen (straight away without one).
func _begin(scenario: String, mods := PackedStringArray(), language := "") -> void:
	var path: String = main.find_file(scenario)
	var screen = main.start_screen
	if screen != null:
		screen.chosen.emit(path, mods, false, language)
	else:
		main.start_from_screen(path, mods, false, language)
	await _settle()
	await _skip_guide()


func _skip_guide() -> void:  # Stage S31: the guide is gone; only a short wait is left
	await _frames(6)


## 18. A hung parliament: a change the Commons will vote down; the month after; Parliament.
func _hung() -> void:
	await _begin("models/uk/scenarios/hung_parliament.toml")
	await _shot("hung-board", main.started)
	for i in 4:
		if main.game.steps_done() >= 2 and not _election_open():
			break
		if _election_open():
			await _shot("hung-election-night")
			main._dialog.close()
			await _settle()
			continue
		await _run_month()
	await _frames(10)
	await _shot("hung-board-after-election", not main.lost)
	main.close_popup()
	main.report.dismiss()
	await _click_node(main.board.policy_of("basic_rate"))
	await _open()
	main.type_lever("basic_rate", 21.0)
	await _settle()
	await _year()
	var card = main.policy_card()
	await _shot("hung-popup-vote-down-waiting", card != null and card._rows.has("basic_rate"))
	main.close_popup()
	await _settle()
	await _frames(10)
	await _shot("hung-board-change-waiting")
	await _run_month()
	await _shot("hung-report-voted-down", main.report.visible and _report_says("voted down"))
	main.report.dismiss()
	main.open_node(main.board.policy_of("basic_rate"))
	await _open()
	await _frames(20)
	await _shot("hung-popup-after-vote", main.policy_card() != null)
	main.close_popup()
	await _settle()
	main.open_overlay("parliament")
	await _open()
	await _shot("hung-parliament", main.overlay_open() == "parliament")
	await _parliament_tabs("hung-parliament-")
	main.close_overlay()
	await _settle()


## 19. A mod from the start screen; the other country (Valmora, by its path; stage S32).
func _other() -> void:
	var screen = main.start_screen
	await _shot("other-start-screen", screen != null and screen.visible)
	if screen == null:
		return
	_choose(screen, "United Kingdom")
	var ticked: bool = screen.tick("dog_licence")
	await _frames(6)
	await _shot("other-start-mod-ticked", ticked)
	screen._new.pressed.emit()
	await _settle()
	await _skip_guide()
	await _shot("other-mod-board", main.started)
	# The mod's policy: on the board, in Add policy, its popup.
	var key: String = main.board.policy_of("dog_licence_fee")
	var waiting := ""
	for k in main.board.available:
		if Array(main.board.available[k].get("levers", [])).has("dog_licence_fee"):
			waiting = k
	if key != "":
		await _point_node(key, "other-mod-pointer-on-policy")
	else:
		await _shot("other-mod-pointer-on-policy", false)
	main._add_button.pressed.emit()
	await _open()
	var listed := false
	for a in main.board.areas:
		if waiting != "" and main.board.available_in(str(a["name"])).has(waiting):
			main.add_list.show_area(str(a["name"]))
			listed = true
	await _frames(8)
	await _shot("other-mod-in-add-policy", listed)
	main.close_overlay()
	await _settle()
	var opened: String = key if key != "" else waiting
	if opened != "":
		main.open_node(opened)
		await _open()
		await _year()
	await _shot("other-mod-policy-popup", main.policy_card() != null)
	main.close_popup()
	await _settle()
	# Valmora, in the model's own words. Stage S32: Valmora is not on the start screen; it is
	# started by its path, as the checks start it.
	main.new_game()
	await _frames(10)
	screen = main.start_screen
	if screen == null:
		_missed.append("other-start-screen")
		return
	screen.chosen.emit(main.find_file("models/valmora/scenarios/term.toml"), PackedStringArray(), false, "")
	await _settle()
	await _skip_guide()
	await _shot("valmora-board", main.started)
	var policy := _first(main.board, "policy", main.board.policy_of("basic_rate"))
	main.open_node(policy)
	await _open()
	await _year()
	await _shot("valmora-policy-popup", main.policy_card() != null)
	if main.board_levers().has("basic_rate"):
		main.type_lever("basic_rate", float(main.game.latest("basic_rate")) * 100.0 + 2.0)
		await _settle()
		await _year()
		await _shot("valmora-policy-change-waiting", main.policy_card() != null)
	main.close_popup()
	await _settle()
	var statistic := _first(main.board, "indicator", "indicator:gdp")
	main.open_node(statistic)
	await _open()
	await _frames(30)
	await _shot("valmora-statistic-popup", main.indicator_card() != null)
	main.close_popup()
	await _settle()
	main.advance(1)
	await _settle()
	await _frames(20)
	await _shot("valmora-month-report", main.report.visible)
	main.report.dismiss()
	var asked := false
	for i in 24:
		if not main.unanswered_dilemmas().is_empty():
			main.ask_dilemma()
			await _open()
			asked = main.dilemma_title() != ""
			break
		main.advance(1)
		await _settle()
		await _frames(4)
	await _open()
	await _shot("valmora-question", asked)
	await _answer_all()
	main.report.dismiss()
	await _frames(10)
	await _shot("valmora-board-month-%d" % main.game.steps_done())
	main.open_overlay("budget")
	await _open()
	await _shot("valmora-budget", main.overlay_open() == "budget")
	main.close_overlay()
	await _settle()


## Picks the start screen's scenario whose title has `words`, as a player would.
func _choose(screen, words: String) -> bool:
	for i in screen.scenarios.size():
		if str(screen.scenarios[i].get("title", "")).contains(words):
			screen._choice.select(i)
			screen._choice.item_selected.emit(i)
			return true
	return false


## 20. The smallest window the project allows, and a large one.
func _sizes() -> void:
	await _begin("models/uk/scenarios/2025.toml")
	var smallest := Vector2i(int(ProjectSettings.get_setting("display/window/size/min_width", 1200)), 700)
	for size in [smallest, Vector2i(2560, 1440)]:
		view = size
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_size(view)
		root.size = view
		await _frames(10)
		# Stage S21: the interface's scale as the game sets it for a window of this height when
		# the player has chosen none (main.gd's own rule: 1.5 for 1440 pixels), so the pictures
		# show what that player sees; setting the window from here does not run it.
		main._apply_scale(0.0)
		await _frames(30)
		await _settle()
		var tag := "%dx%d" % [view.x, view.y]
		main.close_popup()
		main.report.dismiss()
		await _frames(20)
		await _shot(tag + "-board")
		await _click_node("policy:income_tax")
		await _open()
		main.type_lever("basic_rate", 22.0)
		await _settle()
		await _year()
		await _shot(tag + "-policy-popup-change-waiting", main.policy_card() != null)
		main.type_lever("basic_rate", 20.0)
		await _settle()
		main.close_popup()
		await _settle()
		main.open_overlay("parliament")
		await _open()
		await _shot(tag + "-parliament", main.overlay_open() == "parliament")
		main.close_overlay()
		await _settle()
		main._add_button.pressed.emit()
		await _open()
		var shown := false
		for a in main.board.areas:
			if not shown and not main.board.available_in(str(a["name"])).is_empty():
				main.add_list.show_area(str(a["name"]))
				shown = true
		await _frames(8)
		await _shot(tag + "-add-policy", main.add_sheet_open())
		main.close_overlay()
		await _settle()


func _election_open() -> bool:
	return main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible \
		and str(main._dialog.title).begins_with("Election night")


## Answers every question waiting, with its first answer, so a run of months is not held up.
func _answer_all() -> void:
	for i in 6:
		var waiting: Array = main.unanswered_dilemmas()
		if waiting.is_empty():
			break
		main.answer_dilemma(str(waiting[0]["name"]), 1)
		await _settle()
	await _frames(4)


# ---------------------------------------------------------------------------- the pointer

func _point_node(key: String, name: String) -> void:
	var rect: Rect2 = main._node_rect(key) if main.board.nodes.has(key) else Rect2()
	if rect.size.x <= 0.0:
		await _shot(name, false)
		return
	_pointer(rect.get_center())
	await _frames(2)
	if main.board.hover != key:
		main.hover(key)  # the pointer's event did not reach the board: as the pointer would
	# Long enough for a tooltip to come up and the links to settle (not a fixed wait alone:
	# the hover is checked above).
	await _wait(func() -> bool: return false, 1400)
	await _shot(name, main.board.hover == key)


func _click_node(key: String) -> void:
	var rect: Rect2 = main._node_rect(key)
	if rect.size.x > 0.0:
		var at := rect.get_center()
		_pointer(at)
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = at
			click.global_position = at
			root.push_input(click)
		await _frames(4)
	if not main.popup.is_open():
		main.open_node(key)


func _pointer(at: Vector2) -> void:
	if DisplayServer.get_name() != "headless":
		Input.warp_mouse(at)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)


# ---------------------------------------------------------------------------- finding things

static func _first(board, kind: String, fallback: String) -> String:
	if board.nodes.has(fallback):
		return fallback
	var keys: PackedStringArray = board.keys_of(kind)
	return keys[0] if not keys.is_empty() else fallback


func _report_line() -> Button:
	# A line naming a statistic sooner than a bill: the report lists the figures that moved
	# last, so the last line that opens something.
	var last: Button = null
	for b in main.report.find_children("*", "Button", true, false):
		var button := b as Button
		if not button.disabled and button.is_visible_in_tree() and str(button.name) != "close" and button.text != "Close":
			last = button
	return last


func _fold_boxes(under: Control) -> Array:
	return under.find_children("fold_*", "VBoxContainer", true, false).filter(func(b): return b.has_meta("fold") and b.is_visible_in_tree())


func _unfold(box: Control) -> void:
	var body: Control = box.get_child(1)
	if not body.visible:
		(box.get_child(0) as Button).pressed.emit()
	await _open()


static func _slug(text: String) -> String:
	var out := ""
	for c in text.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "-"
	while out.contains("--"):
		out = out.replace("--", "-")
	return out.trim_prefix("-").trim_suffix("-").left(40)


# ---------------------------------------------------------------------------- pictures

## The whole screen as it stands, numbered, named for the step; "MISSED" when not reached.
func _shot(name: String, reached := true, wait := 8) -> void:
	_n += 1
	var file := "%0*d-%s%s.png" % [_digits, _n, "" if reached else "MISSED-", name]
	if not reached:
		_missed.append(name)
	if DisplayServer.get_name() == "headless":
		return
	if wait > 0:
		await _frames(wait)
		await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null:
		image.save_png(shots.path_join(file))
	print("tour: ", file)


# ---------------------------------------------------------------------------- waiting

func _wait(done: Callable, most_ms: int) -> void:
	var until := Time.get_ticks_msec() + most_ms
	while Time.get_ticks_msec() < until and not done.call():
		await process_frame


## Until a popup or sheet just opened has grown and laid itself out.
func _open() -> void:
	await _settle()
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until:
		var card: Control = main.popup.card
		if not main.popup.is_open() or (card.scale.is_equal_approx(Vector2.ONE) and card.modulate.a >= 0.999):
			break
		await process_frame
	await _frames(10)


## Until the open policy popup's year ahead is in (or 30 seconds).
func _year() -> void:
	var card = main.policy_card()
	if card == null:
		return
	card.year_shown = []
	var until := Time.get_ticks_msec() + 30000
	while main.policy_card() == card and card.year_shown.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Until the engine has finished every month asked for (at most three minutes).
func _settle() -> void:
	await _frames(4)
	var until := Time.get_ticks_msec() + 180000
	while main.game != null and (main.game.is_busy() or main.advance_queued()) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(4)
