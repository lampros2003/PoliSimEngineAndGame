extends SceneTree
## Stage S43.3: Brexit and the dated questions of 2017 to 2019 through the interface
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
## Stage S43.4: the clock's card and the sheet of the vote on the deal show the whips' count, wing by
## wing and party by party, as the model counts it; its majority is the clock's and the sheet's.
## Stage S43.8: the clock's card shows the partners' support too; the supply terms, the building
## safety bill and the questions that come from the model's state (the NHS winter, rail strikes) are
## put as the others are, and their sheets show the partners' support each answer moves.
## Stage S43.9: the world's questions ([play.world] `questions`) are put only with the world's shocks
## on, which are off in every 2017 scenario: --world opens the game again with them on.

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")

var main: Control
var shots := ""
## With --look, each question's sheet is put and photographed, and no answer is taken.
var look := false
## With --questions=a,b, only those questions (without "events_") are put; all of them without it.
var chosen := PackedStringArray()
## Stage S43.9: with --world the game is opened again with the world's shocks on (`world_events` 1).
var world := false
## Stage S39 pass 2: the answers whose chance went wrong in play, told in the report.
var went_wrong := 0
## Stage S51: the sheets on which the deal's parts, gauges and count were read.
var deals_seen := 0
## The month the save is made in: September 2018, over a year after the election (the Commons can bring the government down) and between rounds of the talks.
const SAVE_AT := 16
## Stage S52: the waiting list passes its line in the first winter now, as in January 2018, so the winter
## question comes by itself before SAVE_AT, and for Labour the rail strikes do. They are forced from a
## save made before that winter.
const WINTER_SAVE_AT := 5


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
		if arg == "--look":
			look = true
		if arg.begins_with("--questions="):
			chosen = arg.substr(12).split(",", false)
		if arg == "--world":
			world = true
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.content_scale_factor = 1.0
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	# Stage S43.5: the window is 1366x768 headless too, set after the first frames (a window made
	# headless is 64 across until then). A sheet took its width from that window, so the check measured
	# a card narrower and longer than the game shows, and took the scroll that kept it inside for a fit.
	root.size = Vector2i(1366, 768)
	await _settle()
	if main.failed or not main.started:
		return _fail("the game did not start")
	if world:
		main.start(main.scenario_path, PackedStringArray(), "", main.NO_SEED, {"world_events": 1})
		await _settle()
	main.open_first_month()
	await _settle()
	var questions: Array = main.dilemmas.filter(func(d): return str(d["name"]).begins_with("events_"))
	# Stage S43.9: the world's questions never come while its shocks are off.
	var world_play: Dictionary = main.play.get("world", {})
	if world_play.has("row") and main.game.latest(str(world_play["row"])) != world:
		return _fail("the world's shocks are %s, asked for %s" % [main.game.latest(str(world_play["row"])), world])
	var off_deck: Array = [] if world else world_play.get("questions", [])
	var deck := questions.size()
	var numbers := {}  # events_force numbers the whole deck in its order
	for k in questions.size():
		numbers[str(questions[k]["name"])] = k + 1
	if deck < 19:  # stage S43.4: the plan for the future is the Brexit aim now, not a question
		return _fail("the game has %d questions of the Brexit deck" % deck)
	if not chosen.is_empty():
		questions = questions.filter(func(d): return chosen.has(str(d["name"]).trim_prefix("events_")))
	questions = questions.filter(func(d): return str(d["name"]) not in off_deck)
	# Past the election and the first round of the talks, every question answered with its first answer.
	var first_save := ProjectSettings.globalize_path("user://brexit_check_winter.psave")
	while int(main.game.steps_done()) < SAVE_AT:
		if int(main.game.steps_done()) == WINTER_SAVE_AT:
			_answer_all("")
			await _until(func() -> bool: return not main.game.is_busy(), 30.0)
			main.save_path = first_save
			main.save_game()
		_answer_all("")
		await _until(func() -> bool: return not main.game.is_busy(), 30.0)
		main.advance(1)
		await _settle()
		main.report.dismiss()
	_answer_all("")
	await _settle()
	var clock: String = await _clock_faults()
	if clock != "":
		return _fail(clock)
	var last_save := ProjectSettings.globalize_path("user://brexit_check.psave")
	main.save_path = last_save
	main.save_game()
	var answers_given := 0
	var parts_checked := 0
	var dominated := PackedStringArray()
	for i in questions.size():
		var d: Dictionary = questions[i]
		var name := str(d["name"])
		var options: Array = d["options"]
		var early := name in ["events_winter", "events_rail_strikes"]
		main.save_path = first_save if early else last_save
		for answer in range(1, options.size() + 1):
			if not await _load(WINTER_SAVE_AT if early else SAVE_AT):
				return _fail("%s: the save did not load" % name)
			_params({"events_force": numbers[name]})
			await _until(func() -> bool: return not main.game.is_busy(), 30.0)
			main.advance(1)
			await _settle()
			main.report.dismiss()
			_params({"events_force": 0})
			if not main.unanswered_dilemmas().any(func(q): return str(q["name"]) == name):
				return _fail("%s was not put when forced (month %d, waiting %s, force %s)" % [name, int(main.game.steps_done()), main.unanswered_dilemmas().map(func(q): return str(q["name"])), [main.game.latest(name + "_weight"), main.game.latest(name + "_starts"), main.game.latest("events_fire"), main.game.latest("events_cabinet_row_open"), main.game.latest("events_cabinet_row_choice")]])
			_answer_all(name)
			await _settle()
			main.whip_count_shown = null  # stage S43.4: the sheet builds its own
			main.deal_view_shown = null
			main.ask_dilemma()
			await _settle()
			if main.dilemma_title() != str(d.get("label", name)):
				return _fail("%s: the sheet put is %s" % [name, main.dilemma_title()])
			if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
				return _fail("%s: the answers' figures did not come" % name)
			await _settle()
			# Stage S43.8: a sheet can measure a second time after it first settles (seen on a slow
			# machine). The check waits for that, and reads both tables from the one measurement.
			if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
				return _fail("%s: the answers' figures did not come" % name)
			var shown: Dictionary = main.answer_figures.shown
			var judged: Dictionary = main.answer_figures.judged
			# Stage S43.10: one sheet, one measurement. A second fill came from a request made twice
			# and could change the columns, or the figures kept for the report, after they were read.
			if main.answer_figures.fills != 1:
				return _fail("%s: the sheet was filled %d times" % [name, main.answer_figures.fills])
			# The figures the model states, as the sheet shows them.
			var stated: Array = main._event_answers(name, options.size())
			for column in stated:
				var label := str(column["label"])
				var texts := PackedStringArray(column["texts"])
				# An answer that leaves the figure alone shows nothing; stage S39 pass 2: an answer
				# with no chance too.
				for k in texts.size():
					# Stage S51: a level ("EU accepts") of nought is shown.
					if false if column.get("level", false) else (float(column["d"][k]) == 0.0) if column.get("chance", false) else Format.is_nought(texts[k]):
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
			if main.dilemma_dialog.find_child("whatever", true, false) == null or str(main.answer_figures.whatever.get(main.politics.approval_word(), main.answer_figures.whatever.get("Approval", ""))) == "":
				return _fail("%s: the sheet has no \"Regardless\" row with Approval" % name)
			# Stage S51: the sheets of the final text and of the vote show the deal and the whips' count.
			if main._deal().get("questions", []).has(name):
				var deal_fault := _deal_faults(main.dilemma_dialog, name)
				if deal_fault == "":
					deal_fault = _whip_faults(main.dilemma_dialog, name)
				if deal_fault != "":
					return _fail(deal_fault)
				deals_seen += 1
			if answer == 1:
				dominated.append_array(_dominated(name, options, judged, shown))
				await _shot("q-" + name.trim_prefix("events_"))
				var faults := await _fits(main.dilemma_dialog.card, name)
				if not faults.is_empty():
					return _fail("\n".join(faults))
			if look:
				break  # --look: the sheets alone, for pictures
			var promised := {}
			for label in shown:
				promised[label] = str(shown[label][answer - 1])
			var button: Button = main.answer_buttons[answer - 1]
			if button.disabled:
				continue  # an answer that costs more capital than there is cannot be given
			if main.answer_figures.fills != 1:
				return _fail("%s, answer %d: the sheet was filled %d times before the answer" % [name, answer, main.answer_figures.fills])
			main.answer_dilemma(name, answer)
			await _settle()
			_answer_all("")
			await _until(func() -> bool: return not main.game.is_busy(), 30.0)
			main.advance(1)
			await _settle()
			answers_given += 1
			# The report under the answer: the figures promised, as the model has them.
			var lines := _report_lines("Your decisions")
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
				elif label == str(main.entries.get(name + "_chance_1", {}).get("label", "")):
					# Stage S39 pass 2: an answer with no chance shows an empty cell.
					if want != "" and not under.values().has(want + " chance"):
						return _fail("%s, answer %d: the odds offered were %s, the report shows %s" % [name, answer, want, under])
			# Stage S43.3: the vote on the deal, with the majority the sheet counted; exit day where it moved.
			var counted := str(promised.get("Majority for the deal", ""))
			if name == "events_deal_vote" and answer != 4:  # stage S51: 4 is the delay
				var words: Array = main.play.get("events", {}).get("vote", [])
				var said := ""
				for w in words:
					if under.has(str(w)):
						said = str(under[w])
				if said == "" or (counted != "" and said != counted) or (counted == "" and not Format.is_nought(said)):
					return _fail("%s, answer %d: the sheet counted %s, the report shows %s" % [name, answer, counted, under])
			if str(promised.get("Exit day moves", "")) != "" and not main.game.latest("events_fell") and not under.has("Exit day"):
				return _fail("%s, answer %d: the sheet moved exit day %s, the report does not say: %s" % [name, answer, promised["Exit day moves"], under])
			if str(promised.get("Brexit stopped", "")) != "" and not main.game.latest("events_fell") and not under.has("Second referendum"):
				return _fail("%s, answer %d: a referendum was called and the report does not say when: %s" % [name, answer, under])
			if promised.has("Political capital"):
				var want := str(promised["Political capital"]).get_slice("\n", 0)
				var found := str(under.get("Political capital", ""))
				if Format.is_nought(want) != (found == "") or (found != "" and found != want):
					return _fail("%s, answer %d: the sheet promised capital %s, the report shows %s" % [name, answer, want, found])
				# Stage S40: and the capital's own account names what answers cost ("Lost 10.2" said nothing of it).
				var account := _report_lines("Political capital")
				# Stage S43.3: in the new Parliament's first year the capital can stand at its most
				# whatever is spent; then it did not move and the report has no account to give.
				var held: PackedFloat64Array = main.game.series(str(main.catalogue.get("capital", "")))
				var still := held.size() >= 2 and absf(held[-1] - held[-2]) < 0.05
				if not Format.is_nought(want) and not (account.is_empty() and still) and (account.is_empty() or not str(account[0]["name"]).contains("your decision ")):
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
			var at_lines := _report_lines("Your decisions")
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
				var columns := PackedStringArray()
				for label in judged:
					columns.append("%s %s/%s" % [label, shown[label][a], shown[label][b]])
				out.append("%s: %s beats %s (%s)" % [name, str(options[a].get("label", a)), str(options[b].get("label", b)), ", ".join(columns)])
	return out


