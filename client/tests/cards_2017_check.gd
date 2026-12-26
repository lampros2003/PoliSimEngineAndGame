extends "res://tests/check.gd"
## The policy cards of the 2017 game (or the scenario given), each opened in turn, as a new player reads
## them. Every sum in pounds says what it is a sum of ("£ a year"), beside the setting's name, and in which year's prices. No word
## on a card is cut short, and a card lies inside the window. A setting moved from its start has the
## start's own year under its tick. A policy introduced at a level is named by the level, and a change
## in a count of whole things is whole. A long sheet uses the window's height. With --shots=DIR a card with a change waiting is photographed.
## No figure is a bare number: a statistic's card says what its figure is of or in, and so does
## every setting beside its field. A policy whose lowest setting is none of it can be out of force;
## its card then says so, with nothing in the yellow of a change waiting until another setting is
## picked. The statistics of the way out of the EU leave the board once it is over. The poverty
## cards give the figure voters go by. Nothing else on the board moves when they leave. Parliament's
## scales are measured from the start's year, its issue NHS and its taboos say what their figures are
## of, the Cabinet's costs stand in one column, a billion is never said in millions, the causes shown add up as shown, and the month's news on
## the strip ends in a whole figure.
## A card's "More" names the settings under it, as many as its line takes, and counts the rest. The
## wheel over a setting's slider scrolls the card and leaves the setting alone. The State Pension age's card
## gives the age in force and where the law takes it, by which month. No card, sheet or
## report gives a figure of a million or more in full.

const PopupCard := preload("res://scripts/popup.gd")
const AnswerFigures := preload("res://scripts/answer_figures.gd")
const CUT := "\u2026"
## A lowest setting that is none of the policy, by its first word.
const NONE := ["None", "Nobody", "Closed", "Ended", "Capped", "Illegal"]


