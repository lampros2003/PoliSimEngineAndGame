extends "res://tests/question_check.gd"
## Brexit and the dated questions of 2017 to 2019 through the interface
## (models/uk2017/brexit, which [play.events] of the 2017 scenarios adds). Each question is put by
## the model's own `events_force` from a game saved in September 2018, over a year into the Parliament, and
## each of its answers is given from the same save: the sheet fits 1366x768 with every word against
## its ground and shows the figures the model states (the party's standing, the capital, the
## majority for the deal, how far exit day moves, the chance the government falls and the chance
## Brexit is stopped: the model's own odds); no answer is at least as good as another down every
## column and better in one; the answer is taken; and the month's report then shows under the
## answer the figures the sheet promised, the vote on the deal with the majority the sheet counted,
## and exit day where it moved. The exit clock's card shows exit day, the months to it and the
## whips' count, as the model has them. With --shots=DIR, each question's sheet and the clock's
## card are photographed at 1366x768 ("q-<question>.png", "clock.png").
## The clock's card and the sheet of the vote on the deal show the whips' count, wing by
## wing and party by party, as the model counts it; its majority is the clock's and the sheet's.
## The clock's card shows the partners' support too; the supply terms, the building
## safety bill and the questions that come from the model's state (the NHS winter, rail strikes) are
## put as the others are, and their sheets show the partners' support each answer moves.
## The world's questions ([play.world] `questions`) are put only with the world's shocks
## on, which are off in every 2017 scenario: --world opens the game again with them on.


## With --look, each question's sheet is put and photographed, and no answer is taken.
var look := false
## With --questions=a,b, only those questions (without "events_") are put; all of them without it.
var chosen := PackedStringArray()
## With --world the game is opened again with the world's shocks on (`world_events` 1).
var world := false
## The sheets on which the deal's parts, gauges and count were read.
var deals_seen := 0
## The month the save is made in: September 2018, over a year after the election (the Commons can bring the government down) and between rounds of the talks.
const SAVE_AT := 16
## The waiting list passes its line in the first winter now, as in January 2018, so the winter
## question comes by itself before SAVE_AT, and for Labour the rail strikes do. They are forced from a
## save made before that winter.
const WINTER_SAVE_AT := 5


## The months that put two questions, and what is still to be read of their answers: [name, promised, part].
var months_of_two := 0
var _of_two := []


## Where a month puts two questions, answers both (nothing with fewer waiting, or once it is done; "" when so).
func _answer_two() -> String:
	if main.unanswered_dilemmas().size() < 2 or months_of_two > 0:
		return ""
	months_of_two += 1
	while not main.unanswered_dilemmas().is_empty():
		var d: Dictionary = main.unanswered_dilemmas()[0]
		var name := str(d["name"])
		main.ask_dilemma()
		if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
			return "%s: the answers' figures did not come" % name
		await _settle()
		if main.dilemma_title() != str(d["label"]):
			return "%s: the sheet put is %s" % [name, main.dilemma_title()]
		var promised := _promised(1)
		main.answer_dilemma(name, 1)
		_of_two.append([name, promised, main._answer_parts[-1].duplicate(true)])
		await _settle()
	return ""


## The report of each month those two answers' sheets read a figure in shows under each what its own sheet
## promised of approval, the budget and the rest ("" when so).
func _two_faults() -> String:
	var at := int(main.game.steps_done())
	for given in _of_two:
		var months: Array = given[2]["rows"].values().map(func(r): return int(given[2]["step"]) + int(r["at"]))
		if months.has(at):
			var fault := _month_part_faults(given[0], 1, given[1], given[2], at, at == months.min())
			if fault != "":
				return fault
	_of_two = _of_two.filter(func(given): return int(given[2]["at"]) > at)
	return ""


