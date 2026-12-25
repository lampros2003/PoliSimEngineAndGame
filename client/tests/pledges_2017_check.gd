extends "res://tests/check.gd"
## The 2017 game's pledges, the supply question and the months after, through the
## interface, for the scenario given (either side). A new game, as from the start screen, opts in
## to the pledges: once May 2017 is in, a sheet offers the scenario's own list, judged at the
## election of May 2022, and fits 1366x768 with nothing to scroll. Three are made; the game opens
## again with them. Election night in June 2017 judges none and asks for none anew. The supply
## question is then put, and its sheet fits. Before June 2017 the centre gives no seats for May 2022,
## and while the whips have no count no sheet gives a majority for the deal. A target that lets a
## statistic get worse says which side of it to stay on. A pledged statistic's card says its target is due by
## May 2022. The game runs on to June 2018 with every question given its first answer.
## There the seats, the pledges and the causes at the next election read as the engine's run to May
## 2022 gives them. The board stays still when pledges are made, the first and a new term's. In a new term the
## centre gives election night's seats, the top bar says how approval moved, and a chart marks only the bills
## that move its figure; a situation over a year old says since when and stands last on the strip, and "Net migration
## falling" is good for a player who pledged it. No area's name is covered, nor with the game loaded again. With --shots=DIR the pledges' sheet, the supply sheet and the board of June 2018 are photographed
## ("pledges.png", "supply.png", "board-2018.png"), and Parliament ("parliament.png").
## Then the term is run out and the election lost: nothing can be changed any more, and its night fits too ("night-lost.png"). New game
## then opens on the scenario just played.


const JUNE_2018 := 14  # months done: May 2017 is the first