func _initialize() -> void:
	_args()
	await _open_game_at(Vector2(1366, 768))
	if main.failed or not main.started:
		return _fail("the game did not start")
	main.advance(1)
	await _settle()
	await _close_all()
	var start := "2017"
	if main.fmt.rates_year != start:
		return _fail("the start's tick is captioned %s in a game that starts in %s" % [main.fmt.rates_year, start])
	var opened := 0
	var sums := 0
	var fault := await _statistics_faults()
	if fault != "":
		return _fail(fault)
	for area in main.play["web"]["areas"]:
		for policy in area.get("policies", []):
			var key := "policy:" + str(policy["key"])
			main.open_node(key)
			await _settle()
			var card: Control = main.policy_card()
			if card == null:
				return _fail("%s did not open" % key)
			opened += 1
			if not Rect2(Vector2.ZERO, main.size).grow(1.0).encloses(main.popup.card.get_global_rect()):
				return _fail("%s's card lies outside the window: %s" % [key, main.popup.card.get_global_rect()])
			for c in card.find_children("*", "Control", true, false):
				if not (c is Label or c is Button) or not c.is_visible_in_tree() or c is OptionButton:
					continue
				var cut: bool = c is Label and c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING \
					or c is Button and c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
				if cut and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
					var wide: float = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
					if wide > c.size.x + 1.0:
						return _fail("%s cuts \"%s\"" % [key, c.text])
				if str(c.text).ends_with(CUT):
					return _fail("%s says \"%s\"" % [key, c.text])
			fault = _more_faults(key, card)
			if fault == "":
				fault = _long_figure(key)
			if fault != "":
				return _fail(fault)
			fault = await _off_faults(key, policy, card)
			if fault != "":
				return _fail(fault)
			for lever in policy["levers"]:
				var entry: Dictionary = main.entries.get(str(lever), {})
				if not entry.is_empty() and not entry.has("levels") and not str(entry.get("show_as", "")) in ["multiple", "years", "year"] \
						and main.fmt.setting_unit(entry) == "":
					return _fail("%s's setting %s is a bare number: %s" % [key, lever, main.fmt.value(entry, main.game.latest(str(lever)))])
				if entry.is_empty() or entry.has("levels") or not main.fmt.is_money(entry):
					continue
				var unit: String = main.fmt.setting_unit(entry)
				if not (unit.contains(" a ") or unit.contains(" an ") or unit.contains("pence") or unit.contains(" per ") or str(entry.get("show_as", "")) == "multiple"):
					return _fail("%s's setting %s does not say what its pounds are for: \"%s\"" % [key, lever, unit])
				# Set in one year's prices, it says which.
				if str(entry.get("doc", "")).contains("in 2017 prices") and not unit.ends_with(", 2017 prices"):
					return _fail("%s's setting %s does not say whose prices it is in: \"%s\"" % [key, lever, unit])
				sums += 1
			main.close_popup()
			await _settle()
	fault = await _wheel_faults()
	if fault != "":
		return _fail(fault)
	# A level is named, an amount is an amount.
	var relief: Dictionary = main.entries["first_time_buyer_relief"]
	if str(main.fmt.value(relief, 1)) == "" or main.fmt.change(main.entries["student_nurses"], 584.13).contains("."):
		return _fail("584.13 students read %s" % main.fmt.change(main.entries["student_nurses"], 584.13))
	# What stands behind a figure is named in words, never by the name of a part of the model.
	for name in main.entries:
		if str(main.entries[name].get("label", "")).contains(" before events "):
			return _fail("%s is named \"%s\"" % [name, main.entries[name]["label"]])
	if main._bills_moved(47_131_402.469, 47_131_402.0) or not main._bills_moved(47_131_402.0, 47_231_402.0):
		return _fail("the report gives the bills a part of a figure they did not move, or none where they did")
	fault = _figures_faults()
	if fault != "":
		return _fail(fault)
	fault = await _settings_faults()
	if fault != "":
		return _fail(fault)
	main.open_node("policy:nhs")
	await _settle()
	main.type_lever("spending_health", _pounds("spending_health") * 1.05)
	await _settle()
	await _shot("cards-2017-nhs")
	# A change waiting stands beside the unit, not in its place, and a small one is not the same figure twice.
	fault = _waiting_faults("spending_health")
	if fault != "":
		return _fail(fault)
	main.type_lever("spending_health", _pounds("spending_health") * 1.001)
	await _settle()
	fault = _waiting_faults("spending_health")
	if fault != "":
		return _fail(fault)
	main.policy_card().lever_cancelled.emit("spending_health")
	main.close_popup()
	await _settle()
	main.open_node("policy:police")
	main.type_lever("police_officers", 133000.0)
	await _settle()
	fault = _waiting_faults("police_officers")
	if fault != "":
		return _fail(fault)
	main.close_popup()
	await _settle()
	main.open_node("policy:income_tax")
	main.type_lever("basic_rate", 21.0)
	await _settle()
	await _shot("cards-2017-income-tax")
	fault = _waiting_faults("basic_rate")
	if fault != "":
		return _fail(fault)
	main.close_popup()
	await _settle()
	# A sheet ends in a gap between its rows, but not where that leaves half its room empty: an
	# election lost, whose drawing of the House runs past the room, stood at half the window.
	for heights in [[262, 400, 500], [352, 400, 354]]:
		var room := await _cut(heights[0], heights[1])
		if absf(room - heights[2]) > 4.0:
			return _fail("rows of %d and %d in a room of 500 are cut at %s" % [heights[0], heights[1], room])
	fault = await _words_faults(start)
	if fault != "":
		return _fail(fault)
	fault = await _age_faults("65 years")
	if fault != "":
		return _fail(fault)
	fault = await _bank_faults()
	if fault != "":
		return _fail(fault)
	fault = await _money_faults()
	if fault != "":
		return _fail(fault)
	# A few months into the rise of the State Pension age (December 2018 to October 2020).
	await _play_to(23)
	fault = await _age_faults("65 years 3 months")
	if fault != "":
		return _fail(fault)
	fault = await _law_done_faults()
	if fault != "":
		return _fail(fault)
	print("cards_2017_check: %d policy cards opened, none outside the window and no word cut; %d sums of money and every other figure say their unit; a policy at none of it is out of force; a long sheet takes its room; the start's tick says %s" % [opened, sums, main.fmt.rates_year])
	quit(0)


