extends Control
## Stage S13.2: a sheet laid over the board: the Budget, Parliament, a question put to the
## player, election night, help. Card stock on a dimmed board, a title in the display face
## and a Close; Esc or a click outside closes it when it may be closed.

const Palette := preload("res://scripts/palette.gd")
const Sound := preload("res://scripts/sound.gd")
const Focus := preload("res://scripts/focus.gd")
const PopupCard := preload("res://scripts/popup.gd")  # stage S19: for its sign that a card scrolls

signal closed

var title := ""
var body: VBoxContainer
var closable := true
## Space kept clear at the top of the window (the top bar).
var top_margin := 0.0
var width := 860.0  # stage S29: at 100%; the card is `card_width()`, in ems
var card: PanelContainer
var _scroll: ScrollContainer
var _title: Label
var _close: Button
var _buttons: HBoxContainer
var _tween: Tween
var _rise := 0.0  # stage S31: how far below its place the card still is while it opens
## Stage S17.1: what had the keyboard before the sheet opened; it gets it back.
var _focus_before: Control
## Stage S20: where the card's top stands while the sheet is open (-1 until it is first placed):
## it stays there as the content changes height (Parliament's card moved up and down as its
## tabs changed, and the tab under the pointer moved away), moving up only as far as it must
## to stay on the screen.
var _top := -1.0
var _settling := 0  # placings still to come in which the card centres itself (the text settling)
## Stage S47: how many times a sheet that cannot be closed was asked to close (a click outside,
## Esc) and shook its card in answer.
var nudges := 0
var _shake := 0.0  # stage S47: the card's sideways offset while it shakes


func _init(heading: String, card_width := 860.0) -> void:
	title = heading
	width = card_width


## Stage S17.1: Tab stays inside the sheet while it is open.
func _input(event: InputEvent) -> void:
	if visible and card != null:
		if not Focus.tooltip_away(get_viewport(), event):  # stage S24: Esc on a tooltip puts it away only
			Focus.kept_inside(card, event)


