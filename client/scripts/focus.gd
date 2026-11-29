extends RefCounted
## Stage S17.1: the keyboard inside a popup or a sheet. While one is open, Tab and Shift+Tab
## go through its controls in the order it is built (top to bottom, left to right) and round
## again, never out to the board behind; opening one takes the keyboard into it (to the card
## itself, so no control wears the ring until Tab is pressed), and closing it gives the
## keyboard back to whatever had it. tests/focus_check.gd walks every popup and sheet.

## Stage S24: contrast.gd is loaded when a ring is measured, not with this script: it reads
## politics_panel.gd, which uses this script (a circle of preloads).
const CONTRAST_PATH := "res://scripts/contrast.gd"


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


## Handles Tab and Shift+Tab for `root` (a card that is open): true when the event was one.
static func kept_inside(root: Control, event: InputEvent) -> bool:
	var by := 0
	if event.is_action_pressed("ui_focus_prev", true):  # Shift+Tab also matches "next": asked first
		by = -1
	elif event.is_action_pressed("ui_focus_next", true):
		by = 1
	if by == 0:
		return false
	_moved_by_key = Engine.get_process_frames()  # stage S24: a tooltip comes with the keyboard
	step(root, by)
	root.get_viewport().set_input_as_handled()
	return true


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
	control.accessibility_description = words
	if showing_for() == control:
		if words == "":
			hide_tip()
		else:
			_show_tip(control)


## Notes a key that moves the keyboard; main.gd's `_input` passes every event here first.
static func note_key(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	for action in ["ui_focus_next", "ui_focus_prev", "ui_up", "ui_down", "ui_left", "ui_right"]:
		if event.is_action(action, true):
			_moved_by_key = Engine.get_process_frames()
			return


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
	if _tip_for != null and _tip_for != control:
		hide_tip()
	if _moved_by_key == Engine.get_process_frames() and control.tooltip_text.strip_edges() != "" and control.has_focus(true):
		_show_tip(control)


## The control whose tooltip shows beside it now, or null.
static func showing_for() -> Control:
	if _tip == null or not is_instance_valid(_tip) or not _tip.visible or _tip_for == null or not is_instance_valid(_tip_for):
		return null
	return _tip_for


## The words of the tooltip showing for the keyboard, or "".
static func tip_words() -> String:
	return _tip_words.text if showing_for() != null else ""


static func hide_tip() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.hide()
	_unhook()
	_tip_for = null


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
				control.connect(signal_name, _gone.bind(control))
	_tip_words.text = control.tooltip_text
	# Very long words wrap (the engine would run them off the window); the rest are as it sets them.
	# A wrapped label measures its height at the width it has, so it is given that width first.
	_tip_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tip_words.custom_minimum_size = Vector2.ZERO
	var inner := _tip_words.get_minimum_size()
	if inner.x > TIP_WIDEST:
		_tip_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip_words.size = Vector2(TIP_WIDEST, 0.0)
		inner = Vector2(TIP_WIDEST, _tip_words.get_minimum_size().y)
		_tip_words.custom_minimum_size = inner
	var frame := _tip.get_theme_stylebox("panel")
	var box := (inner + (frame.get_minimum_size() if frame != null else Vector2.ZERO)).ceil()
	var shown := view.get_visible_rect().size
	var at := control.get_global_transform_with_canvas()
	var rect := Rect2(at.origin, control.size * at.get_scale())
	var y := rect.end.y + 4.0
	if y + box.y > shown.y - 4.0:
		y = rect.position.y - 4.0 - box.y  # no room below: above it, never over it
	var x := clampf(rect.position.x, 4.0, maxf(4.0, shown.x - box.x - 4.0))
	_tip.position = Vector2i(roundi(x), roundi(maxf(y, 0.0)))
	_tip.size = Vector2i(box)
	_tip.show()


## The widest a tooltip shown for the keyboard is before its words wrap.
const TIP_WIDEST := 560.0


## What puts the tooltip away: the keyboard leaving, the control hidden or gone, pressed, its list opened.
const _GOES_WITH := ["focus_exited", "hidden", "tree_exiting", "pressed", "about_to_popup"]


static func _unhook() -> void:
	if _tip_for == null or not is_instance_valid(_tip_for):
		return
	var was := _tip_for
	for signal_name in _GOES_WITH:
		if was.has_signal(signal_name):
			for link in was.get_signal_connection_list(signal_name):
				var target: Callable = link["callable"]
				if target.get_method() == "_gone" and target.get_bound_arguments() == [was]:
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
	# Stage S24: the card is named by its title, so a screen reader says where the keyboard is.
	card.accessibility_name = title_of(card)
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
static func leave(card: Control, before: Control) -> void:
	var now := card.get_viewport().gui_get_focus_owner() if card.is_inside_tree() else null
	if now != null and now != card and not card.is_ancestor_of(now):
		return  # the keyboard has already gone elsewhere
	if before != null and is_instance_valid(before) and before.is_inside_tree() and before.is_visible_in_tree() and before.focus_mode != Control.FOCUS_NONE:
		before.grab_focus(bool(before.get_meta("focus_hidden", false)))
	elif now != null:
		now.release_focus()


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