func _initialize() -> void:
	var given := _args()
	look = given.has("look")
	chosen = str(given.get("questions", "")).split(",", false)
	world = given.has("world")
	capital_can_stand = true
	await _open_game_at(Vector2(1366, 768))
	if main.failed or not main.started:
		return _fail("the game did not start")
	if world:
		main.start(main.scenario_path, PackedStringArray(), "", main.NO_SEED, {"world_events": 1})
		await _settle()
	main.open_first_month()
	await _settle()
	var questions: Array = main.dilemmas.filter(func(d): return str(d["name"]).begins_with("events_"))
	# The world's questions never come while its shocks are off.
	var world_play: Dictionary = main.play.get("world", {})
	if world_play.has("row") and main.game.latest(str(world_play["row"])) != world:
		return _fail("the world's shocks are %s, asked for %s" % [main.game.latest(str(world_play["row"])), world])
	var off_deck: Array = [] if world else world_play.get("questions", [])
	var deck := questions.size()
	var numbers := {}  # events_force numbers the whole deck in its order
	for k in questions.size():
		numbers[str(questions[k]["name"])] = k + 1
	if deck < 19:  # the plan for the future is the Brexit aim now, not a question
		return _fail("the game has %d questions of the Brexit deck" % deck)
	if not chosen.is_empty():
		questions = questions.filter(func(d): return chosen.has(str(d["name"]).trim_prefix("events_")))
	questions = questions.filter(func(d): return str(d["name"]) not in off_deck)
	# Past the election and the first round of the talks, every question answered with its first answer.
	var first_save := ProjectSettings.globalize_path("user://brexit_check_winter.psave")
	while int(main.game.steps_done()) < SAVE_AT:
		if int(main.game.steps_done()) == WINTER_SAVE_AT:
			_answer_all()
			await _until(func() -> bool: return not main.game.is_busy())
			main.save_path = first_save
			main.save_game()
		var both := await _answer_two()
		if both == "":
			await _next_month()
			both = _two_faults()
		if both != "":
			return _fail(both)
		main.report.dismiss()
	if months_of_two == 0 or not _of_two.is_empty():
		return _fail("no month before month %d put two questions, or their figures were not all read by then: %s" % [SAVE_AT, _of_two])
	_answer_all()
	await _settle()
	var clock: String = await _clock_faults()
	if clock != "":
		return _fail(clock)
	var last_save := ProjectSettings.globalize_path("user://brexit_check.psave")
	main.save_path = last_save
	main.save_game()
	for d in questions:
		var name := str(d["name"])
		var options: Array = d["options"]
		var early := name in ["events_winter", "events_rail_strikes"]
		main.save_path = first_save if early else last_save
		for answer in range(1, options.size() + 1):
			var fault := await _put(d, numbers[name], WINTER_SAVE_AT if early else SAVE_AT)
			if fault != "":
				return _fail(fault)
			var stated: Array = main._event_answers(name, options.size())
			fault = _sheet_faults(name, stated)
			if fault == "" and name == "events_defence_summit":
				var share := "%.1f%% of GDP" % (float(main.game.latest("events_defence_share")) * 100.0)
				if main.question_figures_shown != ["Britain's defence spending " + share]:
					fault = "%s: spending is %s and the sheet says %s" % [name, share, main.question_figures_shown]
			# The sheets of the final text and of the vote show the deal and the whips' count.
			if fault == "" and main._deal().get("questions", []).has(name):
				fault = _deal_faults(main.dilemma_dialog, name)
				if fault == "":
					fault = _whip_faults(main.dilemma_dialog, name)
				deals_seen += 1
			if fault != "":
				return _fail(fault)
			if answer == 1:
				_note_dominated(name, options)
				fault = _about_faults(name)
				if fault != "":
					return _fail(fault)
				await _shot("q-" + name.trim_prefix("events_"))
				var faults := await _fits(main.dilemma_dialog.card, name)
				if not faults.is_empty():
					return _fail("\n".join(faults))
			if look:
				break  # --look: the sheets alone, for pictures
			if main.answer_buttons[answer - 1].disabled:
				continue  # an answer that costs more capital than there is cannot be given
			if main.answer_figures.fills != 1:
				return _fail("%s, answer %d: the sheet was filled %d times before the answer" % [name, answer, main.answer_figures.fills])
			var promised := _promised(answer)
			fault = await _give(d, answer, stated, promised)
			if fault == "":
				fault = _brexit_faults(name, answer, promised)
			if fault == "":
				# No later chance goes wrong, or most games would lose office before the year is out.
				_params({"look_ahead": true})
				fault = await _part_faults(name, answer, promised)
			# What the answer has just moved is read in its first month, so it is given again: the parts ran on for a year.
			if fault == "" and answer == 1 and (MOVES_LINE.has(name) or MOVES_SETTING.has(name)):
				fault = await _put(d, numbers[name], WINTER_SAVE_AT if early else SAVE_AT)
				if fault == "":
					fault = await _give(d, answer, stated, promised)
			if fault == "" and answer == 1 and MOVES_LINE.has(name):
				fault = await _line_faults(d)
			if fault == "" and answer == 1 and MOVES_SETTING.has(name):
				fault = await _setting_faults(name)
			if fault != "":
				return _fail(fault)
	if chosen.is_empty() and not look and not world:
		var left := await _no_deal_faults()
		if left != "":
			return _fail(left)
	DirAccess.remove_absolute(first_save)
	DirAccess.remove_absolute(last_save)
	if not dominated.is_empty():
		return _fail("an answer no better than another anywhere: " + "; ".join(dominated))
	if deals_seen == 0 and (chosen.is_empty() or chosen.has("deal_vote")):
		return _fail("no sheet showed the deal")
	if look:
		print("brexit_check --look: %d sheets" % questions.size())
		quit(0)
		return
	if answers_given < (40 if chosen.is_empty() else 20):
		return _fail("only %d answers were given" % answers_given)
	print("brexit_check: the exit clock's card as the model has it, with the whips' count; %d questions put, each sheet showing what comes whatever the answer and fitting 1366x768, no answer beaten everywhere, the model's odds shown, and %d answers taken, each one's party, capital, vote, exit day and chance in the report as the sheet promised, and %d answers' own parts in the report of the sheet's month as the sheet said them (%d with a chance gone wrong, told on a line of its own)" % [questions.size(), answers_given, parts_checked, went_wrong])
	quit(0)


