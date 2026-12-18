extends SceneTree
## Stage S37: a whole term of the 2025 UK scenario, played from the start screen as a reasonable
## player would, with pledges, the cabinet and the party on (the default game). A tool for a
## person to look at, not a check: it is in no list of checks. It saves a numbered picture at each
## point where the game asks something of the player or tells them something, and a LOG.md of each
## month, into DIR (user://tour_term if none is given). Beside tour.gd, which photographs screens.
##
## Stage S40: with the events too: it fills a post left empty as a player would, and counts what
## asks the player each month without counting a question twice.
##
## Run from the repository's root (about 7 minutes; G is the Godot binary):
##   xvfb-run -a -s "-screen 0 2800x1600x24" $G --rendering-driver opengl3 --resolution 1366x768 \
##     --path client --script res://tests/tour_term.gd -- --shots=DIR

const Format := preload("res://scripts/format.gd")

var main: Control
var shots := ""
var view := Vector2i(1366, 768)
var _n := 0
var _missed := PackedStringArray()
var _log := PackedStringArray()
var _q := 0  # questions answered, for varying the answers
var _month_questions := 0
var _most_flags := 2
var _most_rows := 0
var _brought := ""
var _t0 := 0
var _won := "unknown"

const PICK := ["waiting_list", "homes_built", "crime_incidents"]
const WANTED := ["Cabinet", "Party", "Your pledges", "Situations"]


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
	if shots == "":
		shots = ProjectSettings.globalize_path("user://tour_term")
	DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(view)
	root.size = view
	root.content_scale_factor = 1.0
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	await _play()
	var until := Time.get_ticks_msec() + 60000
	while main.effects_running and Time.get_ticks_msec() < until:
		await process_frame
	_write_log()
	print("tour_term: %d pictures in %s, %.1f minutes%s" % [_n, shots, (Time.get_ticks_msec() - _t0) / 60000.0,
		"" if _missed.is_empty() else "; missed: " + ", ".join(_missed)])
	quit(0)


# ---------------------------------------------------------------------------- the course

func _play() -> void:
	var screen = main.start_screen
	await _shot(0, "start-screen", screen != null and screen.visible)
	main.pledges_in_scripts = true  # the default game: pledges as a player's game makes them
	if screen != null:
		for i in screen.scenarios.size():
			if str(screen.scenarios[i].get("title", "")).contains("United Kingdom"):
				screen._choice.select(i)
				screen._choice.item_selected.emit(i)
		await _frames(4)
		screen._new.pressed.emit()
	else:
		main.start_from_screen(main.find_file("models/uk/scenarios/2025.toml"), PackedStringArray(), false)
	await _settle()
	await _wait(func() -> bool: return _pledge_sheet_open(), 20000)
	await _pick_pledges("pledge-choice")
	await _frames(20)
	await _shot(1, "board-first", main.started)
	_log_month(1, false, 0, [])
	# The first look round: the Cabinet sheet and Parliament.
	await _open_cabinet("cabinet-sheet")
	await _open_parliament("parliament")
	var guard := 0
	while main.started and not main.lost and guard < 70:
		guard += 1
		var m: int = main.game.steps_done()
		# Stage S41: Next month runs on through quiet months, so a planned move is made at the first
		# month the player is asked again on or after its month.
		for k in MOVES:
			if k <= m and not _moved.has(k):
				_moved[k] = true
				await _moves(k)
		var before := m
		var reported: bool = await _run_month()
		var now: int = main.game.steps_done()
		if now == before:
			break
		if _election_open():
			await _election_night(now)
			break
		await _after_month(now, reported, now - before)
	if main.lost:
		await _shot(main.game.steps_done(), "lost", true)


const MOVES := [1, 2, 4, 8, 10, 13, 20, 25, 30, 37, 44]
var _moved := {}


