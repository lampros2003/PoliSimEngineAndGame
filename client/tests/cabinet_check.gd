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
## Stage S35 (pass 2): the column of what bills cost is headed with the capital's coin. A bill
## waiting names on its policy card how it moves each minister's loyalty next month ("Marsh
## loyalty −15"), the figures the model will apply; the sheet shows where each loyalty will be
## ("→ 42", a ghost tick on the gauge) and last month's move beside each figure. A change waiting
## in a saved game is waiting after the load, with Undo, and counted in the top bar. The report
## says a resignation's and a reshuffle's price as a loss ("−10.0") and a month that lost capital
## as "Lost 5.6". All six on the back benches show at 1366x768.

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
	var head: Control = panel.find_child("bills", true, false)
	if head == null or head.find_children("*", "TextureRect", true, false).is_empty() or (head.get_child(0) as Label).text != "Bills":
		return _fail("what bills cost is not headed \"Bills\" with the coin")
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
	# Stage S37: the part is the saving beside the Chancellor's roundel, after the full price struck through.
	var face: Control = card.find_child("face", true, false) if card != null else null
	var full: Label = card.find_child("full_price", true, false) if card != null else null
	if part == null or not part.visible or not part.text.begins_with(Format.MINUS) or Palette.verdict_of(part) != "good" \
			or face == null or str(face.words) != "HM" or full == null or not full.visible:
		return _fail("the policy card's cost line does not name the Chancellor's part: %s" % (part.text if part != null else "none"))
	# The bill's move to each minister's loyalty next month, as the model will apply it.
	# The cells held may be from before the bill was typed: wait for the look ahead with the bill in it.
	if not await _until(func() -> bool: return not main._next_cells.is_empty() and not main._loyalty_moves().is_empty(), 600):
		return _fail("next month with the bill waiting never came in")
	await _settle()
	card = main.policy_card()
	var faults_card := _loyalty_line(card)
	if faults_card != "":
		return _fail(faults_card)
	main.open_overlay("cabinet")
	await _settle()
	var ahead := 0
	for row in panel.find_children("post_*", "", true, false):
		var next: Label = row.find_child("next", true, false)
		if next == null:
			continue
		ahead += 1
		var gauge = row.find_child("gauge", true, false)
		if not next.text.begins_with("→ ") or gauge.next < 0.0:
			return _fail("next month's loyalty reads %s, the gauge's mark %s" % [next.text, gauge.next])
	if ahead == 0:
		return _fail("with a bill waiting, no minister's loyalty next month is shown")
	main.close_overlay()
	await _settle()
	main.game.cancel_lever(lever)
	main.close_popup()
	await _settle()
	await _until(func() -> bool: return main._loyalty_next().is_empty(), 200)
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
	for row in bench:
		if _scrolled_away(row) or (row as Control).get_global_rect().end.y > main.size.y + 0.5:
			return _fail("%s is not in sight at 1366x768" % row.name)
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
	# Saved and loaded, the change is still waiting.
	var petrie := int(main._cabinet_picks.get("work_secretary", 0))
	main.save_path = ProjectSettings.globalize_path("user://cabinet_check.psave")
	main.save_game()
	await _settle()
	main.load_game()
	await _settle()
	if not await _until(func() -> bool: return main._cabinet_picks.get("work_secretary", 0) == petrie, 600):
		return _fail("after a load the change waiting is gone: %s" % [main._cabinet_picks])
	await _settle()
	main.open_overlay("cabinet")
	await _settle()
	work = panel.find_child("post_work_secretary", true, false)
	undo = work.find_child("change", true, false)
	if _text(work, "name") != "Alan Petrie" or undo.text != "Undo" or not main.capital_text().contains("for changes waiting"):
		return _fail("after a load the change reads %s, %s, the top bar %s" % [_text(work, "name"), undo.text, main.capital_text()])
	DirAccess.remove_absolute(main.save_path)
	# The month: Alan Petrie is in post; the report says who came and who went.
	main.close_overlay()
	main.advance(1)
	await _settle()
	var news := _report_lines("Cabinet").map(func(l): return str(l["text"]))
	if not news.has("Work and Pensions: Alan Petrie appointed") or not news.has("Work and Pensions: Tom Hargreaves replaced"):
		return _fail("the report's Cabinet lines read %s" % [news])
	if not main.report.visible:
		return _fail("a reshuffle did not open the report")
	var priced := _priced("Work and Pensions: Alan Petrie appointed")
	if priced != "":
		return _fail(priced)
	main.report.dismiss()
	# Last month's move beside each loyalty figure.
	main.open_overlay("cabinet")
	await _settle()
	var moved := 0
	for row in panel.find_children("post_*", "", true, false):
		var label: Label = row.find_child("moved", true, false)
		if label == null:
			continue
		moved += 1
		if not (label.text.begins_with("+") or label.text.begins_with(Format.MINUS)):
			return _fail("last month's move reads %s" % label.text)
	for m in main._cabinet["ministers"]:
		if int(m["post"]) < 0:
			continue
		var row: Control = panel.find_child("post_" + str(main._cabinet["posts"][int(m["post"])]["key"]), true, false)
		var label: Label = row.find_child("moved", true, false)
		var step := floori(float(m["loyalty"])) - floori(float(m["was"]))
		if (label == null) != (step == 0) or (label != null and label.text != Format.signed(step)):
			return _fail("%s's move reads %s, not %s" % [m["name"], label.text if label != null else "nothing", Format.signed(step)])
	if moved == 0:
		return _fail("no minister's loyalty moved in a month with a reshuffle")
	main.close_overlay()
	await _settle()
	# A month that lost capital says so.
	if main._earned_words(-5.6, 0.0) != "Lost 5.6" or main._ledger_row("Earned", -5.6) != ["Lost", "5.6", "neither"]:
		return _fail("a month that lost capital reads %s, %s" % [main._earned_words(-5.6, 0.0), main._ledger_row("Earned", -5.6)])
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
	if not news.has("%s: %s let go" % [hit["label"], accused["name"]]) or int(main._cabinet["posts"][at - 1]["holder"]) != 0:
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
	if not news.has("%s: %s resigned" % [str(post["label"]), str(lowest["name"])]):
		return _fail("the report does not say %s resigned: %s" % [lowest["name"], news])
	priced = _priced("%s: %s resigned" % [str(post["label"]), str(lowest["name"])])
	if priced != "":
		return _fail(priced)
	post = main._cabinet["posts"][int(lowest["post"])]
	if int(post["holder"]) != 0 or not news.has("%s: empty · bills %s" % [str(post["label"]), Format.percent_change(0.25, 0)]):
		return _fail("the post does not stand empty at a cost: %s" % [news])
	main.open_overlay("cabinet")
	await _settle()
	var empty: Control = panel.find_child("post_" + str(post["key"]), true, false)
	if _text(empty, "name") != "No " + str(post["label"]) or (empty.find_child("change", true, false) as Button).text != "Appoint":
		return _fail("the empty post reads %s" % _text(empty, "name"))
	# Stage S37: an empty post waits for the player on the strip, with the questions before every
	# situation, never folded under "N more" however crowded the strip; it opens its back benches.
	main.close_overlay()
	await _settle()
	var waits := "cabinet_empty_" + str(post["key"])
	if not main.strip.flag_text(waits).begins_with(str(post["label"]) + " empty"):
		return _fail("the strip does not show the empty post: %s" % [main.strip.flags.map(func(f): return f["text"])])
	var crowd: Array = main._flags()
	for i in 12:
		crowd.append({"key": "situation_crowd_%d" % i, "text": "A situation to crowd the strip %d" % i, "tone": "good" if i % 2 == 0 else "bad"})
	main.strip.set_flags(crowd)
	await _settle()
	if main.strip.hidden_flags.any(func(f): return f.get("urgent", false)) or main.strip.hidden_flags.is_empty():
		return _fail("a crowded strip folds %s" % [main.strip.hidden_flags.map(func(f): return f["text"])])
	var order: Array = main._flags()
	var last_urgent := -1
	var first_other := order.size()
	var last_bad := -1
	var first_good := order.size()
	for i in order.size():
		if order[i].get("urgent", false):
			last_urgent = i
		else:
			first_other = mini(first_other, i)
		if str(order[i]["key"]).begins_with("situation_"):
			if str(order[i]["tone"]) == "bad":
				last_bad = i
			else:
				first_good = mini(first_good, i)
	if last_urgent > first_other or last_bad > first_good:
		return _fail("the strip's order is %s" % [order.map(func(f): return f["key"])])
	main.strip.set_flags(order)
	await _settle()
	var pennant: Control = main.strip.find_child("flag_" + waits, true, false)
	if pennant == null or not pennant.visible:
		return _fail("the empty post's pennant is not in view")
	pennant.emit_signal("pressed")
	await _settle()
	if main.overlay_open() != "cabinet" or panel.choosing != str(post["key"]):
		return _fail("the empty post's pennant opens %s at %s" % [main.overlay_open(), panel.choosing])
	main.close_overlay()
	print("cabinet_check: seven posts by C, the Chancellor's part on a policy card, a reshuffle by the keyboard with Esc back, the report's appointment, a scandal naming its minister, a restless minister on the strip and in the report, a resignation and an empty post, which waits on the strip before every situation and opens its back benches; the bill's loyalty moves on its card and next month's loyalty on the sheet, last month's moves, the Bills coin, a change kept through a save, losses signed in the report, all six on the back benches")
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