## The statistic a question is about has a column where the answers part it by a thousandth or more, and
## none is given to a statistic that moves in steps ("" when so).
func _about_faults(name: String) -> String:
	var events: Dictionary = main.play["events"]
	var columns: Array = main.answer_figures.shown_rows.map(func(r): return str(r[0]).trim_prefix("-"))
	for row in events.get("stepped", []):
		if columns.has(str(row)):
			return "%s: the sheet has a column for %s" % [name, row]
	var about := str(events.get("about", {}).get(name, ""))
	if about == "":
		return ""
	if not main.rows.has(about):
		return "%s is about %s, which the board does not have" % [name, about]
	var none := float(main._answers_kept["none"].get(about, main.game.latest(about)))
	var parts: Array = main._answers_kept["rows"].get(about, []).map(func(v): return float(v) - none)
	var apart: bool = not parts.is_empty() and parts.max() - parts.min() >= absf(none) * 0.001
	if apart and not columns.has(about):
		return "%s is about %s, which its answers move from %s by %s, and has the columns %s" % [name, about, none, parts, columns]
	return ""


## Questions whose first answer moves a line of the Budget: the line, and what its card calls the cause
## where it is not the question.
const MOVES_LINE := {"events_defence_summit": ["procurement", ""], "events_steelworks": ["subsidies", ""], "events_pay_claim": ["public_pay", "Pay claims met"]}


