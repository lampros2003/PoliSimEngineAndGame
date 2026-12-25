extends "res://tests/question_check.gd"
## The questions of models/uk/events through the interface (models/uk/scenarios/2025.toml,
## whose [play.events] adds the mod). Each question is put by the model's own `events_force` (the
## deck puts that question next month) from a game saved in its seventh month, and each of its
## answers is given from the same save: the sheet names its ministers, fits 1366x768 with every word
## against its ground, and shows the figures the model states (the party's standing, a minister's
## loyalty, what a bill costs, the chance it goes wrong: the odds the model gives); the answer is
## taken; and the month's report then shows under the answer the same figures the sheet promised,
## the political capital as the look ahead gave it and how a chance fell. The sheet
## has its muted "Regardless" row; no answer is at least as good as another down every
## column and better in one; and the report of the month the sheet's figures reach shows the
## answer's own part of each figure as the sheet said it. With --shots=DIR, each
## question's sheet is photographed at 1366x768 ("q-<question>.png").


## The month the save is made in: past the deck's first month and the pledges' first verdicts.
const SAVE_AT := 7


func _initialize() -> void:
	_args()
	await _open_game_at(Vector2(1366, 768))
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
		await _next_month()
		main.report.dismiss()
	_answer_all()
	await _settle()
	main.save_path = ProjectSettings.globalize_path("user://events_check.psave")
	main.save_game()
	for i in questions.size():
		var d: Dictionary = questions[i]
		var name := str(d["name"])
		var options: Array = d["options"]
		for answer in range(1, options.size() + 1):
			var fault := await _put(d, i + 1, SAVE_AT)
			if fault != "":
				return _fail(fault)
			var stated: Array = main._event_answers(name, options.size())
			fault = _sheet_faults(name, stated)
			if fault != "":
				return _fail(fault)
			if main.game.latest(name + "_minister") != null and main.dilemma_dialog.find_child("minister", true, false) == null:
				return _fail("%s: the sheet names no minister" % name)
			if answer == 1:
				_note_dominated(name, options)
				var faults := await _fits(main.dilemma_dialog.card, name)
				if not faults.is_empty():
					return _fail("\n".join(faults))
				await _shot("q-" + name.trim_prefix("events_"))
			if main.answer_buttons[answer - 1].disabled:
				continue  # an answer that costs more capital than there is cannot be given
			var promised := _promised(answer)
			fault = await _give(d, answer, stated, promised)
			if fault == "":
				fault = await _part_faults(name, answer, promised)
			if fault != "":
				return _fail(fault)
	DirAccess.remove_absolute(main.save_path)
	if not dominated.is_empty():
		return _fail("an answer no better than another anywhere: " + "; ".join(dominated))
	if answers_given < 50:
		return _fail("only %d answers were given" % answers_given)
	if runs_past < 5:
		return _fail("only %d answers' parts were read in a run past their month" % runs_past)
	if bills_beside < 5:
		return _fail("only %d answers' parts were read beside a bill" % bills_beside)
	print("events_check: %d questions put by the deck, each sheet naming its ministers, showing what comes whatever the answer and fitting 1366x768, no answer beaten everywhere, the model's odds shown, and %d answers taken, each one's party, loyalty, capital and chance in the report as the sheet promised, and %d answers' own parts in the report of the sheet's month as the sheet said them (%d with a chance gone wrong, told on a line of its own)" % [questions.size(), answers_given, parts_checked, went_wrong])
	quit(0)
