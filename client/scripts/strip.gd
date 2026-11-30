extends Control
## Stage S14.1: the strip under the top bar, always there so it never moves the board. At
## its left, under the date, one line: a notice or an ordinary month's news, gone after a few
## seconds (a problem stays until clicked; a click on a longer one opens the whole of it).
## Stage S24: the month's news stays until the next month or a click (it went after three
## seconds, before it could be read); the pennants and a line that opens or can be put away
## take the keyboard, wear the house ring, and act on Enter or Space as on a click.
## At its right, the situations in force and the questions and answers as pennants: green if
## good, red if bad, blue if neither, ochre for a question waiting. Pointing at one says since
## when; a click opens it.
## Stage S21: the row never runs off the window: it keeps the order it is given (main puts
## the questions waiting first, stage S27) and, when the pennants are wider than the room, ends in one pennant
## "+5" that lists the rest. A pennant is shown whole or not at all.
## Stage S27: an answer the player gave is a pennant of its own kind (tone "answer"): card stock
## with an ink staff and ink words, never a colour of news nor the ochre of a question waiting
## (it was the print's blue, and read as the game deciding). The count of the rest is "2 more", on
## a tab without a notch that opens its list ("+2" read as a change, and was not understood).

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")

signal flag_pressed(flag: Dictionary)
## The line was clicked while it holds more than it shows.
signal line_pressed(full: String)

const HEIGHT := 34.0
## Stage S21: room kept on the left for the line under the date, whatever the row holds.
const LINE_ROOM := 240.0
const GAP := 12.0

## The flags shown: each {key, text, since, tone ("good", "bad", "plain", "ask", "answer"), doc, ...}.
var flags: Array = []
## For the checks: the whole of the notice on the line, or "" when none is shown.
var line_text := ""
var _line: Label
var _row: HBoxContainer
var _timer: Timer
var _full := ""
## Stage S21: the pennant that stands for the flags with no room, and the list it opens.
var _more: Pennant
var _list: PopupMenu
## The flags in the list, in its order (for the checks and for a press on a row).
var hidden_flags: Array = []


func _ready() -> void:
	name = "strip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = Label.new()
	_line.name = "line"
	_line.add_theme_font_override("font", Palette.text(500))
	Palette.set_type(_line, "body")  # stage S29: the line grows with the text; the pennants keep theirs
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_line.clip_text = true
	_line.mouse_filter = Control.MOUSE_FILTER_STOP
	_line.visible = false
	# Stage S24: what the line says (the month's news, a notice) is read out by a screen reader
	# when it comes, without taking the keyboard from where it is.
	_line.accessibility_live = AccessibilityServer.LIVE_POLITE
	_line.gui_input.connect(func(event: InputEvent) -> void:
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if click or (event.is_action_pressed("ui_accept") and _line.has_focus()):
			_line.accept_event()
			var full := _full
			hide_line()
			if full.contains("\n"):
				line_pressed.emit(full))
	# Stage S24: the strip draws the line's ring (the label clips what it draws to itself).
	_line.set_meta("focus_drawn", true)
	_line.focus_entered.connect(queue_redraw)
	_line.focus_exited.connect(queue_redraw)
	add_child(_line)
	_row = HBoxContainer.new()
	_row.name = "flags"
	_row.add_theme_constant_override("separation", int(GAP))
	_row.alignment = BoxContainer.ALIGNMENT_END
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(hide_line)
	add_child(_timer)
	_list = PopupMenu.new()
	_list.name = "more_list"
	_list.id_pressed.connect(func(id: int) -> void:
		if id >= 0 and id < hidden_flags.size():
			flag_pressed.emit(hidden_flags[id]))
	add_child(_list)
	resized.connect(_arrange)


## Shows `text` (bbcode allowed; its first line is what shows) on the line. `stay` seconds,
## or until clicked when 0. A problem is in red.
func show_line(text: String, problem := false, stay := 4.0) -> void:
	var plain := _plain(text)
	_full = plain
	line_text = plain
	_line.text = plain.get_slice("\n", 0) + ("  ›" if plain.contains("\n") else ("   ✕" if problem and stay <= 0.0 else ""))
	_line.accessibility_name = Focus.plain(plain.get_slice("\n", 0))  # stage S25: no invisible characters said
	# Stage S24: a line that opens the whole of itself, or that is put away by its cross, takes
	# the keyboard; plain news does not (it goes with the next month).
	_line.focus_mode = Control.FOCUS_ALL if plain.contains("\n") or (problem and stay <= 0.0) else Control.FOCUS_NONE
	Focus.tip(_line, plain if plain.contains("\n") else ("Click to dismiss" if problem and stay <= 0.0 else ""))
	_line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_line.add_theme_color_override("font_color", Palette.BAD if problem else Palette.INK)  # not a verdict: a problem, said in its own words and weight
	_line.add_theme_font_override("font", Palette.text(600 if problem else 500))
	_line.visible = true
	_arrange()
	if stay > 0.0:
		_timer.start(stay)
	else:
		_timer.stop()
	# Faded in, never slid: nothing on the screen moves for it.
	_line.modulate.a = 0.0
	create_tween().tween_property(_line, "modulate:a", 1.0, 0.12)


