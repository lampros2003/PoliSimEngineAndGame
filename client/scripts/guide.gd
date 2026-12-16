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
## Stage S28: what the step points at (shapes, see `_steps_on`), and whether its frame is round.
var _aim: Array = []
var _round := false
var _marks: Control
## Stage S20: the height at the top kept clear of a card (the top bar, which is drawn over it).
var top_clear := 12.0


func _ready() -> void:
	name = "guide"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Palette.card(24, 6, 2))
	card.custom_minimum_size.x = Palette.em(380.0)  # stage S29: in ems
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	_count = Palette.caps("")
	box.add_child(_count)
	_title = Label.new()
	_title.theme_type_variation = "Title"
	Palette.set_type(_title, "subtitle")  # stage S29: by its kind
	box.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = Palette.em(340.0)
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
	# Stage S28: the frame and the pointer on a layer above the top bar (main.gd keeps the bar over
	# the guide, so its figures stay clear of the dimming): the frame round Next month was hidden
	# under it, and the pointer to the key's small button would be too.
	_marks = Control.new()
	_marks.name = "marks"
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.z_index = 1
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## Stage S23: the guide on `board`: its steps, each pointing at something on it now (a step
## whose target the model lacks, no groups say, is left out). `node_rect` gives a node's
## rectangle on screen with its name, `ring_rect` the ring of groups, and `next_button` is the
## button that runs the next month. (The steps and their words were main.gd's.)
## Stage S28: and `key_button`, the top bar's "?", which opens the key: both readers of S28.1 needed
## the key and found it only at the end (finding 5), so a step points at it, before the last.
func begin_on(board: Control, node_rect: Callable, ring_rect: Callable, next_button: Control, key_button: Control = null) -> void:
	begin(_steps_on(board, node_rect, ring_rect, next_button, key_button))


## Stage S28: each step has, besides its frame (`target`), what it points at (`aim`): shapes on
## screen, a Rect2 or a circle as Vector3(x, y, radius), and the pointer ends just inside the
## first of them it meets on its way to the first one's centre. The pointer used to end at the
## frame's nearest corner, which for the ring of groups (a circle in a square frame) was empty
## board: at 1440x900 it landed on Bank Rate (S28.1, finding 4). A step with `round` frames a
## circle, not a square.
func _steps_on(board: Control, node_rect: Callable, ring_rect: Callable, next_button: Control, key_button: Control = null) -> Array:
	var steps := []
	# Stage S20: no step on the centre: its words ("Approval, the months to the election,
	# political capital") were the words printed on what it pointed at. Each step's card keeps
	# clear of the nodes round its target (`avoid`), not only of the target.
	var avoid := func() -> Array: return _avoid(board, node_rect, ring_rect)
	var node_step := func(kind: String, title: String, text: String) -> void:
		if board.keys_of(kind).is_empty():
			return
		# Stage S28: the node is chosen when the step shows, by the board as it is laid out then
		# (`_clear_node`), and framed tightly round its disc and its name.
		var key := func() -> String: return _clear_node(board, kind, ring_rect)
		steps.append({"title": title, "text": text, "avoid": avoid,
			"target": func() -> Rect2: return _node_box(board, key.call()),
			"aim": func() -> Array: return _node_shapes(board, key.call())})
	node_step.call("policy", "Your policies", "Click one to change it.")
	# Stage S20: in a month where nothing has moved, "see why it moved" pointed at nothing.
	# Stage S22: named for what it points at, the statistics ("The country" is the nation's
	# own line on a group's chart, and nothing else).
	node_step.call("indicator", "Statistics", "What you are judged by.")
	if not board.keys_of("group").is_empty():
		# Stage S20: "The outer edge is how many back you" disagreed with the key.
		steps.append({"title": "The people", "target": func() -> Rect2: return ring_rect.call(),
			"text": "Voters, by group.", "avoid": avoid, "round": true,
			"aim": func() -> Array: return [_circle_of(ring_rect.call())]})
	if key_button != null:
		steps.append({"title": "The key", "target": func() -> Rect2: return key_button.get_global_rect(),
			"text": "What every mark means.", "aim": func() -> Array: return [key_button.get_global_rect()]})
	steps.append({"title": "Next month", "target": func() -> Rect2: return next_button.get_global_rect(),
		"text": "Or press Space.", "aim": func() -> Array: return [next_button.get_global_rect()]})
	return steps


