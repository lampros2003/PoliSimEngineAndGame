extends PanelContainer
## "Why did this change?" Shows what moved a figure last month, input by input, and lets
## the player follow any input to its own causes.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Bar := preload("res://scripts/bar.gd")
const LeverPanel := preload("res://scripts/lever_panel.gd")  # stage S20: its pictogram helpers

signal follow(name: String)
signal back
signal chart(row: String)
## Stage S19: what there is to show changed (see `worth_showing`).
signal changed

## The width kept for "Compare" at the end of a row, so the figures before it line up.
const COMPARE_WIDTH := 72.0
## Stage S30: a row's name (it wraps onto two lines), the least of its bar and its figure, so the
## card fits beside the board's centre (popup.gd NARROWEST).
const NAME_WIDTH := 208.0
const BAR_LEAST := 88.0
const FIGURE_WIDTH := 88.0

var fmt: RefCounted
var entries := {}  # name -> catalogue entry
var trail: PackedStringArray = []
## Stage S19: the statistic as its popup names it, for the head of the column of figures:
## each is an input's effect on that statistic, not the input's own change ("Public sector
## spending −£4.13bn" under Budget balance, in a month when spending rose).
var subject := ""
## Stage S19: which way is better for the statistic ("high", "low" or ""): a bar is sage when
## its effect was good for it, brick when bad, ink where neither can be said (bar.gd).
var better := "":
	set(value):
		better = value
		for bar in _bars:
			bar.set_better(value)
## Stage S19: true when the panel has rows (or the engine's own word) to show: its popup
## leaves the section out until then, where it stood open over "No history yet".
var worth_showing := false

var _title: Label
var _crumbs: Label
var _summary: Label
var _columns: HBoxContainer
var _effect_on: Label
var _compare_gap: Control
var _rows: VBoxContainer
var _note: Label
var _back: Button
var _bars: Array = []


## Built at once (stage S13.2), so a popup can fill it before it is on screen.
func _init() -> void:
	# Stage S13.2: inside an indicator's popup, which carries the title and Back.
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_title = Label.new()
	_title.text = "Why did it change?"
	_title.theme_type_variation = "Title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_back = Button.new()
	_back.text = "Back"
	_back.theme_type_variation = "Link"
	_back.disabled = true
	_back.pressed.connect(func() -> void: back.emit())
	head.add_child(_back)
	head.visible = false
	_crumbs = Label.new()
	_crumbs.add_theme_color_override("font_color", Palette.MUTED)
	Palette.set_type(_crumbs, "caption")  # stage S29: by its kind
	_crumbs.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_crumbs.visible = false
	box.add_child(_crumbs)
	_summary = Label.new()
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.text = ""
	_summary.visible = false
	box.add_child(_summary)
	# Stage S19: the head of the column of figures, ending where they end.
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", 12)
	_columns.visible = false
	box.add_child(_columns)
	_effect_on = Palette.caps("")
	_effect_on.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_effect_on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.add_child(_effect_on)
	_compare_gap = Control.new()
	_compare_gap.custom_minimum_size = Vector2(Palette.em(COMPARE_WIDTH), 0)
	_columns.add_child(_compare_gap)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 4)
	box.add_child(_rows)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Palette.MUTED)
	Palette.set_type(_note, "caption")
	_note.visible = false
	box.add_child(_note)


## Stage S21: a statistic by the name the board gives it ("GDP", "The young"), where the board
## shows it; else by the model's ("Output (GDP)" stood under a popup titled "GDP").
func label_of(name: String) -> String:
	if _board_names.is_empty():
		for node in LeverPanel._board_nodes(self).values():
			if str(node.get("kind", "")) in ["indicator", "group"] and str(node.get("name", "")) != "":
				_board_names[str(node["name"])] = str(node.get("label", ""))
	var shown := str(_board_names.get(name, ""))
	return shown if shown != "" else str(entries.get(name, {}).get("label", name))


var _board_names := {}  # entry name -> the board's label for it (filled once on the screen)


## Stage S10.5: for `x__k`, a state a lag `x` makes, what the lag follows and `k`: the
## state holds that value as it was k months back. Empty for anything else.
func lag_part(symbol: String) -> Array:
	var lag := str(entries.get(symbol, {}).get("lag", ""))
	if lag == "" or not symbol.begins_with(lag + "__"):
		return []
	var follows: PackedStringArray = entries.get(lag, {}).get("lagged_inputs", PackedStringArray())
	if follows.is_empty():
		return []
	return [follows[0], int(symbol.substr(lag.length() + 2))]


