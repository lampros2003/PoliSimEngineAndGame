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
## Stage S32: plain is the default; `rings = "kind"` asks for the rings by kind of statistic.
## Stage S26: every mark as the board now draws it: the badge the top bar's arrow (solid, hollow,
## ink), a ring whole and broken, a link for the better (dashes) and the worse (dots, its head
## hollow), a gauge solid or hollow by its state, a situation's flag solid or hollow.
## Stage S27: in three columns that fit the sheet at 1366x768; the badge's three arrows as the
## board now draws them (solid, hollow, plain); the sign tag on the links that are neither good nor
## bad, the only ones that wear it now; the coin; the pennants of a question waiting and answered.
## Stage S28: the links as the board draws them now: an unbroken line with a solid head for the
## better, round dots with a hollow head for the worse, dashes for neither (web.gd `link_form`).

const Palette := preload("res://scripts/palette.gd")
const Web := preload("res://scripts/web.gd")
const Strip := preload("res://scripts/strip.gd")
const Bar := preload("res://scripts/bar.gd")
const Format := preload("res://scripts/format.gd")

## Stage S27: the page in three columns of sections, each entry a sample over its own row beside
## its few words, as a printed map's key: at 1366x768 a reader scrolled for half of it (the pennants,
## the links), and two of three readers did not look for them (S27.1, finding 17). The gap between
## two columns, and the page's width (the sheet's body).
const COLUMNS := 3
const GAP := 24.0
const PAGE := 984.0  # stage S27: was 816; three columns, the links long enough for their dashes
## The gap between a sample and its words.
const BESIDE := 12.0


