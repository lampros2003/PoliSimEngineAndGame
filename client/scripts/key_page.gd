extends VBoxContainer
## Stage S14.1: the key, one page: what each shape, colour and arc on the board means. Every
## sample is drawn by the board's own code (a small board in demo mode, web.gd, and the
## strip's pennants, strip.gd), so the key cannot drift from the board.
## Stage S19: each sample stands beside its own two or three words (three samples stood in a
## row beside three or four lines, to be paired by their order); and the two things it left
## out: what a disc's size says, and what the colour of the badge on a statistic says.
## Stage S20: it follows the board's rings: by kind of statistic (the default), or, with
## [play.web] `rings = "plain"`, one ink for every ring and the badge's colour alone saying
## better or worse; built again when shown if the board has changed since.
## Stage S26: every mark as the board now draws it: the badge the top bar's arrow (solid, hollow,
## ink), a ring whole and broken, a link for the better (dashes) and the worse (dots, its head
## hollow), a gauge solid or hollow by its state, a situation's flag solid or hollow.

const Palette := preload("res://scripts/palette.gd")
const Web := preload("res://scripts/web.gd")
const Strip := preload("res://scripts/strip.gd")
const Bar := preload("res://scripts/bar.gd")
const Format := preload("res://scripts/format.gd")

## Entries across the page, the gap between two, and the page's width (the sheet's body).
const ACROSS := 3
const GAP := 24.0
const PAGE := 816.0
## The gap between a sample and its words.
const BESIDE := 12.0


var _web: Web  # the board the page was built for
var _built := []  # what the page was built from: [plain rings, approval good, approval bad]


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree() and _web != null and is_instance_valid(_web) \
			and _built != _state(_web):
		for child in get_children():
			remove_child(child)
			child.queue_free()
		build(_web)


static func _state(board: Web) -> Array:
	return [board.rings_plain, board.approval_good, board.approval_bad, Web.group_word]


## `board` gives the scenario's thresholds for approval and its rings.
func build(board: Web) -> void:
	_web = board
	_built = _state(board)
	add_theme_constant_override("separation", 8)
	_section("Policies", 92.0, [
		[_policies([["income-tax", 18.0, {"fraction": 0.55}]]), "Arc: its setting"],
		[_policies([["vat", 18.0, {"fraction": 0.4, "pending": 0.7, "waiting": 1}]]), "A change waiting"],
		[_policies([["policy", 18.0, {"ghost": true}]]), "To be introduced"],
		[_policies([["income-tax", 19.0, {"fraction": 0.55}], ["vat", 11.0, {"fraction": 0.4}]]), "Larger: matters more"],
	])
	if board.rings_plain:
		_section("Statistics", 56.0, [
			[_indicator("jobs", {"state": "better", "better": "high", "trend": 1}), "Rose last month: better"],
			[_indicator("prices", {"state": "worse", "better": "low", "trend": 1}), "Rose: worse"],
			[_indicator("gdp", {"state": "steady", "trend": 1}), "Rose: neither"],
			[_indicator("prices", {"state": "worse", "better": "low", "trend": -1}), "Fell: better"],
			[_indicator("jobs", {"state": "better", "better": "high", "trend": -1}), "Fell: worse"],
			[_indicator("gdp", {"state": "steady"}), "No change"],
		])
	else:
		_section("Statistics", 56.0, [
			[_indicator("jobs", {"state": "better", "better": "high"}), "More is better"],
			[_indicator("prices", {"state": "worse", "better": "low"}), "Less is better"],
			[_indicator("gdp", {"state": "steady"}), "Neither"],
			[_indicator("jobs", {"state": "better", "better": "high", "trend": 1}), "Rose last month: better"],
			[_indicator("prices", {"state": "worse", "better": "low", "trend": 1}), "Rose: worse"],
			[_indicator("gdp", {"state": "steady", "trend": -1}), "Fell: neither"],
		])
	# Stage S25: a change's figure and its bar, as the popups, the report and the Budget show
	# them: a dot and a solid bar for the better, a ring and a hollow bar for the worse, ink and
	# nothing for neither, so that a reader who does not see red from green reads all three.
	_section("Changes", 150.0, [
		[_change(0.8, "high", "+0.4 pts"), "Better"],
		[_change(-0.8, "high", Format.MINUS + "0.6 pts"), "Worse"],
		[_change(0.5, "", "+0.2 pts"), "Neither"],
	])
	var good := roundi(board.approval_good * 100.0)
	var bad := roundi(board.approval_bad * 100.0)
	_section("Groups of voters", 100.0, [
		[_groups([["group-young", "good", board.approval_good + 0.08, 52.0]]), "%s from %d%%" % [Web.group_word, good]],  # stage S26: the groups' word, "Coalition" in one
		[_groups([["group-parents", "mixed", (board.approval_good + board.approval_bad) / 2.0, 52.0]]), "%d%% to %d%%" % [bad, good]],
		[_groups([["pensioner", "bad", board.approval_bad - 0.06, 52.0]]), "Under %d%%" % bad],
		[_groups([["group-patriots", "none", -1.0, 52.0]]), "No figure"],
		[_groups([["group-young", "good", Web.APPROVAL_FULL, 52.0]]), "Gauge full at %d%%" % roundi(Web.APPROVAL_FULL * 100.0)],
		[_groups([["group-parents", "mixed", (board.approval_good + board.approval_bad) / 2.0, 52.0],
			["pensioner", "mixed", (board.approval_good + board.approval_bad) / 2.0, 36.0]]), "Longer: more of its family"],
	])
	# Stage S26: two to a row, so each link is long enough to show its dashes (for the better) or
	# its dots (for the worse).
	_section("Links", 200.0, [
		[_links([[1.0, "high", 0.5]]), "Good for what it reaches"],
		[_links([[1.0, "low", 0.5]]), "Bad for it"],
		[_links([[-1.0, "", 0.5]]), "Neither"],
		[_links([[1.0, "", 0.15], [1.0, "", 0.9]]), "Thicker: stronger"],
		[_sign(true), "It rises"],
		[_sign(false), "It falls"],
	], 2)
	# Stage S26: a situation as the board flags it on its statistic (solid for a good one, hollow
	# for a bad one) beside its pennant on the strip, which says it in words.
	_section("Situations", 160.0, [
		[_situation("good", "Boom"), "Good"],
		[_situation("bad", "Recession"), "Bad"],
		[_flag("plain", "An answer"), "An answer of yours"],
		[_flag("ask", "Decide"), "A question waiting"],
	])


