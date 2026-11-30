extends SceneTree
## Stage S9.1: a dilemma through the interface. Valmora with the dock strike mod
## (models/valmora/scenarios/dock_strike.toml): asked to run a year, the game stops after
## three months, when the strike opens, and asks; no month runs until it is answered; the
## answer ("Pay the dockers") shows as a flag on the board and raises the government's purchases by a
## fifth from the next month. Then the same in French: the question in the mod's words.
## Stage S27: the run cut short says so: the report's kicker "2 of 12 months" (the base month run
## first, alone) and the question that stopped it first in the report, under "Stopped by a
## question"; the answer's pennant says whose it is, "Your answer to Dock strike: ...", and is of
## its own kind (tone "answer"), not a situation's colour nor the question's ochre.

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