## The card of the line an answer just moved gives the answer as one cause, by the question's name, and leaves
## nothing over: its months were a cause of their own beside it, each with the whole sum ("" when so).
func _line_faults(d: Dictionary) -> String:
	var line: Array = MOVES_LINE[str(d["name"])]
	main.report.dismiss()
	main.open_indicator(line[0])
	await _until(func() -> bool: return main.current_trace() != null and main.current_trace()._bars.size() > 0)
	var causes: Array = main.current_trace()._rows.find_children("*", "Button", true, false).map(func(b): return b.text)
	var cause: String = line[1] if line[1] != "" else str(d["label"])
	await _shot("line-" + str(d["name"]).trim_prefix("events_"))
	main.close_popup()
	if causes.count(cause) != 1 or causes.has("Other") or causes.any(func(words): return str(words).begins_with("Events ")):
		return "%s: the card of %s gives the causes %s" % [d["name"], line[0], causes]
	return ""


## Questions whose first answer moves a setting of the player's: the policy, its setting (kept in pence), and by how
## many pounds.
const MOVES_SETTING := {"events_universities": ["policy:tuition_fee_cap", "tuition_fee_cap", 285.0]}


## The policy's card has the setting where the answer put it ("" when so).
func _setting_faults(name: String) -> String:
	var moved: Array = MOVES_SETTING[name]
	var had: PackedFloat64Array = main.game.series(moved[1])
	main.report.dismiss()
	main.open_node(moved[0])
	await _open()
	await _shot("setting-" + name.trim_prefix("events_"))
	var boxes: Array = main.popup.find_children("*", "LineEdit", true, false).map(func(box: LineEdit) -> String: return box.text)
	main.close_popup()
	if absf((had[-1] - had[-2]) / 100.0 - moved[2]) > 0.5 or not boxes.has("£" + Format.grouped(had[-1] / 100.0)):
		return "%s: %s went from %s to %s, and its card says %s" % [name, moved[1], had[-2], had[-1], boxes]
	return ""


