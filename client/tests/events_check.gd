extends SceneTree
## Stage S38: the questions of models/uk/events through the interface (models/uk/scenarios/2025.toml,
## whose [play.events] adds the mod). Each question is put by the model's own `events_force` (the
## deck puts that question next month) from a game saved in its seventh month, and each of its
## answers is given from the same save: the sheet names its ministers, fits 1366x768 with every word
## against its ground, and shows the figures the model states (the party's standing, a minister's
## loyalty, what a bill costs, the chance it goes wrong: the odds the model gives); the answer is
## taken; and the month's report then shows under the answer the same figures the sheet promised,
## the political capital as the look ahead gave it and how a chance fell. With --shots=DIR, each
## question's sheet is photographed at 1366x768 ("q-<question>.png").

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")

var main: Control
var shots := ""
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
				if not shown.has(label) or PackedStringArray(shown[label]) != PackedStringArray(column["texts"]):
					return _fail("%s: the column %s reads %s, the model states %s" % [name, label, shown.get(label), column["texts"]])
			if main.game.latest(name + "_chance_1") != null:
				var label := str(main.entries.get(name + "_chance_1", {}).get("label", ""))
				for k in options.size():
					var odds := "%d%%" % roundi(float(main.game.latest("%s_chance_%d" % [name, k + 1])) * 100.0)
					if str(shown[label][k]) != odds:
						return _fail("%s: answer %d shows %s, the model's odds are %s" % [name, k + 1, shown[label][k], odds])
			if main.game.latest(name + "_minister") != null and main.dilemma_dialog.find_child("minister", true, false) == null:
				return _fail("%s: the sheet names no minister" % name)
			if answer == 1:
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
					if want != "0%" and not under.values().has(want + " chance"):
						return _fail("%s, answer %d: the odds offered were %s, the report shows %s" % [name, answer, want, under])
			if promised.has("Political capital"):
				var want := str(promised["Political capital"]).get_slice("\n", 0)
				var found := str(under.get("Political capital", ""))
				if Format.is_nought(want) != (found == "") or (found != "" and found != want):
					return _fail("%s, answer %d: the sheet promised capital %s, the report shows %s" % [name, answer, want, found])
	DirAccess.remove_absolute(main.save_path)
	if answers_given < 50:
		return _fail("only %d answers were given" % answers_given)
	print("events_check: %d questions put by the deck, each sheet naming its ministers and fitting 1366x768, the model's odds shown, and %d answers taken, each one's party, loyalty, capital and chance in the report as the sheet promised" % [questions.size(), answers_given])
	quit(0)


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
