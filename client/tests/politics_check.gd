extends SceneTree
## Stage S5.5: the politics panel and election night, through the interface.
##   --expect=office  (models/uk/scenarios/2025.toml) after a month the panel shows the 2024
##                    House and the next election in July 2029;
##   --expect=lost    (models/uk/scenarios/early_election.toml) the election in the second
##                    month is announced, the player has lost office, and time stops;
##   --expect=run     (stage S17, the same scenario) a year asked for in one go runs across
##                    that election: it is announced all the same, the player has lost
##                    office, no question is put, and time stops.

var main: Control


func _initialize() -> void:
	var expect := "office"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expect="):
			expect = arg.substr(9)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	if main.failed or main.politics.settings.is_empty():
		return _fail("no politics panel")
	main.advance({"office": 1, "lost": 2}.get(expect, 12))
	await _settle()
	for i in 30:
		await process_frame
	var panel = main.politics
	if expect == "office":
		var seats := PackedStringArray()
		for row in panel._rows:
			seats.append(row["cells"][3].text)
		if seats != PackedStringArray(["411", "121", "72", "5", "4", "9", "4", "18", "6"]):
			return _fail("the House is not 2024's: %s" % [seats])
		if panel._election.text != "Next general election: July 2029, in 54 months":
			return _fail("the next election reads: " + panel._election.text)
		var figures: Dictionary = panel.figures_shown
		if figures.get("government") != "Centre-left" or figures.get("seats") != "411 of 650" \
				or not str(figures.get("polls", "")).ends_with("%") or not str(figures.get("turnout", "")).ends_with("%"):
			return _fail("the figures read: %s" % [figures])
		# Stage S26: "Approval" at the head is the top bar's own figure, and one party governing has
		# no "Coalition"; the parties' column is headed "Approval" too.
		var chip_value: String = main.fmt.percent(float(main.latest_value(main._approval_key())))  # the top bar's, as it ends
		if str(figures.get("polls", "")) != chip_value or figures.has("coalition") or panel.coalition \
				or (panel._grid.get_child(1) as Label).text != "Approval":
			return _fail("the head's approval is not the top bar's (%s, %s), or a single party's government has a total: %s" % [figures.get("polls", ""), chip_value, figures])
		if main.lost or not main.can_advance():
			return _fail("the game stopped")
		# Stage S8.3: the issues, nothing changed yet since the stand-in election (stage S17.1: a
		# nought without a sign; "+0.0%" was read here before).
		if not panel._issues.visible or panel.issues_shown.get("Health") != "0.0%" or panel.issues_shown.size() != 4:
			return _fail("the issues read: %s" % [panel.issues_shown])
		main.open_overlay("parliament")
		await _settle()
		if main.overlay_open() != "parliament" or not panel.is_visible_in_tree():
			return _fail("Parliament did not open")
		# Stage S15.3: the stances the scenario names, each a scale, and the country by place.
		var want_stances: int = main.play.get("web", {}).get("stances", []).size()
		if panel.stance_rows.size() != want_stances or panel._place_rows.size() != main.play.get("web", {}).get("places", []).size():
			return _fail("Parliament shows %d stances and %d places" % [panel.stance_rows.size(), panel._place_rows.size()])
		# Stage S30: each party's support is a bar with its core marked, from the model's `core_vote`;
		# a model without it shows no bar.
		var core: PackedFloat64Array = main.game.cells(panel.core_row).get("values", PackedFloat64Array()) if panel.core_row != "" else PackedFloat64Array()
		var shares: PackedFloat64Array = main.game.cells("vote_intention").get("values", PackedFloat64Array())
		var labels: PackedStringArray = main.game.cells("vote_intention").get("labels", PackedStringArray())
		var bars := 0
		for row in panel._rows:
			if (row["core"] as Control).visible:
				bars += 1
		if panel.core_row != "" and core.size() != labels.size():
			return _fail("the scenario names %s for the cores, the model gives %s" % [panel.core_row, core])
		if core.is_empty():
			if bars > 0 or not panel.cores_shown.is_empty():
				return _fail("bars of a core with no core in the model: %s" % [panel.cores_shown])
		else:
			for i in labels.size():
				if not row_visible(panel, i):
					continue
				var pair: Array = panel.cores_shown.get(labels[i], [])
				# A party under the panel's least share has no bar.
				if shares[i] < panel.CORE_LEAST:
					if not pair.is_empty() or (panel._rows[i]["core"] as Control).visible:
						return _fail("%s, at %.4f, has a bar" % [labels[i], shares[i]])
					continue
				if pair.size() != 2 or not is_equal_approx(float(pair[0]), shares[i]) or not is_equal_approx(float(pair[1]), core[i]):
					return _fail("%s's bar shows %s, the model's share %.4f and core %.4f" % [labels[i], pair, shares[i], core[i]])
				if shares[i] + 1e-9 < core[i]:
					return _fail("%s stands below its core: %.4f under %.4f" % [labels[i], shares[i], core[i]])
		print("politics: the 2024 House, the government's poll rating, the July 2029 election and the issues shown; %d stances as scales; %d places; %d parties' cores" % [want_stances, panel._place_rows.size(), bars])
	else:
		# Stage S22: the sheet is "Election night" either way; its verdict says the office is lost.
		var said: Array = main._dialog.find_children("verdict", "Label", true, false) if main._dialog != null else []
		if main._dialog == null or not main._dialog.visible or main._dialog.title != "Election night" or said.is_empty() or said[0].text != "Out of office":
			return _fail("election night was not announced")
		if not main.lost or main.can_advance():
			return _fail("the game did not stop when the player lost office")
		if expect == "run" and (main.game.steps_done() <= 2 or main.dilemma_title() != ""):
			return _fail("a year across the election: %d months run, a question %s" % [main.game.steps_done(), main.dilemma_title()])
		var steps: int = main.game.steps_done()
		main.advance(1)
		await _settle()
		if main.game.steps_done() != steps:
			return _fail("time moved on after the game ended")
		# Stage S31: with election night closed, the main button reads "New game" and is enabled;
		# "3 mo" and "1 yr" stay disabled. Space, on the board or on the button, and a kept press
		# start nothing: only a press of the button goes to the start screen.
		main._dialog.close()
		await _settle()
		var next: Button = main._advance[0]
		if next.text != "New game" or next.disabled or not main._advance[1].disabled or not main._advance[2].disabled:
			return _fail("out of office, the month buttons read '%s' (disabled %s, %s, %s)" % [next.text, next.disabled, main._advance[1].disabled, main._advance[2].disabled])
		main._month_key()
		main._queued = 1
		await _settle()
		next.grab_focus()
		var space := InputEventKey.new()
		space.keycode = KEY_SPACE
		space.physical_keycode = KEY_SPACE
		space.pressed = true
		root.push_input(space)
		await process_frame
		space = space.duplicate()
		space.pressed = false
		root.push_input(space)
		await _settle()
		if not main.started or main.start_screen != null or main.game.steps_done() != steps:
			return _fail("Space or a kept press started a new game, or ran a month")
		next.pressed.emit()
		await _settle()
		if main.started or main.start_screen == null:
			return _fail("the main button's New game did not go to the start screen")
		print("politics: election night announced%s, the player out of office, the game over; the main button reads New game and only its press starts one" % (" after a run of %d months across it" % steps if expect == "run" else ""))
	quit(0)


func row_visible(panel: Control, i: int) -> bool:
	return i < panel._rows.size() and (panel._rows[i]["swatch"] as Control).visible


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