## The fold of a card's further settings names them in order, as many as its line takes, and counts the
## rest. "" when all is well.
func _more_faults(key: String, card: Control) -> String:
	var names: Array = card._rest.map(func(e: Dictionary) -> String: return str(e.get("label", e["name"])))
	if names.is_empty():
		return ""
	var more: Button = card.find_child("more", true, false)
	var said := more.text.trim_prefix("▶  ")
	var between := "; " if names.any(func(n: String) -> bool: return "," in n) else ", "
	for n in range(names.size(), 0, -1):
		var words := "More: " + between.join(names.slice(0, n)) + ("" if n == names.size() else " and %d more" % (names.size() - n))
		if said == words:
			return ""
		var wide: float = more.get_theme_font("font").get_string_size("▶  " + words, HORIZONTAL_ALIGNMENT_LEFT, -1, more.get_theme_font_size("font_size")).x
		if wide <= card.size.x:
			return "%s's fold says \"%s\", with room for \"%s\"" % [key, said, words]
	return "%s's further settings are %s and its fold says \"%s\"" % [key, names, said]


## The wheel turned over a setting's slider scrolls the card, and the setting stays. "" when all is well.
func _wheel_faults() -> String:
	main.open_node("policy:income_tax")
	await _open()
	(main.policy_card().find_child("more", true, false) as Button).pressed.emit()
	await _open()
	var scroll: ScrollContainer = main.popup._scroll
	var slider: HSlider = main.policy_card()._rows["basic_rate"]["slider"]
	var was := slider.value
	var at := slider.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await process_frame
	for pressed in [true, false]:
		var turn := InputEventMouseButton.new()
		turn.button_index = MOUSE_BUTTON_WHEEL_DOWN
		turn.pressed = pressed
		turn.factor = 1.0
		turn.position = at
		turn.global_position = at
		root.push_input(turn, true)
		await process_frame
	await _frames(3)
	var fault := ""
	if slider.value != was or not main.game.pending().is_empty():
		fault = "the wheel over the basic rate's slider moved it from %s to %s" % [was, slider.value]
	elif scroll.scroll_vertical <= 0:
		fault = "the wheel over the basic rate's slider does not scroll the card"
	main.close_popup()
	await _settle()
	return fault


## A figure of a million or more given in full ("11,040,029") in anything in view: where, or "".
func _long_figure(where: String) -> String:
	var long := RegEx.create_from_string("[0-9]{1,3}(,[0-9]{3}){2,}|[0-9]{7,}")
	for control: Control in main.find_children("*", "Control", true, false):
		if (control is Label or control is Button) and control.is_visible_in_tree() and long.search(control.text) != null:
			return "%s gives a figure in full: \"%s\"" % [where, control.text]
	return ""


## The first large figure in `words` with more than three figures that mean something, or "". One below a
## thousand may have its decimals ("£9.90").
func _too_exact(words: String) -> String:
	for found in RegEx.create_from_string("([0-9,.]+)(tn|bn|m)?").search_all(words):
		var body: String = found.get_string(1).replace(",", "")
		if found.get_string(2) == "" and body.to_float() < 1000.0:
			continue
		var digits := body.replace(".", "").lstrip("0")
		if (digits if body.contains(".") else digits.rstrip("0")).length() > Format.FIGURES:
			return found.get_string()
	return ""


## One rule for large numbers: three figures, a unit that fits, the settings of the law as they are set,
## and a small change never nothing. "" when all is well.
func _figures_faults() -> String:
	var fmt = main.fmt
	var money := {"money": true, "type": "int"}
	var law := {"money": true, "type": "int", "kind": "lever"}
	var people := {"type": "int", "unit": "person", "shown_unit": "person"}
	var pounds: float = fmt.minor
	var pairs := [
		[fmt.value(people, 202444), "202,000 people"], [fmt.value(people, 3976438), "3.98m people"],
		[fmt.value(people, 4900000), "4.90m people"], [fmt.value(people, 999600), "1.00m people"],
		[fmt.value(people, 643), "643 people"], [Format.compact(1.103e7), "11.0m"], [Format.compact(1.2504e9), "1.25bn"],
		[fmt.value(money, -4.939e10 * pounds), Format.MINUS + "£49.4bn"], [fmt.value(money, 29412 * pounds), "£29,400"],
		[fmt.value(law, 12570 * pounds), "£12,570"], [fmt.value(law, 1.5246e11 * pounds), "£152bn"],
		[fmt.change(people, 47), "+47"], [fmt.figure_change(people, 3976438, 63612), "+63,600"],
		[fmt.figure_change(money, 7.4e11 * pounds, 3.33e9 * pounds), "+£3.3bn"],
	]
	for p in pairs:
		if p[0] != p[1]:
			return "a figure reads %s, not %s" % p
	return ""


