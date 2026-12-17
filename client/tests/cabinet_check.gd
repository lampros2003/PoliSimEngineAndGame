extends SceneTree
## Stage S35: the cabinet through the interface (models/uk/scenarios/2025.toml, whose
## [play.cabinet] adds the mod models/uk/cabinet). The top bar has a Cabinet button, and C opens
## the sheet: a row for each of the seven posts with its minister, their ability, loyalty, side
## and what bills in the post's areas cost with them. A policy card names the minister's part of a
## bill's cost. A post's button shows the back benches with the same figures and the price;
## appointing one by the keyboard leaves the change waiting, with Undo, and the top bar's capital
## counts it. Esc goes back from the back benches to the posts. After the month the new minister is
## in post and the report says who was appointed and who went. A scandal names its minister, and letting them
## go empties the post. A minister below the restless line
## is flagged on the strip and in the report with the months left; left there, they resign: the
## report says so, the post stands empty and its bills cost more.

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	if main.failed or not main.started:
		return _fail("the game did not start")
	main.open_first_month()  # as a player's game opens: the first month in
	await _settle()
	if main._cabinet.is_empty():
		return _fail("the game has no cabinet")
	var button: Button = main.find_child("open_cabinet", true, false)
	if button == null or not button.visible or button.tooltip_text != "Cabinet (C)":
		return _fail("the top bar has no Cabinet button with its key")
	if main._country.text.contains("MOD"):
		return _fail("the cabinet is counted as a mod the player chose: %s" % main._country.text)
	# The sheet, by its key.
	await _key(KEY_C)
	if main.overlay_open() != "cabinet":
		return _fail("C did not open the Cabinet")
	var panel: VBoxContainer = main.cabinet_panel
	var rows: Array = panel.find_children("post_*", "", true, false)
	if rows.size() != 7:
		return _fail("the sheet shows %d posts, not 7" % rows.size())
	var chancellor: Control = panel.find_child("post_chancellor", true, false)
	if _text(chancellor, "name") != "Helen Marsh" or _text(chancellor, "cost") != Format.percent_change(-0.1, 0):
		return _fail("the Chancellor's row reads %s, %s" % [_text(chancellor, "name"), _text(chancellor, "cost")])
	if chancellor.find_child("gauge", true, false) == null or chancellor.find_child("side", true, false) == null:
		return _fail("the Chancellor's row has no loyalty gauge or side")
	var faults := await _fits("the Cabinet")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	# Tab goes through each post's button, and stays in the sheet.
	var seen := {}
	for i in 12:
		await _key(KEY_TAB)
		var owner := root.get_viewport().gui_get_focus_owner()
		if owner == null or not main._cabinet_sheet.card.is_ancestor_of(owner):
			return _fail("Tab left the Cabinet sheet")
		if str(owner.name) == "change":
			seen[owner] = true
	if seen.size() != 7:
		return _fail("Tab reached %d posts' buttons, not 7" % seen.size())
	var work: Control = panel.find_child("post_work_secretary", true, false)
	if _text(work, "name") != "Tom Hargreaves" or _text(work, "cost") != Format.percent_change(0.05, 0):
		return _fail("Work and Pensions reads %s, %s" % [_text(work, "name"), _text(work, "cost")])
	await _key(KEY_C)
	if main.overlay_open() != "":
		return _fail("C did not close the Cabinet")
	# A policy card in the Chancellor's areas names her part of the bill's cost.
	var lever := ""
	for l in main.board_levers():
		if str(main.game.capital_factor(l)) == "cabinet_factor_chancellor" and main.game.latest(l) is float:
			lever = l
			break
	if lever == "":
		return _fail("no policy on the board is the Chancellor's")
	var entry: Dictionary = main.entries[lever]
	var now := float(main.game.latest(lever))
	var scale := 100.0 if main.fmt.is_rate(entry) else 1.0
	main.type_lever(lever, now * scale * 1.1 + (1.0 if now == 0.0 else 0.0))
	await _settle()
	var card = main.policy_card()
	var part: Label = card.find_child("minister", true, false) if card != null else null
	if part == null or not part.visible or not part.text.begins_with("Helen Marsh ") or Palette.verdict_of(part) != "good":
		return _fail("the policy card's cost line does not name the Chancellor's part: %s" % (part.text if part != null else "none"))
	main.game.cancel_lever(lever)
	main.close_popup()
	await _settle()
	# A reshuffle by the keyboard: Work and Pensions, then the back benches.
	main.open_overlay("cabinet")
	await _settle()
	work = panel.find_child("post_work_secretary", true, false)
	var change: Button = work.find_child("change", true, false)
	change.grab_focus()
	await _key(KEY_ENTER)
	await _settle()
	if panel.choosing != "work_secretary":
		return _fail("the post's button did not show the back benches")
	var bench: Array = panel.find_children("bench_*", "", true, false)
	if bench.size() != 6:
		return _fail("the back benches show %d, not 6" % bench.size())
	var alan: Control = panel.find_child("bench_alan_petrie", true, false)
	var appoint: Button = alan.find_child("appoint", true, false)
	var price: Control = alan.find_child("price", true, false)
	if _text(alan, "cost") != Format.percent_change(-0.2, 0) or _text(price, "figure") != "6.0" or appoint.disabled:
		return _fail("Alan Petrie's row reads %s, %s" % [_text(alan, "cost"), _text(price, "figure")])
	faults = await _fits("the back benches")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	var going: Label = panel.find_child("going", true, false)
	if going == null or not going.text.begins_with("Tom Hargreaves goes to the back benches"):
		return _fail("the sitting minister's going is not said")
	# Esc goes back to the posts, with the keyboard on the post it came from.
	await _key(KEY_ESCAPE)
	if panel.choosing != "" or main.overlay_open() != "cabinet":
		return _fail("Esc on the back benches did not go back to the posts")
	await _settle()
	work = panel.find_child("post_work_secretary", true, false)
	if root.get_viewport().gui_get_focus_owner() != work.find_child("change", true, false):
		return _fail("back on the posts, the keyboard is not on the post it came from")
	await _key(KEY_ENTER)
	await _settle()
	alan = panel.find_child("bench_alan_petrie", true, false)
	appoint = alan.find_child("appoint", true, false)
	appoint.grab_focus()
	await _key(KEY_ENTER)
	await _settle()
	work = panel.find_child("post_work_secretary", true, false)
	var undo: Button = work.find_child("change", true, false)
	if panel.choosing != "" or _text(work, "name") != "Alan Petrie" or undo.text != "Undo" or not _text(work, "post").contains("from "):
		return _fail("the change waiting reads %s, %s, %s" % [_text(work, "name"), undo.text, _text(work, "post")])
	if not main.capital_text().contains("for changes waiting"):
		return _fail("the top bar's capital does not count the change: %s" % main.capital_text())
	# The month: Alan Petrie is in post; the report says who came and who went.
	main.close_overlay()
	main.advance(1)
	await _settle()
	var news := _report_lines("Cabinet").map(func(l): return str(l["text"]))
	if not news.has("Alan Petrie: appointed Work and Pensions") or not news.has("Tom Hargreaves: to the back benches from Work and Pensions"):
		return _fail("the report's Cabinet lines read %s" % [news])
	if not main.report.visible:
		return _fail("a reshuffle did not open the report")
	main.report.dismiss()
	# A scandal in the government names its minister; letting them go empties the post.
	main.game.set_params({"scandal_sure_government_month": int(main.game.latest("months_elapsed")) + 1})
	main.advance(1)
	await _settle()
	var scandals: Array = main.unanswered_dilemmas().filter(func(d): return str(d["name"]).begins_with("scandal_"))
	if scandals.is_empty():
		return _fail("no scandal struck the government in the month it was sure to")
	main.report.dismiss()
	main.ask_dilemma()
	await _settle()
	var named: RichTextLabel = main.dilemma_dialog.find_child("minister", true, false)
	var at := int(main.game.latest("cabinet_scandal_post"))
	var hit: Dictionary = main._cabinet["posts"][at - 1]
	var accused: Dictionary = main._cabinet["ministers"][int(hit["holder"]) - 1]
	if named == null or named.get_parsed_text() != "%s, %s" % [accused["name"], hit["label"]]:
		return _fail("the scandal does not name its minister: %s" % (named.get_parsed_text() if named != null else "nothing"))
	main.answer_dilemma(str(scandals[0]["name"]), 1)
	await _settle()
	main.advance(1)
	await _settle()
	_answer_scandals()
	await _settle()
	news = _report_lines("Cabinet").map(func(l): return str(l["text"]))
	if not news.has("%s: let go as %s" % [accused["name"], hit["label"]]) or int(main._cabinet["posts"][at - 1]["holder"]) != 0:
		return _fail("letting the minister go did not empty the post: %s" % [news])
	main.report.dismiss()
	# A restless minister: the restless line raised just over the least loyal minister in post.
	var lowest := {}
	var second := 101.0
	for m in main._cabinet["ministers"]:
		if int(m["post"]) < 0:
			continue
		if lowest.is_empty() or float(m["loyalty"]) < float(lowest["loyalty"]):
			if not lowest.is_empty():
				second = minf(second, float(lowest["loyalty"]))
			lowest = m
		else:
			second = minf(second, float(m["loyalty"]))
	var line := float(lowest["loyalty"]) + minf(3.0, (second - float(lowest["loyalty"])) / 2.0)
	# And their own level of loyalty set at nought, so they drift further down, not back.
	main.game.set_params({"cabinet_line": line, "cabinet_%s_level" % str(lowest["key"]): 0.0})
	main.advance(1)
	await _settle()
	var post: Dictionary = main._cabinet["posts"][int(lowest["post"])]
	var flag := "%s may resign in 3 months" % str(post["label"])
	var key := "cabinet_" + str(lowest["key"])
	if not await _until(func() -> bool: return main.strip.flag_text(key).begins_with(flag), 200):
		return _fail("the strip does not say \"%s\": %s" % [flag, main.strip.flag_text(key)])
	news = _report_lines("Cabinet").map(func(l): return str(l["text"]))
	if not news.has("%s, %s: may resign in 3 months" % [str(lowest["name"]), str(post["label"])]):
		return _fail("the report does not warn of %s: %s" % [lowest["name"], news])
	main.report.dismiss()
	for i in 3:
		main.advance(1)
		await _settle()
		_answer_scandals()
		await _settle()
		main.report.dismiss()
	news = _report_lines("Cabinet").map(func(l): return str(l["text"]))
	if not news.has("%s: resigned as %s" % [str(lowest["name"]), str(post["label"])]):
		return _fail("the report does not say %s resigned: %s" % [lowest["name"], news])
	post = main._cabinet["posts"][int(lowest["post"])]
	if int(post["holder"]) != 0 or not news.has("%s: empty · bills %s" % [str(post["label"]), Format.percent_change(0.25, 0)]):
		return _fail("the post does not stand empty at a cost: %s" % [news])
	main.open_overlay("cabinet")
	await _settle()
	var empty: Control = panel.find_child("post_" + str(post["key"]), true, false)
	if _text(empty, "name") != "No minister" or (empty.find_child("change", true, false) as Button).text != "Appoint":
		return _fail("the empty post reads %s" % _text(empty, "name"))
	print("cabinet_check: seven posts by C, the Chancellor's part on a policy card, a reshuffle by the keyboard with Esc back, the report's appointment, a scandal naming its minister, a restless minister on the strip and in the report, a resignation and an empty post")
	quit(0)