var _web: Web  # the board the page was built for
var _built := []  # what the page was built from: [plain rings, approval good, approval bad]
var _columns: Array = []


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
	add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.name = "key_columns"
	row.add_theme_constant_override("separation", int(GAP))
	add_child(row)
	_columns.clear()
	for i in COLUMNS:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		column.custom_minimum_size.x = _column_width()
		row.add_child(column)
		_columns.append(column)
	_section(0, "Policies", 76.0, [
		[_policies([["income-tax", 12.0, {"fraction": 0.55}]]), "Ring: its setting"],
		[_policies([["vat", 12.0, {"fraction": 0.4, "pending": 0.7, "waiting": 1}]]), "A change waiting"],
		[_policies([["policy", 12.0, {"ghost": true}]]), "To be introduced"],
		[_policies([["income-tax", 13.0, {"fraction": 0.55}], ["vat", 8.0, {"fraction": 0.4}]]), "Size: importance"],
	])
	# Stage S26: a situation as the board flags it on its statistic (solid for a good one, hollow
	# for a bad one), and the strip's pennants of a question (Strip.Pennant, so the key follows it).
	_section(0, "Situations", 156.0, [
		[_situation("good", "Boom"), "Good"],
		[_situation("bad", "Recession"), "Bad"],
		[_flag("ask", "Decide"), "A question waiting"],
		[_flag("answer", "Your decision"), "A question answered"],
	])
	if board.rings_plain:
		_section(1, "Statistics", 48.0, [
			[_indicator("jobs", {"state": "better", "better": "high", "trend": 1}), "Rose: better"],
			[_indicator("prices", {"state": "worse", "better": "low", "trend": 1}), "Rose: worse"],
			[_indicator("gdp", {"state": "steady", "trend": 1}), "Rose: neither"],
			[_indicator("prices", {"state": "worse", "better": "low", "trend": -1}), "Fell: better"],
			[_indicator("jobs", {"state": "better", "better": "high", "trend": -1}), "Fell: worse"],
			[_indicator("gdp", {"state": "steady"}), "No change"],
		])
	else:
		_section(1, "Statistics", 48.0, [
			[_indicator("jobs", {"state": "better", "better": "high"}), "More is better"],
			[_indicator("prices", {"state": "worse", "better": "low"}), "Less is better"],
			[_indicator("gdp", {"state": "steady"}), "Neither"],
			[_indicator("jobs", {"state": "better", "better": "high", "trend": 1}), "Rose: better"],
			[_indicator("prices", {"state": "worse", "better": "low", "trend": 1}), "Rose: worse"],
			[_indicator("gdp", {"state": "steady", "trend": -1}), "Fell: neither"],
		])
	# Stage S25: a change's figure and its bar, as the popups, the report and the Budget show
	# them: a dot and a solid bar for the better, a ring and a hollow bar for the worse, ink and
	# nothing for neither, so that a reader who does not see red from green reads all three.
	_section(1, "Changes", 140.0, [
		[_change(0.8, "high", "+0.4 pts"), "Better"],
		[_change(-0.8, "high", Format.MINUS + "0.6 pts"), "Worse"],
		[_change(0.5, "", "+0.2 pts"), "Neither"],
	])
	# Stage S27: the coin, as the top bar and a policy's price show it.
	_section(1, "Political capital", 140.0, [
		[_coin(), "Spent on bills"],
	])
	var good := roundi(board.approval_good * 100.0)
	var bad := roundi(board.approval_bad * 100.0)
	# Stage S27: a group's length is its share of the electorate against the others of its family
	# (web.gd `_place_groups`: each family has room by how many groups it has, shared out within it
	# by share), so the plainest true words are of voters, within a family. "Longer: more of its
	# family" was understood by no reader.
	_section(2, "Groups of voters", 96.0, [
		[_groups([["group-young", "good", board.approval_good + 0.08, 44.0]]), "%s from %d%%" % [Web.group_word, good]],  # stage S26: the groups' word, "Coalition" in one
		[_groups([["group-parents", "mixed", (board.approval_good + board.approval_bad) / 2.0, 44.0]]), "%d%% to %d%%" % [bad, good]],
		[_groups([["pensioner", "bad", board.approval_bad - 0.06, 44.0]]), "Under %d%%" % bad],
		[_groups([["group-patriots", "none", -1.0, 44.0]]), "No figure"],
		[_groups([["group-young", "good", Web.APPROVAL_FULL, 44.0]]), "Full at %d%%" % roundi(Web.APPROVAL_FULL * 100.0)],
		[_groups([["group-parents", "mixed", (board.approval_good + board.approval_bad) / 2.0, 52.0],
			["pensioner", "mixed", (board.approval_good + board.approval_bad) / 2.0, 30.0]]), "Length: share of voters"],
	])
	# Stage S26: each link long enough to show its dashes (for the better) or its dots (for the
	# worse); stage S28: its line, its dots or its dashes (web.gd `link_form`). Stage S27: the sign tag only where the link is neither good nor bad (web.gd
	# `sign_tagged`), so it is shown on those links, as the board draws it, in the card's words.
	_section(2, "Links", LINK_LONG + 14.0, [
		[_links([[1.0, "high", 0.5]]), "Good for what it reaches"],
		[_links([[1.0, "low", 0.5]]), "Bad for it"],
		[_links([[1.0, "", 0.5]]), "Raises it"],
		[_links([[-1.0, "", 0.5]]), "Lowers it"],
		[_links([[1.0, "high", 0.15], [1.0, "high", 0.9]]), "Thickness: strength"],
	])


static func _column_width() -> float:
	return floorf((PAGE - GAP * (COLUMNS - 1)) / COLUMNS)


## A section in column `at`: its name over its entries, one to a row, each a sample (in a box
## `wide` across, so the words of a section start in line) beside its own words; a rule over
## every section but a column's first.
func _section(at: int, heading: String, wide: float, entries: Array) -> void:
	var column: VBoxContainer = _columns[at]
	if column.get_child_count() > 0:
		var rule := Control.new()
		rule.custom_minimum_size = Vector2(0, 16)
		rule.draw.connect(func() -> void: rule.draw_line(Vector2(0, 7.5), Vector2(rule.size.x, 7.5), Palette.RULE, 1.0))
		column.add_child(rule)
	column.add_child(Palette.caps(heading))
	var grid := GridContainer.new()
	grid.name = "key_" + heading.to_lower().replace(" ", "_")
	grid.columns = 1
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	for entry in entries:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", int(BESIDE))
		line.custom_minimum_size.x = _column_width()
		var box := CenterContainer.new()
		box.custom_minimum_size.x = wide
		box.add_child(entry[0])
		line.add_child(box)
		var words := Label.new()
		words.text = str(entry[1])
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = _column_width() - wide - BESIDE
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
	web.rings_plain = _web.rings_plain if _web != null else true  # stage S32: plain by default, as the board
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
		items.append(_node(str(i), "policy", str(specs[i][0]), Vector2(x + reach, 22.0 + float(specs[0][1]) - r), r, specs[i][2]))
		x += reach * 2.0
	return _board(items, Vector2(x, 44.0))


