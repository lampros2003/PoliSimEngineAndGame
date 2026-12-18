extends SceneTree
## Stage S13.4: the people, through the real bridge (models/uk/scenarios/2025.toml). After
## three months: a group's popup shows the approval the model has for it, and the drivers
## shown are the model's; Northern Ireland shows "none" in Parliament's places (stage S25: it was a dash), not a percentage; eight households
## are shown for a group, each in it (its flag asked for as a column); a household's account
## adds up to its net income; a basic rate of 21% shows, in "In a year", high incomes'
## approval falling by more than low incomes'; pointing at Income tax shows the budget
## balance and unemployment going up (stage S14.1: green and red, as every link is by whether
## it is good for what it reaches). Then models/valmora, which has no groups, gets a board
## with an empty middle.

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	main.advance(3)
	await _settle()
	if main.failed or main.game.steps_done() != 3:
		return _fail("the game did not play three months")
	var board = main.board
	# The young: approval and drivers as the model has them.
	main.open_node("group:young")
	await process_frame
	var card = main.group_card()
	if main.popup_kind() != "group" or card == null:
		return _fail("the young's node opened %s" % main.popup_kind())
	var approval: float = main.game.latest("approval_young")
	var cells: Dictionary = main.game.cells("group_approval")
	if card.index < 0 or not is_equal_approx(cells["values"][card.index], approval) or str(cells["labels"][card.index]) != "The young":
		return _fail("the young are member %d of the groups: %s" % [card.index, cells])
	if card.approval_text != main.fmt.value(main.rows["approval_young"], approval, true, false) or not card.approval_text.ends_with("%"):
		return _fail("the young's popup shows %s, the model %s" % [card.approval_text, approval])
	var drivers: Array = main._group_drivers()
	# Stage S15.1: as many drivers as the scenario names (six since stage S13.8).
	if card.drivers_shown.size() != drivers.size() or drivers.is_empty():
		return _fail("drivers shown: %s" % [card.drivers_shown])
	var moving := false
	for i in mini(5, drivers.size()):
		var model: float = main.game.cells(drivers[i][1])["values"][card.index]
		if card.drivers_shown[i][0] != drivers[i][0] or not is_equal_approx(card.drivers_shown[i][1], model):
			return _fail("driver %s shows %s, the model %s" % [drivers[i][0], card.drivers_shown[i][1], model])
		moving = moving or model != 0.0
	if not moving:
		return _fail("no driver moved the young in three months")
	# Eight households of the group, each in it.
	for i in 1200:
		if not card.records.is_empty():
			break
		await process_frame
	if card.records.size() != 8:
		return _fail("%d households shown for the young" % card.records.size())
	for record in card.records:
		if record.get("household_in_young") != true:
			return _fail("household %s is not among the young: %s" % [record.get("id"), record])
	var shown_before: Array = card.records.duplicate(true)  # stage S21: for after a load, below
	# A household's account adds up as shown.
	var young_text: String = card.approval_text
	card.household_opened.emit(card.records[0])
	await process_frame
	if main.popup_kind() != "household":
		return _fail("a household opened %s" % main.popup_kind())
	var account = main.popup.content
	var total := 0.0
	for line in account.lines:
		total += float(line[1])
	if account.lines.size() != 5 or absf(total - account.net) > float(main.fmt.minor):
		return _fail("the account %s adds to %s, its net income %s" % [account.lines, total, account.net])
	var net_text: String = main.fmt.money(account.net)
	main.close_popup()
	# Stage S21: saved and loaded straight away, the young's popup shows the same eight
	# households with the same figures, before any month has run (the save runs its last
	# month again), and no note about their absence.
	var saved_to: String = main.save_path
	main.save_path = ProjectSettings.globalize_path("user://people_check.psave")
	main.save_game()
	await _settle()
	var save_size := FileAccess.get_file_as_bytes(main.save_path).size()
	var load_started := Time.get_ticks_msec()
	main.load_game()
	await _settle()
	var load_ms := Time.get_ticks_msec() - load_started
	DirAccess.remove_absolute(main.save_path)
	main.save_path = saved_to
	if main.failed or main.game.steps_done() != 3:
		return _fail("loading the save gave month %d" % main.game.steps_done())
	main.open_node("group:young")
	await process_frame
	var loaded_card = main.group_card()
	for i in 1200:
		if loaded_card == null or not loaded_card.records.is_empty() or loaded_card._homes_note.text == loaded_card.none_found:
			break
		await process_frame
	if loaded_card == null or loaded_card.records != shown_before or loaded_card._homes_note.visible:
		return _fail("after a load the young show %d households (%s), before %d" % [
			0 if loaded_card == null else loaded_card.records.size(),
			"" if loaded_card == null else loaded_card._homes_note.text, shown_before.size()])
	main.close_popup()
	print("people: saved in month 3 (%d bytes) and loaded in %d ms, the same eight households at once" % [save_size, load_ms])
	# Northern Ireland: no governing candidate, so a dash (stage S15.1: while the scenario has it
	# on the ring; the regions are leaving it).
	if board.nodes.has("group:northern_ireland"):
		main.open_node("group:northern_ireland")
		await process_frame
		var ni = main.group_card()
		if ni.approval_text != "–" or str(board.nodes["group:northern_ireland"]["value"]) != "–":
			return _fail("Northern Ireland shows %s (board %s)" % [ni.approval_text, board.nodes["group:northern_ireland"]["value"]])
		main.close_popup()
	# Stage S25: in Parliament's Approval by place, Northern Ireland (no governing candidate) says
	# "none" in its cell, as the map does: a dash means not yet known (rule 8); no sentence under
	# the table explains it.
	var ni_said := "not in Parliament's places"
	main.open_overlay("parliament")
	await process_frame
	for row in main.politics.get("_place_rows"):
		if str(row["label"]) == "Northern Ireland":
			ni_said = str(row["cells"][2].text)
	main.close_overlay()
	if ni_said != "none" or main.politics.find_child("notes", true, false) != null:
		return _fail("Northern Ireland's approval in Parliament reads '%s' (a note under the table: %s)" % [ni_said, main.politics.find_child("notes", true, false) != null])
	# Stage S15.3: a belief group's popup says which stance moves it. Stage S30: under its rows, where
	# "Where the government stands" is no longer a row of its own (each law moved has one).
	var stance_said := "no belief groups"
	if board.nodes.has("group:socialists"):
		main.open_node("group:socialists")
		await process_frame
		var soc = main.group_card()
		var named: bool = soc.drivers_shown.any(func(d): return str(d[0]) in ["Where the government stands", "The government's decisions"])
		if named or not soc.stance_text.contains("State or market"):
			return _fail("the Socialists' popup: drivers %s, stance %s" % [soc.drivers_shown.map(func(d): return d[0]), soc.stance_text])
		stance_said = soc.stance_text
		main.close_popup()
		await _settle()
	# Stage S15.3: tougher sentencing: the Conservatives warm to it, the Liberals cool, in a year.
	var order := ""
	if board.nodes.has("policy:sentencing") and board.nodes.has("group:conservatives"):
		main.type_lever("sentencing", 3.0)
		await _settle()
		var sentencing = main.policy_card()
		for i in 600:
			if not sentencing.year_all_groups.is_empty() and not sentencing.measuring:
				break
			await process_frame
		var moved := {}
		for g in sentencing.year_all_groups:
			moved[g[0]] = g[1]
		if not moved.get("Conservatives", 0.0) > 0.0 or not moved.get("Liberals", 0.0) < 0.0:
			return _fail("tougher sentencing, in a year: Conservatives %s, Liberals %s" % [moved.get("Conservatives"), moved.get("Liberals")])
		order = "tougher sentencing: Conservatives %+.2f pts, Liberals %+.2f pts in a year" % [moved["Conservatives"] * 100.0, moved["Liberals"] * 100.0]
		main.game.cancel_lever("sentencing")
		main.close_popup()
		await _settle()
	# Raising the basic rate: high incomes turn against it more than low incomes.
	main.type_lever("basic_rate", 21.0)
	await _settle()
	var policy = main.policy_card()
	for i in 600:
		if not policy.year_shown.is_empty():
			break
		await process_frame
	var groups := {}
	for g in policy.year_all_groups:
		groups[g[0]] = g[1]
	var shown: Array = policy.year_groups.map(func(g): return g[0])
	if not shown.has("High incomes") or not groups.get("High incomes", 0.0) < 0.0 or not groups["High incomes"] < groups.get("Low incomes", 0.0):
		return _fail("in a year, the groups: %s (shown %s)" % [groups, shown])
	main.close_popup()
	await _settle()
	# Income tax's links, with the basic rate still waiting: the budget balance up, unemployment
	# up, and the groups the change waiting moves. Stage S35: the check cancelled the change
	# behind the board's back first (game.cancel_lever) and pointed at a board that still showed
	# it waiting; a refresh coming in between (the next month's look ahead, S35) took the groups'
	# lines away. The waits end on what they wait for, capped by the clock, not a count of frames.
	await _until(func() -> bool: return main.board.effects.has("basic_rate") and not main.effects_running, 300.0)
	# Stage S15.3: the order stance moves with tougher sentencing in the effects table too.
	if order != "":
		await _until(func() -> bool: return main.board.effects.has("sentencing") and not main.effects_running, 300.0)
		if not float(main.board.effects.get("sentencing", {}).get("stance_order", 0.0)) > 0.0:
			return _fail("tougher sentencing does not move the order stance: %s" % main.board.effects.get("sentencing", {}).get("stance_order"))
	main.hover("policy:income_tax")
	var signs := {}
	for link in board._links:
		signs[link["to"]] = link["sign"]
	if signs.get("indicator:budget_balance", 0.0) != 1.0 or signs.get("indicator:unemployment_rate", 0.0) != 1.0:
		return _fail("pointing at Income tax: %s" % [signs])
	var group_links: Array = signs.keys().filter(func(k): return str(k).begins_with("group:"))
	if group_links.is_empty():
		return _fail("pointing at Income tax shows no group")
	# Stage S14.1: a link's colour says whether it is good for what it reaches: the balance
	# up is good, unemployment up bad, a group's approval down bad.
	for link in board._links:
		var better := str(board.nodes[link["to"]]["better"])
		var want := "steady" if better == "" else ("better" if (float(link["sign"]) > 0.0) == (better == "high") else "worse")
		if str(link["tone"]) != want:
			return _fail("the link to %s (sign %s, better %s) is %s" % [link["to"], link["sign"], better, link["tone"]])
	if board._links.filter(func(l): return l["to"] == "indicator:budget_balance")[0]["tone"] != "better" 			or board._links.filter(func(l): return l["to"] == "indicator:unemployment_rate")[0]["tone"] != "worse":
		return _fail("Income tax's links to the balance and unemployment are not green and red")
	main.hover("")
	# The basic rate taken back as a player does, from its card.
	main.open_node("policy:income_tax")
	await _settle()
	main.policy_card().lever_cancelled.emit("basic_rate")
	main.close_popup()
	await _settle()
	if main.game.pending().has("basic_rate") or not (board.nodes["policy:income_tax"]["ahead"] as Dictionary).is_empty():
		return _fail("the basic rate is still waiting after Undo")
	var laws_said: Variant = await _laws_shown()
	if laws_said is bool:
		return
	var steps_said: Variant = await _steps_shown()
	if steps_said is bool:
		return
	var drift_said: Variant = await _drift_shown()
	if drift_said is bool:
		return
	var marks_said: Variant = _chart_marks()
	if marks_said is bool:
		return
	# A model without groups: an empty middle, nothing overlapping.
	board.size = Vector2(1440, 900 - main.BAR_HEIGHT)
	main.start(main.find_file("models/valmora/scenarios/term.toml"))
	await _settle()
	if not board.keys_of("group").is_empty() or not board.overlaps().is_empty() or main.failed:
		return _fail("valmora's board: %d groups, %s" % [board.keys_of("group").size(), board.overlaps()])
	print("people: the young back the government at %s, as the model has it, its six drivers the model's; Northern Ireland's approval in Parliament says none; eight of the young's households, all young, one's account adding up (%s); a 21%% basic rate costs high incomes %.2f pts and low incomes %.2f; Income tax links the budget balance and unemployment up, and %d groups; %s; the Socialists: %s; %s; %s; %s; valmora's board has no groups" % [
		young_text, net_text, groups["High incomes"] * 100.0, groups.get("Low incomes", 0.0) * 100.0, group_links.size(), order, stance_said, laws_said, steps_said, drift_said + "; " + str(marks_said)])
	quit(0)