## The player's own moves at the start of month `m` (the months run so far).
func _moves(m: int) -> void:
	match m:
		1:
			await _bill("spending_health", 0.0, 1.05, true)
			await _bill("spending_social_care", 0.0, 1.05, true)
			await _bill("planning_rules", 3.0, 0.0, true)
			await _board_waiting(m)
		2:
			await _bill("spending_public_order", 0.0, 1.10, true)
			await _bill("sentencing", 3.0, 0.0, true)
			_brought = await _bring_in("policy:social_housing")
			await _board_waiting(m)
		4:
			await _bill("uc_child_limit", 3.0, 0.0, true)
		8:
			# The move to the market: taxes on business and the top cut, the unions' law tightened.
			await _bill("corporation_tax_rate", 20.0, 0.0, true)
			await _bill("higher_rate", 35.0, 0.0, false)
			await _bill("additional_rate", 40.0, 0.0, true)
			await _bill("trade_union_law", 2.0, 0.0, true)
			await _board_waiting(m)
			await _open_parliament("parliament-after-market-move")
		10:
			await _reshuffle()
		13:
			# A busy month: several bills at once.
			await _bill("basic_rate", 21.0, 0.0, false)
			await _bill("fuel_duty", 57.95, 0.0, false)
			await _bill("spending_defence", 0.0, 1.05, false)
			await _bill("personal_allowance", 13000.0, 0.0, false)
			await _bill("spending_health", 0.0, 1.03, true)
			await _board_waiting(m)
		20:
			await _bill("trade_union_law", 3.0, 0.0, true)
		25:
			await _bill("spending_health", 0.0, 1.05, false)
			await _bill("benefits_bill", 0.0, 1.03, true)
		30:
			await _open_cabinet("cabinet-sheet")
			await _open_parliament("parliament")
		37:
			await _bill("vat_rate", 19.0, 0.0, true)
		44:
			await _bill("spending_public_order", 0.0, 1.05, true)


## A bill typed in the policy's popup: `value` as typed, or the present setting times `factor`.
func _bill(lever: String, value: float, factor: float, picture: bool) -> void:
	if main.board.policy_of(lever) == "":
		_missed.append("no policy holds " + lever)
		return
	var typed := value
	if factor > 0.0:
		typed = float(main.game.latest(lever)) / main.fmt.minor * factor
	await _click_node(main.board.policy_of(lever))
	await _open()
	main.type_lever(lever, typed)
	await _settle()
	if picture:
		await _year()
		await _shot(main.game.steps_done(), "card-" + _slug(lever), main.policy_card() != null)
	main.close_popup()
	await _settle()


func _board_waiting(_m: int) -> void:
	await _frames(12)
	await _shot(main.game.steps_done(), "board-bills-waiting")


## Add policy, its area, the policy, its popup, "Put to the Commons".
func _bring_in(want: String) -> String:
	main._add_button.pressed.emit()
	await _open()
	var area := ""
	for a in main.board.areas:
		if main.board.available_in(str(a["name"])).has(want):
			area = str(a["name"])
	if area == "":
		main.close_overlay()
		await _shot(main.game.steps_done(), "add-policy", false)
		return ""
	main.add_list.show_area(area)
	await _frames(8)
	await _shot(main.game.steps_done(), "add-policy-" + _slug(area))
	main.add_list.chosen.emit(want)
	await _open()
	await _year()
	var card = main.policy_card()
	var put: bool = card != null and card.put_button != null and not card.put_button.disabled
	if put:
		card.put_button.pressed.emit()
		await _open()
	await _shot(main.game.steps_done(), "card-" + _slug(want.trim_prefix("policy:")) + "-put", put)
	main.close_popup()
	await _settle()
	return want if put else ""


