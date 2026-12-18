extends SceneTree
## Stage S38: the questions of models/uk/events through the interface (models/uk/scenarios/2025.toml,
## whose [play.events] adds the mod). Each question is put by the model's own `events_force` (the
## deck puts that question next month) from a game saved in its seventh month, and each of its
## answers is given from the same save: the sheet names its ministers, fits 1366x768 with every word
## against its ground, and shows the figures the model states (the party's standing, a minister's
## loyalty, what a bill costs, the chance it goes wrong: the odds the model gives); the answer is
## taken; and the month's report then shows under the answer the same figures the sheet promised,
## the political capital as the look ahead gave it and how a chance fell. Stage S38 pass 2: the sheet
## has its muted "Whatever you choose" row; no answer is at least as good as another down every
## column and better in one; and the report of the month the sheet's figures reach shows the
## answer's own part of each figure as the sheet said it. With --shots=DIR, each
## question's sheet is photographed at 1366x768 ("q-<question>.png").

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")

var main: Control
var shots := ""
## Stage S39 pass 2: the answers whose chance went wrong in play, told in the report.
var went_wrong := 0
## The month the save is made in: past the deck's first month and the pledges' first verdicts.
const SAVE_AT := 7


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
	var questions: Array = main.dilemmas.filter(func(d): return str(d["name"]).begins_with("events_"))
	if questions.size() < 20:
		return _fail("the game has %d questions of the events mod" % questions.size())
	# Seven months in with the deck at rest (so none of its questions is used up before the save),
	# every other question answered with its first answer.
	_params({"events_pace_first": 0.0, "events_pace_step": 0.0})
	while int(main.game.steps_done()) < SAVE_AT:
		_answer_all("")
		await _until(func() -> bool: return not main.game.is_busy(), 30.0)
		main.advance(1)
		await _settle()
		main.report.dismiss()
	_answer_all("")
	await _settle()
	main.save_path = ProjectSettings.globalize_path("user://events_check.psave")
	main.save_game()
	var answers_given := 0
	var parts_checked := 0
	var dominated := PackedStringArray()
	for i in questions.size():
		var d: Dictionary = questions[i]
		var name := str(d["name"])
		var options: Array = d["options"]
		for answer in range(1, options.size() + 1):
			if not await _load(SAVE_AT):
				return _fail("%s: the save did not load" % name)
			_params({"events_force": i + 1})
			await _until(func() -> bool: return not main.game.is_busy(), 30.0)
			main.advance(1)
			await _settle()
			main.report.dismiss()
			_params({"events_force": 0})
			if not main.unanswered_dilemmas().any(func(q): return str(q["name"]) == name):
				return _fail("%s was not put when forced (month %d, waiting %s, force %s)" % [name, int(main.game.steps_done()), main.unanswered_dilemmas().map(func(q): return str(q["name"])), [main.game.latest(name + "_weight"), main.game.latest(name + "_starts"), main.game.latest("events_fire"), main.game.latest("events_cabinet_row_open"), main.game.latest("events_cabinet_row_choice")]])
			_answer_all(name)
			await _settle()
			main.ask_dilemma()
			await _settle()
			if main.dilemma_title() != str(d.get("label", name)):
				return _fail("%s: the sheet put is %s" % [name, main.dilemma_title()])
			if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
				return _fail("%s: the answers' figures did not come" % name)
			await _settle()
			var shown: Dictionary = main.answer_figures.shown
			# The figures the model states, as the sheet shows them.
			var stated: Array = main._event_answers(name, options.size())
			for column in stated:
				var label := str(column["label"])
				var texts := PackedStringArray(column["texts"])
				# An answer that leaves the figure alone shows nothing; stage S39 pass 2: an answer
				# with no chance too.
				for k in texts.size():
					if (float(column["d"][k]) == 0.0) if column.get("chance", false) else Format.is_nought(texts[k]):
						texts[k] = ""
				if not shown.has(label) or PackedStringArray(shown[label]) != texts:
					return _fail("%s: the column %s reads %s, the model states %s" % [name, label, shown.get(label), texts])
				# Stage S40: the vote a pledge missed costs is in points of approval, "pts" as everywhere.
				if label.ends_with("at the election") and Array(texts).any(func(t): return t != "" and not str(t).ends_with(" pts")):
					return _fail("%s: the column %s reads %s" % [name, label, texts])
			if main.game.latest(name + "_chance_1") != null:
				var label := str(main.entries.get(name + "_chance_1", {}).get("label", ""))
				for k in options.size():
					var chance := float(main.game.latest("%s_chance_%d" % [name, k + 1]))
					var odds := "%d%%" % roundi(chance * 100.0) if chance != 0.0 else ""
					if str(shown[label][k]) != odds:
						return _fail("%s: answer %d shows %s, the model's odds are %s" % [name, k + 1, shown[label][k], odds])
			if main.game.latest(name + "_minister") != null and main.dilemma_dialog.find_child("minister", true, false) == null:
				return _fail("%s: the sheet names no minister" % name)
			if main.dilemma_dialog.find_child("whatever", true, false) == null or str(main.answer_figures.whatever.get("Approval", "")) == "":
				return _fail("%s: the sheet has no \"Whatever you choose\" row with Approval" % name)
			if answer == 1:
				dominated.append_array(_dominated(name, options, main.answer_figures.judged, shown))
				var faults := await _fits(main.dilemma_dialog.card, name)
				if not faults.is_empty():
					return _fail("\n".join(faults))
				await _shot("q-" + name.trim_prefix("events_"))
			var promised := {}
			for label in shown:
				promised[label] = str(shown[label][answer - 1])
			var button: Button = main.answer_buttons[answer - 1]
			if button.disabled:
				continue  # an answer that costs more capital than there is cannot be given
			main.answer_dilemma(name, answer)
			await _settle()
			_answer_all("")
			await _until(func() -> bool: return not main.game.is_busy(), 30.0)
			main.advance(1)
			await _settle()
			answers_given += 1
			# The report under the answer: the figures promised, as the model has them.
			var lines := _report_lines("Your answers")
			var at := -1
			for j in lines.size():
				if str(lines[j]["key"]) == "answer:%s:%d" % [name, answer] and str(lines[j]["text"]).begins_with(str(d.get("label", name))):
					at = j
			if at < 0:
				return _fail("%s: the report does not name answer %d: %s" % [name, answer, lines.map(func(l): return str(l["text"]))])
			var under := {}
			for j in range(at + 1, lines.size()):
				if str(lines[j]["key"]) != "answer:%s:%d" % [name, answer]:
					break
				under[str(lines[j]["name"])] = str(lines[j]["figure"])
			for column in stated:
				var label := str(column["label"])
				var want := str(promised[label])
				if label == "Party" or label.ends_with("oyalty"):
					var found := ""
					for line_name in under:
						if (label == "Party" and line_name == "Party") or (label != "Party" and str(line_name).ends_with(" loyalty") \
								and (label == "Loyalty" or str(line_name).ends_with(label.get_slice(" ", 0) + " loyalty"))):
							found = under[line_name]
					if Format.is_nought(want) != (found == "") or (found != "" and found != want):
						return _fail("%s, answer %d: the sheet promised %s %s, the report shows %s (%s)" % [name, answer, label, want, found, under])
				elif label.begins_with("Chance"):
					# Stage S39 pass 2: an answer with no chance shows an empty cell.
					if want != "" and not under.values().has(want + " chance"):
						return _fail("%s, answer %d: the odds offered were %s, the report shows %s" % [name, answer, want, under])
			if promised.has("Political capital"):
				var want := str(promised["Political capital"]).get_slice("\n", 0)
				var found := str(under.get("Political capital", ""))
				if Format.is_nought(want) != (found == "") or (found != "" and found != want):
					return _fail("%s, answer %d: the sheet promised capital %s, the report shows %s" % [name, answer, want, found])
				# Stage S40: and the capital's own account names what answers cost ("Lost 10.2" said nothing of it).
				var account := _report_lines("Political capital")
				if not Format.is_nought(want) and (account.is_empty() or not str(account[0]["name"]).contains("your answer ")):
					return _fail("%s, answer %d: the capital's account does not name the answer's %s: %s" % [name, answer, want, account.map(func(l): return str(l["text"]))])
			# The month the sheet's figures reach: the answer's own part of each, as the sheet said it.
			var part: Dictionary = main._answer_part.duplicate(true)
			if part.is_empty():
				return _fail("%s, answer %d: the answer's part was not kept for the report" % [name, answer])
			while int(main.game.steps_done()) < int(part["at"]):
				main.report.dismiss()
				_answer_all("")
				await _until(func() -> bool: return not main.game.is_busy(), 30.0)
				main.advance(1)
				await _settle()
			var at_lines := _report_lines("Your answers")
			var outcomes: Array = main.play.get("events", {}).get("outcomes", {}).get(name, ["", ""])
			var own := _own_part(at_lines, "answer:%s:%d" % [name, answer], str(outcomes[1]))
			if not _went_wrong_told(name, part, at_lines, "answer:%s:%d" % [name, answer]):
				return _fail("%s, answer %d: its chance went wrong and the report does not say so on a line of its own: %s" % [name, answer, at_lines.map(func(l): return str(l["text"]))])
			for row in part["rows"]:
				var label := str(part["rows"][row]["label"])
				var want := str(promised.get(label, "")).get_slice("\n", 0)
				if str(own.get(label, "")) != want:
					return _fail("%s, answer %d: the sheet promised %s %s by its month, the report shows %s (%s)" % [name, answer, label, want, own.get(label, ""), own])
			parts_checked += 1
	DirAccess.remove_absolute(main.save_path)
	if not dominated.is_empty():
		return _fail("an answer no better than another anywhere: " + "; ".join(dominated))
	if answers_given < 50:
		return _fail("only %d answers were given" % answers_given)
	print("events_check: %d questions put by the deck, each sheet naming its ministers, showing what comes whatever the answer and fitting 1366x768, no answer beaten everywhere, the model's odds shown, and %d answers taken, each one's party, loyalty, capital and chance in the report as the sheet promised, and %d answers' own parts in the report of the sheet's month as the sheet said them (%d with a chance gone wrong, told on a line of its own)" % [questions.size(), answers_given, parts_checked, went_wrong])
	quit(0)


