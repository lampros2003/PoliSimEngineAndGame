extends SceneTree
## Stage S36: the party's base through the interface (models/uk/scenarios/2025.toml, whose
## [play.party] adds the mod models/uk/party). The Parliament sheet shows your party's block (its
## standing on the cabinet's gauge, its base groups with their approval and its change since the
## start), every party's base groups and your party's place on each stance; it fits 1366x768, its
## words stand against their ground and the keyboard reaches a base group, whose card wears the tag
## "Centre-left core constituency". A bill that leaves the party's places shows its rebels on the vote line, the
## preview's own figure, and its move to the party's standing first on the loyalty line ("■ Party
## −6"), apart from the ministers under "Cabinet"; the sheet shows where standing will be ("→ 42").
## Stage S36 pass 2: the rest comes by a New Labour course a player could take, nothing of the
## party's rules changed: each month standing moves within its cap and a clear move in the report
## names its causes; the strip warns of a challenge, a warning kept through a save and a load; a
## bill falls on its rebels, at most a third of the party, said on the card as in the report; the
## question gives each answer's figure for the party ("+20 if won"), the chance of losing and the
## capital, and the report after each answer shows that figure as its own row; with seed 15 the vote
## is lost, and the end sheet gives the odds offered ("20% chance · lost"). With --shots=DIR, each
## state is photographed at 1366x768 ("p2-" files).

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")
const Party := preload("res://scripts/party.gd")
const PoliticsPanel := preload("res://scripts/politics_panel.gd")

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
	# Stage S40: the base's change since the start is in points of approval, with its unit.
	var grid: Control = block.find_child("base", true, false)
	var moves: Array = grid.get_children().filter(func(c): return c is Label).slice(3).filter(func(l): return str((l as Label).text).ends_with(" pts"))
	if moves.size() != 2:
		return _fail("the base's change since the start reads %s" % [grid.get_children().filter(func(c): return c is Label).map(func(l): return l.text)])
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
	if tag == null or (tag.get_child(1) as Label).text != "Centre-left core constituency":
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
	# Stage S36 pass 2: the party's move first and apart, beside its colour's square, and the
	# ministers' under a "Cabinet" of their own.
	var loyalty: Control = policy.find_child("loyalty", true, false)
	var group: Control = loyalty.get_child(0)
	var square: ColorRect = group.get_child(0) as ColorRect if group.name == "party_group" else null
	if square == null or not square.color.is_equal_approx(PoliticsPanel.BLOC_COLOURS[int(main._party["player"])]):
		return _fail("the loyalty line does not start with the party's square and move")
	var ministers := loyalty.find_children("minister_*", "Label", false, false)
	if not ministers.is_empty() and (loyalty.get_child(1).name != "cabinet_head" or (loyalty.get_child(1) as Label).text != "CABINET"):
		return _fail("the ministers' moves have no Cabinet heading")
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
	# --------------------------------------------------------------- a New Labour course
	# Stage S36 pass 2: the warning, the challenge and its answers come by a course a player
	# could take (tests/test_party_base.py's New Labour without its last cut, which would leave no
	# capital for a bill while the party warns: business and top taxes cut, union law tightened
	# twice and benefits cut, over seven months), each other question answered with its first
	# answer; nothing of the party's rules is changed.
	var flag := "Leadership challenge in 3 months"
	var fault := await _course(func() -> bool: return int(main._party.get("months_left", 0)) > 0, 30)
	if fault != "":
		return _fail(fault)
	if not await _until(func() -> bool: return main.strip.flag_text("party_challenge_coming").begins_with(flag), 5.0):
		return _fail("the strip does not say \"%s\": %s" % [flag, main.strip.flag_text("party_challenge_coming")])
	# The report names the fall and what made it, each cause with its figure.
	var news := _report_lines("Party")
	var texts := news.map(func(l): return str(l["text"]))
	if not texts.any(func(t): return str(t).begins_with("Standing  ")) or not texts.any(func(t): return str(t).begins_with(flag)):
		return _fail("the report's Party lines read %s" % [texts])
	var causes := news.filter(func(l): return str(l.get("name", "")).begins_with("Your laws: ") or str(l.get("name", "")).begins_with("Core constituency: ") \
		or str(l.get("name", "")) in ["Your poll rating", "Drift to the party's level", "Ministers resigned"])
	if causes.is_empty() or causes.any(func(l): return str(l["figure"]) == "" or str(l["figure"]) == "0"):
		return _fail("the report names no cause of the fall: %s" % [texts])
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
	main.report.dismiss()
	_answer_all()
	await _settle()
	if not main.strip.flag_text("party_challenge_coming").begins_with("Leadership challenge in 2 months"):
		return _fail("a month on, the strip reads %s" % main.strip.flag_text("party_challenge_coming"))
	if not await _load(at):
		return _fail("the save in the middle of the warning did not load")
	if not main.strip.flag_text("party_challenge_coming").begins_with(flag):
		return _fail("after a load the strip reads %s" % main.strip.flag_text("party_challenge_coming"))
	# --------------------------------------------------------------- a bill that fails on its rebels
	# With standing this low a bill away from the party's places that the opposition will not back
	# falls on its rebels, who are at most a third of the party's MPs. The course has spent the
	# capital: the first month of the warning that has enough for one.
	var failing := {}
	for i in 4:
		failing = _failing_bill()
		if not failing.is_empty() or main.unanswered_dilemmas().any(func(d): return str(d["name"]) == Party.QUESTION) or i == 3:
			break
		main.advance(1)
		await _settle()
		main.report.dismiss()
		_answer_all()
		await _settle()
	if failing.is_empty():
		return _fail("no bill on the board fails on its rebels while the party warns (capital %s)" % main.game.latest("political_capital"))
	var seats: PackedFloat64Array = main.game.cells("seats").get("values", PackedFloat64Array())
	var ours := seats[int(main._party["player"])]
	if int(failing["preview"]["rebels"]) > floori(ours * 0.33 + 1e-6):
		return _fail("%d rebels on one bill, more than a third of %d" % [int(failing["preview"]["rebels"]), int(ours)])
	main.type_lever(str(failing["lever"]), float(failing["typed"]))
	await _settle()
	policy = main.policy_card()
	said = _vote(failing["preview"])
	if not await _until(func() -> bool: return policy != null and _vote_text(policy, str(failing["lever"])) == said, 5.0):
		return _fail("the failing bill's vote reads \"%s\", not \"%s\"" % [_vote_text(policy, str(failing["lever"])), said])
	await _shot("policy-fails")
	main.close_popup()
	main.advance(1)
	await _settle()
	var lines := _report_lines("Bills").map(func(l): return str(l["text"]))
	# The report says the vote as the card did: the count and the rebels.
	var downed: Array = lines.filter(func(t): return str(t).ends_with(": voted down, " + said.replace("  ·  ", " · ")))
	if downed.size() != 1:
		return _fail("the report's bills read %s, the card %s" % [lines, said])
	main.report.dismiss()
	_answer_all()
	await _settle()
	# --------------------------------------------------------------- the question
	fault = await _course(func() -> bool: return main.unanswered_dilemmas().any(func(d): return str(d["name"]) == Party.QUESTION), 6)
	if fault != "":
		return _fail("the challenge never came: " + fault)
	main.ask_dilemma()
	await _settle()
	if main.dilemma_title() != "Leadership challenge":
		return _fail("the question on screen is %s" % main.dilemma_title())
	var stated := PackedStringArray()
	for v in main._party["relief"]:
		stated.append(Format.signed(roundf(float(v))))
	stated[1] += " if won"
	if not await _until(func() -> bool: return not main.answer_figures.measuring, 60.0):
		return _fail("the answers' figures never came")
	var shown: Dictionary = main.answer_figures.shown
	if shown.get("Party", PackedStringArray()) != stated:
		return _fail("the answers' Party column reads %s, not %s" % [shown.get("Party"), stated])
	var odds := Party.odds(main._party)
	# Stage S39 pass 2: an answer with no chance shows an empty cell, as other columns do.
	if shown.get("Chance of losing", PackedStringArray()) != PackedStringArray(["", odds, ""]):
		return _fail("the chance of losing reads %s, not %s" % [shown.get("Chance of losing"), odds])
	var price := Format.signed(-roundf(float(main._party["buy_capital"])))
	var capital_said: Array = shown.keys().filter(func(k): return str(k).begins_with("Political capital"))
	# Stage S38 pass 2: an answer that costs nothing shows nothing in the column.
	if capital_said.size() != 1 or shown[capital_said[0]] != PackedStringArray(["", "", price]):
		return _fail("the capital column reads %s, not blank, blank, %s" % [shown, price])
	faults = await _fits(main.dilemma_dialog.card, "the challenge")
	if not faults.is_empty():
		return _fail("\n".join(faults))
	await _shot("question")
	var asked := int(main.game.steps_done())
	main.save_game()
	await _settle()
	# Each answer, from the same month: what the sheet promised is what the report shows, the
	# answer's own row beside the month's other causes.
	for answer in [1, 3, 2]:
		if answer != 1:
			if not await _load(asked):
				return _fail("the save at the question did not load")
		var was := float(main._party["standing"])
		main.answer_dilemma(Party.QUESTION, answer)
		await _settle()
		main.advance(1)
		await _settle()
		if main.lost:
			return _fail("answer %d lost the game (the scenario's seed wins the vote)" % answer)
		var gain := float(main._party["standing"]) - was
		var relief := float(main._party["relief"][answer - 1])
		if gain < relief - float(main._party["month_most"]) - 0.01:
			return _fail("answer %d moved standing by %.1f, with %.1f promised" % [answer, gain, relief])
		var answers := _report_lines("Your decisions").map(func(l): return str(l["text"]))
		if answers.is_empty() or not str(answers[0]).begins_with("Leadership challenge"):
			return _fail("the report's answers read %s" % [answers])
		texts = _report_lines("Party").map(func(l): return str(l["text"]))
		var promised := stated[answer - 1].trim_suffix(" if won")
		if not texts.has("Leadership challenge  " + promised):
			return _fail("answer %d promised %s; the report's Party lines read %s" % [answer, promised, texts])
		if answer == 2 and not texts.has("Vote on your leadership: %s chance · won" % odds):
			return _fail("the won vote is not in the report as offered: %s" % [texts])
		if answer == 3:
			var capital := _report_lines("Political capital").map(func(l): return str(l["text"]))
			if capital.is_empty() or not str(capital[0]).contains("your decision " + Format.signed(-float(main._party["buy_capital"]), 1)):
				return _fail("buying off the rebels is not in the capital's line: %s" % [capital])
		# The next month's questions stand over the report: put aside for its picture.
		if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
			main.dilemma_dialog.close()
			await _settle()
		await _shot("answer-%d" % answer)
		main.report.dismiss()
		await _settle()
	DirAccess.remove_absolute(main.save_path)
	# --------------------------------------------------------------- a vote lost
	# The same course in a game whose seed loses the vote (seed 15, found by running the course
	# over seeds 1 to 24: 5 of them lose it at odds near 20%): the end sheet gives the odds the
	# question offered, and the month's report leads with the vote.
	main.start(str(main._opened_with[0]), main._opened_with[1], "", 15)
	await _settle()
	main.open_first_month()
	await _settle()
	_start = {}
	fault = await _course(func() -> bool: return main.unanswered_dilemmas().any(func(d): return str(d["name"]) == Party.QUESTION), 30)
	if fault != "":
		return _fail("seed 15: " + fault)
	var offered := Party.odds(main._party)
	main.answer_dilemma(Party.QUESTION, 2)
	await _settle()
	await _until(func() -> bool: return not main.game.is_busy(), 30.0)
	main.advance(1)
	await _settle()
	if not main.lost or not main.game_over() or main._dialog == null or str(main._dialog.title) != "Leadership lost":
		return _fail("a lost vote did not end the game")
	if main._dialog.find_child("new_game", true, false) == null:
		return _fail("the end of the game has no New game")
	var verdicts: Array = main._dialog.body.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	if not verdicts.has("%s chance · lost" % offered) or verdicts.has("100%"):
		return _fail("the end sheet reads %s, the question offered %s" % [verdicts, offered])
	if main._report_args.is_empty() or str(main._report_args[1][0][0]) != "Leadership lost":
		return _fail("the report of the lost vote does not lead with it: %s" % [main._report_args])
	await _shot("answer-vote-lost")
	print("party_check: the party's block, base groups and places on the Parliament sheet at 1366x768 and by the keyboard, a base group's tag, a bill's rebels on its vote line and the party's move first on the loyalty line, next month's standing; by a New Labour course, each month within its cap, the warning on the strip, the sheet and in the report with its causes, kept through a save, a bill voted down on rebels capped at a third, the challenge's figures, and each answer as promised: the pay rise, buying off, a vote won and, with another seed, a vote lost at the odds offered")
	quit(0)


