extends "res://tests/check.gd"
## What the checks of the decks' questions share (events_check, brexit_check): a question put by
## the model's own `events_force` from a save, its sheet held to the figures the model states, an
## answer given, and the month's report held to what the sheet promised.

## The answers given, the answers' own parts read, and the answers whose chance went wrong in play.
var answers_given := 0
var parts_checked := 0
var went_wrong := 0
## The answers' parts read in a term with a bill of the same months.
var bills_beside := 0
## How many of them were read again a month after the sheet's.
var runs_past := 0
## The answers another beats, by question.
var dominated := PackedStringArray()
## Whether the capital can stand at its most whatever an answer costs: then a month may have no
## account of it to give.
var capital_can_stand := false
## The report's lines under the last answer given: each one's name to its figure.
var under := {}


## Answers every question waiting with its first answer but `keep`, with no sheet left open.
func _answer_all(keep := "") -> void:
	super(keep)
	_close_question()


func _close_question() -> void:
	if _is_up(main.dilemma_dialog):
		main.dilemma_dialog.close()


## Loads the save, with nothing open over the board.
func _load(at: int) -> bool:
	var ok: bool = await super(at)
	main.report.dismiss()
	_close_question()
	return ok


## Every question answered, and the next month run.
func _next_month() -> void:
	_answer_all()
	await _run_month()


func _run_month() -> void:
	await _until(func() -> bool: return not main.game.is_busy())
	main.advance(1)
	await _settle()


## The question `d`, number `number` in the deck, put from the save of month `at` and measured
## ("" when so).
func _put(d: Dictionary, number: int, at: int) -> String:
	var name := str(d["name"])
	if not await _load(at):
		return "%s: the save did not load" % name
	_params({"events_force": number})
	await _run_month()
	main.report.dismiss()
	_params({"events_force": 0})
	var waiting: Array = main.unanswered_dilemmas().map(func(q): return str(q["name"]))
	if not waiting.has(name):
		return "%s was not put when forced (month %d, waiting %s, force %s)" % [name, int(main.game.steps_done()), waiting, [name + "_weight", name + "_starts", "events_fire", "events_cabinet_row_open", "events_cabinet_row_choice"].map(func(row): return main.game.latest(row))]
	_answer_all(name)
	await _settle()
	main.whip_count_shown = null  # the sheet builds its own
	main.deal_view_shown = null
	main.ask_dilemma()
	await _settle()
	if main.dilemma_title() != str(d.get("label", name)):
		return "%s: the sheet put is %s" % [name, main.dilemma_title()]
	# A sheet can measure a second time after it first settles (seen on a slow machine).
	for i in 2:
		if not await _until(func() -> bool: return main.answer_figures != null and not main.answer_figures.measuring, 60.0):
			return "%s: the answers' figures did not come" % name
		await _settle()
	# One sheet, one measurement: a second fill could change the figures after they were read.
	if main.answer_figures.fills != 1:
		return "%s: the sheet was filled %d times" % [name, main.answer_figures.fills]
	return ""


## Questions whose answers work over months in which others come: the sheet looks past those, so approval differs.
const PARTED := ["events_conference", "events_defence_summit", "events_contractor"]


## What is wrong with the figures on the sheet, against the columns the model has `stated`.
func _sheet_faults(name: String, stated: Array) -> String:
	var shown: Dictionary = main.answer_figures.shown
	if name in PARTED and not _parted("Approval"):
		return "%s: approval reads %s for its answers" % [name, shown.get("Approval")]
	for column in stated:
		var label := str(column["label"])
		var texts := PackedStringArray(column["texts"])
		# An answer that leaves the figure alone, or has no chance, shows nothing; a level
		# ("EU accepts") of nought is shown.
		for k in texts.size():
			if column.get("level", false):
				continue
			if (float(column["d"][k]) == 0.0) if column.get("chance", false) else Format.is_nought(texts[k]):
				texts[k] = ""
		# Prices or GDP in the end give way to the Budget balance, where an answer is better than another in it alone.
		if label == main.answer_figures.yielded and column.get("yields", false):
			if shown.has(label) or main.answer_figures.paths.size() < 2:
				return "%s: the column %s gave way to no figure" % [name, label]
			continue
		if not shown.has(label) or PackedStringArray(shown[label]) != texts:
			return "%s: the column %s reads %s, the model states %s" % [name, label, shown.get(label), texts]
		# The vote a pledge missed costs is in points of approval, "pts" as everywhere.
		if label.ends_with("at the election") and Array(texts).any(func(t): return t != "" and not str(t).ends_with(" pts")):
			return "%s: the column %s reads %s" % [name, label, texts]
		# A score says what it is out of, as the deal's own gauge does.
		if label == "EU accepts" and Array(texts).any(func(t): return not str(t).ends_with(" of 100")):
			return "%s: the column %s reads %s" % [name, label, texts]
	# A column that reads the same for every answer tells nothing of the choice (approval stands whatever, and so do
	# the vote's majority, the odds and what the answers cost).
	for column in main.answer_figures.shown_rows.slice(1):
		var kept: Array = [_chance_label(name), str(main.entries.get(name + "_majority_1", {}).get("label", ""))]
		if str(column[0]) != "capital_earned" and not kept.has(str(column[1])) and Array(column[3]).all(func(t): return t == column[3][0]):
			return "%s: the column %s reads %s for every answer" % [name, column[1], column[3][0]]
	if main.game.latest(name + "_chance_1") != null:
		var label := _chance_label(name)
		# Odds of nought for every answer (a vote of confidence with a majority) have no column.
		var none := range(1, main.answer_figures.answers.size() + 1).all(func(k): return is_zero_approx(float(main.game.latest("%s_chance_%d" % [name, k]))))
		if shown.has(label) == none:
			return "%s: a column of the odds %s, though they are %s" % [name, shown.has(label), "all nought" if none else "not nought"]
		for k in 0 if none else shown[label].size():
			var chance := float(main.game.latest("%s_chance_%d" % [name, k + 1]))
			var odds := "%d%%" % roundi(chance * 100.0) if chance != 0.0 else ""
			if str(shown[label][k]) != odds:
				return "%s: answer %d shows %s, the model's odds are %s" % [name, k + 1, shown[label][k], odds]
	var whatever: Dictionary = main.answer_figures.whatever
	if main.dilemma_dialog.find_child("whatever", true, false) == null or str(whatever.get(main.politics.approval_word(), whatever.get("Approval", ""))) == "":
		return "%s: the sheet has no \"Regardless\" row with Approval" % name
	return ""


