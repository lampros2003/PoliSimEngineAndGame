extends "res://tests/check.gd"
## Stage S7.4: a game in another language. Starts Valmora, which has a French text
## (models/valmora/text/fr.toml), in French; checks that the budget and the policy panel use
## the French words, and that a saved game loads in French too. --save=PATH is where the test
## saves. Stage S32: the game is English and the start screen offers no language, so the check
## passes French itself, through the start screen's signal, with Valmora's path (Valmora is
## not listed).


func _initialize() -> void:
	var save := str(_args().get("save", ""))
	await _open_game()
	var screen = main.start_screen
	if screen == null:
		return _fail("the start screen is not shown")
	if screen.find_child("language_choice", true, false) != null:
		return _fail("the start screen offers a language")
	screen.chosen.emit(main.find_file("models/valmora/scenarios/term.toml"), PackedStringArray(), false, "fr")
	await _settle()
	if not main.started:
		return _fail("the game did not start: %s" % main.notice_text())
	main.save_path = save
	main.advance(1)
	await _settle()
	if not _budget_says("Impôt sur le revenu"):
		return _fail("the budget is not in French")
	if not main.board_levers().has("basic_rate") or str(main.entries["basic_rate"]["label"]) != "Taux de base de l'impôt sur le revenu":
		return _fail("the policy panel is not in French: %s" % main.entries.get("basic_rate", {}).get("label", ""))
	main.save_game()
	await _settle()
	main.load_game()
	await _settle()
	if not _budget_says("Impôt sur le revenu"):
		return _fail("the loaded game is not in French")
	print("language: no language on the start screen; Valmora in French, budget and policy panel, and after a load")
	quit(0)


func _budget_says(label: String) -> bool:
	for line in main.budget._lines:
		if str(line["entry"].get("label", "")) == label:
			return true
	return false
