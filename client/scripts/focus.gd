extends RefCounted
## Stage S17.1: the keyboard inside a popup or a sheet. While one is open, Tab and Shift+Tab
## go through its controls in the order it is built (top to bottom, left to right) and round
## again, never out to the board behind; opening one takes the keyboard into it (to the card
## itself, so no control wears the ring until Tab is pressed), and closing it gives the
## keyboard back to whatever had it. tests/focus_check.gd walks every popup and sheet.

## Stage S24: contrast.gd is loaded when a ring is measured, not with this script: it reads
## politics_panel.gd, which uses this script (a circle of preloads).
const CONTRAST_PATH := "res://scripts/contrast.gd"
const Palette := preload("res://scripts/palette.gd")  # stage S29: a tooltip's width, in ems


## True for a control the keyboard can be on now.
static func reachable(control: Control) -> bool:
	if control.focus_mode != Control.FOCUS_ALL or not control.is_visible_in_tree() or control.size.x <= 0.0:
		return false
	if control is BaseButton and (control as BaseButton).disabled:
		return false
	if control is LineEdit and not (control as LineEdit).editable:
		return false
	return true


## The controls under `root` the keyboard can reach, in the order the screen is built.
static func order(root: Node) -> Array:
	var out := []
	for child in root.get_children():
		if child is Control:
			if not (child as Control).visible:
				continue
			if reachable(child as Control):
				out.append(child)
		out.append_array(order(child))
	return out


## Moves the keyboard to the next (`by` 1) or the one before (`by` -1) under `root`, round
## from the last to the first; from outside them, to the first or the last. Returns it.
static func step(root: Control, by: int) -> Control:
	var list := order(root)
	if list.is_empty():
		return null
	var at := list.find(root.get_viewport().gui_get_focus_owner())
	var next: Control = list[posmod(at + by, list.size())] if at >= 0 else (list[0] if by > 0 else list[-1])
	next.grab_focus()
	return next


## Stage S25: moves the keyboard to the next (`by` 1) or the one before (-1) in `list`, round
## from the last to the first; from outside it, to the first or the last. Returns it.
static func step_in(list: Array, viewport: Viewport, by: int) -> Control:
	if list.is_empty():
		return null
	var at := list.find(viewport.gui_get_focus_owner())
	var next: Control = list[posmod(at + by, list.size())] if at >= 0 else (list[0] if by > 0 else list[-1])
	_moved_by_key = Engine.get_process_frames()
	next.grab_focus()
	return next


## Handles Tab and Shift+Tab for `root` (a card that is open): true when the event was one.
## Stage S25: and the arrows. An arrow whose neighbour (Godot's own, by the screen) lies outside
## the card goes nowhere: it left a sheet, a popup or the report for the board behind, which
## then held the keyboard with nothing drawn. Inside the card the arrows still move between its
## controls as Godot moves them, and a control's own arrows (a slider's, a field's, the map's)
## are its own: the event is not taken, only the way out is shut for this one press. On the card
## itself (opened, nothing chosen) Down and Right go to its first control, Up and Left to its
## last, as Tab and Shift+Tab. `tab` false holds the arrows only (the report, which is no modal
## card: Tab goes on to the board as it always has).
static func kept_inside(root: Control, event: InputEvent, tab := true) -> bool:
	var by := 0
	if tab and event.is_action_pressed("ui_focus_prev", true):  # Shift+Tab also matches "next": asked first
		by = -1
	elif tab and event.is_action_pressed("ui_focus_next", true):
		by = 1
	if by == 0:
		return _arrow_kept(root, event)
	_moved_by_key = Engine.get_process_frames()  # stage S24: a tooltip comes with the keyboard
	step(root, by)
	root.get_viewport().set_input_as_handled()
	return true


const _ARROWS := [["ui_up", SIDE_TOP, -1], ["ui_down", SIDE_BOTTOM, 1], ["ui_left", SIDE_LEFT, -1], ["ui_right", SIDE_RIGHT, 1]]


