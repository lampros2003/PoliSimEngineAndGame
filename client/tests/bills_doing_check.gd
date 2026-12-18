extends SceneTree
## Stage S21: what the month's bills did, in the month's report (models/uk/scenarios/2025.toml).
## After a quiet first month, a third off health spending passes and a month runs: once the
## bridge has run that month again without the bill (on a thread, after the date and board
## show the month), each figure that moved most carries its bills' part, "from your bills ...",
## which is the figure now less the same figure in a second game that ran the month with no
## bill at all. A month with no bill carries nothing. Stage S23: a run of three months with a
## bill in its first (stopped short by a question in its second) carries its bills' part too,
## against a third game that ran those months with the health cut alone, and the report of the
## span keeps its plural heading.

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	main.advance(1)
	await _settle()
	if main.failed or main.game.steps_done() != 1:
		return _fail("the first month did not run")
	# The same game, with no bill in its second month.
	var plain := PoliSim.new()
	var opened: String = plain.open(main.scenario_path)
	if opened != "":
		return _fail("a second game: " + opened)
	_as_main(plain)
	plain.advance(2)
	while plain.is_busy():
		OS.delay_msec(1)
	plain.poll()
	var refused: String = main.game.set_lever("spending_health", 14e9)
	if refused != "":
		return _fail(refused)
	await _settle()
	var started := Time.get_ticks_msec()
	main.advance(1)
	await _settle()
	var shown_at := Time.get_ticks_msec() - started
	if not main._took_effect(main.game.changes().size() - 1):
		return _fail("the health cut did not take effect: %s" % [main.game.changes()])
	for i in 600:
		if not main.bills_doing.is_empty():
			break
		await process_frame
	var filled_at := Time.get_ticks_msec() - started
	if main.bills_doing.is_empty():
		return _fail("no figure carries what the bill did: %s" % [main.report.lines_shown])
	var rows: Dictionary = main._without_bills.get("rows", {})
	var compared := 0
	for row in rows:
		if plain.latest(row) == null:
			continue  # a row no statistic shows: not in the mirror
		compared += 1
		if rows[row] != plain.latest(row):
			return _fail("%s without the bill is %s, the game with no bill %s" % [row, rows[row], plain.latest(row)])
	if compared < 50:
		return _fail("only %d rows compared" % compared)
	var said := _asides(plain)
	if said.is_empty():
		return
	# A month with no bill: nothing beside the figures.
	main.advance(1)
	await _settle()
	for i in 60:
		await process_frame
	if not main.bills_doing.is_empty():
		return _fail("a month with no bill: %s" % [main.bills_doing])
	# Stage S23: three months with a bill in the first (the basic rate up a point): run again on
	# a thread without it, from the game as it stood before them.
	refused = main.game.set_lever("basic_rate", 0.21)
	if refused != "":
		return _fail(refused)
	await _settle()
	started = Time.get_ticks_msec()
	main.advance(3)
	await _settle()
	var span_at := Time.get_ticks_msec() - started
	# The run stops short where a question opens (in the fifth month here): two months or three.
	var ran: int = main.game.steps_done() - 3
	if ran < 2 or not main._took_effect(main.game.changes().size() - 1):
		return _fail("three months with a bill: %d months, %s" % [ran, main.game.changes()])
	for i in 1200:
		if not main.bills_doing.is_empty():
			break
		await process_frame
	var span_filled := Time.get_ticks_msec() - started
	if main.bills_doing.is_empty():
		return _fail("a run of three months: no figure carries what the bill did: %s" % [main.report.lines_shown])
	if int(main._without_bills.get("steps_done", -1)) != 3 + ran or main.report._kicker.text != "THE MONTHS' REPORT" + ("" if ran == 3 else " · %d OF 3 MONTHS" % ran):  # stage S27: a run cut short says so
		return _fail("a run of three months: the bills' part of month %s, under %s" % [main._without_bills.get("steps_done"), main.report._kicker.text])
	# The same game with the health cut and no later bill.
	var cut := PoliSim.new()
	if cut.open(main.scenario_path) != "":
		return _fail("a third game")
	_as_main(cut)
	cut.advance(1)
	while cut.is_busy():
		OS.delay_msec(1)
	cut.poll()
	cut.set_lever("spending_health", 14e9)
	cut.advance(2 + ran)
	while cut.is_busy():
		OS.delay_msec(1)
	cut.poll()
	if cut.steps_done() != 3 + ran:
		return _fail("the third game ran %d months, the game %d" % [cut.steps_done(), 3 + ran])
	rows = main._without_bills.get("rows", {})
	var span_compared := 0
	for row in rows:
		if cut.latest(row) == null:
			continue
		span_compared += 1
		if rows[row] != cut.latest(row):
			return _fail("three months: %s without the bill is %s, the game with the health cut alone %s" % [row, rows[row], cut.latest(row)])
	if span_compared < 50:
		return _fail("three months: only %d rows compared" % span_compared)
	var span_said := _asides(cut)
	if span_said.is_empty():
		return
	print("bills doing: the month shown in %d ms, the bills' part beside its figures %d ms after asking (%s); the same as a game with no bill in all %d rows shown; nothing in a month with none; a run of %d months shown in %d ms, their bills' part %d ms after asking (%s), the same as a game without the bill in all %d rows" % [
		shown_at, filled_at, "; ".join(said), compared, ran, span_at, span_filled, "; ".join(span_said), span_compared])
	quit(0)


## Each figure that moved most, with its bills' part against `other` (the game without them):
## [name figure · aside]; empty (and failed) when one carries the wrong part.
func _asides(other: PoliSim) -> Array:
	var said := []
	for section in main.report._sections:
		if str(section[0]) != "Most affected":
			continue
		for item in section[1]:
			var row := str(item["row"])
			var without: Variant = other.latest(row.trim_prefix("-"))
			if row.begins_with("-"):
				without = -float(without)
			var part := float(main.latest_value(row)) - float(without)
			var want: String = main.fmt.change(main.entries.get(str(item["entry"]), {}), part)
			var got := str(item.get("aside", ""))
			if (want == "no change" and got != "") or (want != "no change" and got != "from your bills " + want):
				_fail("%s: %s beside %s, its part %s" % [item["name"], got, item["figure"], want])
				return []
			said.append("%s %s · %s" % [item["name"], item["figure"], got])
	return said


## Stage S38: a game of our own takes the parameters the game was given on the command line
## (the more-questions deck at rest), as the game does when it opens.
func _as_main(other: PoliSim) -> void:
	for pair: String in main._argument("params", "").split(",", false):
		var parts: PackedStringArray = pair.split("=")
		if parts.size() == 2 and main.entries.has(parts[0]):
			other.set_params({parts[0]: float(parts[1])})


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
