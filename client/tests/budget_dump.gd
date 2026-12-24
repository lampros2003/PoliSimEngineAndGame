extends "res://tests/check.gd"
## Opens the scenario given by --scenario, plays one month and writes the Budget sheet
## as the player sees it, one "label,text" line per row, to --out=PATH. tools/check_client.py
## compares the UK's with the published public finances.
##
## Then raises the basic rate of income tax by one point, plays a second month and writes
## every breakdown, as shown in the popups of the figures they break down, to --breakdowns=PATH:
## one tab-separated line per row (month, breakdown, group, this month, change, percent).

var breakdown_path := ""


func _initialize() -> void:
	var given := _args()
	var out_path := str(given.get("out", ""))
	breakdown_path = str(given.get("breakdowns", ""))
	await _open_game()
	if main.failed or main.game.steps_done() != 0:
		push_error("the game did not start")
		quit(1)
		return
	# Inputs marked player = false (world demand, market rates) never reach the board.
	for name in main.board_levers():
		if not main.entries[name].get("player", true):
			push_error("the input %s is offered to the player" % name)
			quit(1)
			return
	if main.board_levers().has("export_demand") or not main.board_levers().has("vat_rate"):
		push_error("the board does not hold the right levers")
		quit(1)
		return
	main.advance(1)
	await _settle()
	var lines := PackedStringArray(["label,text"])
	for line in main.budget._lines:
		var entry: Dictionary = line["entry"]
		# The text quoted, as a figure may now be grouped ("£1,123.4bn": the Budget's
		# amount columns are in one unit, the totals in their lines' unit).
		lines.append("%s,\"%s\"" % [str(entry.get("label", line["name"])), line["cells"][0].text])
	# The NHS waiting list: its node on the board shows millions to three figures ("7.45m"), of the
	# figure written here in full, which tools/check_client.py compares with the runner's.
	main.hover("indicator:waiting_list")
	var node: Dictionary = main.board.nodes["indicator:waiting_list"]
	var waiting: float = main.latest_value(str(node["row"]))
	var said := str(node["value"])
	if said.length() != 5 or not said.ends_with("m") or absf(said.trim_suffix("m").to_float() * 1e6 - waiting) > 5000.5:
		push_error("the board shows a waiting list of %s, and the game has %s" % [said, waiting])
		quit(1)
		return
	lines.append("headline waiting_list,\"%d\"" % roundi(waiting))
	main.hover("")
	for key in ["revenue", "spending", "balance"]:
		var cells: Array = main.budget._totals.get(key, [])
		# The totals have a fourth cell, the change since the game began; the first is
		# still the amount.
		if cells.size() >= 3:
			lines.append("%s,\"%s\"" % [key, cells[0].text])
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("budget of %d lines written" % (lines.size() - 1))
	if breakdown_path == "":
		quit(0)
		return
	var shown := PackedStringArray(["month\tbreakdown\tgroup\tnow\tchange\tpercent"])
	await _dump_breakdowns(shown, 1)
	var refused: String = main.game.set_lever("basic_rate", 0.21)
	if refused != "":
		push_error(refused)
		quit(1)
		return
	await _settle()
	main.advance(1)
	await _settle()
	await _dump_breakdowns(shown, 2)
	file = FileAccess.open(breakdown_path, FileAccess.WRITE)
	file.store_string("\n".join(shown) + "\n")
	file.close()
	print("breakdowns of %d lines written" % (shown.size() - 1))
	quit(0)


## The figure behind `said`, whole, where the panel shows it rounded to three figures ("2.56m" of
## 2,563,750): tools/check_client.py compares it with the model's. "" where the two differ by more than
## that rounding; `said` itself for what is not money or counted, and below a thousand.
func _in_full(said: String, entry: Dictionary, had: float) -> String:
	var full: float = had * main.fmt.factor(entry, false) / (float(main.fmt.minor) if main.fmt.is_money(entry) else 1.0)
	if not (main.fmt.is_money(entry) or main.fmt.counted(entry)) or absf(full) < 1000.0:
		return said
	var body := said.replace(",", "").replace("£", "").replace(Format.MINUS, "-")
	var by := 1.0
	for unit in Format.LARGE:
		if body.ends_with(str(unit[1])):
			by = float(unit[0])
			body = body.trim_suffix(str(unit[1]))
			break
	if not body.is_valid_float() or absf(body.to_float() * by - full) > 0.0051 * absf(full):
		return ""
	return ("£%d" if main.fmt.is_money(entry) else "%d") % roundi(full)


func _dump_breakdowns(shown: PackedStringArray, month: int) -> void:
	var totals: Dictionary = main.play.get("breakdown_totals", {})
	var opened := {}
	for name in main.play.get("breakdowns", []):
		var total := str(totals.get(str(name), main.play.get("breakdown_all", "")))
		if opened.has(total):
			continue
		opened[total] = true
		main.open_indicator(total)
		await _settle()
		var panel = main.indicator_card().breakdown if main.indicator_card() != null else null
		# "Who gains, who loses" opens when its heading is pressed, as a player does.
		if panel != null and panel.get_parent().has_meta("fold"):
			(panel.get_parent().get_meta("fold") as Callable).call(true)
		if panel == null or not panel.visible:
			push_error("the popup of %s shows no breakdowns" % total)
			return
		var choice: OptionButton = panel._choice
		for i in choice.item_count:
			choice.select(i)
			choice.item_selected.emit(i)
			var rows: Array = panel._rows.duplicate()
			if not panel._all_cells.is_empty():
				rows.append({"cells": panel._all_cells})
			var split: String = panel.selected()
			var entry: Dictionary = panel._entries[split]
			var had: Array = Array(main.game.cells(split)["values"])
			if not panel._all_cells.is_empty():
				var whole: Dictionary = panel._totals.get(split, {})
				had.append(main.latest_value(str(whole.get("row", "")) if not whole.is_empty() else str(panel._all)))
			for r in rows.size():
				var cells: Array = rows[r]["cells"]
				var now := _in_full(cells[1].text, entry, float(had[r]))
				if now == "":
					push_error("%s, %s: the panel shows %s, and the game has %s" % [split, cells[0].text, cells[1].text, had[r]])
					quit(1)
					return
				shown.append("\t".join([str(month), choice.get_item_text(i), cells[0].text, now, cells[2].text, cells[3].text]))
		main.close_popup()
