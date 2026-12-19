extends VBoxContainer
## Stage S13.2: an indicator's popup (and a budget line's, a top-bar figure's and a
## situation's; stage S13.4 gives interest groups a popup of their own, group_card.gd). The figure large with last month's change;
## its history, with one more series to compare; why it moved (the S6 trace, whose inputs
## open their own popups); its breakdowns where the scenario gives them; and the policies
## that move it most.

const Palette := preload("res://scripts/palette.gd")
const Chart := preload("res://scripts/chart.gd")
const TracePanel := preload("res://scripts/trace_panel.gd")
const BreakdownPanel := preload("res://scripts/breakdown_panel.gd")
const Bar := preload("res://scripts/bar.gd")
const LeverPanel := preload("res://scripts/lever_panel.gd")

## The player followed a cause: an entry's name, or a board key ("policy:...").
signal follow(name: String)

## Stage S13.6: what a figure reads before the first month has run.
const AWAITING := "awaiting the first month's figures"
## Stage S22: the pictogram of a Budget line's popup: the Budget's own, as the top bar's Budget
## button and the board's budget balance carry it (client/icons/balance.svg). "money-stack" is
## a question's (the pay claim's).
const BUDGET_ICON := "balance"

var fmt: RefCounted
var name_shown := ""  # the catalogue entry shown
var row := ""  # its result row, "-" in front when shown negated
var entry := {}
var chart: Chart
var trace: TracePanel
var breakdown: BreakdownPanel
var _figure: Label
var _change: Label
var _compare: OptionButton
var _compare_rows: Array = []  # [row key, label]
var _movers: VBoxContainer
## Stage S19: the sections that are in the popup only while they have something to show.
var _why: Control
var _who: Control
var _mover_bars: Array = []
var _on := false  # a situation: whether it holds now
var _set_off_caps: Label


