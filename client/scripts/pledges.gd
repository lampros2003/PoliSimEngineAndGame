extends RefCounted
## Pledges. At the start of a new game the player makes three promises, each about
## one statistic on the board, with a target to reach by the election. The model measures them
## (models/uk/pledges.toml): `pledge_<row>_taken`, `_target`, `_progress` (0 where the
## statistic stood, 1 at the target), `_on_course`, and `pledge_line`, the share of the term
## gone. This file draws them: the mark a pledged statistic wears on the board, the gauge of
## its progress, the tracker under the top bar and the rows of the choice.
##
## The mark is a ring of the main colour round the statistic. The gauge fills from the left as
## far as the statistic has come towards its target; a tick stands where it should be by now.
## Past the tick it is on course: the fill is solid green. Short of it, the fill is hollow, its
## edge in red (rule 17). The words beside it say the same with the verdict's own mark.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")

## The ring's colour: the main colour of the plates.
const MARK := Palette.MAIN


## The mark round a node of radius `r` at `c` on any canvas: a ring of the main colour just outside it, inside
## the room the board keeps clear of names (four units).
static func draw_mark(canvas: CanvasItem, c: Vector2, r: float, unit: float, alpha := 1.0) -> void:
	var width := maxf(2.0, 2.5 * unit)
	canvas.draw_arc(c, r + 1.0 * unit + width / 2.0, 0.0, TAU, 48, Color(MARK, alpha), width, true)


## A pictogram in the mark, as a row of the tracker or the choice begins.
class Badge extends Control:
	var picture: Texture2D
	var marked := true

	## `icon` is the statistic's own pictogram, as the board has it.
	func _init(icon: Variant, px: float, ringed := true) -> void:
		picture = icon as Texture2D if icon is Texture2D else Palette.icon(str(icon))
		marked = ringed
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := minf(size.x, size.y) / 2.0
		var c := size / 2.0
		var inner := r - 4.0
		draw_circle(c, inner, Palette.PAPER.lerp(Palette.CARD, 0.6), true, -1.0, true)
		draw_arc(c, inner - 1.0, 0.0, TAU, 32, Palette.LINE, 2.0, true)
		if marked:
			draw_arc(c, r - 1.5, 0.0, TAU, 32, MARK, 3.0, true)
		var px := int(roundf(inner))
		if picture != null:
			draw_texture_rect(Palette.sized(picture, px), Rect2(c - Vector2(px, px) / 2.0, Vector2(px, px)), false, Palette.INK)


