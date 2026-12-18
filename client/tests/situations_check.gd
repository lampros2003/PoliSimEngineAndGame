extends SceneTree
## Stage S7.3: a situation brought on through the interface. In the UK's 2025 scenario,
## after a quiet month (no situation shown), cuts health spending by about a third and plays
## a month: a recession begins, the player is told (stage S14.1: once, in the month's report,
## which opens for it), and a flag on the strip shows it with the month it began.

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	if main.failed or main.situations.size() < 5:
		return _fail("the UK's situations are not in the catalogue: %d" % main.situations.size())
	main.advance(1)
	await _settle()
	if not main.strip.flags.is_empty():
		return _fail("a situation is shown in a quiet first month")
	var refused: String = main.game.set_lever("spending_health", 14e9)
	if refused != "":
		return _fail(refused)
	await _settle()
	main.advance(1)
	await _settle()
	if main.game.latest("recession") != true:
		return _fail("no recession after health spending was cut")
	if not main.report.visible or not Array(main.report.lines_shown).has("Recession began") or main.notice_text().contains("Recession"):
		return _fail("the player was not told once: report %s %s, notice %s" % [main.report.visible, main.report.lines_shown, main.notice_text()])
	var text: String = main.flag_text("situation_recession")
	if text != "Recession · since February 2025":
		return _fail("the flag shows %s" % text)
	# Stage S21: the recession's popup draws output growth as a mark on a line against the two
	# thresholds, the start (−0.5%) right of the mark, the end (+0.5%) right of that, the mark
	# in the recession's red; strong growth, which does not hold, has its mark in ink, short
	# of its start.
	var marks := []
	for name in ["recession", "strong_growth"]:
		main.open_situation(name)
		await process_frame
		var card = main.indicator_card()
		var line = null if card == null else card.find_child("trigger_line", false, false)
		if card == null or line == null or card.trigger_shown.is_empty():
			return _fail("%s's popup has no trigger line" % name)
		var on: bool = main.game.latest(name) == true
		var levels: Dictionary = card.trigger_shown
		if not is_equal_approx(float(levels["value"]), float(main.game.latest("output_growth"))):
			return _fail("%s's mark stands at %s, output growth is %s" % [name, levels["value"], main.game.latest("output_growth")])
		var x_value: float = line.x_of(line.value)
		var x_start: float = line.x_of(line.start)
		var x_end: float = line.x_of(line.end)
		if name == "recession":
			if not on or line.above or not (x_value < x_start and x_start < x_end) or line.mark != main.Palette.WORSE:  # stage S26: a drawn mark takes its fill (BAD is the text shade)
				return _fail("the recession's line: mark %s, start %s, end %s, colour %s" % [x_value, x_start, x_end, line.mark])
		else:
			if on or not line.above or not (x_value < x_end and x_end < x_start) or line.mark != main.Palette.INK:
				return _fail("strong growth's line: mark %s, start %s, end %s, colour %s" % [x_value, x_start, x_end, line.mark])
		if line.get_rect().size.x > card.size.x + 1.0:
			return _fail("%s's line is wider than its popup" % name)
		marks.append("%s %.1f%% against %.1f%% and %.1f%%" % [name, 100.0 * line.value, 100.0 * line.start, 100.0 * line.end])
		main.close_popup()
	print("situations: a third off health spending brings a recession, announced and shown: %s; trigger lines: %s" % [text, ", ".join(marks)])
	var problem: String = await _borrowing_warning()
	if problem != "":
		return _fail(problem)
	problem = await _opposition_scandal()
	if problem != "":
		return _fail(problem)
	quit(0)