func show_waiting(name: String) -> void:
	_title.text = label_of(name)
	_say("Loading…", false)


func show_error(name: String, message: String) -> void:
	_title.text = label_of(name)
	_clear()
	_note.text = ""
	_note.visible = false
	# Stage S19: with no history yet there is nothing to show, and the section is left out.
	if message.contains("not enough history"):
		_say("No history yet", false)
	else:
		_say(message, true)


## The one line in place of the rows: the engine's own message, or while waiting.
func _say(words: String, worth: bool) -> void:
	_summary.text = words
	_summary.visible = worth and words != ""
	_columns.visible = false
	worth_showing = worth
	changed.emit()


func _clear() -> void:
	for child in _rows.get_children():
		child.queue_free()
	_bars.clear()


## Stage S19: the rows are the inputs that moved it, each with its effect on the statistic in
## the column's one unit, largest first; what no one input explains is a last row, "Other",
## when it is more than a rounding. The sentence that opened the panel repeated the headline,
## and the lines under it named what had not moved: both are gone.
func show_explanation(e: Dictionary) -> void:
	var name: String = e["name"]
	var entry: Dictionary = entries.get(name, {})
	_back.disabled = trail.size() <= 1
	_crumbs.text = " › ".join(Array(trail).map(func(n): return label_of(n))) if trail.size() > 1 else ""
	_crumbs.visible = _crumbs.text != ""
	_title.text = label_of(name)
	_summary.text = ""
	_summary.visible = false
	_clear()
	var lines: Array = []  # {text, symbol, effect, tip, follow, row}
	var biggest := 0.0
	for part in e["parts"]:
		var effect: Variant = part["effect"]
		# An input that did not move it is not listed; one whose effect could not be told apart
		# is in "Other".
		if effect == null or float(effect) == 0.0:
			continue
		var symbol: String = part["symbol"]
		var line := {"effect": float(effect), "tip": "", "follow": false, "row": ""}
		# Stage S20: a line of the Budget by the money it is ("Income tax receipts"), as its popup is titled.
		line["text"] = part["label"] if symbol == "" else fmt.money_name(entries.get(symbol, {}), label_of(symbol)) + (" (last month)" if part["lagged"] else "")
		# A lag's state is shown, and followed, as the value it holds from months back.
		var lagged := lag_part(symbol)
		if not lagged.is_empty():
			var months: int = lagged[1] + (1 if part["lagged"] else 0)
			line["text"] = "%s (%d month%s before)" % [label_of(lagged[0]), months, "" if months == 1 else "s"]
			symbol = lagged[0]
		var input_entry: Dictionary = entries.get(symbol, {})
		if symbol == name:
			# Stage S19: a level that builds on itself (a waiting list, a debt) has its own earlier
			# move among its inputs: what it would have done with everything else as the month
			# before. Under the statistic's own name that read as the headline said twice.
			line["text"] = "Already under way"  # stage S52: it read "Unchanged +27,269"
		elif symbol != "":
			line["follow"] = str(input_entry.get("kind", "")) in ["var", "flow", "state", "account"]
			# Stage S20: a policy's setting is named by what changed in it ("Basic rate 20.0% →
			# 23.0%"): by its name alone a lever of one setting read as the policy, or as the very
			# payment it moved ("Fuel duty" under fuel duty's receipts).
			if str(input_entry.get("kind", "")) == "lever" and lagged.is_empty() and not part["lagged"] and part["now"] != null and part["before"] != null \
					and not is_equal_approx(float(part["now"]), float(part["before"])):
				line["text"] = "%s %s → %s" % [label_of(symbol), fmt.value(input_entry, part["before"], false, false), fmt.value(input_entry, part["now"], false, false)]
			line["tip"] = "Now %s, before %s" % [fmt.value(input_entry, part["now"]), fmt.value(input_entry, part["before"])]
			line["row"] = str(input_entry.get("row", ""))
		line["symbol"] = symbol
		lines.append(line)
		biggest = maxf(biggest, absf(line["effect"]))
	var rest := float(e["remainder"])
	var unit: Dictionary = fmt.column(entry, maxf(biggest, absf(rest)))
	if absf(rest) > biggest * 0.005 and not fmt.too_small(entry, rest, unit):
		lines.append({"text": "Other", "symbol": "", "effect": rest, "tip": "", "follow": false, "row": ""})
		biggest = maxf(biggest, absf(rest))
	var comparing := lines.any(func(l): return l["row"] != "")
	var widest := Palette.em(FIGURE_WIDTH)  # stage S30: as a group card's figures (was 110)
	if is_inside_tree():
		var font := get_theme_font("font", "Label")
		for line in lines:
			# Stage S25: and the room of the verdict's mark before it (Palette.verdict), inside the column.
			widest = maxf(widest, ceilf(font.get_string_size(fmt.change_in(entry, line["effect"], unit), HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size", "Label")).x)
				+ Palette.mark_room(get_theme_font_size("font_size", "Label")))
	for line in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var name_button := Button.new()
		name_button.text = line["text"]
		name_button.theme_type_variation = "ReportLine"  # stage S13.6: tinted under the pointer
		name_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Stage S14.5: a long name wraps onto a second line, never cut.
		name_button.custom_minimum_size = Vector2(Palette.em(NAME_WIDTH), 0)  # stage S29: columns in ems
		name_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # stage S30: the room a wider card has, shared with the bar
		name_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_button.disabled = not line["follow"]
		Focus.tip(name_button, line["tip"])
		name_button.accessibility_name = "%s, %s" % [line["text"], fmt.change_in(entry, line["effect"], unit)]  # stage S24: with its figure
		if line["follow"]:
			# Stage S20: a row that opens its own causes is in the blue of a link (in ink it read
			# as a label, beside "Other" and "Carried over", which open nothing).
			name_button.add_theme_color_override("font_color", Palette.BLUE)  # a link: the row opens its own causes
			name_button.add_theme_color_override("font_hover_color", Palette.LINK_HOVER)
			name_button.add_theme_color_override("font_focus_color", Palette.BLUE)  # a link: the row opens its own causes
			name_button.add_theme_color_override("font_pressed_color", Palette.LINK_HOVER)
			var target: String = line["symbol"]
			name_button.pressed.connect(func() -> void: follow.emit(target))
		# Stage S20: a group of voters' approval is named after its pictogram, as on the board.
		if line["symbol"] != "":
			LeverPanel.with_pictogram(name_button, LeverPanel.group_pictogram(self, line["symbol"]))
		row.add_child(name_button)
		var bar := Bar.new()
		bar.least = Palette.em(BAR_LEAST)  # stage S30: not bar.gd's 160, which made the card 664 wide
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.set_better(better)
		# Stage S17.1: no bar beside a move too small to show (it had a sliver of one).
		bar.fraction = 0.0 if fmt.too_small(entry, line["effect"], unit) else float(line["effect"]) / biggest
		_bars.append(bar)
		row.add_child(bar)
		var amount := Label.new()
		amount.custom_minimum_size = Vector2(widest, 0)
		amount.clip_text = true
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.text = fmt.change_in(entry, line["effect"], unit)
		# Stage S22: the figure in its bar's colour, and again when `better` comes (bar.gd).
		bar.figure = amount
		row.add_child(amount)
		if line["row"] != "":
			var plot := Button.new()
			plot.text = "Compare"
			plot.accessibility_name = "Compare with %s" % line["text"]  # stage S24: which, to a reader hearing one of many
			plot.theme_type_variation = "Link"
			plot.custom_minimum_size = Vector2(Palette.em(COMPARE_WIDTH), 0)
			plot.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var input_row: String = line["row"]
			plot.pressed.connect(func() -> void: chart.emit(input_row))
			row.add_child(plot)
		elif comparing:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(Palette.em(COMPARE_WIDTH), 0)
			row.add_child(gap)
		_rows.add_child(row)
	_effect_on.text = ("Effect on " + (subject if subject != "" else label_of(name))).to_upper()
	_compare_gap.visible = comparing
	_columns.visible = not lines.is_empty()
	_note.text = ""  # Stage S31: the note "This is ..." is no longer shown
	_note.visible = _note.text != ""
	worth_showing = not lines.is_empty() or _note.visible
	changed.emit()
