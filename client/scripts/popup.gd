extends Control
## Stage S13.2: the one popup, opened from what was clicked (a node, a figure on the top bar, a
## budget line). Stage S31: it fades in and rises 8 px, and closes faster than it opens; the
## board behind it dims. Esc or a click outside closes it. Following a cause inside it replaces
## the content and offers Back.

const Palette := preload("res://scripts/palette.gd")
const Sound := preload("res://scripts/sound.gd")
const Focus := preload("res://scripts/focus.gd")

signal closed

const WIDTH := 640.0
const MARGIN := 16.0
const OPEN_TIME := 0.08  # stage S31: seconds for the card to fade in and rise

var card: PanelContainer
var content: Control
## What to rebuild for Back: each [Callable returning a Control, origin Rect2].
var stack: Array = []
## Space kept clear at the top of the window (the top bar).
var top_margin := 0.0
var _veil: ColorRect
var _y := 0.0  # stage S31: the card's place, and how far below it the card still is while it opens
var _rise := 0.0
var _scroll: ScrollContainer
var _holder: MarginContainer
## Stage S21: the content's head (its pictogram, title and headline figure), fixed above the part
## that scrolls: at 1366x768 a group's Households, opened, scrolled its name and its figure off the
## top of the card. A content names its head with the meta "head" (the Controls, in order, from
## its first children); the popup moves them here as it shows the content.
var _head: MarginContainer
var _head_box: VBoxContainer
var _back: Button
var _tween: Tween
var _origin := Rect2()
## Stage S17.1: what had the keyboard before the popup opened; it gets it back.
var _focus_before: Control


## Stage S19: the sign that a card scrolls, for popups and sheets alike. It lies over a card
## whose content is in a scroll container: while there is more below, the last of what shows
## fades into the card stock, and a chevron pointing down stands in a white circle centred on
## the scroll area's bottom edge (stage S31); at the end both are gone (and
## what has gone off the top fades there the same way). It listens to the scroll bar and draws
## only when what it shows has changed, so a card that does not scroll draws nothing: no frame
## costs anything, and opening a card costs nothing more.
class MoreBelow extends Control:
	const FADE := 40.0  # the height of the foot's fade: a row and a half
	const MARK := 16.0  # of that, the band the mark stands on
	const HEAD := 16.0  # the height of the fade at the top
	const DISC := 32.0  # stage S31: the circle round the chevron, across
	const CHEVRON := 24.0  # stage S31: the chevron, across
	var _scroll: ScrollContainer
	var _below := 0.0  # 0 to 1: how much of the foot's sign shows
	var _above := 0.0

	func watch(scroll: ScrollContainer) -> void:
		_scroll = scroll
		name = "more_below"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar := scroll.get_v_scroll_bar()
		bar.value_changed.connect(func(_value: float) -> void: _read())
		bar.changed.connect(_read)
		# The scrolling part moved on its card (a heading above it grew): the sign moves with it.
		scroll.item_rect_changed.connect(func() -> void:
			if _below > 0.0 or _above > 0.0:
				queue_redraw())

	## For the checks: true while the sign that there is more below shows.
	func showing() -> bool:
		return _below > 0.0

	func _read() -> void:
		var bar := _scroll.get_v_scroll_bar()
		var rest := bar.max_value - bar.page - bar.value
		var showed := _below > 0.0 or _above > 0.0
		# Both come and go over the last few pixels of the way, so neither blinks.
		_below = clampf(rest / FADE, 0.0, 1.0) if rest >= 1.0 else 0.0
		_above = clampf(bar.value / HEAD, 0.0, 1.0) if bar.value >= 1.0 else 0.0
		if showed or _below > 0.0 or _above > 0.0:
			queue_redraw()

	func _draw() -> void:
		if _scroll == null or (_below <= 0.0 and _above <= 0.0):
			return
		# Where the scrolling part lies on this card, whatever the card's own scale as it opens.
		var at: Vector2 = (get_global_transform().affine_inverse() * _scroll.get_global_transform()).origin
		var bar := _scroll.get_v_scroll_bar()
		var wide := _scroll.size.x - (bar.size.x if bar.visible else 0.0)  # the scroll bar itself stays clear
		var clear := Color(Palette.CARD, 0.0)
		if _above > 0.0:
			var top := Color(Palette.CARD, _above)
			draw_polygon([at, at + Vector2(wide, 0), at + Vector2(wide, HEAD), at + Vector2(0, HEAD)], [top, top, clear, clear])
		if _below > 0.0:
			# Card stock from nothing to nearly whole over the fade, whole under the mark itself.
			var foot := Color(Palette.CARD, _below)
			var most := Color(Palette.CARD, 0.9 * _below)
			var end := at.y + _scroll.size.y
			var left := at.x
			var right := at.x + wide
			draw_polygon([Vector2(left, end - FADE), Vector2(right, end - FADE), Vector2(right, end - MARK), Vector2(left, end - MARK)],
				[clear, clear, most, most])
			draw_polygon([Vector2(left, end - MARK), Vector2(right, end - MARK), Vector2(right, end), Vector2(left, end)], [most, most, foot, foot])
			# Stage S31: the mark, an ink chevron in a white circle with a hairline edge and the
			# card's soft shadow, centred on the bottom edge.
			var mid := Vector2(roundf((left + right) / 2.0), roundf(end))
			var disc := StyleBoxFlat.new()
			disc.bg_color = Color(Palette.CARD, _below)
			disc.border_color = Color(Palette.RULE, _below)
			disc.set_border_width_all(1)
			disc.set_corner_radius_all(int(DISC / 2.0))
			disc.corner_detail = 16
			disc.shadow_color = Color(Palette.SHADOW, Palette.SHADOW.a * _below)
			disc.shadow_size = 4
			disc.shadow_offset = Vector2(0, 2)
			draw_style_box(disc, Rect2(mid - Vector2(DISC, DISC) / 2.0, Vector2(DISC, DISC)))
			var half := CHEVRON / 2.0
			draw_polyline(PackedVector2Array([mid + Vector2(-half * 0.6, -half * 0.3), mid + Vector2(0, half * 0.3), mid + Vector2(half * 0.6, -half * 0.3)]),
				Color(Palette.INK, _below), 2.5, true)


