extends SceneTree
## Stage S33: pledges through the interface (models/uk/scenarios/2025.toml). A new game, as from
## the start screen, opts in to the pledges (a scripted run plays with none unless it asks): once
## its first month is in, a sheet offers eight, each with where its statistic stands, where it is
## heading, its target and what it gains or loses at the election; it cannot be closed, and its
## main button waits for three. Three are ticked by the keyboard; a fourth cannot be. Made, the
## game opens again with them and its first month is the same. The tracker under the top bar
## shows the three with their gauges and verdicts, the board marks their statistics, and a row
## pressed opens its statistic's card, which says the target and by when. For six months there is
## no verdict (the gauges fill, no word, nothing in the report); then the report says which are on
## course and which off, in a card that opens under the tracker, not over it. A strong housing
## bill brings one back on course, told once two months say it. A save keeps them. Election night
## says which were kept and which broken, as the model measured them; once it is put away a new
## term asks for three more, from where each statistic stands, and the game runs with them.

var main: Control
const PICK := ["waiting_list", "crime_incidents", "homes_built"]


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	if main.failed or not main.started:
		return _fail("the game did not start")
	if main.pledge_tracker.visible or not main.board.pledged.is_empty():
		return _fail("a scripted game shows pledges it did not make")
	main.pledges_in_scripts = true
	main.start_from_screen(main.scenario_path, PackedStringArray(), false)
	await _settle()
	if not await _until(func() -> bool: return main.pledge_sheet != null and is_instance_valid(main.pledge_sheet) and main.pledge_sheet.visible):
		return _fail("no sheet offered the pledges")
	var sheet = main.pledge_sheet
	var choice = main.pledge_choice
	var first_hash: String = Array(main.game.hashes())[-1] if not main.game.hashes().is_empty() else ""
	if choice.rows.size() != 8:
		return _fail("the sheet offers %d pledges, not 8" % choice.rows.size())
	var stakes: Label = choice.find_child("stakes_head", true, false).get_child(1) if choice.find_child("stakes_head", true, false) != null else null
	if stakes == null or stakes.text != "Your vote at the election":
		return _fail("the points have no heading over them")
	if sheet.closable:
		return _fail("the pledges' sheet can be closed without making them")
	var make: Button = sheet.find_child("make_pledges", true, false)
	var count: Label = sheet.find_child("count", true, false)
	if make == null or not make.disabled or count.text != "0 of 3":
		return _fail("before a pledge is ticked the button is %s and the count reads %s" % [make.disabled if make != null else "missing", count.text if count != null else "?"])
	# Each row: the statistic, now, heading for (filled by the engine), the target, kept and broken.
	var row: Button = choice.rows[0]
	var words := _words(row)
	if words.size() != 6 or not words[4].begins_with("+") or not words[5].begins_with("−") or not words[4].ends_with(" pts"):
		return _fail("a row reads %s" % [words])
	if not await _until(func() -> bool: return not _words(choice.rows[0])[2].begins_with("…"), 3000):
		return _fail("the rows never say where each statistic is heading")
	# By the keyboard: the first row has it; Space ticks it.
	if root.get_viewport().gui_get_focus_owner() != choice.rows[0]:
		return _fail("the first row does not have the keyboard when the sheet opens")
	var order: Array = []
	for p in choice.offered:
		order.append(str(p["row"]))
	# Down the rows with the arrow key, Space on each one wanted.
	var last := 0
	for want in PICK:
		last = maxi(last, order.find(want))
	for i in last + 1:
		if root.get_viewport().gui_get_focus_owner() != choice.rows[i]:
			return _fail("the arrow key did not reach row %d" % i)
		if PICK.has(order[i]):
			await _key(KEY_SPACE)
		if i < last:
			await _key(KEY_DOWN)
	if Array(choice.chosen()) != _sorted_by(order, PICK):
		return _fail("the keyboard ticked %s" % [choice.chosen()])
	var fourth: Button = choice.rows[order.find("poverty_rate")]
	if not fourth.disabled or make.disabled or count.text != "3 of 3":
		return _fail("with three ticked a fourth row can be ticked (%s) or the button waits (%s, %s)" % [not fourth.disabled, make.disabled, count.text])
	make.grab_focus()
	await _key(KEY_ENTER)
	await _settle()
	if not await _until(func() -> bool: return main.game.steps_done() == 1 and main.pledge_sheet == null):
		return _fail("the pledges were not made")
	var made: Array = main.pledges_made().map(func(p): return str(p["row"]))
	if made != _sorted_by(order, PICK):
		return _fail("the game made %s" % [made])
	if first_hash != "" and Array(main.game.hashes())[-1] != first_hash:
		return _fail("the first month is not the same with pledges made")
	# The tracker and the board's marks.
	var tracker = main.pledge_tracker
	if not tracker.visible or tracker.buttons.size() != 3 or main.board.pledged.size() != 3:
		return _fail("the tracker shows %d pledges and the board marks %d" % [tracker.buttons.size(), main.board.pledged.size()])
	for key in main.board.pledged:
		if not str(key).begins_with("indicator:"):
			return _fail("the board marks %s" % key)
	var view := Rect2(Vector2.ZERO, main.size)
	if not view.encloses(tracker.get_global_rect()) or tracker.get_global_rect().position.y < main.BAR_HEIGHT + main.STRIP_HEIGHT:
		return _fail("the tracker stands at %s" % tracker.get_global_rect())
	if not main.screen_order().has(tracker.buttons[0]):
		return _fail("the tracker's rows are not in the screen's Tab order")
	tracker.buttons[0].grab_focus()
	await _key(KEY_ENTER)  # the keyboard opens it as a click does
	await _settle()
	if main.popup_kind() != "indicator" or main.indicator_card() == null:
		return _fail("a tracker row opens %s" % main.popup_kind())
	var pledge_row: Control = main.indicator_card().find_child("pledge_row", true, false)
	var target_said: Label = pledge_row.get_node("target") if pledge_row != null else null
	if target_said == null or target_said.text != "%s by July 2029" % tracker.shown[0]["target"]:
		return _fail("the card of a pledged statistic says %s" % (target_said.text if target_said != null else "nothing of it"))
	main.close_popup()
	await _settle()
	# The first six months: no verdict, in the tracker or the report.
	while main.game.steps_done() < 7:
		main.advance(1)
		await _settle()
		await _answer_all()
		if main.game.steps_done() < 7:
			if not _report_lines("Your pledges").is_empty():
				return _fail("month %d's report judges the pledges" % main.game.steps_done())
			for b in tracker.buttons:
				var verdict: Label = b.get_child(0).get_node("verdict")
				if verdict.text != "" or b.get_child(0).get_node("gauge").judged:
					return _fail("in month %d the tracker says %s" % [main.game.steps_done(), verdict.text])
			if main.report.visible:
				main.report.dismiss()
	# July 2025: the first verdicts, in the report and the tracker. Doing nothing, all three are off.
	var off := _report_lines("Your pledges")
	if off.size() != 3 or not off.all(func(l): return str(l["text"]).ends_with(": off course") and l["tone"] == "bad"):
		return _fail("the first verdicts in the report: %s" % [off])
	for b in tracker.buttons:
		var verdict: Label = b.get_child(0).get_node("verdict")
		var gauge = b.get_child(0).get_node("gauge")
		if verdict.text != "Off course" or main.Palette.verdict_of(verdict) != "bad" or gauge.on_course or not gauge.judged:
			return _fail("an off-course pledge reads %s (%s)" % [verdict.text, main.Palette.verdict_of(verdict)])
	# The report and the tracker are both in view, one under the other.
	var card: Rect2 = main.report.get_global_rect()
	if not main.report.visible or card.intersects(tracker.get_global_rect()) or not view.encloses(card):
		return _fail("the report stands at %s over the tracker at %s" % [card, tracker.get_global_rect()])
	main.report.dismiss()
	# Planning rules made very liberal: homes built comes back on course, told once two months say so.
	main.type_lever("planning_rules", 4)
	main.close_popup()
	# And more for the NHS, as a government that means to be re-elected would.
	main.type_lever("spending_health", main.game.latest("spending_health") / 100.0 * 1.10)
	main.close_popup()
	var back := []
	for i in 12:
		main.advance(1)
		await _settle()
		await _answer_all()
		back = _report_lines("Your pledges").filter(func(l): return str(l["text"]).ends_with(": back on course") and str(l["key"]) == "indicator:homes_built")
		if not back.is_empty():
			break
		if main.report.visible:
			main.report.dismiss()
	if back.is_empty() or back[0]["tone"] != "good":
		return _fail("homes built did not come back on course in the report: %s" % [back])
	var course: PackedFloat64Array = main.game.series("pledge_homes_built_on_course")
	var now := course.size() - 1
	if course[now] < 0.5 or course[now - 1] < 0.5 or main._pledge_course("homes_built", now - 1) != 0:
		return _fail("the turn was told after %s, %s" % [course[now - 1], course[now]])
	main.report.dismiss()
	# A save keeps the pledges.
	main.save_game()
	await _settle()
	main.load_game()
	await _settle()
	if main.pledges_made().size() != 3 or not tracker.visible:
		return _fail("a loaded game has %d pledges" % main.pledges_made().size())
	# On to the election.
	var guard := 0
	while not _election_shown() and guard < 80:
		guard += 1
		if main.report.visible:
			main.report.dismiss()
		await _answer_all()
		if main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
			main._dialog.close()
			await _settle()
		main.advance(1)
		await _settle()
	if not _election_shown():
		return _fail("no election night")
	var verdicts: Control = main._dialog.find_child("pledge_verdicts", true, false)
	if verdicts == null:
		return _fail("election night does not say which pledges were kept")
	var said := []
	for child in verdicts.find_children("*", "Label", true, false):
		said.append((child as Label).text)
	for p in main.pledges_made():
		var on: bool = main.game.latest("pledge_%s_on_course" % p["row"]) == true
		var at := said.find(str(p["label"]))
		if at < 0 or said[at + 1] != ("Kept" if on else "Broken"):
			return _fail("election night says %s, the model %s for %s" % [said, on, p["label"]])
	# A new term: election night put away, three more, from where each statistic stands.
	main._dialog.close()
	await _settle()
	if not await _until(func() -> bool: return main.pledge_sheet != null and is_instance_valid(main.pledge_sheet) and main.pledge_sheet.visible):
		return _fail("no new pledges after the election won")
	var again = main.pledge_choice
	if main.report.visible or main.popup_kind() != "":
		return _fail("the new term's choice opens over the report (%s) or a card (%s)" % [main.report.visible, main.popup_kind()])
	var when: Label = main.pledge_sheet.find_child("when", true, false)
	if when == null or not when.text.ends_with("July 2034"):
		return _fail("the new term's pledges are judged %s" % (when.text if when != null else "at no election"))
	if not await _until(func() -> bool: return not _words(again.rows[0])[2].begins_with("…"), 3000):
		return _fail("the new term's rows never say where each statistic is heading")
	var renew := ["poverty_rate", "emissions", "net_migration_annual"]
	var stood := {}
	for r in renew:
		again.pick(r)
		stood[r] = float(main.game.latest(r)) + float(main.game.latest("pledge_%s_change" % r))
	(main.pledge_sheet.find_child("make_pledges", true, false) as Button).pressed.emit()
	await _settle()
	if tracker.buttons.size() != 3 or tracker.shown.any(func(p): return str(p["verdict"]) != "" or not renew.has(str(p["row"]))):
		return _fail("the new term's tracker shows %s" % [tracker.shown])
	main.advance(1)
	await _settle()
	await _answer_all()
	var renewed: Array = main.pledges_made().map(func(p): return str(p["row"]))
	if renewed != _sorted_by(order, renew):
		return _fail("the new term made %s" % [renewed])
	for r in renew:
		if absf(float(main.game.latest("pledge_%s_target" % r)) - stood[r]) > absf(stood[r]) * 1e-6 + 1.0:
			return _fail("%s's new target is %s, not %s" % [r, main.game.latest("pledge_%s_target" % r), stood[r]])
	if main.game.latest("pledge_judged") != false or float(main.game.latest("pledge_line")) > 0.05 or not tracker.visible:
		return _fail("the new term starts judged (%s) at line %s" % [main.game.latest("pledge_judged"), main.game.latest("pledge_line")])
	print("pledges_check: offered 8, made 3 by the keyboard, no verdict for six months, off and back on course in a report under the tracker, kept by a save, judged on election night, three more for a new term")
	quit(0)


func _election_shown() -> bool:
	return main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible and main._dialog.title == "Election night"


func _report_lines(section: String) -> Array:
	for s in main._report_args[1] if main._report_args.size() > 1 else []:
		if str(s[0]) == section:
			return s[1]
	return []


func _words(row: Button) -> Array:
	var out := []
	for child in row.get_child(0).get_children():
		if child is Label:
			out.append((child as Label).text)
	return out


func _sorted_by(order: Array, picked: Array) -> Array:
	return order.filter(func(r): return picked.has(r))


func _answer_all() -> void:
	for i in 6:
		var waiting: Array = main.unanswered_dilemmas()
		if waiting.is_empty():
			break
		main.answer_dilemma(str(waiting[0]["name"]), 1)
		await _settle()


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)
		await process_frame


## Waits, by the scene tree's clock, until `ready` holds or `frames` frames have passed.
func _until(ready: Callable, frames := 1200) -> bool:
	for i in frames:
		if ready.call():
			return true
		await create_timer(0.01).timeout
	return ready.call()


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame


func _fail(message: String) -> void:
	push_error("pledges_check: " + message)
	print("pledges_check FAILED: " + message)
	quit(1)
