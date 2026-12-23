extends SceneTree
## Stage S50: a board with many more policies. The scenario's board (models/uk/scenarios/2025.toml
## unless --scenario names another) as it is, and then with copies of its policies added in
## memory, area by area, to 60, 100 and 140 policies in force (no area over OPEN_MOST), at 1366x768
## and 1920x1080. At rest: no two discs (with their gauges) overlap, nor the 4 px round each that a
## click takes; no disc is under DISC_LEAST; nothing overlaps (`overlaps`); every name shown at
## rest belongs to its own node by board_check's rule and touches no other name or disc; a
## policy's name stands only where the board allows it (`named_at_rest`); every policy is found
## by the pointer at its disc and by the arrows from the centre and back. Every area opened by
## its name: each of its policies on the card with its whole name, no two discs or names on it
## overlapping, each policy found by the pointer on its row and by the arrows; the card on the
## board, clear of the approval medallion and of every statistic lit (its disc and its name);
## closed, every node is where it was. A click on an area's name opens it and a click outside
## shuts it; Enter on its name opens it with the keys on its first policy, Esc shuts it with the
## keys back on its name; a policy found by search opens its area.
## Stage S50.1: and at 1440x900. On a crowded board a statistic's name may give way at rest
## (web.gd _give_way): its disc is still found by the pointer and the arrows, its name shows when
## pointed at, and no more than a third of the statistics' names give way.
## Stage S55: and the scenario's own board with 20 made-up entries more (--extra=N for others), policies and
## statistics; there and on the board as it is, a rim in two rows names every policy at rest.
## With --shots=DIR (and a display) it photographs, at 1366x768, the board at rest and with its
## fullest area open, as it is and with 140 policies.

const BoardCheck := preload("res://tests/board_check.gd")
const SIZES := [Vector2(1366, 768), Vector2(1440, 900), Vector2(1920, 1080)]
const COUNTS := [0, 60, 100, 140]  # 0: the scenario's own board
const ARROWS := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var main: Control
var shots := ""
var counts: Array = COUNTS
var extra := 20  # stage S55: made-up entries added to the scenario's own board, as a case of its own
var _copies: Array = []
var _said: Array = []
var _faults: Array = []
var _gave_way := 0  # stage S50.1: the statistics' names that gave way on the board last looked at


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
		elif arg.begins_with("--counts="):  # to look at some counts only, by hand
			counts = Array(arg.substr(9).split(",")).map(func(c): return int(c))
		elif arg.begins_with("--extra="):
			extra = int(arg.substr(8))
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	main.advance(1)
	await _settle()
	if main.failed:
		return _fail("the game did not start")
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 1)
	await _settle()
	main.report.dismiss()
	var board = main.board
	var waited := Time.get_ticks_msec()
	while main.effects_running or board.effects.is_empty():
		await process_frame
		if Time.get_ticks_msec() - waited > 150000:
			return _fail("the effects table never arrived")
	var own: int = board.keys_of("policy").size()
	var cases: Array = counts.filter(func(c): return c == 0 or c > own)
	if extra > 0:
		cases.append(-extra)
	for count in cases:
		if count < 0:
			_extra(board, extra)
		else:
			_fill(board, count)
		var have: int = board.keys_of("policy").size()
		if count > 0 and have != count:
			return _fail("the board holds %d policies, not %d" % [have, count])
		for view in SIZES:
			if shots != "":
				if view != SIZES[0]:
					continue
				root.size = Vector2i(view)
				await _frames(8)
			else:
				board.size = view - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
				board.layout()
			var tag := "%d policies at %dx%d" % [have, view.x, view.y]
			if count < 0:
				tag = "%d made-up entries more, %s" % [extra, tag]
			var wrong: String = await _one(board, tag)
			# Stage S55: a full board of the game's own size, and one with the extra entries, names
			# every policy at rest.
			if wrong == "" and count <= 0 and board._two_rows:
				var unnamed: Array = Array(board.keys_of("policy")).filter(func(k): return not board.nodes[k]["rest"])
				if not unnamed.is_empty():
					wrong = "no name at rest for %s" % [unnamed]
			if wrong != "":
				_faults.append("%s: %s" % [tag, wrong])
			if shots != "":
				await _photograph(board, _fullest(board), ("%d" if count >= 0 else "extra-%d") % have)
	if not _faults.is_empty():
		for line in _faults:
			push_error(line)
		quit(1)
		return
	print("board_many: %s" % "; ".join(_said))
	quit(0)