## The country leaves with no deal: the sheet put when exit day is close gives the months to it as the
## clock has them; the report of exit day calls its coming neither good nor bad; the card says what no
## deal moves, not what set it off; in the month payments to the EU stop the budget balance does not jump,
## and the Budget has the tariffs and what is spent in place of the payments; and why exports fell names its
## causes, not exports again ("" when so).
func _no_deal_faults() -> String:
	if not await _load(SAVE_AT):
		return "no deal: the save did not load"
	_params({"events_force_ending": 2})
	var close := false
	var guard := 0
	while int(main.game.latest("events_brexit_stage")) == 0 and guard < 12:
		guard += 1
		for d in main.unanswered_dilemmas():
			var name := str(d["name"])
			if name == "events_deadline":
				close = true
				if int(main.game.latest("events_months_left")) != 2 or not str(d["doc"]).begins_with("Exit day is two months away"):
					return "no deal: %d months before exit day the sheet says \"%s\"" % [main.game.latest("events_months_left"), d["doc"]]
			# The vote is put off, then the country leaves with no deal.
			main.answer_dilemma(name, 4 if name in ["events_deal_vote", "events_deadline"] else 1)
			await _settle()
		_close_question()
		await _run_month()
	if int(main.game.latest("events_brexit_stage")) != 2 or not close:
		return "no deal: Brexit stands at %s after %d months, the close of exit day asked %s" % [main.game.latest("events_brexit_stage"), guard, close]
	var tones := {}
	for line in _report_lines("Situations"):
		tones[str(line["name"])] = str(line["tone"])
	if tones.get("Exit day") != "plain" or tones.get("Left the EU with no deal") != "bad":
		return "no deal: the report of exit day has the situations %s" % tones
	main.open_situation("events_left_no_deal")
	await _open()
	var card = main.indicator_card()
	if card == null or not card.set_off_text.begins_with("Barriers to EU trade") or card._set_off_words() != "Moves":
		return "no deal: its card says %s %s" % [card._set_off_words() if card != null else "nothing", card.set_off_text if card != null else ""]
	await _shot("no-deal")
	main.close_popup()
	for i in 2:
		_answer_all()
		await _settle()
		await _run_month()
		# Payments stop the month after exit day, and the money goes on what the EU paid for here: the budget balance does
		# not jump, and the report names no saving. Where it has the balance, the tariffs are under it.
		if i == 1:
			var told: Array = _report_lines("Most affected").map(func(line): return str(line["name"]))
			var at := told.find("Budget balance")
			if told.has("Payments to the EU end") or not main.report.visible:
				return "no deal: the money for the EU is spent at home and the report says %s" % [told]
			if at >= 0 and told.find("Tariffs on imports begin") != at + 1:
				return "no deal: tariffs are paid and the report says %s" % [told]
			var better := 12.0 * (float(main.latest_value("budget_balance")) - float(main.previous_value("budget_balance"))) / 1e11
			if better > 3.0:
				return "no deal: the budget balance is £%.1fbn a year better the month after" % better
			await _shot("payments-end")
			# The Budget has them as a line of its revenue, which was not there before.
			main.report.dismiss()
			main._dialog.close()  # election night, where one was called
			main.open_overlay("budget")
			await _settle()
			var tariffs: Array = main.budget._lines.filter(func(line): return str(line["name"]) == "customs_duties")
			if tariffs.size() != 1 or not tariffs[0]["button"].visible or str(tariffs[0]["button"].text) != "Tariffs on imports" \
					or not str(tariffs[0]["cells"][0].text).begins_with("£"):
				return "no deal: the Budget has no line of tariffs on imports"
			# And what is spent in place of the payments, as a line of its spending.
			var promises: Array = main.budget._lines.filter(func(line): return str(line["name"]) == "events_promises")
			if promises.size() != 1 or not promises[0]["button"].visible or int(promises[0]["sign"]) != -1 \
					or str(promises[0]["button"].text) != "Farms, science and regions after no deal" or not str(promises[0]["cells"][0].text).begins_with("£"):
				return "no deal: the Budget has no line of what is spent in place of the payments to the EU"
			await _shot("budget-tariffs")
			main.close_overlay()
			await _settle()
	for d in main.unanswered_dilemmas():
		if str(d["name"]) == "events_repair_talks" and str(d["doc"]).contains("months after"):
			return "no deal: two months after exit day the sheet says \"%s\"" % d["doc"]  # it can wait: no count of months
	_close_question()
	main.report.dismiss()
	# The Brexit Secretary's department closed with the exit: no post, no minister, nothing to fill.
	var closed: Array = main._cabinet["posts"].filter(func(p): return bool(p["closed"]))
	main.open_overlay("cabinet")
	await _settle()
	if closed.size() != 1 or str(closed[0]["key"]) != "brexit_secretary" or int(closed[0]["holder"]) != 0 \
			or main.cabinet_panel.find_child("post_brexit_secretary", true, false) != null \
			or main.cabinet_panel.find_child("post_chancellor", true, false) == null \
			or main.strip.flag_text("cabinet_empty_brexit_secretary") != "":
		return "no deal: after exit day the Brexit Secretary's post stands: %s" % [closed]
	main.close_overlay()
	await _settle()
	# What each figure moved for: not itself again, nor a goal nobody set.
	var not_causes := {"exports": "your decisions apart", "house_prices": "target"}
	for row: String in not_causes:
		main.open_indicator(row)
		await _until(func() -> bool: return main.current_trace() != null and main.current_trace()._bars.size() > 0)
		var causes: Array = _words(main.current_trace()._rows)
		causes.append_array(main.current_trace()._rows.find_children("*", "Button", true, false).map(func(b): return b.text))
		if causes.any(func(words): return str(words).contains(not_causes[row])):
			return "no deal: %s moved because of %s" % [row, causes]
		await _shot("no-deal-" + row)
		main.close_popup()
	return ""