func _initialize() -> void:
	_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.content_scale_factor = 1.0
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	root.size = Vector2i(1366, 768)  # headless, the window is set after the first frames (brexit_check)
	await _settle()
	if main.failed or not main.started:
		return _fail("the game did not start")
	main.pledges_in_scripts = true
	main.start_from_screen(main.scenario_path, PackedStringArray(), false)
	await _settle()
	if not await _until(func() -> bool: return _is_up(main.pledge_sheet)):
		return _fail("no sheet offered the pledges")
	var choice = main.pledge_choice
	var offered: Array = main.offered_pledges()
	var wanted: Array = main.play.get("pledges", {}).get("offered", [])
	if offered.size() != wanted.size() or choice.rows.size() != wanted.size() or offered.size() < 5:
		return _fail("the sheet offers %d pledges, the scenario %d" % [choice.rows.size(), wanted.size()])
	var when: Label = main.pledge_sheet.find_child("when", true, false)
	if when == null or when.text != "Judged at the election, May 2022":
		return _fail("the pledges are judged %s" % (when.text if when != null else "at no election"))
	if not await _until(func() -> bool: return not _words(choice.rows[0])[2].begins_with("…"), 60.0):
		return _fail("the rows never say where each statistic is heading")
	var faults := await _fits(main.pledge_sheet.card, "the pledges' sheet")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("pledges")
	var limits := 0
	for i in offered.size():
		var better := str(main.board.nodes[offered[i]["key"]].get("better", ""))
		var worse: float = float(main.game.latest("pledge_%s_target" % offered[i]["row"])) - float(main.game.latest(str(offered[i]["row"])))
		var side := "Below " if better == "low" and worse > 0.0 else ("Above " if better == "high" and worse < 0.0 else "")
		var words: Array = _words(choice.rows[i])
		limits += 1 if side != "" else 0
		if words.any(func(w): return str(w).begins_with("Below ") or str(w).begins_with("Above ")) != (side != "") \
				or side != "" and not words.any(func(w): return str(w).begins_with(side)):
			return _fail("%s may move by %s and its pledge reads %s" % [offered[i]["label"], worse, words])
	if limits < 1:
		return _fail("no pledge offered is a limit")
	var pick: Array = offered.slice(0, 3).map(func(p): return str(p["row"]))
	for r in pick:
		choice.pick(r)
	var places := _places()
	(main.pledge_sheet.find_child("make_pledges", true, false) as Button).pressed.emit()
	await _settle()
	if not await _until(func() -> bool: return main.game.steps_done() == 1 and main.pledge_sheet == null):
		return _fail("the pledges were not made")
	if main.pledges_made().size() != 3 or not main.pledge_tracker.visible:
		return _fail("the game made %d pledges" % main.pledges_made().size())
	if not await _until(func() -> bool: return main._outlook.get("at", -1) == 1, 60.0):
		return _fail("the run to May 2022 never came")
	var moved := await _moved_from(places)
	if moved != "":
		return _fail("the first pledges made, %s" % moved)
	if main.board.centre.get("election") != "Election next month" or str(main.board.centre.get("seats", "→")).contains("→"):
		return _fail("before the election of June 2017 the centre says %s, %s" % [main.board.centre.get("election"), main.board.centre.get("seats")])
	# Election night, June 2017: no verdict on the pledges and no new ones asked for.
	main.advance(1)
	await _settle()
	if not (_is_up(main._dialog) and main._dialog.title == "Election night"):
		return _fail("no election night in June 2017")
	if main._dialog.find_child("pledge_verdicts", true, false) != null:
		return _fail("the election of June 2017 judges the pledges made for the next")
	# The seats won or lost stand on the line of the party's seats.
	var own: Array = main._dialog.find_child("own_party", true, false).find_children("*", "Label", true, false).slice(1)
	var feet: Array = own.map(func(l): return l.global_position.y + l.get_theme_font("font").get_ascent(l.get_theme_font_size("font_size")))
	if feet.size() != 2 or absf(feet[0] - feet[1]) > 1.5:
		return _fail("on election night %s stand at %s" % [own.map(func(l): return l.text), feet])
	main._dialog.close()
	await _settle()
	if main.board.centre.get("election") != "Election in 59 months":
		return _fail("after June 2017 the centre says %s" % main.board.centre.get("election"))
	# The vote as cast, or the run to May 2022 once it is in: never a dash.
	var cast: Array = main.pledge_tracker.vote_shown
	if cast.is_empty() or not cast[0][0] in ["Vote, June 2017", "Vote, May 2022"]:
		return _fail("in the month of the election the box under the pledges says %s" % [cast])
	await _until(func() -> bool: return main.pledge_sheet != null, 1.0)
	if main.pledge_sheet != null:
		return _fail("the election of June 2017 asks for new pledges")
	if main.pledges_made().size() != 3:
		return _fail("after the election the game has %d pledges" % main.pledges_made().size())
	var said: Array = main.pledge_tracker.shown.map(func(p): return str(p["verdict"]))
	if said.any(func(v): return v == "Kept" or v == "Broken"):
		return _fail("after the June 2017 election the tracker says %s" % [said])
	if main.game.latest("events_whip_counted") != false or main.game.latest("events_talks_open_majority_1") == null:
		return _fail("the whips have a count in the month of the election")
	if main._event_kinds("events_talks_open").has("majority"):
		return _fail("the sheet of the talks gives a majority for the deal while the whips have no count")
	# The supply question, put after the election.
	if main.report.visible:
		main.report.dismiss()
	var supply := "events_supply_partners" if str(main.scenario_path).contains("labour") else "events_supply_dup"
	if not main.unanswered_dilemmas().any(func(q): return str(q["name"]) == supply):
		return _fail("%s is not put after the election (%s)" % [supply, main.unanswered_dilemmas().map(func(q): return str(q["name"]))])
	# The others waiting answered first: the sheet's figures run while no other question waits.
	for q in main.unanswered_dilemmas():
		if str(q["name"]) != supply:
			main.answer_dilemma(str(q["name"]), 1)
			await _settle()
	if _is_up(main.dilemma_dialog):
		main.dilemma_dialog.close()
		await _settle()
	var title := ""
	for d in main.dilemmas:
		if str(d["name"]) == supply:
			title = str(d.get("label", supply))
	main.ask_dilemma()
	await _settle()
	if main.dilemma_title() != title:
		return _fail("the sheet put is %s, not %s" % [main.dilemma_title(), title])
	if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 90.0):
		return _fail("the supply sheet's figures did not come")
	if not main.answer_figures.shown.has("Partners"):
		return _fail("the supply sheet has no column for the partners' support: %s" % [main.answer_figures.shown.keys()])
	faults = await _fits(main.dilemma_dialog.card, "the supply sheet")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("supply")
	main.dilemma_dialog.close()
	await _settle()
	# A pledged statistic's card says when it is due.
	main.pledge_tracker.buttons[0].pressed.emit()
	await _settle()
	var row: Control = main.indicator_card().find_child("pledge_row", true, false) if main.indicator_card() != null else null
	var target: Label = row.get_node("target") if row != null else null
	if target == null or not target.text.ends_with(" by May 2022"):
		return _fail("the card of a pledged statistic says %s" % (target.text if target != null else "nothing of it"))
	main.close_popup()
	await _settle()
	# On to June 2018.
	var guard := 0
	while int(main.game.steps_done()) < JUNE_2018 and guard < 40:
		guard += 1
		await _answer_each()
		if _is_up(main._dialog):
			main._dialog.close()
			await _settle()
		main.advance(1)
		await _settle()
		if main.report.visible:
			main.report.dismiss()
	if int(main.game.steps_done()) < JUNE_2018:
		return _fail("the game stood at month %d" % int(main.game.steps_done()))
	await _answer_each()
	if _is_up(main.dilemma_dialog):
		main.dilemma_dialog.close()
	var wrong := await _election_ahead()
	if wrong != "":
		return _fail(wrong)
	await _settle()
	if main.pledges_made().size() != 3 or main.pledge_tracker.buttons.size() != 3:
		return _fail("in June 2018 the tracker shows %d pledges" % main.pledge_tracker.buttons.size())
	await _shot("board-2018")
	var covered := _covered_areas(main.board)
	if not covered.is_empty():
		return _fail("in June 2018 these areas' names are covered: %s" % [covered])
	main.save_path = ProjectSettings.globalize_path("user://pledges_2017_check.psave")
	main.save_game()
	if not await _until(func() -> bool: return not main.game.is_busy() and FileAccess.file_exists(main.save_path), 60.0):
		return _fail("the game was not saved")
	wrong = await _lost_night()
	if wrong != "":
		return _fail(wrong)
	main._dialog.close()
	await _settle()
	if _is_up(main._dialog) or main.pledge_sheet != null:
		return _fail("after an election lost the game goes on to another term")
	wrong = await _nothing_to_change()
	if wrong != "":
		return _fail("out of office, %s" % wrong)
	if not await _load(JUNE_2018):
		return _fail("the save did not load")
	if await _nothing_to_change() == "":
		return _fail("with the game loaded again nothing can be changed")
	covered = _covered_areas(main.board)
	if not covered.is_empty():
		return _fail("with the game loaded these areas' names are covered: %s" % [covered])
	wrong = await _won_night()
	if wrong != "":
		return _fail(wrong)
	DirAccess.remove_absolute(main.save_path)
	wrong = _uncounted()
	if wrong != "":
		return _fail(wrong)
	main.new_game()
	await _settle()
	if main.start_screen._plain(main.start_screen.selected_path()) != main.start_screen._plain(main.scenario_path):  # Windows spells one file with either slash
		return _fail("New game opens on %s, not the game just played" % main.start_screen.selected_path())
	print("pledges_2017_check: %d pledges offered, judged in May 2022, the sheet fitting 1366x768; three made; none judged or asked for in June 2017; %s put and fitting; the card's target due by May 2022; on to June 2018 with the tracker; an election lost, its night fitting too; the same one won, with the end of the term and then new pledges" % [offered.size(), supply])
	quit(0)