## Stage S31: the height for a scroll area whose content is taller than `room`: the room, cut
## back to fall in the gap after the last whole row that fits, so no row is cut in half at the
## bottom edge. A row is a child of a column (a VBox, and the columns inside it) or a row of a
## grid. The room itself where no gap lies in its lower half.
## Stage S37: the columns side by side in an HBox are looked into too (Parliament's sheet is its
## sections beside the map, and no gap was found, so its last row was cut through), and a gap is
## taken only where it cuts no single thing on any column (a label, a drawing).
static func cut_at_row(scroll: ScrollContainer, room: float) -> float:
	if scroll.get_child_count() == 0 or not scroll.get_child(0) is Control:
		return room
	var root: Control = scroll.get_child(0)
	var to_root := root.get_global_transform().affine_inverse()
	var cuts: Array = []
	var things: Array = []  # [top, bottom] of each single thing that is not a container
	var columns: Array = [root]
	while not columns.is_empty():
		var column: Control = columns.pop_back()
		var spans: Array = []  # [top, bottom] of each row, in the order they stand
		var cells: Array = column.get_children().filter(func(c): return c is Control and (c as Control).visible)
		if column is GridContainer:
			var across := maxi(1, (column as GridContainer).columns)
			for i in range(0, cells.size(), across):
				var top := INF
				var bottom := -INF
				for cell in cells.slice(i, i + across):
					var r := to_root * (cell as Control).get_global_rect()
					top = minf(top, r.position.y)
					bottom = maxf(bottom, r.end.y)
				spans.append([top, bottom])
		for child in cells:
			var r := to_root * (child as Control).get_global_rect()
			if column is VBoxContainer or column is MarginContainer or column is PanelContainer or column == root:
				spans.append([r.position.y, r.end.y])
			if child is Container and not child is ScrollContainer:
				columns.append(child)
			else:
				things.append([r.position.y, r.end.y])
		for i in spans.size() - 1:
			var end: float = spans[i][1]
			var next: float = spans[i + 1][0]
			if next >= end:
				cuts.append(floorf(end + (next - end) / 2.0))
	var best := 0.0
	for cut in cuts:
		if cut > room or cut <= best:
			continue
		if not things.any(func(t): return float(t[0]) < cut - 0.5 and float(t[1]) > cut + 0.5):
			best = cut
	return best if best >= room / 2.0 else room