## Stage S30: a law counts by how far it stands from 2024, and the cards show it. With nothing
## moved, the motorists' card has no law's row and no "Policies that matter most to them"; fuel
## duty 10p up and a month run, it has a row named Fuel duty whose figure is the model's slope
## times the law's row times 100, the board's table has it, and its policy card shows the 2024
## tick and "Most affected now"; an untouched policy shows neither; fuel duty put back and a month
## run, the row and the table's entry are gone. Returns what it found in words, or false.
func _laws_shown() -> Variant:
	var g := "group:motorists"
	var p: String = main.board.policy_of("fuel_duty")
	main.open_node(g)
	await _settle()
	var card = main.group_card()
	var lumps: Array = card.rows_listed.filter(func(r): return str(r[0]) in ["The government's decisions", "Where the government stands"])
	if card == null or not card.laws_listed.is_empty() or not lumps.is_empty() or card.find_child("fold_policies_that_matter_most_to_them", true, false) != null:
		_fail("nothing moved, the motorists' card: laws %s, rows %s" % [card.laws_listed, card.rows_listed])
		return false
	main.close_popup()
	var start: float = float(main._start_of("fuel_duty"))
	main.type_lever("fuel_duty", start + 10.0)
	await _settle()
	main.close_popup()
	await _month()
	if is_equal_approx(float(main.game.latest("fuel_duty")), start):
		_fail("fuel duty 10p up did not pass: %s" % main.game.changes())
		return false
	var table: Dictionary = main._law_table()
	if not table.has(p) or not (table[p] as Dictionary).has(g) or main.board.standing_weight(p, g) != [table[p][g], true, true]:
		_fail("the board's table after fuel duty 10p up: %s; the board's weight %s" % [table.get(p), main.board.standing_weight(p, g)])
		return false
	if table.keys().any(func(k): return not main.board.policy_node(k).size() > 0) or (table[p] as Dictionary).keys().any(func(k): return not main.board.nodes.has(k)):
		_fail("the table's keys are not the board's: %s" % [table])
		return false
	main.open_node(g)
	await _settle()
	card = main.group_card()
	var model: float = main.game.cells("group_slope")["values"][card.index] * main.game.cells("group_law_fuel_duty")["values"][card.index] * 100.0
	var row: Array = card.laws_listed.filter(func(l): return l[0] == p)
	var said: Array = card.rows_listed.filter(func(r): return r[0] == main.board.nodes[p]["label"])
	if row.is_empty() or absf(float(row[0][2]) * 100.0 - model) > 1e-9 or said.is_empty() or not str(said[0][2]).ends_with(" pts") \
			or card.find_child("fold_policies_that_matter_most_to_them", true, false) != null:
		_fail("fuel duty 10p up, the motorists' card: laws %s, rows %s, the model %.4f pts" % [card.laws_listed, card.rows_listed, model])
		return false
	var figure := "%s %s" % [said[0][0], said[0][2]]
	main.close_popup()
	main.open_node(p)
	await _settle()
	var fuel = main.policy_card()
	var slider: HSlider = fuel._rows["fuel_duty"]["slider"]
	var strongest: Array = (table[p] as Dictionary).keys()
	strongest.sort_custom(func(a, b): return absf(float(table[p][a])) > absf(float(table[p][b])))
	var top: String = strongest[0]
	var now_moves: Array = fuel.groups_now.filter(func(r): return r[0] == main.board.nodes[top]["label"])
	if not slider.has_meta("at_2024") or not (fuel._rows["fuel_duty"]["caption"] as Control).visible or now_moves.is_empty() \
			or absf(float(now_moves[0][1]) * 100.0 - float(table[p][top])) > 1e-9 or not (fuel.find_child("groups_now", true, false) as Control).visible:
		_fail("fuel duty's card, moved: 2024 tick %s, groups now %s" % [slider.has_meta("at_2024"), fuel.groups_now])
		return false
	var groups_now: int = fuel.groups_now.size()
	main.close_popup()
	var other: String = main.board.policy_of("tobacco_duty")
	main.open_node(other)
	await _settle()
	var tobacco = main.policy_card()
	var tick: bool = (tobacco._rows["tobacco_duty"]["slider"] as HSlider).has_meta("at_2024")
	if tick or not tobacco.groups_now.is_empty() or (tobacco.find_child("groups_now", true, false) as Control).visible \
			or tobacco.field_text("tobacco_duty") != "2024 rates":
		_fail("tobacco duty's card, untouched: 2024 tick %s, groups now %s, field %s" % [tick, tobacco.groups_now, tobacco.field_text("tobacco_duty")])
		return false
	main.close_popup()
	main.type_lever("fuel_duty", start)
	await _settle()
	main.close_popup()
	await _month()
	main.open_node(g)
	await _settle()
	card = main.group_card()
	if main._law_table().has(p) or card.laws_listed.any(func(l): return l[0] == p):
		_fail("fuel duty put back: the table %s, the motorists' laws %s" % [main._law_table(), card.laws_listed])
		return false
	main.close_popup()
	await _settle()
	return "fuel duty 10p up: the motorists' card reads %s, the model's figure, and its card the 2024 tick and %d groups now; put back, no row" % [figure, groups_now]