## Out of office no month runs, so no setting moves, no bill is put or repealed, no policy is added and no
## minister changed: what still can be ("" when nothing can).
func _nothing_to_change() -> String:
	var live := PackedStringArray()
	if not main._add_button.disabled:
		live.append("Add policy opens")
	for key in ["policy:income_tax", "policy:planning_rules"]:  # rates; levels, and a repeal where it has one
		main.open_node(key)
		await _open()
		var card: Node = main.policy_card()
		if card.find_children("*", "HSlider", true, false).any(func(c): return c.editable) \
				or card.find_children("*", "LineEdit", true, false).any(func(c): return c.editable) \
				or card.find_children("level_*", "Button", true, false).any(func(c): return c.focus_mode != Control.FOCUS_NONE) \
				or card.repeal_button != null:
			live.append("%s can be changed" % key)
		main.close_popup()
	main.open_overlay("cabinet")
	await _settle()
	if main.cabinet_panel.find_child("change", true, false) != null:
		live.append("ministers can be changed")
	main.close_overlay()
	await _settle()
	return ", ".join(live)


## The rim put at each beginning a layout weighs, with the pledges' box over the board: one that covers an
## area's name must count against it, or the layout may choose it ("" when so). The board is left as the
## last one has it.
func _uncounted() -> String:
	var board = main.board
	for i in board.FULL_STARTS:
		var start: float = float(i) / board.FULL_STARTS
		board._place_full(start, board._fit.room(start))
		board._set_rim()
		var covered := _covered_areas(board)
		if not covered.is_empty() and board._covered_names() == 0:
			return "the rim beginning at %.2f covers %s and the layout does not count it" % [start, covered]
	return ""