## Stage S41: the early warning on borrowing (models/uk/events). In the 2025 game, two fifths more on
## pensions and benefits, borrowed, from the second month: "Borrowing rising" begins within two years
## at a rise of 1.5% of GDP, while borrowing costs 3.5 to 6 points of approval and before "Debt rising
## fast"; the report names it, the strip flies it as a bad pennant, and its card shows the rise, the
## approval it costs, where lenders refuse and the chance a month. Taxes up and benefits back: it ends
## within eight months, and the report says so.
func _borrowing_warning() -> String:
	main.start(main.find_file("models/uk/scenarios/2025.toml"), PackedStringArray(), "")
	await _settle()
	if not main.entries.has("events_borrowing_rising"):
		return "the 2025 game has no early warning on borrowing"
	main.advance(1)
	await _settle()
	var refused: String = main.game.set_lever("benefits_bill", roundf(float(main.game.latest("benefits_bill")) / main.fmt.minor * 1.4))
	if refused != "":
		return refused
	var began := -1
	for i in 30:
		await _month()
		if main.game.latest("events_borrowing_rising") == true:
			began = main.game.steps_done()
			break
	if began < 0 or began > 25:
		return "the warning on borrowing did not come within two years (%d)" % began
	if main.game.latest("debt_above_output") == true:
		return "the warning came after \"Debt rising fast\""
	var rise := float(main.game.latest("events_borrowing_rise"))
	var cost := -100.0 * float(main.game.latest("approval_part_finances"))
	if rise < 0.015 or rise > 0.017 or cost < 3.5 or cost > 6.0:
		return "the warning came at a rise of %.4f costing %.2f points" % [rise, cost]
	if not Array(main.report.lines_shown).has("Borrowing rising began"):
		return "the report does not name the warning: %s" % [main.report.lines_shown]
	var flag: Array = main.strip.flags.filter(func(f): return str(f["key"]) == "situation_events_borrowing_rising")
	if flag.is_empty() or str(flag[0]["tone"]) != "bad":
		return "no bad pennant for the warning: %s" % [main.strip.flags]
	main.report.dismiss()
	main.open_situation("events_borrowing_rising")
	await _settle()
	var card = main.indicator_card()
	var shown: Array = main.situation_figures_shown
	var want := ["Rise since the election " + main.Format.percent_change(rise) + " of GDP",
		"Approval it costs " + main.Format.signed(-cost, 1) + " pts",
		"Lenders refuse at " + main.Format.percent_change(float(main.game.latest("events_lenders_line"))) + " of GDP",
		"Chance of refusal, a month " + main.Format.percent(float(main.game.latest("gilt_crisis_chance_now")), 0)]
	if card == null or card.find_child("situation_figures", false, false) == null or shown != want:
		return "the warning's card shows %s, not %s" % [shown, want]
	if card.find_child("trigger_line", false, false) == null:
		return "the warning's card has no trigger line"
	main.close_popup()
	await _settle()
	main.game.set_lever("benefits_bill", roundf(float(main.game.latest("benefits_bill")) / main.fmt.minor * 0.95 / 1.4))
	main.game.set_lever("basic_rate", 0.24)
	var ended := -1
	for i in 8:
		await _month()
		if main.game.latest("events_borrowing_rising") != true:
			ended = main.game.steps_done()
			break
	if ended < 0:
		return "the warning did not end within eight months of cutting borrowing"
	if not Array(main.report.lines_shown).has("Borrowing rising is over"):
		return "the report does not say the warning ended: %s" % [main.report.lines_shown]
	if main.strip.flags.any(func(f): return str(f["key"]) == "situation_events_borrowing_rising"):
		return "the warning's pennant stayed after it ended"
	print("situations: the warning on borrowing began in month %d at +%.2f%% of GDP, costing %.1f points (%s), and ended in month %d" % [began, 100.0 * rise, cost, ", ".join(want), ended])
	return ""


## A month, any question it puts answered with its first answer.
func _month() -> void:
	for i in 4:
		var waiting: Array = main.unanswered_dilemmas()
		if waiting.is_empty():
			break
		main.answer_dilemma(str(waiting[0]["name"]), 1)
		await _settle()
	main.advance(1)
	await _settle()


## Stage S30: an opposition party's scandal is good news. In the scandals test (a Liberal scandal
## sure to strike in the second month, news from the third), after three months: the report says
## "Liberal scandal began" in the good tone, the strip flies it as a good pennant, and Parliament's
## row for the Liberals wears the scandal's mark with the months it has left; no other row does.
func _opposition_scandal() -> String:
	main.start(main.find_file("models/uk/scenarios/scandals.toml"), PackedStringArray(), "")
	await _settle()
	for i in 3:
		main.advance(1)
		await _settle()
	var began := false
	for section in main._report_args[1] if not main._report_args.is_empty() else []:
		for line in section[1]:
			if str(line.get("text", "")).begins_with("Liberal scandal") and str(line.get("figure", "")) == "began":
				began = str(line.get("tone", "")) == "good"
	if not began or not Array(main.report.lines_shown).has("Liberal scandal began"):
		return "the Liberal scandal is not good news in the report: %s" % [main.report.lines_shown]
	var flag: Array = main.strip.flags.filter(func(f): return str(f["key"]) == "situation_scandal_liberal")
	if flag.is_empty() or str(flag[0]["tone"]) != "good" or str(flag[0]["text"]) != "Liberal scandal":
		return "the strip's pennant for the Liberal scandal: %s" % [main.strip.flags]
	main.open_overlay("parliament")
	await _settle()
	var left: PackedFloat64Array = main.game.cells("scandal_running").get("values", PackedFloat64Array())
	var labels: PackedStringArray = main.game.cells("scandal_running").get("labels", PackedStringArray())
	var liberal := labels.find("Liberal")
	if liberal < 0 or left[liberal] < 1.0:
		return "no scandal runs for the Liberals: %s %s" % [labels, left]
	var shown: Dictionary = main.politics.scandals_shown
	if shown.size() != 1 or int(shown.get("Liberal", 0)) != int(left[liberal]):
		return "Parliament's scandal marks %s, the model's months left %s" % [shown, left]
	var marks := []
	for row in main.politics._rows:
		var mark: Control = row["scandal"]
		if mark.visible:
			marks.append([str(row["cells"][0].text), str(mark.get_node("months").text)])
	if marks != [["Liberal", "Scandal · %d mo left" % int(left[liberal])]]:
		return "the rows wearing a scandal's mark: %s" % [marks]
	main.close_overlay()
	print("situations: the Liberal scandal began (good), flies as a good pennant and marks its row: %s" % [marks[0]])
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
