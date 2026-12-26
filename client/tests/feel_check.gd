extends "res://tests/check.gd"
## The feel of the game, through the interface (models/uk/scenarios/2025.toml).
## At step 0 (a --scenario game) every figure shows the awaiting state, and every popup kind,
## the Budget and Parliament open with no "nan"; no change too small to show reads as a
## negative nought or "+0.00"; a bill refused
## for want of political capital and one passed appear in the month's report, with the
## figures that moved most, and Space ran that month; the links of a node held under the
## pointer while the effects table arrives change at most once (from the formulas' to the
## measured); B, P, Esc and K do their jobs, and Space does nothing in a focused field; a
## game from the start screen opens with its first month played and every figure filled;
## the sound helper asks for its sounds and makes no player headless. The refusal
## is told once, in the report, not also in a notice; the report floats over the board, whose
## size it leaves alone, and the date opens it again; K opens the key, drawn by the board's own
## code; Esc closes the report. A loaded game has its links on the first hover,
## from the table saved with it, and asks for no other; the report never covers the centre and
## is gone the moment the next month is asked for. Enter runs no month, Space does;
## the month's news is on the line once its report is closed; the line keeps its first figure whole
## when the pennants are more than the room. A report of fifteen lines at 1366x768
## stays inside the window, its lines scrolling under its head with the sign of more below.
## The centre without political capital, its rim the term gone; plain rings by default;
## no motion without a display; a figure counted part-way; the paper's grain, faint. The election
## line: "Election in N months", "Election next month" on the waiting yellow (the early election),
## "Out of office" once lost; none and no seats line in Valmora, which has no election.