## Stage S30: "One step up in" on a group's card: once the effects table is measured, the laws in
## force whose next step up moves the group most, each its board effect (as for a rise, a tenth of
## the strength in points), the strongest first, at most five, each a "+" step and a link to its
## card; with no effects measured, no section and no word of measuring. Returns words, or false.
func _steps_shown() -> Variant:
	var until := Time.get_ticks_msec() + 180000
	while (main.effects_running or main.board.effects.is_empty()) and Time.get_ticks_msec() < until:
		await process_frame
	var g := "group:motorists"
	var row := str(main.board.nodes[g]["row"]).trim_prefix("-")
	main.open_node(g)
	await _settle()
	var card = main.group_card()
	card._update_steps()
	var fold: Control = card.find_child("fold_one_step_up_in", true, false)
	var listed: Array = card.steps_listed.duplicate()
	# What the table says, worked out here: each policy on the board with a step up, its first lever's effect.
	var want := []
	for p in main.board.keys_of("policy"):
		var lever := str(main.board.nodes[p]["levers"][0])
		if main.board.effects.has(lever) and (main.board.effects[lever] as Dictionary).has(row) \
				and main._step_up(main.entries.get(lever, {}), main.game.latest(lever)) != null:
			want.append([str(main.board.nodes[p]["label"]), float(main.board.effects[lever][row]) / 10.0])
	want.sort_custom(func(a, b): return absf(float(a[1])) > absf(float(b[1])))
	var sorted := true
	for i in range(1, listed.size()):
		sorted = sorted and absf(float(listed[i - 1][2])) >= absf(float(listed[i][2]))
	if fold == null or not fold.visible or listed.is_empty() or listed.size() > 5 or not sorted or want.is_empty() \
			or str(listed[0][0]) != str(want[0][0]) or absf(float(listed[0][2]) - float(want[0][1])) > 1e-9 \
			or listed.any(func(r): return not str(r[1]).begins_with("+") or not str(r[3]).ends_with(" pts")):
		_fail("the motorists' steps: %s; the table's strongest %s" % [listed, want.slice(0, 3)])
		return false
	# Nothing measured: no section, and nothing said of measuring.
	var held: Dictionary = main.board.effects
	main.board.effects = {}
	card._update_steps()
	var hidden: bool = not fold.visible and card.find_children("*", "Label", true, false).all(func(l): return not str(l.text).to_lower().contains("measur"))
	main.board.effects = held
	card._update_steps()
	if not hidden or not fold.visible:
		_fail("the motorists' steps with no effects measured: shown %s" % fold.visible)
		return false
	# A step's name opens its policy's card.
	var first: Button = card.find_child("steps", true, false).get_child(0).get_child(0).get_child(0)
	var name := first.text
	first.pressed.emit()
	await _settle()
	var opened = main.policy_card()
	if opened == null or main.board.nodes.get(opened.key, {}).get("label", "") != name:
		_fail("the step %s opened %s" % [name, opened.key if opened != null else "nothing"])
		return false
	main.close_popup()
	await _settle()
	return "one step up: the motorists' strongest is %s %s, %s, the table's" % [listed[0][0], listed[0][1], listed[0][3]]


