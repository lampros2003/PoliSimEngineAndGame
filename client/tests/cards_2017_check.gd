extends "res://tests/check.gd"
## The policy cards of the 2017 game (or the scenario given), each opened in turn, as a new player reads
## them. Every sum in pounds says what it is a sum of ("£ a year"), beside the setting's name. No word
## on a card is cut short, and a card lies inside the window. A setting moved from its start has the
## start's own year under its tick. A policy introduced at a level is named by the level, and a change
## in a count of whole things is whole. A long sheet uses the window's height. With --shots=DIR a card with a change waiting is photographed.

const PopupCard := preload("res://scripts/popup.gd")
const CUT := "\u2026"


func _initialize() -> void:
	_args()
	await _open_game_at(Vector2(1366, 768))
	if main.failed or not main.started:
		return _fail("the game did not start")
	main.advance(1)
	await _settle()
	await _close_all()
	var start := "2017"
	if main.fmt.rates_year != start:
		return _fail("the start's tick is captioned %s in a game that starts in %s" % [main.fmt.rates_year, start])
	var opened := 0
	var sums := 0
	for area in main.play["web"]["areas"]:
		for policy in area.get("policies", []):
			var key := "policy:" + str(policy["key"])
			main.open_node(key)
			await _settle()
			var card: Control = main.policy_card()
			if card == null:
				return _fail("%s did not open" % key)
			opened += 1
			if not Rect2(Vector2.ZERO, main.size).grow(1.0).encloses(main.popup.card.get_global_rect()):
				return _fail("%s's card lies outside the window: %s" % [key, main.popup.card.get_global_rect()])
			for c in card.find_children("*", "Control", true, false):
				if not (c is Label or c is Button) or not c.is_visible_in_tree() or c is OptionButton:
					continue
				var cut: bool = c is Label and c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING \
					or c is Button and c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
				if cut and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
					var wide: float = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
					if wide > c.size.x + 1.0:
						return _fail("%s cuts \"%s\"" % [key, c.text])
				if str(c.text).ends_with(CUT):
					return _fail("%s says \"%s\"" % [key, c.text])
			for lever in policy["levers"]:
				var entry: Dictionary = main.entries.get(str(lever), {})
				if entry.is_empty() or entry.has("levels") or not main.fmt.is_money(entry):
					continue
				var unit: String = main.fmt.setting_unit(entry)
				if not (unit.contains(" a ") or unit.contains(" an ") or unit.contains("pence") or unit.contains(" per ") or str(entry.get("show_as", "")) == "multiple"):
					return _fail("%s's setting %s does not say what its pounds are for: \"%s\"" % [key, lever, unit])
				sums += 1
			main.close_popup()
			await _settle()
	# A level is named, an amount is an amount.
	var relief: Dictionary = main.entries["first_time_buyer_relief"]
	if str(main.fmt.value(relief, 1)) == "" or main.fmt.change(main.entries["student_nurses"], 584.13).contains("."):
		return _fail("584.13 students read %s" % main.fmt.change(main.entries["student_nurses"], 584.13))
	# What stands behind a figure is named in words, never by the name of a part of the model.
	for name in main.entries:
		if str(main.entries[name].get("label", "")).contains(" before events "):
			return _fail("%s is named \"%s\"" % [name, main.entries[name]["label"]])
	if main._bills_moved(47_131_402.469, 47_131_402.0) or not main._bills_moved(47_131_402.0, 47_231_402.0):
		return _fail("the report gives the bills a part of a figure they did not move, or none where they did")
	main.open_node("policy:nhs")
	await _settle()
	main.type_lever("spending_health", float(main.game.latest("spending_health")) * 1.03)
	await _settle()
	await _shot("cards-2017-nhs")
	main.close_popup()
	await _settle()
	# A sheet ends in a gap between its rows, but not where that leaves half its room empty: an
	# election lost, whose drawing of the House runs past the room, stood at half the window.
	for heights in [[262, 400, 500], [352, 400, 354]]:
		var room := await _cut(heights[0], heights[1])
		if absf(room - heights[2]) > 4.0:
			return _fail("rows of %d and %d in a room of 500 are cut at %s" % [heights[0], heights[1], room])
	print("cards_2017_check: %d policy cards opened, none outside the window and no word cut; %d sums of money say their unit; a long sheet takes its room; the start's tick says %s" % [opened, sums, main.fmt.rates_year])
	quit(0)


func _close_all() -> void:
	await _answer_each()
	if _is_up(main._dialog):
		main._dialog.close()
		await _settle()
	if main.report.visible:
		main.report.dismiss()
		await _settle()


## Where a sheet with two rows of these heights is cut for a room of 500.
func _cut(first: float, second: float) -> float:
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(400, 500)
	var column := VBoxContainer.new()
	scroll.add_child(column)
	for tall in [first, second]:
		var row := Control.new()
		row.custom_minimum_size = Vector2(300, tall)
		column.add_child(row)
	root.add_child(scroll)
	await _frames(3)
	var out: float = PopupCard.cut_at_row(scroll, 500.0)
	scroll.queue_free()
	return out