func hide_line() -> void:
	_timer.stop()
	if _line.has_focus():
		_line.release_focus()
	_line.visible = false
	line_text = ""
	_full = ""
	_arrange()  # stage S25: the pennants the line's first figure kept behind "+N" come back


func line_visible() -> bool:
	return _line.visible


## The flags in force; rebuilt only when they change.
func set_flags(list: Array) -> void:
	if list == flags:
		return
	flags = list
	# Stage S24: the keyboard stays on the pennant it was on, if it is still flown.
	var held := ""
	var owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if owner is Pennant and _row.is_ancestor_of(owner):
		held = str(owner.name)
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for f in list:
		var pennant := Pennant.new()
		pennant.flag = f
		pennant.name = "flag_" + str(f["key"])
		pennant.accessibility_name = Focus.plain(Pennant.spoken(f))  # stage S24: a pennant's words, for a screen reader
		Focus.tip(pennant, str(f["text"]) + str(f.get("since", "")) + ("\n" + str(f["doc"]) if str(f.get("doc", "")) != "" else ""))
		var which: Dictionary = f
		pennant.pressed.connect(func() -> void: flag_pressed.emit(which))
		_row.add_child(pennant)
	_more = Pennant.new()
	_more.name = "flag_more"
	_more.flag = {"key": "more", "text": more_words(0), "tone": "more"}
	_more.pressed.connect(open_list)
	_row.add_child(_more)
	_arrange()
	if held != "":
		var again := _row.get_node_or_null(held) as Control
		if again != null and again.visible:
			again.grab_focus()


## Stage S21: opens the list of the flags the row has no room for, under the "2 more" tab.
func open_list() -> void:
	if hidden_flags.is_empty() or _more == null:
		return
	var at := _more.get_global_rect()
	_list.reset_size()
	var wide := _list.get_contents_minimum_size().x
	var view := get_viewport_rect().size
	_list.position = Vector2i(roundi(clampf(at.end.x - wide, 8.0, view.x - wide - 8.0)), roundi(at.end.y + 4.0))
	_list.popup()


## A flag's words and since when, or "".
func flag_text(key: String) -> String:
	for f in flags:
		if str(f["key"]) == key:
			return str(f["text"]) + str(f.get("since", ""))
	return ""


## Stage S24: the ring round the line while it has the keyboard, round its words.
func _draw() -> void:
	if _line.visible and _line.has_focus(true):
		var face := _line.get_theme_font("font")
		var wide := minf(face.get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _line.get_theme_font_size("font_size")).x, _line.size.x)
		var high := face.get_height(_line.get_theme_font_size("font_size"))
		draw_style_box(Palette.focus_ring(), Rect2(_line.position + Vector2(0.0, (_line.size.y - high) / 2.0), Vector2(wide, high)))


func _arrange() -> void:
	_fit()
	queue_redraw()
	var wide := _row.get_combined_minimum_size().x
	_row.position = Vector2(size.x - 16.0 - wide, 4.0)
	_row.size = Vector2(wide, size.y - 8.0)
	_line.position = Vector2(18.0, 0.0)
	_line.size = Vector2(maxf(size.x - wide - 60.0, 100.0), size.y)


## Stage S21: shows the pennants in order while they fit, and the rest behind "+N". The room
## is the strip's width less the line's; a pennant that would not fit whole is not shown.
func _fit() -> void:
	if _more == null:
		return
	# Stage S25: the line keeps room for its first figure whole ("April 2029: Business confidence
	# −3.2"): one more pennant goes behind "+N" first (late in a game it was cut to a month and a name).
	var room := size.x - 16.0 - maxf(LINE_ROOM, _line_need())
	var pennants: Array = []
	for child in _row.get_children():
		if child != _more and not child.is_queued_for_deletion():
			pennants.append(child)
	var widths: Array = []
	var total := 0.0
	for p in pennants:
		var w := Pennant.width_of(p.flag)
		widths.append(w)
		total += w + (GAP if total > 0.0 else 0.0)
	var shown := pennants.size()
	if total > room:
		shown = 0
		var used := 0.0
		for i in pennants.size():
			var more_wide := Pennant.width_of({"text": more_words(pennants.size() - i - 1), "tone": "more"})
			var next: float = used + (GAP if used > 0.0 else 0.0) + float(widths[i])
			if next + GAP + more_wide > room:
				break
			used = next
			shown = i + 1
	hidden_flags = []
	_list.clear()
	for i in pennants.size():
		pennants[i].visible = i < shown
		if i >= shown:
			var f: Dictionary = pennants[i].flag
			_list.add_icon_item(Pennant.swatch(str(f.get("tone", "plain"))), str(f["text"]) + str(f.get("since", "")), hidden_flags.size())
			hidden_flags.append(f)
	_more.visible = not hidden_flags.is_empty()
	if _more.visible:
		_more.flag = {"key": "more", "text": more_words(hidden_flags.size()), "tone": "more"}
		_more.custom_minimum_size = Vector2(Pennant.width_of(_more.flag), 26.0)
		Focus.tip(_more, "\n".join(hidden_flags.map(func(f: Dictionary) -> String: return str(f["text"]))))
		_more.accessibility_name = "%d more: %s" % [hidden_flags.size(), ", ".join(hidden_flags.map(func(f: Dictionary) -> String: return str(f["text"])))]
		_more.queue_redraw()


