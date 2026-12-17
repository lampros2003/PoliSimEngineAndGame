extends SceneTree
## Stage S36: the party's base through the interface (models/uk/scenarios/2025.toml, whose
## [play.party] adds the mod models/uk/party). The Parliament sheet shows your party's block (its
## standing on the cabinet's gauge, its base groups with their approval and its change since the
## start), every party's base groups and your party's place on each stance; it fits 1366x768, its
## words stand against their ground and the keyboard reaches a base group, whose card wears the tag
## "Centre-left base". A bill that leaves the party's places shows its rebels on the vote line, the
## preview's own figure, and its move to the party's standing on the loyalty line ("Party −6"),
## next month's figure as the model gives it; the sheet shows where standing will be ("→ 42"). A
## bill can fail on its rebels, and the report says so. Below the line the strip warns of a
## challenge, a warning kept through a save and a load; then the question, with what each answer
## gives the party and the chance of losing, and each answer: the pay rise and buying off the
## rebels raise standing, facing the vote is won or lost as the odds say, and a lost vote ends the
## game as a lost election does. With --shots=DIR, each state is photographed at 1366x768.

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")
const Party := preload("res://scripts/party.gd")

var main: Control
var shots := ""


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
	var party: Dictionary = main._party
	if party.is_empty():
		return _fail("the game has no party's base")
	if absf(float(party["standing"]) - 70.0) > 5.01:
		return _fail("standing starts at %.1f, not near 70" % float(party["standing"]))
	# --------------------------------------------------------------- the Parliament sheet
	main.open_overlay("parliament")
	await _settle()
	var block: Control = main.politics.party_block
	if block == null or not block.is_visible_in_tree():
		return _fail("the Parliament sheet has no party block")
	var figure: Label = block.find_child("figure", true, false)
	if figure == null or figure.text != "%d" % floori(float(party["standing"])) or block.find_child("gauge", true, false) == null:
		return _fail("the party's gauge reads %s" % (figure.text if figure != null else "nothing"))
	var base: Array = block.find_children("base_*", "Button", true, false)
	var names := base.map(func(b): return str(b.name))
	names.sort()
	if names != ["base_public_sector", "base_trade_unionists"]:
		return _fail("the party's base groups read %s" % [names])
	var bases: Control = main.politics.find_child("bases", true, false)
	main.politics.open_section("The parties")
	await _settle()
	if bases == null or not bases.is_visible_in_tree() or bases.find_children("base_*", "Label", true, false).size() < 5:
		return _fail("the parties' base groups are not listed under the parties")
	var tories: Label = bases.find_child("base_1", true, false)
	if tories == null or tories.text.split(" · ").size() != 3:
		return _fail("the centre-right's base reads %s" % (tories.text if tories != null else "nothing"))
	await _shot("parliament-parties")
	main.politics.open_section(main.politics.STANCES_TITLE)
	await _settle()
	if (main.politics.party.get("places", {}) as Dictionary).size() != 4:
		return _fail("the stances do not have the party's places")
	var faults := await _fits(main._parliament_sheet.card, "the Parliament sheet")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("parliament")
	# The keyboard reaches a base group; Enter opens its card, with its party's tag.
	var reached := false
	for i in 120:
		await _key(KEY_TAB)
		var owner := root.get_viewport().gui_get_focus_owner()
		if owner != null and str(owner.name) == "base_trade_unionists":
			reached = true
			break
	if not reached:
		return _fail("Tab does not reach the base group on the Parliament sheet")
	await _key(KEY_ENTER)
	await _settle()
	var card = main.group_card()
	if card == null:
		return _fail("Enter on a base group did not open its card")
	var tag: Control = main.popup.find_child("base_tag", true, false)  # the card's head stands over the popup's scroll
	if tag == null or (tag.get_child(1) as Label).text != "Centre-left base":
		return _fail("the trade unionists' card has no tag of its party's base")
	await _shot("group-card")
	main.close_popup()
	main.close_overlay()
	await _settle()
	# --------------------------------------------------------------- a bill's rebels
	var lever := "corporation_tax_rate"
	var raw := 0.20
	main.type_lever(lever, raw * 100.0)
	await _settle()
	var policy = main.policy_card()
	if policy == null:
		return _fail("no policy card for corporation tax")
	var preview: Dictionary = main.game.vote_preview(lever, raw)
	var rebels := int(preview.get("rebels", 0))
	if rebels <= 0:
		return _fail("a cut in corporation tax brings no rebels: %s" % [preview])
	var said := _vote(preview)
	if not await _until(func() -> bool: return _vote_text(policy, lever) == said, 5.0):
		return _fail("the vote line reads \"%s\", not \"%s\"" % [_vote_text(policy, lever), said])
	# Its move to the party's standing next month, as the model will apply it.
	if not await _until(func() -> bool: return main._next_rows.has("party_policy") and is_equal_approx(float(main._next_rows.get(lever, 0.0)), raw), 60.0):
		return _fail("next month with the bill waiting never came in")
	await _settle()
	var move := roundf(float(main._next_rows["party_policy"]))
	var item: Label = policy.find_child("party", true, false)
	if move == 0.0 or item == null or not item.is_visible_in_tree() or item.text != "Party " + Format.signed(move):
		return _fail("the loyalty line reads %s, the model's move %s" % [item.text if item != null else "nothing", move])
	await _shot("policy-rebels")
	main.open_overlay("parliament")
	await _settle()
	var next: Label = main.politics.party_block.find_child("next", true, false)
	var ahead := floori(float(main._next_rows["party_standing_new"]))
	if next == null or next.text != "→ %d" % ahead or main.politics.party_block.find_child("gauge", true, false).next < 0.0:
		return _fail("next month's standing reads %s, not → %d" % [next.text if next != null else "nothing", ahead])
	await _shot("parliament-waiting")
	main.close_overlay()
	main.game.cancel_lever(lever)
	main.close_popup()
	await _settle()
	# --------------------------------------------------------------- a bill that fails on its rebels
	_params({"party_rebel_most": 5000.0})
	main.advance(1)
	await _settle()
	_answer_all()
	main.report.dismiss()
	await _settle()
	var failing := _failing_bill()
	if failing.is_empty():
		return _fail("no bill on the board fails on its rebels")
	main.type_lever(str(failing["lever"]), float(failing["typed"]))
	await _settle()
	policy = main.policy_card()
	said = _vote(failing["preview"])
	if not await _until(func() -> bool: return policy != null and _vote_text(policy, str(failing["lever"])) == said, 5.0):
		return _fail("the failing bill's vote reads \"%s\", not \"%s\"" % [_vote_text(policy, str(failing["lever"])), said])
	if not said.contains(" short of "):
		return _fail("the failing bill is not short: %s" % said)
	await _shot("policy-fails")
	main.close_popup()
	main.advance(1)
	await _settle()
	var lines := _report_lines("Bills").map(func(l): return str(l["text"]))
	var downed: Array = lines.filter(func(t): return str(t).contains(": voted down, ") and str(t).ends_with(" rebels"))
	if downed.size() != 1:
		return _fail("the report's bills read %s" % [lines])
	main.report.dismiss()
	_params({"party_rebel_most": 120.0})
	# --------------------------------------------------------------- the warning
	_params({"party_level": 0.0, "party_pace": 1.0})
	main.advance(1)
	await _settle()
	_answer_all()
	await _settle()
	var flag := "Leadership challenge in 3 months"
	if not await _until(func() -> bool: return main.strip.flag_text("party_challenge_coming").begins_with(flag), 5.0):
		return _fail("the strip does not say \"%s\": %s" % [flag, main.strip.flag_text("party_challenge_coming")])
	var news := _report_lines("Party").map(func(l): return str(l["text"]))
	if not news.any(func(t): return str(t).begins_with("Party  ")) or not news.any(func(t): return str(t).begins_with(flag)):
		return _fail("the report's Party lines read %s" % [news])
	await _shot("report-warning")
	main.report.dismiss()
	await _shot("strip-warning")
	main.open_overlay("parliament")
	await _settle()
	var warn: Label = main.politics.party_block.find_child("warning", true, false)
	if warn == null or warn.text != flag or Palette.verdict_of(warn) != "bad":
		return _fail("the Parliament sheet's warning reads %s" % (warn.text if warn != null else "nothing"))
	faults = await _fits(main._parliament_sheet.card, "the Parliament sheet with a warning")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("parliament-warning")
	main.close_overlay()
	await _settle()
	# Saved in the middle of the warning, and loaded a month on: the warning as it was.
	var at := int(main.game.steps_done())
	main.save_path = ProjectSettings.globalize_path("user://party_check.psave")
	main.save_game()
	await _settle()
	main.advance(1)
	await _settle()
	_answer_all()
	main.report.dismiss()
	if not main.strip.flag_text("party_challenge_coming").begins_with("Leadership challenge in 2 months"):
		return _fail("a month on, the strip reads %s" % main.strip.flag_text("party_challenge_coming"))
	if not await _load(at):
		return _fail("the save in the middle of the warning did not load")
	if not main.strip.flag_text("party_challenge_coming").begins_with(flag):
		return _fail("after a load the strip reads %s" % main.strip.flag_text("party_challenge_coming"))
	# --------------------------------------------------------------- the question
	for i in 6:
		if main.unanswered_dilemmas().any(func(d): return str(d["name"]) == Party.QUESTION):
			break
		main.advance(1)
		await _settle()
		_answer_all()
		main.report.dismiss()
		await _settle()
	if not main.unanswered_dilemmas().any(func(d): return str(d["name"]) == Party.QUESTION):
		return _fail("the challenge never came")
	_params({"party_level": 70.0, "party_pace": 0.15})
	main.ask_dilemma()
	await _settle()
	if main.dilemma_title() != "Leadership challenge":
		return _fail("the question on screen is %s" % main.dilemma_title())
	var shown: Dictionary = main.answer_figures.shown
	var stated := PackedStringArray()
	for v in main._party["relief"]:
		stated.append(Format.signed(roundf(float(v))))
	if not await _until(func() -> bool: return not main.answer_figures.measuring, 60.0):
		return _fail("the answers' figures never came")
	shown = main.answer_figures.shown
	if shown.get("Party", PackedStringArray()) != stated:
		return _fail("the answers' Party column reads %s, not %s" % [shown.get("Party"), stated])
	var odds := Party.odds(main._party)
	if shown.get("Chance of losing", PackedStringArray()) != PackedStringArray(["0%", odds, "0%"]):
		return _fail("the chance of losing reads %s, not %s" % [shown.get("Chance of losing"), odds])
	faults = await _fits(main.dilemma_dialog.card, "the challenge")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("question")
	var asked := int(main.game.steps_done())
	main.save_game()
	await _settle()
	# Each answer, from the same month.
	for answer in [1, 3, 2, 4]:
		if answer != 1:
			if not await _load(asked):
				return _fail("the save at the question did not load")
		if answer >= 2 and answer != 3:
			var sure := 0.0 if answer == 2 else 1.0
			_params({"party_odds_least": sure, "party_odds_most": sure})
		var was := float(main._party["standing"])
		main.answer_dilemma(Party.QUESTION, 2 if answer == 4 else answer)
		await _settle()
		main.advance(1)
		await _settle()
		if answer == 4:
			if not main.lost or not main.game_over() or main._dialog == null or str(main._dialog.title) != "Leadership lost":
				return _fail("a lost vote did not end the game")
			if main._dialog.find_child("new_game", true, false) == null:
				return _fail("the end of the game has no New game")
			await _shot("answer-vote-lost")
			continue
		_answer_all()
		await _settle()
		var gain := float(main._party["standing"]) - was
		var relief := float(main._party["relief"][answer - 1])
		if gain < relief - 0.01:
			return _fail("answer %d raised standing by %.1f, not %.1f or more" % [answer, gain, relief])
		var answers := _report_lines("Your answers").map(func(l): return str(l["text"]))
		if answers.is_empty() or not str(answers[0]).begins_with("Leadership challenge"):
			return _fail("the report's answers read %s" % [answers])
		news = _report_lines("Party").map(func(l): return str(l["text"]))
		if answer == 2 and not news.has("Vote on your leadership: won"):
			return _fail("the won vote is not in the report: %s" % [news])
		if answer == 3:
			var capital := _report_lines("Political capital")
			if capital.is_empty():
				return _fail("buying off the rebels shows nothing of the capital")
		await _shot("answer-%d" % answer)
		main.report.dismiss()
		await _settle()
	DirAccess.remove_absolute(main.save_path)
	print("party_check: the party's block, base groups and places on the Parliament sheet at 1366x768 and by the keyboard, a base group's tag, a bill's rebels on its vote line and its move on the loyalty line, next month's standing, a bill voted down on its rebels, the warning on the strip, the sheet and in the report, kept through a save, the challenge's figures, and each answer: the pay rise, buying off, a vote won and a vote lost")
	quit(0)