## The policy card's line of loyalty moves: each minister the bill moves, by the figure the model
## will apply next month (its cabinet_policy, after the cap), with the worse mark for one taken
## below the restless line. "" when it holds.
func _loyalty_line(card: Control) -> String:
	var line: Control = card.find_child("loyalty", true, false)
	var moves: Array = main._loyalty_moves()
	if moves.is_empty():
		return "the bill moves no minister's loyalty next month"
	# Stage S36 pass 2: the party's move stands first and apart, the ministers under "Cabinet".
	if line == null or not line.is_visible_in_tree():
		return "the policy card does not show the loyalty moves %s" % [moves]
	var shown := line.find_children("minister_*", "Label", false, false).size() + line.find_children("party", "Label", true, false).size()
	if shown != moves.size():
		return "the policy card does not show the loyalty moves %s" % [moves]
	var ministers := moves.filter(func(m): return not m.get("party", false))
	if not ministers.is_empty() and (line.get_child(1 if ministers.size() < moves.size() else 0).name != "cabinet_head"):
		return "the ministers' moves have no Cabinet heading before them"
	var policy: PackedFloat64Array = main._next_cells["cabinet_policy"]
	for i in moves.size():
		var m: Dictionary = moves[i]
		if m.get("party", false):
			# Stage S36: the party's standing, first, as party_check checks it.
			var said: Label = line.find_child("party", true, false)
			if line.get_child(0).name != "party_group" or said.text != "Party " + Format.signed(roundf(float(main._next_rows["party_policy"]))):
				return "the policy card's party move reads \"%s\"" % said.text
			continue
		var label: Label = line.find_child("minister_%d" % i, false, false)
		var number := -1
		for x in main._cabinet["ministers"]:
			if str(x["name"]) == str(m["full"]):
				number = int(x["number"])
		var want := "%s %s" % [str(m["name"]), Format.signed(roundf(policy[number - 1]))]  # stage S37: one form for all
		if label.text != want:
			return "the policy card reads \"%s\", not \"%s\"" % [label.text, want]
		if Palette.verdict_of(label) != ("bad" if m["worse"] else "neither"):
			return "%s's move has the mark %s" % [m["name"], Palette.verdict_of(label)]
	return ""


## The report's line `text` with its price as a signed loss, with the worse mark.
func _priced(text: String) -> String:
	for b in main.report.find_children("*", "Button", true, false):
		if (b as Button).text != text.get_slice(": ", 0) or _text(b, "figure") != text.get_slice(": ", 1):
			continue
		var aside: Label = b.find_child("aside", true, false)
		if aside == null:
			continue
		if not aside.text.begins_with(Format.MINUS) or Palette.verdict_of(aside) != "bad":
			return "the report's \"%s\" costs %s, not a loss with the worse mark" % [text, aside.text]
		return ""
	return "the report has no priced line \"%s\"" % text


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