## Stage S30: a chart's value axis: marks of at most two places in their unit, at most six of them,
## never all ending in a nought they share ("23.500%" over "23.475%" was read as too fine). A share
## creeping from 23.40% to 23.50%, a share of a few hundredths of a point, GDP and fuel duty in pence.
func _chart_marks() -> Variant:
	var Chart := preload("res://scripts/chart.gd")
	var share: Dictionary = main.rows.get("share_smokers", {})
	var cases := [
		[share, PackedFloat64Array([0.2340, 0.23402, 0.2343, 0.2346, 0.2350])],
		[share, PackedFloat64Array([0.10601, 0.10603, 0.10606])],
		[main.rows.get(str(main.board.nodes["indicator:gdp"]["row"]), {}), PackedFloat64Array([2.91e14, 2.93e14, 2.97e14])],
		[main.entries.get("fuel_duty", {}), PackedFloat64Array([52.95, 52.95, 62.95])],
	]
	var read := []
	for c in cases:
		var chart := Chart.new()
		chart.fmt = main.fmt
		chart.entry = c[0]
		var series := [{"row": "", "label": "", "values": c[1], "color": Color.BLACK}]
		chart.series = series
		var r: Vector2 = chart._range(series)
		var ticks: PackedFloat64Array = Chart._ticks_for(r, chart._per_of(c[0], maxf(absf(r.x), absf(r.y))))
		var marks: PackedStringArray = chart._marks(ticks, c[0])
		chart.free()
		var places := 0
		var noughts := true
		for m in marks:
			var digits := m.split(".")
			var after := "" if digits.size() < 2 else digits[1].rstrip("%ptnbm £")
			places = maxi(places, after.length())
			noughts = noughts and after.ends_with("0")
		if marks.size() < 2 or marks.size() > 6 or places > 2 or (noughts and places > 0):
			_fail("a chart's marks: %s (from %s)" % [marks, c[1]])
			return false
		read.append(" ".join(marks))
	return "chart marks %s" % [" | ".join(read)]