## Sets parameters as the game does, so next month is asked for again.
func _params(values: Dictionary) -> void:
	var error := str(main.game.set_params(values))
	if error != "":
		push_error("party_check: " + error)
	main._params_set += 1


## A bill on the board that its rebels vote down: {lever, typed, preview}, or {} for none.
func _failing_bill() -> Dictionary:
	for lever in main.board_levers():
		var now: Variant = main.game.latest(lever)
		if not now is float:
			continue
		var entry: Dictionary = main.entries[lever]
		var scale := 100.0 if main.fmt.is_rate(entry) else 1.0
		for end in ["min", "max"]:
			if not entry.has(end):
				continue
			var value := float(entry[end])
			if absf(value - float(now)) < 1e-9:
				continue
			var preview: Dictionary = main.game.vote_preview(lever, value)
			if not preview.is_empty() and not preview.get("passes", true) and int(preview.get("rebels", 0)) > 0 and preview.get("affordable", false):
				return {"lever": lever, "typed": value * scale, "preview": preview}
	return {}


## The vote line as a preview gives it: "398–252  ·  30 rebels" and, short, "  ·  12 short of 326".
func _vote(preview: Dictionary) -> String:
	var ayes := int(preview["votes_for"])
	var noes := int(preview["seats"]) - ayes
	var rebels := int(preview["rebels"])
	var out := Format.vote(ayes, noes)
	if rebels > 0:
		out += "  ·  %d rebel%s" % [rebels, "" if rebels == 1 else "s"]
	var needed := (ayes + noes) / 2 + 1
	if not preview.get("passes", true) and ayes < needed:
		out += "  ·  %d short of %d" % [needed - ayes, needed]
	return out