## `node` is the board node shown, or {} for an entry off the board; `label` its label;
## `breakdowns` the breakdown names that belong to it; `compare` [row key, label] of the
## board's indicators in the same unit; `movers` [[policy key, label, signed strength,
## measured]].
func build(name: String, row_key: String, the_entry: Dictionary, label: String, area: String, icon: Texture2D, entries: Dictionary,
		play: Dictionary, breakdowns: Array, compare: Array, movers: Array) -> void:
	name_shown = name
	row = row_key
	_entries = entries
	entry = the_entry
	# Stage S15.1: a situation is in force or not: no chart of noughts and ones, no trace.
	situation = str(entry.get("situation", "")) != ""
	# Stage S20: a payment of the Budget's is named as the money it is ("Income tax receipts"):
	# under the tax's own name it read as the policy, and "why it moved" listed the households'
	# income tax under "Effect on income tax".
	label = fmt.money_name(entry, label)
	_label = label
	add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	add_child(head)
	# Stage S22: a line of the Budget (money into or out of the government) is headed by the
	# Budget's pictogram, chosen here by name: it had the crossed arrows a situation is headed by.
	if fmt.money_side(entry) != "" and not situation:
		icon = Palette.icon(BUDGET_ICON)
	var badge := TextureRect.new()
	badge.texture = Palette.sized(icon, 56)
	badge.custom_minimum_size = Vector2(56, 56)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.self_modulate = Palette.INK
	head.add_child(badge)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Palette.caps(area if area != "" else _kind_word()))
	var title := Label.new()
	title.text = label
	title.theme_type_variation = "Title"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(title)
	var figures := HBoxContainer.new()
	figures.add_theme_constant_override("separation", 16)
	add_child(figures)
	# Stage S21: the pictogram, the title and the figure stay above the part of the popup that
	# scrolls (the popup moves them out of this card: _after_head counts what is left here).
	_head_parts = [head, figures]
	set_meta("head", _head_parts)
	_figure = Label.new()
	_figure.theme_type_variation = "Figure"
	Palette.set_type(_figure, "headline")  # stage S29: sizes by kind
	figures.add_child(_figure)
	_change = Label.new()
	_change.add_theme_font_override("font", Palette.text(600))
	# Stage S17.1: on the figure's baseline (at the row's foot it hung under it by the figure's
	# own descent).
	var lift := MarginContainer.new()
	lift.size_flags_vertical = Control.SIZE_SHRINK_END
	lift.add_theme_constant_override("margin_bottom", 8)
	lift.add_child(_change)
	figures.add_child(lift)
	if str(entry.get("doc", "")) != "":
		# Stage S31: the first part stands under the name; the rest of the doc is not shown.
		# Stage S31: a reader hears the lead alone, as it is shown. The rest of the doc holds
		# sources and notes for people who write models.
		var said := Palette.content(_muted(Palette.lead(str(entry["doc"]))))
		# Stage S19: a situation's description says what its name means, so it stands under the
		# name, before whether it holds now (after "Not in force" and the statistic, "Output is
		# falling" read as the news).
		if situation:
			titles.add_child(said)
		else:
			add_child(said)
	if situation:
		return
	if row != "":
		var chart_head := HBoxContainer.new()
		chart_head.name = "chart_head"
		chart_head.add_child(Palette.caps("History"))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chart_head.add_child(spacer)
		_compare = OptionButton.new()
		_compare.name = "compare"
		_compare.accessibility_name = "Compare with"  # stage S24: a list is named by what it chooses
		_compare.add_item("Compare with…")
		_compare_rows = compare
		for c in compare:
			_compare.add_item(str(c[1]))
		_compare.visible = not compare.is_empty()
		chart_head.add_child(_compare)
		add_child(chart_head)
		chart = Chart.new()
		chart.fmt = fmt
		chart.custom_minimum_size = Vector2(0, Palette.em(150))  # stage S29: taller with its words
		chart.entry = entry
		# Stage S19: no chart, and no heading over it, until there are two months to join.
		chart.heading = chart_head
		chart.series_removed.connect(func(r: String) -> void:
			if r != row and chart.series.size() > 1:
				chart.series.resize(1)
				chart.queue_redraw())
		add_child(chart)
	# Stage S14.1: the sections under the history open one at a time, so the popup fits the
	# screen without a scroll bar; why it moved is open first.
	# Stage S19: a section is in the popup while it has something to show: "why it moved" from
	# the second month (it stood open over "No history yet"), "who gains" from the first.
	trace = TracePanel.new()
	trace.fmt = fmt
	trace.entries = entries
	trace.subject = label
	_why = Palette.fold("Behind last month's change", trace, true)
	_why.visible = false
	add_child(_why)
	trace.changed.connect(_show_why)
	trace.follow.connect(func(n: String) -> void: follow.emit(n))
	trace.chart.connect(func(r: String) -> void:
		var other_name := _entry_of_row(entries, r)
		var other: Dictionary = entries.get(other_name, {})
		# Stage S20: as the row names it; stage S21: by the board's name for it, as the row has it.
		compare_with(r, fmt.money_name(other, trace.label_of(other_name) if other.has("label") else r)))
	if not breakdowns.is_empty():
		breakdown = BreakdownPanel.new()
		breakdown.fmt = fmt
		_who = Palette.fold("Who gains, who loses", breakdown)
		_who.visible = false
		add_child(_who)
		breakdown.build(play, entries, breakdowns)
		(_who.get_meta("fold") as Callable).call(false)  # build shows the panel: shut again
		breakdown.changed.connect(func() -> void: _who.visible = breakdown.worth_showing)
	if not movers.is_empty():
		_movers = VBoxContainer.new()
		_movers.add_theme_constant_override("separation", 4)
		_list_movers(movers.slice(0, 6))
		# Stage S31: its rows enter the tree when it is first opened.
		add_child(Palette.fold("Driven by", _movers, false, true))
	if _compare != null:
		_compare.item_selected.connect(func(i: int) -> void:
			if i > 0:
				compare_with(str(_compare_rows[i - 1][0]), str(_compare_rows[i - 1][1])))


## Stage S19: the policies that move it most, each a row as in "why it moved": its name, and
## a bar for how strongly a rise in it moves the statistic, left of the centre line when it
## lowers it and right when it raises it, the strongest first. They were a list of names
## behind ▲ and ▼, the mark that also opens and shuts the sections, with nothing to say which
## mattered most. A policy the model links but the game has not measured has no bar.
func _list_movers(movers: Array) -> void:
	var strongest := 0.0
	for m in movers:
		if m[3]:
			strongest = maxf(strongest, absf(float(m[2])))
	if strongest > 0.0:
		var ends := HBoxContainer.new()
		ends.name = "ends"
		ends.add_theme_constant_override("separation", 12)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(Palette.em(230), 0)  # stage S29: a column in ems
		ends.add_child(gap)
		for words in ["Lowers it", "Raises it"]:
			var end := Palette.caps(words)
			end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			end.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if words == "Lowers it" else HORIZONTAL_ALIGNMENT_RIGHT
			ends.add_child(end)
		_movers.add_child(ends)
	for m in movers:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var button := Button.new()
		# Stage S20: a link, as the same list on a group's popup is (in ink it read as a label).
		button.theme_type_variation = "LinkRow"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = str(m[1])
		button.custom_minimum_size = Vector2(Palette.em(230), 0)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var target := str(m[0])
		button.pressed.connect(func() -> void: follow.emit(target))
		line.add_child(button)
		if strongest > 0.0:
			var bar := Bar.new()
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			# The weakest of them still shows which side it is on.
			bar.fraction = signf(float(m[2])) * maxf(absf(float(m[2])) / strongest, 0.02) if m[3] else 0.0
			bar.set_better(_better)
			_mover_bars.append(bar)
			line.add_child(bar)
		_movers.add_child(line)