## The gauge of one pledge's progress, with the tick of where it should be by now.
class Gauge extends Control:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var line := 0.0:
		set(value):
			line = value
			queue_redraw()
	var on_course := true:
		set(value):
			on_course = value
			queue_redraw()
	## False in the first months of a term, before any verdict: the fill is
	## plain ink, neither colour.
	var judged := true:
		set(value):
			judged = value
			queue_redraw()

	func _init(width: float) -> void:
		custom_minimum_size = Vector2(width, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var h := 8.0
		var top := (size.y - h) / 2.0
		var track := Rect2(0, top, size.x, h)
		draw_rect(track, Color(Palette.INK, 0.08))
		var f := clampf(progress, 0.0, 1.0)
		if f > 0.0:
			var fill := Rect2(0, top, maxf(size.x * f, 2.0), h)
			if not judged:
				draw_rect(fill, Color(Palette.INK, 0.45))
			elif on_course:
				draw_rect(fill, Palette.BETTER)
			else:
				# The hollow fill inside the track, its edge drawn within the fill's own box.
				draw_rect(fill, Palette.CARD)
				draw_rect(Rect2(fill.position + Vector2(0.75, 0.75), fill.size - Vector2(1.5, 1.5)), Palette.WORSE, false, 1.5)
		# Where it should be by now: an ink tick through the track.
		var x := clampf(size.x * clampf(line, 0.0, 1.0), 1.0, size.x - 1.0)
		draw_line(Vector2(x, top - 4.0), Vector2(x, top + h + 4.0), Palette.INK, 2.0)

	## For the checks: whether the fill is drawn hollow (off course).
	func hollow() -> bool:
		return judged and not on_course and progress > 0.0


## The tracker: the three pledges, always in view under the top bar. Each row opens its
## statistic's card.
class Tracker extends PanelContainer:
	signal row_pressed(key: String)

	## Each shown: {key, row, label, icon, progress, line, on_course, verdict}.
	var shown: Array = []
	var buttons: Array[Button] = []
	var _rows: VBoxContainer
	## The rows of the vote as shown, [words, figure], for the checks.
	var vote_shown: Array = []
	var _vote: VBoxContainer
	var _vote_rows: Array[Button] = []

	func _ready() -> void:
		name = "pledge_tracker"
		# Small, to sit in the corner the board leaves free under the bar at 1366 by 768.
		add_theme_stylebox_override("panel", Palette.card(8, 4, 1))
		var column := Palette.vbox(4)
		add_child(column)
		var head := Palette.caps("Your pledges")
		head.name = "head"
		column.add_child(head)
		_rows = Palette.vbox(0)
		column.add_child(_rows)
		_vote = Palette.vbox(0, "vote")
		_vote.visible = false  # only a game that asks for it (`show_vote`)
		column.add_child(_vote)
		visible = false

	## What your vote is heading for at the next election as things stand, against the last: `head` its
	## month, `total` in points (NAN not known), and the `causes` that count most, each [name, points, board key].
	## A row opens its cause's statistic, or Parliament ("centre"). The box has room for `rows` causes from the
	## start, a dash where one is not yet known, so that the board round it never moves.
	func show_vote(head: String, total: float, causes: Array, rows: int) -> void:
		while _vote_rows.size() < rows + 1:
			_vote_rows.append(_vote_row(_vote_rows.is_empty()))
		_vote.visible = true
		vote_shown.clear()
		for i in _vote_rows.size():
			var button := _vote_rows[i]
			var known := not is_nan(total) if i == 0 else i <= causes.size()
			var cause: Array = [head, total if known else 0.0, "centre"] if i == 0 else (causes[i - 1] if known else ["–", 0.0, ""])
			var points := float(cause[1])
			var name_label: Label = button.get_child(0).get_node("name")
			var figure: Label = button.get_child(0).get_node("figure")
			name_label.text = str(cause[0]).trim_suffix(SINCE)  # every cause here counts from there
			figure.text = Format.signed(points, 1) + " pts" if known else "–"
			Palette.verdict(figure, "nothing" if not known or absf(points) < 0.05 else ("good" if points > 0.0 else "bad"))
			button.set_meta("key", str(cause[2]) if str(cause[2]) != "" else "centre")
			button.accessibility_name = "%s: %s" % [name_label.text, figure.text]
			if known:
				vote_shown.append([name_label.text, figure.text])

	const SINCE := " since the election"

	func _vote_row(whole: bool) -> Button:
		var button := Button.new()
		button.name = "vote_all" if whole else "vote_%d" % _vote.get_child_count()
		button.theme_type_variation = "ReportLine"
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(func() -> void: row_pressed.emit(str(button.get_meta("key", "centre"))))
		var line := Palette.hbox(12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 4
		line.offset_right = -4
		button.add_child(line)
		for part in ["name", "figure"]:
			var label := Palette.label("–")
			label.name = part
			Palette.set_type(label, "caption")
			label.add_theme_font_override("font", Palette.text(700 if whole else 500))
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(label)
		line.get_node("name").size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(line.get_node("figure") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		(line.get_node("name") as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		# As high as its words, and never wider than the pledges above it.
		button.custom_minimum_size.y = ceilf(Palette.text(500).get_height(Palette.type_size("caption"))) + 2.0
		_vote.add_child(button)
		return button

	## The names of every pledge the game offers: the box is as wide as the widest needs, whichever are made,
	## so that the board round it never moves.
	var offered: Array = []
	var _room := Vector2.ZERO
	var _room_for: Array = []

	## The room the box takes with three of the offered pledges in it, before any is made. `causes` rows of
	## the vote stand under them (-1 for a game without them).
	func room(names: Array, causes: int) -> Vector2:
		var now := [names, causes, Palette.text_scale]
		if now != _room_for and shown.is_empty():
			_room_for = now
			offered = names
			set_block_signals(true)  # filled only to be measured
			show_pledges(names.slice(0, 3).map(func(n: Variant) -> Dictionary:
				return {"key": str(n), "label": str(n), "icon": "vote", "progress": 0.0, "line": 0.0, "on_course": true, "verdict": ""}))
			if causes >= 0:
				show_vote("Vote", NAN, [], causes)
			for button in buttons:
				_fit(button)  # now: the row's own signal comes later in the frame
			_room = get_combined_minimum_size()
			show_pledges([])
			set_block_signals(false)
		return _room

	## Shows `pledges` (as `shown`), or hides the tracker when there are none.
	func show_pledges(pledges: Array) -> void:
		var same := pledges.size() == shown.size() and not buttons.is_empty()
		for i in pledges.size():
			same = same and str(pledges[i]["key"]) == str(shown[i]["key"])
		shown = pledges
		visible = not pledges.is_empty()
		if not same:
			# Taken out at once: counted beside the new rows until the frame ended, they made the box taller
			# and the board was laid out again round it.
			Palette.clear(_rows)
			buttons.clear()
			for p in pledges:
				buttons.append(_row(p))
			# The names in one column as wide as the widest, so the gauges stand in line.
			var widest := Palette.em(88)
			for words in offered + pledges.map(func(p: Dictionary) -> String: return str(p["label"])):
				widest = maxf(widest, _wide(str(words)) + 4.0)
			for b in buttons:
				(b.get_child(0).get_node("name") as Control).custom_minimum_size.x = widest
		for i in pledges.size():
			_fill(buttons[i], pledges[i])
		reset_size()

	static func _fit(button: Button) -> void:
		button.custom_minimum_size = (button.get_child(0) as Control).get_combined_minimum_size() + Vector2(8, 4)

	static func _wide(words: String) -> float:
		return ceilf(Palette.text(500).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("caption")).x)

	func _row(p: Dictionary) -> Button:
		var button := Button.new()
		button.theme_type_variation = "ReportLine"
		button.focus_mode = Control.FOCUS_ALL
		var key := str(p["key"])
		button.pressed.connect(func() -> void: row_pressed.emit(key))
		var line := Palette.hbox(4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 4
		line.offset_right = -4
		button.add_child(line)
		# The row is as big as what it holds, once the fonts are known.
		line.minimum_size_changed.connect(func() -> void: _fit(button))
		line.add_child(Badge.new(p["icon"], 20.0))
		var name_label := Palette.label(str(p["label"]))
		name_label.name = "name"
		Palette.set_type(name_label, "caption")
		name_label.add_theme_font_override("font", Palette.text(500))
		name_label.custom_minimum_size = Vector2(Palette.em(88), 0)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(name_label)
		var gauge := Gauge.new(32.0)
		gauge.name = "gauge"
		gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(gauge)
		var verdict := Label.new()
		verdict.name = "verdict"
		Palette.set_type(verdict, "caption")
		# As wide as its widest word and mark, so a verdict that changes moves nothing.
		verdict.custom_minimum_size = Vector2(maxf(Palette.em(64), _wide("Off course") + Palette.mark_room(Palette.type_size("caption"))), 0)
		verdict.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		verdict.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(verdict)
		_rows.add_child(button)
		return button

	func _fill(button: Button, p: Dictionary) -> void:
		var line: HBoxContainer = button.get_child(0)
		var gauge: Gauge = line.get_node("gauge")
		gauge.progress = float(p["progress"])
		gauge.line = float(p["line"])
		gauge.on_course = bool(p["on_course"])
		gauge.judged = bool(p.get("judged", true))
		var verdict: Label = line.get_node("verdict")
		verdict.text = str(p["verdict"])
		# Before the first verdict of a term the word is left out, and the mark with it.
		Palette.verdict(verdict, ("good" if bool(p["on_course"]) else "bad") if gauge.judged else "neither")
		button.accessibility_name = "%s: %s" % [str(p["label"]), str(p["verdict"]) if gauge.judged else "target " + str(p.get("target", ""))]
		Focus.tip(button, str(p.get("tip", "")))


## The choice: the pledges offered, as rows to tick, three at most. Each row shows the
## statistic, where it stands, where it is heading as things are, the target, and what is at
## stake at the election.
class Choice extends VBoxContainer:
	signal changed

	var most := 3
	## Each offered: {row, label, icon, now, target, kept, broken, issue}; `heading` is filled later.
	## `issue`, where a scenario gives it, is the issue the pledge makes count more
	## and by how much ("NHS ×1.5"), in a column of its own.
	var offered: Array = []
	var rows: Array[Button] = []
	var _heading: Array[Label] = []
	var widths := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var _cells := {}  # column -> its labels, the head's first

	func setup(pledges: Array, choose: int, width: float) -> void:
		name = "pledge_choice"
		offered = pledges
		most = choose
		add_theme_constant_override("separation", 0)
		# The columns: the name takes what the figures leave.
		var figure := Palette.em(144)
		var stake := Palette.em(72)
		var issue := Palette.em(152) if pledges.any(func(p: Dictionary) -> bool: return str(p.get("issue", "")) != "") else 0.0
		widths = [0.0, figure, figure, figure, issue, stake, stake]
		# The row's edges (8 a side), the box (24), the pictogram (32) and the gaps (8 between each).
		widths[0] = maxf(width - 16.0 - 24.0 - 32.0 - 8.0 * (8.0 if issue > 0.0 else 7.0) - figure * 3.0 - issue - stake * 2.0,
			Palette.em(144))
		# What the points are, over the two columns of them.
		var over := HBoxContainer.new()
		over.name = "stakes_head"
		over.add_child(Palette.stretch())
		var stakes := Palette.column_head("Your vote at the election")
		stakes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		over.add_child(stakes)
		var over_margin := MarginContainer.new()
		over_margin.add_theme_constant_override("margin_right", 8)
		over_margin.add_child(over)
		add_child(over_margin)
		var head := Palette.hbox(8, "head")
		head.add_child(Palette.gap(24.0 + 8.0 + 32.0))
		var titles := ["Statistic", "Now", "Heading for", "Target", "Counts more", "Kept", "Broken"]
		for i in titles.size():
			if widths[i] == 0.0 and i == 4:
				continue
			var label := Palette.column_head(titles[i])
			label.custom_minimum_size = Vector2(widths[i], 0)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			head.add_child(label)
			_cells[i] = [label]
		var head_margin := MarginContainer.new()
		head_margin.add_theme_constant_override("margin_left", 8)
		head_margin.add_theme_constant_override("margin_bottom", 4)
		head_margin.add_child(head)
		add_child(head_margin)
		for p in pledges:
			add_child(_row(p))
		_line_up()
		_update()

	## Each column of figures as wide as its widest, so a long one ("Below 4.90m people")
	## does not push the rest of its row out from under the heads.
	func _line_up() -> void:
		var more := 0.0
		for i in _cells:
			if i == 0:
				continue
			var widest: float = widths[i]
			for label: Label in _cells[i]:
				label.custom_minimum_size.x = 0.0
				widest = maxf(widest, ceilf(label.get_combined_minimum_size().x) + Palette.em(8))
			more += widest - widths[i]
			for label: Label in _cells[i]:
				label.custom_minimum_size.x = widest
		for label: Label in _cells[0]:
			label.custom_minimum_size.x = maxf(widths[0] - more, Palette.em(112))

	func _row(p: Dictionary) -> Button:
		var button := Button.new()
		button.name = "pledge_" + str(p["row"])
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_ALL
		button.theme_type_variation = "ReportLine"
		button.add_theme_stylebox_override("pressed", Palette.chosen_row(8, 4))
		button.add_theme_stylebox_override("hover_pressed", Palette.chosen_row(8, 4))
		var line := Palette.hbox(8)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 8
		line.offset_right = -8
		line.offset_top = 4
		line.offset_bottom = -4
		button.add_child(line)
		line.minimum_size_changed.connect(func() -> void: button.custom_minimum_size = line.get_combined_minimum_size() + Vector2(16, 8))
		var box_icon := TextureRect.new()
		box_icon.name = "box"
		box_icon.texture = Palette._box_icon(false, 18)
		box_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		box_icon.custom_minimum_size = Vector2(24, 0)
		box_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(box_icon)
		line.add_child(Badge.new(p["icon"], 32.0, false))
		var texts := [str(p["label"]), str(p["now"]), "…", str(p["target"]), str(p.get("issue", "")), str(p["kept"]),
			str(p["broken"])]
		for i in texts.size():
			if widths[i] == 0.0 and i == 4:
				continue
			var label := Palette.label(texts[i])
			label.custom_minimum_size = Vector2(widths[i], 0)
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			Palette.set_type(label, "body")
			if i == 0:
				label.add_theme_font_override("font", Palette.text(600))
				label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			else:
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			if i == 2:
				label.name = "heading"
				label.add_theme_color_override("font_color", Palette.MUTED)
				_heading.append(label)
			if i == 3:
				label.add_theme_font_override("font", Palette.text(600))
			if i == 4:
				label.name = "issue"
			if i == 5:
				Palette.verdict(label, "good")
			if i == 6:
				Palette.verdict(label, "bad")
			line.add_child(label)
			_cells[i].append(label)
		button.toggled.connect(func(_on: bool) -> void: _update())
		button.accessibility_name = "%s: now %s, target %s" % [str(p["label"]), str(p["now"]), str(p["target"])]
		rows.append(button)
		return button

	## Where each statistic is heading by the election as things stand, once the engine has
	## worked it out: `figures` by row.
	func show_heading(figures: Dictionary) -> void:
		for i in offered.size():
			var row := str(offered[i]["row"])
			if figures.has(row):
				_heading[i].text = str(figures[row])
		_line_up()

	## The rows ticked, by their statistic.
	func chosen() -> PackedStringArray:
		var out := PackedStringArray()
		for i in rows.size():
			if rows[i].button_pressed:
				out.append(str(offered[i]["row"]))
		return out

	## Ticks the row of `row` (for the checks and the keyboard as for the pointer).
	func pick(row: String, on := true) -> void:
		for i in rows.size():
			if str(offered[i]["row"]) == row and not rows[i].disabled:
				rows[i].button_pressed = on

	func _update() -> void:
		var full := chosen().size() >= most
		for button in rows:
			var line: HBoxContainer = button.get_child(0)
			(line.get_node("box") as TextureRect).texture = Palette._box_icon(button.button_pressed, 18)
			button.disabled = full and not button.button_pressed
			# A row that cannot be ticked while three are is drawn faint, as a control that cannot be
			# pressed is (rule 14); untick one to free it.
			line.modulate.a = 0.45 if button.disabled else 1.0
		changed.emit()