func _vote_text(card: Object, lever: String) -> String:
	if card == null or not card._rows.has(lever):
		return ""
	var label: Label = card._rows[lever]["vote"]
	return label.text if label.visible else ""


## Loads the save and waits, by the clock, until the game stands at month `at`.
func _load(at: int) -> bool:
	main.load_game()
	var ok := await _until(func() -> bool: return int(main.game.steps_done()) == at and not main.game.is_busy(), 60.0)
	await _settle()
	return ok


func _answer_all() -> void:
	for d in main.unanswered_dilemmas():
		if str(d["name"]) != Party.QUESTION:
			main.answer_dilemma(str(d["name"]), 1)


func _report_lines(section: String) -> Array:
	for s in main._report_args[1] if main._report_args.size() > 1 else []:
		if str(s[0]) == section:
			return s[1]
	return []


## The card inside the window and under the top bar; nothing pokes out of its sides; no label or
## button narrower than its words, no text under 12 px, no muted note over 72 characters; every
## word against its ground, every pictogram made at its size.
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
			if label.get_theme_color("font_color").is_equal_approx(Palette.MUTED) and label.text.length() > 72 and not label.has_meta("content"):
				out.append("%s: a note of %d characters" % [tag, label.text.length()])
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF and label.size.x + 0.5 < label.get_minimum_size().x:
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


## With --shots, the whole screen as it stands.
func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(shots.path_join("1366-%s.png" % name))


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)
		await process_frame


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
	push_error("party_check: " + message)
	print("party_check FAILED: " + message)
	quit(1)