static func _arrow_kept(root: Control, event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	for arrow in _ARROWS:
		if not event.is_action_pressed(arrow[0], true, true):
			continue
		var owner := root.get_viewport().gui_get_focus_owner()
		if owner == root:
			_moved_by_key = Engine.get_process_frames()
			step(root, arrow[2])
			root.get_viewport().set_input_as_handled()
			return true
		if owner == null or not root.is_ancestor_of(owner):
			return false
		var next := owner.find_valid_focus_neighbor(arrow[1])
		if next == null or next == owner or root.is_ancestor_of(next):
			return false
		# The way out shut for this press: the control is its own neighbour on that side (Godot
		# then moves the keyboard nowhere), put back once the press has been dealt with.
		var property: String = ["focus_neighbor_left", "focus_neighbor_top", "focus_neighbor_right", "focus_neighbor_bottom"][arrow[1]]
		var was: NodePath = owner.get(property)
		owner.set(property, NodePath("."))
		owner.set_deferred(property, was)
		return false
	return false


## Stage S24: Esc while a tooltip shows puts the tooltip away and does nothing else: true when
## it did (Esc closed the card under the tooltip too). A tooltip is the one embedded PopupPanel
## (the game's own lists are PopupMenus). Asked first in every `_input` that takes Esc.
static func tooltip_away(viewport: Viewport, event: InputEvent) -> bool:
	if not event.is_action_pressed("ui_cancel"):
		return false
	for window in viewport.get_embedded_subwindows():
		if window is PopupPanel and window.visible:
			window.hide()
			viewport.set_input_as_handled()
			return true
	return false


## Stage S24: what a tooltip holds is said to the keyboard and to a screen reader too. A tooltip
## shows only under a pointer that rests, so a player on the keyboard or a touch screen never
## saw a setting's description, a Budget line's or a headline figure's. The house's one way:
## `tip` sets a control's tooltip and, the same words, its description for a screen reader;
## `watch` (main.gd, once) has every control that takes the keyboard by a key (Tab, Shift+Tab,
## an arrow: not a click, not the game handing it back as a card closes) show its tooltip
## beside it, below it or else above it and never over it, drawn by the theme's own tooltip
## panel and words, so it looks as it does under the pointer. It goes when the keyboard leaves,
## when the control is pressed or hidden, and on Esc (tooltip_away: the card stays open).

## The frame in which a key moved the keyboard (Tab, Shift+Tab, an arrow), or -1.
static var _moved_by_key := -1
static var _tip: PopupPanel
static var _tip_words: Label
static var _tip_for: Control


## Sets `control`'s tooltip and its description for a screen reader to `words` (the same
## words: what the pointer is told, a reader is told); a tooltip showing for it shows them.
static func tip(control: Control, words: String) -> void:
	control.tooltip_text = words
	control.accessibility_description = plain(words)
	if showing_for() == control:
		if words == "":
			hide_tip()
		else:
			_show_tip(control)


## Notes a key that moves the keyboard; main.gd's `_input` passes every event here first.
## Stage S25: and whether the player's last press was a key or the pointer's (`keys_last`).
static func note_key(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		keys_last = false
		return
	if not (event is InputEventKey and event.pressed):
		return
	keys_last = true
	for action in ["ui_focus_next", "ui_focus_prev", "ui_up", "ui_down", "ui_left", "ui_right"]:
		if event.is_action(action, true):
			_moved_by_key = Engine.get_process_frames()
			return


## Stage S25: true while the player's last press was a key (not the pointer's).
static var keys_last := false
## Stage S25: the frame in which `leave` gave the keyboard back to what opened a card, or -1.
static var _given_back := -1


## Stage S25: true when the keyboard came where it is now by a key, this frame: Tab, Shift+Tab or
## an arrow moved it, or a card closed by a key gave it back.
static func by_key_now() -> bool:
	var frame := Engine.get_process_frames()
	return _moved_by_key == frame or (_given_back == frame and keys_last)
## Stage S25: where the keyboard goes when a card closed by a key cannot give it back to what
## opened it (gone, hidden, or nothing had it): main.gd sets it (Next month, with its ring).
static var home := Callable()
## Stage S26: the screen's Tab order where no card is open (main.gd `screen_order`), for the
## next stop a tooltip keeps clear of.
static var screen_order := Callable()


## Stage S25: `words` as a screen reader is to be given them: without the invisible characters
## that hold a figure together on the screen (the word joiner after a minus, Format.MINUS), a
## zero-width space or a soft hyphen, which a reader may spell out. Every name and description
## set through this script, and every control's as it takes the keyboard, goes through it.
static func plain(words: String) -> String:
	for invisible in ["\u2060", "\u200b", "\ufeff", "\u00ad"]:
		words = words.replace(invisible, "")
	# Stage S26: a vote's count (Format.vote, "324–326") as it is said: "324 to 326".
	if words.contains("\u2013"):
		words = RegEx.create_from_string("(\\d)\u2013(\\d)").sub(words, "$1 to $2", true)
	return words


## Stage S25: a control's name and description made plain (see `plain`), as it takes the keyboard.
static func _plain_names(control: Control) -> void:
	var name := str(control.accessibility_name)
	if name != plain(name):
		control.accessibility_name = plain(name)
	var about := str(control.accessibility_description)
	if about != plain(about):
		control.accessibility_description = plain(about)


## Has every control added to `tree` from now on show its tooltip when a key gives it the keyboard.
static func watch(tree: SceneTree) -> void:
	tree.node_added.connect(func(node: Node) -> void:
		if node is Control and not node.has_meta("tip_watched"):
			node.set_meta("tip_watched", true)  # a node moved (a card's head) is added again
			(node as Control).focus_entered.connect(_entered.bind(node))
			if node is LineEdit:  # typing: the words typed and what they find are not to be covered
				(node as LineEdit).text_changed.connect(func(_words: String) -> void: _gone(node))
			if node is Button and (node as Button).theme_type_variation == "Fold":
				_name_fold.call_deferred(node))


## Stage S24: a fold's head (Palette.fold) is named for a screen reader by its words, any figure
## standing on it, and whether it is open: "Share of the electorate, 23.4%, collapsed" (the
## triangle before its words is no word, and the engine does not say a fold's state).
static func _name_fold(head: Button) -> void:
	if not is_instance_valid(head) or head.get_parent() == null or head.get_parent().get_child_count() < 2:
		return
	var body := head.get_parent().get_child(1) as Control
	if body == null:
		return
	var said := func() -> void:
		if not is_instance_valid(head):
			return
		var words := head.text.trim_prefix("▼").trim_prefix("▶").strip_edges().to_lower()
		words = words.left(1).to_upper() + words.substr(1)
		for child in head.get_children():
			if child is Label and (child as Label).text != "":
				words += ", " + (child as Label).text
		head.accessibility_name = words + (", expanded" if body.visible else ", collapsed")
	said.call()
	body.visibility_changed.connect(said)
	head.pressed.connect(said)
	head.focus_entered.connect(said)  # the figure on it may have changed since


static func _entered(control: Control) -> void:
	_plain_names(control)  # stage S25
	if _tip_for != null and _tip_for != control:
		hide_tip()
	if _moved_by_key != Engine.get_process_frames() or not control.has_focus(true):
		return
	# Stage S25: a row the keys reach is scrolled clear of the fade that says more is below
	# (MoreBelow), so its ring shows; and the tip waits for the scroll, so it is placed by the row
	# where it ends, not where it was.
	_clear_of_fade.call_deferred(control)
	if control.tooltip_text.strip_edges() != "" and not repeats(control):
		_show_tip(control)


## Stage S25: true when a control's tooltip only says its own words again ("High incomes" on
## High incomes): it is not shown beside it for the keyboard.
static func repeats(control: Control) -> bool:
	var tip_said := _bare(control.tooltip_text)
	var own := ""
	if control.get("text") is String:
		own = _bare(str(control.get("text")))
	if own == "" and str(control.accessibility_name) != "":
		own = _bare(str(control.accessibility_name))
	return tip_said != "" and own != "" and own.contains(tip_said)


static func _bare(words: String) -> String:
	return " ".join(plain(words).to_lower().replace("\n", " ").split(" ", false))


## Stage S25: the height of MoreBelow's fade at the foot of a card that scrolls (popup.gd
## MoreBelow.FADE: this script cannot load popup.gd, which loads it).
const FADE := 40.0


static func _clear_of_fade(control: Control) -> void:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.has_focus():
		return
	var up := control.get_parent()
	while up != null and not (up is ScrollContainer and (up as ScrollContainer).follow_focus):
		up = up.get_parent()
	if up == null:
		return
	var scroll := up as ScrollContainer
	var foot := control.get_global_rect().end.y - scroll.get_global_rect().position.y
	var room := scroll.size.y - FADE
	if foot > room and control.size.y < room:
		scroll.scroll_vertical += ceili(foot - room)


## The control whose tooltip shows beside it now, or null.
static func showing_for() -> Control:
	if _tip == null or not is_instance_valid(_tip) or not _tip.visible or _tip_for == null or not is_instance_valid(_tip_for):
		return null
	return _tip_for


## The words of the tooltip showing for the keyboard, or "".
static func tip_words() -> String:
	return _tip_words.text if showing_for() != null else ""


## Stage S25: for the checks: where the tooltip showing for the keyboard stands, the control it
## must keep clear of after its own (the next stop of the Tab order), or an empty Rect2.
static func tip_rect() -> Rect2:
	return Rect2(_tip.position, _tip.size) if showing_for() != null else Rect2()


static func tip_next() -> Control:
	return _tip_next if showing_for() != null and is_instance_valid(_tip_next) else null


static func hide_tip() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.hide()
	_unhook()
	_tip_for = null
	_tip_next = null


## The control the tooltip shows for has lost the keyboard, been pressed or gone.
static func _gone(control: Control) -> void:
	if _tip_for == control:
		hide_tip()


static func _show_tip(control: Control) -> void:
	var view := control.get_viewport()
	if view == null:
		return
	if _tip == null or not is_instance_valid(_tip):
		# The engine's own tooltip, made as it makes it: a PopupPanel of the TooltipPanel kind that
		# never takes the keyboard or the pointer, and a TooltipLabel in it.
		_tip = PopupPanel.new()
		_tip.name = "keyboard_tooltip"
		_tip.theme_type_variation = "TooltipPanel"
		_tip.unfocusable = true
		_tip.mouse_passthrough = true
		_tip.transient = true
		_tip.popup_window = false
		_tip.wrap_controls = false  # sized here, from its words (a wrapped label would size it wrong)
		_tip.visible = false
		_tip_words = Label.new()
		_tip_words.theme_type_variation = "TooltipLabel"
		_tip.add_child(_tip_words)
		# Under the highest control that carries the game's theme (main), whose TooltipPanel and
		# TooltipLabel it takes, as the engine's tooltip does.
		var holder: Node = control.get_tree().root
		var up: Node = control
		while up != null:
			if up is Control and (up as Control).theme != null:
				holder = up
			up = up.get_parent()
		holder.add_child(_tip)
	if _tip_for != control:
		_unhook()
		_tip_for = control
		for signal_name in _GOES_WITH:
			if control.has_signal(signal_name):
				control.connect(signal_name, (_changed if _ARGS.has(signal_name) else _gone).bind(control))
		_tip_next = _next_stop(control)
	_tip_words.text = control.tooltip_text
	# Very long words wrap (the engine would run them off the window); the rest are as it sets them.
	# A wrapped label measures its height at the width it has, so it is given that width first.
	_tip_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tip_words.custom_minimum_size = Vector2.ZERO
	var inner := _tip_words.get_minimum_size()
	var widest := tip_widest(view.get_visible_rect().size.x)
	if inner.x > widest:
		_tip_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip_words.size = Vector2(widest, 0.0)
		inner = Vector2(widest, _tip_words.get_minimum_size().y)
		_tip_words.custom_minimum_size = inner
	var frame := _tip.get_theme_stylebox("panel")
	_tip.size = Vector2i((inner + (frame.get_minimum_size() if frame != null else Vector2.ZERO)).ceil())
	_tip_at = Rect2()
	_place_tip()
	_tip.show()
	# It follows its control while it shows (a card laid out again, a list scrolled): looked at
	# once a frame, moved only when the control has moved.
	var tree := control.get_tree()
	if not tree.process_frame.is_connected(_follow_tip):
		tree.process_frame.connect(_follow_tip)


## Stage S25: the signals that put the tooltip away and are sent with a value.
const _ARGS := {"value_changed": 1, "toggled": 1, "item_selected": 1}


static func _changed(_value: Variant, control: Control) -> void:
	_gone(control)


## Stage S25: the next stop of the Tab order after `control` within what holds it (the card
## open, or the screen), which its tooltip must not cover.
static func _next_stop(control: Control) -> Control:
	var scope := _scope(control)
	var list := order(scope)
	# Stage S26: on the screen (no card open), the order Tab follows there (main.gd screen_order:
	# the bar, the strip, the report, the board), not the tree's, in which the board came after
	# the Menu where the strip's first pennant does.
	if not scope.has_meta("focus_card") and screen_order.is_valid():
		var stops: Array = screen_order.call()
		if stops.has(control):
			list = stops
	var at := list.find(control)
	if at < 0 or list.size() < 2:
		return null
	return list[(at + 1) % list.size()]


## Stage S25: the card a control is on (Focus.enter marks it), or the screen it stands on.
static func _scope(control: Control) -> Control:
	var top: Control = control
	var up: Node = control.get_parent()
	while up != null:
		if up is Control:
			if (up as Control).has_meta("focus_card"):
				return up as Control
			top = up as Control
		up = up.get_parent()
	return top


static func _rect_of(control: Control) -> Rect2:
	var at := control.get_global_transform_with_canvas()
	return Rect2(at.origin, control.size * at.get_scale())


## Stage S25: where a tooltip goes, said once: to the right of its control, past the rest of its
## row (a slider's field) and, on a card, past the card, where the window has room; else to the
## left of the row (the card) the same way; otherwise below it, or above it where the next stop
## of the Tab order lies below (a list of rows: the row before is covered, never the next); and
## never over its own control or the next stop. Where no place keeps clear of both, below, or
## above where the window has no room below. Stage S26: on the top bar and the strip, under the
## strip, clear of both rows, aligned with its control (see "tip_band" below).
static func _place_tip() -> void:
	var control := _tip_for
	var view := control.get_viewport()
	if view == null:
		return
	var shown := view.get_visible_rect().size
	var box := Vector2(_tip.size)
	var own := _rect_of(control)
	_tip_at = own
	var keep := [own.grow(4.0)]  # with its ring
	var next_rect := Rect2()
	if _tip_next != null and is_instance_valid(_tip_next) and _tip_next.is_visible_in_tree():
		next_rect = _rect_of(_tip_next)
		keep.append(next_rect.grow(4.0))
	var scope := _scope(control)
	var row_start := own.position.x
	var row_end := own.end.x
	for other in order(scope):
		var r := _rect_of(other as Control)
		if minf(r.end.y, own.end.y) - maxf(r.position.y, own.position.y) > minf(r.size.y, own.size.y) * 0.5:
			if r.position.x >= own.position.x:
				row_end = maxf(row_end, r.end.x)
			else:
				row_start = minf(row_start, r.position.x)
	if scope.has_meta("focus_card"):  # on a card: beside the card, clear of all of it
		var card := _rect_of(scope)
		row_start = minf(row_start, card.position.x)
		row_end = maxf(row_end, card.end.x)
	var x := clampf(own.position.x, 4.0, maxf(4.0, shown.x - box.x - 4.0))
	var middle := own.position.y + (own.size.y - box.y) / 2.0
	var right := Rect2(Vector2(row_end + 8.0, middle), box)
	var left := Rect2(Vector2(row_start - 8.0 - box.x, middle), box)
	var below := Rect2(Vector2(x, own.end.y + 4.0), box)
	var above := Rect2(Vector2(x, own.position.y - 4.0 - box.y), box)
	var next_below := next_rect.size != Vector2.ZERO and next_rect.get_center().y > own.end.y
	var tries := [right, left, above, below] if next_below else [right, left, below, above]
	# Stage S26: on the top bar and the strip (the nodes in the group "tip_band") there is no room
	# beside: a control's neighbours are the next stops, and below a control of the bar is the strip.
	# The tip goes under the lowest of them, clear of both rows, its left edge under its control's;
	# past the next stop where that lies below (the month's report). The Menu's tip covered the
	# "Decide:" pennant, a pennant's the Budget balance, Decide's the pennant.
	var band_bottom := -1.0
	for band in control.get_tree().get_nodes_in_group("tip_band"):
		if band is Control and (band as Control).is_visible_in_tree() and (band as Control).is_ancestor_of(control):
			for other in control.get_tree().get_nodes_in_group("tip_band"):
				if other is Control and (other as Control).is_visible_in_tree():
					band_bottom = maxf(band_bottom, _rect_of(other as Control).end.y)
	if band_bottom >= 0.0:
		var under := Rect2(Vector2(x, band_bottom + 4.0), box)
		for k in keep:
			if (k as Rect2).intersects(under):
				under.position.y = (k as Rect2).end.y + 4.0
		tries = [under]
	var chosen := Rect2()
	for t in tries:
		var r: Rect2 = t
		r.position.y = maxf(r.position.y, 4.0)
		if r.position.x < 4.0 or r.end.x > shown.x - 4.0 or r.end.y > shown.y - 4.0:
			continue
		if keep.any(func(k: Rect2) -> bool: return k.intersects(r)):
			continue
		chosen = r
		break
	if chosen.size == Vector2.ZERO:
		chosen = below if below.end.y <= shown.y - 4.0 else above
	_tip.position = Vector2i(roundi(chosen.position.x), roundi(maxf(chosen.position.y, 0.0)))


static func _follow_tip() -> void:
	if showing_for() == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.process_frame.is_connected(_follow_tip):
			tree.process_frame.disconnect(_follow_tip)
		return
	if not _tip_for.is_visible_in_tree():
		hide_tip()
		return
	if not _rect_of(_tip_for).is_equal_approx(_tip_at):
		_place_tip()


## The widest a tooltip shown for the keyboard is before its words wrap.
const TIP_WIDEST := 560.0


## Stage S29: TIP_WIDEST in ems of the size of text, and never wider than the window (`view_x`
## across) less 16 px a side, for the keyboard's tooltip and the pointer's alike.
static func tip_widest(view_x: float) -> float:
	return minf(Palette.em(TIP_WIDEST), view_x - 32.0)


## Stage S29: the engine's own tooltip (the pointer's) wraps as the keyboard's does: its words, a
## TooltipLabel just added to its panel, are given the widest a tooltip may be when they need
## more. Called by main.gd for every node added to the tree.
static func fit_tooltip(label: Label) -> void:
	if label.theme_type_variation != "TooltipLabel" or label.get_parent() == _tip:
		return
	var tree := label.get_tree()
	var widest := tip_widest(tree.root.get_visible_rect().size.x if tree != null else 1e9)  # the game's window, not the tooltip's own
	if label.get_minimum_size().x <= widest:
		return
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(widest, 0.0)
	label.custom_minimum_size = Vector2(widest, label.get_minimum_size().y)


## What puts the tooltip away: the keyboard leaving, the control hidden or gone, pressed, its list
## opened. Stage S25: and its value changed (a slider moved, a box ticked, a choice made): the
## words were about what it was, and the card lays itself out again round the new value.
const _GOES_WITH := ["focus_exited", "hidden", "tree_exiting", "pressed", "about_to_popup", "value_changed", "toggled", "item_selected"]
static var _tip_next: Control
static var _tip_at := Rect2()


static func _unhook() -> void:
	if _tip_for == null or not is_instance_valid(_tip_for):
		return
	var was := _tip_for
	for signal_name in _GOES_WITH:
		if was.has_signal(signal_name):
			for link in was.get_signal_connection_list(signal_name):
				var target: Callable = link["callable"]
				if target.get_method() in ["_gone", "_changed"] and target.get_bound_arguments() == [was]:
					was.disconnect(signal_name, target)


## Takes the keyboard into `card` as it opens, and returns what had it (or null).
static func enter(card: Control) -> Control:
	var before := card.get_viewport().gui_get_focus_owner()
	if before != null and (before == card or card.is_ancestor_of(before)):
		before = null
	# Stage S24: whether it had the keyboard from a click only (its ring hidden), so it gets it
	# back the same way: given back with its ring, a button clicked kept Space from the month.
	if before != null:
		before.set_meta("focus_hidden", not before.has_focus(true))
	card.focus_mode = Control.FOCUS_ALL
	card.set_meta("focus_card", true)  # stage S25: what a tooltip on it keeps to (_scope)
	# Stage S24: the card is named by its title, so a screen reader says where the keyboard is.
	card.accessibility_name = plain(title_of(card))
	card.grab_focus()
	return before


## Stage S24: a card's title: the words of its first Label set as a title, shown; else "".
static func title_of(card: Node) -> String:
	for child in card.get_children():
		if child is Label and (child as Label).theme_type_variation == "Title" and (child as Label).visible and (child as Label).text != "":
			return (child as Label).text
		if child is CanvasItem and not (child as CanvasItem).visible:
			continue
		var found := title_of(child)
		if found != "":
			return found
	return ""


## Gives the keyboard back to `before` as a card closes, if it is still there to take it.
## Stage S25: the keyboard is never left nowhere by a key. The rule: it goes back to what opened
## the card; where that is gone, hidden or was nothing, and the card was closed by a key (Esc,
## Enter on Close or on an answer), it goes `home` (Next month, with its ring: Space and Enter
## then run the month or bring back the question waiting, as the player can see). Closed by the
## pointer, it goes nowhere, as before (Space is then the month; Enter does nothing).
## Stage S31: `before` is untyped: what had the keyboard may have been freed while the card was
## open (election night's button, freed when the end of the term replaced it), and a freed object
## passed to a typed argument stopped the call with a script error.
static func leave(card: Control, was: Variant) -> void:
	var before: Control = was as Control if is_instance_valid(was) else null
	var now := card.get_viewport().gui_get_focus_owner() if card.is_inside_tree() else null
	if now != null and now != card and not card.is_ancestor_of(now):
		return  # the keyboard has already gone elsewhere
	if before != null and before.is_inside_tree() and before.is_visible_in_tree() and before.focus_mode != Control.FOCUS_NONE:
		_given_back = Engine.get_process_frames()
		before.grab_focus(bool(before.get_meta("focus_hidden", false)))
		return
	if now != null:
		now.release_focus()
	if keys_last and home.is_valid():
		home.call()


## True when `control`, holding the keyboard, shows it: a ring of at least 2 px in a colour 3
## to 1 against the ground round it. Buttons of every kind, fields and text that can be
## selected draw the theme's "focus" box themselves; any other kind of control (a slider)
## draws nothing of the sort, and counts only if Palette.ring_when_focused draws it.
static func ringed(control: Control) -> bool:
	if control.has_meta("focus_drawn"):
		return true
	if not (control is BaseButton or control is LineEdit or control is RichTextLabel):
		return false
	if not control.has_theme_stylebox("focus"):
		return false
	var box := control.get_theme_stylebox("focus") as StyleBoxFlat
	if box == null or box.border_width_left < 2 or box.border_width_top < 2 or box.border_color.a < 0.99:
		return false
	var contrast: GDScript = load(CONTRAST_PATH)
	var under: Color = contrast.ground(control.get_parent() as Control) if control.get_parent() is Control else contrast.paper_darkest()
	return contrast.ratio(box.border_color, under) >= contrast.LARGE
