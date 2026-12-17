extends SceneTree
## Stage S24: what a screen reader is given, and what the keyboard is shown of a tooltip, on the
## real bridge (models/uk/scenarios/2025.toml), with real key events. It walks the start screen,
## the top bar and the strip, the month's report, each kind of popup (a policy with its fold
## open, a statistic, a group of voters, a situation) and each sheet (The Budget, Parliament and
## each of its tabs, Add policy, the key, Keyboard help, a question; election night's verdict
## made from the House as it stands), Tab by Tab. It fails on: a control that can take the
## keyboard with no speakable name (words of its own or an accessibility_name: a list, a field,
## a slider and a control of no words of its own need the name); a fold not named open or shut; a control with a tooltip whose
## words are not also its description; a control with a tooltip that a Tab gives the keyboard
## and that does not show the tooltip beside it (not over it; stage S25: nor over the next stop
## of the Tab order, and not at all where it only says the control's own words); a name with an
## invisible character in it (the word joiner of a minus); a card or sheet opened with no
## name; a strip line, a report heading, a question's title or election night's verdict that is
## not read out (accessibility_live); a headline chip whose name does not carry the figure it
## shows, and its change on last month, after a month has run; the House without its summary.
## Stage S25 (lot W): and a Budget line whose name does not start with its words, carry its
## figure for this month and, once there is a month before, "up" or "down" with its change (or
## "no change") "on" that month in full, or carries an invisible character.
## The board, the charts, the map and bars are another check's (their scripts are left out).

const Focus := preload("res://scripts/focus.gd")

## Drawn by other hands (the board, charts, the map, bars): their names are not walked here.
const OTHERS := ["res://scripts/web.gd", "res://scripts/chart.gd", "res://scripts/country_map.gd", "res://scripts/bar.gd"]

