extends SceneTree
## Stage S9.1: a dilemma through the interface. Valmora with the dock strike mod
## (models/valmora/scenarios/dock_strike.toml): asked to run a year, the game stops after
## three months, when the strike opens, and asks; no month runs until it is answered; the
## answer ("Pay the dockers") shows as a flag on the board and raises the government's purchases by a
## fifth from the next month. Then the same in French: the question in the mod's words.
## Stage S27: the run cut short says so: the report's kicker "2 of 12 months" (the base month run
## first, alone) and the question that stopped it first in the report, under "Awaiting your
## decision"; the answer's pennant says whose it is, "Your decision on Dock strike: ...", and is of
## its own kind (tone "answer"), not a situation's colour nor the question's yellow.

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	if main.failed or main.dilemmas.size() != 1:
		return _fail("the dock strike is not in the catalogue: %d dilemmas" % main.dilemmas.size())
	if main.board_levers().has("dock_strike_walkout"):
		return _fail("the dilemma's lever is on the board")
	var purchases: int = main.game.latest("gov_spending") if main.game.latest("gov_spending") != null else 0
	main.advance(1)
	await _settle()
	main.advance(12)
	await _settle()
	if main.game.steps_done() != 3:
		return _fail("a year's run did not stop at the strike: %d months run" % main.game.steps_done())
	# Stage S27: the report of the run says it was cut short, and by what, first.
	var first_heading: Label = main.report._box.get_child(0)
	if main.report.cut_short() != "2 of 12 months" or not main.report._kicker.text.ends_with("2 OF 12 MONTHS") \
			or first_heading.text != "AWAITING YOUR DECISION" or main.report.lines_shown.is_empty() or main.report.lines_shown[0] != "Decide: Dock strike":
		return _fail("the report of the run cut short: kicker '%s', first '%s', lines %s" % [main.report._kicker.text, first_heading.text, main.report.lines_shown])
	purchases = int(main.game.latest("gov_spending"))
	# Stage S40: the question waits behind the report (it opened over it and hid it); Decide puts it.
	if main.dilemma_title() != "" or not main.report.visible:
		return _fail("the strike's sheet opened over the month's report: '%s'" % main.dilemma_title())
	if main.can_advance():
		return _fail("the month buttons are on while the strike waits for an answer")
	if main.flag_text("dilemma_dock_strike_walkout") != "Decide: Dock strike":
		return _fail("the board does not ask for a decision: %s" % main.flag_text("dilemma_dock_strike_walkout"))
	main.advance(1)
	await _settle()
	if main.game.steps_done() != 3:
		return _fail("a month ran without an answer")
	if main.dilemma_title() != "Dock strike":
		return _fail("the strike was not put to the player")
	main.answer_dilemma("dock_strike_walkout", 1)
	await _settle()
	if main.dilemma_title() != "" or not main.can_advance():
		return _fail("the dialog stayed, or the month buttons stayed off, after the answer")
	# Stage S28: the report of the run the question stopped agrees with the strip at once: its line
	# is the answer given, under the heading that still says why the run was short, and no
	# "Decide:" for the question is left anywhere on the screen.
	var answered: String = "Your decision on Dock strike: Pay the dockers · from " + main.fmt.month_name(main.game.steps_done())
	first_heading = main.report._box.get_child(0)
	if first_heading.text != "AWAITING YOUR DECISION" or main.report.lines_shown.is_empty() or main.report.lines_shown[0] != answered:
		return _fail("the report after the answer: first '%s', lines %s" % [first_heading.text, main.report.lines_shown])
	var stale := _shown_saying(main, "Decide: Dock strike")
	if stale != "":
		return _fail("after the answer the screen still says '%s'" % stale)
	main.advance(1)
	await _settle()
	if main.game.steps_done() != 4 or main.game.latest("dock_strike_walkout_choice") != 1:
		return _fail("the answer did not take effect: month %d" % main.game.steps_done())
	var now := int(main.game.latest("gov_spending"))
	if now != roundi(purchases * 1.2):
		return _fail("purchases are %d, a fifth above %d is %d" % [now, purchases, roundi(purchases * 1.2)])
	var text: String = main.flag_text("dilemma_dock_strike_walkout")
	var flag: Array = main.strip.flags.filter(func(f): return str(f["key"]) == "dilemma_dock_strike_walkout")
	if text != "Your decision on Dock strike: Pay the dockers · until September 2027" or flag.is_empty() or str(flag[0]["tone"]) != "answer":
		return _fail("the flag shows %s (%s)" % [text, flag])
	# Stage S40: the answer's pennant stays for its first three months only (it runs until September 2027).
	for i in 3:
		if main.flag_text("dilemma_dock_strike_walkout") == "":
			return _fail("the answer's pennant left after %d months" % i)
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
		main.advance(1)
		await _settle()
	if main.flag_text("dilemma_dock_strike_walkout") != "":
		return _fail("the answer's pennant stays after three months: %s" % main.flag_text("dilemma_dock_strike_walkout"))
	print("dilemma: the strike stopped a year's run after three months, was asked, and paying the dockers raised purchases a fifth: %s" % text)
	# The same mod in French.
	main.start(main.scenario_path, PackedStringArray(), "fr")
	await _settle()
	if str(main.dilemmas[0]["label"]) != "Grève des dockers" or str(main.dilemmas[0]["options"][0]["label"]) != "Payer les dockers":
		return _fail("the strike is not in French: %s" % main.dilemmas[0])
	var problem: String = await _uk_figures()
	if problem != "":
		return _fail(problem)
	problem = await _scandal_capital()
	if problem != "":
		return _fail(problem)
	quit(0)