## One board at one size: what is wrong, or "" (and a line said of it).
func _one(board, tag: String) -> String:
	var wrong := _rest_wrong(board)
	if wrong != "":
		return "at rest: " + wrong
	var rest := _snapshot(board)
	var named := Array(board.keys_of("policy")).filter(func(k): return board.nodes[k]["rest"]).size()
	var covered := 0
	var lit := 0
	for a in board.areas:
		if (a["policies"] as Array).is_empty():
			continue
		board.open_the_area(str(a["name"]))
		wrong = _open_wrong(board, a)
		if wrong != "":
			board.close_area()
			return "%s open: %s" % [a["name"], wrong]
		# Stage S50 (second pass): the card stands on the board, clear of the approval medallion
		# and of every lit statistic, its disc and its name.
		var card: Rect2 = board.open_card()
		var under := []
		for key in board.open_lit():
			lit += 1
			var n: Dictionary = board.nodes[key]
			if board._rect_circle(card, n["pos"], float(n["r"])) or (n.get("rest", false) and card.intersects(n["label_rect"])):
				covered += 1
				under.append(key)
		var centre: Dictionary = board.nodes["centre"]
		var on_centre: bool = board._rect_circle(card, centre["pos"], float(centre["r"]))
		var off: bool = not Rect2(Vector2.ZERO, board.size).encloses(card)
		board.close_area()
		if not under.is_empty() or on_centre or off:
			return "%s open: its card %s%s%s" % [a["name"], "is over %s" % ", ".join(under) if not under.is_empty() else "",
				" over the approval medallion" if on_centre else "", " off the board" if off else ""]
		var moved := _moved(board, rest)
		if moved != "":
			return "%s closed: %s" % [a["name"], moved]
	var fullest := _fullest(board)
	var by_hand: String = await _by_hand(board, fullest)
	if by_hand != "":
		return by_hand
	if _moved(board, rest) != "":
		return "after the clicks and keys " + _moved(board, rest)
	var r_least := INF
	for key in board.keys_of("policy"):
		r_least = minf(r_least, float(board.nodes[key]["r"]))
	_said.append("%s: %s, discs %.1f px across at the least, %d named at rest, %d statistics' names gave way; %d areas opened (the fullest %s, %d), %d of %d statistics lit lay under the card" % [
		tag, "two rows" if board._two_rows else "one row", 2.0 * r_least, named, _gave_way, board.areas.size(), fullest,
		(board.area_named(fullest)["policies"] as Array).size(), covered, lit])
	return ""


## The area with the most policies.
func _fullest(board) -> String:
	var out := ""
	var most := 0
	for a in board.areas:
		if (a["policies"] as Array).size() > most:
			most = (a["policies"] as Array).size()
			out = str(a["name"])
	return out


## Copies of the board's policies added in memory until it holds `total` in force: each to the
## area with the fewest for its own size, none over OPEN_MOST; a copy is named after a policy of
## the scenario (in force or not) with a number, so names of every length are tried. `total` 0
## takes the copies off again.
func _fill(board, total: int) -> void:
	for key in _copies:
		board.nodes.erase(key)
		board._start_set.erase(key)
		for a in board.areas:
			(a["policies"] as Array).erase(key)
			if a.has("all"):
				(a["all"] as Array).erase(key)
	_copies.clear()
	board._order_nodes()
	var labels: Array = []
	for key in Array(board.keys_of("policy")) + board.available.keys():
		labels.append(str(board.policy_node(key)["label"]))
	var weight := {}
	for a in board.areas:
		weight[a["name"]] = (a["policies"] as Array).size() + 3.0
	var have: int = board.keys_of("policy").size()
	var n := 0
	while total > 0 and have < total:
		var pick: Dictionary = {}
		var least := INF
		for a in board.areas:
			var count := (a["policies"] as Array).size()
			if count >= board.OPEN_MOST or count == 0:
				continue
			if count / float(weight[a["name"]]) < least:
				least = count / float(weight[a["name"]])
				pick = a
		if pick.is_empty():
			break
		var source: String = pick["policies"][n % (pick["policies"] as Array).size()]
		var copy: Dictionary = board.nodes[source].duplicate(true)
		var key := "policy:copy_%d" % n
		copy["key"] = key
		copy["label"] = "%s %d" % [labels[n % labels.size()], n / labels.size() + 2]
		copy["long_label"] = copy["label"]
		copy["ghost"] = false
		copy["waiting"] = 0
		copy["away"] = {}
		copy["ahead"] = {}
		board.nodes[key] = copy
		(pick["policies"] as Array).append(key)
		if pick.has("all"):
			(pick["all"] as Array).append(key)
		board._start_set[key] = true
		_copies.append(key)
		have += 1
		n += 1
	board._order_nodes()
	board.layout()