## The term run out with the voters set against the player: the night of the election lost, with the
## parties, the causes and the pledges, stands whole in the window. "" when all is well.
func _lost_night() -> String:
	var early := await _run_out(-1.0)
	if early != "":
		return early
	if not main.lost or not _is_up(main._dialog) or main._dialog.title != "Election night":
		return "no election was lost by month %d" % int(main.game.steps_done())
	await _open()
	await _shot("night-lost")
	if main._dialog.find_child("pledge_verdicts", true, false) == null or main.politics.night_causes.is_empty():
		return "the night of the election lost leaves out the pledges or the causes"
	return "\n".join(await _fits(main._dialog.card, "the night of an election lost"))


## The same term with the voters for the player: the election won, then the end of the term with that
## election's result, then the pledges of the next. "" when all is well.
func _won_night() -> String:
	var early := await _run_out(1.0)
	if early != "":
		return early
	if main.lost or not _is_up(main._dialog) or main._dialog.title != "Election night":
		return "no election was won by month %d" % int(main.game.steps_done())
	main._dialog.close()
	await _settle()
	if not _is_up(main._dialog) or main._dialog.title != "End of term" or main.pledge_sheet != null:
		return "the term does not end after its election"
	if not _words(main._dialog.body).has("The election, May 2022"):
		return "the end of the term says %s" % [_words(main._dialog.body)]
	await _open()
	await _shot("end-of-term")
	main._dialog.close()
	await _settle()
	if not await _until(func() -> bool: return _is_up(main.pledge_sheet), 10.0):
		return "no pledges for the new term"
	# Three others made for the new term: the board keeps its places, and the next election is in May too.
	var places := _places()
	for p in main.offered_pledges().slice(2, 5):
		main.pledge_choice.pick(str(p["row"]))
	(main.pledge_sheet.find_child("make_pledges", true, false) as Button).pressed.emit()
	var moved := await _moved_from(places)
	if moved != "":
		return "the new term's pledges made, %s" % moved
	if main.board.centre.get("election") != "Election in 60 months":
		return "after May 2022 the centre says %s" % main.board.centre.get("election")
	# The seats the centre gives are those of election night, which left out partners no longer needed.
	var won := 0.0
	var seats: PackedFloat64Array = main.game.cells("seats")["values"]
	var governing: PackedFloat64Array = main.game.cells("governing")["values"]
	for i in seats.size():
		won += seats[i] * governing[i]
	if not str(main.board.centre.get("seats")).begins_with("%d seats" % roundi(won)):
		return "election night gave the government %d seats, the centre %s" % [roundi(won), main.board.centre.get("seats")]
	main.game.set_lever("basic_rate", 0.21)
	main.advance(1)
	moved = await _moved_from(places)
	if moved != "":
		return "the new term's first month, %s" % moved
	if main._chip[main._approval_key()]["button"].get_meta("change").text == "":
		return "approval moves the month after an election won, and the top bar does not say so"
	# Partners no longer needed left the government with the election: a group's approval counts their voters too,
	# so before and after are not one figure.
	if main.government_changed_since(main.game.steps_done() - 1, true):
		var groups: Array = _report_lines("Most affected").filter(func(line): return str(line["key"]).begins_with("group:"))
		if not groups.is_empty():
			return "the month after the partners left, the report says %s" % [groups.map(func(line): return line["text"])]
	var wrong := await _marks()
	return wrong if wrong != "" else await _situations()