## The section open now, other than "why it moved", or null.
func _open_fold() -> Control:
	for child in get_children():
		if child != _why and child.has_meta("fold") and (child as Control).visible and (child.get_child(1) as Control).visible:
			return child
	return null


## Stage S19: "why it moved" comes into the popup when it has rows, open unless the player
## has opened another section meanwhile.
func _show_why() -> void:
	if trace.worth_showing and not _why.visible:
		(_why.get_meta("fold") as Callable).call(_open_fold() == null)
	_why.visible = trace.worth_showing


## Stage S19: in the first month there is no "why it moved" to stand open, so the first
## section there is does.
func _open_first() -> void:
	if _why == null or _why.visible or _open_fold() != null:
		return
	for child in get_children():
		if child != _why and child.has_meta("fold") and (child as Control).visible:
			(child.get_meta("fold") as Callable).call(true)
			if is_inside_tree():
				get_tree().call_group("popups", "relayout")
			return


static func _entry_of_row(entries: Dictionary, r: String) -> String:
	for n in entries:
		if str(entries[n].get("row", "")) == r:
			return n
	return r


func _kind_word() -> String:
	if situation:
		return "Situation"
	match str(entry.get("kind", "")):
		"flow":
			# Stage S20: "Revenue" or "Spending", as the Budget's own sections say it.
			var side: String = fmt.money_side(entry)
			return side if side != "" else "Payment"
		"lever":
			return "Policy"
		"account":
			return "Account"
	return "Statistic"


func _muted(words: String) -> Label:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = "Muted"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(Palette.em(420), 0)
	return label


## Stage S15.1: a situation's explanation: the statistic that sets it off, as it stands, a
## link to its node's popup.
func set_off_by(words: String, key: String) -> void:
	var line := HBoxContainer.new()
	line.name = "set_off_by"
	line.add_theme_constant_override("separation", 8)
	var caps := Palette.caps(_set_off_words())
	_set_off_caps = caps
	caps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(caps)
	var link := Button.new()
	link.text = words
	link.theme_type_variation = "Link"
	Palette.set_type(link, "body")
	link.pressed.connect(func() -> void: follow.emit(key))
	line.add_child(link)
	add_child(line)
	move_child(line, _after_head())
	set_off_text = words


## Stage S21: a situation that is a threshold on one value: the value as a mark on a short
## line against the two thresholds (`levels` the bridge's `trigger()`: value, start, end, as
## stored; `above` true when it starts above its start). Called again after each month.
func set_trigger(levels: Dictionary, above: bool) -> void:
	trigger_shown = levels.duplicate()
	if _trigger == null:
		_trigger = TriggerLine.new()
		_trigger.name = "trigger_line"
		var after := find_child("set_off_by", false, false)
		add_child(_trigger)
		move_child(_trigger, after.get_index() + 1 if after != null else mini(_after_head(), get_child_count() - 1))
	_trigger.value = float(levels["value"])
	_trigger.start = float(levels["start"])
	_trigger.end = float(levels["end"])
	_trigger.above = above
	# Stage S25: a mark on a line, not text; beside it "Now" wears the verdict's mark.
	# Stage S26: in the fill of its kind (a drawn mark is a fill, rule 13), hollow for a bad one.
	_trigger.mark = Palette.mark_fill(("good" if str(entry.get("situation", "")) == "good" else "bad") if _on else "neither")
	_trigger.queue_redraw()


var _trigger: TriggerLine
var _head_parts: Array = []


## Stage S21: where the card's body begins: after its head, while the head is still in the card
## (the popup moves it above the part that scrolls).
func _after_head() -> int:
	return _head_parts.filter(func(part): return is_instance_valid(part) and part.get_parent() == self).size()
## For the checks: what `set_trigger` was last given, or {}.
var trigger_shown := {}