## Stage S36 pass 2: the New Labour course, by month (from 1, the month after the first): the
## changes a player puts, the cuts in shares of the setting the game began with.
func _course_changes(month: int) -> Dictionary:
	match month:
		1:
			return {"corporation_tax_rate": 0.20, "higher_rate": 0.35, "additional_rate": 0.40}
		3:
			return {"trade_union_law": 2}
		6:
			return {"strike_limits": 1}
		7:
			return {"benefits_bill": snappedf(float(_start["benefits_bill"]) * 0.9, 0.01)}
	return {}


## Each lever's setting when the course began, for its shares.
var _start := {}


## Stage S36 pass 2: runs the course month by month until `done` holds or `months` have passed,
## each other question answered with its first answer. Each month the party's standing moves no
## more than its cap (an answer's relief apart), and a report that names a clear move of it names
## what made it. "" when `done` came, else what went wrong.
func _course(done: Callable, months: int) -> String:
	if _start.is_empty():
		# In pounds, as set_lever takes them (the game stores money in pence).
		for lever in ["benefits_bill"]:
			_start[lever] = float(main.game.latest(lever)) / main.fmt.minor
	for i in months:
		if done.call():
			return ""
		var month := int(main.game.steps_done())
		var changes := _course_changes(month)
		for lever in changes:
			var refused := str(main.game.set_lever(lever, changes[lever]))
			if refused != "":
				return "month %d: %s (%s) was refused: %s" % [month, lever, changes[lever], refused]
		# The engine free first: months asked for while it works wait, and can be dropped.
		await _until(func() -> bool: return not main.game.is_busy(), 30.0)
		main.advance(1)
		await _settle()
		if int(main.game.steps_done()) != month + 1:
			return "month %d: the month did not run" % month
		var move := float(main.game.latest("party_move"))
		var relief := float(main.game.latest("party_part_relief"))
		if absf(move - relief) > float(main._party["month_most"]) + 1e-6:
			return "month %d: standing moved %.1f besides an answer, past the cap of %.1f" % [month, move - relief, float(main._party["month_most"])]
		var news := _report_lines("Party")
		var head := news.filter(func(l): return str(l["text"]).begins_with("Standing  "))
		if not head.is_empty() and news.size() < 2:
			return "month %d: the report names the party's move and nothing of why: %s" % [month, news.map(func(l): return str(l["text"]))]
		if done.call():
			return ""
		main.report.dismiss()
		_answer_all()
		await _settle()
	return "" if done.call() else "not within %d months" % months