## Stage S27: the count of the pennants behind the tab, as a count ("2 more"), never as a change.
static func more_words(n: int) -> String:
	return "%d more" % n


## Stage S25: the room the line needs for its words as far as their first figure (to the first
## comma, or the whole line), with the room `_arrange` keeps round it; nothing with no line.
func _line_need() -> float:
	if not _line.visible or _line.text == "":
		return 0.0
	var first := _line.text.get_slice(", ", 0)
	var face := _line.get_theme_font("font")
	var px := _line.get_theme_font_size("font_size")
	return ceilf(face.get_string_size(first + " …", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 44.0


static func _plain(bbcode: String) -> String:
	var out := RegEx.create_from_string("\\[/?[a-z_=#0-9 ]+\\]").sub(bbcode, "", true)
	return out.strip_edges()


## A pennant: a staff on the left, the cloth notched on the right, in the tone's ink.
class Pennant extends Control:
	signal pressed
	var flag := {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(width_of(flag), 26.0)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		# Stage S24: a pennant takes the keyboard and wears the house ring (it was pointer only).
		focus_mode = Control.FOCUS_ALL
		set_meta("focus_drawn", true)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if click or event.is_action_pressed("ui_accept"):
			accept_event()
			pressed.emit()

	## Stage S24: a pennant as a screen reader says it: its words and since when.
	static func spoken(f: Dictionary) -> String:
		return str(f["text"]) + str(f.get("since", ""))

	## Stage S21: a pennant's width for its words, known before it is made. Stage S27: the tab of
	## the rest keeps room for its chevron.
	static func width_of(f: Dictionary) -> float:
		var font := Palette.text(600 if str(f.get("tone", "")) in ["ask", "more"] else 500)
		return ceilf(font.get_string_size(str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("pennant")).x + 34.0 + (8.0 if str(f.get("tone", "")) == "more" else 0.0))

	static func colour_of(tone: String) -> Color:
		return {"good": Palette.BETTER, "bad": Palette.WORSE, "ask": Palette.ASK, "more": Palette.CARD, "answer": Palette.CARD}.get(tone, Palette.STEADY)

	## Stage S27: the words in ink on a light cloth (a question waiting, an answer given, the tab
	## of the rest), in card on a dark one (a situation).
	static func inked(tone: String) -> bool:
		return tone in ["ask", "more", "answer"]

	## Stage S21: a pennant's colour as a square, for the list behind "+N".
	static func swatch(tone: String) -> Texture2D:
		var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		image.fill(Palette.INK)
		image.fill_rect(Rect2i(2, 2, 12, 12), colour_of(tone))
		return ImageTexture.create_from_image(image)

	func _draw() -> void:
		var tone := str(flag.get("tone", "plain"))
		var rect := Rect2(Vector2(0, 1), size - Vector2(3, 4))
		var notch := rect.size.y * 0.3
		var cloth := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x - notch, rect.get_center().y),
			Vector2(rect.end.x, rect.end.y), Vector2(rect.position.x, rect.end.y)])
		# Stage S27: the tab of the rest is no pennant: a plain tab, square at its end, with a chevron
		# that says it opens a list.
		if tone == "more":
			cloth = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		var shadow := PackedVector2Array()
		for p in cloth:
			shadow.append(p + Vector2(3, 3))
		draw_colored_polygon(shadow, Palette.SHADOW)
		draw_colored_polygon(cloth, colour_of(tone))
		cloth.append(cloth[0])
		var hot := get_global_rect().has_point(get_global_mouse_position())
		draw_polyline(cloth, Palette.INK, 3.0 if hot else 1.5, true)
		# Stage S27: an answer given wears an ink staff down its hoist, the player's mark on a cloth of
		# card stock: neither a colour of news nor the ochre of a question waiting.
		if tone == "answer":
			draw_rect(Rect2(rect.position, Vector2(4.0, rect.size.y)), Palette.INK)
		var font := Palette.text(600 if tone in ["ask", "more"] else 500)
		draw_string(font, Vector2(10, rect.get_center().y + Palette.type_size("pennant") * 0.36), str(flag["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("pennant"),
			Palette.INK if inked(tone) else Palette.CARD)
		if tone == "more":
			var c := Vector2(rect.end.x - 12.0, rect.get_center().y)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -2), c + Vector2(4, -2), c + Vector2(0, 3)]), Palette.INK)
		# Stage S24: the house ring while it has the keyboard (not after a click, as a button).
		if has_focus(true):
			draw_style_box(Palette.focus_ring(), Rect2(Vector2.ZERO, size))
