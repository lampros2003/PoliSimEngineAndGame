extends PanelContainer
## Stage S13.6: the month's report: the bills that passed, failed or were refused; the few
## figures that moved most against their own usual movement, with direction in good or bad
## colour; any situation that began or ended. Each line opens its node's popup.
##
## Stage S14.1: a window over the board, never beside it: the board keeps its size. It opens
## by itself only when the months played have something to tell (main.gd decides), from the
## date on the top bar, which also opens it again. It stays until closed (Close, Esc, a line
## clicked, the next month), and takes no room from anything.
##
## Stage S19: two columns. A line's name is on the left, in the links' blue when it opens
## something; what became of it (a signed figure, "passed", "began") is on the right, set to
## the right-hand edge and in good or bad colour. Figures trailed their names at a ragged
## place behind an arrow that said the sign again, and it was the name that was coloured.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")  # stage S35
const PopupCard := preload("res://scripts/popup.gd")  # stage S27: for its sign that a card scrolls

## A line was pressed: a board key ("policy:...", "indicator:...", "group:...") or
## "entry:<name>" for a value off the board.
signal line_pressed(key: String)

const WIDTH := 460.0
## The most room a line's right-hand column takes; longer words there wrap.
const FIGURE_MOST := 190.0
## Stage S31: the width of a bill's price column (the coin and its figure), in px at 100% text.
const COST_COLUMN := 64.0

## For the checks: the lines shown, as text.
var lines_shown: PackedStringArray = []
var title := ""
## Where it stands: below the top bar and the strip, under the date.
var top_margin := 0.0
var _sections: Array = []  # [heading, [{text, tone, key, name, figure}], note]
var _box: VBoxContainer
var _head: Label
var _kicker: Label  # "The month's report", over a single month's heading
var _tween: Tween
## Stage S27: the lines scroll under the head when the report would pass the window's foot (a
## month of several bills, each with its price, a situation, an election and capital's account
## ran off a 1366x768 screen), with the house's sign that there is more below (popup.gd
## MoreBelow, rule 16); the kicker, the heading and Close stay above what scrolls.
var _scroll: ScrollContainer
var _more: Control
## The room kept under the report at the window's foot.
const FOOT := 16.0


func _ready() -> void:
	name = "month_report"
	visible = false
	add_theme_stylebox_override("panel", Palette.card(0, 6, 2))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	var bar_margin := MarginContainer.new()
	for side in ["left", "right"]:
		bar_margin.add_theme_constant_override("margin_" + side, 24)
	bar_margin.add_theme_constant_override("margin_top", 16)
	column.add_child(bar_margin)
	var bar := HBoxContainer.new()
	bar_margin.add_child(bar)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(titles)
	_kicker = Palette.caps("The month's report")
	titles.add_child(_kicker)
	_head = Label.new()
	_head.theme_type_variation = "Title"
	Palette.set_type(_head, "report_head")  # stage S29: by its kind
	# Stage S24: a screen reader reads the heading out when a month's report comes.
	_head.accessibility_live = AccessibilityServer.LIVE_POLITE
	titles.add_child(_head)
	var close := Button.new()
	close.name = "close"
	close.text = "Close  ✕"
	close.accessibility_name = "Close"  # stage S24: not "Close multiplication sign"
	close.theme_type_variation = "Link"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(dismiss)
	bar.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.name = "lines"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true  # what the keyboard reaches is scrolled into view
	column.add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 16)
	_scroll.add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_box.custom_minimum_size.x = Palette.em(WIDTH) - 48.0  # stage S29: in ems
	margin.add_child(_box)
	# A line that wraps once laid out makes the lines taller than they were measured.
	margin.minimum_size_changed.connect(_place_soon)
	var more := PopupCard.MoreBelow.new()
	add_child(more)
	more.watch(_scroll)
	_more = more
	get_viewport().size_changed.connect(_place)


## Stage S25: an arrow on a line of the report stays on the report (Up on its first line lit
## the board behind it). Tab goes on as before: the report is no modal card.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		var owner := get_viewport().gui_get_focus_owner()
		if owner != null and is_ancestor_of(owner):
			Focus.kept_inside(self, event, false)