## Stage S28: a node's disc on screen, as Vector3(x, y, radius), and its name's rectangle.
func _node_shapes(board: Control, key: String) -> Array:
	if key == "" or not board.nodes.has(key):
		return []
	var node: Dictionary = board.nodes[key]
	var centre: Vector2 = node["pos"] + board.position
	var out: Array = [Vector3(centre.x, centre.y, float(node["r"]))]
	var label: Rect2 = node.get("label_rect", Rect2())
	if label.size != Vector2.ZERO:
		out.append(Rect2(label.position + board.position, label.size))
	return out


## Stage S28: the rectangle round a node's disc and its name, and no more (main.gd's `_node_rect`
## adds 10 px round the name, for a popup to stand clear; as a frame that cut the names beside it).
func _node_box(board: Control, key: String) -> Rect2:
	var box := Rect2()
	for shape in _node_shapes(board, key):
		var r: Rect2 = _rect_of(shape)
		box = r if box.size == Vector2.ZERO else box.merge(r)
	return box


static func _rect_of(shape) -> Rect2:
	if shape is Vector3:
		var s: Vector3 = shape
		return Rect2(s.x - s.z, s.y - s.z, s.z * 2.0, s.z * 2.0)
	return shape


static func _circle_of(square: Rect2) -> Vector3:
	var c := square.get_center()
	return Vector3(c.x, c.y, minf(square.size.x, square.size.y) / 2.0)


## Stage S28: the node of `kind` the guide frames: the first of the most important whose frame
## (`_node_box` grown by FRAME) lies inside the board's window and crosses no other node's disc or
## name and not the ring of groups; failing that, the one whose frame crosses least. At 1440x900
## the frame of Income tax, the first policy, cut through the name of National Insurance under it
## (S28.1, finding 4); which nodes stand clear depends on the size of the window, so it is chosen
## as the step shows.
func _clear_node(board: Control, kind: String, ring_rect: Callable) -> String:
	var others: Array = []
	for k in board.order:
		if str(board.nodes[k]["kind"]) in ["policy", "indicator"]:
			others.append([k, _node_shapes(board, k)])
	var ring := _circle_of(ring_rect.call()) if not board.keys_of("group").is_empty() else Vector3.ZERO
	var view := Rect2(Vector2(0, top_clear), size - Vector2(0, top_clear))
	var best := ""
	var best_cost := INF
	for k in board.keys_of(kind):
		var frame := _node_box(board, k).grow(FRAME)
		var cost := 0.0
		if not view.encloses(frame):
			cost += 1.0e6
		for other in others:
			if other[0] == k:
				continue
			for shape in other[1]:
				var crossed := frame.intersection(_rect_of(shape)).get_area()
				cost += crossed if crossed > 4.0 else 0.0  # a corner's grazing is not a cut
		if ring.z > 0.0 and frame.get_center().distance_to(Vector2(ring.x, ring.y)) < ring.z + frame.size.length() / 2.0:
			var nearest := Vector2(ring.x, ring.y).clamp(frame.position, frame.end)
			if nearest.distance_to(Vector2(ring.x, ring.y)) < ring.z:
				cost += 1.0e5
		cost += float(3 - int(board.nodes[k]["tier"])) * 40.0  # the more important first, of the clear
		if cost < best_cost:
			best_cost = cost
			best = k
	return best


## Stage S28: the space between a thing and its frame.
const FRAME := 6.0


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


## Stage S28: where the step's pointer ends (its arrowhead's tip), on screen; nothing when it
## draws none.
func pointer_tip() -> Vector2:
	var ends := _pointer()
	return ends[1] if not ends.is_empty() else Vector2(-1, -1)