## The State Pension age's card: the age in force, the age the law takes it to and by when; none while a stop waits.
## "" when all is well.
func _age_faults(age: String) -> String:
	main.open_node("policy:state_pension_age")
	await _settle()
	var card: Control = main.policy_card()
	var next: Label = card.find_child("next_state_pension_age", true, false)
	var said: String = card._rows["state_pension_age"]["spin"].text
	if said != age:
		return "the State Pension age reads %s, not %s" % [said, age]
	if not next.is_visible_in_tree() or next.text != "→ 66 years, October 2020":
		return "the State Pension age's next step reads \"%s\"" % next.text
	# Its history stands between whole years: a rise of a few months was a flat line on a scale of ten years.
	var span: Vector2 = card.chart._range(card.chart.series) if card.chart != null else Vector2.ZERO
	if age.contains("months") and span != Vector2(65.0, 66.0):
		return "the State Pension age's history runs from %s" % span
	await _shot("cards-2017-pension-age-" + age.replace(" ", "-"))
	(card._rows["pension_age_rises"]["steps"][0] as Button).pressed.emit()
	await _settle()
	if next.is_visible_in_tree() or not main.game.pending().has("pension_age_rises"):
		return "the State Pension age, with a stop to its rise waiting, still reads \"%s\"" % next.text
	await _shot("cards-2017-pension-age-stopped-" + age.replace(" ", "-"))
	card.lever_cancelled.emit("pension_age_rises")
	main.close_popup()
	await _settle()
	return ""


## Once the age is past the last the law names, no rise is to come and the card has no switch for one ("" when so).
func _law_done_faults() -> String:
	main.type_lever("state_pension_age", 68)
	await _settle()
	main.close_popup()
	var figure := await _play_to(24)
	if figure != "":
		return figure
	figure = _course_faults()
	if figure != "":
		return figure
	main.open_node("policy:state_pension_age")
	await _settle()
	var card: Control = main.policy_card()
	var said: String = card._rows["state_pension_age"]["spin"].text
	if said != "68 years":
		return "a bill for 68 passed and the State Pension age reads %s" % said
	if card._rows["pension_age_rises"]["steps"][0].is_visible_in_tree() or card.find_child("next_state_pension_age", true, false).is_visible_in_tree():
		return "no rise in the State Pension age is to come, and its card still offers to stop it"
	await _shot("cards-2017-pension-age-68")
	main.close_popup()
	await _settle()
	return ""


## A figure that keeps to its course is not news: electric cars, whose share rises a little faster every year, stood
## under "Most affected" in a third of the months. "" when all is well.
func _course_faults() -> String:
	var values := {}
	for key in Array(main.board.keys_of("indicator")):
		values[key] = main.previous_value(str(main.board.nodes[key]["row"]))
	var seen := false
	for move in main._figures_moved({"step": main.game.steps_done() - 1, "values": values}, 1):
		if str(move[1]["row"]) == "ev_share":
			seen = true
			if float(move[0]) > 1.1:
				return "electric cars, on their course, count as a move %s times the usual" % move[0]
	return "" if seen else "electric cars did not move in a month"


## In a month Bank Rate moves its card names what the Bank answers, once and for the whole move; its rule's own
## parts ("The Bank's committee meets") stood there. In the month after nothing moved it. "" when so.
func _bank_faults() -> String:
	for once in 12:
		var figure := await _play_to(main.game.steps_done() + 1)
		if figure != "":
			return figure
		if main.latest_value("bank_rate") != main.previous_value("bank_rate"):
			break
	for moved in [true, false]:
		main.open_indicator("bank_rate")
		await _settle()
		for wait in 100:
			if main.current_trace() != null and main.current_trace()._title.text != "" and not main.current_trace()._summary.text.begins_with("Loading"):
				break
			await _settle()
		var causes: Array = main.current_trace()._rows.find_children("*", "Button", true, false).map(func(b): return b.text)
		await _shot("cards-2017-bank-rate" + ("" if moved else "-still"))
		if causes != (["What prices and jobs call for"] if moved else []):
			return "Bank Rate %s, and its card gives the causes %s" % ["moved" if moved else "stood still", causes]
		main.close_popup()
		await _settle()
		if moved:
			await _play_to(main.game.steps_done() + 1)
	# What the month's report knows as a cause: a row that goes up, and an answer whose time is over.
	if not main._cause_begins({"grows": true}, PackedFloat64Array([1.0, 1.03]), 1) or main._cause_begins({"grows": true}, PackedFloat64Array([1.03, 1.03]), 1) \
			or not main._cause_begins({}, PackedFloat64Array([0.0, 2.0]), 1) or main._cause_begins({"ends": 6, "given": ["bank_rescue_choice", 1]}, PackedFloat64Array([5.0, 6.0]), 1):
		return "a cause the scenario knows begins in the wrong month"
	return ""