## Stage S43.3: the exit clock: its situation is on, and its card's figures are the model's ("" when so).
func _clock_faults() -> String:
	if main.game.latest("events_exit_clock") != true:
		return "the exit clock is not on in month %d" % int(main.game.steps_done())
	# Stage S43.3: a player closes election night before the months run; so does the check.
	if main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
		main._dialog.close()
		await _settle()
	main.whip_count_shown = null  # stage S43.4: the card builds its own
	main.deal_view_shown = null
	main.open_situation("events_exit_clock")
	await _settle()
	var want := PackedStringArray([
		"Exit day " + main.fmt.month_name(int(main.game.latest("events_exit_month"))),
		"Months to go " + Format.grouped(float(main.game.latest("events_months_left"))),
		"Majority for the deal " + Format.signed(roundf(float(main.game.latest("events_majority_now"))), 0),
		# Stage S43.8: the partners' support, out of 100.
		"Partners' support %d of 100" % roundi(float(main.game.latest("events_partner_trust")))])
	if PackedStringArray(main.situation_figures_shown) != want:
		return "the exit clock's card shows %s, the model has %s" % [main.situation_figures_shown, want]
	# Stage S43.4: the whips' count under the figures, summing to the majority shown.
	var whip_fault := _whip_faults(main.whip_count_shown.get_parent() if main.whip_count_shown != null else null, "the exit clock")
	if whip_fault != "":
		return whip_fault
	if main.whip_count_shown.ayes - main.whip_count_shown.noes != roundi(float(main.game.latest("events_majority_now"))):
		return "the exit clock's whips' count gives %d, its majority is %s" % [main.whip_count_shown.ayes - main.whip_count_shown.noes, main.game.latest("events_majority_now")]
	var deal_fault := _deal_faults(main.deal_view_shown.get_parent() if main.deal_view_shown != null else null, "the exit clock")  # stage S51
	if deal_fault != "":
		return deal_fault
	await _shot("clock")
	main.close_popup()
	await _settle()
	return ""


## Stage S43.4: the whips' count inside `holder`: on screen, a row for each wing or party with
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


## Stage S51: the deal inside `holder`: a row on screen for each of its four parts with the model's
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
		push_error("brexit_check: " + error)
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
	# Stage S43.5: the card stays inside the window by scrolling its body, so the test above held while
	# the answers' figures stood below the fold. The whole body must be in view: nothing to scroll.
	for s in card.find_children("*", "ScrollContainer", true, false):
		var scroll := s as ScrollContainer
		var bar := scroll.get_v_scroll_bar()
		if scroll.is_visible_in_tree() and bar.max_value > scroll.size.y + 0.5:
			out.append("%s: the sheet scrolls: its body is %.0f px, %.0f px in view" % [tag, bar.max_value, scroll.size.y])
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
	push_error("brexit_check: " + message)
	print("brexit_check FAILED: " + message)
	quit(1)