## Stage S28: the pointer from the card to what the step points at, [from, to]: from the card's
## edge toward the centre of the first shape it aims at, to just inside the first shape it meets
## on the way (a node's name before its disc, the ring's outer edge), or [] when the card is on it.
func _pointer() -> Array:
	var c := Rect2(card.position, card.size)
	var goal: Vector2 = _target.get_center()
	if not _aim.is_empty():
		goal = _rect_of(_aim[0]).get_center()
	var a := Vector2(clampf(goal.x, c.position.x, c.end.x), clampf(goal.y, c.position.y, c.end.y))
	var length := a.distance_to(goal)
	if length < 12.0:
		return []
	var dir := (goal - a) / length
	var t := 0.0
	while t < length:
		var p := a + dir * t
		if _aim.is_empty() and _target.has_point(p):
			break
		if _aim.any(func(shape) -> bool: return _inside(shape, p)):
			break
		t += 1.0
	t = minf(t + INSIDE, length)
	if t < 12.0:
		return []
	return [a, a + dir * t]


## Stage S28: how far the pointer's tip goes inside what it points at.
const INSIDE := 4.0


static func _inside(shape, p: Vector2) -> bool:
	if shape is Vector3:
		var s: Vector3 = shape
		return p.distance_to(Vector2(s.x, s.y)) <= s.z
	return (shape as Rect2).has_point(p)


func _show_step() -> void:
	if not visible or index >= steps.size():
		return
	var step: Dictionary = steps[index]
	_count.text = ("Step %d of %d" % [index + 1, steps.size()]).to_upper()
	_title.text = str(step["title"])
	_text.text = str(step["text"])
	_next.text = "Next" if index < steps.size() - 1 else "Start playing"
	_target = (step["target"] as Callable).call().grow(FRAME + (2.0 if step.get("round", false) else 0.0))
	_round = bool(step.get("round", false))
	card.reset_size()
	var box := card.get_combined_minimum_size()
	var view := size
	var avoid: Array = (step["avoid"] as Callable).call() if step.get("avoid") is Callable else []
	card.position = _place_card(box, view, avoid)
	card.size = box
	_aim = (step["aim"] as Callable).call() if step.get("aim") is Callable else []
	queue_redraw()
	_marks.queue_redraw()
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
	if _round:
		# Stage S28: a round thing (the ring of groups) is framed by a circle, and the corners of
		# its square are dimmed with the rest: the square took in the statistics round the ring.
		var centre := t.get_center()
		var radius := minf(t.size.x, t.size.y) / 2.0
		for corner in 4:
			var at := Vector2(t.position.x if corner in [0, 3] else t.end.x, t.position.y if corner < 2 else t.end.y)
			var from := PI + PI / 2.0 * corner
			var points := PackedVector2Array([at])
			for i in 17:
				points.append(centre + Vector2.from_angle(from + PI / 2.0 * i / 16.0) * radius)
			draw_colored_polygon(points, dim)


## Stage S28: the frame and the pointer, over the top bar (`_marks`).
func _draw_marks() -> void:
	var t := _target
	if _round:
		var centre := t.get_center()
		var radius := minf(t.size.x, t.size.y) / 2.0
		_marks.draw_arc(centre, radius, 0.0, TAU, 128, Palette.WAITING, 3.0, true)
		_marks.draw_arc(centre, radius + 2.5, 0.0, TAU, 128, Palette.INK, 1.0, true)
	else:
		_marks.draw_rect(t, Palette.WAITING, false, 3.0)
		_marks.draw_rect(t.grow(2.5), Palette.INK, false, 1.0)  # stage S17.1: ochre alone is lost on the dimmed board
	# The arrow from the card to what the step points at (stage S28: its tip inside it).
	var ends := _pointer()
	if not ends.is_empty():
		var a: Vector2 = ends[0]
		var b: Vector2 = ends[1]
		var dir := (b - a).normalized()
		_marks.draw_line(a, b - dir * 10.0, Palette.INK, 3.0, true)
		var side := dir.orthogonal()
		_marks.draw_colored_polygon(PackedVector2Array([b, b - dir * 16.0 + side * 8.0, b - dir * 16.0 - side * 8.0]), Palette.INK)


func _gui_input(event: InputEvent) -> void:
	accept_event()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		finish()
		get_viewport().set_input_as_handled()
	elif visible:
		Focus.kept_inside(card, event)  # stage S17.1: Tab stays on the guide's own buttons
