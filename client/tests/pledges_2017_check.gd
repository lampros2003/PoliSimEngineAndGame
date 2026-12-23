extends "res://tests/check.gd"
## Stage S43.8: the 2017 game's pledges, the supply question and the months after, through the
## interface, for the scenario given (either side). A new game, as from the start screen, opts in
## to the pledges: once May 2017 is in, a sheet offers the scenario's own list, judged at the
## election of May 2022, and fits 1366x768 with nothing to scroll. Three are made; the game opens
## again with them. Election night in June 2017 judges none and asks for none anew. The supply
## question is then put, and its sheet fits. A pledged statistic's card says its target is due by
## May 2022. The game runs on to June 2018 with every question given its first answer. With
## --shots=DIR the pledges' sheet, the supply sheet and the board of June 2018 are photographed
## ("pledges.png", "supply.png", "board-2018.png").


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
	var pick: Array = offered.slice(0, 3).map(func(p): return str(p["row"]))
	for r in pick:
		choice.pick(r)
	(main.pledge_sheet.find_child("make_pledges", true, false) as Button).pressed.emit()
	await _settle()
	if not await _until(func() -> bool: return main.game.steps_done() == 1 and main.pledge_sheet == null):
		return _fail("the pledges were not made")
	if main.pledges_made().size() != 3 or not main.pledge_tracker.visible:
		return _fail("the game made %d pledges" % main.pledges_made().size())
	# Election night, June 2017: no verdict on the pledges and no new ones asked for.
	main.advance(1)
	await _settle()
	if not (_is_up(main._dialog) and main._dialog.title == "Election night"):
		return _fail("no election night in June 2017")
	if main._dialog.find_child("pledge_verdicts", true, false) != null:
		return _fail("the election of June 2017 judges the pledges made for the next")
	main._dialog.close()
	await _settle()
	await _until(func() -> bool: return main.pledge_sheet != null, 1.0)
	if main.pledge_sheet != null:
		return _fail("the election of June 2017 asks for new pledges")
	if main.pledges_made().size() != 3:
		return _fail("after the election the game has %d pledges" % main.pledges_made().size())
	var said: Array = main.pledge_tracker.shown.map(func(p): return str(p["verdict"]))
	if said.any(func(v): return v == "Kept" or v == "Broken"):
		return _fail("after the June 2017 election the tracker says %s" % [said])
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
	await _settle()
	if main.pledges_made().size() != 3 or main.pledge_tracker.buttons.size() != 3:
		return _fail("in June 2018 the tracker shows %d pledges" % main.pledge_tracker.buttons.size())
	await _shot("board-2018")
	print("pledges_2017_check: %d pledges offered, judged in May 2022, the sheet fitting 1366x768; three made; none judged or asked for in June 2017; %s put and fitting; the card's target due by May 2022; on to June 2018 with the tracker" % [offered.size(), supply])
	quit(0)