## A reshuffle: the post whose minister is least loyal, the ablest on the back benches.
func _reshuffle(post_key := "") -> void:
	var m: int = main.game.steps_done()
	main._cabinet_button.pressed.emit()
	await _open()
	var panel = main.cabinet_panel
	var low := _lowest_minister()
	for p in main._cabinet.get("posts", []):
		if post_key == "" and int(p.get("holder", 0)) == int(low.get("number", -1)):
			post_key = str(p["key"])
	if post_key == "" and not main._cabinet.get("posts", []).is_empty():
		post_key = str(main._cabinet["posts"][0]["key"])
	var row: Control = panel.find_child("post_" + post_key, true, false)
	var change: Button = row.find_child("change", true, false) if row != null else null
	if change == null:
		await _shot(m, "reshuffle", false)
		main.close_overlay()
		return
	change.pressed.emit()
	await _settle()
	await _frames(10)
	await _shot(m, "cabinet-back-benches", panel.choosing != "")
	var appoint: Button = null
	for a in panel.find_children("appoint", "Button", true, false):
		if not (a as Button).disabled and appoint == null:
			appoint = a
	var did := appoint != null  # the button is freed once pressed: the sheet is built again
	if did:
		appoint.pressed.emit()
		await _settle()
		await _frames(10)
	await _shot(m, "cabinet-reshuffle-waiting", did)
	main.close_overlay()
	await _settle()


func _open_cabinet(what: String) -> void:
	main._cabinet_button.pressed.emit()
	await _open()
	await _frames(10)
	await _shot(main.game.steps_done(), what, main.overlay_open() == "cabinet")
	main.close_overlay()
	await _settle()


func _open_parliament(what: String) -> void:
	main._parliament_button.pressed.emit()
	await _open()
	await _frames(10)
	await _shot(main.game.steps_done(), what, main.overlay_open() == "parliament")
	main.close_overlay()
	await _settle()


## Next month pressed; every question it puts photographed and answered. True if a report opened.
func _run_month() -> bool:
	_month_questions = 0
	# Stage S40: what the cabinet and the party ask as the month starts (empty posts, a minister who
	# may resign, a challenge to come): with the questions put, the things this month asks.
	_month_asks = main.strip.flags.filter(func(f): return bool(f.get("urgent", false)) and not str(f.get("key", "")).begins_with("dilemma_")).size()
	await _questions()
	for f in main.strip.flags:
		if str(f.get("key", "")).begins_with("cabinet_empty_") and _filled < 4:
			_filled += 1
			await _reshuffle(str(f.get("post", "")))
			break
	if _election_open():
		return false
	var before: int = main.game.steps_done()
	await _wait(func() -> bool: return not main.game.is_busy(), 30000)
	main._advance[0].pressed.emit()
	await _settle()
	await _frames(8)
	if main.game.steps_done() == before:
		# Pressed while a question waits: the question is put again.
		await _questions()
		main._advance[0].pressed.emit()
		await _settle()
		await _frames(8)
	return main.report.visible


## Every question waiting: its sheet put (by Next month, as a player meets it), a picture, an answer.
func _questions() -> void:
	for i in 8:
		if main.unanswered_dilemmas().is_empty() or main.lost:
			return
		if main.dilemma_title() == "":
			main._advance[0].pressed.emit()  # Next month with a question waiting puts it
			await _open()
		if main.dilemma_title() == "":
			main.ask_dilemma()
			await _open()
		await _wait(func() -> bool: return main.answer_figures == null or not main.answer_figures.measuring, 20000)
		await _frames(10)
		var title: String = main.dilemma_title()
		var m: int = main.game.steps_done()
		var report_open: bool = main.report.visible
		await _shot(m, "question-" + _slug(title), title != "")
		_month_questions += 1
		var buttons: Array = main.answer_buttons.filter(func(b): return is_instance_valid(b) and not (b as Button).disabled)
		# A leadership vote faced could end the game: the player buys off or pays.
		if title.begins_with("Leadership"):
			buttons = buttons.filter(func(b): return not (b as Button).text.to_lower().contains("vote"))
		if buttons.is_empty():
			main.answer_dilemma(str(main.unanswered_dilemmas()[0]["name"]), 1)
		else:
			(buttons[_q % buttons.size()] as Button).pressed.emit()
		_q += 1
		await _settle()
		await _frames(6)