## Plays on until `months` are played, each question answered. A figure given in full in a month's report, or "".
func _play_to(months: int) -> String:
	for once in 40:
		if main.game.steps_done() >= months:
			break
		main.advance(1)
		await _settle()
		if _long_figure("the month's report") != "":
			return _long_figure("the month's report")
		await _close_all()
	return ""


## A year after more money for the NHS its card counts what the money wins with voters, so the group it
## moved most is won, not lost. "" when all is well.
func _money_faults() -> String:
	main.type_lever("spending_health", _pounds("spending_health") * 1.05)
	await _settle()
	main.close_popup()
	var figure := await _play_to(main.game.steps_done() + 13)
	if figure != "":
		return figure
	var moves: Dictionary = main._law_table().get("policy:nhs", {})
	if moves.is_empty():
		return "the NHS's money, 5% up for a year, moves no group"
	var most := 0.0
	for group in moves:
		if absf(float(moves[group])) > absf(most):
			most = float(moves[group])
	return "" if most > 0.0 else "more money for the NHS moves the groups by %s" % moves


## A setting of money, in pounds, as `type_lever` takes it.
func _pounds(lever: String) -> float:
	return float(main.game.latest(lever)) / main.fmt.minor


## The row of a setting with a change waiting: its unit in view, and the setting in force told apart from
## the one waiting. "" when all is well.
func _waiting_faults(lever: String) -> String:
	var row: Dictionary = main.policy_card()._rows[lever]
	if not row["unit"].is_visible_in_tree() or row["unit"].text == "":
		return "%s with a change waiting does not say its unit" % lever
	var now: String = row["now"].text
	if now.ends_with(" " + row["unit"].text):
		return "%s says its unit twice: %s, %s" % [lever, row["unit"].text, now]
	if not now.begins_with("now ") or now.trim_prefix("now ") == row["spin"].text:
		return "%s, moved, reads %s beside %s" % [lever, row["spin"].text, now]
	if row["unit"].get_global_rect().intersects(row["now"].get_global_rect()):
		return "%s's unit and its setting in force overlap" % lever
	return ""