## Stage S55: `total` made-up entries more on the scenario's own board: seven policies (_fill) to every
## three statistics, each statistic a copy of one of its area's under a name of its own.
func _extra(board, total: int) -> void:
	_fill(board, 0)
	var stats := total * 3 / 10
	var added := 0
	while added < stats:
		for a in board.areas:
			if added >= stats or (a["indicators"] as Array).is_empty():
				continue
			var copy: Dictionary = board.nodes[a["indicators"][-1]].duplicate(true)
			copy["key"] = "indicator:copy_%d" % added
			copy["label"] = ["Child care places", "Court waiting times", "Small firms started", "Household savings", "Teacher vacancies", "River quality"][added % 6]
			copy["tier"] = 1 + added % 2
			board.nodes[copy["key"]] = copy
			(a["indicators"] as Array).append(copy["key"])
			added += 1
	_fill(board, board.keys_of("policy").size() + total - stats)


## What is wrong with the board at rest, or "".
func _rest_wrong(board) -> String:
	if board.open_area != "":
		return "an area is open"
	var found: PackedStringArray = board.overlaps()
	if not found.is_empty():
		return "overlaps: %s" % ", ".join(found)
	var keys: Array = Array(board.order).filter(func(k): return board.nodes[k]["kind"] in ["policy", "indicator"])
	for i in keys.size():
		var a: Dictionary = board.nodes[keys[i]]
		if a["kind"] == "policy" and float(a["r"]) < board.DISC_LEAST - 0.01:
			return "%s's disc is %.1f px across" % [keys[i], 2.0 * float(a["r"])]
		for j in range(i + 1, keys.size()):
			var b: Dictionary = board.nodes[keys[j]]
			var d: float = (a["pos"] as Vector2).distance_to(b["pos"])
			if d < board.node_reach(a) + board.node_reach(b) + 1.0:
				return "the discs of %s and %s overlap (%.1f px apart; rows %d and %d, at %.4f and %.4f, r %.1f)" % [keys[i], keys[j], d, a.get("rim_row", -1), b.get("rim_row", -1), a.get("ring_f", -1.0), b.get("ring_f", -1.0), a["r"]]
			if d < float(a["r"]) + float(b["r"]) + 8.0:
				return "the places a click takes round %s and %s overlap" % [keys[i], keys[j]]
	var faults: Dictionary = BoardCheck.label_faults(board, true)
	if not faults.is_empty():
		return "names: %s" % "; ".join(BoardCheck.fault_lines(faults))
	var statistics := 0
	var gave := 0
	for key in keys:
		var n: Dictionary = board.nodes[key]
		if n["kind"] == "indicator":
			statistics += 1
		if n["kind"] == "indicator" and not n["rest"]:
			if not board.gave_way(key):
				return "%s has no name at rest" % key
			# Stage S50.1: a name that gave way shows when its disc is pointed at.
			gave += 1
			if board.name_rect(n).size == Vector2.ZERO:
				return "%s gave way at rest and has no name to show when pointed at" % key
			if board.node_at(n["pos"]) != key:
				return "%s gave way at rest, and the pointer on its disc finds %s" % [key, board.node_at(n["pos"])]
		if n["kind"] == "policy" and n["rest"] and not board.named_at_rest(key):
			return "%s is named at rest, and nothing about it matters now" % key
	if gave * 3 > statistics:
		return "%d of %d statistics' names gave way at rest" % [gave, statistics]
	_gave_way = gave
	board.set_hover("")
	for key in board.keys_of("policy"):
		if board.node_at(board.nodes[key]["pos"]) != key:
			return "the pointer on %s's disc finds %s" % [key, board.node_at(board.nodes[key]["pos"])]
	var stranded := _stranded(board, "centre", Array(board.order))
	if stranded != "":
		return stranded
	return ""


## The keys the arrows cannot reach from `start`, or from which they cannot come back to it.
func _stranded(board, start: String, want: Array) -> String:
	var ahead := {}
	var behind := {}
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var key: String = queue.pop_front()
		for arrow in ARROWS:
			var next: String = board.step_from(key, arrow)
			if next == "":
				continue
			ahead.get_or_add(key, []).append(next)
			behind.get_or_add(next, []).append(key)
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	var back := {start: true}
	queue = [start]
	while not queue.is_empty():
		var key: String = queue.pop_front()
		for prev in behind.get(key, []):
			if not back.has(prev):
				back[prev] = true
				queue.append(prev)
	for key in want:
		if not seen.has(key):
			return "the arrows do not reach %s from %s" % [key, start]
		if not back.has(key):
			return "the arrows do not come back to %s from %s" % [start, key]
	return ""