## A statistic: its ring, and the badge of last month's move where it has one.
func _indicator(icon: String, fields: Dictionary) -> Control:
	return _board([_node("a", "indicator", icon, Vector2(18, 26), 14.0, fields)], Vector2(48, 44))


## Arcs of the groups' ring, each [pictogram, state, approval, length]: a group's piece of
## the band with its gauge outside it.
func _groups(specs: Array) -> Control:
	var unit := GROUP_UNIT
	var gap := 3.0
	var total := gap * (specs.size() - 1)
	for spec in specs:
		total += float(spec[3])
	var web := _board([], Vector2(total + 8.0, 36.0))
	web._unit = unit
	web._group_band = Web.RING_BAND * unit
	web._group_ring = Web.Ring.new(Vector2((total + 8.0) / 2.0, 230.0 * unit + 20.0), 230.0 * unit, 230.0 * unit)
	var ring: Web.Ring = web._group_ring
	var length := ring.length()
	var f := -total / 2.0 / length
	for i in specs.size():
		var f1 := f + float(specs[i][3]) / length
		var n := _node(str(i), "group", specs[i][0], ring.at((f + f1) / 2.0), web._group_band * 0.45,
			{"f0": f, "f1": f1, "seg_len": float(specs[i][3]), "state": specs[i][1], "fraction": specs[i][2]})
		web.nodes[n["key"]] = n
		web.order.append(n["key"])
		n["band_poly"] = web._band_polygon(f, f1, web._group_band / 2.0)
		n["track"] = ring.path(f, f1, web._group_band / 2.0 + (Web.ARC_OFFSET + Web.ARC_WIDTH / 2.0) * unit, 3.0)
		f = f1 + gap / length
	return web


## Stage S27: the groups' samples a little smaller than the board's, so a row of the key holds one.
const GROUP_UNIT := 0.7


## Stage S26: where a sample link's statistic stands: far enough for six periods of its dashes.
## Stage S27: for three and more, so a link stands in a column with its words.
const LINK_LONG := 120.0
## Stage S27: the step from one sample link to the next under it.
const LINK_ROW := 24.0


## Links from a policy to a statistic, one under another, each [sign, the statistic's better
## way ("high", "low" or ""), strength].
func _links(specs: Array) -> Control:
	var items := []
	var links := []
	for i in specs.size():
		var y := 16.0 + i * LINK_ROW
		items.append(_node("p%d" % i, "policy", "policy", Vector2(16, y), 10.0, {"fraction": 0.5}))
		items.append(_node("i%d" % i, "indicator", "gdp", Vector2(LINK_LONG, y), 10.0, {"better": specs[i][1]}))
		links.append({"from": "p%d" % i, "to": "i%d" % i, "sign": specs[i][0], "strength": specs[i][2], "measured": true})
	var web := _board(items, Vector2(LINK_LONG + 14.0, 32.0 + (specs.size() - 1) * LINK_ROW))
	web.ready.connect(func() -> void:
		web._set_links(links)
		for link in web._links:  # a gentle bow, so each stays in its own row
			var a: Dictionary = web.nodes[link["from"]]
			var b: Dictionary = web.nodes[link["to"]]
			link["points"] = web._curve(a, b, (a["pos"] + b["pos"]) / 2.0 + Vector2(0, -7))
		web.place_link_tags())  # stage S27: on the bowed link, as the board places them
	return web


## Stage S27: political capital's coin, as the top bar and a policy's price show it.
func _coin() -> Control:
	var coin := TextureRect.new()
	coin.texture = Palette.icon("capital", 22)
	coin.custom_minimum_size = Vector2(22, 22)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.self_modulate = Palette.INK
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return coin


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
	var web := _board([_node("a", "indicator", "gdp", Vector2(26, 26), 14.0, {"state": "steady"})], Vector2(44, 44))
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
