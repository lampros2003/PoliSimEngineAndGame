extends PanelContainer
## Who gains, who loses: a value broken down by a dimension (income decile, household
## type, region, industry), as it stands now, with each group's change on last month drawn as
## a bar. The breakdowns are the scenario's `[play] breakdowns`; `breakdown_all` names the
## national value the households' breakdowns average to, shown as the last line, and
## `breakdown_totals` the national value of any other breakdown.

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")
const Bar := preload("res://scripts/bar.gd")

## Stage S19: what there is to show changed (see `worth_showing`).
signal changed

var fmt: RefCounted
## Stage S19: which way is better for the statistic whose popup this is ("high", "low" or
## ""): a change is green when it is good for it, red when bad, ink where neither can be said
## (a fall in poverty was red, because it was a fall).
var better := ""
## Stage S19: true once there are rows: before the first month its popup leaves the section out.
var worth_showing := false
var _choice: OptionButton
var _grid: GridContainer
var _names: Array = []  # breakdown value names, parallel to the choice's items
var _entries := {}
var _all := ""  # row of the national value the households' breakdowns average to, or ""
var _all_name := ""  # and its name in the catalogue
var _totals := {}  # breakdown name -> its national value's catalogue entry
var _total := {}  # the entry of the national value shown as the last line, or {}
var _rows: Array = []  # {cells: [label, now, change, percent], bar}
var _heads: Array = []  # the headings over the columns
var _all_cells: Array = []
var _all_bar: Bar
var _source: Array = []  # [cells_of, latest, previous] from the last refresh
## Stage S30: the rows' names (they wrap onto two lines) and the least of a bar, so the card fits
## beside the board's centre (popup.gd NARROWEST); they were 190 and 160.
const NAME_WIDTH := 160.0
const BAR_LEAST := 88.0
const CHANGE_WIDTH := 88.0


## Built at once (stage S13.2), so a popup can fill it before it is on screen.
func _init() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_choice = OptionButton.new()
	_choice.name = "breakdown_choice"
	_choice.accessibility_name = "Broken down by"  # stage S24: a list is named by what it chooses
	_choice.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_choice.item_selected.connect(func(_i: int) -> void:
		_clear()
		if _source.size() == 3:
			refresh(_source[0], _source[1], _source[2]))
	box.add_child(_choice)
	# Stage S19: no line of words over the table: it said again what stands under the headline
	# figure. The columns' headings and the rows' names say what the table is of.
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 12)  # stage S30: was 16; the card keeps clear of the board's centre
	_grid.add_theme_constant_override("v_separation", 8)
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
		# Stage S30: a figure's column as wide as its widest figure (it was 100 ems), so the card
		# fits beside the board's centre.
	return label


## Shows the panel when the scenario names breakdowns the model has; hides it otherwise.
## Stage S13.2: `only` limits the menu to the breakdowns of one indicator's popup; the menu
## keeps the words it has with every breakdown in it.
func build(play: Dictionary, entries: Dictionary, only: Array = []) -> void:
	_entries = entries
	var keep := selected()
	_names.clear()
	_choice.clear()
	_totals.clear()
	var totals: Variant = play.get("breakdown_totals", {})
	if totals is Dictionary:
		for name in totals:
			var total: Dictionary = entries.get(str(totals[name]), {})
			if not total.is_empty():
				_totals[str(name)] = total
	var shorts := []
	for name in play.get("breakdowns", []):
		var entry: Dictionary = entries.get(str(name), {})
		if entry.is_empty() or (entry.get("dims", []) as Array).size() != 1:
			continue
		_names.append(str(name))
		shorts.append(_short_label(entry))
	var labels := []
	for i in _names.size():
		# Two breakdowns by the same dimension keep their full labels in the menu.
		var label: String = shorts[i]
		if shorts.count(label) > 1:
			label = str(entries[_names[i]].get("label", _names[i]))
		labels.append(label)
	if not only.is_empty():
		var kept := []
		for i in _names.size():
			if only.has(_names[i]):
				kept.append(i)
		_names = kept.map(func(i): return _names[i])
		labels = kept.map(func(i): return labels[i])
	for i in _names.size():
		_choice.add_item(labels[i])
		if _names[i] == keep:
			_choice.select(i)
	_all_name = str(play.get("breakdown_all", ""))
	var all: Dictionary = entries.get(_all_name, {})
	_all = str(all.get("row", ""))
	visible = not _names.is_empty()
	_choice.visible = _names.size() > 1
	_clear()


