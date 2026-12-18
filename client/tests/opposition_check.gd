extends SceneTree
## Stage S39: the opposition through the interface (models/uk/scenarios/2025.toml, whose
## [play.opposition] adds the mod models/uk/opposition). With the events' deck at rest and the first
## campaign set to unemployment (the mod's own `opposition_force_subject`): by month 4 the
## strip has the pennant "Opposition campaign: Unemployment"; it opens the campaign's card, which
## shows the leader, unemployment at the election and now, and the approval the campaign has
## moved so far, each as the model has it, and fits 1366x768 with every word against its ground.
## The Parliament sheet shows the Leader of the Opposition with the party's share in the polls and
## the campaign (a link to its card), and its causes of approval have the row "Opposition campaign"
## at the model's figure. Then each of the opposition's three questions is put by the events' own
## `events_force` from a game saved in its eighth month, and each answer given from the same save:
## the sheet names the leader, shows the figures the model states (the party, the chance it
## backfires) and no answer is as good as another down every column and better in one; the month's
## report shows under the answer the figures the sheet promised, and the report of the month the
## sheet's figures reach shows the answer's own part of each as the sheet said it. With --shots=DIR,
## each state is photographed at 1366x768.

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")
const Opposition := preload("res://scripts/opposition.gd")

var main: Control
var shots := ""
## The month the save is made in: a campaign runs, in its fifth month.
const SAVE_AT := 8
const QUESTIONS := ["opposition_challenge", "opposition_offer_pensions", "opposition_offer_rents"]


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.content_scale_factor = 1.0
	if shots != "" and DisplayServer.get_name() != "headless":
		root.size = Vector2i(1366, 768)
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	if main.failed or not main.started:
		return _fail("the game did not start")
	main.open_first_month()
	await _settle()
	if main.game.latest("opposition_party") == null:
		return _fail("the game has no opposition")
	_params({"events_pace_first": 0.0, "events_pace_step": 0.0, "opposition_force_subject": 7})
	# --------------------------------------------------------------- the pennant, by month 4
	while int(main.game.steps_done()) < 3:
		await _month()
	var flag := _flag("situation_opposition_unemployment")
	if flag.is_empty():
		return _fail("in month %d the strip has no campaign's pennant: %s" % [int(main.game.steps_done()) + 1, main.strip.flags.map(func(f): return str(f["text"]))])
	if str(flag["text"]) != "Opposition campaign: Unemployment" or str(flag["tone"]) != "bad":
		return _fail("the pennant reads %s (%s)" % [flag["text"], flag["tone"]])
	if main._opposition.is_empty() or (main._opposition["campaign"] as Dictionary).is_empty():
		return _fail("the game reads no campaign")
	await _shot("pennant")
	# A few months on, so the campaign has moved approval.
	while int(main.game.steps_done()) < SAVE_AT - 1:
		await _month()
	_answer_all("")
	await _settle()
	# --------------------------------------------------------------- the card
	main._open_flag(_flag("situation_opposition_unemployment"))
	await _settle()
	var card = main.indicator_card()
	if card == null:
		return _fail("the pennant opens no card")
	var section: Control = main.popup.find_child("opposition", true, false)
	if section == null:
		return _fail("the campaign's card has no figures")
	var leader: String = main._opposition["leader"]
	var party := int(main.game.latest("opposition_party"))
	var names: Array = []
	for d in main.catalogue.get("dims", []):
		if str(d["name"]) == "opposition_leader":
			names = d["labels"]
	if leader == "" or party >= names.size() or leader != str(names[party]):
		return _fail("the leader is \"%s\", the model's is %s" % [leader, names])
	if (section.find_child("name", true, false) as Label).text != leader:
		return _fail("the card does not name the leader")
	var entry: Dictionary = main.entries["opposition_value_unemployment"]
	var want := {"at_election": main.fmt.value(entry, main.game.latest("opposition_base_unemployment")),
		"now": main.fmt.value(entry, main.game.latest("opposition_value_unemployment")),
		"moved": Opposition.Block.points(float(main.game.latest("opposition_shown_moved")))}
	for key in want:
		var tile: Control = section.find_child(key, true, false)
		var said: String = (tile.find_child("figure", true, false) as Label).text if tile != null else ""
		if said != str(want[key]):
			return _fail("the card's %s reads \"%s\", the model's figure is \"%s\"" % [key, said, want[key]])
	if not str(want["now"]).ends_with("%") or float(main.game.latest("opposition_shown_moved")) >= 0.0:
		return _fail("unemployment reads %s and the campaign has moved %s points" % [want["now"], main.game.latest("opposition_shown_moved")])
	if not card.since.contains("until "):
		return _fail("the card does not say when the campaign ends: %s" % card.since)
	var faults := await _fits(main.popup.card, "the campaign's card")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("card")
	main.close_popup()
	await _settle()
	# --------------------------------------------------------------- Parliament
	main.open_overlay("parliament")
	await _settle()
	var block: Control = main.politics.opposition_block
	if block == null or not block.is_visible_in_tree():
		return _fail("the Parliament sheet has no Leader of the Opposition")
	if (block.find_child("name", true, false) as Label).text != leader:
		return _fail("Parliament names another leader")
	var share: PackedFloat64Array = main.game.cells("vote_intention")["values"]
	var poll: Label = block.find_child("poll", true, false).find_child("figure", true, false)
	if poll.text != Format.percent(share[party]):
		return _fail("the opposition's poll reads %s, the model's is %s" % [poll.text, Format.percent(share[party])])
	var link: Button = block.find_child("campaign_link", true, false)
	if link == null or link.text != "Unemployment":
		return _fail("Parliament does not name the campaign")
	var cause := ""
	for row in main.politics.causes_shown:
		if str(row[0]) == "Opposition campaign":
			cause = str(row[1])
	var part := float(main.game.latest("opposition_approval")) * 100.0
	if cause != Format.signed(part, 1) + " pts":
		return _fail("the causes of approval read \"%s\" for the campaign, the model's figure is %.2f pts: %s" % [cause, part, main.politics.causes_shown])
	faults = await _fits(main._parliament_sheet.card, "the Parliament sheet")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("parliament")
	link.pressed.emit()
	await _settle()
	if main.indicator_card() == null or main.popup.find_child("opposition", true, false) == null:
		return _fail("the campaign's link on Parliament opens no card")
	main.close_popup()
	main.close_overlay()
	await _settle()
	# --------------------------------------------------------------- the questions
	await _month()
	_answer_all("")
	await _settle()
	main.save_path = ProjectSettings.globalize_path("user://opposition_check.psave")
	main.save_game()
	var all: Array = main.dilemmas.filter(func(d): return str(d["name"]).begins_with("events_") or str(d["name"]).begins_with("opposition_"))
	var answers_given := 0
	var dominated := PackedStringArray()
	for q in QUESTIONS:
		var at := -1
		for i in all.size():
			if str(all[i]["name"]) == q:
				at = i
		if at < 0:
			return _fail("the game has no question %s" % q)
		var d: Dictionary = all[at]
		var options: Array = d["options"]
		for answer in range(1, options.size() + 1):
			if not await _load(SAVE_AT):
				return _fail("%s: the save did not load" % q)
			_params({"events_force": at + 1})
			await _month()
			_params({"events_force": 0})
			if not main.unanswered_dilemmas().any(func(x): return str(x["name"]) == q):
				return _fail("%s was not put when forced" % q)
			_answer_all(q)
			await _settle()
			main.ask_dilemma()
			await _settle()
			if main.dilemma_title() != str(d["label"]):
				return _fail("%s: the sheet put is %s" % [q, main.dilemma_title()])
			if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
				return _fail("%s: the answers' figures did not come" % q)
			await _settle()
			var named: RichTextLabel = main.dilemma_dialog.find_child("minister", true, false)
			if named == null or not named.text.contains(leader) or (q == "opposition_challenge") != named.text.contains("Unemployment"):
				return _fail("%s: the sheet names %s" % [q, named.text if named != null else "no one"])
			var shown: Dictionary = main.answer_figures.shown
			var stated: Array = main._event_answers(q, options.size())
			for column in stated:
				var texts := PackedStringArray(column["texts"])
				if not column.get("chance", false):
					for k in texts.size():
						if Format.is_nought(texts[k]):
							texts[k] = ""
				if PackedStringArray(shown.get(str(column["label"]), [])) != texts:
					return _fail("%s: the column %s reads %s, the model states %s" % [q, column["label"], shown.get(str(column["label"])), texts])
			if q == "opposition_challenge" and not shown.has("Risk"):
				return _fail("the challenge's sheet has no chance it backfires: %s" % [shown.keys()])
			if answer == 1:
				dominated.append_array(_dominated(q, options, main.answer_figures.judged, shown))
				faults = await _fits(main.dilemma_dialog.card, q)
				if not faults.is_empty():
					return _fail("\n".join(faults))
				await _shot("q-" + q.trim_prefix("opposition_"))
			var promised := {}
			for label in shown:
				promised[label] = str(shown[label][answer - 1])
			var button: Button = main.answer_buttons[answer - 1]
			if button.disabled:
				continue
			main.answer_dilemma(q, answer)
			await _settle()
			await _month()
			answers_given += 1
			var lines := _report_lines("Your answers")
			var key := "answer:%s:%d" % [q, answer]
			var under := {}
			var found := false
			for line in lines:
				if str(line["key"]) == key:
					if str(line["text"]).begins_with(str(d["label"])):
						found = true
					else:
						under[str(line["name"])] = str(line["figure"])
			if not found:
				return _fail("%s: the report does not name answer %d" % [q, answer])
			for label in ["Party", "Political capital"]:
				if promised.has(label):
					var said := str(promised[label]).get_slice("\n", 0)
					if Format.is_nought(said) != (str(under.get(label, "")) == "") or (under.has(label) and str(under[label]) != said):
						return _fail("%s, answer %d: the sheet promised %s %s, the report shows %s" % [q, answer, label, said, under])
			if promised.has("Risk") and str(promised["Risk"]) != "0%":
				if not under.values().has(str(promised["Risk"]) + " chance"):
					return _fail("%s, answer %d: the odds offered were %s, the report shows %s" % [q, answer, promised["Risk"], under])
			var own_part: Dictionary = main._answer_part.duplicate(true)
			if own_part.is_empty():
				return _fail("%s, answer %d: the answer's part was not kept" % [q, answer])
			while int(main.game.steps_done()) < int(own_part["at"]):
				await _month()
			var own := {}
			for line in _report_lines("Your answers"):
				if str(line["key"]) == key:
					own[str(line["name"])] = str(line["figure"])
			for row in own_part["rows"]:
				var label := str(own_part["rows"][row]["label"])
				var said := str(promised.get(label, "")).get_slice("\n", 0)
				if str(own.get(label, "")) != said:
					return _fail("%s, answer %d: the sheet promised %s %s by its month, the report shows %s (%s)" % [q, answer, label, said, own.get(label, ""), own])
	DirAccess.remove_absolute(main.save_path)
	if not dominated.is_empty():
		return _fail("an answer no better than another anywhere: " + "; ".join(dominated))
	if answers_given < 9:
		return _fail("only %d answers were given" % answers_given)
	print("opposition_check: the campaign's pennant by month 4, its card with the leader and the model's figures, the leader and the campaign on Parliament, the causes row at the model's figure, and %d answers to the opposition's 3 questions, each sheet naming the leader, no answer beaten everywhere, and each report as its sheet said" % answers_given)
	quit(0)