## Every statistic's card gives its figure with its unit, and the poverty cards the figure voters go
## by. "" when all is well.
func _statistics_faults() -> String:
	var number := RegEx.create_from_string("^[+\u2212\u2060]*£?[0-9,.]+(tn|bn|m| billion)?%?")
	var felt := 0
	for key in main.board.keys_of("indicator"):
		var node: Dictionary = main.board.nodes[key]
		var entry: Dictionary = main.entries[node["name"]]
		var said: String = main.fmt.value(entry, main.latest_value(str(node["row"])))
		var shown: Array = [said]
		if main.fmt.is_plain(entry):
			shown.append(str(node["value"]))  # on the board too, where its name does not say it
		main.open_node(key)
		await _settle()
		var card: Control = main.indicator_card()
		if card._figure.text != "–":
			shown.append((card._figure.text + " " + card._unit.text).strip_edges())
		if main.fmt.counted(entry) or main.fmt.is_money(entry):
			for words in shown + [str(node["value"])]:
				var exact := _too_exact(Format.apart(words)[0])
				if exact != "":
					return "%s reads %s, more exact than three figures" % [key, exact]
		var full := _long_figure(key)
		if full != "":
			return full
		for words in shown:
			if number.sub(words, "").strip_edges() == "":
				return "%s is a bare number: %s" % [key, words]
		if node.has("felt"):
			felt += 1
			var by: String = main.fmt.value(main.entries[node["felt"]], main.game.latest(str(node["felt"])), true, false)
			if card._felt == null or not card._felt.is_visible_in_tree() or not card._felt.text.ends_with(by):
				return "%s does not say that voters go by %s" % [key, by]
			await _shot("cards-2017-" + str(node["row"]))
		main.close_popup()
		await _settle()
	if felt < 1:
		return "no statistic says what voters go by"
	# The way out of the EU over, its months and its majority leave the board, and come back.
	var over: Array = Array(main.board.keys_of("indicator")).filter(func(k): return main.board.nodes[k].has("while"))
	var places := _places(over)
	var laid: String = main.board._laid_sig
	for done in [true, false]:
		main.board.refresh(func(row: String) -> Variant: return false if done and row == "events_member" else main.latest_value(row),
			main.previous_value, func(l: String) -> Variant: return main.game.latest(l), main._start_of, main.game.pending())
		if over.size() != 2 or over.any(func(k): return main.board.nodes.has(k) == done):
			return "with the country %s the EU the board has %s of %s" % ["out of" if done else "in", over.filter(func(k): return main.board.nodes.has(k)), over]
		await _settle()
		await _frames(30)  # a move glides
		if main.board._laid_sig != laid:
			return "the board is laid out afresh when the months to exit day %s it" % ("leave" if done else "come back to")
		var after := _places(over)
		for key in places:
			if after.get(key) != places[key]:
				return "%s moved from %s to %s when the months to exit day %s the board" % [key, places[key], after.get(key), "left" if done else "came back to"]
	await _settle()
	return ""


## What Parliament, the strip and the shared figures say. "" when all is well.
func _words_faults(start: String) -> String:
	main.open_overlay("parliament")
	await _open()
	if main.politics.middle != start:
		return "the scales of where the government stands are measured from %s" % main.politics.middle
	if not _words(main.politics._issues).has("NHS waiting list and money"):
		return "the issue NHS does not say what its figure is of: %s" % [_words(main.politics._issues)]
	if main.politics.taboos_shown.is_empty():
		return "Parliament shows no taboos"
	if _long_figure("Parliament") != "":
		return _long_figure("Parliament")
	for label in main.politics.taboos_shown:
		if str(main.politics.taboos_shown[label]).replace(",", "").trim_suffix("%").is_valid_float():
			return "the taboo %s shows a bare %s" % [label, main.politics.taboos_shown[label]]
	main.close_overlay()
	await _settle()
	main.open_overlay("budget")
	await _open()
	if _long_figure("the Budget") != "":
		return _long_figure("the Budget")
	main.close_overlay()
	await _settle()
	# What bills cost stands in one column down the Cabinet, whatever the words beside it.
	main.open_overlay("cabinet")
	await _open()
	var edges := {}
	for row in main._cabinet_sheet.card.find_children("post_*", "", true, false):
		edges[roundi((row.find_child("cost", true, false) as Control).get_global_rect().end.x)] = true
	if edges.size() != 1:
		return "what bills cost ends at %s down the Cabinet" % [edges.keys()]
	main.close_overlay()
	await _settle()
	# A billion under a column in millions.
	var balance: Dictionary = main.rows["budget_balance"]
	var year: float = float(main.fmt.minor) / main.fmt.factor(balance, true)
	var said: String = main.fmt.change_in(balance, -4.2358e9 * year, main.fmt.column(balance, 8.0e8 * year))
	if not said.ends_with("£4.24bn"):
		return "£4.24bn in a column of millions reads %s" % said
	# One month to exit day is "1 month".
	var clock: Dictionary = main.entries["events_months_left"]
	said = "%s, %s" % [main.fmt.value(clock, 1, false), main.fmt.value(clock, 2, false)]
	if said != "1 month, 2 months":
		return "one and two months to exit day read %s" % said
	# A plain number's column has one number of places, those of its largest.
	var confidence: Dictionary = main.rows["business_confidence"]
	var k: float = main.fmt.factor(confidence)
	var down: PackedStringArray = AnswerFigures.say(main.fmt, confidence, [0.012 / k, -0.31 / k], 19.6 / k, 0.31 / k)
	if down[0] != "" or not "0.3" in down[1]:
		return "+0.012 over \u22120.31 in a column reads %s" % [down]
	# An answer that spends nothing stood at −£3m a year in the contractor's column, beside −£571m.
	var pence: float = float(main.fmt.minor) / main.fmt.factor(balance)
	down = AnswerFigures.say(main.fmt, balance, [-3.0e6 * pence, -4.43e8 * pence, -5.71e8 * pence], 0.0, 5.71e8 * pence)
	if down[0] != "" or not "443" in down[1] or not "571" in down[2]:
		return "−£3m, −£443m and −£571m in a column read %s" % [down]
	# An input read this month and the month before is one cause.
	main.open_node("indicator:output_growth")
	await _settle()
	var names := {}
	for b in main.popup.card.find_children("*", "Button", true, false):
		if b.theme_type_variation == "ReportLine" and b.is_visible_in_tree():
			var plain: String = str(b.text).trim_suffix(" (last month)")
			if names.has(plain):
				return "growth's causes name \"%s\" twice" % plain
			names[plain] = true
	await _close_all()
	# The rows as shown, to a tenth of a point, come to the whole as shown.
	var sum := 0.0
	var causes: Array = main.politics.summed([["Poverty", -0.06, ""], ["Care", -0.06, ""], ["Time", -0.06, ""], ["Pay", -0.06, ""]], 2, [-0.24, 0.0])
	for cause in causes.slice(0, -1):
		sum += snappedf(float(cause[1]), 0.1)
	if absf(sum - snappedf(float(causes[-1][1]), 0.1)) > 0.01:
		return "the causes shown %s do not add up" % [causes]
	# The strip's news, longer than its room.
	var items := PackedStringArray()
	for i in 12:
		items.append("Days lost to strikes +%d,000" % (i + 1))
	main.strip.show_line("May 2018: " + ", ".join(items), false, 0.0, true)
	await _settle()
	var line: Label = main.strip._line
	var wide: float = line.get_theme_font("font").get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x
	if wide > line.size.x or not line.text.ends_with(",000") or line.text.length() < 40:
		return "the strip's news is cut: \"%s\"" % line.text
	main.strip.hide_line()
	return ""


