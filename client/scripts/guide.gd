extends Control
## Stage S13.6: the first minutes. A few short steps, each a small card with an arrow to a
## real thing on the screen (the centre, a policy, the indicators, the people, Next month),
## the rest of the screen dimmed a little, and Next and Skip. Esc skips; Enter or Space
## goes on. Shown on a player's first game (main.gd decides), and again from the menu.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")

signal finished

## Each step: {title, text, target: Callable returning a Rect2 on screen}.
var steps: Array = []
var index := 0
## False to leave the "guide seen" setting alone when it ends (the checks).
var remember := true
var card: PanelContainer
var _title: Label
var _text: Label
var _count: Label
var _next: Button
var _skip: Button
var _target := Rect2()
## Stage S20: the height at the top kept clear of a card (the top bar, which is drawn over it).
var top_clear := 12.0


func _ready() -> void:
	name = "guide"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Palette.card(24, 6, 2))
	card.custom_minimum_size.x = 380.0
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	_count = Palette.caps("")
	box.add_child(_count)
	_title = Label.new()
	_title.theme_type_variation = "Title"
	_title.add_theme_font_size_override("font_size", 22)
	box.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 340.0
	box.add_child(_text)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	_next = Button.new()
	_next.name = "next"
	_next.theme_type_variation = "Primary"
	_next.pressed.connect(next)
	buttons.add_child(_next)
	_skip = Button.new()
	_skip.name = "skip"
	_skip.text = "Skip the guide"
	_skip.theme_type_variation = "Link"
	_skip.pressed.connect(finish)
	buttons.add_child(_skip)
	resized.connect(_show_step)


## Stage S23: the guide on `board`: its steps, each pointing at something on it now (a step
## whose target the model lacks, no groups say, is left out). `node_rect` gives a node's
## rectangle on screen with its name, `ring_rect` the ring of groups, and `next_button` is the
## button that runs the next month. (The steps and their words were main.gd's.)
func begin_on(board: Control, node_rect: Callable, ring_rect: Callable, next_button: Control) -> void:
	begin(_steps_on(board, node_rect, ring_rect, next_button))


func _steps_on(board: Control, node_rect: Callable, ring_rect: Callable, next_button: Control) -> Array:
	var steps := []
	var first := func(kind: String) -> String:
		var keys: PackedStringArray = board.keys_of(kind)
		for k in keys:
			if int(board.nodes[k]["tier"]) == 3:
				return k
		return keys[0] if not keys.is_empty() else ""
	# Stage S20: no step on the centre: its words ("Approval, the months to the election,
	# political capital") were the words printed on what it pointed at. Each step's card keeps
	# clear of the nodes round its target (`avoid`), not only of the target.
	var avoid := func() -> Array: return _avoid(board, node_rect, ring_rect)
	var policy: String = first.call("policy")
	if policy != "":
		steps.append({"title": "Your policies", "target": func() -> Rect2: return node_rect.call(policy),
			"text": "Click one to change it.", "avoid": avoid})
	var indicator: String = first.call("indicator")
	if indicator != "":
		# Stage S20: in a month where nothing has moved, "see why it moved" pointed at nothing.
		# Stage S22: named for what it points at, the statistics ("The country" is the nation's
		# own line on a group's chart, and nothing else).
		steps.append({"title": "Statistics", "target": func() -> Rect2: return node_rect.call(indicator),
			"text": "What you are judged by.", "avoid": avoid})
	var group: String = first.call("group")
	if group != "":
		# Stage S20: "The outer edge is how many back you" disagreed with the key.
		steps.append({"title": "The people", "target": func() -> Rect2: return ring_rect.call(),
			"text": "Voters, by group.", "avoid": avoid})
	steps.append({"title": "Next month", "target": func() -> Rect2: return next_button.get_global_rect(),
		"text": "Or press Space."})
	return steps


## Stage S20: what a guide's card should keep clear of: every policy and statistic on the
## board with its name, and the centre with the ring of groups.
func _avoid(board: Control, node_rect: Callable, ring_rect: Callable) -> Array:
	var out := [ring_rect.call()]
	for k in board.order:
		if str(board.nodes[k]["kind"]) in ["policy", "indicator"]:
			out.append(node_rect.call(k))
	return out


func begin(the_steps: Array) -> void:
	steps = the_steps
	index = 0
	visible = not steps.is_empty()
	_show_step()


func next() -> void:
	index += 1
	if index >= steps.size():
		finish()
	else:
		_show_step()


func finish() -> void:
	if not visible:
		return
	visible = false
	finished.emit()


## The step on screen, as its title, and the rectangle it points at.
func step_title() -> String:
	return _title.text if visible else ""