## Stage S17.1: Tab stays inside the popup while it is open.
func _input(event: InputEvent) -> void:
	if is_open():
		if Focus.tooltip_away(get_viewport(), event) or Focus.kept_inside(card, event):
			return
		# Stage S24: Esc in a typed field closes the card at once, as Esc does everywhere on it
		# (the first Esc only left the field, and the second closed it). What was typed and not
		# entered goes with it: the field shows its setting again before the keyboard leaves it,
		# so leaving does not put the typing to the Commons.
		if event.is_action_pressed("ui_cancel"):
			var owner := get_viewport().gui_get_focus_owner()
			if owner is LineEdit and card.is_ancestor_of(owner):
				if owner.has_method("apply") and owner.get("value") != null:
					owner.apply(float(owner.get("value")), false)
				close()
				get_viewport().set_input_as_handled()


func _ready() -> void:
	add_to_group("popups")  # stage S14.1: a section opened inside asks it to fit again
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_veil = ColorRect.new()
	_veil.color = Color(Palette.INK, 0.08)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Stage S31: the second press of a double click is not a click outside: a node opened by a
	# double click shut again at once, under the same pointer.
	_veil.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not event.double_click:
			close())
	add_child(_veil)
	card = PanelContainer.new()
	card.name = "popup_card"
	card.add_theme_stylebox_override("panel", Palette.card(0, 8, 2))
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)
	var bar := HBoxContainer.new()
	var bar_margin := MarginContainer.new()
	for side in ["left", "right"]:
		bar_margin.add_theme_constant_override("margin_" + side, 24)  # Back and Close on the content's own edges
	bar_margin.add_theme_constant_override("margin_top", 8)
	bar_margin.add_child(bar)
	column.add_child(bar_margin)
	_back = Button.new()
	_back.name = "back"
	_back.text = "‹ Back"
	_back.accessibility_name = "Back"  # stage S24: the words alone, for a screen reader
	_back.theme_type_variation = "Link"
	_back.pressed.connect(back)
	bar.add_child(_back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var close_button := Button.new()
	close_button.name = "close"
	close_button.text = "Close  ✕"
	close_button.accessibility_name = "Close"  # stage S24: not "Close multiplication sign"
	close_button.theme_type_variation = "Link"
	close_button.pressed.connect(close)
	bar.add_child(close_button)
	_head = MarginContainer.new()
	_head.name = "popup_head"
	for side in ["left", "right"]:
		_head.add_theme_constant_override("margin_" + side, 24)  # as the content under it
	_head.add_theme_constant_override("margin_top", 4)
	_head.add_theme_constant_override("margin_bottom", 12)  # the 12 between a content's parts
	_head.visible = false
	column.add_child(_head)
	_head_box = VBoxContainer.new()
	_head_box.add_theme_constant_override("separation", 12)
	_head.add_child(_head_box)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true  # stage S17.1: what the keyboard reaches is scrolled into view
	column.add_child(_scroll)
	_holder = MarginContainer.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		_holder.add_theme_constant_override("margin_" + side, 24)
	_holder.add_theme_constant_override("margin_top", 4)
	_holder.add_theme_constant_override("margin_bottom", 24)
	_scroll.add_child(_holder)
	# Stage S19: the sign that there is more below, over the card.
	var more := MoreBelow.new()
	card.add_child(more)
	more.watch(_scroll)
	# Stage S31: placed again when the window changes size: a card open as the window shrank kept
	# its place and size, and could stand off the right edge or below the bottom.
	get_viewport().size_changed.connect(relayout)


func is_open() -> bool:
	return visible and content != null


## Opens on new content (`build` returns it) growing from `origin`, a rectangle on screen.
func open(build: Callable, origin: Rect2) -> void:
	Sound.play("open")
	stack.clear()
	var was_open := is_open()
	_show(build, origin, true)
	var before := Focus.enter(card)
	if not was_open:
		_focus_before = before


## Replaces the content, keeping the last for Back.
func push(build: Callable) -> void:
	if not is_open():
		open(build, _origin)
		return
	_show(build, _origin, false)
	Focus.enter(card)


## Stage S29: the content shown now built again (the size of text changed), its Back kept.
func rebuild() -> void:
	if not is_open() or stack.is_empty():
		return
	var last: Array = stack.pop_back()
	_show(last[0], last[1], false)


func back() -> void:
	if stack.size() < 2:
		return
	stack.pop_back()
	var last: Array = stack.pop_back()
	_show(last[0], last[1], false)
	Focus.enter(card)


func _show(build: Callable, origin: Rect2, grow: bool) -> void:
	# Stage S17.1: everything the card held goes, not only what it holds now: a popup closed
	# and another opened before the closing had finished (35 ms) left the first one's content
	# in the card, drawn under the second's (opening stops the closing that would have freed it).
	for child in _holder.get_children():
		_holder.remove_child(child)
		child.queue_free()
	_clear_head()
	content = null
	content = build.call()
	content.custom_minimum_size.x = _width() - 48.0
	_holder.add_child(content)
	_take_head(content)
	stack.append([build, origin])
	_origin = origin
	_back.visible = stack.size() > 1
	_scroll.scroll_vertical = 0
	visible = true
	_place.call_deferred(grow)
	# Wrapped text settles its height a frame later: place the card again then.
	get_tree().process_frame.connect(func() -> void:
		if not get_tree().process_frame.is_connected(_place.bind(false)):
			get_tree().process_frame.connect(_place.bind(false), CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)


## Stage S21: the content's head (meta "head") moved above the part that scrolls, as wide as
## the content; nothing for a content without one.
func _take_head(from: Control) -> void:
	var parts: Array = from.get_meta("head", []) if from.has_meta("head") else []
	for part in parts:
		if part is Control and (part as Control).get_parent() == from:
			from.remove_child(part)
			_head_box.add_child(part)
	_head_box.custom_minimum_size.x = _width() - 48.0
	_head_box.add_theme_constant_override("separation", from.get_theme_constant("separation") if from is BoxContainer else 12)
	_head.visible = _head_box.get_child_count() > 0
	# The content's own top margin is the head's foot.
	_holder.add_theme_constant_override("margin_top", 0 if _head.visible else 4)


func _clear_head() -> void:
	for child in _head_box.get_children():
		_head_box.remove_child(child)
		child.queue_free()
	_head.visible = false


## Across the window from what was clicked where there is room (stage S20), else beside it on
## the side with more room; inside the window and under the top bar.
func _place(grow: bool) -> void:
	if content == null:
		return
	var view := get_viewport_rect().size
	# Stage S30: the width again, as the window or the board may have changed (centre_disc).
	content.custom_minimum_size.x = _width() - 48.0
	if _head.visible:
		_head_box.custom_minimum_size.x = _width() - 48.0
	var room := view.y - top_margin - 2.0 * MARGIN - 50.0
	# Stage S13.6: content that can fit itself to the room (a policy's controls) does so.
	if content.has_method("fit_height"):
		content.fit_height(room)
	var tall := _holder.get_combined_minimum_size().y + 2.0  # stage S14.1: with its margins, so nothing scrolls that fits
	# Stage S21: the head stands above the scrolling part, out of its room.
	if _head.visible:
		room = maxf(room - _head.get_combined_minimum_size().y, 120.0)
	# Stage S31: a body taller than the room ends in a gap between rows, the scroll bar shown.
	var over := tall > room
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS if over else ScrollContainer.SCROLL_MODE_AUTO
	_scroll.custom_minimum_size = Vector2(_width(), cut_at_row(_scroll, room) if over else tall)
	card.reset_size()
	var box := card.get_combined_minimum_size()
	var x := 0.0
	var y := clampf(_origin.get_center().y - box.y / 2.0, top_margin + MARGIN, maxf(top_margin + MARGIN, view.y - MARGIN - box.y))
	# Stage S20: opened from the board (or a sheet), on the far side of the window from what was
	# pressed, so the node and the links the board draws from it stay in view (beside it, the
	# card lay over them); beside it, as before, where the far side would still cover it, and
	# for a figure on the top bar, which the card opens beside (and with no origin, a point).
	var left_side := _origin.get_center().x >= view.x / 2.0
	var far := Rect2(Vector2(MARGIN if left_side else view.x - MARGIN - box.x, y), box)
	if _origin.position.y >= top_margin and _origin.size.x > 1.0 and not far.intersects(_origin.grow(16.0)):
		x = far.position.x
	elif _origin.get_center().x < view.x / 2.0:
		x = _origin.end.x + 28.0
		if x + box.x > view.x - MARGIN:
			x = view.x - MARGIN - box.x
	else:
		x = _origin.position.x - 28.0 - box.x
		if x < MARGIN:
			x = MARGIN
	_y = y
	card.position = Vector2(x, y + _rise)
	card.size = box
	if not grow:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	card.pivot_offset = box / 2.0
	card.scale = Vector2.ONE
	card.modulate.a = 0.0
	_veil.modulate.a = 0.0
	# Stage S14.1: open in a tenth of a second, close in less; input is never held up.
	# Stage S31: the card fades in and rises 8 px over 80 ms (it grew from its node before), as
	# fast as it grew then. The veil fades in with it.
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(func(v: float) -> void:
		_rise = v
		card.position.y = _y + v, 8.0, 0.0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(card, "modulate:a", 1.0, OPEN_TIME)
	_tween.tween_property(_veil, "modulate:a", 1.0, OPEN_TIME)


## Stage S13.4: the card's width: the content's own (a policy's two columns), or WIDTH.
## Stage S29: in ems: it grows with the size of text, to the window less its margins at most (a
## card's words wrap and its columns are in ems too, so what fits at 100% fits at every size).
func _width() -> float:
	var base: float = content.popup_width() if content != null and content.has_method("popup_width") else WIDTH
	var width := minf(Palette.em(base), get_viewport_rect().size.x - 2.0 * MARGIN)
	# Stage S30: on the board, no wider than the room beside the centre's disc, so the card never
	# covers the approval figure; never narrower than NARROWEST, where the board's own width stands.
	var disc := centre_disc()
	if disc.size.x > 0.0:
		var room := minf(disc.position.x, get_viewport_rect().size.x - disc.end.x) - 2.0 * MARGIN
		if room >= Palette.em(NARROWEST):
			width = minf(width, room)
	return width


## Stage S30: the narrowest a card is made to keep clear of the centre: a row of "What is moving
## them" (a name 224 wide, a bar 160, its figure 88, two gaps of 12) and the card's margins (48).
const NARROWEST := 544.0


## Stage S30: the centre's disc on the screen, from the board among the popup's ancestors' fields
## (main's `board`); Rect2() while a sheet is open over the board, or with no board.
func centre_disc() -> Rect2:
	var up := get_parent()
	while up != null:
		var board: Variant = up.get("board")
		if board is Control and (board as Control).visible:
			if up.has_method("overlay_open") and str(up.call("overlay_open")) != "":
				return Rect2()
			var nodes: Variant = (board as Control).get("nodes")
			if not nodes is Dictionary or not (nodes as Dictionary).has("centre"):
				return Rect2()
			var centre: Dictionary = nodes["centre"]
			var r := float(centre.get("r", 0.0))
			var at: Vector2 = centre.get("pos", Vector2.ZERO) + (board as Control).position
			return Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0) if r > 0.0 else Rect2()
		up = up.get_parent()
	return Rect2()


func close() -> void:
	if not visible:
		return
	Sound.play("close")
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_rise = 0.0
	var gone := content
	content = null
	stack.clear()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(card, "scale", Vector2(0.85, 0.85), 0.035).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(card, "modulate:a", 0.0, 0.035)
	_tween.tween_property(_veil, "modulate:a", 0.0, 0.035)
	_tween.chain().tween_callback(func() -> void:
		if content == null:
			visible = false
			_clear_head()  # stage S21: the head went with its content
		if gone != null:
			gone.queue_free())
	Focus.leave(card, _focus_before)
	_focus_before = null
	closed.emit()


## Lays the card out again when its content grows (a chart filled, a trace arrived).
func relayout() -> void:
	if is_open():
		_place.call_deferred(false)
		# Stage S17.1: and once more a frame on, when wrapped text has settled its height: a fold
		# opened in a popup with room to spare was left with a scroll bar.
		get_tree().process_frame.connect(func() -> void:
			if is_open():
				_place(false), CONNECT_ONE_SHOT)
