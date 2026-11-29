extends SceneTree
## Stage S21: what the month's bills did, in the month's report (models/uk/scenarios/2025.toml).
## After a quiet first month, a third off health spending passes and a month runs: once the
## bridge has run that month again without the bill (on a thread, after the date and board
## show the month), each figure that moved most carries its bills' part, "your bills ...",
## which is the figure now less the same figure in a second game that ran the month with no
## bill at all. A month with no bill carries nothing.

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
	var said := []
	for section in main.report._sections:
		if str(section[0]) != "Moved most":
			continue
		for item in section[1]:
			var row := str(item["row"])
			var without: Variant = plain.latest(row.trim_prefix("-"))
			if row.begins_with("-"):
				without = -float(without)
			var part := float(main.latest_value(row)) - float(without)
			var want: String = main.fmt.change(main.entries.get(str(item["entry"]), {}), part)
			var got := str(item.get("aside", ""))
			if (want == "no change" and got != "") or (want != "no change" and got != "your bills " + want):
				return _fail("%s: %s beside %s, its part %s" % [item["name"], got, item["figure"], want])
			said.append("%s %s · %s" % [item["name"], item["figure"], got])
	# A month with no bill: nothing beside the figures.
	main.advance(1)
	await _settle()
	for i in 60:
		await process_frame
	if not main.bills_doing.is_empty():
		return _fail("a month with no bill: %s" % [main.bills_doing])
	print("bills doing: the month shown in %d ms, the bills' part beside its figures %d ms after asking (%s); the same as a game with no bill in all %d rows shown; nothing in a month with none" % [
		shown_at, filled_at, "; ".join(said), compared])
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