## Fills the report: `sections` is [[heading, [{text, tone ("good", "bad", "plain",
## "notice"), key}], note]], empty sections left out. It is not shown until reopen().
## A line with a `name` is set in two columns: the name, and its `figure` in the tone's colour;
## one without is its `text` alone. Stage S20: a report of several months (`span`) is headed by
## its span alone ("Jul 2025 to Nov 2025" under "The month's report" said one month and showed
## five). A line of tone "ask" (a question that stopped the run) is in the waiting colour (Palette.PENDING).
## Stage S22: both wear a kicker, a span's in the plural ("The months' report" over "July 2025 to
## November 2025"), so the two read as one sheet.
## Stage S27: a run cut short says by how much in its kicker (`cut`, "5 of 12 months": "The months'
## report · 5 of 12 months"); main puts what stopped it first in the report.
func set_report(heading: String, sections: Array, span := false, cut := "") -> void:
	title = heading
	_sections = sections
	_cut = cut
	_kicker.text = (("The months' report" if span else "The month's report") + ((" · " + cut) if cut != "" else "")).to_upper()
	_build()


## Stage S27: for the checks: how far short a run of months stopped ("5 of 12 months"), or "".
var _cut := ""


func cut_short() -> String:
	return _cut


## Fills the report and opens it.
func show_report(heading: String, sections: Array) -> void:
	set_report(heading, sections)
	reopen()


func has_report() -> bool:
	return title != ""


## Opens the last report again, growing from the date at the top left.
func reopen() -> void:
	if title == "":
		return
	visible = true
	reset_size()
	_place()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	pivot_offset = Vector2.ZERO
	scale = Vector2(0.92, 0.92)
	modulate.a = 0.0
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.12)
	_tween.tween_property(self, "modulate:a", 1.0, 0.1)


func dismiss() -> void:
	if not visible:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false
	scale = Vector2.ONE
	modulate.a = 1.0


## Stage S30: the report placed again after its lines change size, at most once a frame: a layout
## that swings between two sizes is then placed once a frame, and never fills the message queue.
var _place_queued := false
var _place_missed := false


func _place_soon() -> void:
	if _place_queued:
		_place_missed = true
		return
	_place_queued = true
	_place_once.call_deferred()


func _place_once() -> void:
	_place()
	if not is_inside_tree():
		_place_queued = false
		return
	get_tree().process_frame.connect(func() -> void:
		_place_queued = false
		if _place_missed:
			_place_missed = false
			_place_soon(), CONNECT_ONE_SHOT)


func _place() -> void:
	if not visible:
		return
	position = Vector2(16.0, top_margin + 10.0)
	# Stage S27: the lines as tall as they are, or as the window leaves under the head.
	var lines: float = (_scroll.get_child(0) as Control).get_combined_minimum_size().y
	var head: float = get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var high := (get_parent() as Control).size.y if get_parent() is Control else get_viewport_rect().size.y  # the window main fills
	var room := high - position.y - FOOT - head
	var tall := maxf(minf(lines, room), 0.0)
	if not is_equal_approx(_scroll.custom_minimum_size.y, tall):
		_scroll.custom_minimum_size.y = tall
	_scroll.custom_minimum_size.x = Palette.em(WIDTH)
	reset_size()


## Stage S27: for the checks: true while the sign that the lines go on below shows.
func more_below() -> bool:
	return _more != null and bool(_more.call("showing"))


func _build() -> void:
	# Stage S20: out of the box at once, not only queued to be freed: the card was sized with the
	# last report's lines still in it, and stood taller than its own lines after a second report.
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	lines_shown.clear()
	_box.custom_minimum_size.x = Palette.em(WIDTH) - 48.0  # stage S29: at the size of text now
	_head.text = title
	accessibility_name = "%s, %s%s" % ["The months' report" if _kicker.text.begins_with("THE MONTHS'") else "The month's report", title, (", " + _cut) if _cut != "" else ""]  # stage S24: where a reader is
	var any := false
	for section in _sections:
		var items: Array = section[1]
		if items.is_empty():
			continue
		any = true
		var caps := Palette.caps(str(section[0]))
		if _box.get_child_count() > 0:
			caps.custom_minimum_size.y = Palette.em(30.0)  # stage S29: the gap before a section, in ems
			caps.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_box.add_child(caps)
		for item in items:
			_box.add_child(_line(item))
			lines_shown.append(str(item["text"]))
		if section.size() > 2 and str(section[2]) != "":
			var note := Label.new()
			note.text = str(section[2])
			note.theme_type_variation = "Muted"
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = Palette.em(WIDTH) - 48.0
			_box.add_child(note)
	if not any:
		var quiet := Label.new()
		quiet.text = "A quiet month."
		quiet.theme_type_variation = "Muted"
		_box.add_child(quiet)
	_scroll.scroll_vertical = 0
	_place()


