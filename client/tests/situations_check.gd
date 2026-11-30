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
	quit(0)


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