var main: Control
var _stops := 0
var _tips := 0
var _named := 0
var _walked := PackedStringArray()


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	root.size = Vector2i(1366, 768)
	await _frames(6)
	# The start screen, as a player gets back to it (Menu, New game).
	main.new_game()
	await _frames(6)
	var screen: Control = main.start_screen
	if screen == null:
		return _fail("New game did not show the start screen")
	var problem: String = await _walk_open("the start screen", screen.get("_card"), false)
	if problem != "":
		return _fail(problem)
	(screen.get("_new") as Button).pressed.emit()
	await _settle()
	if not main.started:
		return _fail("New game did not start")
	main.advance(1)  # a second month, so every chip has a change on last month to say
	await _settle()
	# The month's report: its heading is read out when it comes, and its lines are named.
	var report: Control = main.report
	if not report.visible:
		main.toggle_report()
		await _frames(4)
	var head: Label = report.get("_head")
	if head.accessibility_live != AccessibilityServer.LIVE_POLITE:
		return _fail("the report's heading '%s' is not read out (accessibility_live %d)" % [head.text, head.accessibility_live])
	if str(report.accessibility_name) == "" or not str(report.accessibility_name).contains(head.text):
		return _fail("the report has no name carrying its heading: '%s'" % report.accessibility_name)
	problem = _names(report, "the month's report")
	if problem != "":
		return _fail(problem)
	main.report.dismiss()
	await _frames(30)  # the chips have counted up to their figures
	# The strip's line: read out as it comes.
	var line: Label = main.strip.get("_line")
	if line.accessibility_live != AccessibilityServer.LIVE_POLITE:
		return _fail("the strip's line is not read out (accessibility_live %d)" % line.accessibility_live)
	# The chips: each name carries the figure it shows and, where it moved, its change.
	var chips := 0
	for key in main._chip:
		var chip: Button = main._chip[key]["button"]
		var shown: String = (chip.get_meta("value") as Label).text
		# Stage S25: a chip's change is a word or a drawn arrow (Palette.verdict_arrow), not a glyph.
		var said: Label = chip.get_meta("change")
		var moved: String = said.text if said.text != "" else ("an arrow" if int(said.get_meta("arrow", 0)) != 0 else "")
		if not chip.accessibility_name.contains(shown):
			return _fail("the chip %s shows %s; its name is '%s'" % [key, shown, chip.accessibility_name])
		if moved != "" and not chip.accessibility_name.contains(" on last month"):
			return _fail("the chip %s shows a change (%s); its name is '%s'" % [key, moved, chip.accessibility_name])
		chips += 1
	var capital: Button = main.get("_capital")
	if capital.visible and not capital.accessibility_name.contains((capital.get_meta("value") as Label).text):
		return _fail("the capital shows %s; its name is '%s'" % [(capital.get_meta("value") as Label).text, capital.accessibility_name])
	# The top bar and the strip, by Tab from nothing.
	problem = await _walk_bar()
	if problem != "":
		return _fail(problem)
	# The popups.
	var situation := ""
	for entry in main.situations:
		situation = str(entry["name"])
		if main.game.latest(str(entry["row"])) == true:
			break
	var popups := [
		["a policy", func() -> void: main.open_node("policy:income_tax")],
		["a statistic", func() -> void: main.open_node("indicator:unemployment_rate")],
		["a group of voters", func() -> void: main.open_node("group:pensioner")],
		["a situation", func() -> void: main.open_situation(situation)],
	]
	for item in popups:
		item[1].call()
		await _opened()
		if not main.popup.is_open():
			return _fail("%s did not open" % item[0])
		if item[0] == "a policy":
			var more: Button = main.popup.card.find_child("more", true, false)
			if more == null:
				return _fail("Income tax's popup has no fold")
			more.pressed.emit()
			await _opened()
			if not more.accessibility_name.ends_with(", expanded"):
				return _fail("the fold opened is named '%s'" % more.accessibility_name)
		problem = await _walk_open(item[0], main.popup.card, true)
		if problem != "":
			return _fail(problem)
		main.close_popup()
		await _frames(6)
	# The sheets.
	var sheets := [
		["The Budget", func() -> void: main.open_overlay("budget"), func() -> Control: return main._budget_sheet],
		["Parliament", func() -> void: main.open_overlay("parliament"), func() -> Control: return main._parliament_sheet],
		["Add policy", func() -> void: main.open_add_policy(), func() -> Control: return main._add_sheet],
		["the key", func() -> void: main.show_key(), func() -> Control: return main._key_sheet],
		["Keyboard help", func() -> void: main.menu_action("help"), func() -> Control: return main._dialog],
	]
	for item in sheets:
		item[1].call()
		await _opened()
		var sheet: Control = item[2].call()
		if sheet == null or not sheet.visible:
			return _fail("%s did not open" % item[0])
		problem = await _walk_open(item[0], sheet.card, true)
		if problem != "":
			return _fail(problem)
		if item[0] == "The Budget":
			problem = _budget_names()
			if problem != "":
				return _fail(problem)
		if item[0] == "Parliament":
			problem = await _parliament(sheet)
			if problem != "":
				return _fail(problem)
		sheet.close()
		await _frames(6)
	# Election night's verdict, made from the House as it stands, and the House itself.
	var night: Control = main.politics.election_night(func(name: String) -> Dictionary: return main.game.cells(name), true)
	var verdict := night.find_child("verdict", true, false) as Label
	if verdict == null or verdict.accessibility_live != AccessibilityServer.LIVE_POLITE:
		return _fail("election night's verdict is not read out")
	var house := night.find_child("house", true, false) as Control
	if house == null or not house.accessibility_name.begins_with("Government "):
		return _fail("election night's House has no summary: '%s'" % (house.accessibility_name if house != null else ""))
	night.free()
	# A question put to the player.
	var asked := false
	for month in 14:
		if not main.unanswered_dilemmas().is_empty():
			asked = true
			break
		main.advance(1)
		await _settle()
		main.report.dismiss()
	if asked:
		if main.dilemma_dialog == null or not is_instance_valid(main.dilemma_dialog) or not main.dilemma_dialog.visible:
			main.ask_dilemma()
			await _opened()
		var sheet: Control = main.dilemma_dialog
		var title: Label = sheet.get("_title")
		if title.accessibility_live != AccessibilityServer.LIVE_POLITE:
			return _fail("the question '%s' is not read out as it is put" % title.text)
		problem = await _walk_open("a question", sheet.card, true)
		if problem != "":
			return _fail(problem)
		# Stage S26: the bar and the strip again while the question waits (Decide, the "Decide:"
		# pennant): no tip over its control or the next stop there either (the Menu's covered the
		# pennant, the pennant's the Budget balance, Decide's the pennant).
		sheet.close()
		await _frames(4)
		var walked := _walked.size()
		problem = await _walk_bar()
		if problem != "":
			return _fail("while a question waits: " + problem)
		if _walked.size() > walked:
			_walked[_walked.size() - 1] += " with a question waiting"
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
		await _settle()
	while main.effects_running:
		await process_frame
	print("reader: %s: %d controls that take the keyboard, each named; %d tooltips shown beside their control when a Tab gives it the keyboard; %d controls with a tooltip, each its description; %d chips named with their figures and changes; the strip's line, the report's heading%s and election night's verdict read out; the House summed up" % [
		", ".join(_walked), _stops, _tips, _named, chips, ", the question" if asked else " (no question came in 14 months)"])
	quit(0)