## A section: its name over its entries, each a sample (in a box `wide` across, so the words
## of a section start in line) beside its own words; a rule over every section but the first.
## Stage S26: `across` entries to a row (ACROSS unless a section's samples need the room).
func _section(heading: String, wide: float, entries: Array, across := ACROSS) -> void:
	if get_child_count() > 0:
		var rule := Control.new()
		rule.custom_minimum_size = Vector2(0, 8)
		rule.draw.connect(func() -> void: rule.draw_line(Vector2(0, 3.5), Vector2(rule.size.x, 3.5), Palette.RULE, 1.0))
		add_child(rule)
	add_child(Palette.caps(heading))
	var grid := GridContainer.new()
	grid.name = "key_" + heading.to_lower().replace(" ", "_")
	grid.columns = across
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	var column := floorf((PAGE - GAP * (across - 1)) / across)
	for entry in entries:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", int(BESIDE))
		line.custom_minimum_size.x = column
		var box := CenterContainer.new()
		box.custom_minimum_size.x = wide
		box.add_child(entry[0])
		line.add_child(box)
		var words := Label.new()
		words.text = str(entry[1])
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = column - wide - BESIDE
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(words)
		grid.add_child(line)


## A node as the board holds one, at `pos` with radius `r`, with `extra` fields.
static func _node(key: String, kind: String, icon: String, pos: Vector2, r: float, extra := {}) -> Dictionary:
	var n := {"key": key, "kind": kind, "label": "", "tier": 2, "area": "", "levers": PackedStringArray(), "row": "", "name": "",
		"better": "", "doc": "", "icon": Palette.icon(icon), "pos": pos, "r": r, "label_rect": Rect2(), "fraction": -1.0,
		"pending": -1.0, "trend": 0, "value": "", "change": "", "state": "steady"}
	n.merge(extra, true)
	return n