## Stage S28: the UK's first question, the public sector pay claim (June 2025): its sheet shows each
## answer's figures, the engine's look ahead; the answers' buttons work before the figures come;
## and an answer given and its months run, the game's own figures are the ones shown for it, to
## the place shown (and the look ahead's every row is the game's, exactly).
func _uk_figures() -> String:
	main.start(main.find_file("models/uk/scenarios/2025.toml"), PackedStringArray(), "")
	await _settle()
	main.advance(1)
	await _settle()
	main.advance(12)
	await _settle()
	# Stage S40: the run's report shows first; Decide puts the question that stopped it.
	if main.dilemma_title() == "" and main.report.visible:
		main.advance(1)
		await _settle()
	if main.dilemma_title() != "Public sector pay claim":
		return "the UK's first question was not put: '%s' after %d months" % [main.dilemma_title(), main.game.steps_done()]
	var figures: Control = main.answer_figures
	var until := Time.get_ticks_msec() + 30000
	while figures.measuring and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(4)
	if figures.measuring or not figures.visible:
		return "the pay claim's figures never came"
	var event: Dictionary = main._answers_kept
	var months: int = figures.months
	var labels: Array = figures.shown.keys()
	var heading: String = figures.heading_text  # kept: the sheet is gone once the question is put again
	if months < 1 or labels.size() < 3 or labels[0] != "Approval" or labels[1] != "Budget balance":
		return "the pay claim's figures: %d months, columns %s" % [months, labels]
	if figures.heading_text != ("In a year" if months == 12 else "By " + main.fmt.month_name(main.game.steps_done() + months - 1)):
		return "the figures' heading says '%s' for %d months" % [figures.heading_text, months]
	# Stage S38 pass 2 (was S30: every column but Approval tells the answers apart): every column
	# but Approval has an answer that changes it from the path with no answer, the first row.
	for label in labels.slice(1):
		var said: PackedStringArray = figures.shown[label]
		if not Array(said).any(func(t): return t != ""):
			return "the pay claim's column %s: no answer changes it: %s" % [label, said]
	if figures.get_node_or_null("figures/whatever") == null or figures.whatever.get("Approval", "") == "":
		return "the pay claim's figures have no row for what comes whatever the answer: %s" % [figures.whatever]
	# Stage S30: no answer to the pay claim costs political capital: no column for it.
	if labels.has("Political capital"):
		return "the pay claim's figures have a capital column: %s" % [figures.shown]
	# Stage S31: the note "An answer costs no political capital" is gone from the figures.
	if figures.get_node_or_null("cost") != null:
		return "the figures still carry a note on what an answer costs"
	# The answer to play: the second ("Offer half"). What is shown for it, and the figures now.
	var k := 1
	var shown_rows: Array = figures.shown_rows.duplicate(true)
	var before := {}
	for row in shown_rows:
		before[str(row[0])] = main.latest_value(str(row[0]))
	var capital_before: float = float(main.game.latest(str(main.catalogue.get("capital", ""))))
	# The buttons work before the figures come: the sheet put again with nothing kept, the answer
	# pressed in the same frame.
	main.dilemma_dialog.close()
	main._answers_kept = {}
	main.ask_dilemma()
	if not main.answer_figures.measuring:
		return "the sheet put again did not wait for its figures"
	var dashes: Array = main.answer_figures.shown_rows
	if not dashes.is_empty():
		return "figures shown before they came: %s" % [dashes]
	(main.answer_buttons[k] as Button).pressed.emit()
	if int(main.game.pending().get("pay_claim", 0)) != k + 1 or main.dilemma_title() != "":
		return "the answer pressed before the figures came was not taken: %s" % [main.game.pending()]
	await _settle()
	main.advance(months)
	await _settle()
	for row in event["rows"]:
		var value: Variant = event["rows"][row][k]
		if main.game.latest(row) == null:
			continue  # a row the game keeps no latest of (the engine's own count of bills defeated)
		if main.game.latest(row) != value:
			return "after %d months the game's %s is %s, the look ahead said %s" % [months, row, main.game.latest(row), value]
	var measure: Control = load("res://scripts/answer_figures.gd").new()  # its own way of saying a column
	measure.fmt = main.fmt
	# Stage S38 pass 2: each answer's figure is its part, the game less the path with no answer.
	var part_lines := {}
	for section in main._report_args[1]:
		if str(section[0]) == "Your decisions":
			for line in section[1]:
				if str(line.get("key", "")) == "answer:pay_claim:%d" % (k + 1):
					part_lines[str(line.get("name", ""))] = str(line.get("figure", ""))
	for row in shown_rows:
		var key := str(row[0])
		var texts: PackedStringArray = row[3]
		var row_key := key.trim_prefix("-")
		var path := float(event["none"][row_key]) * (-1.0 if key.begins_with("-") else 1.0)
		# The column's own unit, from every answer's part; the game's in the second's place.
		var d := []
		for i in texts.size():
			var v: Variant = event["rows"][row_key][i]
			d.append((-float(v) if key.begins_with("-") else float(v)) - path)
		d[k] = float(main.latest_value(key)) - path
		var said: PackedStringArray = measure._texts(row[2], d, before[key])
		if said[k] != texts[k]:
			measure.free()
			return "%s: shown %s for Offer half, the game reached %s" % [row[1], texts[k], said[k]]
		# The answer was pressed before the figures came, so the report has no part to show
		# (events_check answers after them and compares the report's rows with the sheet).
		if part_lines.has(str(row[1])):
			measure.free()
			return "%s: the sheet said %s for Offer half, the report %s (%s)" % [row[1], texts[k], part_lines.get(str(row[1]), "nothing"), part_lines]
	measure.free()
	# The answer spent no capital: the capital moved only by what was earned.
	var spent: Variant = main.game.latest(str(main.catalogue.get("capital_spent", "")))
	if spent != null and float(spent) != 0.0:
		return "the answer spent %s political capital" % spent
	print("dilemma: the pay claim's three answers in figures %s (%s), the button worked before they came, and Offer half played %d months reached them: %s (capital %.1f before)" % [
		heading, ", ".join(PackedStringArray(labels)), months,
		", ".join(PackedStringArray(shown_rows.map(func(r): return "%s %s" % [r[1], r[3][k]]))), capital_before])
	return ""