## The top bar and the strip, by Tab from nothing, round to where it began.
func _walk_bar() -> String:
	root.gui_release_focus()
	await _frames(2)
	var seen: Array = []
	for i in 80:
		await _key(KEY_TAB)
		var now := root.gui_get_focus_owner()
		if now == null:
			return "Tab %d from nothing reaches nothing" % (i + 1)
		if now in seen:
			break
		seen.append(now)
		if not (main.get("_bar").is_ancestor_of(now) or main.strip.is_ancestor_of(now)):
			continue  # the board and what else the game has: walked elsewhere
		var problem: String = await _stop("the top bar", now)
		if problem != "":
			return problem
	_walked.append("the top bar and the strip (%d)" % seen.size())
	var problem := _names(main.get("_bar"), "the top bar")
	if problem == "":
		problem = _names(main.strip, "the strip")
	return problem


## Parliament's tabs: each named with its state; each tab's section walked.
## Stage S25: every Budget line named as the eye reads its row: "Income tax, £310.94bn, up £0.87bn
## on January 2025". The change is read from the row's own cell, here, not by the panel's rule.
func _budget_names() -> String:
	var months := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var done: int = main.game.steps_done()
	var before := str(main.fmt.month_name(done - 2)) if done >= 2 else ""
	if before != "" and not months.any(func(m: String) -> bool: return before.begins_with(m + " ")):
		return "the month before is '%s', not a month in full" % before
	var named := 0
	for line in main.budget.get("_lines"):
		var button: Control = line["button"]
		if not button.is_visible_in_tree():
			continue
		var cells: Array = line["cells"]
		var name := str(button.accessibility_name)
		var words := str(button.get("text"))
		for ch in name:
			if ch.unicode_at(0) in [0x2060, 0x200B, 0x200C, 0x200D, 0xFEFF, 0x00AD]:
				return "the Budget line '%s' is named with an invisible character (U+%04X)" % [words, ch.unicode_at(0)]
		if words == "" or not name.begins_with(words + ","):
			return "the Budget line '%s' is named '%s': not its words first" % [words, name]
		var figure := str(cells[0].text).replace("\u2060", "")
		if figure != "–" and not name.contains(", " + figure):
			return "the Budget line '%s' is named '%s', without its figure %s" % [words, name, figure]
		if before == "":
			continue
		var moved := str(cells[2].text).replace("\u2060", "").strip_edges()
		if moved == "–":
			continue
		var said := ""
		if moved.begins_with("+"):
			said = "up " + moved.trim_prefix("+")
		elif moved.begins_with("−"):
			said = "down " + moved.trim_prefix("−")
		else:
			said = "no change"  # a muted nought in the column's form
		if not name.ends_with(", %s on %s" % [said, before]):
			return "the Budget line '%s' is named '%s', not ending '%s on %s'" % [words, name, said, before]
		named += 1
	if before != "" and named == 0:
		return "no Budget line was named with its change on %s" % before
	_walked.append("the Budget's lines named with their figures (%d)" % named)
	return ""


func _parliament(sheet: Control) -> String:
	var tabs: Control = main.politics.get("_tabs")
	for tab in tabs.get_children():
		if not (tab as Control).visible:
			continue
		(tab as Button).pressed.emit()
		await _opened()
		if not (tab as Button).accessibility_name.ends_with(", chosen"):
			return "Parliament's tab %s, chosen, is named '%s'" % [tab.name, tab.accessibility_name]
		for other in tabs.get_children():
			if other != tab and (other as Button).accessibility_name.ends_with(", chosen"):
				return "Parliament's tab %s is named chosen beside %s" % [other.name, tab.name]
		var problem: String = await _walk_open("Parliament: " + str(tab.name), sheet.card, true)
		if problem != "":
			return problem
	var house: Control = main.politics.get("_bar")
	if not house.accessibility_name.begins_with("Government "):
		return "Parliament's House has no summary: '%s'" % house.accessibility_name
	return ""


## A card open: named; each control Tab reaches, in order, checked; every tooltip under it a
## description too.
func _walk_open(what: String, card: Control, named: bool) -> String:
	if named and str(card.accessibility_name) == "":
		return "%s opened with no name" % what
	if card.focus_mode == Control.FOCUS_ALL:
		card.grab_focus()
	else:
		root.gui_release_focus()  # Tab from nothing goes to the card's first control
	await _frames(2)
	var list: Array = Focus.order(card)
	for k in list.size():
		await _key(KEY_TAB)
		var now := root.gui_get_focus_owner()
		if now != list[k]:
			return "%s: Tab %d is on %s, not %s" % [what, k + 1, _who(now), _who(list[k])]
		var problem: String = await _stop(what, now)
		if problem != "":
			return problem
	_walked.append("%s (%d)" % [what, list.size()])
	return _names(card, what)