## The strip after five years: a situation over a year old says the year it began and stands behind the rest, and one
## the player has pledged to bring about is good. "" when so.
func _situations() -> String:
	main.close_popup()
	var flags: Array = main._flags()
	var old: Array = flags.filter(func(f): return bool(f.get("standing", false)))
	if old.is_empty():
		return "no situation is a year old by %s" % main.fmt.month_name(main.game.steps_done())
	if flags.slice(flags.size() - old.size()) != old:
		return "the strip's order is %s" % [flags.map(func(f): return f["text"])]
	for f in flags:
		if str(f["key"]).begins_with("situation_") and not str(f["name"]).begins_with("events_"):
			var since: int = main.situation_onset(str(f["row"]))
			var aged: bool = main.game.steps_done() - since > 12
			var year := " since %s" % main.fmt.month_name(since).get_slice(" ", 1)
			if aged != bool(f["standing"]) or aged != str(f["text"]).ends_with(year):
				return "a situation on since %s reads \"%s\"" % [main.fmt.month_name(since), f["text"]]
	var falling: Array = main.situations.filter(func(s): return str(s["name"]) == "migration_falling")
	for pledged in [true, false]:
		main.game.set_params({"pledge_net_migration_annual": pledged})
		await _answer_each()
		main.advance(1)
		await _settle()
		if main.game.latest("pledge_net_migration_annual_taken") != pledged:
			return "the pledge on net migration is not %s" % pledged
		if falling.is_empty() or main._situation_good(falling[0]) != pledged:
			return "with the pledge %s, net migration falling is %s" % [pledged, "bad" if pledged else "good"]
	return ""


## A chart of five years marks the bills that move its figure, not every answer given: the tax bill just
## passed on the budget balance, and nothing on the waiting list. "" when so.
func _marks() -> String:
	if not await _until(func() -> bool: return not main.effects_running and main.board.effects.has("basic_rate"), 240.0):
		return "the effects table never came"
	var bills: Array = main.game.changes().filter(func(c): return c["passed"] and main.board.holds(str(c["lever"])) != "")
	if bills.size() != 1 or main.game.changes().size() < 15:
		return "%d bills passed among %d changes" % [bills.size(), main.game.changes().size()]
	for row: String in ["budget_balance", "waiting_list"]:
		main.open_indicator(row)
		await _open()
		var marked: Array = main.indicator_card().chart.markers.map(func(m): return m["text"])
		if marked.size() != (1 if row == "budget_balance" else 0):
			return "the chart of %s marks %s" % [row, marked]
		await _shot("chart-" + row)
		main.close_popup()
		await _settle()
	return ""