func _board(items: Array, size: Vector2) -> Web:
	var web := Web.new()
	web.demo = true
	web.rings_plain = _web.rings_plain if _web != null else false
	web.custom_minimum_size = size
	web.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Stage S17.1: a picture, not a board: the keyboard passes it by (the board takes the
	# keyboard as it enters the tree, so this is said after that).
	web.ready.connect(func() -> void: web.focus_mode = Control.FOCUS_NONE)
	for n in items:
		web.nodes[n["key"]] = n
		web.order.append(n["key"])
	return web


## Policies side by side, each [pictogram, radius, fields]: a disc with its gauge round it,
## standing on one line with the first.
func _policies(specs: Array) -> Control:
	var items := []
	var x := 0.0
	for i in specs.size():
		var r := float(specs[i][1])
		var reach := r + 8.0  # the gauge, and the mark of a change on it
		items.append(_node(str(i), "policy", str(specs[i][0]), Vector2(x + reach, 30.0 + float(specs[0][1]) - r), r, specs[i][2]))
		x += reach * 2.0
	return _board(items, Vector2(x, 60.0))


## A statistic: its ring, and the badge of last month's move where it has one.
func _indicator(icon: String, fields: Dictionary) -> Control:
	return _board([_node("a", "indicator", icon, Vector2(24, 30), 18.0, fields)], Vector2(52, 56))


## Arcs of the groups' ring, each [pictogram, state, approval, length]: a group's piece of
## the band with its gauge outside it.
func _groups(specs: Array) -> Control:
	var gap := 3.0
	var total := gap * (specs.size() - 1)
	for spec in specs:
		total += float(spec[3])
	var web := _board([], Vector2(total + 8.0, 60.0))
	web._unit = 1.0
	web._group_band = Web.RING_BAND
	web._group_ring = Web.Ring.new(Vector2((total + 8.0) / 2.0, 264.0), 230.0, 230.0)
	var ring: Web.Ring = web._group_ring
	var length := ring.length()
	var f := -total / 2.0 / length
	for i in specs.size():
		var f1 := f + float(specs[i][3]) / length
		var n := _node(str(i), "group", specs[i][0], ring.at((f + f1) / 2.0), Web.RING_BAND * 0.45,
			{"f0": f, "f1": f1, "seg_len": float(specs[i][3]), "state": specs[i][1], "fraction": specs[i][2]})
		web.nodes[n["key"]] = n
		web.order.append(n["key"])
		n["band_poly"] = web._band_polygon(f, f1, Web.RING_BAND / 2.0)
		n["track"] = ring.path(f, f1, Web.RING_BAND / 2.0 + Web.ARC_OFFSET + Web.ARC_WIDTH / 2.0, 3.0)
		f = f1 + gap / length
	return web


## Stage S26: where a sample link's statistic stands: far enough for six periods of its dashes.
const LINK_LONG := 184.0


## Links from a policy to a statistic, one under another, each [sign, the statistic's better
## way ("high", "low" or ""), strength].
func _links(specs: Array) -> Control:
	var items := []
	var links := []
	for i in specs.size():
		var y := 18.0 + i * 28.0
		items.append(_node("p%d" % i, "policy", "policy", Vector2(16, y), 10.0, {"fraction": 0.5}))
		items.append(_node("i%d" % i, "indicator", "gdp", Vector2(LINK_LONG, y), 10.0, {"better": specs[i][1]}))
		links.append({"from": "p%d" % i, "to": "i%d" % i, "sign": specs[i][0], "strength": specs[i][2], "measured": true})
	var web := _board(items, Vector2(LINK_LONG + 14.0, 36.0 + (specs.size() - 1) * 28.0))
	web.ready.connect(func() -> void:
		web._set_links(links)
		for link in web._links:  # a gentle bow, so each stays in its own row
			var a: Dictionary = web.nodes[link["from"]]
			var b: Dictionary = web.nodes[link["to"]]
			link["points"] = web._curve(a, b, (a["pos"] + b["pos"]) / 2.0 + Vector2(0, -7)))
	return web


## The tag a link wears by its arrowhead: a plus where what it reaches rises, a minus where
## it falls; drawn by the board's own code, in the ink of a link that is neither good nor bad.
func _sign(rise: bool) -> Control:
	var web := _board([], Vector2(24, 28))
	web.draw.connect(func() -> void: web._sign_tag(web, web.size / 2.0, rise, Web.state_colour("steady")))
	return web


## Stage S25: a change as a table shows it: its bar (bar.gd, by `better`) and its figure, which
## the bar sets in its verdict's colour with its mark (Palette.verdict).
func _change(fraction: float, better: String, figure: String) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := Bar.new()
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.ready.connect(func() -> void: bar.custom_minimum_size = Vector2(64, 18))
	bar.set_better(better)
	bar.fraction = fraction
	line.add_child(bar)
	var words := Label.new()
	words.text = figure
	words.add_theme_font_override("font", Palette.text(600))
	bar.figure = words
	line.add_child(words)
	return line


## Stage S26: a situation in a tone, as the board flags it on a statistic (drawn by the board's
## own code) and as the strip's pennant names it.
func _situation(tone: String, word: String) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var web := _board([_node("a", "indicator", "gdp", Vector2(30, 30), 18.0, {"state": "steady"})], Vector2(52, 56))
	web.node_flags = {"a": [tone]}
	line.add_child(web)
	var pennant := _flag(tone, word)
	pennant.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(pennant)
	return line


## A pennant of the strip, in a tone, with a word on it.
func _flag(tone: String, word: String) -> Control:
	var pennant := Strip.Pennant.new()
	pennant.flag = {"key": word, "text": word, "tone": tone}
	# A picture of one: it takes no press (a pennant sets itself to take them as it enters the tree).
	pennant.ready.connect(func() -> void:
		pennant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pennant.mouse_default_cursor_shape = Control.CURSOR_ARROW
		# Stage S24: nor the keyboard (a pennant on the strip takes it; this picture of one took
		# a Tab stop that did nothing), and a screen reader is told its word.
		pennant.focus_mode = Control.FOCUS_NONE)
	pennant.accessibility_name = word
	return pennant
