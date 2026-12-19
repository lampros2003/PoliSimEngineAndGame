extends SceneTree
## Stage S43.9: the world's shocks after 2019 through the interface (models/uk2017/brexit, written by
## tools/uk/brexit.py and tools/uk/world.py).
##
## The shocks are a skeleton, switched off in every 2017 scenario (`world_events` 0). This check turns
## them on for itself.
##
## Without --scenario: as the files are, no 2017 game offers the tick. Then, given the 2017
## Conservative game as a file with `world_events = 1` would be listed, the start screen offers the
## tick "Shift the dates of world events", off, in the card inside 1366x768 with every word whole and
## against its ground. Ticked, the game starts with the world's shocks on and the dates shifted; the
## pledges' restart keeps them, and so does the save.
##
## With --scenario: as the file is, no shock is due and the search lists none of the world's
## situations. Then a game played from May 2017, opened again with `world_events` 1 (and the search
## lists them), with the first answer to every other question. The warning of the virus comes
## before it, its card shows the month expected and what may come; the lockdown and the job support
## are put in their months; output falls; the way out of lockdown is put; the
## warning of the gas jump and of the war come before them, each card with the month expected; the
## invasion's question is put in its month; the energy bills question is put. Each sheet fits
## 1366x768 with nothing to scroll and every word against its ground, and each answer is taken.
## With --shots=DIR the start screen, each card and each sheet are photographed.

const Format := preload("res://scripts/format.gd")
const Contrast := preload("res://scripts/contrast.gd")

var main: Control
var shots := ""
## The answers given to the world's questions: as in history (a lockdown a little later, the way out
## in steps; the job scheme in full, arms for Ukraine, the price cap).
const ANSWERS := {"events_lockdown": 2, "events_furlough": 1, "events_way_out": 2, "events_ukraine": 1, "events_energy_bills": 1}
## The month the walk stops: past the invasion (February 2022), before the election of May 2022.
const LAST := 58


func _initialize() -> void:
	var scenario := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
		if arg.begins_with("--scenario="):
			scenario = arg.substr(11)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.content_scale_factor = 1.0
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	root.size = Vector2i(1366, 768)
	await _settle()
	var problem := ""
	if scenario != "":
		problem = await _walk()
	else:
		problem = await _start_screen()
	if problem != "":
		return _fail(problem)
	quit(0)


# ---------------------------------------------------------------------------- the start screen

func _start_screen() -> String:
	var screen = main.start_screen
	if screen == null or not screen.visible:
		return "the start screen is not shown"
	var title := "The United Kingdom, 2017: Conservatives"
	var i := -1
	for k in screen._choice.item_count:
		if screen._choice.get_item_text(k) == title:
			i = k
	if i < 0:
		return "%s is not listed" % title
	var tick: CheckBox = screen.shift_tick
	screen._choice.select(0)
	screen._choice.item_selected.emit(0)
	await _settle()
	if tick.visible:
		return "the 2025 game offers the tick %s" % tick.text
	screen._choice.select(i)
	screen._choice.item_selected.emit(i)
	await _settle()
	# As the files are, the shocks are off: no 2017 game offers the tick.
	if tick.visible:
		return "with the world's shocks off the 2017 game offers the tick %s" % tick.text
	var offered := 0
	for entry in screen.scenarios:
		if str(entry["title"]) == title:
			if entry.has("shift"):
				return "with the world's shocks off %s offers the tick" % entry["path"]
			# As the bridge lists a file whose own [params] has `world_events = 1`.
			entry["shift"] = {"param": "world_shift", "label": "Shift the dates of world events", "needs": "world_events"}
			offered += 1
	if offered == 0:
		return "no 2017 Conservative file is listed"
	screen._choice.select(0)
	screen._choice.item_selected.emit(0)
	await _settle()
	screen._choice.select(i)
	screen._choice.item_selected.emit(i)
	await _settle()
	if not tick.is_visible_in_tree() or tick.text != "Shift the dates of world events" or tick.button_pressed:
		return "the 2017 game's tick is shown %s, reads \"%s\", ticked %s" % [tick.is_visible_in_tree(), tick.text, tick.button_pressed]
	if not screen.selected_params().is_empty():
		return "with the tick off the start screen sets %s" % [screen.selected_params()]
	await _shot("start")
	var faults := await _fits(screen.get("_card"), "the start screen", 0.0)
	if not faults.is_empty():
		return "\n".join(faults)
	tick.button_pressed = true
	if screen.selected_params() != {"world_shift": 1, "world_events": 1}:
		return "with the tick on the start screen sets %s" % [screen.selected_params()]
	await _shot("start-ticked")
	var label := tick.text
	main.pledges_in_scripts = true
	screen._new.pressed.emit()
	await _settle()
	if not main.started or main.start_screen != null:
		return "the game did not start: %s" % main.notice_text()
	if main.game.latest("events_world_shifted") != true:
		return "ticked, the game started with the dates of world events in place"
	var month := int(main.game.latest("events_pandemic_month"))
	var drawn := int(main.game.series("events_pandemic_draw")[0])
	if month != 34 + drawn:
		return "ticked, the pandemic comes in month %d, its draw was %d" % [month, drawn]
	# The pledges open the game again: the dates stay shifted.
	if not await _until(func() -> bool: return main.pledge_sheet != null and is_instance_valid(main.pledge_sheet) and main.pledge_sheet.visible, 30.0):
		return "no pledges were offered"
	main.pledge_choice.pick(str(main.offered_pledges()[0]["row"]))
	(main.pledge_sheet.find_child("make_pledges", true, false) as Button).pressed.emit()
	await _settle()
	if not await _until(func() -> bool: return main.game.steps_done() == 1 and main.pledge_sheet == null, 30.0):
		return "the pledges were not made"
	if not main.started or main.game.latest("events_world_shifted") != true or main.pledges_made().size() != 1:
		return "after the pledges the dates of world events are back in place"
	main.save_path = ProjectSettings.globalize_path("user://world_check.psave")
	main.save_game()
	main.load_game()
	await _until(func() -> bool: return not main.game.is_busy(), 60.0)
	await _settle()
	DirAccess.remove_absolute(main.save_path)
	if main.game.latest("events_world_shifted") != true or int(main.game.latest("events_pandemic_month")) != month:
		return "loaded, the game has the dates shifted %s, the pandemic in month %s" % [main.game.latest("events_world_shifted"), main.game.latest("events_pandemic_month")]
	print("world_check: with the world's shocks off no game offers the tick; with them on the start screen offers the 2017 game alone the tick \"%s\", off and in the card at 1366x768; ticked, the game starts with the dates shifted (the pandemic in %s), and the pledges' restart and the save keep them" % [label, main.fmt.month_name(month)])
	return ""