func _chance_label(name: String) -> String:
	return str(main.entries.get(name + "_chance_1", {}).get("label", ""))


## The figures the sheet shows for `answer`, by column.
func _promised(answer: int) -> Dictionary:
	var out := {}
	for label in main.answer_figures.shown:
		out[label] = str(main.answer_figures.shown[label][answer - 1])
	return out


## Gives the answer, runs the month and reads the report: the lines under the answer (into
## `under`), and the figures the sheet `promised` among them ("" when so).
func _give(d: Dictionary, answer: int, stated: Array, promised: Dictionary) -> String:
	var name := str(d["name"])
	main.answer_dilemma(name, answer)
	await _settle()
	await _next_month()
	answers_given += 1
	var key := "answer:%s:%d" % [name, answer]
	var lines := _report_lines("Your decisions")
	var at := -1
	for j in lines.size():
		if str(lines[j]["key"]) == key and str(lines[j]["text"]).begins_with(str(d.get("label", name))):
			at = j
	if at < 0:
		return "%s: the report does not name answer %d: %s" % [name, answer, lines.map(func(l): return str(l["text"]))]
	under = _lines_under(lines, at)
	for column in stated:
		var label := str(column["label"])
		var want := str(promised.get(label, ""))  # a column that gave way promised nothing
		if label in ["Party", "Partners"] or label.ends_with("oyalty"):
			var found := ""
			for line_name in under:
				if label == line_name or (label.ends_with("oyalty") and str(line_name).ends_with(" loyalty") \
						and (label == "Loyalty" or str(line_name).ends_with(label.get_slice(" ", 0) + " loyalty"))):
					found = under[line_name]
			if not _same_figure(want, found):
				return "%s, answer %d: the sheet promised %s %s, the report shows %s (%s)" % [name, answer, label, want, found, under]
		elif (label.begins_with("Chance") or label == _chance_label(name)) and want != "" and not under.values().has(want + " chance"):
			return "%s, answer %d: the odds offered were %s, the report shows %s" % [name, answer, want, under]
	if promised.has("Political capital"):
		var want := str(promised["Political capital"]).get_slice("\n", 0)
		var found := str(under.get("Political capital", ""))
		if not _same_figure(want, found):
			return "%s, answer %d: the sheet promised capital %s, the report shows %s" % [name, answer, want, found]
		# The capital's own account names what answers cost.
		var account := _report_lines("Political capital")
		var held: PackedFloat64Array = main.game.series(str(main.catalogue.get("capital", "")))
		var still := capital_can_stand and held.size() >= 2 and absf(held[-1] - held[-2]) < 0.05
		if not Format.is_nought(want) and not (account.is_empty() and still) and (account.is_empty() or not str(account[0]["name"]).contains("your decision ")):
			return "%s, answer %d: the capital's account does not name the answer's %s: %s" % [name, answer, want, account.map(func(l): return str(l["text"]))]
	return ""


## The report's lines under the answer at `at`: each one's name to its figure.
static func _lines_under(lines: Array, at: int) -> Dictionary:
	var out := {}
	for j in range(at + 1, lines.size()):
		if str(lines[j]["key"]) != str(lines[at]["key"]):
			break
		out[str(lines[j]["name"])] = str(lines[j]["figure"])
	return out


## Whether the report shows the figure the sheet promised: nought is not shown.
static func _same_figure(want: String, found: String) -> bool:
	return found == "" if Format.is_nought(want) else found == want