## After a month: its report, the strip, the board's milestones, the log line.
func _after_month(now: int, reported: bool, months := 1) -> void:
	var rows: int = main.report.lines_shown.size() if reported else 0
	var titles: Array = []
	if reported and main._report_args.size() > 1:
		for s in main._report_args[1]:
			if not (s[1] as Array).is_empty():
				titles.append(str(s[0]))
	var wanted := titles.any(func(t): return WANTED.has(t))
	# The approval's causes as the report names them, and as Parliament lists them each year.
	if reported and titles.has("Approval"):
		for sec in main._report_args[1]:
			if str(sec[0]) == "Approval":
				_approval.append("- %s, report: %s" % [main.fmt.month_name(now - 1), "; ".join((sec[1] as Array).map(func(l): return str(l["text"]).replace("  ", " ")))])
		if _approval_shots < 3:
			_approval_shots += 1
			wanted = true
	if now % 12 == 0:
		_approval.append("- %s, Parliament: %s" % [main.fmt.month_name(now - 1), "; ".join(main.approval_causes().slice(0, 8).map(func(c): return "%s %s pts" % [c[0], Format.signed(float(c[1]), 1)]))])
	# Stage S41: a picture of every month as the player meets it, the report or the quiet line.
	if reported:
		var tag := "report"
		for t in titles:
			if WANTED.has(t) or (t == "Approval" and _approval_shots > 0 and wanted):
				tag += "-" + _slug(t)
		if rows > _most_rows and now > 7:
			tag += "-longest"
		await _shot(now, tag)
	else:
		await _shot(now, "quiet")
	if reported:
		_most_rows = maxi(_most_rows, rows)
	_log_month(now, reported, rows, titles, months)
	main.report.dismiss()
	await _frames(8)
	var flags: Array = main.strip.flags
	if flags.size() >= 3 and flags.size() > _most_flags:
		await _shot(now, "strip-%d-pennants" % flags.size())
		if not main.strip.hidden_flags.is_empty() and flags.size() > _most_flags:
			main.strip.open_list()
			await _frames(10)
			await _shot(now, "strip-more-list")
			main.strip._list.hide()
		_most_flags = flags.size()
	if now in [12, 24, 36, 48]:
		await _shot(now, "board")
	if _pledge_sheet_open():
		await _pick_pledges("pledge-choice-again")


func _election_night(now: int) -> void:
	_log_month(now, main.report.visible, main.report.lines_shown.size(), [])
	await _open()
	await _shot(now, "election-night", true)
	var scroll: Array = main._dialog.find_children("*", "ScrollContainer", true, false)
	if not scroll.is_empty():
		(scroll[0] as ScrollContainer).scroll_vertical = 100000
		await _frames(10)
		await _shot(now, "election-night-scrolled")
	_won = "lost" if main.lost else "won"
	if main.lost:
		return
	main._dialog.close()
	await _settle()
	await _frames(20)
	# Each sheet after it: a report, the new pledges, questions, then the board.
	if main.report.visible:
		await _shot(now, "report-after-election")
		main.report.dismiss()
	for i in 4:
		if _pledge_sheet_open():
			await _pick_pledges("pledge-choice-new-term")
		elif main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
			await _shot(now, "sheet-" + _slug(str(main._dialog.title)))
			main._dialog.close()
			await _settle()
		elif main.dilemma_title() != "" or not main.unanswered_dilemmas().is_empty():
			await _questions()
		await _frames(10)
	await _shot(main.game.steps_done(), "board-after-election")
	await _run_month()
	await _after_month(main.game.steps_done(), main.report.visible)
	await _shot(main.game.steps_done(), "board-month-after-election")