# ---------------------------------------------------------------------------- the walk

func _walk() -> String:
	if main.failed or not main.started:
		return "the game did not start"
	# As the file is, the shocks are off: none is due, and the search lists none of their situations.
	main.open_first_month()
	await _settle()
	if main.game.latest("events_world_on") != false or int(main.game.latest("events_pandemic_month")) < 100000:
		return "as the file is, the world's shocks are on (the pandemic in month %s)" % main.game.latest("events_pandemic_month")
	if _listed("situation:events_pandemic"):
		return "with the world's shocks off the search lists the pandemic"
	# Opened again with the switch on.
	main.start(main.scenario_path, PackedStringArray(), "", main.NO_SEED, {"world_events": 1})
	await _settle()
	main.open_first_month()
	await _settle()
	if not main.started or main.game.latest("events_world_on") != true:
		return "opened with `world_events` 1, the world's shocks are still off"
	if not _listed("situation:events_pandemic"):
		return "with the world's shocks on the search does not list the pandemic"
	var put := {}  # question -> month put
	var cards := {}  # situation -> month its card was read
	var output_before := 0.0
	var output_least := INF
	while int(main.game.steps_done()) < LAST:
		var month := int(main.game.steps_done())
		if main.lost or main.game.latest("player_governs") != true:
			return "the government fell in month %d" % month
		for situation in ["events_virus_warning", "events_gas_warning", "events_war_warning", "events_pandemic", "events_energy_high"]:
			if not cards.has(situation) and main.game.latest(situation) == true:
				var fault: String = await _card(situation)
				if fault != "":
					return fault
				cards[situation] = month
		for d in main.unanswered_dilemmas():
			var name := str(d["name"])
			if ANSWERS.has(name):
				var fault: String = await _sheet(name, d)
				if fault != "":
					return fault
				put[name] = month
		_answer_all()
		await _until(func() -> bool: return not main.game.is_busy(), 30.0)
		main.advance(1)
		await _settle()
		main.report.dismiss()
		if main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
			main._dialog.close()
			await _settle()
		var gdp := float(main.game.latest("gdp"))
		if int(main.game.steps_done()) == 33:
			output_before = gdp
		if int(main.game.steps_done()) > 33:
			output_least = minf(output_least, gdp)
	# The energy bills come in July 2022, after the election: put here by the model's own force.
	var numbers := {}
	var deck: Array = main.dilemmas.filter(func(d): return str(d["name"]).begins_with("events_"))
	for k in deck.size():
		numbers[str(deck[k]["name"])] = k + 1
	_params({"events_force": numbers["events_energy_bills"]})
	await _until(func() -> bool: return not main.game.is_busy(), 30.0)
	_answer_all()
	main.advance(1)
	await _settle()
	main.report.dismiss()
	_params({"events_force": 0})
	for d in main.unanswered_dilemmas():
		if str(d["name"]) == "events_energy_bills":
			var fault: String = await _sheet("events_energy_bills", d)
			if fault != "":
				return fault
			put["events_energy_bills"] = int(main.game.steps_done())
	# In their months: the warnings two months before each shock, the questions in theirs.
	var pandemic := int(main.game.latest("events_pandemic_month"))
	var want_put := {"events_lockdown": pandemic, "events_furlough": pandemic + 1, "events_way_out": pandemic + 11,
		"events_ukraine": int(main.game.latest("events_invasion_month"))}
	for name in want_put:
		if int(put.get(name, -1)) != int(want_put[name]):
			return "%s was put in month %s, not %d (put: %s)" % [name, put.get(name, "never"), want_put[name], put]
	if not put.has("events_energy_bills"):
		return "the energy bills question was not put when forced"
	var want_cards := {"events_virus_warning": pandemic - 2, "events_gas_warning": int(main.game.latest("events_gas_month")) - 2,
		"events_war_warning": int(main.game.latest("events_invasion_month")) - 2}
	for name in want_cards:
		if int(cards.get(name, -1)) != int(want_cards[name]):
			return "the card %s was first on in month %s, not %d (%s)" % [name, cards.get(name, "never"), want_cards[name], cards]
	if not cards.has("events_pandemic") or not cards.has("events_energy_high"):
		return "the pandemic's or the energy prices' situation never came: %s" % [cards]
	if output_before <= 0.0 or output_least > output_before * 0.85:
		return "output fell from %.0f to %.0f at least in the pandemic" % [output_before, output_least]
	print("world_check: the warnings of the virus, the gas jump and the war two months ahead, each card with the month expected; the lockdown, the job support, the way out of lockdown and the invasion put in their months, and the energy bills put; output fell %.0f%% at worst; each sheet fits 1366x768 with nothing to scroll, each answer taken" % [(1.0 - output_least / output_before) * 100.0])
	return ""