## Stage S30: a scandal in the player's government (the scandals test: one sure to strike in the
## fourth month). The month's report names it as a question waiting; its sheet has a column
## "Political capital", each answer's figure the first month's change in the capital earned, whole
## (sacking the minister costs 8 and a little of what a lower approval earns); with bills waiting
## that leave less capital than that, the sacking's figure is marked and its button is off, the
## others on; the sacking given, Parliament's row for the player's party wears the scandal's mark.
func _scandal_capital() -> String:
	# Stage S30: a look kept from this game is dropped by a new one (its figures were this game's).
	main._answers_kept = {"tag": main._answers_tag("pay_claim"), "rows": {}}
	main._answers_first = {"tag": main.FIRST_MONTH + main._answers_tag("pay_claim"), "rows": {}}
	main.start(main.find_file("models/uk/scenarios/scandals.toml"), PackedStringArray(), "")
	if not main._answers_kept.is_empty() or not main._answers_first.is_empty():
		return "a new game kept the last game's look at a question's answers"
	await _settle()
	for i in 4:
		main.advance(1)
		await _settle()
	# Stage S40: the month's report shows first; Decide puts the scandal.
	if main.dilemma_title() == "" and main.report.visible and not main.unanswered_dilemmas().is_empty():
		main.advance(1)
		await _settle()
	var name: String = main._dilemma_asked
	if not name.begins_with("scandal_") or main.dilemma_title() == "":
		return "no scandal was put after four months: '%s'" % main.dilemma_title()
	var asked: String = "Decide: " + main.dilemma_title()
	if not Array(main.report.lines_shown).has(asked):
		return "the month's report does not name the scandal: %s" % [main.report.lines_shown]
	var figures: Control = await _figures_came()
	if figures == null:
		return "the scandal's figures never came"
	var texts: Variant = figures.shown.get("Political capital")
	var first: Variant = main._answers_first.get("rows", {}).get("capital_earned")
	# Stage S38 pass 2 (was: against the capital earned now): each answer's own part, against the
	# first month with no answer; a part that rounds to nought shows nothing.
	var now: Variant = main._answers_first.get("none", {}).get("capital_earned")
	if texts == null or not first is Array or now == null:
		return "no capital column for the scandal: %s" % [figures.shown]
	for i in texts.size():
		var d := float(first[i]) - float(now)
		if texts[i] != ("" if roundf(d) == 0.0 else main.Format.signed(roundf(d), 0)):
			return "answer %d's capital shows %s, the first month changes what is earned by %.2f" % [i + 1, texts[i], d]
	if float(first[0]) - float(now) > -7.5 or texts[1] != "":
		return "sacking should cost about 8 capital and standing by none: %s" % [texts]
	# Stage S38 pass 2 (was S30: a column the same for every answer is left out): a column no
	# answer changes is left out (the scandal's Budget balance).
	for label in figures.shown:
		var said: PackedStringArray = figures.shown[label]
		if label != "Approval" and not Array(said).any(func(t): return t != ""):
			return "the scandal's column %s: no answer changes it: %s" % [label, said]
	if figures.shown.keys()[0] != "Approval":
		return "the scandal's first column is not Approval: %s" % [figures.shown]
	if figures.short.has(true) or main.answer_buttons.any(func(b): return b.disabled):
		return "an answer is off with %.1f capital: %s" % [float(main.game.latest("political_capital")), figures.short]
	var shown := "%s" % [figures.shown]
	# Bills waiting that leave less capital than the sacking costs. Stage S35: with the cabinet, the
	# Chancellor's bills cost a tenth less, so a fifth bill.
	main.dilemma_dialog.close()
	for change in [["vat_rate", 0.23], ["corporation_tax_rate", 0.31], ["council_tax_bill", 6000000000], ["benefits_bill", 24000000000], ["basic_rate", 0.22]]:
		main._costs[change[0]] = main.game.bill_cost(change[0], change[1])
		var refused: String = main.game.set_lever(change[0], change[1])
		if refused != "":
			return refused
	main._refresh()
	await _settle()
	var have: float = float(main.game.latest("political_capital")) - main._spending()
	main.ask_dilemma()
	figures = await _figures_came()
	if figures == null:
		return "the scandal's figures never came with bills waiting"
	var cost := -roundf(float(main._answers_first["rows"]["capital_earned"][0]) - float(main._answers_first["none"]["capital_earned"]))
	var heading := "Political capital\n%.1f left" % have
	if not figures.shown.has(heading):
		return "the capital column's heading does not say what is left: %s" % [figures.shown.keys()]
	if not (have < cost) or figures.short != [true, false, false] or main.answer_buttons.map(func(b): return b.disabled) != [true, false, false] \
			or figures.find_child("short_1", true, false) == null:
		return "with %.1f capital left the sacking (%d) is not marked and off: %s %s" % [have, cost, figures.short, main.answer_buttons.map(func(b): return b.disabled)]
	for lever in ["vat_rate", "corporation_tax_rate", "council_tax_bill", "benefits_bill", "basic_rate"]:
		main.game.cancel_lever(lever)
		main._costs.erase(lever)
	main._refresh()
	await _settle()
	main.answer_dilemma(name, 1)
	await _settle()
	main.advance(1)
	await _settle()
	main.open_overlay("parliament")
	await _settle()
	var own := str(main.politics._rows[0]["cells"][0].text)
	var left := int(main.game.cells("scandal_running")["values"][0])
	if left < 1 or int(main.politics.scandals_shown.get(own, 0)) != left:
		return "the player's party's row does not wear its scandal: %s, %d months left" % [main.politics.scandals_shown, left]
	main.close_overlay()
	print("dilemma: the scandal's sheet has a capital column %s; with %.1f capital left the sacking is off; sacked, %s wears its mark (%d months)" % [shown, have, own, left])
	return ""


func _figures_came() -> Control:
	var until := Time.get_ticks_msec() + 30000
	while (main.answer_figures == null or main.answer_figures.measuring) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(4)
	if main.answer_figures == null or main.answer_figures.measuring:
		return null
	return main.answer_figures


## Stage S28: the words of the first visible control on the screen that says `words`, or "".
func _shown_saying(node: Node, words: String) -> String:
	for child in node.find_children("*", "Control", true, false):
		var c := child as Control
		if not c.is_visible_in_tree():
			continue
		var text: Variant = c.get("text")
		if text != null and str(text).contains(words):
			return str(text)
	return ""


func _frames(n: int) -> void:
	for i in n:
		await process_frame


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