## Stage S39 pass 2: an answer's own part in the report of its sheet's month, each figure's label
## to its words: the lines under the answer up to a chance that went wrong ("It came out: 25%
## chance"), whose own lines follow it.
static func _own_part(lines: Array, key: String, wrong: String) -> Dictionary:
	var own := {}
	for line in lines:
		if str(line["key"]) != key:
			continue
		if str(line["name"]) == wrong:
			break
		own[str(line["name"])] = str(line["figure"])
	return own


## Stage S39 pass 2: when the chance an answer ran went wrong in play (the model's `<q>_lost` in
## the answer's month), whether the report of the sheet's month says so on a line of its own.
func _went_wrong_told(name: String, part: Dictionary, lines: Array, key: String) -> bool:
	var lost: PackedFloat64Array = main.game.series(name + "_lost")
	var step := int(part.get("step", -1))
	if step < 0 or step >= lost.size() or lost[step] < 0.5:
		return true
	var words: Array = main.play.get("events", {}).get("outcomes", {}).get(name, [])
	for line in lines:
		if str(line["key"]) == key and words.size() == 2 and str(line["name"]) == str(words[1]):
			went_wrong += 1
			return true
	return false


## The answers another beats: as good down every column (the same words, or a change no worse) and
## better in one. A column with no better way (a figure neither good nor bad) tells them apart.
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


## Answers every question waiting with its first answer but `keep`.
func _answer_all(keep: String) -> void:
	for d in main.unanswered_dilemmas():
		if str(d["name"]) != keep:
			main.answer_dilemma(str(d["name"]), 1)
	if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
		main.dilemma_dialog.close()


## Sets parameters as the game does, so next month is asked for again.
func _params(values: Dictionary) -> void:
	var error := str(main.game.set_params(values))
	if error != "":
		push_error("events_check: " + error)
	main._params_set += 1


## Loads the save and waits, by the clock, until the game stands at month `at`.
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
## button narrower than its words, no text under 12 px, no muted note over 72 characters; every
## word against its ground.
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


## With --shots, the whole screen as it stands.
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
	push_error("events_check: " + message)
	print("events_check FAILED: " + message)
	quit(1)
