extends SceneTree
## Stage S9.1: a dilemma through the interface. Valmora with the dock strike mod
## (models/valmora/scenarios/dock_strike.toml): asked to run a year, the game stops after
## three months, when the strike opens, and asks; no month runs until it is answered; the
## answer ("Pay the dockers") shows as a flag on the board and raises the government's purchases by a
## fifth from the next month. Then the same in French: the question in the mod's words.
## Stage S27: the run cut short says so: the report's kicker "2 of 12 months" (the base month run
## first, alone) and the question that stopped it first in the report, under "Stopped by a
## question"; the answer's pennant says whose it is, "Your answer to Dock strike: ...", and is of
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
			or first_heading.text != "STOPPED BY A QUESTION" or main.report.lines_shown.is_empty() or main.report.lines_shown[0] != "Decide: Dock strike":
		return _fail("the report of the run cut short: kicker '%s', first '%s', lines %s" % [main.report._kicker.text, first_heading.text, main.report.lines_shown])
	purchases = int(main.game.latest("gov_spending"))
	if main.dilemma_title() != "Dock strike":
		return _fail("the strike was not put to the player")
	if main.can_advance():
		return _fail("the month buttons are on while the strike waits for an answer")
	if main.flag_text("dilemma_dock_strike_walkout") != "Decide: Dock strike":
		return _fail("the board does not ask for a decision: %s" % main.flag_text("dilemma_dock_strike_walkout"))
	main.advance(1)
	await _settle()
	if main.game.steps_done() != 3:
		return _fail("a month ran without an answer")
	main.answer_dilemma("dock_strike_walkout", 1)
	await _settle()
	if main.dilemma_title() != "" or not main.can_advance():
		return _fail("the dialog stayed, or the month buttons stayed off, after the answer")
	# Stage S28: the report of the run the question stopped agrees with the strip at once: its line
	# is the answer given, under the heading that still says why the run was short, and no
	# "Decide:" for the question is left anywhere on the screen.
	var answered: String = "Your answer to Dock strike: Pay the dockers · from " + main.fmt.month_name(main.game.steps_done())
	first_heading = main.report._box.get_child(0)
	if first_heading.text != "STOPPED BY A QUESTION" or main.report.lines_shown.is_empty() or main.report.lines_shown[0] != answered:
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
	if text != "Your answer to Dock strike: Pay the dockers · until September 2027" or flag.is_empty() or str(flag[0]["tone"]) != "answer":
		return _fail("the flag shows %s (%s)" % [text, flag])
	print("dilemma: the strike stopped a year's run after three months, was asked, and paying the dockers raised purchases a fifth: %s" % text)
	# The same mod in French.
	main.start(main.scenario_path, PackedStringArray(), "fr")
	await _settle()
	if str(main.dilemmas[0]["label"]) != "Grève des dockers" or str(main.dilemmas[0]["options"][0]["label"]) != "Payer les dockers":
		return _fail("the strike is not in French: %s" % main.dilemmas[0])
	var problem: String = await _uk_figures()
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
	for row in shown_rows:
		var key := str(row[0])
		var texts: PackedStringArray = row[3]
		# The column's own unit, from every answer's change; the game's in the second's place.
		var d := []
		for i in texts.size():
			var v: Variant = event["rows"][key.trim_prefix("-")][i]
			d.append((-float(v) if key.begins_with("-") else float(v)) - float(before[key]))
		d[k] = float(main.latest_value(key)) - float(before[key])
		var said: PackedStringArray = measure._texts(row[2], d, before[key])
		if said[k] != texts[k]:
			measure.free()
			return "%s: shown %s for Offer half, the game reached %s" % [row[1], texts[k], said[k]]
	measure.free()
	# The answer spent no capital: the capital moved only by what was earned.
	var spent: Variant = main.game.latest(str(main.catalogue.get("capital_spent", "")))
	if spent != null and float(spent) != 0.0:
		return "the answer spent %s political capital" % spent
	print("dilemma: the pay claim's three answers in figures %s (%s), the button worked before they came, and Offer half played %d months reached them: %s (capital %.1f before)" % [
		heading, ", ".join(PackedStringArray(labels)), months,
		", ".join(PackedStringArray(shown_rows.map(func(r): return "%s %s" % [r[1], r[3][k]]))), capital_before])
	return ""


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