## Sets parameters as the game does, so next month is asked for again.
func _params(values: Dictionary) -> void:
	var error := str(main.game.set_params(values))
	if error != "":
		push_error("party_check: " + error)
	main._params_set += 1


## A bill on the board that its rebels vote down and the capital pays for: {lever, typed, preview},
## or {} for none. Stage S36 pass 2: the smallest such move of each setting towards either end, in
## twentieths of the way (a whole way costs more capital than a low party leaves).
func _failing_bill() -> Dictionary:
	for lever in main.board_levers():
		var now: Variant = main.game.latest(lever)
		if not now is float:
			continue
		var entry: Dictionary = main.entries[lever]
		var scale := 100.0 if main.fmt.is_rate(entry) else 1.0
		for end in ["min", "max"]:
			if not entry.has(end) or absf(float(entry[end]) - float(now)) < 1e-9:
				continue
			for part in range(1, 21):
				var value := snappedf(float(now) + (float(entry[end]) - float(now)) * part / 20.0, 0.001)
				var preview: Dictionary = main.game.vote_preview(lever, value)
				if preview.is_empty() or not preview.get("affordable", false):
					break
				if not preview.get("passes", true) and int(preview.get("rebels", 0)) > 0:
					return {"lever": lever, "typed": value * scale, "preview": preview}
	return {}


## The vote line as a preview gives it: "398–252  ·  30 rebels" (a bill that falls is said the same
## way, its cross and colour saying it; stage S36 pass 2).
func _vote(preview: Dictionary) -> String:
	var ayes := int(preview["votes_for"])
	var noes := int(preview["seats"]) - ayes
	var rebels := int(preview["rebels"])
	var out := Format.vote(ayes, noes)
	if rebels > 0:
		out += "  ·  %d rebel%s" % [rebels, "" if rebels == 1 else "s"]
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
	root.get_viewport().get_texture().get_image().save_png(shots.path_join("p2-%s.png" % name))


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
