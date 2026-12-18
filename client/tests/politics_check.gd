extends SceneTree
## Stage S5.5: the politics panel and election night, through the interface.
##   --expect=office  (models/uk/scenarios/2025.toml) after a month the panel shows the 2024
##                    House and the next election in July 2029;
##   --expect=lost    (models/uk/scenarios/early_election.toml) the election in the second
##                    month is announced, the player has lost office, and time stops;
##   --expect=run     (stage S17, the same scenario) a year asked for in one go runs across
##                    that election: it is announced all the same, the player has lost
##                    office, no question is put, and time stops.
## Stage S37: with --expect=office, then a large unfunded tax cut (the basic rate and VAT to 15%)
## and a year waited: Parliament names the causes of approval, largest first, borrowing among them
## at the model's own figure (approval_part_finances in points) and a link to the Budget balance;
## the year's report names the move and its three largest causes.
## Stage S43.2: --expect=elected (models/uk2017/scenarios/2017_*.toml) the second month is the
## general election of June 2017: election night is announced with the player in office, the
## player's own party and its seats (--own=NAME, --seats=N) beside the verdict, the government's
## parties (--government=A+B) under it; the panel then shows the new House (--house=N,N,...),
## and Parliament opens.

const Format := preload("res://scripts/format.gd")

var main: Control