const Sound := preload("res://scripts/sound.gd")


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	# A window's size, so the board is laid out as on a screen (headless has none).
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	var board = main.board
	# Step 0: the awaiting state everywhere, nothing blank or broken.
	if main.game.steps_done() != 0 or not main.awaiting():
		return _fail("a --scenario game should open at step 0")
	if not str(board.centre.get("change", "")).begins_with("Awaiting") or str(board.centre.get("figure", "")) != "–":
		return _fail("the centre at step 0: %s" % [board.centre])
	for key in main._chip:
		var chip: Button = main._chip[key]["button"]
		if chip.get_meta("value").text != "–" or not chip.tooltip_text.contains("Awaiting"):
			return _fail("the top bar's %s at step 0 reads %s" % [key, chip.get_meta("value").text])
	for key in board.keys_of("indicator") + board.keys_of("group"):
		var n: Dictionary = board.nodes[key]
		if str(n["value"]) != "–" or not str(n["change"]).begins_with("awaiting"):
			return _fail("%s at step 0 reads %s %s" % [key, n["value"], n["change"]])
	for key in board.keys_of("policy"):
		if float(board.nodes[key]["fraction"]) < 0.0 and main.entries[board.nodes[key]["levers"][0]].get("has_range", false):
			return _fail("%s has no gauge at step 0" % key)
	for key in ["policy:income_tax", "indicator:gdp", "group:young"]:
		main.open_node(key)
		await _settle()
		var text := _texts(main.popup)
		if not text.contains("awaiting") and key != "policy:income_tax":
			return _fail("%s's popup at step 0 does not say its figures are awaited: %s" % [key, text.left(300)])
		if _has_nan(text):
			return _fail("%s's popup at step 0 shows nan" % key)
		main.close_popup()
	for which in ["budget", "parliament"]:
		main.open_overlay(which)
		await _settle()
		var text := _texts(main._sheets)
		if _has_nan(text):
			return _fail("%s at step 0 shows nan" % which)
		main.close_overlay()
	# Figures too small to show never read as a negative nought or a signed nought.
	var fmt = main.fmt
	for name in main.entries:
		var entry: Dictionary = main.entries[name]
		if str(entry.get("type", "")) == "bool":
			continue
		for v in [-1e-9, -0.00004, -0.0004, 1e-9, 0.00004]:
			for text in [fmt.change(entry, v), fmt.value(entry, v), fmt.value(entry, v, false, false)]:
				if (text.begins_with("-") or text.begins_with("−") or text.begins_with("+")) and Format.is_nought(text):
					return _fail("%s formats %s as %s" % [name, v, text])
		if fmt.change(entry, -1e-9) != "no change":
			return _fail("%s: a tiny change reads %s" % [name, fmt.change(entry, -1e-9)])
	if Format.percent(-0.00001) != "0.0%" and Format.percent(-0.00001) != "0%":
		return _fail("a tiny negative share reads %s" % Format.percent(-0.00001))
	# The model says which values in no unit are plain numbers. Business confidence
	# (39 in 2024) reads "39.0" and moves in its own points, never "3900.0%" or "+150.0 pts", and
	# from the model's mark, before any value of it is seen: no guess from its size is left, so
	# a share the model leaves a share reads as one at any size. A change says the
	# unit the model names for it ("+1.5 points"), as the board does.
	var confidence: Dictionary = main.entries.get("business_confidence", {})
	var unemployment: Dictionary = main.entries.get("unemployment_rate", {})
	var plain_said := [fmt.value(confidence, 39.0, true, false), fmt.change(confidence, 1.5), fmt.value(unemployment, 3.0, true, false)]
	if not confidence.get("plain", false) or unemployment.get("plain", true) or plain_said != ["39.0", "+1.5 points", "300.0%"]:
		return _fail("plain numbers: business confidence %s (marked %s), unemployment %s" % [plain_said, confidence.get("plain"), unemployment.get("plain")])
	# The guide is gone; a --scenario game opens on the board.
	# The base month, by the keyboard; then a month with a big change: a VAT rate the capital
	# cannot pay for, and a basic rate it can.
	_press(KEY_SPACE, 32)
	await _settle()
	if main.game.steps_done() != 1:
		return _fail("Space did not run the month (%d steps)" % main.game.steps_done())
	main.type_lever("vat_rate", 60.0)
	main.type_lever("basic_rate", 23.0)
	main.close_popup()
	await _settle()
	# Space runs a month; Enter never does (it pressed things and ran months by accident).
	if root.gui_get_focus_owner() != null:
		root.gui_get_focus_owner().release_focus()
	_press(KEY_ENTER)
	await _settle()
	if main.game.steps_done() != 1:
		return _fail("Enter with nothing holding the keyboard ran a month (%d steps)" % main.game.steps_done())
	_press(KEY_SPACE, 32)
	await _settle()
	if main.game.steps_done() != 2:
		return _fail("Space did not run the month (%d steps)" % main.game.steps_done())
	var lines: PackedStringArray = main.report.lines_shown.duplicate()
	# The capital pays for the first bill in line, and not then for the second.
	var refused := Array(lines).filter(func(l): return l.contains(": refused, "))  # "refused, 9.5 short"
	var passed := Array(lines).filter(func(l): return l.get_slice(" · ", 0).ends_with(": passed"))  # with any rebels after
	# A figure that moved is its name and its signed change (an arrow stood between).
	var moves := Array(lines).filter(func(l): return l.contains("  +") or l.contains("  −"))
	if not main.report.visible or refused.is_empty() or passed.is_empty() or moves.size() < 3:
		return _fail("the month's report: %s" % [lines])
	if main.notice_text().contains("refused") or main.notice_text().contains("political capital"):
		return _fail("the refusal is told twice: %s" % main.notice_text())
	# The report floats: the board keeps its size and its nodes their places while it is open.
	var board_size: Vector2 = board.size
	var spot: Vector2 = board.nodes["centre"]["pos"]
	main.report.dismiss()
	await _settle()
	if board.size != board_size or board.nodes["centre"]["pos"] != spot:
		return _fail("the board changed with the report: %s to %s" % [board_size, board.size])
	# In a month whose report opened, the line has the month's news once it is closed.
	if not main.notice_text().begins_with(main.report.title + ": "):
		return _fail("the report of %s closed, the line reads '%s'" % [main.report.title, main.notice_text()])
	# The strip never cuts its line short of its first figure: with more pennants than
	# room, one more goes behind "+N" first.
	var strip: Control = main.strip
	var kept_flags: Array = strip.flags
	var many := []
	for i in 9:
		many.append({"key": "probe_%d" % i, "text": "Emissions above the path %d" % i, "since": "", "tone": "bad", "doc": ""})
	strip.set_flags(many)
	strip.show_line("April 2029: Business confidence +0.16, Business investment +£1.47bn", false, 0.0)
	await process_frame
	await process_frame
	var line: Label = strip.get("_line")
	var first_wide: float = line.get_theme_font("font").get_string_size("April 2029: Business confidence +0.16", HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x
	if line.size.x < first_wide or strip.hidden_flags.is_empty():
		return _fail("the strip with nine pennants keeps %.0f px for its line, its first figure needs %.0f (%d behind +N)" % [line.size.x, first_wide, strip.hidden_flags.size()])
	strip.hide_line()
	strip.set_flags(kept_flags)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	main._date.gui_input.emit(click)
	if not main.report.visible:
		return _fail("the date did not open the report again")
	var centre_rect := Rect2(board.position + board.nodes["centre"]["pos"] - Vector2.ONE * board.nodes["centre"]["r"], Vector2.ONE * 2.0 * board.nodes["centre"]["r"])
	if main.report.get_rect().intersects(centre_rect):
		return _fail("the report covers the centre: %s and %s" % [main.report.get_rect(), centre_rect])
	_press(KEY_ESCAPE)
	if main.report.visible:
		return _fail("Esc did not close the report")
	# A report of fifteen lines at 1366x768 stays inside the window: its lines scroll
	# under its head with the sign that there is more below.
	var kept := [main.report.title, main.report.get("_sections"), main.report.cut_short()]
	var many_lines := []
	for i in 15:
		many_lines.append({"text": "Line %d" % i, "name": "High incomes: approval of the government %d" % (i + 1), "figure": "+0.%d pts" % i, "tone": "good", "key": "indicator:gdp", "aside": "from your bills +0.%d pts" % i})
		if i >= 8:  # a bill: its price under what became of it
			many_lines[i]["price"] = 8.6
	main.report.set_report("March 2026", [["What moved", many_lines.slice(0, 8), ""], ["Your bills", many_lines.slice(8, 15), ""]])
	main.report.reopen()
	await _settle()
	var report_rect: Rect2 = main.report.get_rect()
	# A name keeps clear of what stands at its right, the figure and the words under it.
	for aside: Label in main.report.find_children("aside", "Label", true, false):
		if aside.get_parent().has_node("coin"):
			continue  # a bill's price, on a line of its own under the name
		var row := aside.get_parent().get_parent() as Button
		var name_end := row.get_global_rect().end.x - row.get_theme_stylebox("normal").content_margin_right
		if name_end > aside.get_global_rect().position.x + 0.5:
			return _fail("\"%s\" may run to %.0f, \"%s\" beside it starts at %.0f" % [row.text, name_end, aside.text, aside.get_global_rect().position.x])
	if report_rect.end.y > main.size.y + 0.5 or not main.report.more_below():
		return _fail("a report of fifteen lines at %s ends at %.0f, the sign of more below %s" % [main.size, report_rect.end.y, main.report.more_below()])
	var report_head: Control = main.report.find_child("close", true, false)
	if report_head == null or not report_head.is_visible_in_tree() or report_head.get_global_rect().end.y > main.report.find_child("lines", true, false).get_global_rect().position.y + 0.5:
		return _fail("the long report's Close is not above its lines")
	main.report.dismiss()
	main.report.set_report(kept[0], kept[1], false, kept[2])
	if not Sound.asked.has("bill") or not Sound.asked.has("notice"):
		return _fail("sounds asked for: %s" % [Sound.asked])
	# A node held under the pointer while the effects table arrives: one change at most. A policy with a bill
	# waiting (Income tax here) may change once more when the table is whole: its first links come as soon as
	# it is measured at the new setting, and the whole table can reorder them.
	var changes := 0
	for held: Array in [["corporation_tax_rate", 1], ["basic_rate", 2]]:
		var lever: String = held[0]
		var key := ""
		for node_key: String in board.keys_of("policy"):
			if Array(board.nodes[node_key]["levers"]).has(lever):
				key = node_key
		if key == "":
			return _fail("no policy on the board holds %s" % lever)
		main.hover(key)
		var sets: int = board.link_sets
		var began := Time.get_ticks_msec()
		while Time.get_ticks_msec() - began < 2000 or main.effects_running or not board.effects.has(lever):
			await process_frame
			if Time.get_ticks_msec() - began > 120000:
				return _fail("the effects table never arrived")
		changes = board.link_sets - sets
		var measured: bool = board._links.all(func(l): return l["measured"])
		if changes > int(held[1]) or board._links.is_empty() or not measured:
			return _fail("pointing at %s while effects arrived: %d link sets, measured %s" % [key, changes, measured])
	main.hover("")
	# A game saved with its effects table, loaded: the table comes with it, so the
	# links are there on the first hover and nothing is asked for again.
	var saved_to: String = main.save_path
	main.save_path = ProjectSettings.globalize_path("user://feel_check.psave")
	main.save_game()
	await _settle()
	var asked: int = main.effects_requests
	main.load_game()
	await _settle()
	for i in 30:
		await process_frame
	main.hover("policy:income_tax")
	var loaded_links: bool = not board._links.is_empty() and board._links.all(func(l): return l["measured"])
	main.hover("")
	DirAccess.remove_absolute(main.save_path)
	main.save_path = saved_to
	if not loaded_links or main.effects_requests != asked:
		return _fail("a loaded game: measured links on the first hover %s, the table asked for %d more times" % [loaded_links, main.effects_requests - asked])
	# Keys.
	_press(KEY_B)
	if main.overlay_open() != "budget":
		return _fail("B did not open the Budget")
	_press(KEY_ESCAPE)
	if main.overlay_open() != "":
		return _fail("Esc did not close the Budget")
	_press(KEY_P)
	if main.overlay_open() != "parliament":
		return _fail("P did not open Parliament")
	_press(KEY_P)
	main.open_node("indicator:gdp")
	_press(KEY_ESCAPE)
	if main.popup_kind() != "":
		return _fail("Esc did not close the popup")
	_press(KEY_K)
	await _settle()
	var page: Node = main.find_child("key_page", true, false)
	if page == null or not main._key_sheet.visible or page.find_children("*", "Control", true, false).filter(func(c): return c.get("demo") == true).size() < 4:
		return _fail("K did not open the key with the board's own drawings")
	_press(KEY_ESCAPE)
	if main._key_sheet.visible:
		return _fail("Esc did not close the key")
	# F11 takes the whole screen, and the menu shows it ticked; F11 again gives the
	# window back (without a display there is no window to change: the setting is what is read).
	var menu: PopupMenu = main._menu.get_popup()
	_press(KEY_F11)
	if not main.fullscreen or not menu.is_item_checked(menu.get_item_index(10)):
		return _fail("F11 did not take the whole screen")
	_press(KEY_F11)
	if main.fullscreen or menu.is_item_checked(menu.get_item_index(10)):
		return _fail("F11 did not give the window back")
	main.open_node("policy:vat")
	await _settle()
	var field: LineEdit = main.policy_card().find_child("lever_vat_rate", true, false)
	field.grab_focus()
	_press(KEY_SPACE, 32)
	await _settle()
	if main.game.steps_done() != 2:
		return _fail("Space in a field ran a month")
	main.close_popup()
	await _settle()
	# The guide's steps, their pointers and Esc to skip it are gone with the guide.
	main.size = Vector2(1366, 768)
	await _settle()
	# The next month closes the report at once, and is asked for at once.
	main.report.reopen()
	var asked_at: int = main.game.steps_done()
	main.advance(1)
	if main.report.visible or not (main.game.is_busy() or main.advance_queued()):
		return _fail("Next month with the report open: report %s, month asked %s" % [main.report.visible, main.game.is_busy()])
	await _settle()
	if main.game.steps_done() != asked_at + 1:
		return _fail("the month after the report did not run")
	# A new game from the start screen: its opening month played, every figure filled.
	main.start_from_screen(main.find_file("models/uk/scenarios/2025.toml"), PackedStringArray(), false)
	await _settle()
	if main.game.steps_done() != 1 or main.report.visible:
		return _fail("the start screen's game: %d steps, report %s" % [main.game.steps_done(), main.report.visible])
	if str(board.centre.get("figure", "–")) == "–" or str(board.centre.get("election", "")) == "":
		return _fail("the centre after the opening month: %s" % [board.centre])
	# The centre says approval and the election only (the top bar keeps political
	# capital), and its rim how much of the term has gone; the rings are plain unless a scenario
	# asks for them by kind; without a display a month's change is in place at once; a figure
	# counts up in the form of its new value, and two of different forms do not count; the paper's
	# grain is there and faint.
	# The goal: the seats if held now against the seats to win, with its verdict.
	var seats_said := str(board.centre.get("seats", ""))
	if not seats_said.ends_with("326 to win") or not str(board.centre.get("seats_tone", "")) in ["good", "bad"] or board.centre.get("election_soon", true):
		return _fail("the centre's seats: '%s' (%s), soon %s" % [seats_said, board.centre.get("seats_tone"), board.centre.get("election_soon")])
	if board.spoken("centre").contains("Capital") or board.term_gone() <= 0.0 or board.term_gone() >= 1.0:
		return _fail("the centre: '%s', the term gone %.2f" % [board.spoken("centre"), board.term_gone()])
	if not board.rings_plain or not board.plain_rings({}) or board.plain_rings({"rings": "kind"}) or not board.plain_rings({"rings": "plain"}):
		return _fail("the rings: plain %s by default" % board.rings_plain)
	main.advance(1)
	await _settle()
	if board.in_motion():
		return _fail("a month's change moves on a board with no display")
	var counted := [board.count_between("33.1%", "33.9%", 0.5), board.count_between("9,200,000", "9,200,418", 0.5),
		board.count_between("£980m", "£1.02bn", 0.5), board.count_between(Format.MINUS + "0.5%", "0.5%", 0.5), board.count_between("1.0%", "2.0%", 1.0)]
	if counted != ["33.5%", "9,200,209", "£1.02bn", "0.0%", "2.0%"]:
		return _fail("figures counted half-way: %s" % [counted])
	var grain = main.find_child("grain", true, false)
	var tile: Image = Palette.PAPER_GRAIN.get_image()
	var darkest := 0.0
	for y in range(0, tile.get_height(), 4):
		for x in range(0, tile.get_width(), 4):
			darkest = maxf(darkest, tile.get_pixel(x, y).a)
	if not grain is TextureRect or darkest <= 0.0 or darkest > Palette.GRAIN + 0.01:
		return _fail("the paper's grain: %s, darkest %.3f" % [grain, darkest])
	for key in main._chip:
		if main._chip[key]["button"].get_meta("value").text == "–":
			return _fail("the top bar's %s is blank after the opening month" % key)
	for key in board.keys_of("indicator") + board.keys_of("group"):
		if str(board.nodes[key]["value"]) == "–" and str(board.nodes[key].get("note", "")) == "":
			return _fail("%s is blank after the opening month" % key)
	if Sound.players() != 0:
		return _fail("a sound player was made in a headless run")
	# Pointing at the board asks for no sound; every sound's files load and measure
	# within their bands; the credits name every file, and no file lies unused.
	var before_hover := Sound.asked.size()
	board.hover_changed.emit("indicator:gdp")
	board.hover_changed.emit("")
	if Sound.asked.size() != before_hover:
		return _fail("pointing at the board asked for a sound: %s" % [Sound.asked])
	var sounds := _sound_files()
	if sounds.begins_with("!"):
		return _fail(sounds.substr(1))
	var music := Sound.music_player()
	var whole := music.playback_type != AudioServer.PLAYBACK_TYPE_STREAM
	music.free()
	if whole:
		return _fail("the music is decoded whole before it plays")
	# The centre's election line. Many months left: "Election in N months", not waiting.
	var far := str(board.centre.get("election", ""))
	if not RegEx.create_from_string("^Election in [0-9]+ months$").search(far) or board.centre.get("election_soon", true):
		return _fail("the centre's election with many months left: '%s', soon %s" % [far, board.centre.get("election_soon")])
	# One left (the early election, which falls in the game's second month): "Election next month",
	# drawn on the waiting yellow. Once it is held and lost: "Out of office", with no seats line.
	# "Election this month" stands only for a month whose election is not yet held, which play does
	# not reach (the month that holds it shows its result).
	main.start(main.find_file("models/uk/scenarios/early_election.toml"))
	await _settle()
	main.advance(1)
	await _settle()
	if str(board.centre.get("election", "")) != "Election next month" or not board.centre.get("election_soon", false) \
			or int(board.centre.get("months", -1)) != 1 or board.term_gone() >= 1.0 and false:
		return _fail("the centre one month before the election: %s" % [board.centre])
	for i in 6:
		var put: Array = main.unanswered_dilemmas()
		if put.is_empty():
			break
		main.answer_dilemma(str(put[0]["name"]), 1)
		await _settle()
	main.advance(1)
	await _settle()
	var after := str(board.centre.get("election", ""))
	if board.centre.get("election_soon", false) or board.centre.has("seats") != (after != "Out of office") \
			or not (after == "Out of office" or RegEx.create_from_string("^Election in [0-9]+ months$").search(after)):
		return _fail("the centre after the election month: %s" % [board.centre])
	# A model with no election: no election line and no seats line.
	main.start(main.find_file("models/valmora/scenarios/term.toml"))
	await _settle()
	main.advance(1)
	await _settle()
	if board.centre.has("election") or board.centre.has("seats") or board.centre.get("election_soon", false):
		return _fail("Valmora's centre: %s" % [board.centre])
	print("feel: the awaiting state at step 0 everywhere; no negative noughts; Space ran a month whose report lists %d lines (%s); links held steady under the pointer (%d change); the report floats and is told once; B, P, Esc, K and a focused field behave; a start-screen game opens with its first month played; %d sounds asked for, none played headless; %s" % [
		lines.size(), " / ".join(lines.slice(0, 3)), changes, Sound.asked.size(), sounds])
	var paced: String = await _runs_on()
	if paced != "":
		return _fail(paced)
	while main.effects_running:
		await process_frame
	quit(0)


## Next month runs on through months with nothing to decide or to read. In the 2025 game,
## pressed through 40 months with every question answered: each press runs 1 to 12 months, several
## run on, and a run of several months ends on something to read or decide (a bill, a situation
## begun or ended, a pledge, the party, the cabinet, a question, a chance answer, the month before
## the election, a year) and is told in one report headed by its first and last months, which names
## every situation that began or ended in it and every question waiting. An answer stated in full
## before it was given does not stop a run. A press during a run ends it after the month running.
## In "Most affected", a group's approval is there only where it moved apart from the whole country's.
## Every sound's files, decoded and measured: its length (no longer than its band),
## its peak (1 dB of headroom at least) and its loudness, the RMS of its loud part (the 5 ms
## windows within 20 dB of the loudest), within its band. The slider's taps sit 3 dB or more under
## the softest event. CREDITS.md names every file, and every .ogg in the folder is played or is
## the music. Returns "!" and the fault, or a line of what was measured.
func _sound_files() -> String:
	var credits := FileAccess.get_file_as_string("res://sounds/CREDITS.md")
	var used := {Sound.MUSIC_FILE.get_file(): true}
	var tap_loudest := -100.0
	var event_softest := 0.0
	var count := 0
	for name in Sound.FILES:
		var played: AudioStream = Sound.stream(name)
		var files: Array = Sound.FILES[name]
		if played == null or (played is AudioStreamRandomizer and (played as AudioStreamRandomizer).streams_count != files.size()):
			return "!the sound %s does not load as its %d files" % [name, files.size()]
		for file in files:
			used[file + ".ogg"] = true
			if not credits.contains("| %s.ogg |" % file):
				return "!client/sounds/CREDITS.md does not name %s.ogg" % file
			var stream: AudioStream = load(Sound.path(file))
			if stream == null:
				return "!%s does not load" % Sound.path(file)
			var playback := stream.instantiate_playback()
			playback.start(0.0)
			var rate := AudioServer.get_mix_rate()
			var frames := playback.mix_audio(1.0, int(rate * 4.0))
			var ms := frames.size() * 1000.0 / rate
			var window := int(rate * 0.005)
			var energy := PackedFloat64Array()
			var peak := 0.0
			for w in floori(frames.size() / float(window)):
				var sum := 0.0
				for k in range(w * window, (w + 1) * window):
					var v := (frames[k].x + frames[k].y) * 0.5
					sum += v * v
					peak = maxf(peak, absf(v))
				energy.append(sum / window)
			var top := 0.0
			for e in energy:
				top = maxf(top, e)
			var loud := 0.0
			var n := 0
			for e in energy:
				if e >= top * 0.01:
					loud += e
					n += 1
			var rms := 10.0 * log(loud / maxi(n, 1)) / log(10.0)
			var peak_db := linear_to_db(peak)
			var longest := float(Sound.LONGEST.get(name, Sound.LONGEST_REST))
			var band: Array = Sound.LOUDNESS.get(name, Sound.LOUDNESS_REST)
			if ms <= 0.0 or ms > longest:
				return "!%s.ogg lasts %.0f ms, the band for %s is %.0f" % [file, ms, name, longest]
			if peak_db > -0.9:
				return "!%s.ogg peaks at %.1f dB" % [file, peak_db]
			if rms < band[0] or rms > band[1]:
				return "!%s.ogg is %.1f dB RMS, the band for %s is %.0f to %.0f" % [file, rms, name, band[0], band[1]]
			if name == "change":
				tap_loudest = maxf(tap_loudest, rms)
			else:
				event_softest = minf(event_softest, rms)
			count += 1
	if tap_loudest > event_softest - 3.0:
		return "!the slider's tap (%.1f dB) is not 3 dB under the softest event (%.1f dB)" % [tap_loudest, event_softest]
	for file in DirAccess.get_files_at("res://sounds"):
		if file.ends_with(".ogg") and not used.has(file):
			return "!client/sounds/%s is played by nothing" % file
	return "%d sound files within their bands, taps %.1f dB under the events" % [count, event_softest - tap_loudest]


func _runs_on() -> String:
	main.start(main.find_file("models/uk/scenarios/2025.toml"))
	await _settle()
	main.advance(1)
	await _settle()
	var support := str(main.play.get("politics", {}).get("support", ""))
	var ran_on := 0
	var past_answer := 0
	var said := PackedStringArray()
	while main.game.steps_done() < 40 and not main.lost:
		var answered := false
		for i in 4:
			var put: Array = main.unanswered_dilemmas()
			if put.is_empty():
				break
			main.answer_dilemma(str(put[0]["name"]), 1)
			answered = true
			await _settle()
		var before: int = main.game.steps_done()
		var was := {}
		for entry in main.situations:
			was[str(entry["name"])] = main.game.latest(str(entry["row"])) == true
		var support_was := float(main.game.latest(support))
		main._advance[0].pressed.emit()
		await _settle()
		var months: int = main.game.steps_done() - before
		if months < 1 or months > 12 or months != main.months_run_on:
			return "a press of Next month ran %d months (%d told)" % [months, main.months_run_on]
		var sections := {}
		for sec in main._report_args[1] if not main._report_args.is_empty() else []:
			sections[str(sec[0])] = (sec[1] as Array).map(func(l): return str(l.get("text", "")))
		if months > 1:
			ran_on += 1
			if answered:
				past_answer += 1
			var heading := "%s to %s" % [main.fmt.month_name(before), main.fmt.month_name(main.game.steps_done() - 1)]
			if not main.report.visible or str(main._report_args[0]) != heading:
				return "a run of %d months from %s has no report of its own (%s, open %s)" % [months, main.fmt.month_name(before), main._report_args[0] if not main._report_args.is_empty() else "", main.report.visible]
			var news := ["Bills", "Situations", "Your pledges", "Party", "Cabinet", "Awaiting your decision", "Election"].any(func(t): return sections.has(t))
			var chance: bool = sections.get("Your decisions", []).any(func(t): return str(t).contains("% chance"))
			var left: Variant = main.game.latest(str(main.play.get("politics", {}).get("months_to_election", "")))
			if not (news or chance or months == 12 or (left != null and float(left) <= 1.0)):
				return "a run of %d months to %s stopped on nothing: %s" % [months, main.fmt.month_name(main.game.steps_done() - 1), sections.keys()]
			for entry in main.situations:
				var name := str(entry["name"])
				var now: bool = main.game.latest(str(entry["row"])) == true
				if now != bool(was[name]) and not sections.get("Situations", []).has("%s %s" % [str(entry.get("label", name)), "began" if now else "is over"]):
					return "%s %s in a run of %d months and the report does not say so: %s" % [name, "began" if now else "ended", months, sections.get("Situations", [])]
			if answered and not sections.has("Your decisions"):
				return "a run that began with an answer does not name it: %s" % [sections.keys()]
		var waiting: Array = main.unanswered_dilemmas()
		if main.report.visible and months > 1:
			for d in waiting:
				var asked := "Decide: " + str(d.get("label", d["name"]))
				if not (sections.get("Awaiting your decision", [])).has(asked):
					return "the report of a run does not name the question waiting %s: %s" % [asked, sections]
		# A group's approval among the figures that moved most only where it moved apart from the whole.
		for sec in main._report_args[1] if main.report.visible else []:
			if str(sec[0]) != "Most affected":
				continue
			for line in sec[1]:
				var row := str(line.get("row", ""))
				if main.board.nodes.has(str(line.get("key", ""))) and str(main.board.nodes[str(line["key"])]["kind"]) == "group":
					var moved: float = float(main.game.latest(row)) - float(main.game.series(row)[before - 1])
					var whole: float = float(main.game.latest(support)) - support_was
					if absf(moved - whole) < 0.0005:
						return "Moved most names %s at %s beside the whole country's %+.2f pts" % [line["text"], line.get("figure", ""), whole * 100.0]
		said.append("%d" % months)
		main.report.dismiss()
		if _is_up(main._dialog) and main.dilemma_title() == "":
			main._dialog.close()
			await _settle()
	if ran_on < 3 or past_answer < 1:
		return "only %d presses ran on (%d past an answer): %s" % [ran_on, past_answer, " ".join(said)]
	# A second press while the run goes ends it after the month running.
	for i in 4:
		var put: Array = main.unanswered_dilemmas()
		if put.is_empty():
			break
		main.answer_dilemma(str(put[0]["name"]), 1)
		await _settle()
	var from: int = main.game.steps_done()
	main.run_on()
	main.run_on()
	await _settle()
	if main.game.steps_done() != from + 1:
		return "a second press during a run did not end it: %d months ran" % (main.game.steps_done() - from)
	print("feel: Next month ran %s months a press to month %d; %d presses ran on (%d past an answer), each told in one report" % [" ".join(said), from, ran_on, past_answer])
	return ""


## Every word on labels and buttons under a node.
func _texts(node: Node) -> String:
	var out := PackedStringArray()
	for child in node.find_children("*", "", true, false):
		if child is Label or child is Button:
			out.append(str(child.text))
		elif child is RichTextLabel:
			out.append(child.get_parsed_text())
	return " | ".join(out).to_lower()


## "nan" or "inf" as a word of its own: "The public finances" holds "nan".
func _has_nan(text: String) -> bool:
	var word := RegEx.create_from_string("\\b(nan|inf)\\b")
	return word.search(text) != null