## The sheet's card inside the window and under the top bar; nothing pokes out of its sides; no
## label or button narrower than its words, no text under 12 px, no muted note over 72
## characters; every word against its ground, every pictogram made at its size.
func _fits(tag: String) -> Array:
	await _until(func() -> bool: return Contrast.shown(main._cabinet_sheet.card).a >= 0.999, 300)
	for i in 4:
		await process_frame
	var card: Control = main._cabinet_sheet.card
	var out := []
	var rect := card.get_global_rect()
	if rect.position.x < 0.0 or rect.end.x > main.size.x + 0.5 or rect.end.y > main.size.y + 0.5 or rect.position.y < main.BAR_HEIGHT - 0.5:
		out.append("%s: the card %s is outside the window" % [tag, rect])
	for c in card.find_children("*", "Control", true, false):
		var control := c as Control
		if not control.is_visible_in_tree() or control.size.x <= 0.0 or _scrolled_away(control):
			continue
		var r := control.get_global_rect()
		if r.position.x < rect.position.x - 1.0 or r.end.x > rect.end.x + 1.0:
			out.append("%s: %s pokes out of the card" % [tag, control.name])
		if control is Label:
			var label := control as Label
			if label.text.strip_edges() == "":
				continue
			if label.get_theme_font_size("font_size") < 12:
				out.append("%s: \"%s\" is under 12 px" % [tag, label.text])
			if label.get_theme_color("font_color").is_equal_approx(Palette.MUTED) and label.text.length() > 72:
				out.append("%s: a note of %d characters" % [tag, label.text.length()])
			if label.size.x + 0.5 < label.get_minimum_size().x:
				out.append("%s: \"%s\" has %.0f px, its words need %.0f" % [tag, label.text, label.size.x, label.get_minimum_size().x])
		elif control is Button:
			var button := control as Button
			if button.text != "" and button.size.x + 0.5 < button.get_minimum_size().x:
				out.append("%s: the button \"%s\" is narrower than its words" % [tag, button.text])
	for line in Contrast.faults(card):
		out.append("%s: %s" % [tag, line])
	for line in Palette.unsharp(card):
		out.append("%s: %s" % [tag, line])
	return out


func _scrolled_away(control: Control) -> bool:
	var r := control.get_global_rect()
	var up := control.get_parent()
	while up != null and up is Control:
		if up is ScrollContainer and not (up as Control).get_global_rect().grow(1.0).intersects(r):
			return true
		up = up.get_parent()
	return false


func _answer_scandals() -> void:
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 2)


func _text(row: Node, name: String) -> String:
	if row == null:
		return ""
	var label: Label = row.find_child(name, true, false)
	return label.text if label != null else ""


func _report_lines(section: String) -> Array:
	for s in main._report_args[1] if main._report_args.size() > 1 else []:
		if str(s[0]) == section:
			return s[1]
	return []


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
	push_error("cabinet_check: " + message)
	print("cabinet_check FAILED: " + message)
	quit(1)