## One control holding the keyboard by a Tab: its name, and its tooltip shown beside it.
func _stop(what: String, control: Control) -> String:
	if _other_hands(control):
		return ""
	_stops += 1
	if not _speakable(control):
		return "%s: %s takes the keyboard and has no name a screen reader can say" % [what, _who(control)]
	if control is Button and (control as Button).theme_type_variation == "Fold":
		var open := (control.get_parent().get_child(1) as Control).visible
		if not control.accessibility_name.ends_with(", expanded" if open else ", collapsed"):
			return "%s: the fold %s is %s and named '%s'" % [what, _who(control), "open" if open else "shut", control.accessibility_name]
	for said in [str(control.accessibility_name), str(control.accessibility_description)]:
		if said != Focus.plain(said):
			return "%s: %s is named with an invisible character: '%s'" % [what, _who(control), said.c_escape()]
	var words := control.tooltip_text.strip_edges()
	if words == "":
		return ""
	# Stage S25: a tooltip that only says the control's own words again is not shown.
	if Focus.repeats(control):
		if Focus.showing_for() == control:
			return "%s: %s shows a tooltip that says its own words again ('%s')" % [what, _who(control), words.left(40)]
		return ""
	if Focus.showing_for() != control or Focus.tip_words() != control.tooltip_text:
		return "%s: %s has the keyboard and its tooltip does not show ('%s'; showing for %s: '%s')" % [what, _who(control), words.left(40), _who(Focus.showing_for()), Focus.tip_words().left(40)]
	var tip: PopupPanel = Focus._tip
	var at := control.get_global_transform_with_canvas()
	var rect := Rect2(at.origin, control.size * at.get_scale())
	await _frames(2)  # stage S25: it follows its control (a row scrolled clear of the fade)
	rect = Rect2(control.get_global_transform_with_canvas().origin, control.size * control.get_global_transform_with_canvas().get_scale())
	if Rect2(Vector2(tip.position), Vector2(tip.size)).grow(-1.0).intersects(rect):
		return "%s: %s's tooltip lies over it (%s over %s)" % [what, _who(control), Rect2(Vector2(tip.position), Vector2(tip.size)), rect]
	# Stage S25: nor over the next stop of the Tab order, where the keyboard goes next.
	var next: Control = Focus.tip_next()
	if next != null and next.is_visible_in_tree():
		var there := Rect2(next.get_global_transform_with_canvas().origin, next.size * next.get_global_transform_with_canvas().get_scale())
		if Rect2(Vector2(tip.position), Vector2(tip.size)).grow(-1.0).intersects(there):
			return "%s: %s's tooltip lies over the next stop, %s (%s over %s)" % [what, _who(control), _who(next), Rect2(Vector2(tip.position), Vector2(tip.size)), there]
	_tips += 1
	return ""


## Every control under `root` with a tooltip has the same words as its description.
func _names(root_node: Node, what: String) -> String:
	for node in root_node.find_children("*", "Control", true, false):
		var c := node as Control
		if _other_hands(c) or c.tooltip_text == "":
			continue
		if c.accessibility_description != Focus.plain(c.tooltip_text):  # stage S25: without invisible characters
			return "%s: %s has the tooltip '%s' and the description '%s'" % [what, _who(c), c.tooltip_text.left(50), c.accessibility_description.left(50)]
		_named += 1
	return ""


## Words a screen reader can say: an accessibility_name, or a button's or a label's own words
## (a list's words are its choice, a field's its value, so they need a name).
func _speakable(c: Control) -> bool:
	if c.accessibility_name.strip_edges() != "":
		return true
	if c is OptionButton or c is LineEdit or c is Range:
		return false
	var words: Variant = c.get("text")
	if words == null:
		return false
	return RegEx.create_from_string("[A-Za-z]").search(str(words)) != null


func _other_hands(c: Control) -> bool:
	if c == null:
		return true
	var up: Node = c
	while up != null:
		var script: Variant = up.get_script()
		if script is Script and (script as Script).resource_path in OTHERS:
			return true
		up = up.get_parent()
	return false


func _who(control: Control) -> String:
	if control == null:
		return "nothing"
	var words := str(control.get("text")) if control.get("text") != null else ""
	var parent := control.get_parent()
	return "%s %s \"%s\" (in %s %s)" % [control.get_class(), control.name, words.left(24), parent.get_class() if parent != null else "", parent.name if parent != null else ""]


## A key pressed and let go, as from the keyboard.
func _key(code: Key, shift := false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		event.shift_pressed = shift
		root.push_input(event)
	await process_frame


## 400 ms of the scene tree's own time, the clock a card's fade runs on, then two frames. By
## the wall clock one slow frame could end the wait before the fade had moved (stage S32).
func _opened() -> void:
	await _settle()
	await create_timer(0.4).timeout
	await _frames(2)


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
