extends PanelContainer
## The government's budget, generated from the model: every payment into the government
## sector is revenue, every payment out is spending. This month, last month and the change.
## Stage S13.2: the ledger of the Budget sheet; every line opens its popup.
## Stage S19: the unit is the first column's heading ("£ a year"; a sentence over the sheet
## said it, above a column headed "This month" that held a year's amounts); the changes are
## all in one unit, to the same decimals, so the larger reads as the larger; and last month
## and the change are left out until there is a month to compare with.
## Stage S21: the sense of a term: a column of the change since the game's first month, headed
## by that month ("Since Jan 2025"), once it is not the month before; the figures' columns
## headed by their months ("April 2029", "March 2029"); and a line that is nought in every
## column left out (three lines of "£0 £0 no change" after four years).

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")

## A line was pressed: its entry's name, and where on screen, for the popup to grow from.
signal line_pressed(name: String, origin: Rect2)

var fmt: RefCounted
var _grid: GridContainer
var _title: Label
var _lines: Array = []  # {name, row, entry, labels: [this, last, change], sign}
var _totals := {}  # "revenue" / "spending" / "balance" -> [this, last, change]
var _sector := ""
var _summary: Control
var _sums := [0.0, 0.0]  # revenue and spending this month, for the bars
## Stage S19: the cells of last month's column and the change's (headings, figures and the
## blanks beside a section's name), shown once there is a month before this one.
var _later: Array[Control] = []
## Stage S21: the cells of the column since the first month; the headings that name months.
var _since: Array[Control] = []
var _month_heads: Array[Label] = []


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	# Said only when the model has no such sector.
	_title = Label.new()
	_title.theme_type_variation = "Muted"
	_title.visible = false
	box.add_child(_title)
	# Stage S13.2: revenue against spending as two printed bars, the gap between them named.
	_summary = Control.new()
	_summary.custom_minimum_size = Vector2(0, Palette.em(SUMMARY_TALL))  # stage S29: grows with its words
	_summary.draw.connect(_draw_summary)
	box.add_child(_summary)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 4)  # stage S14.1: the whole ledger on a 1080p screen
	Palette.rule_rows(_grid)
	box.add_child(_grid)


func _cell(text: String, color := Palette.TEXT, right := true, kind := "body") -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	Palette.set_type(label, kind)  # stage S29: by its kind
	if kind == "caption":
		label.theme_type_variation = "Heading"
	if right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.custom_minimum_size = Vector2(Palette.em(130), 0)  # stage S29: a column in ems
	else:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # the names take the room left, the figures to the right
	return label


## Stage S17.1: a heading, a line and a total all start on the names' column's own left edge,
## by the layout: a link has no room at its sides now, and the totals are no longer set in
## from it by two spaces (which put them 3 px off the lines).
func _section(title: String) -> void:
	_grid.add_child(_cell(title, Palette.MUTED, false, "caption"))
	for i in 4:
		var blank := Control.new()
		_grid.add_child(blank)
		if i == 3:
			_since.append(blank)
		elif i > 0:
			_later.append(blank)