## What is wrong with the area `a` open, or "".
func _open_wrong(board, a: Dictionary) -> String:
	if board.open_area != str(a["name"]):
		return "it did not open"
	var card: Rect2 = board.open_card()
	if not Rect2(Vector2.ZERO, board.size).encloses(card):
		return "its card %s is off the board %s" % [card, board.size]
	var keys: Array = a["policies"]
	var rows: Array = []
	for key in keys:
		var n: Dictionary = board.nodes[key]
		var name: Rect2 = n["label_rect"]
		if not n.get("rest", false) or name.size == Vector2.ZERO:
			return "%s has no name on the card" % key
		if " ".join(n["lines"]) != str(n["label"]):
			return "%s is named %s on the card" % [key, " / ".join(n["lines"])]
		if not card.encloses(name) or not card.encloses(Rect2(n["pos"], Vector2.ZERO).grow(board.node_reach(n))):
			return "%s stands off the card" % key
		if board.node_at(n["pos"]) != key or board.node_at(name.get_center()) != key:
			return "the pointer on %s's disc or name finds %s / %s" % [key, board.node_at(n["pos"]), board.node_at(name.get_center())]
		for other in keys:
			if other == key:
				continue
			var m: Dictionary = board.nodes[other]
			if (n["pos"] as Vector2).distance_to(m["pos"]) < board.node_reach(n) + board.node_reach(m) + 2.0:
				return "the discs of %s and %s overlap on the card" % [key, other]
			if name.intersects(m["label_rect"]) or board._rect_circle(name, m["pos"], board.node_reach(m)):
				return "the name of %s lies on %s" % [key, other]
		if board._rect_circle(name, n["pos"], board.node_reach(n)):
			return "the name of %s lies on its own disc" % key
		rows.append(key)
	if board._open_keys.size() != keys.size():
		return "%d of its %d policies are on the card" % [board._open_keys.size(), keys.size()]
	return _stranded(board, board.area_key(str(a["name"])), rows)


## Each node's place, size and name, for telling that closing put everything back.
func _snapshot(board) -> Dictionary:
	var out := {}
	for key in board.order:
		var n: Dictionary = board.nodes[key]
		out[key] = [n["pos"], n["r"], n.get("label_rect", Rect2()), n.get("rest", false), n.get("lines", PackedStringArray()), n.get("leader", PackedVector2Array())]
	return out


func _moved(board, rest: Dictionary) -> String:
	var now := _snapshot(board)
	for key in rest:
		if now.get(key) != rest[key]:
			return "%s is not as it was at rest" % key
	return ""


## The pointer and the keys: a click on the fullest area's name opens it and a click on the empty
## ground shuts it; Enter on its name opens it with the keys on its first policy and Esc shuts it
## with the keys on its name again; a policy without a name at rest, found by search, opens its
## area; Esc shuts it.
func _by_hand(board, name: String) -> String:
	var a: Dictionary = board.area_named(name)
	var at: Vector2 = a.get("name_at", Vector2.INF)
	if at == Vector2.INF or board.area_at(at) != name:
		return "%s's name is not found by the pointer at its middle" % name
	board._gui_input(_click(at))
	if board.open_area != name:
		return "a click on %s's name did not open it" % name
	var empty := _empty_ground(board)
	board._gui_input(_click(empty))
	if board.open_area != "":
		return "a click on the ground at %s did not shut %s" % [empty, name]
	board.light_by_key(board.area_key(name))
	board._gui_input(_key(KEY_ENTER))
	if board.open_area != name or board.key_lit != board._open_keys[0]:
		return "Enter on %s's name: open '%s', the keys on '%s'" % [name, board.open_area, board.key_lit]
	board._gui_input(_key(KEY_ESCAPE))
	if board.open_area != "" or board.key_lit != board.area_key(name):
		return "Esc in %s: open '%s', the keys on '%s'" % [name, board.open_area, board.key_lit]
	board._gui_input(_key(KEY_ESCAPE))
	board.set_hover("")
	var quiet: Array = Array(board.keys_of("policy")).filter(func(k): return not board.nodes[k]["rest"])
	if not quiet.is_empty():
		var key: String = quiet[quiet.size() / 2]
		board.light(key)
		if board.open_area != board.area_of(key) or not board._open_set.has(key):
			return "%s lit by search: the area open is '%s'" % [key, board.open_area]
		board.light("")
		board.close_area()
	return ""


## A point of the board on no node, no name and no area's name.
func _empty_ground(board) -> Vector2:
	for y in range(20, int(board.size.y) - 20, 7):
		for x in range(20, int(board.size.x) - 20, 7):
			var p := Vector2(x, y)
			if board.node_at(p) == "" and board.area_at(p) == "" and not board.open_card().grow(4.0).has_point(p):
				return p
	return Vector2(4, 4)


func _click(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	return e


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


func _photograph(board, fullest: String, what: String) -> void:
	await _shot("%s-rest" % what)
	board.open_the_area(fullest)
	await create_timer(0.5).timeout
	await _shot("%s-open" % what)
	board.close_area()
	await create_timer(0.5).timeout


func _shot(name: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(shots.path_join("%s.png" % name))


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