## Runs the months on to the night of the next election, the voters moved for the player's side (1)
## or against it (-1). "" when nothing ends the term before it.
func _run_out(way: float) -> String:
	_params({"side_swing": 0.4 * way * (1.0 if str(main.scenario_path).contains("labour") else -1.0)})
	var months := 0
	while not (_is_up(main._dialog) and main._dialog.title == "Election night") and months < 60:
		months += 1
		await _answer_each()
		if _is_up(main._dialog):
			if main._dialog.title == "End of term":
				return "the term ends in %s, before its election" % main.fmt.month_name(int(main.game.steps_done()) - 1)
			main._dialog.close()
			await _settle()
		if main.report.visible:
			main.report.dismiss()
		main.advance(1)
		await _settle()
	return ""


## The run on to May 2022 with nothing more decided: the centre's seats, the box under the pledges and
## Parliament's table say what it gave, and a pledge is on course when it is kept there. "" when all is well.
func _election_ahead() -> String:
	if not await _until(func() -> bool: return main._outlook.get("at", -1) == main.game.steps_done(), 60.0):
		return "the run to the next election never came"
	var ahead: Dictionary = main._outlook["rows"]
	if main.fmt.month_name(int(main._outlook["election"])) != "May 2022" or ahead.get("election_now") != true:
		return "the run ends in %s, with no election" % main.fmt.month_name(int(main._outlook["election"]))
	var seats := "%d seats → %d · 322 to win" % [int(main.game.latest("player_side_seats")), int(ahead["player_side_seats"])]
	if main.board.centre.get("seats") != seats or (main.board.centre["seats_tone"] == "good") != (int(ahead["player_side_seats"]) >= 322):
		return "the centre says %s, the run %s" % [main.board.centre.get("seats"), seats]
	var since: int = main._election_before(main.game.steps_done() + 1)
	var moved := Format.signed((float(ahead["own_support"]) - main.game.series("own_support")[since - 1]) * 100.0, 1) + " pts"
	var vote: Array = main.pledge_tracker.vote_shown
	if vote.size() != 4 or vote[0] != ["Vote, May 2022", moved]:
		return "under the pledges stands %s, not %s" % [vote, moved]
	# The longest cause named there keeps clear of its figure's mark.
	main.pledge_tracker.show_vote("Vote, May 2022", -1.0, [["Borrowing since the election", -1.1, ""], ["Inflation since the election", -1.1, ""]], 3)
	await _settle()
	for line in main.pledge_tracker._vote.find_children("vote_*", "Button", false, false):
		var words: Label = line.get_child(0).get_node("name")
		var figure: Label = line.get_child(0).get_node("figure")
		var end := words.global_position.x + words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
		var starts: float = figure.global_position.x - Palette.mark_room(figure.get_theme_font_size("font_size"))
		if end > starts - 4.0:
			return "\"%s\" ends at %.0f and the mark of %s starts at %.0f" % [words.text, end, figure.text, starts]
	main._show_vote()
	for p in main.pledge_tracker.shown:
		if p["verdict"] != ("On course" if float(ahead["pledge_%s_progress" % p["row"]]) >= 1.0 else "Off course"):
			return "%s reads %s; the run brings it %s of the way" % [p["label"], p["verdict"], ahead["pledge_%s_progress" % p["row"]]]
	main.open_overlay("parliament")
	await _settle()
	var causes: Array = main.politics.causes_shown
	var then: Label = main.politics.find_child("cause_all_then", true, false)
	if causes.size() < 3 or then == null or then.text != moved:
		return "Parliament's causes %s come to %s at the election, not %s" % [causes, then.text if then != null else "nothing", moved]
	await _shot("parliament")
	main.close_overlay()
	await _settle()
	# A bill put is in the run, and one withdrawn is out of it.
	main.open_node("policy:income_tax")
	await _open()
	main.type_lever("basic_rate", 26.0)
	if not await _until(func() -> bool: return main._outlook["rows"]["own_support"] != ahead["own_support"], 60.0):
		return "a penny on income tax put the run to the election nowhere else"
	main.policy_card().lever_cancelled.emit("basic_rate")
	if not await _until(func() -> bool: return main._outlook["rows"]["own_support"] == ahead["own_support"], 60.0):
		return "the bill withdrawn is still in the run to the election"
	main.close_popup()
	await _settle()
	return ""