func _ready() -> void:
	add_to_group("popups")  # stage S14.1: a section opened inside asks it to fit again
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color(Palette.INK, 0.16)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Stage S31: as a popup's: the second press of a double click does not shut what the first opened.
	veil.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not event.double_click:
			# Stage S47: a sheet that must be answered shakes: the click was heard and refused.
			if closable:
				close()
			else:
				nudge())
	add_child(veil)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Palette.card(0, 8, 2))
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)
	var head_margin := MarginContainer.new()
	for side in ["left", "right"]:
		head_margin.add_theme_constant_override("margin_" + side, 32)
	head_margin.add_theme_constant_override("margin_top", 24)
	head_margin.add_theme_constant_override("margin_bottom", 8)
	column.add_child(head_margin)
	var head := HBoxContainer.new()
	head_margin.add_child(head)
	_title = Label.new()
	_title.text = title
	_title.theme_type_variation = "Title"
	Palette.set_type(_title, "sheet_title")  # stage S29: by its kind
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_title)
	_close = Button.new()
	_close.text = "Close  ✕"
	_close.accessibility_name = "Close"  # stage S24: not "Close multiplication sign"
	_close.theme_type_variation = "Link"
	_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_close.pressed.connect(close)
	_close.visible = closable
	head.add_child(_close)
	# Stage S31: one hairline under the title (it was a double ink rule).
	var rules := Control.new()
	rules.custom_minimum_size = Vector2(0, 8)
	rules.draw.connect(func() -> void:
		rules.draw_line(Vector2(32, 4), Vector2(rules.size.x - 32, 4), Palette.RULE, 1.0))
	column.add_child(rules)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true  # stage S17.1: what the keyboard reaches is scrolled into view
	column.add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 24)
	_scroll.add_child(margin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.custom_minimum_size = Vector2(card_width() - 64.0, 0)
	margin.add_child(body)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	var button_margin := MarginContainer.new()
	for side in ["left", "right"]:
		button_margin.add_theme_constant_override("margin_" + side, 32)
	button_margin.add_theme_constant_override("margin_bottom", 24)
	button_margin.add_child(_buttons)
	button_margin.visible = false
	column.add_child(button_margin)
	# Stage S19: the sign that there is more below, as a popup has it.
	var more := PopupCard.MoreBelow.new()
	card.add_child(more)
	more.watch(_scroll)
	resized.connect(_place)


## Stage S47: a short shake of the card, with a thud: the sheet cannot be closed and waits for
## its answer. Nothing blocks input while it moves.
func nudge() -> void:
	nudges += 1
	Sound.play("notice")
	if card == null:
		return
	var shake := create_tween()
	shake.tween_method(func(t: float) -> void:
		_shake = sin(t * TAU * 3.0) * 8.0 * (1.0 - t)
		_place_x(), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	shake.tween_callback(func() -> void:
		_shake = 0.0
		_place_x())


func _place_x() -> void:
	if card != null:
		card.position.x = roundf((size.x - card.size.x) / 2.0 + _shake)


func set_closable(on: bool) -> void:
	closable = on
	if _close != null:
		_close.visible = on


## Stage S24: the title is read out by a screen reader when the sheet comes without the player's
## hand (a question put after a month has run).
func announce() -> void:
	if _title != null:
		_title.accessibility_live = AccessibilityServer.LIVE_POLITE


## Adds a button under the body (the answers to a question).
func add_action(text: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = "Primary" if primary else ""
	button.pressed.connect(action)
	_buttons.add_child(button)
	_buttons.get_parent().visible = true
	return button


## Adds bbcode text to the body.
func add_text(bbcode: String) -> RichTextLabel:
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.selection_enabled = true
	# Stage S25: words take no Tab stop (a question's took the one before its answers: the first
	# answer was the third Tab); the pointer can still select them.
	text.focus_mode = Control.FOCUS_NONE
	text.text = bbcode
	text.custom_minimum_size = Vector2(card_width() - 64.0, 0)
	text.set_meta("sheet_wide", true)  # stage S29: as wide as the body, whatever the size of text
	body.add_child(text)
	return text


## Stage S29: the card's width: `width` in ems of the size of text, to the window less 16 px a
## side at most. Its body, and the words added with add_text, are as wide less the margins.
func card_width() -> float:
	var view := get_viewport_rect().size.x if is_inside_tree() else 1e9
	return minf(Palette.em(width), view - 32.0)


func open() -> void:
	var was_open := visible
	if not visible:
		Sound.play("open")
	visible = true
	if not was_open and card != null:
		_focus_before = Focus.enter(card)
		_top = -1.0
		_settling = 2
	_place.call_deferred()
	# Wrapped text settles its height a frame later: place the card again then.
	_place_next_frame()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.12)
	# Stage S31: and the card rises 8 px as it fades in, when the sheet was shut.
	if not was_open:
		_tween.tween_method(func(v: float) -> void:
			_rise = v
			if card != null and _top >= 0.0:
				card.position.y = _top + v, 8.0, 0.0, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _place() -> void:
	if card == null:
		return
	var view := size
	# Stage S14.1: all the height there is but the card's own head and margins, so a sheet that
	# fits a 1080p screen does not scroll.
	var head: float = _scroll.position.y if _scroll.position.y > 0.0 else 100.0
	var foot: float = _buttons.get_parent().get_combined_minimum_size().y if _buttons.get_parent().visible else 0.0
	var room: float = view.y - top_margin - 36.0 - head - foot
	var wide := card_width()
	if not is_equal_approx(body.custom_minimum_size.x, wide - 64.0):
		body.custom_minimum_size.x = wide - 64.0
		for child in body.get_children():
			if child.has_meta("sheet_wide"):
				(child as Control).custom_minimum_size.x = wide - 64.0
	# Stage S43.5: the plate at the head of a question's sheet is a picture that says nothing the
	# words do not: a sheet that would scroll with it is shown without it.
	var plate := body.get_child(0) as Control if body.get_child_count() > 0 else null
	if plate != null and plate.name == "plate":
		var with_plate := body.get_combined_minimum_size().y + 44.0
		if not plate.visible:
			with_plate += plate.custom_minimum_size.y + float(body.get_theme_constant("separation"))
		plate.visible = with_plate <= room
	# Stage S31: a body taller than the room ends in a gap between rows, the scroll bar shown.
	var tall := body.get_combined_minimum_size().y + 44.0
	var over := tall > room
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS if over else ScrollContainer.SCROLL_MODE_AUTO
	_scroll.custom_minimum_size = Vector2(wide, PopupCard.cut_at_row(_scroll, room) if over else tall)
	card.reset_size()
	var box := card.get_combined_minimum_size()
	card.size = box
	var highest := top_margin + 18.0
	var y := roundf(top_margin + maxf(18.0, (view.y - top_margin - box.y) / 2.0))
	if _settling > 0:
		_settling -= 1
	elif _top >= 0.0 and visible:
		y = maxf(highest, minf(_top, view.y - 18.0 - box.y))
	_top = y
	card.position = Vector2(roundf((view.x - box.x) / 2.0 + _shake), y + _rise)


## Places the card again a frame from now, once (stage S15.1: never twice for one frame).
func _place_next_frame() -> void:
	get_tree().process_frame.connect(func() -> void:
		if not get_tree().process_frame.is_connected(_place):
			get_tree().process_frame.connect(_place, CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)


func relayout() -> void:
	_place.call_deferred()
	_place_next_frame()


func close() -> void:
	if not visible:
		return
	Sound.play("close")
	Focus.leave(card, _focus_before)
	_focus_before = null
	visible = false
	closed.emit()