## "Net income per household, by income decile" gives "By income decile".
static func _short_label(entry: Dictionary) -> String:
	var label := str(entry.get("label", entry.get("name", "")))
	var comma := label.rfind(", ")
	if comma < 0:
		return label
	var tail := label.substr(comma + 2)
	return tail.left(1).to_upper() + tail.substr(1)


func selected() -> String:
	var i := _choice.selected
	return _names[i] if i >= 0 and i < _names.size() else ""


func _clear() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_rows.clear()
	_heads.clear()
	_all_cells.clear()
	_all_bar = null


## The rows follow the cells: one per member of the value's dimension, and with `total` a
## last one for the national value.
func _build_rows(name: String, labels: PackedStringArray, total: bool) -> void:
	_clear()
	_total = _totals.get(name, {})
	# Stage S19: a heading of a word over each column of figures ("This month" stood over
	# figures at an annual rate, and nothing over the third column); _fit_columns names them.
	for i in 5:
		var head := _cell("", Palette.MUTED, false, "caption")
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_heads.append(head)
		_grid.add_child(head)
	for member in labels:
		_rows.append(_row(member, Palette.TEXT))
	if total:
		# Stage S19: the national line is told by its weight (it was in blue, the colour of a link,
		# and is not one).
		var line := _row(str(_total.get("label", "All")) if not _total.is_empty() else "All households", Palette.TEXT)
		line["cells"][0].add_theme_font_override("font", Palette.text(600))
		_all_cells = line["cells"]
		_all_bar = line["bar"]


func _row(text: String, colour: Color) -> Dictionary:
	var cells := [_cell(text, colour, false), _cell("–"), _cell("–"), _cell("", Palette.MUTED)]
	cells[0].custom_minimum_size = Vector2(Palette.em(NAME_WIDTH), 0)
	cells[0].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # stage S30: a long name takes two lines
	for c in cells:
		_grid.add_child(c)
	var bar := Bar.new()
	bar.least = Palette.em(BAR_LEAST)  # stage S30: not bar.gd's 160
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # stage S30: one line tall beside a name on two
	_grid.add_child(bar)
	return {"cells": cells, "bar": bar}


## Stage S19: a column with nothing to show is not drawn: in the first month there is no month
## to change from (a column of dashes, and a lone tick where each bar would be), and the
## change of a rate as a share of itself (poverty "−1.00%") said nothing its points did not.
## The cells stay in the table, empty and without width, so its rows keep their five places.
func _fit_columns(change: bool, percent: bool) -> void:
	var words := ["", "Now", "Change" if change else "", "%" if percent else "", ""]
	for i in _heads.size():
		_heads[i].text = words[i]
		_heads[i].custom_minimum_size = Vector2.ZERO  # stage S30: as wide as its words or its figures
	var lines := _rows.duplicate()
	if not _all_cells.is_empty():
		lines.append({"cells": _all_cells, "bar": _all_bar})
	for line in lines:
		# Stage S30: a column is as wide as its widest figure, and an empty one has no width; the
		# change's at least CHANGE_WIDTH, the room of its verdict's mark before the figure.
		line["cells"][2].custom_minimum_size = Vector2(Palette.em(CHANGE_WIDTH) if change else 0.0, 0)
		line["bar"].marked = change


func _worth(any: bool) -> void:
	if any != worth_showing:
		worth_showing = any
		changed.emit()