## The report under the answer: the vote on the deal with the majority the sheet counted, exit day
## where it moved, and when a referendum called is held ("" when so).
func _brexit_faults(name: String, answer: int, promised: Dictionary) -> String:
	var counted := str(promised.get("Majority for the deal", ""))
	if name == "events_deal_vote" and answer != 4:  # 4 is the delay
		var said := ""
		for w in main.play.get("events", {}).get("vote", []):
			if under.has(str(w)):
				said = str(under[w])
		if said == "" or (counted != "" and said != counted) or (counted == "" and not Format.is_nought(said)):
			return "%s, answer %d: the sheet counted %s, the report shows %s" % [name, answer, counted, under]
	if main.game.latest("events_fell"):
		return ""
	if str(promised.get("Exit day moves", "")) != "" and not under.has("Exit day"):
		return "%s, answer %d: the sheet moved exit day %s, the report does not say: %s" % [name, answer, promised["Exit day moves"], under]
	if str(promised.get("Brexit stopped", "")) != "" and not under.has("Second referendum"):
		return "%s, answer %d: a referendum was called and the report does not say when: %s" % [name, answer, under]
	return ""


## The exit clock: its situation is on, and its card's figures are the model's ("" when so).
func _clock_faults() -> String:
	if main.game.latest("events_exit_clock") != true:
		return "the exit clock is not on in month %d" % int(main.game.steps_done())
	# A player closes election night before the months run; so does the check.
	if _is_up(main._dialog):
		main._dialog.close()
		await _settle()
	main.whip_count_shown = null  # the card builds its own
	main.deal_view_shown = null
	main.open_situation("events_exit_clock")
	await _settle()
	# The month of exit day heads the card, with the months to it: no "Now" before the day.
	var card: Control = main.indicator_card()
	var left := int(main.game.latest("events_months_left"))
	var head := [main.fmt.month_name(int(main.game.latest("events_exit_month"))), "in %d months" % left if left > 1 else ("next month" if left == 1 else "this month")]
	if [card._figure.text, card._change.text] != head or Palette.verdict_of(card._figure) != "":
		return "the exit clock's card is headed %s %s, the model has %s" % [card._figure.text, card._change.text, head]
	var want := PackedStringArray([
		"Majority for the deal " + Format.signed(roundf(float(main.game.latest("events_majority_now"))), 0),
		# The partners' support, out of 100.
		"Partners' support %d of 100" % roundi(float(main.game.latest("events_partner_trust")))])
	if PackedStringArray(main.situation_figures_shown) != want:
		return "the exit clock's card shows %s, the model has %s" % [main.situation_figures_shown, want]
	# The whips' count under the figures, summing to the majority shown.
	var whip_fault := _whip_faults(main.whip_count_shown.get_parent() if main.whip_count_shown != null else null, "the exit clock")
	if whip_fault != "":
		return whip_fault
	if main.whip_count_shown.ayes - main.whip_count_shown.noes != roundi(float(main.game.latest("events_majority_now"))):
		return "the exit clock's whips' count gives %d, its majority is %s" % [main.whip_count_shown.ayes - main.whip_count_shown.noes, main.game.latest("events_majority_now")]
	var deal_fault := _deal_faults(main.deal_view_shown.get_parent() if main.deal_view_shown != null else null, "the exit clock")
	if deal_fault != "":
		return deal_fault
	await _shot("clock")
	main.close_popup()
	await _settle()
	return ""