func _initialize() -> void:
	var expect := "office"
	var given := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expect="):
			expect = arg.substr(9)
		elif arg.begins_with("--") and arg.contains("="):
			given[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	if main.failed or main.politics.settings.is_empty():
		return _fail("no politics panel")
	main.advance({"office": 1, "lost": 2, "elected": 2}.get(expect, 12))
	await _settle()
	for i in 30:
		await process_frame
	var panel = main.politics
	if expect == "elected":
		var problem: String = await _elected(given)
		if problem != "":
			return _fail(problem)
	elif expect == "office":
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
		# Stage S34: the core vote is gone, and with it the parties' "Core" column.
		for cell in panel._grid.get_children():
			if cell is Label and (cell as Label).text == "Core":
				return _fail("the parties' table still has a Core column")
		var causes := await _approval_causes()
		if causes != "":
			return _fail(causes)
		print("politics: the 2024 House, the government's poll rating, the July 2029 election and the issues shown; %d stances as scales; %d places; after a year of unfunded tax cuts the causes of approval named (%s)" % [
			want_stances, panel._place_rows.size(), ", ".join(panel.causes_shown.map(func(c): return "%s %s" % c))])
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


## Stage S43.2: the opening election of a 2017 game (its second month), won. "" when all is well, else what is wrong.
func _elected(given: Dictionary) -> String:
	var dialog = main._dialog
	if dialog == null or not dialog.visible or dialog.title != "Election night":
		return "election night was not announced in the second month (%d months, election %s, dialog %s, notice %s)" % [main.game.steps_done(), main.game.latest("election_now"), dialog.title if dialog != null else "none", main.notice_text()]
	var said: Array = dialog.find_children("verdict", "Label", true, false)
	# Stage S43.3: the first round of Brexit talks waits in July 2017; a question waiting holds the
	# months, as in office. The months stop for nothing else.
	var held: bool = main.game_over() or (not main.can_advance() and main.unanswered_dilemmas().is_empty())
	if said.is_empty() or said[0].text == "Out of office" or main.lost or held:
		return "the player is out of office after the opening election"
	var own: Array = dialog.find_children("own_party", "", true, false)
	var own_text := PackedStringArray()
	if not own.is_empty():
		for label in own[0].find_children("*", "Label", true, false):
			own_text.append((label as Label).text)
	var want_own := [str(given.get("own", "")).replace("+", " ").to_upper(), "%s seats" % given.get("seats", "")]
	if own_text.size() < 2 or own_text[0].to_upper() != want_own[0] or own_text[1] != want_own[1]:
		return "election night shows your party as %s, not %s" % [own_text, want_own]
	var verdict: Array = main.politics.last_verdict
	var names := str(given.get("government", "")).replace("+", " ")
	if verdict.is_empty() or str(verdict[0]) != names:
		return "election night's government is %s, not %s" % [verdict, names]
	dialog.close()
	await _settle()
	var panel = main.politics
	var seats := PackedStringArray()
	for row in panel._rows:
		seats.append(row["cells"][3].text)
	if seats != PackedStringArray(str(given.get("house", "")).split(",")):
		return "the House after the election is %s" % [seats]
	main.open_overlay("parliament")
	await _settle()
	if main.overlay_open() != "parliament" or not panel.is_visible_in_tree():
		return "Parliament did not open"
	main.close_overlay()
	await _settle()
	print("politics: the opening election announced, won; %s with %s; %s governing; the House %s; Parliament opens" % [
		own_text[0], own_text[1], names, ",".join(seats)])
	return ""


## Stage S37: a large unfunded tax cut, a year waited (every question answered, a leadership vote
## never faced), and the causes of approval checked on Parliament's sheet and in the report.
## "" when all is well, else what is wrong.
func _approval_causes() -> String:
	main.close_overlay()
	await _settle()
	for lever in ["basic_rate", "vat_rate"]:
		main.type_lever(lever, 15.0)
		await _settle()
	main.close_popup()
	await _settle()
	var cut: int = main.game.steps_done()
	for month in 12:
		for i in 6:
			if main.unanswered_dilemmas().is_empty():
				break
			var d: Dictionary = main.unanswered_dilemmas()[0]
			var answer := 1
			var options: Array = d.get("options", [])
			for k in options.size():
				if not str(options[k].get("label", "")).to_lower().contains("vote"):
					answer = k + 1
					break
			main.answer_dilemma(str(d["name"]), answer)
			await _settle()
		main.advance(1)
		await _settle()
		if main.lost:
			return "the government fell in the year after the tax cut"
	if float(main.game.latest("basic_rate")) > 0.151 or float(main.game.latest("vat_rate")) > 0.151:
		return "the tax cut did not pass: the basic rate %s, VAT %s" % [main.game.latest("basic_rate"), main.game.latest("vat_rate")]
	if main.report.visible:
		main.report.dismiss()
	main.open_overlay("parliament")
	await _settle()
	var panel = main.politics
	var shown: Array = panel.causes_shown
	var borrowing := float(main.game.latest("approval_part_finances")) * 100.0
	var want := Format.signed(borrowing, 1) + " pts"
	var row := shown.filter(func(c): return str(c[0]) == "Borrowing since the election")
	if row.is_empty() or str(row[0][1]) != want or borrowing > -0.5:
		return "Parliament's causes of approval read %s; borrowing is %s" % [shown, want]
	var sizes := shown.map(func(c): return absf(str(c[1]).replace(Format.MINUS, "-").replace(" pts", "").to_float()))
	for i in sizes.size() - 1:
		if sizes[i] < sizes[i + 1]:
			return "Parliament's causes of approval are not largest first: %s" % [shown]
	var link: Button = panel.find_child("cause_%d" % shown.find(row[0]), true, false) as Button
	if link == null or not link.is_visible_in_tree():
		return "the borrowing row is no link to the Budget balance"
	link.pressed.emit()
	await _settle()
	var card = main.indicator_card()
	if card == null or str(card.row) != "budget_balance":
		return "the borrowing row did not open the Budget balance's card"
	main.close_popup()
	main.close_overlay()
	await _settle()
	var lines: Array = main._approval_turns(cut + 1)
	if lines.size() < 2 or str(lines[0]["name"]) != "Your party" \
			or not lines.slice(1).any(func(l): return str(l["name"]) == "Borrowing since the election" and str(l["key"]) == "indicator:budget_balance") \
			or lines.size() > 4:
		return "the year's report on approval reads %s" % [lines.map(func(l): return l["text"])]
	return ""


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