## A situation's card: its figures as [play.web] situation_figures names them, the month expected first.
func _card(name: String) -> String:
	main.open_situation(name)
	await _settle()
	var figures: Array = main.play.get("web", {}).get("situation_figures", {}).get(name, [])
	var shown := PackedStringArray(main.situation_figures_shown)
	if name.ends_with("_warning") and figures.is_empty():
		return "the warning %s names no figures in [play.web] situation_figures" % name
	if shown.size() != figures.size():
		return "the card %s shows %s, [play.web] names %d figures" % [name, shown, figures.size()]
	if not figures.is_empty() and str(figures[0][2]) == "month":
		var want := "%s %s" % [figures[0][0], main.fmt.month_name(int(main.game.latest(str(figures[0][1]))))]
		if shown[0] != want:
			return "the card %s reads %s, the model has %s" % [name, shown[0], want]
	await _shot("card-" + name.trim_prefix("events_"))
	var card: Control = main.indicator_card()
	var faults: Array = await _fits(card, name, main.BAR_HEIGHT) if card != null else ["%s: no card" % name]
	main.close_popup()
	await _settle()
	return "\n".join(faults)


## A question's sheet, put, fitting the window; the answer taken.
func _sheet(name: String, d: Dictionary) -> String:
	for other in main.unanswered_dilemmas():
		if str(other["name"]) != name:
			main.answer_dilemma(str(other["name"]), 1)
	main.ask_dilemma()
	await _settle()
	if main.dilemma_title() != str(d.get("label", name)):
		return "%s: the sheet put is %s" % [name, main.dilemma_title()]
	if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
		return "%s: the answers' figures did not come" % name
	await _settle()
	await _shot("q-" + name.trim_prefix("events_"))
	var faults := await _fits(main.dilemma_dialog.card, name, main.BAR_HEIGHT)
	if not faults.is_empty():
		return "\n".join(faults)
	var answer := int(ANSWERS[name])
	if (main.answer_buttons[answer - 1] as Button).disabled:
		answer = 1
	main.answer_dilemma(name, answer)
	await _settle()
	return ""


## Answers every question waiting with its first answer.
func _answer_all() -> void:
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 1)
	if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
		main.dilemma_dialog.close()


func _listed(key: String) -> bool:
	for item in main.search.index:
		if str(item["key"]) == key:
			return true
	return false


func _params(values: Dictionary) -> void:
	var error := str(main.game.set_params(values))
	if error != "":
		push_error("world_check: " + error)
	main._params_set += 1


## As brexit_check has it: the card inside the window (below `top`); nothing to scroll; nothing pokes
## out of its sides; no label or button narrower than its words, no text under 12 px; every word
## against its ground.
func _fits(card: Control, tag: String, top: float) -> Array:
	await _until(func() -> bool: return Contrast.shown(card).a >= 0.999, 3.0)
	for i in 4:
		await process_frame
	var out := []
	var rect := card.get_global_rect()
	if rect.position.x < 0.0 or rect.end.x > 1366.5 or rect.end.y > 768.5 or rect.position.y < top - 0.5:
		out.append("%s: the card %s is outside the window" % [tag, rect])
	for s in card.find_children("*", "ScrollContainer", true, false):
		var scroll := s as ScrollContainer
		var bar := scroll.get_v_scroll_bar()
		if scroll.is_visible_in_tree() and bar.max_value > scroll.size.y + 0.5:
			out.append("%s: the card scrolls: its body is %.0f px, %.0f px in view" % [tag, bar.max_value, scroll.size.y])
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
	while main.game != null and (main.game.is_busy() or main.advance_queued()):
		await process_frame
	for i in 4:
		await process_frame


func _fail(message: String) -> void:
	push_error("world_check: " + message)
	print("world_check FAILED: " + message)
	quit(1)