func _flag(key: String) -> Dictionary:
	for f in main.strip.flags + main.strip.hidden_flags:
		if str(f["key"]) == key:
			return f
	return {}


## One month run, every question waiting answered with its first answer, the report put away.
func _month() -> void:
	_answer_all("")
	await _until(func() -> bool: return not main.game.is_busy(), 30.0)
	main.advance(1)
	await _settle()
	main.report.dismiss()


## The answers another beats: as good down every column and better in one (as events_check has it).
func _dominated(name: String, options: Array, judged: Dictionary, shown: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for a in options.size():
		for b in options.size():
			if a == b:
				continue
			var better_once := false
			var worse_once := false
			for label in judged:
				var texts: PackedStringArray = shown[label]
				if texts[a] == texts[b]:
					continue
				var way := str(judged[label]["better"])
				var d: Array = judged[label]["d"]
				if way != "high" and way != "low":
					worse_once = true
					break
				var gain := (float(d[a]) - float(d[b])) * (1.0 if way == "high" else -1.0)
				if gain > 0.0:
					better_once = true
				elif gain < 0.0:
					worse_once = true
			if better_once and not worse_once:
				out.append("%s: %s beats %s" % [name, str(options[a].get("label", a)), str(options[b].get("label", b))])
	return out


func _answer_all(keep: String) -> void:
	for d in main.unanswered_dilemmas():
		if str(d["name"]) != keep:
			main.answer_dilemma(str(d["name"]), 1)
	if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
		main.dilemma_dialog.close()


func _params(values: Dictionary) -> void:
	var error := str(main.game.set_params(values))
	if error != "":
		push_error("opposition_check: " + error)
	main._params_set += 1


func _load(at: int) -> bool:
	main.load_game()
	var ok := await _until(func() -> bool: return int(main.game.steps_done()) == at and not main.game.is_busy(), 60.0)
	await _settle()
	main.report.dismiss()
	if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
		main.dilemma_dialog.close()
	return ok


func _report_lines(section: String) -> Array:
	for s in main._report_args[1] if main._report_args.size() > 1 else []:
		if str(s[0]) == section:
			return s[1]
	return []


## The card inside the window and under the top bar; nothing pokes out of its sides; no label or
## button narrower than its words, no text under 12 px; every word against its ground.
func _fits(card: Control, tag: String) -> Array:
	await _until(func() -> bool: return Contrast.shown(card).a >= 0.999, 3.0)
	for i in 4:
		await process_frame
	var out := []
	var rect := card.get_global_rect()
	if rect.position.x < 0.0 or rect.end.x > main.size.x + 0.5 or rect.end.y > main.size.y + 0.5 or rect.position.y < main.BAR_HEIGHT - 0.5:
		out.append("%s: the card %s is outside the window" % [tag, rect])
	for c in card.find_children("*", "Control", true, false):
		var control := c as Control
		if not control.is_visible_in_tree() or control.size.x <= 0.0:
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
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF and label.size.x + 0.5 < label.get_minimum_size().x:
				out.append("%s: \"%s\" has %.0f px, its words need %.0f" % [tag, label.text, label.size.x, label.get_minimum_size().x])
		elif control is Button:
			var button := control as Button
			if button.text != "" and button.size.x + 0.5 < button.get_minimum_size().x:
				out.append("%s: the button \"%s\" is narrower than its words" % [tag, button.text])
	for line in Contrast.faults(card):
		out.append("%s: %s" % [tag, line])
	return out


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(shots.path_join("%s.png" % name))


## Waits until `ready` holds or `seconds` have passed by the clock.
func _until(ready: Callable, seconds := 10.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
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
	push_error("opposition_check: " + message)
	print("opposition_check FAILED: " + message)
	quit(1)