## Stage S21: an ink line with a tick at each threshold, named by a word under it, and the
## value now as a mark on it, in the situation's colour while it holds. Values grow to the
## right; the line spans the thresholds and the value with a margin, so the mark is never
## at its very end unless the value is far from both.
class TriggerLine extends Control:
	const Palette := preload("res://scripts/palette.gd")
	const WIDE := 280.0
	const LINE_Y := 20.0  # the line, between a word above it and one below
	var value := 0.0
	var start := 0.0
	var end := 0.0
	var above := true
	var mark := Palette.INK

	## Stage S29: the line and its words grow with the text (k), as the card round it does.
	var k := Palette.text_scale

	func _init() -> void:
		custom_minimum_size = Vector2(roundf(WIDE * k), roundf(40.0 * k))
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Where a value stands along the line.
	func x_of(v: float) -> float:
		var lo := minf(value, minf(start, end))
		var hi := maxf(value, maxf(start, end))
		var span := hi - lo
		if span <= 0.0:
			span = maxf(absf(hi) * 0.2, 1e-9)
		lo -= span * 0.15
		hi += span * 0.15
		return 8.0 + (v - lo) / (hi - lo) * (roundf(WIDE * k) - 16.0)

	func _draw() -> void:
		var font: Font = Palette.text(500)
		var px := Palette.type_size("tick")
		var wide := roundf(WIDE * k)
		var line_y := roundf(LINE_Y * k)
		draw_line(Vector2(8, line_y), Vector2(wide - 8.0, line_y), Palette.INK, 2.0)
		var ticks := [[start, "starts"]]
		if end != start:
			ticks.append([end, "ends"])
		var placed := []
		for i in ticks.size():
			var x := x_of(float(ticks[i][0]))
			draw_line(Vector2(x, line_y - 6.0), Vector2(x, line_y + 6.0), Palette.INK, 2.0)
			var word := str(ticks[i][1])
			var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var left := clampf(x - w / 2.0, 0.0, wide - w)
			# The second word goes above the line when it would run into the first below it.
			var high: bool = i == 1 and not placed.is_empty() and absf(left - float(placed[0])) < w + 8.0
			draw_string(font, Vector2(left, line_y - roundf(9.0 * k) if high else line_y + roundf(19.0 * k)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)
			placed.append(left)
		var at := x_of(value)
		var diamond := PackedVector2Array([Vector2(at, line_y - 7.0), Vector2(at + 6.0, line_y),
			Vector2(at, line_y + 7.0), Vector2(at - 6.0, line_y)])
		if mark == Palette.WORSE:
			# Stage S26: a bad situation's mark is hollow (rule 17): card stock edged in its red.
			draw_colored_polygon(diamond, Palette.CARD)
			diamond.append(diamond[0])
			draw_polyline(diamond, mark, 2.5, true)
		else:
			draw_colored_polygon(diamond, mark)


## Stage S15.5: "See also": the statistics off the board this one stands for, each a link
## (`items` [[label, entry name]]).
func set_see_also(items: Array) -> void:
	see_also = items.map(func(i): return str(i[0]))
	if items.is_empty():
		return
	var line := HBoxContainer.new()
	line.name = "see_also"
	line.add_theme_constant_override("separation", 8)
	var caps := Palette.caps("See also")
	caps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(caps)
	for item in items:
		var link := Button.new()
		link.name = "see_" + str(item[1])
		link.text = str(item[0])
		link.theme_type_variation = "Link"
		Palette.set_type(link, "body")
		var target := str(item[1])
		link.pressed.connect(func() -> void: follow.emit(target))
		line.add_child(link)
	add_child(line)
	# Stage S17.1: always above the history's heading (a statistic with no description had it
	# between the heading and its chart).
	var head := find_child("chart_head", false, false)
	move_child(line, head.get_index() if head != null else mini(3, get_child_count() - 1))


## Stage S19: what stands before a situation's statistic: it set the situation off only if the
## situation holds ("Not in force" stood over "Triggered by Growth −0.4%").
func _set_off_words() -> String:
	return "Triggered by" if _on else "Depends on"


## For the checks: the labels "See also" lists.
var see_also: Array = []


## For the checks: the "Triggered by" line's words, or "".
var set_off_text := ""
## Stage S15.1: true for a situation's popup; `since` says from when (set by the screen).
var situation := false
var since := ""


## Last month's value and change; `value_of` and `before_of` read result rows.
## Stage S43.10: a figure that means nothing now (the board's `known` row is false) is a dash.
func unknown() -> void:
	_figure.text = "–"
	_change.text = ""


func refresh(value_of: Callable, before_of: Callable, better: String) -> void:
	# Stage S19: one rule of colour through the popup: green is good for this statistic, red
	# bad, ink where neither can be said. The rows of each section follow the headline.
	_better = better
	if trace != null:
		trace.better = better
	if breakdown != null:
		breakdown.better = better
	for bar in _mover_bars:
		bar.set_better(better)
	if row == "":
		_figure.text = "–"
		return
	var now: Variant = value_of.call(row)
	var was: Variant = before_of.call(row)
	if situation:
		# Stage S19: a situation holds now or does not ("in force" is said of laws), in the
		# colour of its pennant when it does.
		_on = now == true
		_figure.text = "Now" if _on else "Not now"
		Palette.set_type(_figure, "figure")
		# Stage S25: with the verdict's mark before it (Palette.verdict), as every good or bad figure.
		Palette.verdict(_figure, ("good" if str(entry.get("situation", "")) == "good" else "bad") if _on else "neither")
		_change.text = since
		Palette.verdict(_change, "nothing")
		if _set_off_caps != null:
			_set_off_caps.text = _set_off_words().to_upper()
		return
	_figure.text = fmt.value(entry, now, true, false)
	# Stage S13.6: before the first month has run there is no figure yet, and it says so.
	# Stage S20: in the first month, with no month to change from, nothing is said ("no change
	# yet"); a change is in the headline figure's own unit and places ("352.7m ▼ −0.6m", where
	# it was "▼ −562,277"; "−0.20 pts", as the tables under it).
	_change.text = AWAITING if now == null else ""
	Palette.verdict(_change, "nothing")
	if now != null and was != null and typeof(now) != TYPE_BOOL:
		# Stage S22: a change is its sign and its figure, in the good or bad colour, as the top bar,
		# the report and the Budget have it ("▲ +£1.06bn" carried an arrow beside its sign); one
		# that did not move is a muted nought in the figure's own form ("0.00 pts on last month",
		# where "no change on last month" stood in words).
		var d := float(now) - float(was)
		var said: String = fmt.figure_change(entry, now, d)
		if said != "no change":
			_change.text = said + " on last month"
			Palette.verdict(_change, Bar.verdict(better, d))  # stage S25: with its mark
		else:
			_change.text = fmt.nought(entry, now) + " on last month"


## The history: this figure, and the one it is compared with.
func show_history(steps: PackedInt64Array, markers: Array, series_of: Callable) -> void:
	if chart == null:
		return
	var first := chart.series.is_empty()
	if first:
		# Stage S21: in the legend by the name the card was opened with, as its title ("GDP", where
		# the model's "Output (GDP)" stood beside a title saying "GDP").
		chart.series = [{"row": row, "label": _label if _label != "" else str(entry.get("label", row)), "values": PackedFloat64Array(), "color": Palette.BLUE}]
	for s in chart.series:
		var values: PackedFloat64Array = series_of.call(str(s["row"]).trim_prefix("-"))
		var sign := -1.0 if str(s["row"]).begins_with("-") else 1.0
		var k: float = fmt.factor(s.get("entry", entry))  # stage S20: each at the rate its own unit is shown
		for i in values.size():
			values[i] *= sign * k
		s["values"] = values
	chart.set_data(steps, markers)
	_series_of = series_of
	_steps = steps
	_markers = markers
	# Stage S27: by the chart's own rule (chart.gd worth_showing: three points), not two.
	if not chart.worth_showing():
		_open_first.call_deferred()


var _better := ""
var _label := ""  # stage S21: the name the card was opened with (its title)
var _series_of: Callable
var _steps := PackedInt64Array()
var _markers: Array = []
var _entries := {}


## Adds one more series to the chart, a comparison; a second comparison replaces the first.
## Stage S20: one of another unit, or of another size, too (from "why it moved"): the chart
## gives it a scale of its own on the right (chart.split).
## Stage S27: drawn in the chart's comparison ink (chart.gd COMPARE), which carries no verdict;
## it was brick, the red of the worse.
func compare_with(r: String, label: String) -> void:
	if chart == null or r == row:
		return
	var other: Dictionary = _entries.get(_entry_of_row(_entries, r.trim_prefix("-")), {})
	if chart.series.size() > 1:
		chart.series.resize(1)
	chart.series.append({"row": r, "label": label, "values": PackedFloat64Array(), "color": chart.COMPARE, "entry": other})
	if _series_of.is_valid():
		show_history(_steps, _markers, _series_of)