## Stage S30: a group that changes size with policy. Tobacco duty 50% up and two years run, the
## smokers' card shows a share below its first month's (or "…, heading for" a lower one) and links
## tobacco duty; the pensioners, who do not drift, show their share alone, with nothing that moves
## it. The socialists' stance is a link that opens Parliament at its scales; the public sector
## workers' mover is the NHS, a link to its card.
func _drift_shown() -> Variant:
	if (main.play.get("web", {}).get("group_drift", {}) as Dictionary).is_empty():
		return "no drift in this model"
	main.type_lever("tobacco_duty", 1.5)
	await _settle()
	main.close_popup()
	for i in 24:
		await _month()
	main.open_node("group:smokers")
	await _settle()
	var card = main.group_card()
	var first: float = main.game.series("share_smokers")[0]
	var now: float = main.game.latest("share_smokers")
	var lower: bool = now < first - 1e-6 or (card != null and card.heading_text != "" and card.share_text.ends_with(", heading for " + card.heading_text))
	var link: Button = card.find_child("drift_mover", true, false).get_child(1) if card != null else null
	var said: String = card.share_text if card != null else ""
	var ok: bool = card != null and not card.drift.is_empty() and lower and link != null and link.visible and link.text == "Tobacco duty" \
		and str(card.drift["mover"][1]) == main.board.policy_of("tobacco_duty")
	main.close_popup()
	await _settle()
	if not ok:
		_fail("tobacco duty up two years: the smokers' share %.4f from %.4f, card %s, drift %s" % [now, first, said, card.drift if card != null else {}])
		return false
	main.open_node("group:pensioner")
	await _settle()
	var still = main.group_card()
	var plain: bool = still.drift.is_empty() and still.heading_text == "" and not still.share_text.contains("heading for") \
		and not (still.find_child("drift_mover", true, false) as Control).visible
	main.close_popup()
	await _settle()
	if not plain:
		_fail("the pensioners do not drift, yet show %s (%s)" % [still.share_text, still.drift])
		return false
	# The socialists' stance opens Parliament at "Where the government stands".
	main.open_node("group:socialists")
	await _settle()
	var stance: Button = main.group_card().find_child("drift_mover", true, false).get_child(1)
	var stance_words := stance.text
	var linked: bool = stance.visible
	stance.pressed.emit()
	await _settle()
	var scales: Control = main.politics.find_child("stances", true, false)
	if not linked or main.overlay_open() != "parliament" or scales == null or not scales.is_visible_in_tree():
		_fail("the socialists' stance %s (a link: %s) opened %s, at its scales %s" % [stance_words, linked, main.overlay_open(), scales != null and scales.is_visible_in_tree()])
		return false
	main.close_overlay()
	await _settle()
	# The public sector workers drift, but no one law moves them: their share and its chart, and no
	# "Driven by" row.
	main.open_node("group:public_sector")
	await _settle()
	var public = main.group_card()
	var public_said: String = public.share_text
	var public_ok: bool = not public.drift.is_empty() and not (public.find_child("drift_mover", true, false) as Control).visible \
		and (public.find_child("share_chart", true, false) as Control).visible and public_said.ends_with("%")
	if not public_ok:
		_fail("the public sector workers' card: drift %s, share %s, a Driven by row %s" % [public.drift, public_said, (public.find_child("drift_mover", true, false) as Control).visible])
		return false
	main.close_popup()
	await _settle()
	return "tobacco duty 50%% up two years: the smokers' share %s (from %s), moved by Tobacco duty; the pensioners' share alone; the socialists' %s opens Parliament's scales, the public sector's share %s with no mover" % [said, main.fmt.percent(first), stance_words, public_said]


## Runs a month, answering any question first.
func _month() -> void:
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 1)
	await _settle()
	main.advance(1)
	await _settle()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


## Waits until `ready` holds or `seconds` have passed on the scene tree's clock.
func _until(ready: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if ready.call():
			return true
		await process_frame
	return ready.call()


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