## `cells_of(name)` is the bridge's cells(); `latest` and `previous` read result rows.
func refresh(cells_of: Callable, latest: Callable, previous: Callable) -> void:
	_source = [cells_of, latest, previous]
	var name := selected()
	if name == "":
		_worth(false)
		return
	var entry: Dictionary = _entries[name]
	var data: Dictionary = cells_of.call(name)
	var labels: PackedStringArray = data.get("labels", PackedStringArray())
	var now: PackedFloat64Array = data.get("values", PackedFloat64Array())
	if labels.is_empty() or now.size() != labels.size():
		# Before the first month there is nothing to break down.
		_clear()
		_worth(false)
		return
	var before: PackedFloat64Array = data.get("previous", PackedFloat64Array())
	# The national value, for the last line.
	var total: Dictionary = _totals.get(name, {})
	var total_row := str(total.get("row", "")) if not total.is_empty() else _all
	var a: Variant = latest.call(total_row) if total_row != "" else null
	var b: Variant = previous.call(total_row) if total_row != "" else null
	# Stage S19: no last line where the national value is itself one of the groups ("Everyone
	# 19.6%" over "People in poverty 19.6%"): the breakdown reads it, and a row shows it.
	var with_total := total_row != ""
	var total_name := str(total.get("name", "")) if not total.is_empty() else _all_name
	if with_total and a != null and Array(entry.get("inputs", [])).has(total_name):
		for v in now:
			with_total = with_total and not is_equal_approx(v, float(a))
	if _rows.size() != labels.size() or with_total == _all_cells.is_empty():
		_build_rows(name, labels, with_total)
	# A rate's bars are its changes in points; any other figure's, its changes as a share.
	var rate: bool = fmt.is_rate(entry)
	var lengths := []
	var widest := 0.001 if rate else 0.005  # a bar's full width is at least 0.1 points, or a 0.5% change
	var biggest := 0.0
	var top := 0.0
	for i in labels.size():
		var length: Variant = null
		if i < before.size():
			biggest = maxf(biggest, absf(now[i] - before[i]))
			if rate:
				length = now[i] - before[i]
			elif before[i] != 0.0:
				length = now[i] / before[i] - 1.0
		if length != null:
			widest = maxf(widest, absf(length))
		lengths.append(length)
		top = maxf(top, absf(now[i]))
	var all_length: Variant = null
	if with_total and a != null:
		top = maxf(top, absf(float(a)))
		if b != null:
			biggest = maxf(biggest, absf(float(a) - float(b)))
			if rate:
				all_length = float(a) - float(b)
			elif float(b) != 0.0:
				all_length = float(a) / float(b) - 1.0
	_fit_columns(not before.is_empty(), not before.is_empty() and not rate)
	# Stage S17.1: one precision down a column of money: where any row is in whole pounds
	# (£10,000 or more), every row is ("£9,725.42" stood over "£14,596").
	# Stage S19: and one unit: a column in billions is in billions all the way down.
	_whole = false
	_now_unit = fmt.column(entry, top, false)
	_change_unit = fmt.column(entry, biggest)
	if fmt.is_money(entry):
		var unit: float = fmt.factor(entry, false) / float(fmt.minor)
		for v in now:
			_whole = _whole or (absf(v * unit) >= 1e4 and absf(v * unit) < 1e6)
	for i in labels.size():
		var line: Dictionary = _rows[i]
		var was: Variant = before[i] if i < before.size() else null
		_show(line["cells"], line["bar"], entry, now[i], was, lengths[i], widest)
	if _all_cells.size() == 4:
		_show(_all_cells, _all_bar, entry, a, b, all_length, maxf(widest, absf(all_length)) if all_length != null else widest)
	_worth(true)


var _whole := false
var _now_unit := {}
var _change_unit := {}


## One row: the figure now, its change on the month before in the column's unit, the change
## as a share (not for a rate), and the bar, `length` of `widest`.
func _show(cells: Array, bar: Bar, entry: Dictionary, now: Variant, before: Variant, length: Variant, widest: float) -> void:
	var changes: bool = bar.marked
	var shown: Variant = now
	if _whole and now != null:
		var unit: float = fmt.factor(entry, false) / float(fmt.minor)
		shown = roundf(float(now) * unit) / unit
	cells[1].text = fmt.amount_in(entry, shown, _now_unit, false)
	bar.set_better(better)
	bar.fraction = 0.0
	cells[3].text = ""
	if now == null or before == null:
		cells[2].text = "–" if changes else ""
		Palette.verdict(cells[2], "nothing")
		return
	var move := float(now) - float(before)
	var none: bool = fmt.too_small(entry, move, _change_unit)
	cells[2].text = fmt.change_in(entry, move, _change_unit)
	if cells[2].text == "no change":
		# Stage S22: nothing in a column is a muted nought in the column's own form ("0.00 pts").
		cells[2].text = fmt.nought_in(entry, _change_unit) if not _change_unit.is_empty() else fmt.nought(entry, now)
	if not fmt.is_rate(entry) and length != null:
		# Stage S23: a share's change in per cent by format's rule, the sign from the side its bar is on.
		cells[3].text = Format.percent_change(float(length), 2)
	# Stage S19: green when the change is good for the popup's statistic, red when bad, ink
	# where neither can be said; the side of the centre line the bar is on says which way.
	# Stage S25: with the sign that is not colour, by the bar's own rule (Palette.verdict, Bar.verdict).
	var tone := "nothing"
	if not none:
		tone = Bar.verdict(better, move)
		bar.fraction = 0.0 if length == null else float(length) / widest
	Palette.verdict(cells[2], tone)
	bar.queue_redraw()