## The pledges' sheet: a picture, three rows ticked, a picture, made.
func _pick_pledges(what: String) -> void:
	if not _pledge_sheet_open():
		await _shot(main.game.steps_done(), what, false)
		return
	var choice = main.pledge_choice
	await _wait(func() -> bool: return not _words_start(choice), 4000)
	await _frames(10)
	await _shot(main.game.steps_done(), what)
	var ticked := 0
	var order: Array = choice.offered.map(func(p): return str(p["row"]))
	for want in PICK:
		var i := order.find(want)
		if i >= 0 and ticked < 3:
			(choice.rows[i] as Button).button_pressed = true
			ticked += 1
	for i in choice.rows.size():
		if ticked < 3 and not (choice.rows[i] as Button).button_pressed and not (choice.rows[i] as Button).disabled:
			(choice.rows[i] as Button).button_pressed = true
			ticked += 1
	await _frames(10)
	await _shot(main.game.steps_done(), what + "-three-ticked")
	var make: Button = main.pledge_sheet.find_child("make_pledges", true, false)
	if make != null and not make.disabled:
		make.pressed.emit()
	await _settle()
	await _wait(func() -> bool: return not _pledge_sheet_open() and not main.game.is_busy(), 20000)
	await _settle()


func _words_start(choice) -> bool:
	for l in (choice.rows[0] as Node).find_children("*", "Label", true, false):
		if (l as Label).text.begins_with("…"):
			return true
	return false


# ---------------------------------------------------------------------------- the log

func _lowest_minister() -> Dictionary:
	var low := {}
	var holders := {}
	for p in main._cabinet.get("posts", []):
		holders[int(p.get("holder", 0))] = true
	for m in main._cabinet.get("ministers", []):
		if holders.has(int(m.get("number", -1))) and (low.is_empty() or float(m["loyalty"]) < float(low["loyalty"])):
			low = m
	return low


func _log_month(now: int, reported: bool, rows: int, titles: Array, months := 1) -> void:
	var approval = main.game.latest(main._approval_key())
	var ap := "%.1f" % (float(approval) * (100.0 if float(approval) <= 1.0 else 1.0)) if approval is float else str(approval)
	var capital := "%.1f" % float(main.game.latest("political_capital"))
	var standing := "%.0f" % float(main._party.get("standing", -1.0))
	var low := _lowest_minister()
	var loyal := "%s %.0f" % [str(low.get("name", "?")), float(low.get("loyalty", -1.0))] if not low.is_empty() else "-"
	var on := 0
	var off := 0
	for p in main.pledge_tracker.shown:
		if bool(p.get("judged", false)):
			if bool(p.get("on_course", false)):
				on += 1
			else:
				off += 1
	var pledges := "%d on / %d off" % [on, off] if on + off > 0 else "not judged"
	var flags: Array = main.strip.flags
	var tones := ",".join(flags.map(func(f): return str(f.get("tone", "")) + ":" + str(f.get("key", ""))))
	# Stage S40: a month's things are the questions put in it and what the cabinet and the party asked
	# as it started (the pennant of the question for next month counted it twice, once in each month).
	var decide := _month_questions + _month_asks > 0
	_log.append("| %d | %d | %s | %s | %s | %s | %s | %s | %d | %d | %s | %d | %s | %s |" % [now, months, main.fmt.month_name(now - 1),
		ap, capital, standing, loyal, pledges, flags.size(), rows, ",".join(titles), _month_questions,
		"yes" if decide else "no", tones])
	_months.append(months)
	_decide.append(decide)
	_things.append(_month_questions + _month_asks)
	if reported:
		_reports += 1


var _decide: Array = []
var _month_asks := 0
var _filled := 0
var _approval: PackedStringArray = []
var _approval_shots := 0
var _things: Array = []
var _reports := 0
var _months: Array = []