## The further settings of a card. Each is found by its name and by its plain words, and opens its card
## with its control in view and holding the keyboard. One at none of it says so, and stands on the Add
## policy sheet, whose button puts it to the Commons. A card with a change waiting under its fold opens
## with the change in view, and its node names the setting. "" when all is well.
func _settings_faults() -> String:
	var found := 0
	var none: Array = []
	for area in main.play["web"]["areas"]:
		for policy in area.get("policies", []):
			for lever in Array(policy["levers"]).slice(1):
				var pers: Variant = policy.get("pers", {}).get(lever, {})
				var said: Dictionary = pers if pers is Dictionary else {}
				if said.has("off"):
					none.append([str(area["name"]), str(policy["key"]), str(lever)])
				var hit := {}
				for words in [str(main.entries[lever]["label"])] + Array(said.get("also", [])):
					var results: Array = main.search_for(str(words)).filter(func(r): return r["key"] == "setting:" + lever)
					if results.is_empty():
						return "\"%s\" does not find %s" % [words, lever]
					hit = results[0]
				main._open_result(hit)
				await _settle()
				await _frames(3)
				var card = main.policy_card()
				if card == null or card.key != "policy:" + str(policy["key"]):
					return "%s, found, does not open %s" % [lever, policy["key"]]
				var row: Dictionary = card._rows.get(lever, {})
				var held := root.gui_get_focus_owner()
				if row.is_empty() or held == null or not (held == row["slider"] or (row["steps"] as Array).has(held)):
					return "%s, found, has not the keyboard: %s" % [lever, held]
				if not main.popup._scroll.get_global_rect().grow(1.0).encloses(held.get_global_rect()):
					return "%s, found, is out of view: %s in %s" % [lever, held.get_global_rect(), main.popup._scroll.get_global_rect()]
				if said.has("off") and row["now"].text != "not in force":
					return "%s, at none of it, reads \"%s\"" % [lever, row["now"].text]
				found += 1
				main.close_popup()
				main.search.clear_search()
				await _settle()
	# What a player types first finds the thing meant first.
	for pair in [["HS2", "high_speed_2"], ["EMA", "education_maintenance"], ["bedroom tax", "spare_room_rule"], ["legal aid", "legal_aid"], ["student loans", "loan_repayment_threshold"], ["carers", "carers_allowance"]]:
		var results: Array = main.search_for(pair[0])
		if results.is_empty() or results[0]["key"] != "setting:" + pair[1]:
			return "\"%s\" finds first %s" % [pair[0], results.map(func(r): return r["key"])]
	main.search.clear_search()
	if none.size() < 5:
		return "%d further settings can be at none of it" % none.size()
	for item in none:
		var key: String = "setting:" + item[2]
		main.open_add_policy(key)
		await _settle()
		if not main.add_list.rows.has(key):
			return "%s is not on the Add policy sheet" % item[2]
		var last: bool = item == none[-1]
		if last:
			main.add_list.rows[key].pressed.emit()
			await _settle()
			if main.add_sheet_open() or not main.game.pending().has(item[2]):
				return "%s, added, is not put to the Commons" % item[2]
			if main.board.settings_available(item[0], func(l: String) -> Variant: return main.game.latest(l), main.game.pending()).has(["policy:" + item[1], item[2]]):
				return "%s waits and is still offered" % item[2]
			main.policy_card().lever_cancelled.emit(item[2])
			main.close_popup()
		else:
			main._add_sheet.close()
		await _settle()
	main.open_node("policy:transport")
	main.type_lever("high_speed_2", 0.0)
	await _settle()
	main.close_popup()
	await _settle()
	var node: Dictionary = main.board.nodes["policy:transport"]
	if not str(node["value"]).contains(str(main.entries["high_speed_2"]["label"])):
		return "the node of Roads and railways, its railway's bill waiting, reads \"%s\"" % node["value"]
	main.open_node("policy:transport")
	await _settle()
	var waiting: Dictionary = main.policy_card()._rows.get("high_speed_2", {})
	if waiting.is_empty() or not waiting["cancel"].is_visible_in_tree():
		return "the railway's bill waits under a shut fold"
	main.policy_card().lever_cancelled.emit("high_speed_2")
	main.close_popup()
	await _settle()
	print("cards_2017_check: %d further settings found and opened in view; %d can be added" % [found, none.size()])
	return ""