func _line(name: String, entry: Dictionary, sign: int) -> void:
	var label := Button.new()
	label.name = "line_" + name
	label.text = str(entry.get("label", name))
	# Stage S31: a screen reader is given only the lead of the line's note, as the board's notes are.
	label.accessibility_description = Palette.lead(str(entry.get("doc", "")))
	label.theme_type_variation = "LinkRow"
	Palette.set_type(label, "body")  # stage S29: by its kind
	label.alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size = Vector2(Palette.em(260), 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.pressed.connect(func() -> void: line_pressed.emit(name, label.get_global_rect()))
	_grid.add_child(label)
	var cells := [_cell("–"), _cell("–", Palette.MUTED), _cell("–"), _cell("–")]
	for c in cells:
		_grid.add_child(c)
	_later.append_array(cells.slice(1, 3))
	_since.append(cells[3])
	var row: String = entry.get("row", name)
	_lines.append({"name": name, "row": row, "entry": entry, "cells": cells, "sign": sign, "button": label})

func _total(key: String, title: String) -> void:
	var total := _cell(title, Palette.TEXT, false, "body")
	total.name = "total_" + key
	total.add_theme_font_override("font", Palette.text(600))
	_grid.add_child(total)
	var cells := [_cell("–"), _cell("–", Palette.MUTED), _cell("–"), _cell("–")]
	for c in cells:
		_grid.add_child(c)
	_later.append_array(cells.slice(1, 3))
	_since.append(cells[3])
	_totals[key] = cells


func build(catalogue: Dictionary, entries: Dictionary, sector: String) -> void:
	_summary.custom_minimum_size = Vector2(0, Palette.em(SUMMARY_TALL))  # stage S29: at the size of text now
	for child in _grid.get_children():
		child.queue_free()
	_lines.clear()
	_totals.clear()
	_later.clear()
	_since.clear()
	_month_heads.clear()
	_sector = sector
	var found := {}
	for s in catalogue.get("sectors", []):
		if s["name"] == sector:
			found = s
	_title.visible = found.is_empty()
	if found.is_empty():
		_title.text = "Budget (no sector named %s in this model)" % sector
		return
	# The unit, once, where the figures are: "£ a year" (or "a month", as the menu has it).
	var unit := "%s a %s" % [fmt.symbol if fmt.symbol != "" else fmt.currency, "year" if fmt.per_year else fmt.step_unit]
	# Stage S21: the unit over the names; each column of figures under its month (set as the
	# months pass, in refresh).
	for i in 5:
		var heading: String = [unit.strip_edges(), "This month", "Last month", "Change", "Since"][i]
		var head := _cell(heading, Palette.MUTED, i > 0, "caption")
		_grid.add_child(head)
		if i in [1, 2, 4]:
			_month_heads.append(head)
		if i in [2, 3]:
			_later.append(head)
		elif i == 4:
			_since.append(head)
	# Only payments count: not purchases or sales of assets (marked financial in the
	# model), and nothing in an instrument other than the one payments use.
	var instruments: PackedStringArray = catalogue.get("instruments", PackedStringArray())
	var payments := instruments[0] if instruments.size() > 0 else ""
	var counts := func(name: String) -> bool:
		var e: Dictionary = entries.get(name, {})
		return not e.get("financial", false) and str(e.get("instrument", payments)) == payments
	_section("Revenue")
	for name in found["inflows"]:
		if counts.call(name):
			_line(name, entries.get(name, {}), 1)
	_total("revenue", "Total revenue")
	_section("Spending")
	for name in found["outflows"]:
		if counts.call(name):
			_line(name, entries.get(name, {}), -1)
	_total("spending", "Total spending")
	_total("balance", "Budget balance")  # stage S31: the top bar's name for it


## `first` reads a row's value in the game's first month (null where it has none); `done` is
## the months run, for the columns' months.
func refresh(latest: Callable, previous: Callable, first := Callable(), done := 0) -> void:
	var sums := {"revenue": [0, 0, 0], "spending": [0, 0, 0]}
	var known := {"revenue": [true, true, true], "spending": [true, true, true]}
	var changes := []  # [cell, entry, change in stored units], set in one unit below
	var since := []  # the same, since the first month
	var compare := false
	# The column since the first month, once that month is not the month before.
	var long := first.is_valid() and done >= 3
	if _month_heads.size() == 3 and done >= 1:
		_month_heads[0].text = fmt.month_name(done - 1)
		_month_heads[1].text = fmt.month_name(done - 2)
		_month_heads[2].text = "Since " + fmt.month_name(0)  # stage S22: a heading names its month in full
	for line in _lines:
		var now: Variant = latest.call(line["row"])
		var before: Variant = previous.call(line["row"])
		var start: Variant = first.call(line["row"]) if long else null
		var entry: Dictionary = line["entry"]
		var cells: Array = line["cells"]
		cells[0].text = fmt.value(entry, now, true, false)
		cells[1].text = fmt.value(entry, before, true, false)
		cells[2].text = "–"
		cells[3].text = "–"
		if now != null and before != null:
			changes.append([cells[2], entry, int(now) - int(before)])
		if now != null and start != null:
			since.append([cells[3], entry, int(now) - int(start)])
		compare = compare or before != null
		# Stage S27: a line's change is an amount, in ink: the Budget's title is the balance, and
		# only the balance moves for the better or the worse (rule 10). Every rise in spending wore
		# the ring of the worse, "even investment" (the third reading), and every rise in revenue
		# the dot of the better, which made this the busiest sheet in the game.
		Palette.verdict(cells[2], _tone(now, before, 0))
		Palette.verdict(cells[3], _tone(now, start, 0))
		# Stage S21: a line that is nought in every column says nothing: it is left out (it stays
		# in `_lines`, so what the checks read of the first month is unchanged).
		var silent := (now == null or int(now) == 0) and (before == null or int(before) == 0) and (start == null or int(start) == 0)
		line["button"].visible = not silent
		cells[0].visible = not silent
		line["silent"] = silent
		var key := "revenue" if line["sign"] > 0 else "spending"
		for i in 3:
			var v: Variant = [now, before, start][i]
			if v == null:
				known[key][i] = false
			else:
				sums[key][i] += int(v)
	var money := {"money": true, "shown_unit": "%s/%s" % [fmt.currency, fmt.step_unit], "type": "int"}
	# Stage S27: the totals as the lines: more revenue is not good of itself, nor more spending bad
	# (a rise in both can leave the balance better or worse); the balance under them is the judge.
	for key in ["revenue", "spending"]:
		_show_total(key, sums[key], known[key], money, 0, changes, since)
	_sums = [float(sums["revenue"][0]), float(sums["spending"][0])] if known["revenue"][0] and known["spending"][0] else [0.0, 0.0]
	_summary.queue_redraw()
	var balance := []
	var balance_known := []
	for i in 3:
		balance.append(sums["revenue"][i] - sums["spending"][i])
		balance_known.append(known["revenue"][i] and known["spending"][i])
	_show_total("balance", balance, balance_known, money, 1, changes, since)
	var cells: Array = _totals.get("balance", [])
	if cells.size() == 4 and balance_known[0]:
		Palette.verdict(cells[0], "good" if balance[0] >= 0 else "bad")
	_show_changes(changes)
	_show_changes(since)
	_show_amounts(0, latest, previous)
	_show_amounts(1, latest, previous)
	_compare(compare, long)
	_name_lines(compare)


## Stage S25: a line's name for a screen reader carries its figures, as the eye reads the row:
## "Income tax, £310.94bn, up £0.87bn on January 2025" (it was the words alone). Spoken, so
## with no word joiner in it (Format.spoken).
func _name_lines(compare: bool) -> void:
	for line in _lines:
		var cells: Array = line["cells"]
		var words := PackedStringArray([str(line["button"].text)])
		if str(cells[0].text) != "–":
			words.append(str(cells[0].text))
		if compare and str(cells[2].text) != "–" and _month_heads.size() == 3:
			words.append("%s on %s" % [Format.spoken_change(str(cells[2].text)), _month_heads[1].text])
		var said := Format.spoken(", ".join(words))
		if line["button"].accessibility_name != said:
			line["button"].accessibility_name = said


func _show_total(key: String, values: Array, known: Array, entry: Dictionary, sign: int, changes: Array, since: Array) -> void:
	var cells: Array = _totals.get(key, [])
	if cells.size() != 4:
		return
	cells[0].text = fmt.value(entry, values[0], true, false) if known[0] else "–"
	cells[1].text = fmt.value(entry, values[1], true, false) if known[1] else "–"
	for i in 2:
		cells[i].set_meta("amount", values[i] if known[i] else "")  # stage S26: for its column's unit (_show_amounts)
	cells[2].text = "–"
	cells[3].text = "–"
	Palette.verdict(cells[2], "neither")  # stage S25: a dash wears no verdict left from a month before
	Palette.verdict(cells[3], "neither")
	if known[0] and known[1]:
		changes.append([cells[2], entry, values[0] - values[1]])
		Palette.verdict(cells[2], _tone(values[0], values[1], sign))
	if known[0] and known[2]:
		since.append([cells[3], entry, values[0] - values[2]])
		Palette.verdict(cells[3], _tone(values[0], values[2], sign))


## Stage S19: the Change column in one unit and to the same decimals, the largest change's
## ("+£7.17bn" over "+£0.53bn" over "+£0.14bn"; each in its own unit, "+£526.5m" read as more
## than "+£7.17bn"). Stage S22: by format.gd's rule for a column (`column`, `change_in`; this
## sheet made its own), and a change too small to show so is the column's muted nought
## ("£0.00bn"), not "no change" in words among figures.
func _show_changes(changes: Array) -> void:
	# The unit the largest change sets, as shown (a line's factor may differ from a total's).
	var largest := -1.0
	var unit := {}
	for c in changes:
		var shown := absf(float(c[2]) * fmt.factor(c[1]))
		if fmt.is_money(c[1]) and shown > largest:
			largest = shown
			unit = fmt.column(c[1], float(c[2]))
	for c in changes:
		var cell: Label = c[0]
		if not fmt.is_money(c[1]) or unit.is_empty():
			cell.text = fmt.change(c[1], c[2])  # not money: as the model's unit has it
			continue
		if fmt.too_small(c[1], c[2], unit):
			cell.text = fmt.nought_in(c[1], unit)
			Palette.verdict(cell, "nothing")
		else:
			cell.text = fmt.change_in(c[1], c[2], unit)


## Stage S26: an amount column (`column` 0, this month, or 1, the month before) in one unit, the
## one its largest line takes (format.gd `column`, `amount_in`), as the Change columns are:
## Valmora's read "Cr 548.3m" under "Cr 12.38bn", each row in its own unit. The totals under the
## lines are said in the lines' unit too ("£1,234.56bn", where they were "£1.23tn" over "£310.94bn"),
## so a total reads as the sum of the figures over it.
func _show_amounts(column: int, latest: Callable, previous: Callable) -> void:
	var cells := []  # [cell, entry, value as stored]
	for line in _lines:
		var v: Variant = (latest if column == 0 else previous).call(line["row"])
		if v != null and not bool(line.get("silent", false)):
			cells.append([line["cells"][column], line["entry"], v])
	var largest := -1.0
	var unit := {}
	for c in cells:
		var shown := absf(float(c[2]) * fmt.factor(c[1]))
		if fmt.is_money(c[1]) and shown > largest:
			largest = shown
			unit = fmt.column(c[1], float(c[2]))
	var money := {"money": true, "shown_unit": "%s/%s" % [fmt.currency, fmt.step_unit], "type": "int"}
	for key in ["revenue", "spending", "balance"]:
		var total: Array = _totals.get(key, [])
		if total.size() == 4 and str(total[column].get_meta("amount", "")) != "":
			cells.append([total[column], money, total[column].get_meta("amount")])
	if unit.is_empty():
		return
	for c in cells:
		if fmt.is_money(c[1]):
			(c[0] as Label).text = fmt.amount_in(c[1], c[2], unit)


## Stage S19: shows last month's column and the change's, or leaves both out (the first month
## has nothing to compare with: they were two columns of dashes).
func _compare(on: bool, long := false) -> void:
	long = long and on
	_grid.columns = (5 if long else 4) if on else 2
	for c in _later:
		c.visible = on
	for c in _since:
		c.visible = long
	# A line left out leaves out all its cells.
	for line in _lines:
		if line.get("silent", false):
			for c in line["cells"]:
				c.visible = false


## Stage S27: the two bars in one ink, and the gap between their ends drawn as what it is: on
## revenue's line, the stretch it falls short of spending, hollow in the red of the worse (a
## deficit, rule 17), or the stretch it passes spending by, solid in the green of the better (a
## surplus), with the figure under it. Two thin black lines stood at the shorter bar's end and
## the longer's, read three ways by three readers (the last month, the gap, nothing at all);
## and revenue in blue and spending in brick, the red of the worse, put a verdict on spending.
## Stage S31: a light head. Each row is its name in sentence case and a thin bar in the main colour. On the
## revenue row, the stretch to spending's end is the gap: hollow in red for a deficit, solid in
## green for a surplus. Its name and figure stand under it with the verdict's mark.
func _draw_summary() -> void:
	var top: float = maxf(_sums[0], _sums[1])
	if top <= 0.0:
		return
	var money := {"money": true, "shown_unit": "%s/%s" % [fmt.currency, fmt.step_unit], "type": "int"}
	var name_font := Palette.text(500)
	var figure := Palette.display(500)
	# Stage S29: the bars' rows, their names' column and the totals grow with the text (k).
	var k := Palette.text_scale
	var body_px := Palette.type_size("body")
	var names_w := roundf(100.0 * k)
	var width := _summary.size.x - roundf(300.0 * k)
	var gap: float = _sums[0] - _sums[1]
	var tone := "good" if gap >= 0.0 else "bad"
	var ends := [width * _sums[0] / top, width * _sums[1] / top]
	var shorter: float = minf(ends[0], ends[1])
	var bar_h := roundf(BAR_TALL * k)
	for i in 2:
		var y := roundf(i * ROW * k)
		var bar_y := y + roundf((ROW_MIDDLE - BAR_TALL / 2.0) * k)
		var line_y := y + roundf((ROW_MIDDLE + 5.0) * k)
		# Revenue's own bar stops at spending's end where it passes it: what is past is the surplus.
		var w: float = ends[i] if i == 1 else shorter
		_summary.draw_string(name_font, Vector2(0, line_y), ["Revenue", "Spending"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, body_px, Palette.INK)
		_summary.draw_rect(Rect2(names_w, bar_y, w, bar_h), Palette.MAIN)
		# Stage S13.4: each total in a column past both bars.
		_summary.draw_string(figure, Vector2(roundf(116.0 * k) + width, y + roundf((ROW_MIDDLE + 7.0) * k)), fmt.value(money, int(_sums[i]), true, false), HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("verdict"), Palette.INK)
	var stretch := absf(ends[0] - ends[1])
	if stretch >= 1.0:
		var at := Rect2(names_w + shorter, roundf((ROW_MIDDLE - BAR_TALL / 2.0) * k), stretch, bar_h)
		if gap >= 0.0:
			_summary.draw_rect(at, Palette.mark_fill(tone))
		else:
			_summary.draw_rect(at.grow(-EDGE / 2.0), Palette.mark_fill(tone), false, EDGE)
		# A hairline from the gap's ends down to spending's row, so the gap reads as the space between the two ends.
		for x_end in [names_w + ends[0], names_w + ends[1]]:
			_summary.draw_line(Vector2(x_end, at.end.y), Vector2(x_end, roundf((ROW + ROW_MIDDLE - BAR_TALL / 2.0) * k)), Palette.RULE, 1.0)
	var words: String = ("Surplus " if gap >= 0.0 else "Deficit ") + fmt.value(money, int(absf(gap)), true, false)
	# Stage S25: with the verdict's mark before it. Stage S31: under spending's bar, from the gap's start.
	var caption_px := Palette.type_size("caption")
	var x := names_w + shorter
	var words_w := name_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_px).x + Palette.mark_room(caption_px)
	x = minf(x, _summary.size.x - words_w)
	Palette.draw_verdict(_summary, name_font, Vector2(x + Palette.mark_room(caption_px), roundf((2.0 * ROW + 10.0) * k)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_px, tone)


## Stage S31: the head's measures, in px at 100% text: a row, the middle of a row, a bar, the whole head.
const ROW := 32.0
const ROW_MIDDLE := 14.0
const BAR_TALL := 8.0
const SUMMARY_TALL := 84.0


## Stage S27: the edge of the deficit's hollow stretch, as a hollow bar's (bar.gd EDGE).
const EDGE := 2.0


## Green when the budget improves (more revenue, less spending), red when it worsens.
## Stage S25: as a verdict's word, for Palette.verdict, which sets its mark with its colour.
## Stage S27: `sign` 0 for a change that is an amount and no verdict (a line, a total): ink.
static func _tone(now: Variant, before: Variant, sign: int) -> String:
	if now == null or before == null or int(now) == int(before):
		return "nothing"
	if sign == 0:
		return "neither"
	return "good" if (int(now) - int(before)) * sign > 0 else "bad"