func _write_log() -> void:
	var out := PackedStringArray()
	out.append("# Term tour log")
	out.append("")
	out.append("Approval = the player's own party's share (%s). Decide = a question put, or a pennant for the cabinet or the party that asks for action as the month starts. Things = questions + such pennants." % main._approval_key())
	out.append("")
	out.append("| Step | Months | Month | Approval | Capital | Party standing | Least loyal minister | Pledges | Pennants | Report rows | Report sections | Questions | Decide | Pennants (tone:key) |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	out.append_array(_log)
	out.append("")
	out.append("## Approval's causes")
	out.append("")
	out.append_array(_approval)
	var quiet := 0
	var busy := 0
	var run := 0
	var longest := 0
	for i in _decide.size():
		if not _decide[i]:
			quiet += 1
			run += 1
			longest = maxi(longest, run)
		else:
			run = 0
		if int(_things[i]) >= 3:
			busy += 1
	out.append("")
	out.append("- Presses with nothing to decide: %d of %d" % [quiet, _decide.size()])
	out.append("- Presses whose report opened: %d of %d" % [_reports, _decide.size()])
	# Stage S41: in months, a press that ran on counts its quiet months before the last.
	var months := 0
	var still := 0
	var longest_months := 0
	var most := 1
	var ran_on := 0
	for i in _months.size():
		var n := int(_months[i])
		months += n
		most = maxi(most, n)
		if n > 1:
			ran_on += 1
		still += n - 1
		if _decide[i]:
			longest_months = maxi(longest_months, still)
			still = 0
		else:
			still += 1
			longest_months = maxi(longest_months, still)
	out.append("- Months run: %d in %d presses; %d presses ran on, the most months in one press %d" % [months, _months.size(), ran_on, most])
	out.append("- Months with nothing to decide: %d of %d; longest run of them %d" % [months - _decide.filter(func(x): return x).size(), months, longest_months])
	out.append("- Months with 3 or more things at once: %d" % busy)
	out.append("- Longest run of presses with nothing to decide: %d" % longest)
	out.append("- The election: %s" % _won)
	out.append("- Pictures: %d; run took %.1f minutes" % [_n, (Time.get_ticks_msec() - _t0) / 60000.0])
	if not _missed.is_empty():
		out.append("- Missed: " + ", ".join(_missed))
	var f := FileAccess.open(shots.path_join("LOG.md"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(out) + "\n")


# ---------------------------------------------------------------------------- helpers

func _pledge_sheet_open() -> bool:
	return main.pledge_sheet != null and is_instance_valid(main.pledge_sheet) and main.pledge_sheet.visible


func _election_open() -> bool:
	return main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible \
		and str(main._dialog.title).begins_with("Election night")


func _click_node(key: String) -> void:
	var rect: Rect2 = main._node_rect(key)
	if rect.size.x > 0.0:
		var at := rect.get_center()
		if DisplayServer.get_name() != "headless":
			Input.warp_mouse(at)
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = at
			click.global_position = at
			root.push_input(click)
		await _frames(4)
	if main.policy_card() == null or main.policy_card().key != key:
		main.open_node(key)


static func _slug(text: String) -> String:
	var out := ""
	for c in text.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "-"
	while out.contains("--"):
		out = out.replace("--", "-")
	return out.trim_prefix("-").trim_suffix("-").left(40)


## The whole screen, numbered, named for the month (months run) and the step.
func _shot(month: int, name: String, reached := true) -> void:
	_n += 1
	var file := "%03d-m%02d-%s%s.png" % [_n, month, "" if reached else "MISSED-", name]
	if not reached:
		_missed.append(name)
	if DisplayServer.get_name() == "headless":
		return
	await _frames(8)
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null:
		image.save_png(shots.path_join(file))
	print("tour_term: ", file)


func _wait(done: Callable, most_ms: int) -> void:
	var until := Time.get_ticks_msec() + most_ms
	while Time.get_ticks_msec() < until and not done.call():
		await process_frame


func _open() -> void:
	await _settle()
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until:
		var card: Control = main.popup.card
		if not main.popup.is_open() or (card.scale.is_equal_approx(Vector2.ONE) and card.modulate.a >= 0.999):
			break
		await process_frame
	await _frames(10)


func _year() -> void:
	var card = main.policy_card()
	if card == null:
		return
	card.year_shown = []
	var until := Time.get_ticks_msec() + 30000
	while main.policy_card() == card and card.year_shown.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _settle() -> void:
	await _frames(4)
	var until := Time.get_ticks_msec() + 180000
	while main.game != null and (main.game.is_busy() or main.advance_queued()) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(4)