## A policy whose lowest setting is none of it can be out of force, and its card is right when it is.
func _off_faults(key: String, policy: Dictionary, card: Control) -> String:
	var levels: Array = policy.get("levels", [])
	if levels.is_empty() or policy["levers"].size() > 1:
		return ""
	if NONE.has(str(levels[0]).get_slice(" ", 0).trim_suffix(",")) and not main.board.policy_node(key).has("off_stored"):
		return "%s has the setting \"%s\" and is never out of force" % [key, levels[0]]
	if not main.board.available.has(key):
		return ""
	if not main.popup.card.find_children("*", "Label", true, false).any(func(l): return l.text.to_lower().ends_with("not in force")):
		return "%s does not say that it is not in force" % key
	var steps: Array = card._rows[str(policy["levers"][0])]["steps"]
	for step in steps:
		if step.has_theme_stylebox_override("pressed"):
			return "%s, not in force, shows \"%s\" as a change waiting" % [key, step.text]
	if key == "policy:minimum_unit_price":
		await _shot("cards-2017-not-in-force")
	steps[1].pressed.emit()
	if not steps[1].has_theme_stylebox_override("pressed"):
		return "%s: \"%s\", picked, is not shown as a change waiting" % [key, steps[1].text]
	return ""


func _close_all() -> void:
	await _answer_each()
	if _is_up(main._dialog):
		main._dialog.close()
		await _settle()
	if main.report.visible:
		main.report.dismiss()
		await _settle()


## Where a sheet with two rows of these heights is cut for a room of 500.
func _cut(first: float, second: float) -> float:
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(400, 500)
	var column := VBoxContainer.new()
	scroll.add_child(column)
	for tall in [first, second]:
		var row := Control.new()
		row.custom_minimum_size = Vector2(300, tall)
		column.add_child(row)
	root.add_child(scroll)
	await _frames(3)
	var out: float = PopupCard.cut_at_row(scroll, 500.0)
	scroll.queue_free()
	return out