## The whips' count inside `holder`: on screen, a row for each wing or party with
## seats, each row's figures the model's, and the rows summing to the totals ("" when so).
func _whip_faults(holder: Node, tag: String) -> String:
	var count: Control = main.whip_count_shown
	if holder == null or count == null or not is_instance_valid(count) or not holder.is_ancestor_of(count) and holder != count.get_parent():
		return "%s: no whips' count is shown" % tag
	if not count.is_visible_in_tree():
		return "%s: the whips' count is hidden" % tag
	var spec: Dictionary = main._whips()
	var seats: Dictionary = main.game.cells(str(spec["seats"]))
	var ayes: Dictionary = main.game.cells(str(spec["ayes"]))
	var noes: Dictionary = main.game.cells(str(spec["noes"]))
	var labels: PackedStringArray = seats.get("labels", PackedStringArray())
	var want := []
	for i in (seats["values"] as PackedFloat64Array).size():
		if float(seats["values"][i]) > 0.0:
			want.append([labels[i], roundi(float(ayes["values"][i])), roundi(float(noes["values"][i]))])
	var shown := []
	var sum_for := 0
	var sum_against := 0
	for row in count.shown:
		shown.append([str(row[0]), int(row[1]), int(row[2])])
		sum_for += int(row[1])
		sum_against += int(row[2])
	if str(shown) != str(want):
		return "%s: the whips' count shows %s, the model has %s" % [tag, shown, want]
	if sum_for != count.ayes or sum_against != count.noes:
		return "%s: the whips' rows sum to %d and %d, the totals say %d and %d" % [tag, sum_for, sum_against, count.ayes, count.noes]
	var totals := count.find_child("whip_totals", true, false) as Label
	if totals == null or totals.text != "For %d · Against %d" % [count.ayes, count.noes]:
		return "%s: the whips' totals read %s" % [tag, totals.text if totals != null else "nothing"]
	return ""


## The deal inside `holder`: a row on screen for each of its four parts with the model's
## place, the EU's and the votes lost, and the two gauges with the model's figures, all of it within
## the holder's width ("" when so; `_fits` holds a sheet to the window without a scroll).
func _deal_faults(holder: Node, tag: String) -> String:
	var view: Control = main.deal_view_shown
	if holder == null or view == null or not is_instance_valid(view) or not holder.is_ancestor_of(view):
		return "%s: the deal is not shown" % tag
	if not view.is_visible_in_tree():
		return "%s: the deal is hidden" % tag
	var spec: Dictionary = main._deal()
	var asked: Dictionary = main.game.cells(str(spec["asked"]))
	var text: Dictionary = main.game.cells(str(spec["text"]))
	var against: Dictionary = main.game.cells(str(spec["against"]))
	var want := []
	for i in (asked["values"] as PackedFloat64Array).size():
		want.append([str(asked["labels"][i]), "%.3f" % asked["values"][i], "%.3f" % text["values"][i], roundi(against["values"][i])])
	var shown := []
	for row in view.shown:
		if str(row[1]) == "":
			return "%s: the deal's %s says nothing" % [tag, row[0]]
		shown.append([str(row[0]), "%.3f" % row[2], "%.3f" % row[3], int(row[4])])
	if want.size() != 4 or str(shown) != str(want):
		return "%s: the deal shows %s, the model has %s" % [tag, shown, want]
	var accept := "%d of 100" % roundi(float(main.game.latest(str(spec["accept"]))))
	var gdp := Format.percent_change(float(main.game.latest(str(spec["gdp"]))), 1)
	if view.accept_shown != accept or view.gdp_shown != gdp:
		return "%s: the gauges read %s and %s, the model %s and %s" % [tag, view.accept_shown, view.gdp_shown, accept, gdp]
	var room := (holder as Control).get_global_rect().grow(0.5)
	for node in ["deal_parts", "eu_gauge", "gdp_gauge"]:
		var piece := view.find_child(node, true, false) as Control
		if piece == null or not piece.is_visible_in_tree() or piece.size.y < 12.0:
			return "%s: the deal has no %s" % [tag, node]
		var at := piece.get_global_rect()
		if at.position.x < room.position.x or at.end.x > room.end.x:
			return "%s: the deal's %s runs out of its card: %s in %s" % [tag, node, at, room]
	return ""