func _line(item: Dictionary) -> Button:
	var key := str(item.get("key", ""))
	var figure := str(item.get("figure", "")) if item.has("name") else ""
	var tone := str(item.get("tone", "plain"))
	var ask := tone == "ask"
	var wide := Palette.em(WIDTH) - 48.0
	var button := Button.new()
	button.theme_type_variation = "ReportLine"
	button.text = str(item.get("name", item["text"]))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.x = wide
	# A line that opens something is a link, and looks it; one that opens nothing is plain ink.
	# Stage S20: a question waiting in the waiting colour that reads as text (Palette.PENDING).
	for state in ["font_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Palette.PENDING if ask else (Palette.BLUE if key != "" else Palette.INK))
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Palette.INK if ask else (Palette.LINK_HOVER if key != "" else Palette.INK))
	if ask:
		button.add_theme_font_override("font", Palette.text(600))
	button.disabled = key == ""
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if key != "" else Control.CURSOR_ARROW
	button.pressed.connect(func() -> void:
		dismiss()
		line_pressed.emit(key))
	if figure == "":
		return button
	if item.has("price"):
		return _bill_line(button, item, figure, tone, wide)
	# What became of it, at the right: its own width, or FIGURE_MOST and wrapped. The button's
	# own words keep clear of it, by the room at their right.
	var font := Palette.text(600)
	var natural := ceilf(font.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("body")).x) + 2.0
	# Stage S25: and the room of the verdict's mark before it, so a mark never hangs into the name.
	var mark := Palette.mark_room(Palette.type_size("body"))
	# Stage S28: what will not fit the column on the name's line ("introduced at Minimum service
	# levels") has a line of its own under the name, set to the same right-hand edge, with its price
	# under it; wrapped beside the name it broke into two ragged lines with the price under them and
	# the name floating at their middle (S28.1, finding 10). A short one ("passed", "voted down,
	# 324–326") stays on the name's line, so the column of outcomes and prices keeps its edge.
	var own_line := natural > FIGURE_MOST
	var room := minf(natural, (wide - 16.0 - mark - 16.0) if own_line else FIGURE_MOST)
	var label := Label.new()
	label.name = "figure"
	label.text = figure
	label.add_theme_font_override("font", font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var keep := StyleBoxEmpty.new()  # stage S25: the mark's room inside the label, so wrapped words keep it too
	keep.content_margin_left = mark
	label.add_theme_stylebox_override("normal", keep)
	# Stage S25: the colour with the verdict's mark (Palette.verdict), after the alignment.
	# Stage S27: "nothing" for a nought in its column (an account's line that is nought), muted.
	Palette.verdict(label, {"good": "good", "bad": "bad", "notice": "bad", "nothing": "nothing"}.get(tone, "neither"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if natural > room:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.anchor_left = 1.0
	label.anchor_right = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = -(8.0 + room + mark)
	label.offset_right = -8.0
	label.offset_top = 4.0
	label.offset_bottom = -4.0
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.add_child(label)
	# Stage S21: what the month's bills did to the figure ("from your bills +2.10 pts"), small and
	# muted under it; nothing in a month with no bill.
	var aside := str(item.get("aside", ""))
	# Stage S27: a bill's line carries what it cost, the coin and its price under what became of it,
	# in the aside's place ("🪙 8.6"; "🪙 0.0" for a bill voted down or refused, which costs nothing),
	# so the month's bills add up to the capital's own account below them.
	var priced := item.has("price")
	if priced:
		aside = "%.1f" % float(item["price"])
	# Stage S24: the figure at the right is the line's own to a screen reader (it read the name alone).
	button.accessibility_name = "%s, %s%s" % [button.text, figure, (", " + (("cost %s political capital" % aside) if priced else aside)) if aside != "" else ""]
	var below := 0.0
	if aside != "":
		var holder := HBoxContainer.new()
		holder.name = "aside_line"
		holder.alignment = BoxContainer.ALIGNMENT_END
		holder.add_theme_constant_override("separation", 4)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.anchor_left = 1.0
		holder.anchor_right = 1.0
		holder.anchor_top = 1.0
		holder.anchor_bottom = 1.0
		holder.offset_left = -(8.0 + FIGURE_MOST)
		holder.offset_right = -8.0
		holder.offset_top = -24.0
		holder.offset_bottom = -4.0
		holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		button.add_child(holder)
		if priced:
			var coin := TextureRect.new()
			coin.name = "coin"
			coin.texture = Palette.icon("capital", 14)
			coin.custom_minimum_size = Vector2(14, 14)
			coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin.self_modulate = Palette.MUTED
			coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(coin)
		var small := Label.new()
		small.name = "aside"
		small.text = aside
		small.theme_type_variation = "Muted"
		Palette.set_type(small, "aside")
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		small.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(small)
		below = 16.0
		label.offset_bottom = -4.0 - below
	var beside := 0.0 if own_line else room + mark + 16.0  # the room the name leaves at its right
	var named := Palette.text(500).get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, wide - 16.0 - beside - 16.0, Palette.type_size("body")).y
	var figured := font.get_multiline_string_size(figure, HORIZONTAL_ALIGNMENT_RIGHT, room, Palette.type_size("body")).y
	var under := 0.0  # stage S28: the room under the name for an outcome on its own line
	if own_line:
		label.anchor_bottom = 0.0
		label.offset_top = 4.0 + ceilf(named) + 2.0
		label.offset_bottom = label.offset_top + ceilf(figured)
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		under = ceilf(figured) + 2.0
		button.custom_minimum_size.y = ceilf(named) + under + 8.0 + below
	else:
		# Beside a name of more lines than it has, the figure stands on the name's first line.
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if named > figured + 1.0 else VERTICAL_ALIGNMENT_CENTER
		# Stage S30: as tall as the name's lines too. A name that wrapped, in a line measured by its
		# figure alone, grew once laid out, and the report placed itself again without end ("A
		# minister accused of bullying" beside "Accept their resignation" crashed the game).
		button.custom_minimum_size.y = ceilf(maxf(figured, named)) + 8.0 + below
	button.ready.connect(func() -> void:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box := button.get_theme_stylebox(state).duplicate() as StyleBox
			box.content_margin_right = 8.0 + beside
			if own_line:
				box.content_margin_bottom += under + below  # the name keeps to its own line, at the top
			button.add_theme_stylebox_override(state, box))
	return button


## Stage S31: a bill's line, on one grid for every bill: its name on the first line; under it,
## what became of it at the left (wrapped in its own column when long) and the coin and its price
## at the right, on the same line. Every bill's status and price stand in the same place.
func _bill_line(button: Button, item: Dictionary, figure: String, tone: String, wide: float) -> Button:
	var body_px := Palette.type_size("body")
	var font := Palette.text(600)
	var price := "%.1f" % float(item["price"])
	# Stage S35: a price the month took from the capital with no bill (a minister resigning, a
	# reshuffle) is a signed loss with the worse mark ("−10.0"): unsigned, it read as a refund.
	var loss: bool = item.get("loss", false)
	if loss:
		price = Format.signed(-float(item["price"]), 1)
	button.accessibility_name = "%s, %s, %s %s political capital" % [button.text, figure, "lost" if loss else "cost", "%.1f" % float(item["price"])]
	var cost_w := Palette.em(COST_COLUMN)
	var status_w := wide - 16.0 - cost_w - 16.0
	var label := Label.new()
	label.name = "figure"
	label.text = figure
	label.add_theme_font_override("font", font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Palette.verdict(label, {"good": "good", "bad": "bad", "notice": "bad", "nothing": "nothing"}.get(tone, "neither"))
	var mark := Palette.mark_room(body_px)
	var named := ceilf(Palette.text(500).get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, wide - 16.0, body_px).y)
	var figured := ceilf(font.get_multiline_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, status_w - mark, body_px).y)
	label.position = Vector2(8.0, 4.0 + named + 2.0)
	label.size = Vector2(status_w, figured)
	label.custom_minimum_size = Vector2(status_w, 0)
	button.add_child(label)
	var holder := HBoxContainer.new()
	holder.name = "aside_line"
	holder.alignment = BoxContainer.ALIGNMENT_END
	holder.add_theme_constant_override("separation", 4)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.anchor_left = 1.0
	holder.anchor_right = 1.0
	holder.offset_left = -(8.0 + cost_w)
	holder.offset_right = -8.0
	holder.offset_top = 4.0 + named + 2.0
	holder.offset_bottom = holder.offset_top + ceilf(font.get_height(body_px))
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.add_child(holder)
	var coin := TextureRect.new()
	coin.name = "coin"
	coin.texture = Palette.icon("capital", 14)
	coin.custom_minimum_size = Vector2(14, 14)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.self_modulate = Palette.MUTED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(coin)
	var small := Label.new()
	small.name = "aside"
	small.text = price
	small.theme_type_variation = "Muted"
	Palette.set_type(small, "body")
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if loss:
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT  # the mark's room before it, clear of the coin (it sits in a row of its own width)
		Palette.verdict(small, "bad")
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(small)
	var under := figured + 2.0
	button.custom_minimum_size.y = named + under + 8.0
	button.ready.connect(func() -> void:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box := button.get_theme_stylebox(state).duplicate() as StyleBox
			box.content_margin_bottom += under  # the name keeps to its own line, at the top
			button.add_theme_stylebox_override(state, box))
	return button