func target() -> Rect2:
	return _target


func _show_step() -> void:
	if not visible or index >= steps.size():
		return
	var step: Dictionary = steps[index]
	_count.text = ("Step %d of %d" % [index + 1, steps.size()]).to_upper()
	_title.text = str(step["title"])
	_text.text = str(step["text"])
	_next.text = "Next" if index < steps.size() - 1 else "Start playing"
	_target = (step["target"] as Callable).call().grow(8.0)
	card.reset_size()
	var box := card.get_combined_minimum_size()
	var view := size
	var avoid: Array = (step["avoid"] as Callable).call() if step.get("avoid") is Callable else []
	card.position = _place_card(box, view, avoid)
	card.size = box
	queue_redraw()
	if is_inside_tree():
		_next.grab_focus.call_deferred()


## Stage S20: where the card goes: beside its target, a little way off, and clear of what is
## round it (`avoid`: rectangles on screen, a node and its name each). Tried on every side, at
## a few distances and slid along the side; the place that covers least of what lies near the
## target wins, the nearer place of two that cover alike. (It went on the side with the most
## room, and at 1366x768 covered the policies beside the one it pointed at.)
func _place_card(box: Vector2, view: Vector2, avoid: Array) -> Vector2:
	var low := Vector2(12, top_clear)
	var high := (view - box - Vector2(12, 12)).max(low)
	var near: Array = []
	for item in avoid:
		var r: Rect2 = item
		if r.encloses(_target) or _target.grow(8.0).encloses(r):
			continue  # the target itself, or what it holds
		if r.size.x > box.x * 1.5:
			r = r.grow(-r.size.x * 0.12)  # a large round thing (the ring): its box's corners are empty
		var far := r.get_center().distance_to(_target.get_center())
		near.append([r, 4.0 if far < 320.0 else 1.0])
	var best := Vector2.ZERO
	var best_cost := INF
	for side in ["right", "left", "below", "above"]:
		for gap in [32.0, 56.0, 96.0, 144.0]:
			for slide in [0.0, -0.25, 0.25, -0.5, 0.5, -0.75, 0.75]:
				var at := Vector2.ZERO
				match side:
					"right":
						at = Vector2(_target.end.x + gap, _target.get_center().y - box.y / 2.0 + slide * box.y)
					"left":
						at = Vector2(_target.position.x - gap - box.x, _target.get_center().y - box.y / 2.0 + slide * box.y)
					"below":
						at = Vector2(_target.get_center().x - box.x / 2.0 + slide * box.x, _target.end.y + gap)
					"above":
						at = Vector2(_target.get_center().x - box.x / 2.0 + slide * box.x, _target.position.y - gap - box.y)
				at = at.clamp(low, high)
				var c := Rect2(at, box)
				var cost := c.intersection(_target).get_area() * 1000.0
				for pair in near:
					cost += (c.intersection(pair[0] as Rect2)).get_area() * float(pair[1])
				cost += c.get_center().distance_to(_target.get_center()) * 24.0
				if cost < best_cost:
					best_cost = cost
					best = at
	return best


func _draw() -> void:
	var dim := Color(Palette.INK, 0.28)
	var t := _target
	draw_rect(Rect2(0, 0, size.x, t.position.y), dim)
	draw_rect(Rect2(0, t.end.y, size.x, size.y - t.end.y), dim)
	draw_rect(Rect2(0, t.position.y, t.position.x, t.size.y), dim)
	draw_rect(Rect2(t.end.x, t.position.y, size.x - t.end.x, t.size.y), dim)
	draw_rect(t, Palette.OCHRE, false, 3.0)
	draw_rect(t.grow(2.5), Palette.INK, false, 1.0)  # stage S17.1: ochre alone is lost on the dimmed board
	# The arrow from the card to its target.
	var c := Rect2(card.position, card.size)
	var a := Vector2(clampf(t.get_center().x, c.position.x, c.end.x), clampf(t.get_center().y, c.position.y, c.end.y))
	var b := Vector2(clampf(c.get_center().x, t.position.x, t.end.x), clampf(c.get_center().y, t.position.y, t.end.y))
	if a.distance_to(b) > 12.0:
		var dir := (b - a).normalized()
		b -= dir * 4.0
		draw_line(a, b - dir * 10.0, Palette.INK, 3.0, true)
		var side := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([b, b - dir * 16.0 + side * 8.0, b - dir * 16.0 - side * 8.0]), Palette.INK)


func _gui_input(event: InputEvent) -> void:
	accept_event()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		finish()
		get_viewport().set_input_as_handled()
	elif visible:
		Focus.kept_inside(card, event)  # stage S17.1: Tab stays on the guide's own buttons