## Runs on through the months the sheet's figures are read in: the report of each shows the answer's own part of
## those read in it as the sheet said it, and a chance that went wrong on a line of its own with the first ("" when so).
func _part_faults(name: String, answer: int, promised: Dictionary) -> String:
	var part: Dictionary = {} if main._answer_parts.is_empty() else main._answer_parts[-1].duplicate(true)
	if str(part.get("name", "")) != name:
		return "%s, answer %d: the answer's part was not kept for the report" % [name, answer]
	var step := int(part["step"])
	var months: Array = []
	for row in part["rows"]:
		var at := step + int(part["rows"][row]["at"])
		if not months.has(at):
			months.append(at)
	months.sort()
	if months[-1] != int(part["at"]):
		return "%s, answer %d: its last month is %d, its figures' are %s" % [name, answer, part["at"], months]
	# A bill of the same months is no part of the answer: every fourth answer has one put after it.
	var with_bill := parts_checked % 4 == 3 and int(part["at"]) > step + 1
	var billed := false
	for at in months:
		while int(main.game.steps_done()) < at:
			main.report.dismiss()
			if with_bill and not billed and int(main.game.steps_done()) > step:
				billed = main.game.set_lever("basic_rate", 0.25) == ""
			var before := int(main.game.steps_done())
			await _next_month()
			if main.lost:
				return ""  # office was lost before the sheet's last month: there is no more to read
			if int(main.game.steps_done()) == before:
				return "%s, answer %d: month %d did not run (%s)" % [name, answer, before + 1, main.failed]
		if not main._answer_parts.any(func(p): return str(p["name"]) == name and int(p["step"]) == step):
			return ""  # the question came again and was answered again: the later answer's sheet counts from there
		var fault := _month_part_faults(name, answer, promised, part, at, at == months[0])
		if fault != "":
			return fault
		# A run that went on past the month tells the same; one that began after it tells nothing.
		if parts_checked % 8 == 1 and at == months[-1] and main._went_wrong(name, step).is_empty():
			var said := func(since: int) -> Array: return main.answer_part_lines(part, since).map(func(line): return str(line["text"]))
			var here: Array = said.call(at - 1)
			await _next_month()
			if said.call(at - 1) != here or said.call(at) != []:
				return "%s, answer %d: a run past its month says %s, then %s, for %s" % [name, answer, said.call(at - 1), said.call(at), here]
			runs_past += int(not here.is_empty())
	parts_checked += 1
	bills_beside += int(billed)
	return ""


## The same in the report of one month, `at` steps done.
func _month_part_faults(name: String, answer: int, promised: Dictionary, part: Dictionary, at: int, first: bool) -> String:
	var wanted := {}
	for row in part["rows"]:
		if int(part["step"]) + int(part["rows"][row]["at"]) == at:
			var label := str(part["rows"][row]["label"])
			wanted[label] = str(promised.get(label, "")).get_slice("\n", 0)
	if not main.report.visible:
		if wanted.values().all(func(said): return said == ""):
			return ""  # the answer did nothing to what is read in this month
		return "%s, answer %d: the report of month %d, which its sheet reads for %s, did not open" % [name, answer, at, wanted]
	var key := "answer:%s:%d" % [name, answer]
	var lines := _report_lines("Your decisions").filter(func(line): return str(line["key"]) == key)
	var outcomes: Array = main.play.get("events", {}).get("outcomes", {}).get(name, ["", ""])
	var names := lines.map(func(line): return str(line["name"]))
	# The answer's own lines end at a chance that went wrong, whose lines follow it.
	var wrong_at := names.find(str(outcomes[1]))
	if lines.slice(1).any(func(line): return not line.get("under", false)):
		return "%s, answer %d: what it did does not stand under it in the report: %s" % [name, answer, lines.slice(1)]
	var own := {}
	for line in lines.slice(0, wrong_at if wrong_at >= 0 else lines.size()):
		own[str(line["name"])] = str(line["figure"])
	if first and not main._went_wrong(name, int(part["step"])).is_empty():
		if wrong_at < 0:
			return "%s, answer %d: its chance went wrong and the report does not say so on a line of its own: %s" % [name, answer, names]
		went_wrong += 1
	for label in wanted:
		if str(own.get(label, "")) != wanted[label]:
			return "%s, answer %d: the sheet promised %s %s in month %d, the report shows %s (%s)" % [name, answer, label, wanted[label], at, own.get(label, ""), own]
	return ""


## Notes the answers another beats: as good down every column (the same words, or a change no
## worse) and better in one. A column with no better way (a figure neither good nor bad) tells
## them apart.
func _note_dominated(name: String, options: Array) -> void:
	var judged: Dictionary = main.answer_figures.judged
	var shown: Dictionary = main.answer_figures.shown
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
				dominated.append("%s: %s beats %s (%s)" % [name, str(options[a].get("label", a)), str(options[b].get("label", b)), ", ".join(columns)])
