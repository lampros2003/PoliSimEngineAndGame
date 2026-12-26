extends Control
## The board, the game's one screen. A cause-and-effect graph laid out as an
## ellipse that reads inward from cause to people: the player's policies on the outer ring
## in arcs by area (the area names set along the rim), the indicators on the middle ring in
## their area's sector, interest groups round the centre, and at the centre the government's
## approval, the months to the election and its political capital. The centre has
## approval and the election only, its rim filling as the term passes; every statistic's ring is
## in one ink; what a month changes moves into place.
##
## The layout is authored, from the scenario's `[play.web]` (or, for a scenario without
## one, made from the levers' groups and the headline and watch rows), and placed by rule,
## so it never shifts between visits. Shape says the kind of node, size its importance
## (three tiers). Links appear only for the node under the pointer or the one selected.
## Nodes, links and effects are separate canvas items, so a hover redraws only what moved.
##
## The interest groups take a band of their own round a smaller centre, in
## families, sized by their share of the electorate, with approval as a gauge and a figure;
## every node is labelled at rest where its label has room; a policy's links are its
## strongest effects on indicators and on groups, each weighed against the target's own
## scale (what a typical policy does to it), and always the budget balance when it moves it.
##
## The board is the screen. It cannot be dragged or zoomed; it fills the room it
## is given and only a change of window changes it. The groups are one ring round the centre:
## each group an arc of it, the families apart and named once inside it, each arc as long as
## the group's share of its family (never too short for its pictogram), and outside each its
## approval arc, coloured against the scenario's thresholds. An indicator's ring says what
## kind of thing it measures: green a good thing (`better = "high"`), red a bad thing
## (`better = "low"`), blue the rest; links green when good
## for what they reach, red when bad, blue when neither, with + or - at the arrowhead. The
## situations live on a strip of their own above the board (main.gd).
##
## Every policy's and statistic's name belongs visibly to its own node: set beside
## it where no other node is as near, else moved out and joined to it by a leader line
## (_place_labels and class Names; tests/board_check.gd holds what "belongs" means).

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")  # a figure counted as it moves
const Bar := preload("res://scripts/bar.gd")  # the verdict on a move
const Focus := preload("res://scripts/focus.gd")  # whether a key brought the keyboard
const Pledges := preload("res://scripts/pledges.gd")  # the mark a pledged statistic wears
const Taboo := preload("res://scripts/taboo.gd")  # the National Taboo's mark

signal node_pressed(key: String)
signal hover_changed(key: String)

## Node radius by tier, in pixels at a unit scale of 1.
const RADIUS := [0.0, 17.0, 22.0, 29.0]
## Links shown for a policy: the strongest few, above a small threshold.
const MAX_LINKS := 7
const LINK_FLOOR := 0.0005
## A policy's links to groups, besides its links to indicators.
const MAX_GROUP_LINKS := 3
## A law standing away from where the game began draws lines to the five groups it moves
## most by the standing table, the five its card lists.
const MAX_TABLE_GROUP_LINKS := 5
## Where the first area may begin, in half turns before the top, in order of trial.
## Five more, between and beyond (a board grown to 140 policies found none clear).
const START_TURNS := [0.22, 0.16, 0.28, 0.10, 0.34, 0.19, 0.25, 0.13, 0.31, 0.04, 0.40, 0.07, 0.37, 0.01, 0.43, 0.46]
## The group ring, in pixels at a unit scale of 1: the band's thickness, the gap
## between two families and between two groups of a family, and the approval arc's offset
## from the band and thickness.
const RING_BAND := 34.0
## A group's arc is never shorter than this many times the band's thickness (room
## for its pictogram, set square).
const ARC_LEAST := 1.02
const FAMILY_GAP := 16.0
const SEGMENT_GAP := 3.0
const ARC_OFFSET := 3.0
const ARC_WIDTH := 5.0  # thinner
## Approval that fills a group's arc: the arc is a gauge from nought to this.
const APPROVAL_FULL := 0.6
## A policy's gauge, in pixels at a unit scale of 1: how far outside its disc the
## gauge's middle line runs, and its thickness.
const GAUGE_OFFSET := 6.0
const GAUGE_WIDTH := 3.0
## An automatic board has a policy per lever up to this many levers, else a policy
## per lever group.
const AUTO_EACH_MOST := 30
## A rim with less of its length than this for each policy, in pixels at a unit scale
## of 1, takes them in two rows (_lay_full). The 2025 game's 55 have some 57 to 63, the
## 2017 game's 84 some 37 to 40.
const TWO_ROWS_BELOW := 48.0
## The least radius of a policy's disc, in px: with the 4 px round it that a click takes
## (node_at), a target of 24 px (WCAG 2.5.8).
const DISC_LEAST := 8.0
## The most policies an open area lays out in its card.
const OPEN_MOST := 20
## How long an area takes to open or close, in seconds (the board's own moves take 0.3).
const OPEN_TIME := 0.3

var fmt: RefCounted
## key -> node: {key, kind ("policy", "indicator", "group", "flag", "centre"), label, icon,
## tier, area, levers, row, name (catalogue entry), better, doc, pos, r, label_rect, ...}
## its name at rest is `lines` set in `label_rect`; `leader` is the line that joins
## a name set away from its node to it (two points, from the node's edge to the name), or empty.
var nodes := {}
var order: PackedStringArray = []  # node keys in drawing order
var areas: Array = []  # {name, icon, policies: [key], indicators: [key], from, to (polar angles)}
var hidden_levers: PackedStringArray = []  # levers the board leaves out
var groups: Array = []  # [play.web] groups
## Policies not in force (their lever at its `off` setting, no bill waiting to
## bring them in): key -> node, kept off the board and offered by the Add policy sheet. A policy
## whose bill to introduce waits is on the board as a ghost.
var available := {}
## The statistics off the board because their figure is over: key -> [node, area].
var _over := {}
var _appear := {}  # key -> 0..1, a policy just come into force growing onto the board
## Measured effects a year on, from the bridge: lever -> {row: signed strength}.
var effects := {}
## The row a policy always links to when it moves it ([play.web] `balance`).
var budget_row := "budget_balance"
var _scales := {}  # row -> the most any lever moves it in the effects table
## True when the board came from [play.web]; false for an automatic one.
var authored := false
## The centre shows approval and the election only. A "capital" the screen still sets
## is neither drawn nor spoken: the top bar keeps political capital.
var centre := {}:  # approval, its change and the election's texts for the centre medallion
	set(value):
		# A new figure counts up or down from the one shown.
		var was := str(centre.get("figure", ""))
		var seats_was := str(centre.get("seats", ""))
		if _moving() and was != "" and (str(value.get("figure", "")) != was or (seats_was != "" and str(value.get("seats", "")) != seats_was)):
			_freeze_moves()
			var m: Dictionary = _moves.get("centre", {})
			if not m.has("figure"):
				m["figure"] = was
			if not m.has("rim"):
				m["rim"] = term_gone()
			if not m.has("seats") and seats_was != "":
				m["seats"] = seats_was
			_moves["centre"] = m
			centre = value
			_start_motion()
		else:
			centre = value
		_speak()  # what a screen reader is told of the centre, when the arrows are on it
var hover := ""
var selected := ""
## While a popup or sheet is open the board takes no input.
var input_enabled := true
## Approval from which a group's arc is green, and below which it is red
## ([play.web] approval_good, approval_bad).
var approval_good := 0.38
## The word for a group's figure (its backing of the government), set by the screen
## from PoliticsPanel.approval_word(): "Approval", or "Coalition" where more than one party
## governs. For a group's tag and its spoken name, and the key's rows.
static var group_word := "Approval"
var approval_bad := 0.28
## [play.web] `rings = "plain"`: every statistic's ring in one neutral ink, green and
## red left to the badge of how it moved last month.
## Plain is the default (the owner's decision 1). A scenario that says `rings = "kind"`
## keeps the ring's colour by what kind of thing a statistic measures.
var rings_plain := true
## Whether a scenario's [play.web] has plain rings: yes unless it says `rings = "kind"`.
static func plain_rings(web: Dictionary) -> bool:
	return str(web.get("rings", "plain")) != "kind"


## A board drawn for the key (main.gd): its nodes are set by hand, never laid out.
var demo := false
## The term in months ([play] term), for the rim of the centre that fills as it passes.
var term := 60
## Motion when a month turns. While it runs, what a node showed before the month:
## key -> {"value": the figure under its name, "fraction": its group's gauge, "trend": its badge};
## "centre" -> {"figure": approval, "rim": the part of the term gone}. The node's own state is
## always the new one; the drawing goes from these to it as `_move_k` runs from 0 to 1. Empty at
## rest, so nothing is redrawn once it ends.
var _moves := {}
var _move_k := 1.0
var _move_tween: Tween
const MOVE_TIME := 0.35
var _number := RegEx.create_from_string("[\u2212-]?\u2060?[0-9][0-9,]*(?:\\.[0-9]+)?")
var _months_said := RegEx.create_from_string("([0-9]+) month")
## True while the effects table comes in (main.gd sets it). The board
## shows no words for it.
var measuring := false
## Search: while `searching`, nodes not in `matches` (key -> true) are dimmed.
var searching := false
var matches := {}
## A node lit by search or a situation: a ring round it, easy to find anywhere.
var lit := ""
## The statistics the player has pledged on (key -> true): each wears a ring of the main colour.
var pledged := {}:
	set(value):
		if not _set_later("pledged", value) and value != pledged:
			pledged = value
			_redraw_nodes()
			_renamed()  # a pledge's policy is named at rest
## The National Taboos on the board: node key -> {broken (its line crossed, or its
## blow still fading), line (where the line falls on the policy's gauge, 0 to 1, or -1)}. Each
## wears the taboo's mark at its top left, and a policy's gauge a short red tick at its line.
var taboo := {}:
	set(value):
		if not _set_later("taboo", value) and value != taboo:
			var others: bool = value.keys() != taboo.keys()
			taboo = value
			_redraw_nodes()
			if others and not _gone.is_empty():
				_laid_sig = ""  # its policies come first in the order of names (keeps_before)
				if not _unplaceable():
					_lay()
			_renamed()  # a National Taboo's policy is named at rest
## Situations on nodes: key -> [tone ("good", "bad", "plain")], a small flag each.
## The names stand clear of the flags (a flag over Debt to GDP's figure overprinted
## it), so a change in which nodes are flagged, a few times a term, places the names again round
## those that need not move; never by the frame.
var node_flags := {}:
	set(value):
		if _set_later("node_flags", value):
			return
		var was := _flag_counts(node_flags)
		node_flags = value
		if _flag_counts(node_flags) != was and not _unplaceable():
			_relabel()
			queue_layers()
		else:
			_renamed()  # a flagged policy is named at rest

## Boxes over the board (in its own coordinates) that the names keep clear of: the
## pledge tracker in the corner. Changed a few times a game; the names are placed again then.
var keep_clear: Array = []:
	set(value):
		if _set_later("keep_clear", value) or value == keep_clear:
			return
		keep_clear = value
		if not _unplaceable():
			_clear_boxes()

var _built: Array = []  # every node of the board, on it or not, in the order it was built in
var _entries := {}
var _consumers := {}
var _unit := 1.0
## Smaller nodes on a crowded board: the rim's own factor.
var _node_scale := 1.0
var _c := Vector2.ZERO
var _rim: Array = []  # [glyph, position, angle, rect] for the area names along the rim
var _rim_boxes := PackedFloat64Array()  # and the room each takes from the names (_place_labels_once)
var _arcs: Array = []  # per area, the rim arc's points (in two pieces, either side of its name)
var _arc_ends: Array = []  # for each piece, the end of the area's arc it holds: 0 the start, 1 the end
var _group_ring: Ring  # the groups' ring (the band's middle line), or null
var _rim_ring: Ring  # the ring the areas' names and arcs are set along
var _group_band := 0.0  # its thickness in pixels
var _families: Array = []  # glyphs of the families' names, as _rim's
var _links: Array = []  # {from, to, sign, strength, measured, points, tone, tag_at}
var _link_tags: Array = []  # the sign tags' boxes on the links shown
var _linked := {}  # the keys the links shown touch
var _link_key := ""
var _stale_levers := {}  # levers changed since the table was whole
var _draw_in := 1.0
var _flow := 0.0
var _dim := false  # the board faded round the node pointed at
var _lift := {}  # the node pointed at -> 1: it stands a little larger
var _pulses := {}  # key -> seconds since the pulse began
var _animating := false  # a layer moved last frame and wants one still frame after
var _widths := {}  # measured strings, font -> size -> text -> width
var _label_faults := 0  # the names the last layout left without a clear place
var _outer_ring: Ring  # the policies' ring, and the gap between two areas on it
var _area_gap := 0.0
var _inner_ring: Ring  # the back row's ring, where the spokes between areas end
var _ring_start := 0.0  # how far round the outer ring the first area begins
var _start_set := {}  # the policies in force when the game began (key -> true)
var _laid := {}  # the nodes on the board when it was last laid out
## The most policies a rim keeps slots for, those on the board and those that can be
## brought in (layout): beyond it the discs would be too small or too close.
const RESERVE_MOST := 101
var _laid_sig := ""  # what the rim was last laid out for (_layout_sig) ...
var _laid_places := {}  # ... the places it found (_places_now) ...
var _laid_quiet := {}  # ... the areas whose names fell quiet ...
var _laid_faults := 0  # ... and its faults (layout)
var _laid_hidden := {}  # ... and the statistics whose names gave way
## The last board laid out, kept when the board is built again: a game opened again with its
## pledges made and a game loaded have the same board, which takes a second or two to find.
## `_kept_for` is all it was laid out for (_kept_sig) and `_kept` what it gave each node.
var _kept_for := ""
var _kept := {}
var layouts := 0  # how many times a board has been laid out afresh (for the checks)
var _web_hash := 0
## While true the board is neither laid out nor shown: its figures are still to come, and it is
## laid out once, with them.
var held := false:
	set(value):
		held = value
		_show_layers()
## True while the board is being laid out a step a frame (lay_in_steps): it is not shown, takes no
## clicks, and is not laid out again until it stands. `finish_laying` ends it at once.
var laying := false:
	set(value):
		laying = value
		_show_layers()
## The most work, in milliseconds, before the next frame is drawn while the board is laid out so.
const STEP_MS := 60
var _step_from := 0
const HURRIED := 1 << 60  # as `_step_from`: the steps left are done at once (finish_laying)
signal _step_taken
var _later := {}  # what is set while the board is being laid out, and waits for that to be done
var _taking := false
## The statistics whose names give way at rest on a crowded board (key -> true), set
## once from the layout (_give_way), so the same board shows the same names every month.
var _hidden := {}
## The policies whose names give way at rest on a full rim (key -> true): those that come last in
## their own area's order (keeps_before).
var _gone := {}
var _laid_gone := {}  # ... as the layout left them
var _plain := false  # names placed for the first month's figures, without the flags
var _plain_names := {}  # each name as the layout set it, before figures and flags
var _plain_faults := 0
var _glide_tween: Tween
var _digits := RegEx.create_from_string("[0-9]")
var _tween_links: Tween
## How many times the set of links shown has been replaced (for the checks:
## a link set held steady under the pointer), the links' fade when measured ones replace
## those from the formulas, and the short grace before a hover ends.
var link_sets := 0
var _link_fade := 1.0
var _leave: Timer
const LEAVE_GRACE := 0.15
## The board by the keyboard. `key_lit` is the node the arrows are on ("" for none);
## `by_key` is true while the keys, not the pointer, put it there (only then is its ring drawn,
## and only then do Enter, Space and Esc act on it). `_last_opened` is the node whose popup was
## last open, where the first arrow starts.
var key_lit := ""
var by_key := false
var _last_opened := ""
var _summary := ""  # "The board: N policies, M statistics, K voter groups", for a screen reader
## Whether the rim is in two rows (see TWO_ROWS_BELOW and _lay_full).
var _two_rows := false
## The policies whose names stand at rest (named_at_rest), as last placed.
var _named := {}
## The area opened by its name on the rim ("" for none): its policies laid out in a card
## at the middle of the board, each with its name (`_open_keys`, in the area's order); the card
## (`_open_card`); the statistics they move, which stay lit (`_open_lit`); and what each of its
## policies had at rest (`_open_saved`), put back when it closes. `_open_k` runs from 0 to 1 as it
## opens or closes, each disc moving from `from_pos` to where it stands.
var open_area := ""
var _open_keys: Array = []
var _open_set := {}
var _open_lit := {}
var _open_card := Rect2()
var _open_head := Vector2.ZERO
var _open_saved := {}
var _open_k := 1.0
var _open_tween: Tween
## The area whose name is under the pointer ("" for none).
var area_hover := ""
var _base: Control
var _link_layer: Control
## The nodes and names, in four layers so that a month draws only what it moves: the policies, most
## of the board, and their names stand still unless a bill or the pointer moves them.
var _policy_layer: Control
var _node_layer: Control  # the statistics, the groups and the centre
var _name_layer: Control  # the policies' names
var _figure_layer: Control  # the other names with their figures, the tag pointed at and an open area
var _fx_layer: Control
var _layers: Array[Control] = []  # all of them, the lowest first
var _pen: Control  # the layer being drawn, for what draws a part of a node


## The names, and the discs in the way, moved clear of the boxes over the board (keep_clear).
func _clear_boxes() -> void:
	if open_area == "":
		_step_aside()
	if _rim_ring != null:
		_set_rim()  # the areas' names keep clear of it too
	if _two_rows and _rim_ring != null and _covered_names() > 0:
		_laid_sig = ""  # laid out again, the rim beginning where no area's name is covered
		await _lay()
	_relabel()
	queue_layers()


func _show_layers() -> void:
	for layer in _layers:
		layer.visible = not held and not laying


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	# The board draws its own focus ring, round the node the arrows are on (_draw_nodes).
	set_meta("focus_drawn", true)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_base = _layer("base", _draw_base)
	_link_layer = _layer("links", _draw_links)
	_policy_layer = _layer("policies", _draw_policies)
	_node_layer = _layer("nodes", _draw_nodes)
	_name_layer = _layer("names", _draw_names)
	_figure_layer = _layer("figures", _draw_figures)
	_fx_layer = _layer("effects", _draw_effects)
	# Only the window changes the board's size; it is laid out again at once.
	resized.connect(layout)
	_leave = Timer.new()
	_leave.one_shot = true
	_leave.timeout.connect(func() -> void: set_hover(""))
	add_child(_leave)


## A layer of the board over those made before it, drawn by `drawn`.
func _layer(called: String, drawn: Callable) -> Control:
	var c := Control.new()
	c.name = called
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(c)
	c.draw.connect(drawn)
	_layers.append(c)
	return c


# ---------------------------------------------------------------------------- building

## Builds the board from the catalogue (name -> entry), the scenario's [play] table and the
## player's levers. `label_of` gives a result row's label as the screen shows it.
## `lever_of` and `pending` (as for refresh) decide which policies are in force.
func build(entries: Dictionary, play: Dictionary, levers: Array, label_of: Callable, lever_of := Callable(), pending := {}) -> void:
	finish_laying()
	_entries = entries
	_consumers.clear()
	for name in entries:
		for used in _reads(entries[name]):
			if not _consumers.has(used):
				_consumers[used] = PackedStringArray()
			if not (_consumers[used] as PackedStringArray).has(name):
				_consumers[used].append(name)
	nodes.clear()
	_laid_sig = ""  # new nodes, laid out afresh
	pledged = {}  # made or shown again after the first figures, so a loaded game's board is the saved one's
	available.clear()
	_over.clear()
	_start_set.clear()
	_laid.clear()
	_plain_names.clear()
	_appear.clear()
	areas.clear()
	effects.clear()
	_links.clear()
	_link_key = ""
	var rows := {}
	for name in entries:
		var row := str(entries[name].get("row", ""))
		if row != "":
			rows[row] = name
	var web: Dictionary = play.get("web", {})
	authored = not web.is_empty()
	hidden_levers = PackedStringArray(web.get("hide", []))
	groups = web.get("groups", [])
	budget_row = str(web.get("balance", "budget_balance"))
	_web_hash = web.hash()
	approval_good = float(web.get("approval_good", 0.38))
	approval_bad = float(web.get("approval_bad", 0.28))
	rings_plain = plain_rings(web)
	term = maxi(1, int(play.get("term", 60)))  # for the centre's rim
	var player := {}
	for entry in levers:
		player[str(entry["name"])] = entry
	if authored:
		for area in web.get("areas", []):
			var a := {"name": str(area.get("name", "")), "icon": str(area.get("icon", "")), "policies": [], "indicators": []}
			for p in area.get("policies", []):
				_build_policy(a, p, play.get("labels", {}), player, rows)
			for i in area.get("indicators", []):
				_build_statistic(a, i, rows, label_of)
			a["all"] = a["policies"].duplicate()
			if not a["policies"].is_empty() or not a["indicators"].is_empty():
				areas.append(a)
		_build_unplaced(levers)
	else:
		_automatic(entries, play, levers, rows, label_of)
	for g in groups:
		var row := str(g.get("row", ""))
		if not rows.has(row):
			continue
		var key := "group:" + str(g.get("key", row))
		_add(key, "group", str(g.get("label", row)), str(g.get("icon", "group")), 2, "", PackedStringArray(), row, rows[row], "high")
		# Its family on the board, its share of the electorate (which sizes it),
		# the flag that picks its households, and what to say for an approval of nought.
		for field in ["share", "family", "households", "note", "estimate"]:
			nodes[key][field] = str(g.get(field, ""))
		nodes[key]["share_value"] = -1.0
	_add("centre", "centre", "Government", "vote", 3, "", PackedStringArray(), "", "", "")
	# The government's approval is better higher in every scenario, whatever the
	# scenario's table says of it (the hung parliament's said nothing, and its rise was in ink).
	var politics: Dictionary = play.get("politics", {})
	for row in [str(politics.get("support", "")), str(politics.get("own", ""))]:
		if row != "" and nodes.has("indicator:" + row):
			nodes["indicator:" + row]["better"] = "high"
	selected = ""
	hover = ""
	_built = nodes.keys()
	if lever_of.is_valid():
		_sync(lever_of, pending)
	_order_nodes()  # also for a board with no size yet (no display)
	layout()


## A policy of the scenario's table (`p`) put in its area, with those of its levers the player has
## (`player`). `labels` has the board's shorter names ([play] `labels`), `rows` each row's element.
func _build_policy(a: Dictionary, p: Dictionary, labels: Dictionary, player: Dictionary, rows: Dictionary) -> void:
	var own := PackedStringArray()
	for lever in p.get("levers", []):
		if player.has(str(lever)) and not hidden_levers.has(str(lever)):
			own.append(str(lever))
	if own.is_empty():
		return
	var key := "policy:" + str(p.get("key", own[0]))
	# [play] `labels` may give a policy a shorter name for the board, by its
	# key; its popup keeps the whole name.
	var long := str(p.get("label", _entries[own[0]].get("label", own[0])))
	var pk := str(p.get("key", ""))
	var own_row: bool = rows.has(pk) and str(_entries.get(rows[pk], {}).get("kind", "")) != "lever"  # a statistic's label, not this
	var short: String = long if own_row else str(labels.get(pk, long))
	_add(key, "policy", short, str(p.get("icon", "")), int(p.get("size", 2)), a["name"], own, "", own[0])
	nodes[key]["long_label"] = long
	# The statistics the scenario says this policy moves (`moves`, by row): its
	# links and the "Driven by" lists show only these, as measured. Without the key, all.
	if p.has("moves"):
		nodes[key]["moves"] = PackedStringArray(Array(p["moves"]).map(func(r): return str(r)))
	a["policies"].append(key)
	# How its first lever reads (levels, a unit, what an amount is for),
	# written into the catalogue entry so every screen says it the same way (`pers`
	# has the same for its other levers: what an amount is for, or a table with the levels);
	# and the setting at which it is not in force, held as the engine stores it.
	_describe(_entries.get(own[0], {}), p)
	var pers: Dictionary = p.get("pers", {})
	nodes[key]["settings_off"] = {}
	for lever in pers:
		var words: Variant = pers[lever]
		var said: Dictionary = words if words is Dictionary else {"per": words}
		_describe(_entries.get(str(lever), {}), said)
		if said.has("off") and own.has(str(lever)):
			nodes[key]["settings_off"][str(lever)] = {"off": _stored(str(lever), float(said["off"])),
				"line": str(said.get("line", "")), "first": said.get("first")}
	nodes[key]["line"] = str(p.get("line", ""))
	if p.has("off") and own.size() == 1:
		var off := float(p["off"])
		nodes[key]["off"] = off
		nodes[key]["off_stored"] = _stored(own[0], off)


## A statistic of the scenario's table (`i`) put in its area, where the model has its row.
func _build_statistic(a: Dictionary, i: Dictionary, rows: Dictionary, label_of: Callable) -> void:
	var row := str(i.get("row", ""))
	var name := str(rows.get(row.trim_prefix("-"), ""))
	if name == "":
		return
	_describe(_entries.get(name, {}), i)
	var key := "indicator:" + row
	_add(key, "indicator", label_of.call(row), str(i.get("icon", "")), int(i.get("size", 2)), a["name"],
		PackedStringArray(), row, name, str(i.get("better", "")))
	if str(i.get("known", "")) != "":  # a row true while the figure means something
		nodes[key]["known"] = str(i["known"])
	if i.has("felt"):  # the row voters judge by, where it is another
		nodes[key]["felt"] = str(i["felt"])
	if i.has("while"):  # a row that is false once the figure is over
		nodes[key]["while"] = str(i["while"])
	a["indicators"].append(key)


## A lever the table does not place (a mod's, say) gets a policy of its own, in the
## area of its group's name, or a new area of that name.
func _build_unplaced(levers: Array) -> void:
	var placed := {}
	for key in nodes:
		for lever in nodes[key]["levers"]:
			placed[lever] = true
	for entry in levers:
		var lever := str(entry["name"])
		if placed.has(lever) or hidden_levers.has(lever):
			continue
		var group := _group_of(entry, "Other")
		var home := area_named(group)
		if home.is_empty():
			home = {"name": group, "icon": "", "policies": [], "indicators": [], "all": []}
			areas.append(home)
		var key := "policy:" + lever
		# Drawn with the pictogram its lever names (`icon`, a file in client/icons),
		# else its area's, so a mod's policy in Tax looks like the policies beside it; the
		# generic gear only in an area of its own.
		var icon := _own_pictogram(entry)
		_add(key, "policy", str(entry.get("label", lever)), icon if icon != "" else str(home.get("icon", "")), 2, group, PackedStringArray([lever]), "", lever)
		home["policies"].append(key)
		home["all"].append(key)


## The group the model puts a lever in, or `other` for none.
static func _group_of(entry: Dictionary, other: String) -> String:
	var group := str(entry.get("group", ""))
	return group if group != "" else other


## Copies a [play.web] item's description of its value into a catalogue entry.
static func _describe(entry: Dictionary, item: Dictionary) -> void:
	if entry.is_empty():
		return
	if item.has("levels"):
		entry["levels"] = Array(item["levels"]).map(func(l): return str(l))
	if item.has("unit"):
		entry["show_as"] = str(item["unit"])
	if item.has("per"):
		entry["per"] = str(item["per"])
	if item.has("places"):
		entry["places"] = int(item["places"])  # a rate's places ("0.25%")
	if item.get("shown", false):  # a further setting that is not folded away
		entry["shown"] = true
	if item.has("next"):  # the values of its next step by a timetable, and the month it is reached
		entry["next"] = Array(item["next"]).map(func(n): return str(n))


## A setting as typed (pounds for money), as the engine stores it.
func _stored(lever: String, typed: float) -> float:
	return typed * (fmt.minor if fmt != null and _entries.get(lever, {}).get("money", false) else 1)


## An area's further settings that stand at none of it, `now` giving each lever's value and `pending`
## the changes waiting: [policy key, lever], in the scenario's order.
func settings_available(area: String, now: Callable, pending: Dictionary) -> Array:
	var out := []
	for key in area_named(area).get("policies", []):
		var off: Dictionary = policy_node(key).get("settings_off", {})
		for lever in policy_node(key)["levers"]:
			if off.has(lever) and not pending.has(lever) and is_equal_approx(float(now.call(lever)), float(off[lever]["off"])):
				out.append([key, lever])
	return out


## The policy nodes, on the board or not.
func policy_node(key: String) -> Dictionary:
	return nodes.get(key, available.get(key, {}))


## The policy that holds a lever, on the board or not, or "".
func holds(lever: String) -> String:
	var key := policy_of(lever)
	if key != "":
		return key
	for k in available:
		if (available[k]["levers"] as PackedStringArray).has(lever):
			return k
	return ""


## True when a stored lever value is a policy's `off` setting.
static func is_off(n: Dictionary, v: Variant) -> bool:
	return n.has("off_stored") and v != null and absf(float(v) - float(n["off_stored"])) <= 1e-6 * maxf(1.0, absf(float(n["off_stored"])))


## The policies of an area not in force, in the scenario's order.
func available_in(area: String) -> PackedStringArray:
	var out := PackedStringArray()
	for key in area_named(area).get("all", []):
		if available.has(key):
			out.append(key)
	return out


## Puts each policy on the board or off it: in force (its lever off its `off`
## setting), a ghost (a bill to introduce it waiting) or available to introduce (offered by the Add
## policy sheet, not on the board). A ghost that
## comes into force grows onto the board. And a statistic whose figure is over (`while`) off it.
## True when the board changed.
func _sync(lever_of: Callable, pending: Dictionary, value_of := Callable()) -> bool:
	var changed := value_of.is_valid() and _sync_statistics(value_of)
	for a in areas:
		if not a.has("all"):
			continue  # an automatic board's area: every policy always in force
		var present := []
		var spare := []
		for key in a["all"]:
			var n := policy_node(key)
			var lever: String = n["levers"][0]
			var in_force := not is_off(n, lever_of.call(lever))
			var ghost := not in_force and pending.has(lever) and not is_off(n, pending[lever])
			if in_force and n.get("ghost", false) and nodes.has(key):
				_appear[key] = 0.0  # its bill passed
			n["ghost"] = ghost
			if in_force or ghost:
				present.append(key)
				if available.has(key):
					nodes[key] = available[key]
					available.erase(key)
					changed = true
			else:
				spare.append(key)
				if nodes.has(key):
					available[key] = nodes[key]
					nodes.erase(key)
					changed = true
		a["policies"] = present
	if changed:
		if not nodes.has(hover):
			hover = ""
		if not nodes.has(selected):
			selected = ""
		_links = []
		_link_key = ""
		_order_nodes()
	for key in _appear.keys():
		if _appear[key] == 0.0 and nodes.has(key):
			_pulses[key] = 0.0
			if DisplayServer.get_name() == "headless":
				_appear.erase(key)
				continue
			var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_method(func(k: float) -> void:
				_appear[key] = k
				_redraw_nodes(), 0.001, 1.0, 0.6)
			tween.tween_callback(func() -> void: _appear.erase(key))
	return changed


## Takes the statistics that are over off the board (into `_over`), and puts one back that runs
## again (an earlier month loaded). True when the board changed.
func _sync_statistics(value_of: Callable) -> bool:
	var changed := false
	for a in areas:
		for key in a["indicators"].duplicate():
			if nodes[key].has("while") and value_of.call(nodes[key]["while"]) == false:
				_over[key] = [nodes[key], a, (a["indicators"] as Array).find(key)]
				nodes.erase(key)
				a["indicators"].erase(key)
				changed = true
	for key in _backwards(_over.keys()):
		if value_of.call(_over[key][0]["while"]) == true:
			_put_back(key)
			_over.erase(key)
			changed = true
	return changed


## A statistic that is over set back on the board, in its place in its area. The last taken off
## goes back first, so each finds the place it had.
func _put_back(key: String) -> void:
	nodes[key] = _over[key][0]
	(_over[key][1]["indicators"] as Array).insert(int(_over[key][2]), key)


static func _backwards(keys: Array) -> Array:
	keys.reverse()
	return keys


## A board for a scenario without [play.web]: an area per lever group (in the order the
## model names them), one policy per lever, and the headline and watch rows as indicators,
## each in the sector of the area whose levers reach it, or the emptiest.
## A model with more levers than AUTO_EACH_MOST (the United Kingdom's has a hundred)
## has a policy per lever group instead, holding the group's levers as Income tax holds its
## seven on the designed board, named by the group (or by its lever, where it has one), larger
## for a group of five or more, all in one area: a hundred discs a rim's length apart left no
## room for their names, which overprinted one another.
func _automatic(entries: Dictionary, play: Dictionary, levers: Array, rows: Dictionary, label_of: Callable) -> void:
	var by_name := {}
	# What the board makes itself is named for what it is: an area of levers with no
	# group of the model's is not named on the rim (its policies' popups still say "Policy"), and
	# a statistic belongs to no area (its popup says "Statistic", never the name of an area of
	# policies over it).
	if levers.size() > AUTO_EACH_MOST:
		var area := {"name": "", "icon": "", "policies": [], "indicators": [], "unnamed": true}
		areas.append(area)
		var held := {}  # group -> its levers, in the model's order
		for entry in levers:
			var group := _group_of(entry, "Policy")
			if not held.has(group):
				held[group] = PackedStringArray()
			held[group].append(str(entry["name"]))
		for group in held:
			var own: PackedStringArray = held[group]
			var label := str(group) if own.size() > 1 else str(entries.get(own[0], {}).get("label", own[0]))
			var key := "policy:" + own[0]
			# The group's pictogram, else its one lever's (an automatic board was all gears).
			var icon := pictogram_for(str(group)) if own.size() > 1 else lever_pictogram(entries.get(own[0], {}), str(group))
			_add(key, "policy", label, icon, 3 if own.size() >= 5 else 2, "Policy", own, "", own[0])
			area["policies"].append(key)
	else:
		for entry in levers:
			var group := _group_of(entry, "Policy")
			if not by_name.has(group):
				by_name[group] = {"name": group, "icon": pictogram_for(group), "policies": [], "indicators": [], "unnamed": str(entry.get("group", "")) == ""}
				areas.append(by_name[group])
			var key := "policy:" + str(entry["name"])
			# A small board labels every policy; a large one only on hover and zoom.
			# Drawn with its lever's pictogram, else its group's (see lever_pictogram).
			_add(key, "policy", str(entry.get("label", entry["name"])), lever_pictogram(entry, group), 3 if levers.size() <= 12 else 2, group,
				PackedStringArray([entry["name"]]), "", str(entry["name"]))
			by_name[group]["policies"].append(key)
	var headline: Array = play.get("headline", [])
	var keys: Array = []
	for k in headline + Array(play.get("watch", [])):
		if not keys.has(str(k)) and rows.has(str(k).trim_prefix("-")):
			keys.append(str(k))
	var shown := {}
	for k in keys:
		shown[rows[k.trim_prefix("-")]] = true
	for k in keys:
		var name: String = rows[k.trim_prefix("-")]
		var home: Dictionary = {}
		for a in areas:
			for p in a["policies"]:
				if reaches(nodes[p]["levers"][0], shown).has(name):
					home = a
					break
			if not home.is_empty():
				break
		if home.is_empty() and not areas.is_empty():
			home = areas[0]
			for a in areas:
				if a["indicators"].size() < home["indicators"].size():
					home = a
		if home.is_empty():
			home = {"name": "", "icon": "", "policies": [], "indicators": [], "unnamed": true}
			areas.append(home)
		var key: String = "indicator:" + k
		# A statistic's own pictogram where client/icons has one of its name, else the
		# neutral mark.
		var icon := pictogram_for(str(k).trim_prefix("-"))
		if icon == "":
			icon = pictogram_for(str(label_of.call(k)))
		_add(key, "indicator", label_of.call(k), icon, 3 if headline.has(k) else 2, "", PackedStringArray(), k, name)
		home["indicators"].append(key)


## On an automatic board, a lever's pictogram: the one it names (`icon`, which the
## bridge passes), else its group's (pictogram_for), else "" (the gear, a policy's own mark).
static func lever_pictogram(entry: Dictionary, group: String) -> String:
	var icon := _own_pictogram(entry)
	return icon if icon != "" else pictogram_for(group)


## The pictogram a lever names, where client/icons has it, or "".
static func _own_pictogram(entry: Dictionary) -> String:
	var icon := str(entry.get("icon", ""))
	return icon if icon != "" and ResourceLoader.exists("res://icons/%s.svg" % icon) else ""


## The pictogram in client/icons a name sensibly stands for, or "": the name as a
## file ("Income tax" income-tax, "unemployment_rate" unemployment-rate), the same without a
## plural ("Taxes" tax), or its first word ("Environment and energy" environment).
static func pictogram_for(name: String) -> String:
	var slug := name.strip_edges().to_lower().replace("_", " ").replace("(", "").replace(")", "")
	var words := slug.split(" ", false)
	if words.is_empty():
		return ""
	var tries := PackedStringArray(["-".join(words)])
	for end in ["es", "s"]:
		if tries[0].ends_with(end):
			tries.append(tries[0].trim_suffix(end))
	tries.append(words[0])
	for end in ["es", "s"]:
		if words[0].ends_with(end):
			tries.append(words[0].trim_suffix(end))
	for t in tries:
		# Never a pictogram that marks another kind of thing (a situation, a policy, a group).
		if t.length() >= 3 and not t in ["indicator", "policy", "group", "vote"] and ResourceLoader.exists("res://icons/%s.svg" % t):
			return t
	return ""


## Whether a node's figure means something now: true unless the scenario names a row
## (`known`) that is false.
static func is_known(n: Dictionary, value_of: Callable) -> bool:
	var known := str(n.get("known", ""))
	if known == "":
		return true
	var v: Variant = value_of.call(known)
	return v == true or (v is float and v != 0.0) or (v is int and v != 0)


func _add(key: String, kind: String, label: String, icon: String, tier: int, area: String, levers: PackedStringArray,
		row: String, name: String, better := "") -> void:
	var entry: Dictionary = _entries.get(name, {})
	# A statistic with no pictogram of its own wears the neutral mark (Palette.icon of
	# ""), never the crossed arrows that head a situation.
	var fallback := {"policy": "policy", "indicator": "", "group": "group", "centre": "vote"}
	nodes[key] = {"key": key, "kind": kind, "label": label, "tier": clampi(tier, 1, 3), "area": area, "levers": levers,
		"row": row, "name": name, "better": better, "doc": str(entry.get("doc", "")),
		"icon": Palette.icon(icon if icon != "" else fallback.get(kind, "policy")), "pos": Vector2.ZERO, "r": 10.0,
		"label_rect": Rect2(), "fraction": -1.0, "pending": -1.0, "trend": 0, "value": "", "change": ""}


## Everything `start` reaches downstream through the formulas' inputs, stopping at the
## first node in `shown` on each path.
func reaches(start: String, shown: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var name: String = queue.pop_front()
		for next in _consumers.get(name, PackedStringArray()):
			if seen.has(next):
				continue
			seen[next] = true
			if shown.has(next):
				out.append(next)
			else:
				queue.append(next)
	return out


## All that a catalogue entry's formula reads, this month's values and last month's.
static func _reads(entry: Dictionary) -> PackedStringArray:
	return entry.get("inputs", PackedStringArray()) + entry.get("lagged_inputs", PackedStringArray())


## What a value's formula reads (data columns and parameters left out: they never change).
func inputs_of(name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for used in _reads(_entries.get(name, {})):
		if _entries.has(used) and not out.has(used) and not str(_entries[used].get("kind", "")) in ["column", "param"]:
			out.append(used)
	return out


## What reads a value.
func consumers_of(name: String) -> PackedStringArray:
	return _consumers.get(name, PackedStringArray())


func keys_of(kind: String) -> PackedStringArray:
	var out := PackedStringArray()
	for key in order:
		if nodes[key]["kind"] == kind:
			out.append(key)
	return out


## The policy node that holds a lever, or "".
func policy_of(lever: String) -> String:
	for key in nodes:
		if nodes[key]["kind"] == "policy" and (nodes[key]["levers"] as PackedStringArray).has(lever):
			return key
	return ""


# ---------------------------------------------------------------------------- layout

## A ring: an ellipse sampled by arc length, read by polar angle round the centre.
class Ring:
	var rx := 1.0
	var ry := 1.0
	var power := 2.0  # 2 is an ellipse; more is squarer at the corners
	var around := 0.0  # its length
	var c := Vector2.ZERO
	var s := PackedFloat64Array()  # cumulative length, normalised to 1
	var phi := PackedFloat64Array()  # polar angle from the top, clockwise, 0..TAU
	var t := PackedFloat64Array()
	const N := 720

	func _init(centre: Vector2, a: float, b: float, squarer := 2.0) -> void:
		c = centre
		rx = maxf(a, 1.0)
		ry = maxf(b, 1.0)
		power = squarer
		var total := 0.0
		var last := Vector2.ZERO
		for i in N + 1:
			var u := -PI / 2.0 + TAU * float(i) / N
			var p := _spot(u, 0.0)
			if i > 0:
				total += p.distance_to(last)
			last = p
			s.append(total)
			t.append(u)
			phi.append(fposmod(atan2(p.y, p.x) + PI / 2.0, TAU) if i < N else TAU)
		for i in s.size():
			s[i] /= total
		phi[0] = 0.0
		around = total if power != 2.0 else PI * (3.0 * (rx + ry) - sqrt((3.0 * rx + ry) * (rx + 3.0 * ry)))

	## From the centre to the ring `d` pixels out, at the parameter `u`.
	func _spot(u: float, d: float) -> Vector2:
		var x := cos(u)
		var y := sin(u)
		var far := 1.0 if power == 2.0 else pow(pow(absf(x), power) + pow(absf(y), power), -1.0 / power)
		return Vector2((rx + d) * x, (ry + d) * y) * far

	func length() -> float:
		return around

	## The point at a fraction of the way round, from the top, clockwise.
	func at(f: float) -> Vector2:
		return offset_at(f, 0.0)

	## The fraction of the way round at a polar angle from the top, clockwise.
	func fraction(angle: float) -> float:
		angle = fposmod(angle, TAU)
		var i := clampi(phi.bsearch(angle), 1, N)
		var k := (angle - phi[i - 1]) / maxf(phi[i] - phi[i - 1], 1e-12)
		return lerpf(s[i - 1], s[i], k)

	## The polar angle of a fraction of the way round.
	func angle(f: float) -> float:
		var p := at(f) - c
		return fposmod(atan2(p.y, p.x) + PI / 2.0, TAU)

	## The point `d` pixels outside the ring (inside for a negative `d`) at a
	## fraction of the way round, on the ellipse of the same centre that far wider and taller.
	func offset_at(f: float, d: float) -> Vector2:
		f = fposmod(f, 1.0)
		var i := clampi(s.bsearch(f), 1, N)
		var k := (f - s[i - 1]) / maxf(s[i] - s[i - 1], 1e-12)
		var u := lerpf(t[i - 1], t[i], k)
		return c + _spot(u, d)

	## The points from fraction f0 to f1 (clockwise), `d` pixels outside, about every `step`
	## pixels.
	func path(f0: float, f1: float, d: float, step := 5.0) -> PackedVector2Array:
		var count := maxi(2, int(ceil((f1 - f0) * length() / step)) + 1)
		var out := PackedVector2Array()
		for i in count:
			out.append(offset_at(lerpf(f0, f1, float(i) / (count - 1)), d))
		return out

	## True when a point lies inside the ellipse `d` pixels outside the ring.
	func encloses(p: Vector2, d: float) -> bool:
		var q := p - c
		return pow(absf(q.x) / (rx + d), power) + pow(absf(q.y) / (ry + d), power) < 1.0


## Whether there is nothing to lay out yet, or no room to do it in.
func _unplaceable() -> bool:
	return demo or held or laying or nodes.is_empty() or size.x < 10.0 or size.y < 10.0


## Places every node for the board's current size: the board fills the room it is given.
## The board is laid out the same way whatever came before, so a loaded game shows
## it as it was saved. Every policy the scenario offers is laid out, in force or
## not, and those not on the board are then taken off, each leaving its slot free. The nodes are placed
## with room for the first month's figures and without the flags; the names are then placed
## again for the figures and flags now shown (_relabel).
func layout() -> void:
	finish_laying()
	if not _unplaceable():
		_lay()


## The board held so far laid out over several frames, so that the page goes on being drawn, and
## then shown. The places it finds are those of `layout`.
func lay_in_steps() -> void:
	held = false
	if _unplaceable():
		return
	laying = true
	_step_from = 0  # the first step in a frame of its own
	await _breathe()
	await _lay()
	await _take_later()
	queue_layers()
	# The layers are drawn for the first time unseen, over three frames; then all fade in.
	for layer in _layers:
		layer.modulate.a = 0.0
		layer.visible = true
		if layer in [_policy_layer, _node_layer, _fx_layer]:
			await _next_frame()
	if not _later.is_empty():
		await _take_later()
		queue_layers()
	laying = false
	_speak()
	_renamed()
	for layer in _layers:
		layer.create_tween().tween_property(layer, "modulate:a", 1.0, 0.2)


## Whether `value` waits until the board stands (lay_in_steps).
func _set_later(setting: String, value: Variant) -> bool:
	if not laying or _taking:
		return false
	_later[setting] = value
	return true


## What was set while the board was being laid out, set now, in its order. It moves names as it does
## on a board that stands, so the places come out the same.
func _take_later() -> void:
	if _pressing_now() != _named_for:
		_relabel()
	while not _later.is_empty():
		await _breathe()
		var setting: String = _later.keys()[0]
		var value: Variant = _later[setting]
		var was: Variant = get(setting)
		_later.erase(setting)
		_taking = true
		set(setting, value)  # nothing is laid out by it while `laying`
		_taking = false
		if setting == "keep_clear" and value != was:
			await _clear_boxes()
		elif setting == "taboo" and value.keys() != was.keys() and not _gone.is_empty():
			await _lay()
		elif setting == "node_flags" and _flag_counts(value) != _flag_counts(was):
			_relabel()
		if _pressing_now() != _named_for:
			_relabel()


## A board being laid out in steps laid out to the end now.
func finish_laying() -> void:
	if laying:
		_step_from = HURRIED  # no more steps
		_step_taken.emit()


## Between two parts of the layout: where it is done in steps and this one has taken its time, the
## next frame is drawn first. Else it goes straight on.
func _breathe() -> void:
	if laying and Time.get_ticks_msec() - _step_from >= STEP_MS:
		await _next_frame()


## The next frame, while the board is laid out in steps and nothing hurries it.
func _next_frame() -> void:
	if _step_from == HURRIED:
		return
	if not get_tree().process_frame.is_connected(_next_step):
		get_tree().process_frame.connect(_next_step, CONNECT_ONE_SHOT)
	await _step_taken


func _next_step() -> void:
	_step_from = Time.get_ticks_msec()
	_step_taken.emit()


func _lay() -> void:
	if _glide_tween != null and _glide_tween.is_valid():
		_glide_tween.kill()
	var reopen := _shut_for_layout()  # laid out at rest, the open area opened again after
	_plain = true
	_name_forms = {}
	var lit_was := key_lit
	var present: Array = areas.map(func(a: Dictionary) -> Array: return a["policies"])
	var spare := _keep_slots()
	# The same board at the same size is laid out once; laid out again, the places
	# found are set back (a policy brought in or taken off, a check that lays it out again).
	var sig := _layout_sig()
	if sig == _laid_sig:
		_restore_laid()
	elif _kept_for == _kept_sig(sig):
		_take_kept()
		_laid_sig = sig
	else:
		await _lay_new(sig)
	if not spare.is_empty() or not _over.is_empty():
		_free_slots(spare, present)
	if lit_was != "" and nodes.has(lit_was) and key_lit != lit_was:
		key_lit = lit_was
		_speak()
	_plain_names.clear()
	for key in nodes:
		_plain_names[key] = _picked(nodes[key], NAME_FIELDS)
	_plain_faults = _label_faults
	_plain = false
	_laid.clear()
	for key in nodes:
		_laid[key] = true
	await _breathe()
	if not node_flags.is_empty() or not _named_now().is_empty() or nodes.keys().any(func(k): return nodes[k].get("figured", false) and _figure_room(nodes[k]) != float(nodes[k].get("figure_room", 0.0))):
		_relabel()
	else:
		_finish_names()
	_reopen(reopen)
	queue_layers()


## Every policy that can be brought in has its slot kept in its area: the rim is
## laid out with all of them, and those not on the board are then taken off (`_free_slots`), leaving their
## slots free. A policy brought in takes its own slot, so nothing else moves, whatever the
## board holds.
## A rim that would hold more than RESERVE_MOST policies so keeps no slots (it is laid out again
## when one is brought in).
## A statistic that is over keeps its place too, so nothing else moves when it goes. Returns the policies added.
func _keep_slots() -> Array:
	var spare: Array = []
	var on_rim := 0
	for a in areas:
		on_rim += (a["policies"] as Array).size()
		if not a.has("all"):
			continue
		for key in a["all"]:
			if not nodes.has(key) and available.has(key):
				spare.append(key)
	if on_rim + spare.size() > RESERVE_MOST:
		spare.clear()
	for a in areas:
		if a.has("all") and not spare.is_empty():
			a["policies"] = (a["all"] as Array).filter(func(k): return nodes.has(k) or available.has(k))
	for key in spare:
		nodes[key] = available[key]
	for key in _backwards(_over.keys()):
		_put_back(key)
	if not spare.is_empty() or not _over.is_empty():
		_order_nodes()
	return spare


## The board laid out afresh, and kept under `sig`.
func _lay_new(sig: String) -> void:
	_hidden = {}
	_gone = {}
	layouts += 1
	_widths.clear()
	_shaped.clear()
	_wraps.clear()
	await _lay_out()
	await _breathe()
	_give_way()
	_hold_order()
	if _draft:
		_draft = false
		_set_rim()
		for key in keys_of_unordered("group"):
			_shape_group(nodes[key])
	_laid_sig = sig
	_laid_places = _places_now()
	_laid_quiet = _quiet.duplicate()
	_laid_hidden = _hidden.duplicate()
	_laid_gone = _gone.duplicate()
	_laid_faults = _label_faults
	_keep(sig)


## What `_keep_slots` added taken off again. Their names go with them; every other name stays where the layout set it.
func _free_slots(spare: Array, present: Array) -> void:
	for key in spare + _over.keys():
		nodes.erase(key)
		_named.erase(key)
	for key in _over:
		(_over[key][1]["indicators"] as Array).erase(key)
	for i in areas.size():
		areas[i]["policies"] = present[i]
	_order_nodes()
	if _link_key != "":
		_tessellate()


## The names placed again for the figures and the flags now shown, from where the
## layout set them, so that they too depend only on the board and what it shows.
func _relabel() -> void:
	var reopen := _shut_for_layout()
	_named_for = _pressing_now()
	_name_forms = {}
	_hidden = _laid_hidden.duplicate()
	_gone = _laid_gone.duplicate()
	_plain_back()
	_place_labels(true)
	# Where the names that matter now (a bill's, say) or a flag leave the statistics'
	# names worse placed than the layout left them, the policies' names stand only when pointed at:
	# first round the names the layout set, held, then with those near a fault placed afresh, then
	# all. The way with the fewest faults is kept, and a statistic's name still at fault gives way.
	for way in 3:
		if _label_faults <= _plain_faults or _two_rows:
			break
		var got := _standing_now()
		var got_quiet := _quiet.duplicate()
		_plain_back()
		_names_dropped = true
		if way == 0:
			_place_held()
		else:
			_place_labels(way == 1)
		_names_dropped = false
		if _label_faults >= int(got[1]):
			_back_to(got)
			_quiet = got_quiet
	if _label_faults > _plain_faults:
		_give_way()
	_hold_order()
	_finish_names()
	_reopen(reopen)


## The names as the layout set them (_relabel).
func _plain_back() -> void:
	for key in _plain_names:
		if nodes.has(key):
			for field in NAME_FIELDS:
				if field != "ring_f":
					nodes[key].erase(field)
			nodes[key].merge(_plain_names[key], true)
	_label_faults = _plain_faults


## A statistic's name stands at rest only where it is clear of every other name,
## disc and ring (DESIGN rule 31, as for the policies'). Where names are still at fault once the
## board is laid out, the statistic that matters least among them gives way (_stays_before), or,
## where that one matters (_matters), a lesser one near it whose name was in its way; until none
## is at fault. Then each that gave way takes its name back if there is room for it after all.
## Its disc stays; its name shows when it is pointed at, has the keys, is lit, or its area is open.
func _give_way() -> void:
	var rank := {}
	for i in order.size():
		rank[order[i]] = i
	for once in nodes.size():
		var bad := _names_at_fault()
		if bad.is_empty():
			break
		bad.sort_custom(func(a, b): return _stays_before(a, b, rank))
		var key: String = bad[-1]
		var ways: Array = _lesser_near(key) if _matters(key) else []
		var gave := false
		for other in ways:
			var before := _standing_now()
			_hidden[other] = true
			_place_held()
			if _names_at_fault().size() < bad.size():
				gave = true
				break
			_hidden.erase(other)
			_back_to(before)
		if not gave:
			_hidden[key] = true
			_place_held()
	var back: Array = _hidden.keys()
	back.sort_custom(func(a, b): return _stays_before(a, b, rank))
	for key in back:
		var before := _standing_now()
		_hidden.erase(key)
		_place_held()
		if not nodes[key].get("rest", false) or not _names_at_fault().is_empty() or _label_faults > int(before[1]):
			_hidden[key] = true
			_back_to(before)


## What is placed round the names once they stand: the groups' names and the badges.
func _finish_names() -> void:
	_count_areas()
	var rects: Array = []
	for key in order:
		if nodes[key]["kind"] in ["policy", "indicator"] and nodes[key].get("rest", false):
			rects.append(nodes[key]["label_rect"])
		elif nodes[key]["kind"] in ["policy", "indicator"]:
			_hover_name(nodes[key])
	_place_group_labels(rects, Palette.display(500))
	_place_badges()


## The names placed again with those clear where they stand held, or each afresh (`keep` false);
## no other way is tried.
func _place_held(keep := true) -> void:
	_held = true
	_place_labels_once(keep)
	_held = false
	_label_faults += _name_faults().size()


## The statistics whose names stand at rest and are not clear.
func _names_at_fault() -> Array:
	var bad: Array = _hard.filter(func(k): return nodes.has(k) and nodes[k]["kind"] == "indicator" and not _hidden.has(k))
	for key in _name_faults():
		if nodes[key]["kind"] == "indicator" and not bad.has(key) and not _hidden.has(key):
			bad.append(key)
	return bad


## The three nearest statistics to `key` that matter less, their names at rest.
func _lesser_near(key: String) -> Array:
	var at: Vector2 = nodes[key]["pos"]
	var out: Array = keys_of_unordered("indicator").filter(func(k): return k != key and not _hidden.has(k) and not _matters(k) \
		and nodes[k].get("rest", false) and at.distance_to(nodes[k]["pos"]) < 150.0 * _unit)
	out.sort_custom(func(a, b): return at.distance_to(nodes[a]["pos"]) < at.distance_to(nodes[b]["pos"]))
	return out.slice(0, 3)


## Whether a statistic's name matters at rest: pledged, a taboo's, or with a figure.
func _matters(key: String) -> bool:
	return pledged.has(key) or taboo.has(key) or bool(nodes[key].get("figured", false))


## Whether statistic `a`'s name keeps its place at rest before `b`'s (_give_way).
func _stays_before(a: String, b: String, rank: Dictionary) -> bool:
	var na: Dictionary = nodes[a]
	var nb: Dictionary = nodes[b]
	if pledged.has(a) != pledged.has(b):
		return pledged.has(a)
	if taboo.has(a) != taboo.has(b):
		return taboo.has(a)
	if bool(na.get("figured", false)) != bool(nb.get("figured", false)):
		return bool(na.get("figured", false))
	if not is_equal_approx(float(na["r"]), float(nb["r"])):
		return float(na["r"]) > float(nb["r"])
	return int(rank.get(a, 0)) < int(rank.get(b, 0))


## Whether a statistic's name gave way at rest (for the drawing and the checks).
func gave_way(key: String) -> bool:
	return _hidden.has(key)


## What a layout depends on: the board's size, its areas and nodes in order, and
## what sizes each node and its name at rest (a group's share, a statistic's starting figure).
func _layout_sig() -> String:
	var parts := PackedStringArray([str(size), str(demo)])
	for a in areas:
		parts.append("%s|%s|%s|%s" % [a["name"], a["policies"], a["indicators"], a["policies"].map(func(k): return nodes[k].get("money", 0.0))])
	for key in order:
		var n: Dictionary = nodes[key]
		parts.append("%s|%s|%s|%s|%s|%s" % [key, n.get("label", ""), n.get("tier", ""), n.get("start_figure", ""),
			n.get("share_value", ""), n.get("long_label", "")])
	return "\n".join(parts)


## All a layout depends on: _layout_sig, and what may differ when the board is built again.
func _kept_sig(sig: String) -> String:
	var parts := [_start_set, taboo, pledged].map(func(set_of: Dictionary) -> Array:
		var keys := set_of.keys()
		keys.sort()
		return keys)
	return "%s\n%s\n%s\n%d" % [sig, parts, keep_clear, _web_hash]


func _keep(sig: String) -> void:
	_kept_for = _kept_sig(sig)
	_kept = {}
	for key in nodes:
		_kept[key] = (nodes[key] as Dictionary).duplicate()


## The board built again as the kept layout left it. What each node says now stays its own.
func _take_kept() -> void:
	for key in nodes:
		var was: Dictionary = _kept[key]
		nodes[key]["r"] = was["r"]
		nodes[key].merge(was)
	_restore_laid()


## The places and names the last layout found, set back.
func _restore_laid() -> void:
	_restore(_laid_places)
	_quiet = _laid_quiet.duplicate()
	_hidden = _laid_hidden.duplicate()
	_gone = _laid_gone.duplicate()
	_label_faults = _laid_faults


## Lays the board out afresh: the nodes now on it, with no regard to where they stood.
func _lay_out() -> void:
	# Where round the rim the first area begins decides which areas sit at the
	# crowded top and bottom; a few beginnings are tried and the first kept that gives every
	# node's name a clear place (beside its own node or on a leader; else the one
	# that leaves fewest without).
	# Where no beginning gives a rim in one row with every statistic's name clear, the
	# rim takes two rows (_lay_full).
	# Every beginning is first looked at quickly (_quick: are the statistics' names
	# clear?), so a crowded board does not take seconds. One that passes is
	# laid out in full; one with few names at fault has its statistics moved a little to free
	# them (_mend, MEND_LOOK). The first that is clear, and leaves the statistics that matter
	# most the room to keep their names when a situation flags them (_flags_short), is kept.
	# Where a few (TIGHT_MOST) are clear but short of that room, the one least short is kept;
	# where none is clear, the best few (MEND_STARTS) are mended further, and the one with
	# fewest names at fault is kept (_give_way then hides those).
	var looked: Array = []  # [score, order looked at, beginning]
	var tight: Array = []  # [how many flags short, order, beginning]
	_two_rows = false
	for turn in START_TURNS:
		if tight.size() >= TIGHT_MOST:
			break
		await _breathe()
		_quick = true
		var holds := _layout_from(turn)
		_quick = false
		if not holds:
			continue  # one row will not hold the policies
		if _label_faults == 0 and not _crowded:
			_layout_from(turn)
		elif not _crowded and _label_faults <= MEND_FAULTS:
			_mend(MEND_LOOK)
			_name_policies()
		if _label_faults == 0 and not _crowded:
			var short := _flags_short()
			if short == 0:
				if _unnamed() == 0:
					return
				tight = [[0, 0, turn]]
				break
			tight.append([short, tight.size(), turn])
			continue
		# Discs too close: worst of all.
		looked.append([_label_faults + (100 if _crowded else 0), looked.size(), turn])
	if tight.is_empty() and (await _lay_full() or looked.is_empty()):
		return
	_two_rows = false
	var by_score := func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])
	tight.sort_custom(by_score)
	looked.sort_custom(by_score)
	var best: Array = tight[0] if not tight.is_empty() else looked[0]
	if tight.is_empty():
		var fewest := 1 << 30
		for start in looked.slice(0, MEND_STARTS):
			await _breathe()
			_lay_mended(start)
			var left := _label_faults + (100 if _crowded else 0)
			if left < fewest:
				fewest = left
				best = start
			if left == 0:
				return
	await _breathe()
	_lay_mended(best)
	# Where one row leaves policies without a name, two are taken if they name more.
	var unnamed := _unnamed()
	if not tight.is_empty() and unnamed > 0 and not (await _lay_full() and _label_faults + _unnamed() < unnamed):
		_two_rows = false
		_lay_mended(best)


## How many policies have no name at rest (the slots kept for policies to add aside).
func _unnamed() -> int:
	return keys_of_unordered("policy").filter(func(k: String) -> bool:
		return (_start_set.is_empty() or _start_set.has(k)) and not nodes[k].get("rest", false)).size()


## A beginning ([.., .., beginning]) laid out with its statistics moved to free
## their names.
func _lay_mended(start: Array) -> void:
	_quick = true
	_layout_from(start[2])
	_quick = false
	if _label_faults > 0:
		_mend(MEND_MOST)
	_name_policies()


## The policies' names given back round the statistics' held, in the areas with room.
func _name_policies() -> void:
	if _label_faults > 0:
		return
	var laid := _places_now()
	var quiet := _quiet.duplicate()
	_quiet = {}
	_place_labels(true)
	if _label_faults > 0:
		_restore(laid)
		_quiet = quiet
		_label_faults = 0
		_hard = []


## How many clear beginnings short of room for a flag are looked at (_lay_out).
const TIGHT_MOST := 3


## How many of the statistics with figures at rest (those whose names give way last)
## would leave a name at fault were a situation to flag them, one at a time. The layout does not
## know the month's flags, so that where the nodes stand never depends on them.
func _flags_short() -> int:
	var laid := _places_now()
	var quiet := _quiet.duplicate()
	var short := 0
	for key in keys_of_unordered("indicator"):
		if not nodes[key].get("figured", false):
			continue
		_try_flag = key
		_names_dropped = true
		_place_held()
		if _label_faults > 0:
			_restore(laid)
			_place_labels(true)
		if _label_faults > 0:
			_restore(laid)
			_place_labels(false)
		_names_dropped = false
		short += 1 if _label_faults > 0 else 0
		_restore(laid)
		_quiet = quiet.duplicate()
	_try_flag = ""
	_label_faults = 0
	_hard = []
	return short


## While a full rim is laid out, what is only drawn (the areas' arcs and bands, the groups' bands) is
## left until the nodes stand (layout).
var _draft := false
var _try_flag := ""  # the statistic taken as flagged (_flags_short)
var _quick := false  # a beginning of the rim only looked at (_lay_out)
var _mends_left := 0  # the work _mend may still do
var _crowded := false  # the rim's two rows left two discs too close (_layout_from)
var _flat_need: Array = []  # each area's least share of the statistics' ring above and below the groups (_allocate)
var _hard: Array = []  # the statistics whose names found no clear place (_place_labels_once)
var _release := {}  # names not held in placing the names again (_place_labels_once)
var _held := false  # names placed round those held, with no other way tried (_mend)
## How many beginnings of the rim are laid out in full and mended (_lay_out).
const MEND_STARTS := 2
## How much work _mend may do, in names placed again round those held (some 40 ms
## each; placing all again counts five), and how many places for each statistic are tried so.
const MEND_LOOK := 8  # at a beginning looked at (_lay_out)
const MEND_FAULTS := 8  # with this many names at fault at most
const MEND_MOST := 40  # at the best of them, where none is clear
const MEND_FULL := 12  # on a full rim, where names may give way instead
const MEND_AFRESH := 1
## The ways a statistic whose name has no clear place is moved to make one (_mend),
## in units: outwards and along the ring (_mend_places).
const MEND_OUT := [0.0, 10.0, -8.0, 18.0, 26.0, 34.0, 44.0]
const MEND_ALONG := [0.0, 10.0, -10.0, 18.0, -18.0, 28.0, -28.0]


## A statistic whose name finds no clear place (against the group ring, say, where a
## crowded rim leaves the statistics little room) is moved a little, out from the centre or along
## its ring, where its disc stands clear, and its name placed again round the others, held; the
## first move that leaves fewer faults is kept. Bounded: a few moves for each such statistic.
func _mend(most: int) -> void:
	_mends_left = most
	for once in 3:
		var bad := _names_at_fault() if _label_faults > 0 else []
		var mended := false
		for key in bad:
			# First its place is swapped with another statistic's, then it is moved a little.
			mended = _mend_by_swap(key) or _mend_by_move(key) or mended
			if _label_faults == 0 or _mends_left <= 0:
				return
		if not mended:
			return


## A statistic changes places with another of its area, a long name going where there is room for
## it: the first that leaves fewer names at fault. False when none does.
func _mend_by_swap(key: String) -> bool:
	var before := _standing_now()
	var area := area_named(area_of(key))
	for other in area.get("indicators", []).duplicate():
		if other == key or not nodes.has(other) or _mends_left <= 0:
			continue
		_swap_places(area, key, other)
		if not _disc_clear(key, nodes[key]["pos"]) or not _disc_clear(other, nodes[other]["pos"]):
			_swap_places(area, key, other)  # discs of other sizes: the swap does not fit
			continue
		_mends_left -= 5
		_place_held(false)
		if _label_faults < int(before[1]):
			return true
		_swap_places(area, key, other)
		_back_to(before)
	return false


## A statistic moved to the nearest place that leaves fewer names at fault. False when none does.
func _mend_by_move(key: String) -> bool:
	var before := _standing_now()
	var faults := _label_faults
	var clear := 0
	for p in _mend_places(nodes[key]["pos"]):
		if not _disc_clear(key, p):
			continue
		if _mends_left <= 0:
			return false
		_mends_left -= 1
		nodes[key]["pos"] = p
		_place_held()
		# The first place clear for the disc is tried with every name placed again
		# too (some five times the work).
		clear += 1
		if _label_faults >= faults and clear <= MEND_AFRESH:
			_mends_left -= 5
			_place_held(false)
		if _label_faults < faults:
			return true
		_back_to(before)
	return false


## Two statistics of an area change places (and places in its order).
func _swap_places(area: Dictionary, a: String, b: String) -> void:
	_trade(a, b)
	var stats: Array = area["indicators"]
	var i := stats.find(a)
	var j := stats.find(b)
	stats[i] = b
	stats[j] = a


## The places tried for a statistic at `home`, nearest first.
func _mend_places(home: Vector2) -> Array[Vector2]:
	var out := (home - _c).normalized()
	var along := Vector2(-out.y, out.x)
	var steps: Array = []
	for o in MEND_OUT:
		for a in MEND_ALONG:
			if o != 0.0 or a != 0.0:
				steps.append(Vector2(o, a))
	steps.sort_custom(func(x, y): return x.length() < y.length())
	var places: Array[Vector2] = []
	for step in steps:
		places.append(home + (out * step.x + along * step.y) * _unit)
	return places


## Two statistics whose discs stand too close (two rows of them on a short share)
## are set apart: one is moved, as _mend moves one, to the nearest place clear of every disc.
## False where two still stand too close.
func _part_statistics() -> bool:
	for once in 24 if _two_rows else 8:
		var pair := _stats_close()
		if pair.is_empty():
			return true
		var moved := false
		for key in [pair[1], pair[0]]:
			for p in _mend_places(nodes[key]["pos"]):
				if _disc_clear(key, p, false):
					nodes[key]["pos"] = p
					moved = true
					break
			if moved:
				break
		if not moved:
			return false
	return _stats_close().is_empty()


## Two statistics whose discs (with the room a click takes) stand too close, or [].
func _stats_close() -> Array:
	var keys: Array = keys_of_unordered("indicator")
	var at := PackedVector2Array()
	var reach := PackedFloat64Array()
	var r := PackedFloat64Array()
	for key in keys:
		at.append(nodes[key]["pos"])
		reach.append(node_reach(nodes[key]))
		r.append(nodes[key]["r"])
	return Array(RimFit.close(at, reach, r, Vector2(1.5, 8.5))).map(func(i: int) -> String: return keys[i])


## Whether a statistic's disc at `p` stands clear of every other node (with the room
## a click takes round each), of the group ring and inside the rim.
func _disc_clear(key: String, p: Vector2, ring := true) -> bool:
	var n: Dictionary = nodes[key]
	var reach := node_reach(n)
	for other in order:
		if other == key:
			continue
		var m: Dictionary = nodes[other]
		if m["kind"] in ["policy", "indicator"]:
			var d := p.distance_to(m["pos"])
			if d < reach + node_reach(m) + 4.0 * _unit or d < float(n["r"]) + float(m["r"]) + 10.0:
				return false
	if ring and _group_ring != null and _group_ring.encloses(p, _group_band / 2.0 + (ARC_OFFSET + ARC_WIDTH + 8.0) * _unit + reach):
		return false
	if _inner_ring != null and _outer_ring != null:
		var a := fposmod((p - _c).angle() + PI / 2.0, TAU)  # from the top, as Ring takes it
		var rim := _outer_ring.at(_outer_ring.fraction(a)).distance_to(_c)
		if p.distance_to(_c) > rim - (RADIUS[3] * 2.0 + 8.0) * _unit:
			return false
	return true


## The layout in one row with the first area beginning `turn` of a half turn before the top; false
## where one row will not hold the policies.
func _layout_from(turn: float) -> bool:
	_area_scale = {}
	_area_rows = {}
	_measure()
	var u := _unit
	var rim_room := 34.0 * u  # the area names outside the policies
	var outer := Ring.new(_c, size.x / 2.0 - rim_room - RADIUS[3] * u - 14.0 * u, size.y / 2.0 - rim_room - RADIUS[3] * u - 6.0 * u)
	if outer.length() < TWO_ROWS_BELOW * u * keys_of_unordered("policy").size():
		return false
	var gap := (RADIUS[3] * 2.0 + 44.0 + 12.0 * clampf(1.6 - _unit, 0.0, 1.0)) * u  # between the policy ring and the indicator ring (a little more on a small screen, for the labels)
	var middle := Ring.new(_c, outer.rx - gap * 1.1, outer.ry - gap)
	# A closer back row when groups need the room inside it.
	var stagger := (RADIUS[3] * (2.0 if keys_of_unordered("group").is_empty() else 1.5) + 10.0) * u
	var inner := Ring.new(_c, middle.rx - stagger * 1.2, middle.ry - stagger)
	# Each area's share of the outer ring: enough for its policies there and for its
	# indicators on the middle ring over the same angle (in one row or two), with a gap
	# between areas. A few passes settle it, since an angle covers less of the middle ring
	# at the top and bottom than at the sides.
	var area_gap := 22.0 * u
	_outer_ring = outer
	_inner_ring = inner
	_area_gap = area_gap
	var needs := _area_needs(area_gap)
	_flat_need = _flat_needs(area_gap)
	var start := outer.fraction(TAU - PI * turn) if areas.size() > 2 else 0.0
	_ring_start = start
	var shares := _allocate(needs[0], needs[1], start, outer, middle)
	# A board with more nodes than its rings hold draws them smaller, never
	# overlapping (down to two thirds of their size).
	var fits := outer.length() / _sum(shares)
	_node_scale = clampf(fits, 0.66, 1.0)
	# A rim far shorter than its policies need (1440x900: 0.46 of it, where the other
	# sizes played at have 0.62 to 0.66) set two discs 3 px apart and their hit circles over one
	# another (Fuel duty and Transport): there the discs are smaller still, never so small that
	# the least of them takes under 24 px with its margin (node_at).
	if fits < 0.55:
		_node_scale = clampf(0.66 * fits / 0.62, minf(8.0 / (RADIUS[1] * u * _small()), 0.66), 0.66)
	if fits < 1.0:
		shares = _short_shares(needs, start, outer, middle)
	_rim_ring = Ring.new(_c, outer.rx + RADIUS[3] * u + 16.0 * u, outer.ry + RADIUS[3] * u + 12.0 * u)
	_place_areas(shares, start, outer, middle, inner)
	_crowded = false
	if not _settle_row(outer):
		return false
	_finish_places(minf(inner.ry, middle.ry))
	return true


## What each area needs of the outer ring: [for its policies, for its statistics on the middle ring,
## for its name on the rim], each a list in the areas' order. Each area's "rows" is set to one.
func _area_needs(area_gap: float) -> Array:
	var u := _unit
	var name_font := Palette.display_turned(600, 2)
	var p_need := []
	var i_need := []
	var name_need := []
	for a in areas:
		var p := area_gap
		for key in a["policies"]:
			p += (2.0 * RADIUS[nodes[key]["tier"]] + 32.0) * u  # room for labels on a fuller rim
			if nodes[key]["tier"] == 3:  # a label at rest wants room beside its node too
				p += 26.0 * u
		var m := area_gap
		for key in a["indicators"]:
			m += (2.0 * RADIUS[nodes[key]["tier"]] + 20.0) * u
		var name_w := name_font.get_string_size(str(a["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(roundf(14.0 * u))).x
		name_need.append(name_w * 1.15 + area_gap)
		p_need.append(maxf(p, name_need[-1]))
		i_need.append(m)
		a["rows"] = 1
	return [p_need, i_need, name_need]


## Above and below the group ring the statistics' names stand side by side, over or
## under their nodes, in two staggered levels at most: an area there takes at least half the
## width of its statistics' names (down the sides they stack, and their discs set the need).
func _flat_needs(area_gap: float) -> Array:
	_mark_figured()
	var font := Palette.display(500)
	var needs := []
	for a in areas:
		var w := area_gap
		for key in a["indicators"]:
			var n: Dictionary = nodes[key]
			w += (minf(_name_wide(n, font), maxf(_text_w(font, str(n["label"]), node_label_size(n)), _figure_room(n) if n.get("figured", false) else 0.0)) + 8.0 * _unit) * 0.5
		needs.append(w)
	return needs


## The areas' shares of a rim shorter than they need (`needs`, _area_needs).
## An area's share of the rim follows its statistics as much as its
## policies, and a disc is never drawn under DISC_LEAST: an area whose share is shorter than
## its discs need at their size as drawn (with 1.5 px between gauges) asks for more, a few
## times, the room coming from areas with length to spare.
func _short_shares(needs: Array, start: float, outer: Ring, middle: Ring) -> Array:
	var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit
	var k := _small()
	var boost := []
	var least := []  # each area's length in px for its discs at the step they need
	for a in areas:
		boost.append(1.0)
		var px := _area_gap
		for key in a["policies"]:
			px += 2.0 * (maxf(RADIUS[nodes[key]["tier"]] * _unit * _node_scale * k, DISC_LEAST) + gauge) + 6.0  # 1.5 px between gauges, and the rim's curve
		least.append(px)
	var shares := []
	for attempt in 8:
		var floor_need := []
		for i in areas.size():
			floor_need.append(maxf(float(needs[0][i]) * float(boost[i]), float(needs[2][i])))
		shares = _allocate(floor_need, needs[1], start, outer, middle)
		var total := _sum(shares)
		var short := false
		for i in areas.size():
			var span: float = shares[i] / total * outer.length()
			if span < float(least[i]):
				boost[i] = float(boost[i]) * float(least[i]) / maxf(span, 1.0) * 1.03
				short = true
		if not short:
			break
	return shares


## Places each area's policies on the outer ring and its statistics on the middle one, and on the
## inner where they take two rows, by the areas' `shares` from `start`; and its name on the rim.
func _place_areas(shares: Array, start: float, outer: Ring, middle: Ring, inner: Ring) -> void:
	_clear_rim()
	var total := _sum(shares)
	var half_gap := _area_gap * 0.5
	var f := start
	for i in areas.size():
		var a: Dictionary = areas[i]
		var share: float = shares[i] / total
		var pad := half_gap / outer.length()
		a["pf0"] = f + pad
		a["pf1"] = f + share - pad
		_place_row(a["policies"], outer, f + pad, f + share - pad)
		var from := outer.angle(f)
		var to := outer.angle(f + share)
		a["from"] = from
		a["to"] = to
		var m0 := middle.fraction(from)
		var m1 := m0 + _span(middle, from, to)
		var mpad := half_gap / middle.length()
		if a["rows"] == 2:
			var front := []
			var back := []
			for k in a["indicators"].size():
				(front if k % 2 == 0 else back).append(a["indicators"][k])
			_place_row(front, middle, m0 + mpad, m1 - mpad)
			var i0 := inner.fraction(from)
			var i1 := i0 + _span(inner, from, to)
			var ipad := half_gap / inner.length()
			# The back row sits between the front row's nodes.
			var step := (i1 - i0 - 2.0 * ipad) / maxf(front.size(), 1)
			_place_row(back, inner, i0 + ipad + step * 0.5, i1 - ipad + (step * 0.5 if back.size() < front.size() else 0.0))
		else:
			_place_row(a["indicators"], middle, m0 + mpad, m1 - mpad)
		_name_area(a)
		f += share


func _clear_rim() -> void:
	_arcs.clear()
	_arc_ends.clear()
	_rim.clear()
	_rim_boxes.clear()


## An area's arc and name along the rim, from where it begins and ends.
func _name_area(a: Dictionary) -> void:
	var from := float(a["from"])
	var polar_share := fposmod(float(a["to"]) - from, TAU)
	_rim_name(a, _rim_ring, from + polar_share * 0.5, polar_share)


## The rest of a layout once the policies and statistics stand: the statistics set apart, the
## groups' ring, the centre, the names.
func _finish_places(least_ry: float) -> void:
	var u := _unit
	if not _part_statistics():
		_crowded = true
	# Interest groups on a ring round the centre; the centre itself. With groups
	# the medallion is smaller, so the groups have a band of their own.
	var group_keys := keys_of_unordered("group")  # the scenario's order (dictionaries keep it)
	var centre_r := clampf(least_ry * 0.62, 70.0 * u, 128.0 * u)
	_group_ring = null
	_families.clear()
	if not group_keys.is_empty():
		# The ring first, as large as the indicators allow; the medallion fills
		# what is inside it, leaving room for the families' names.
		_place_groups(group_keys)
		centre_r = clampf(_group_ring.rx - _group_band / 2.0 - 30.0 * u, maxf(58.0 * u, 64.0), 120.0 * u)
	nodes["centre"]["pos"] = _c
	nodes["centre"]["r"] = centre_r
	_step_aside()
	if _two_rows:
		_name_full()
	elif _quick:
		# A quick look at a beginning of the rim (_lay_out): the
		# statistics' names with only the policies' that matter now.
		_quiet = {}
		for a in areas:
			_quiet[str(a["name"])] = true
		_place_labels_once(false)
		_label_faults += _name_faults().size()
	else:
		_place_labels()
	if _link_key != "":
		_tessellate()
	queue_layers()


## Each area's share of the outer ring (in its length's terms): its policies' need, or more
## for its indicators to stand over the same angle in one row or two (each area's "rows" set).
## A few passes settle it, since an angle covers less of the middle ring at the top and bottom
## than at the sides.
func _allocate(p_need: Array, i_need: Array, start: float, outer: Ring, middle: Ring) -> Array:
	var shares := []
	for i in areas.size():
		shares.append(maxf(p_need[i], i_need[i] * outer.length() / middle.length()))
	for attempt in 6:
		var total := _sum(shares)
		var f := start
		var short := false
		for i in areas.size():
			var share: float = shares[i] / total
			var span := _span(middle, outer.angle(f), outer.angle(f + share)) * middle.length()
			# A second row only down the sides; above and below the group ring
			# there is height for one, so an area there takes more of the rim instead.
			var side := absf(sin(outer.angle(f + share / 2.0))) > 0.8 or groups.is_empty()
			var rows := 1 if i_need[i] <= span or not side else 2
			areas[i]["rows"] = rows
			var wanted: float = i_need[i] / rows
			if not side and i < _flat_need.size():
				wanted = maxf(wanted, float(_flat_need[i]))
			if wanted > span * 1.001:
				shares[i] *= wanted / span
				short = true
			f += share
		if not short:
			break
	return shares


## The board's unit and centre for its size.
func _measure() -> void:
	_unit = clampf(minf(size.x / 1.55, size.y) / 800.0, 0.72, 2.2)
	_c = size / 2.0 + Vector2(0, 6.0 * _unit)


## How much smaller a disc is drawn on a small screen.
func _small() -> float:
	return clampf(0.75 + 0.2 * _unit, 0.9, 1.0)


## How wide a node's name is, on two lines where it takes them, or its figure where that is wider.
func _name_wide(n: Dictionary, font: Font) -> float:
	var px := node_label_size(n)
	var text := str(n["label"])
	var split := _wrapped(text, font, px)
	var wide := _lines_w(font, split, px) if split.size() == 2 else _text_w(font, text, px)
	return maxf(wide, _figure_room(n)) if n.get("figured", false) else wide


## How far round a ring the polar angles `from` to `to` (clockwise) reach, as a fraction.
func _span(ring: Ring, from: float, to: float) -> float:
	var s := fposmod(ring.fraction(to) - ring.fraction(from), 1.0)
	return s if s > 1e-6 else 1.0  # the whole way round


func keys_of_unordered(kind: String) -> Array:
	return nodes.keys().filter(func(k): return nodes[k]["kind"] == kind)


## A rim in one row with two discs nearer than their gauges and 1 px,
## or the 4 px round each a click takes: the area (or the two areas) where they stand draw their
## discs a little smaller, never under DISC_LEAST (`_area_scale`); an area that still has not the
## room takes its policies in two rows of its own (`_area_rows`, _place_zigzag), the others
## keeping one. False when even that does not fit (the whole rim then takes two rows).
func _settle_row(ring: Ring) -> bool:
	for attempt in 80:
		if rows_short() >= 0.0:
			return true
		var moved := false
		for key in _short_pair:
			var name := str(nodes[key].get("area", ""))
			var least: float = DISC_LEAST / (RADIUS[int(nodes[key]["tier"])] * _unit * _node_scale * _small())
			var now := float(_area_scale.get(name, 1.0))
			if not _area_rows.has(name) and now * 0.96 >= least:
				_area_scale[name] = now * 0.96
				moved = true
		if not moved:
			for key in _short_pair:
				var name := str(nodes[key].get("area", ""))
				if not _area_rows.has(name):
					_area_rows[name] = true
					moved = true
					break
		if not moved:
			return false
		for a in areas:
			if a.has("pf0"):
				_place_row(a["policies"], ring, a["pf0"], a["pf1"])
	return rows_short() >= 0.0


var _area_rows := {}  # the areas of a rim in one row that take two rows of their own


## An area's policies in two rows of their own on a rim in one row, by turns a little
## outside and a little inside the ring, each disc as large as the step along the rim allows.
func _place_zigzag(keys: Array, ring: Ring, f0: float, f1: float) -> void:
	var n := keys.size()
	if n == 0:
		return
	var k := _small()
	var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit
	var step := (f1 - f0) * ring.length() / n
	var most := maxf(minf(step - gauge - 1.5, step - 4.5), DISC_LEAST)
	for i in n:
		var node: Dictionary = nodes[keys[i]]
		node["r"] = clampf(RADIUS[node["tier"]] * _unit * _node_scale * k, DISC_LEAST, most)
	var reach := most + gauge
	var half := maxf(sqrt(maxf(pow(2.0 * reach + 4.0, 2.0) - pow(0.85 * step, 2.0), 0.0)), 1.25 * reach) / 2.0
	# The outer row reaches out to 10 px short of the areas' names' line (set RADIUS[3] and 12 px
	# out, _layout_from), clear of their letters; the inner row takes the rest of the depth.
	var out := minf(half, maxf(RADIUS[3] * _unit + 2.0 * _unit - reach, 0.0))
	for i in n:
		var node: Dictionary = nodes[keys[i]]
		node["ring_f"] = f0 + (f1 - f0) * (float(i) + 0.5) / float(n)
		node["rim_row"] = i % 2
		node["pos"] = ring.offset_at(node["ring_f"], out if i % 2 == 0 else out - 2.0 * half)


var _area_scale := {}  # area name -> how much smaller its policies are drawn (_settle_row)


var _short_pair: Array = []  # the two policies nearest each other when rows_short last looked


## The least room to spare between two policies near each other on the rim, in px
## (under nought: too near).
func rows_short() -> float:
	var keys := _along_rim()
	var count := keys.size()
	var at := PackedVector2Array()
	var reach := PackedFloat32Array()
	var r := PackedFloat32Array()
	for key in keys:
		var n: Dictionary = nodes[key]
		at.append(n["pos"])
		reach.append(node_reach(n) + 0.75)
		r.append(float(n["r"]) + 4.25)
	var least := INF
	for i in count:
		for k in range(1, mini(4, count)):
			var j := (i + k) % count
			var short := at[i].distance_to(at[j]) - maxf(reach[i] + reach[j], r[i] + r[j])
			if short < least:
				least = short
				_short_pair = [keys[i], keys[j]]
	return least


## The policies in their order along the rim, from where the first area begins.
func _along_rim() -> Array:
	var keys: Array = keys_of_unordered("policy")
	var by_place: Array = []
	for i in keys.size():
		by_place.append(Vector2(fposmod(float(nodes[keys[i]].get("ring_f", 0.0)) - _ring_start, 1.0), i))
	by_place.sort()
	return by_place.map(func(p): return keys[int(p.y)])


var _names_dropped := false  # policies' names left out for the statistics' (_place_labels)


func _place_row(keys: Array, ring: Ring, f0: float, f1: float) -> void:
	var n := keys.size()
	if n > 0 and nodes[keys[0]]["kind"] == "policy" and _area_rows.has(str(nodes[keys[0]].get("area", ""))):
		_place_zigzag(keys, ring, f0, f1)
		return
	for k in n:
		var node: Dictionary = nodes[keys[k]]
		node["ring_f"] = f0 + (f1 - f0) * (float(k) + 0.5) / float(n)
		node["pos"] = ring.at(node["ring_f"])
		node["r"] = RADIUS[node["tier"]] * _unit * _node_scale * _small()  # a little smaller on a small screen
		if node["kind"] == "policy":
			# Never under DISC_LEAST; a disc held at it stands that much further in, its
			# outer edge where it was, clear of the areas' names.
			var natural: float = node["r"] * float(_area_scale.get(str(node.get("area", "")), 1.0))
			node["r"] = maxf(natural, DISC_LEAST)
			if natural < DISC_LEAST:
				node["pos"] = ring.offset_at(node["ring_f"], natural - DISC_LEAST)
			node["rim_row"] = 0


# ---------------------------------------------------------------------------- a full rim

## A rim with too many policies for one row takes them in two rows side by side, and
## each policy keeps its name: the outer row's names stand outside it, the inner row's inside it.
## So what a policy needs of the rim is the room for its name: little down the sides, where
## names stack, and a name's width along the top and bottom. The areas share the rim by that, and it
## begins where they fit best. The ring is squarer than an ellipse, so the board's corners serve.
const CORNERS := 3.0
const FULL_STARTS := 24  # the beginnings round the rim that are weighed
const FULL_TRIES := 16  # and the best of them that are laid out
const FULL_STEPS := 180  # the places round the rim at which room is measured
## A policy's gauge stands nearer its disc on a full rim.
const FULL_GAUGE := 4.0
## An area holds its ends for this much of its statistics' need; the rest they find beside its own
## (RimFit.spread).
const STAT_SHARE := 0.5
var _middle_ring: Ring  # the statistics' outer row
var _stat_rings: Array = []
var _name_room := {}  # each area's name: how much of the rim it needs
## How much of the rim each node takes (RimFit, crates/godot/src/rim.rs), and the number each has there.
var _fit: RimFit
var _fit_at := {}
var _disc_step := 0.0  # the least of the ring's length between two policies of a full rim, in px
## How far apart its two rows stand where the policies are at their closest, and where they are far
## enough apart for one line but for their names (along the top and bottom).
var _rows_apart := 0.0
var _rows_least := 0.0
var _full_r := 0.0  # its middling disc


## How far from its disc a policy's gauge is drawn (its middle line).
func gauge_offset() -> float:
	return (FULL_GAUGE if _two_rows else GAUGE_OFFSET) * _unit


## Lays a full rim out; false where two discs still stand too close.
func _lay_full() -> bool:
	_two_rows = true
	_draft = true
	_quiet = {}
	_measure()
	_node_scale = 0.66
	_area_gap = 14.0 * _unit
	_mark_figured()
	_gone = {}
	await _full_rings()
	# First with every name; then, where no beginning has a place for each, with fewer and fewer.
	var wants: Array = CUTS.filter(func(share: float) -> bool: return share > _fit.share())
	if _fit.share() >= NAME_SHARE_LEAST:
		wants.push_front(0.0)
	var crowded: Array = []
	for closer in 4:
		var finds: Array = []  # the best of each: [score, beginning, room, the names that gave way, what each needs]
		for want in wants:
			var best: Array = []
			_wants_more = {}
			_hidden = {}
			_cut_names(want)
			_fit_all()
			var here: Array = []
			for start in _full_starts(CUT_TRIES if want > 0.0 or wants.size() == CUTS.size() + 1 else FULL_TRIES):
				await _breathe()
				_place_full(start[0], start[1])
				var score := float(_label_faults) + (1000.0 if _crowded else 0.0) + COVERED * _covered_names()
				if score == 0.0:
					await _name_more()
					return true
				if here.is_empty() or score < float(here[0]):
					here = [score, start[0], _unplaced()]
				if best.is_empty() or score + _gone.size() * 0.5 < float(best[0]):
					best = [score + _gone.size() * 0.5, start[0], start[1], _gone.duplicate(), {}]
			# The best of them once more, with more of the rim for each name that found no place.
			if float(here[0]) >= 1000.0:
				crowded = best
				continue
			for once in ROOM_TRIES:
				if (here[2] as Array).is_empty():
					break
				for key in here[2]:
					_wants_more[key] = float(_wants_more.get(key, 1.0)) * 1.35
					_fit.callv("change", [_fit_at[key]] + _fit_need(key))
				var room := _fit.room(here[1])
				await _breathe()
				_place_full(here[1], room)
				here[2] = _unplaced()
				if _crowded:
					break
				var covered := COVERED * _covered_names()
				if _label_faults == 0 and covered == 0.0:
					await _name_more()
					return true
				if _label_faults + covered + _gone.size() * 0.5 < float(best[0]):
					best = [_label_faults + covered + _gone.size() * 0.5, here[1], room, _gone.duplicate(), _wants_more.duplicate()]
			finds.append(best)
		if not finds.is_empty():
			finds.sort_custom(func(a, b): return a[0] < b[0])
			# The best is finished; where it leaves many without a name, the next is tried too.
			var first: int = await _finish_full(finds[0])
			if finds.size() > 1 and first < FINISH_WELL * (first + _unnamed()) and await _finish_full(finds[1]) < first:
				await _finish_full(finds[0])
			return true
		_gone = {}
		_disc_step *= 1.05  # the rim bends: its inner row wants a little more
		_fit_all()
	await _finish_full(crowded)
	return false


## The `most` beginnings of a full rim with the most room, the roomiest first: [the beginning, its room].
func _full_starts(most: int) -> Array:
	var starts: Array = []
	for i in FULL_STARTS:
		var at := float(i) / FULL_STARTS
		starts.append([at, _fit.room(at)])
	starts.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	return starts.slice(0, most)


## A full rim laid out as `find` has it, its statistics moved to free their names and the names
## settled; how many names of policies stand.
func _finish_full(find: Array) -> int:
	_gone = find[3].duplicate()
	_hidden = {}
	_wants_more = find[4]
	_fit_all()
	await _breathe()
	_place_full(find[1], find[2])
	_mend(MEND_FULL)
	_give_way()
	await _breathe()
	_settle_names(true)
	await _name_more()
	return _named.size()


## The areas' names that a box over the board (keep_clear), or a policy that stepped out from under
## it, covers part of.
func _covered_names() -> int:
	var out := 0
	if keep_clear.is_empty():
		return out
	var discs := keys_of_unordered("policy").map(func(k: String) -> Dictionary: return nodes[k])
	for a in areas:
		for i in range(int(a["rim_from"]), int(a["rim_to"])):
			var letter := _glyph_box(_rim[i])
			if keep_clear.any(func(box: Rect2) -> bool: return box.intersects(letter)) \
					or discs.any(func(n: Dictionary) -> bool: return _rect_circle(letter, n["pos"], float(n["r"]))):
				out += 1
				break
	return out


const COVERED := 20.0  # an area's name under a box counts as this many names without a place
const FINISH_WELL := 0.75  # of the policies named
const ROOM_TRIES := 6
var _wants_more := {}  # policies whose names found no place -> how much more of the rim they get


## The rings of a full rim, from the outside in: the areas' names, the policies' two rows (with
## room for a name either side), the statistics' two.
func _full_rings() -> void:
	var u := _unit
	var font := Palette.display(500)
	var line := 0.0
	var widths: Array = []
	var wide_of := {}
	for key in keys_of_unordered("policy") + keys_of_unordered("indicator"):
		await _breathe()  # each name is measured for the first time
		var n: Dictionary = nodes[key]
		var w := _name_wide(n, font)
		wide_of[key] = w
		if n["kind"] == "policy":
			widths.append(w)
			line = maxf(line, node_label_size(n) + 2.0)
	widths.sort()
	var wide: float = widths[int(widths.size() * 0.8)]
	var tall := 2.0 * line
	_full_r = maxf(RADIUS[2] * u * _node_scale * 0.8, DISC_LEAST)
	var reach := _full_r + gauge_offset() + GAUGE_WIDTH / 2.0 * u
	_disc_step = maxf(reach + 1.0, _full_r + 4.5)  # two of a row are two steps apart
	_rows_apart = sqrt(maxf(pow(2.0 * reach + 3.5, 2.0) - _disc_step * _disc_step, 0.0))
	_rows_least = 10.0 * u
	_rim_ring = Ring.new(_c, size.x / 2.0 - 14.0 * u, size.y / 2.0 - 14.0 * u, CORNERS)
	var rows := Vector2(_rows_apart, _rows_least) / 2.0
	var out := Vector2(wide, tall) + Vector2.ONE * (7.0 * u + 4.0 + reach) + rows
	_outer_ring = Ring.new(_c, _rim_ring.rx - out.x, _rim_ring.ry - out.y, CORNERS)
	var stat_r: float = RADIUS[2] * u * _node_scale
	var edge := Vector2(_outer_ring.rx, _outer_ring.ry) - Vector2.ONE * (reach + 4.0) - rows - Vector2(wide, tall)
	var hole := 160.0 * u  # the voter groups' ring
	_stat_rings.clear()
	for across in [0.85, 0.35]:
		_stat_rings.append(Ring.new(_c, lerpf(hole + stat_r, edge.x, across), maxf(hole + stat_r + 8.0 * u, edge.y - tall * 1.2 - stat_r - 8.0 * u), lerpf(2.2, CORNERS, across)))
	_middle_ring = _stat_rings[0]
	_inner_ring = _stat_rings[-1]
	for a in areas:
		var letters := _text_w(Palette.display_turned(600, 2), str(a["name"]).to_upper(), maxi(12, int(roundf(14.0 * u))))
		_name_room[a["name"]] = letters * 1.15 / _rim_ring.length()
	_fit_steps = {}
	_fit_wide = wide_of
	for kind in ["policy", "indicator"]:
		var ring := _outer_ring if kind == "policy" else _middle_ring
		var steps := PackedVector2Array()  # how far each step goes across and down
		var last := ring.at(0.0)
		for i in range(1, FULL_STEPS + 1):
			var p := ring.at(ring.fraction(_outer_ring.angle(float(i) / FULL_STEPS))) if i < FULL_STEPS else ring.at(0.0)
			steps.append((p - last).abs())
			last = p
		_fit_steps[kind] = steps
	_fit_all()


func _fit_all() -> void:
	_fit = RimFit.new()
	_fit.gap = _area_gap / _outer_ring.length()
	_fit.disc = _disc_step / _outer_ring.length()
	_fit.bare = _disc_step * GONE_ROOM
	_fit.stat_share = STAT_SHARE
	_fit_at = {}
	var count := 0
	for a in areas:
		for key in a["policies"] + a["indicators"]:
			_fit_at[key] = count
			_fit.callv("node", _fit_need(key))
			count += 1
		_fit.area(a["policies"].size(), a["indicators"].size(), _name_room[a["name"]])


var _fit_steps := {}  # policy or indicator -> how far each step round its ring goes across and down
var _fit_wide := {}  # node key -> how wide its name is


## What RimFit is told of a node: whether it is a policy, whether its name gave way (_gone), what
## its name needs where the ring runs across and where it runs down, and the ring's steps.
func _fit_need(key: String) -> Array:
	var policy: bool = nodes[key]["kind"] == "policy"
	var tall := 2.0 * (node_label_size(nodes[key]) + 2.0)
	var across := (float(_fit_wide[key]) + 9.0) * (0.55 if policy else 0.85)
	var stack := tall / 2.0 + (3.5 if policy else RADIUS[2] * _unit * _node_scale * 0.8)
	across *= float(_wants_more.get(key, 1.0))
	stack *= float(_wants_more.get(key, 1.0))
	if policy and not _start_set.is_empty() and not _start_set.has(key):
		across *= 0.5  # not in force: a place kept for its disc, its name to find its own
		stack = _disc_step
	return [policy, policy and _gone.has(key), across, stack, _fit_steps[nodes[key]["kind"]]]


## How much of the rim a policy without a name takes, in discs side by side.
const GONE_ROOM := 1.15


## Where the rim has not the room for every name, some give way before anything is placed: one
## by one from the area that names the most, its last in order first (keeps_before), until the
## rest have the room they need. So no area gives up more than its fuller neighbours.
func _cut_names(want: float) -> void:
	var left := {}  # area name -> its policies named, the first to go last
	for a in areas:
		var keys: Array = (a["policies"] as Array).filter(func(k: String) -> bool: return _start_set.is_empty() or _start_set.has(k))
		keys = keys.filter(func(k: String) -> bool: return not _gone.has(k))
		keys.sort_custom(keeps_before)
		left[a["name"]] = keys
	while _fit.share() < want:
		var most: Array = []
		for name in left:
			if left[name].size() > most.size():
				most = left[name]
		if most.size() <= 1:
			return
		var key: String = most.pop_back()
		_gone[key] = true
		_fit.callv("change", [_fit_at[key]] + _fit_need(key))


## The share of their need (RimFit.share) from which every name is tried on a full rim, and the
## shares given one after another to the names left where some give way.
const NAME_SHARE_LEAST := 0.95
const CUTS := [0.95, 1.05, 1.15]
const CUT_TRIES := 4


## The nodes' numbers in RimFit.
func _fit_keys(keys: Array) -> PackedInt32Array:
	return PackedInt32Array(keys.map(func(k: String) -> int: return _fit_at[k]))


## An area's policies in their order along a full rim: as the scenario has them, but with those
## without a name spread evenly among the others, so that the names stand evenly spaced.
func _mixed(keys: Array) -> Array:
	var bare: Array = keys.filter(func(k: String) -> bool: return _gone.has(k))
	if bare.is_empty():
		return keys
	var out: Array = keys.filter(func(k: String) -> bool: return not _gone.has(k))
	var named := out.size()
	for i in range(bare.size() - 1, -1, -1):
		out.insert(int(roundf((i + 0.5) * named / bare.size())), bare[i])
	return out


## The nodes of a full rim that begins at `start`, with `room` for each, and their names.
func _place_full(start: float, room: float) -> void:
	var u := _unit
	_ring_start = start
	var row := 0
	var gap := _fit.gap / 2.0
	var ends := _fit.ends(start, room)
	var stats: Array = []
	var at_stat := PackedFloat64Array()
	for i in areas.size():
		var a: Dictionary = areas[i]
		var from := ends[2 * i]
		var to := ends[2 * i + 1]
		a["from"] = _outer_ring.angle(from - gap)
		a["to"] = _outer_ring.angle(to + gap)
		var along_rim := _mixed(a["policies"])
		var numbers := _fit_keys(along_rim)
		var places := _fit.row_places(numbers, from, to, room)
		var one := _fit.row_end(numbers, from, maxf(room, 0.9), 2.0) <= to  # room for their names in one row
		for k in places.size():
			var n: Dictionary = nodes[along_rim[k]]
			n["ring_f"] = fposmod(places[k], 1.0)
			n["rim_row"] = 0 if one else row
			row = 1 - row
			var at := _outer_ring.at(places[k])
			var along := _outer_ring.at(places[k] + 0.002) - _outer_ring.at(places[k] - 0.002)
			var step := 1.0  # to the nearer of its neighbours
			for j in [k - 1, k + 1]:
				if j >= 0 and j < places.size():
					step = minf(step, absf(places[j] - places[k]))
			step *= _outer_ring.length() * 0.95
			var apart := clampf(sqrt(maxf(_rows_apart * _rows_apart + _disc_step * _disc_step - step * step, 0.0)), _rows_least, _rows_apart)
			n["pos"] = at + Vector2(along.y, -along.x).normalized() * (0.0 if one else apart * (0.5 - n["rim_row"]))
			n["r"] = clampf(RADIUS[n["tier"]] * u * _node_scale * 0.85, DISC_LEAST, _full_r * (1.6 if one else 1.0))
		stats.append_array(a["indicators"])
		at_stat.append_array(_fit.row_places(_fit_keys(a["indicators"]), from, to, room * STAT_SHARE))
	at_stat = _fit.spread(_fit_keys(stats), at_stat)
	for k in stats.size():
		var n: Dictionary = nodes[stats[k]]
		var angle := _outer_ring.angle(at_stat[k])
		var ring: Ring = _stat_rings[k % _stat_rings.size()]
		n["ring_f"] = ring.fraction(angle)
		n["pos"] = ring.at(n["ring_f"])
		n["r"] = maxf(RADIUS[n["tier"]] * u * _node_scale * _small() * 0.8, DISC_LEAST)
	_set_rim()
	_crowded = rows_short() < 0.0
	_finish_places(_inner_ring.ry)


## A policy under a box over the board (keep_clear) steps to the nearest place beside it
## that is clear of the other discs. No other disc moves.
func _step_aside() -> void:
	if keep_clear.is_empty():
		return
	var discs := keys_of_unordered("policy") + keys_of_unordered("indicator")
	var at := PackedVector2Array(discs.map(func(k: String) -> Vector2: return nodes[k]["pos"]))
	var reaches := PackedFloat64Array(discs.map(func(k: String) -> float: return node_reach(nodes[k])))
	var inside := Rect2(Vector2.ZERO, size)
	for i in discs.size():  # the policies come first
		if nodes[discs[i]]["kind"] != "policy":
			break
		var reach := reaches[i] + 3.0
		for box: Rect2 in keep_clear:
			var out := box.grow(reach)
			if out.has_point(at[i]):
				at[i] = NamePlacer.beside(i, reach, out, inside.grow(-reach), at, reaches)
				nodes[discs[i]]["pos"] = at[i]


## The names of a full rim: every statistic's, and every policy's but those that gave way.
func _name_full(keep := false) -> void:
	_quiet = {}
	_place_labels_once(keep)
	if keep:
		_settle_names()
	_label_faults += _name_faults().size() + _unplaced().size()


## Whether policy `a`'s name keeps its place at rest before `b`'s: the one with more money a
## year; where neither has any, the one with more effect (its size on the board, then how many
## statistics it moves).
func keeps_before(a: String, b: String) -> bool:
	var na: Dictionary = nodes[a]
	var nb: Dictionary = nodes[b]
	if taboo.has(a) != taboo.has(b):
		return taboo.has(a)
	for field in ["money", "tier"]:
		var va := float(na.get(field, 0.0))
		var vb := float(nb.get(field, 0.0))
		if va != vb:
			return va > vb
	var ma := (na.get("moves", PackedStringArray()) as PackedStringArray).size()
	var mb := (nb.get("moves", PackedStringArray()) as PackedStringArray).size()
	return ma > mb if ma != mb else a < b


## The policies whose names should stand at rest and found no clear place, the first in order first.
func _unplaced() -> Array:
	var out: Array = keys_of_unordered("policy").filter(func(k: String) -> bool: return not nodes[k].get("rest", false) and named_at_rest(k))
	out.sort_custom(func(a: String, b: String) -> bool:
		var pa := _pressing(a)
		return pa if pa != _pressing(b) else keeps_before(a, b))
	return out


## Whether a policy's name stands whatever the order: it matters now, and the layout is done.
func _pressing(key: String) -> bool:
	return not _plain and matters_now(key)


## The policies of an area named at rest that may give way, the first to go last.
func _yielding(name: String) -> Array:
	var out: Array = (area_named(name).get("policies", []) as Array).filter(func(k: String) -> bool:
		return nodes.has(k) and nodes[k].get("rest", false) and not _pressing(k))
	out.sort_custom(keeps_before)
	return out


## Where a policy's name found no clear place, the last in its area's order gives way for it, as
## long as one comes after it; else it gives way itself. One that matters now is never the one to
## go: a statistic's name beside it goes, or its area's last, or the next area's.
func _settle_names(laying := false) -> void:
	var tried := {}  # those that found no other place on the rim
	for once in SETTLE_MOST:
		var missing := _unplaced()
		if missing.is_empty():
			return
		var asked := {}
		for key in missing:
			var name := area_of(key)
			if asked.has(name):
				continue
			asked[name] = true
			if laying and not tried.has(key):
				tried[key] = true
				if _change_places(key):
					continue
			if _pressing(key) and not tried.has(key):
				tried[key] = true
				if _free_by_statistic(key):
					continue
			var after := _yielding(name)
			if not after.is_empty() and (_pressing(key) or keeps_before(key, after[-1])):
				_gone[after[-1]] = true
			elif not _pressing(key):
				_gone[key] = true
			else:
				var at: Vector2 = nodes[key]["pos"]
				var near: Array = _named.keys().filter(func(k: String) -> bool: return nodes[k].get("rest", false) and not _pressing(k))
				near.sort_custom(func(a: String, b: String) -> bool: return at.distance_to(nodes[a]["pos"]) < at.distance_to(nodes[b]["pos"]))
				if near.is_empty() or at.distance_to(nodes[near[0]]["pos"]) > 160.0 * _unit:
					continue
				_gone[_yielding(area_of(near[0]))[-1]] = true
		_place_held()


## How many times names give way for others at most.
const SETTLE_MOST := 40


## Whether a policy whose name finds no place has one where another of its area stands, one
## without a name: the two then change places on the rim.
func _change_places(key: String) -> bool:
	var at: Vector2 = nodes[key]["pos"]
	var others: Array = (area_named(area_of(key))["policies"] as Array).filter(func(k: String) -> bool: return k != key)
	others.sort_custom(func(a: String, b: String) -> bool:
		if _gone.has(a) != _gone.has(b):
			return _gone.has(a)
		return at.distance_to(nodes[a]["pos"]) < at.distance_to(nodes[b]["pos"]))
	var missing := _unplaced().size()
	var faults := _name_faults().size()
	var before := _places_now()
	for other in others.slice(0, PLACES_TRIED):
		_trade(key, other)
		_place_held()
		if nodes[key].get("rest", false) and _unplaced().size() < missing and _label_faults <= faults and rows_short() >= 0.0:
			return true
		_trade(key, other)
		_restore(before)
	return false


const PLACES_TRIED := 4


## Two nodes change places on their ring.
func _trade(a: String, b: String) -> void:
	for field in ["pos", "ring_f", "rim_row"]:
		if nodes[a].has(field) and nodes[b].has(field):
			var was: Variant = nodes[a][field]
			nodes[a][field] = nodes[b][field]
			nodes[b][field] = was


## Whether the name of a policy that matters now finds a place once the statistics' names near it
## that matter less give way, one more at a time (which they then do).
func _free_by_statistic(key: String) -> bool:
	var before := _places_now()
	var faults := _label_faults
	var gave: Array = []
	for other in _lesser_near(key):
		_hidden[other] = true
		gave.append(other)
		_place_held()
		if nodes[key].get("rest", false) and _label_faults <= faults:
			return true
	for other in gave:
		_hidden.erase(other)
	_restore(before)
	_label_faults = faults
	return false


## Names that gave way are given back where there is room for them after all, in each area's
## order, up to the first that finds none.
func _name_more() -> void:
	if _gone.is_empty():
		return
	_place_held()
	_label_faults += _unplaced().size()
	for a in areas:
		var back: Array = (a["policies"] as Array).filter(func(k: String) -> bool: return _gone.has(k))
		back.sort_custom(keeps_before)
		var moved := 0
		for key in back:
			await _breathe()
			var before := _standing_now()
			var faults := _label_faults
			_gone.erase(key)
			_place_held()
			_label_faults += _unplaced().size()
			if _label_faults <= faults and nodes[key].get("rest", false):
				continue
			if moved < MOVED_MOST and _change_places(key):
				moved += 1
				_label_faults += _unplaced().size()
				if _label_faults <= faults:
					continue
			_gone[key] = true
			_back_to(before)
			break


const MOVED_MOST := 2  # policies of an area moved along the rim to be named


## The order held once every name is placed: where a policy's name is left out, so is every
## name of its area that comes after it and does not matter now.
func _hold_order() -> void:
	for a in areas:
		var first := ""
		for key in a["policies"]:
			if nodes.has(key) and (_start_set.is_empty() or _start_set.has(key)) and not nodes[key].get("rest", false) \
					and (first == "" or keeps_before(key, first)):
				first = key
		if first == "":
			continue
		for key in _yielding(str(a["name"])):
			if keeps_before(first, key):
				_drop_name(nodes[key])
				_named.erase(key)


## The groups as one circle round the centre medallion, as large as the
## indicators allow (never smaller than its arcs need). Each family takes room for its
## number of groups, apart from the next by FAMILY_GAP; inside it each group's arc is its
## share of the family, never shorter than its pictogram needs. The first family is centred
## at the top; the families' names are set once, inside the circle.
func _place_groups(keys: Array) -> void:
	var u := _unit
	var band := RING_BAND * u
	_group_band = band
	var reach := ring_reach()  # from the middle line to the approval arc's outer edge
	var families := _by_family(keys)
	var gaps := families.size() * FAMILY_GAP * u + (keys.size() - families.size()) * SEGMENT_GAP * u
	var free := INF  # the radius the indicators leave, to the ring's outer edge
	for key in keys_of_unordered("indicator"):
		free = minf(free, (nodes[key]["pos"] - _c).length() - nodes[key]["r"] - 8.0 * u)
	free = minf(free, minf(size.x, size.y) * 0.45 + reach)
	# More groups than the ring's free holds at full thickness (thirty on a small
	# screen): the band thins until every arc still takes its pictogram, never under two thirds.
	for attempt in 3:
		var fits := (TAU * (free - ring_reach_for(band)) - gaps) / (keys.size() * ARC_LEAST)
		if fits >= band or band <= RING_BAND * u * 0.67:
			break
		band = maxf(fits, RING_BAND * u * 0.67)
	_group_band = band
	reach = ring_reach_for(band)
	var need := (keys.size() * band * ARC_LEAST + gaps) / TAU
	var radius := maxf(free - reach, need)
	_group_ring = Ring.new(_c, radius, radius)
	var length := _group_ring.length()
	var usable := maxf(length - gaps, 1.0)
	var least := minf(band * ARC_LEAST, usable / keys.size())
	var text_ring := Ring.new(_c, radius - band / 2.0 - 11.0 * u, radius - band / 2.0 - 11.0 * u)
	var f := 0.0
	var names: Array = []  # [text, centre (fraction of the text ring), width (fraction)]
	var name_px := int(roundf(clampf(12.0 * u, 12.0, 17.0)))
	var name_font := Palette.display_turned(600, 2)
	for i in families.size():
		var members: Array = families[i][1]
		var room := usable * members.size() / keys.size()
		var lengths := share_lengths(members.map(func(k): return maxf(float(nodes[k].get("share_value", -1.0)), 0.0)), room, least)
		var span := room + (members.size() - 1) * SEGMENT_GAP * u
		if i == 0:
			f = -span / 2.0 / length
		var start := f
		for j in members.size():
			var n: Dictionary = nodes[members[j]]
			n["f0"] = f
			n["f1"] = f + lengths[j] / length
			n["seg_len"] = lengths[j]
			n["pos"] = _group_ring.at((n["f0"] + n["f1"]) / 2.0)
			n["r"] = band * 0.45
			if not _draft:
				_shape_group(n)
			f = n["f1"] + SEGMENT_GAP * u / length
		f -= SEGMENT_GAP * u / length
		var mid := (start + f) / 2.0
		var text := str(families[i][0]).to_upper()
		names.append([text, text_ring.fraction(_group_ring.angle(mid)), name_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x / text_ring.length()])
		f += FAMILY_GAP * u / length
	_name_families(names, text_ring, name_px)


## The groups in their families, in order: [name, [keys]].
func _by_family(keys: Array) -> Array:
	var out: Array = []
	for key in keys:
		var family := str(nodes[key]["family"])
		if out.is_empty() or out[-1][0] != family:
			out.append([family, []])
		out[-1][1].append(key)
	return out


## The families' names inside the ring (`names`: [text, centre, width], as fractions of `ring`),
## each once. A name longer than its family's arc takes room from
## its neighbours' where theirs are shorter: the names are pushed apart round the ring until
## none overlaps (when they cannot all fit, the last are left out).
func _name_families(names: Array, ring: Ring, size_px: int) -> void:
	var pad := 14.0 * _unit / ring.length()
	var total := 0.0
	for n in names:
		total += float(n[2]) + pad
	for attempt in 40:
		var moved := false
		for i in names.size():
			var a: Array = names[i]
			var b: Array = names[(i + 1) % names.size()]
			var gap := fposmod(float(b[1]) - float(a[1]), 1.0)
			var want := (float(a[2]) + float(b[2])) / 2.0 + pad
			if gap < want and names.size() > 1:
				var push := (want - gap) / 2.0 + 1e-5
				a[1] = fposmod(float(a[1]) - push, 1.0)
				b[1] = fposmod(float(b[1]) + push, 1.0)
				moved = true
		if not moved:
			break
	for n in names:
		if total <= 1.0:
			_curved_text(n[0], ring, n[1], INF, size_px, _families)


## How far the group ring reaches out from its middle line: the band and the approval arc.
func ring_reach() -> float:
	return ring_reach_for(_group_band if _group_band > 0.0 else RING_BAND * _unit)


func ring_reach_for(band: float) -> float:
	return band / 2.0 + (ARC_OFFSET + ARC_WIDTH) * _unit


## Lengths in proportion to `shares` that add up to `room`, none under `least`
## (those below it take it, the rest share what is left by share); equal when no share is
## known.
static func share_lengths(shares: Array, room: float, least: float) -> Array:
	var count := shares.size()
	var total := 0.0
	for s in shares:
		total += float(s)
	if total <= 0.0:
		var even := []
		even.resize(count)
		even.fill(room / count)
		return even
	var fixed := {}
	var out := []
	out.resize(count)
	for attempt in count + 1:
		var left := room - least * fixed.size()
		var weight := 0.0
		for i in count:
			if not fixed.has(i):
				weight += float(shares[i])
		var changed := false
		for i in count:
			out[i] = least if fixed.has(i) else (left * float(shares[i]) / weight if weight > 0.0 else left / (count - fixed.size()))
			if not fixed.has(i) and out[i] < least:
				fixed[i] = true
				changed = true
		if not changed:
			break
	return out


## What a group is drawn by: the band of its arc and the track of its approval.
func _shape_group(n: Dictionary) -> void:
	n["band_poly"] = _band(_group_ring, n["f0"], n["f1"], _group_band / 2.0, -_group_band / 2.0)
	n["track"] = _group_ring.path(n["f0"], n["f1"], _group_band / 2.0 + (ARC_OFFSET + ARC_WIDTH / 2.0) * _unit, 3.0)


## The band along a ring from fraction `f0` to `f1`, from `outside` pixels out to `inside`.
static func _band(ring: Ring, f0: float, f1: float, outside: float, inside: float) -> PackedVector2Array:
	var back := ring.path(f0, f1, inside, 4.0)
	back.reverse()
	return ring.path(f0, f1, outside, 4.0) + back


## For the board check: what is wrong with the group ring, as text: a group's arc
## running into the next, shorter than its pictogram needs, or out of the families' order.
func ring_problems() -> PackedStringArray:
	var out := PackedStringArray()
	var keys := keys_of("group")
	if keys.is_empty():
		return out
	var seen: Array = []
	for i in keys.size():
		var n: Dictionary = nodes[keys[i]]
		if seen.is_empty() or seen[-1] != n["family"]:
			if seen.has(n["family"]):
				out.append("%s out of its family" % keys[i])
			seen.append(n["family"])
		if float(n["seg_len"]) < _group_band * 0.9:
			out.append("%s is %.0f px long" % [keys[i], n["seg_len"]])
		var next: Dictionary = nodes[keys[(i + 1) % keys.size()]]
		var next_f0: float = float(next["f0"]) + (1.0 if i == keys.size() - 1 else 0.0)
		if float(n["f1"]) > next_f0 + 1e-9:
			out.append("%s runs into %s" % [keys[i], keys[(i + 1) % keys.size()]])
	return out


## Sets an area's name along the rim, centred on its sector, upright everywhere: letters
## run clockwise over the top half and anticlockwise along the bottom.
## Always the area's whole name, as Add policy and the popups say it: at the rim's
## size where it fits its arc, else smaller (never under 12 pixels), else on two lines, the
## second set outside the first's (the rim's outer side has the room; inside are the policies).
## An area the board named itself
## (`unnamed`: an automatic board's levers with no group) has only its arc.
func _rim_name(a: Dictionary, ring: Ring, middle: float, share: float) -> void:
	var font := Palette.display_turned(600, 2)
	var size_px := maxi(12, int(roundf(14.0 * _unit)))
	var text := "" if a.get("unnamed", false) else str(a["name"]).to_upper()
	var f_mid := ring.fraction(middle)
	var per := 1.0 / ring.length()
	var room := _span(ring, middle - share * 0.5, middle + share * 0.5) * 0.92 / per  # in pixels
	var lines := PackedStringArray([text]) if text != "" else PackedStringArray()
	var width := _text_w(font, text, size_px) if text != "" else 0.0
	if width > room:
		var smaller := int(floorf(size_px * room / width))
		var split := wrap_label(text, font, size_px, 0.0) if smaller < 12 else PackedStringArray()
		if smaller >= 12 or split.size() < 2:
			size_px = maxi(12, smaller)
		else:
			lines = split
			var wide := _lines_w(font, split, size_px)
			size_px = clampi(int(floorf(size_px * room / wide)), 12, size_px)
		width = _lines_w(font, lines, size_px)
	a["rim_lines"] = lines  # for the checks
	var fa := ring.fraction(middle - share * 0.44)
	var fb := ring.fraction(middle + share * 0.44)
	if fb < fa:
		fb += 1.0
	# A name under the pledge tracker moves along its own arc until it is clear, with room for a count
	# after it: the count comes once the names stand, and the name does not move for it.
	if not lines.is_empty():
		var kept := _text_w(font, "00", size_px) + COUNT_GAP * _unit
		var to_whole := kept / 2.0 * per * (1.0 if cos(middle) > -0.05 else -1.0)
		f_mid = _clear_of_boxes(ring, f_mid + to_whole, width + kept, size_px * (1.6 if lines.size() == 2 else 0.5), size_px * 0.5, room / 0.92) - to_whole
		middle = ring.angle(f_mid)
	# The arc breaks behind the name, so no letter is struck through.
	var fm := f_mid if f_mid >= fa else f_mid + 1.0
	# Its count (_count_areas) stands after it, which is clockwise over the top half.
	var half := (width / 2.0 + 10.0 * _unit) * per if not lines.is_empty() else 0.0
	var count := int(a.get("count", 0)) if not lines.is_empty() else 0
	var after := (_text_w(font, str(count), size_px) + COUNT_GAP * _unit) * per if count > 0 else 0.0
	var clockwise := cos(ring.angle(f_mid)) > -0.05
	var early := 0.0 if clockwise else after
	var late := after if clockwise else 0.0
	for piece in [[fa, fm - half - early, 0], [fm + half + late, fb, 1]] if not _draft else []:
		if piece[1] - piece[0] <= per:
			continue
		var arc := PackedVector2Array()
		for i in 61:
			arc.append(ring.at(lerpf(piece[0], piece[1], i / 60.0)))
		_arcs.append(arc)
		_arc_ends.append(piece[2])  # which end of the area's arc gets a tick: 0 its start, 1 its end
	# The name is pressed to open the area: its letters (_rim, from rim_from to rim_to)
	# and the band they stand in, which takes the pointer and wears the chosen tint when it is open.
	a["rim_from"] = _rim.size()
	a.erase("band")
	if not lines.is_empty() and not _draft:
		var out_d := (float(size_px) * 1.1 if lines.size() == 2 else 0.0) + size_px * 0.5 + 5.0 * _unit
		var in_d := -(size_px * 0.5 + 5.0 * _unit)
		var f0 := f_mid - (width / 2.0 + 8.0 * _unit) * per - early
		var f1 := f_mid + (width / 2.0 + 8.0 * _unit) * per + late
		a["band"] = _band(ring, f0, f1, out_d, in_d)
		a["name_at"] = ring.offset_at(f_mid, (out_d + in_d) / 2.0)
	if lines.size() == 2:
		# Read top line first: over the top half the line further out is the upper one, along the
		# bottom the one nearer the centre; so the first line is outside there, the second here.
		var step := float(size_px) * 1.1
		var top := cos(ring.angle(f_mid)) > -0.05
		for k in 2:
			var out := step if (k == 0) == top else 0.0
			var line_ring := Ring.new(ring.c, ring.rx + out, ring.ry + out, ring.power) if out > 0.0 else ring
			_curved_text(lines[k], line_ring, line_ring.fraction(middle), INF, size_px, _rim)
	elif lines.size() == 1:
		_curved_text(lines[0], ring, f_mid, INF, size_px, _rim)
	a["rim_to"] = _rim.size()
	a["count_glyphs"] = _count_glyphs(a, count) if count > 0 else []


## The policies in force of an area.
func _in_force(a: Dictionary) -> int:
	return (a["policies"] as Array).filter(func(k: String) -> bool: return nodes.has(k) and (not available.has(k) or nodes[k].get("ghost", false))).size()


## The letters of the count set after an area's name, as _rim's: how many policies it holds.
func _count_glyphs(a: Dictionary, count: int) -> Array:
	var last := int(a.get("rim_to", 0)) - 1
	if last < int(a.get("rim_from", 0)) or last >= _rim.size():
		return []
	var g: Array = _rim[last]
	var font := Palette.display_turned(600, 2)
	var out: Array = []
	var along := Vector2.from_angle(g[2])
	var x := float(g[3]) / 2.0 + COUNT_GAP * _unit
	for ch in str(count):
		var w := _text_w(font, ch, g[4])
		out.append([ch, (g[1] as Vector2) + along * (x + w / 2.0), g[2], w, g[4]])
		x += w
	return out


const COUNT_GAP := 7.0


## Which areas hold more policies than they name at rest: those show how many they hold after
## their name on the rim.
func _count_areas() -> void:
	var changed := false
	for a in areas:
		var short: bool = (a["policies"] as Array).any(func(k: String) -> bool: return nodes.has(k) and not nodes[k].get("rest", false))
		var count := _in_force(a) if short and a.has("band") else 0
		if count != int(a.get("count", 0)):
			a["count"] = count
			changed = true
	if changed:
		_set_rim()


## Where a name (and its count) `width` wide, reaching `out` outside the ring and `inside` within it, stands
## clear of the boxes over the board (keep_clear): `f_mid`, or the nearest place in the area's `room`
## that is clear, or the one with the least of the name covered.
func _clear_of_boxes(ring: Ring, f_mid: float, width: float, out: float, inside: float, room: float) -> float:
	var per := 1.0 / ring.length()
	var best := f_mid
	var least := 1 << 30
	var moved := 0.0
	while moved <= maxf((room - width) / 2.0, 0.0):
		for side in [moved, -moved]:
			var covered := 0
			for i in 13:
				for d in [out, 0.0, -inside]:
					var point := ring.offset_at(f_mid + (side + (i / 12.0 - 0.5) * width) * per, d)
					if keep_clear.any(func(box: Rect2) -> bool: return box.has_point(point)):
						covered += 1
			if covered < least:
				least = covered
				best = f_mid + side * per
			if least == 0:
				return best
		moved += 4.0
	return best


## Letters set along a ring, centred at the fraction `f_mid` of the way round,
## upright everywhere (clockwise over the top half, anticlockwise along the bottom), each
## [glyph, position, angle, width, size] appended to `out`; nothing when wider than `room`
## pixels. Returns the width set.
func _curved_text(text: String, ring: Ring, f_mid: float, room: float, size_px: int, out: Array) -> float:
	var font := Palette.display_turned(600, 2)
	var width := _text_w(font, text, size_px)
	if width > room:
		return 0.0
	var per := 1.0 / ring.length()
	var top := cos(ring.angle(f_mid)) > -0.05
	var x := -width / 2.0
	for ch in text:
		var w := _text_w(font, ch, size_px)
		var along := (x + w / 2.0) * per
		var f := f_mid + along if top else f_mid - along
		var p := ring.at(f)
		var q := ring.at(f + per * (1.0 if top else -1.0))
		out.append([ch, p, (q - p).angle(), w, size_px])
		x += w
	return width


func _order_nodes() -> void:
	order = PackedStringArray()
	var counts := {}
	# The nodes in the order the board was built in, the policies brought in since the start last, so that
	# the same board is laid out the same way whatever came and went before.
	var held := nodes
	nodes = {}
	for since in [false, true]:
		for key: String in _built:
			if held.has(key) and since == (not _start_set.is_empty() and held[key]["kind"] == "policy" and not _start_set.has(key)):
				nodes[key] = held[key]
	nodes.merge(held)  # and any put on it since it was built
	for kind in ["centre", "group", "indicator", "policy"]:
		for key in nodes:
			if nodes[key]["kind"] == kind:
				order.append(key)
				counts[kind] = int(counts.get(kind, 0)) + 1
	# What the board is, for a screen reader, said again only when its nodes change.
	_summary = "The board: %s, %s, %s" % [_count(counts.get("policy", 0), "policy", "policies"),
		_count(counts.get("indicator", 0), "statistic", "statistics"), _count(counts.get("group", 0), "voter group", "voter groups")]
	if key_lit != "" and not nodes.has(key_lit):
		key_lit = ""
	_speak()


## The names placed, area by area as far as crowding forces. In an area
## in one row every policy's name stands at rest; an area where one of its policies' names cannot
## stand clear (`_name_faults`: board_check's rule, a name read as its own node's), or makes a
## statistic's name fail, falls quiet: its policies keep their discs and drop their names (those
## that matter now keep theirs), and the names are placed again. An area in two rows names only
## the policies that matter now.
func _place_labels(keep := false) -> void:
	if _two_rows:
		_name_full(keep)
		return
	if not keep:
		_quiet = {}  # names placed again round those kept keep the quiet areas too
	for attempt in 8:
		var stood := _named_now().hash()
		_place_labels_once(keep)  # names kept in every attempt (an area fallen quiet only loses its own)
		var more := false
		var faults := _name_faults()
		# An area where two of the names to stand found no clear place falls quiet too (one name
		# left out is only that name's).
		var missing := {}
		for key in keys_of_unordered("policy"):
			if named_at_rest(key) and not nodes[key].get("rest", false) and not _quiet.has(area_of(key)):
				missing[area_of(key)] = int(missing.get(area_of(key), 0)) + 1
				if int(missing[area_of(key)]) >= 2:
					faults[key] = [key]
		for key in faults:
			for culprit in faults[key]:
				var name := area_of(culprit)
				if name != "" and not _quiet.has(name):
					_quiet[name] = true
					more = true
		# A statistic's name still at fault with no policy to blame: the policies' names all give
		# way, once.
		if not more and faults.keys().any(func(k): return nodes[k]["kind"] == "indicator"):
			for a in areas:
				if not _quiet.has(str(a["name"])):
					_quiet[str(a["name"])] = true
					more = true
		# Too many names on leaders to read at a glance (board_check: one in five at most): the
		# area with most policies' names on leaders falls quiet.
		if not more:
			var led := 0
			var total := 0
			var by_area := {}
			for key in order:
				if nodes[key]["kind"] in ["policy", "indicator"]:
					total += 1
					if (nodes[key].get("leader", PackedVector2Array()) as PackedVector2Array).size() == 2:
						led += 1
						if nodes[key]["kind"] == "policy" and not _quiet.has(area_of(key)):
							by_area[area_of(key)] = int(by_area.get(area_of(key), 0)) + 1
			if led * 5 > total and not by_area.is_empty():
				var most: String = by_area.keys()[0]
				for name in by_area:
					if int(by_area[name]) > int(by_area[most]):
						most = name
				_quiet[most] = true
				more = true
		if not more:
			break
		# Names still at fault once the areas to blame fell quiet: every area falls
		# quiet (a crowded board tried area by area placed every name eight times, seconds).
		if attempt >= 1 or (not keep and _named_now().hash() == stood):
			for a in areas:
				_quiet[str(a["name"])] = true
			if not keep and _named_now().hash() == stood:
				break  # the same names stand: placed again they would find the same places
	# A statistic's name that still does not read as its own counts as a
	# fault in choosing where round the rim the areas begin (_lay_out), as one with no place does.
	_label_faults += _name_faults().size()


var _quiet := {}  # the areas whose policies' names do not stand at rest (_place_labels)


## The names shown at rest that do not read as their own node's, by board_check's rule
## (`label_faults` there: clear of its own node and near it, or on a short leader; every other
## node plainly further; clear of the other names): key -> the policies to blame, each a policy
## whose name is at fault or whose name or disc stands in a statistic's way.
func _name_faults() -> Dictionary:
	_read_names()
	var keys: Array = []
	var shown := PackedFloat64Array()
	shown.resize(order.size() * 13)
	shown.fill(0.0)
	var end := 0
	var gauge := _gauge_reach()  # as node_reach has it
	for key in order:
		var n: Dictionary = nodes[key]
		var forms: Array = _name_forms.get(key, [])
		var node := not forms.is_empty()
		var rect: Rect2 = n["label_rect"] if n.get("rest", false) and n["kind"] != "centre" else Rect2()
		if not node and rect.size == Vector2.ZERO:
			continue
		var at: Vector2 = n["pos"]
		keys.append(key)
		shown[end] = at.x
		shown[end + 1] = at.y
		shown[end + 2] = float(n["r"]) + (gauge if n["kind"] == "policy" else 0.0) if node else -1.0
		shown[end + 3] = rect.position.x
		shown[end + 4] = rect.position.y
		shown[end + 5] = rect.size.x
		shown[end + 6] = rect.size.y
		shown[end + 7] = forms[2] if node else node_label_size(n)
		var l: PackedVector2Array = n["leader"] if node else PackedVector2Array()
		if l.size() == 2:
			shown[end + 8] = 1.0
			shown[end + 9] = l[0].x
			shown[end + 10] = l[0].y
			shown[end + 11] = l[1].x
			shown[end + 12] = l[1].y
		end += 13
	shown.resize(end)
	var found := NamePlacer.faults(_unit, shown)
	var out := {}
	for i in range(0, found.size(), 2):
		var key: String = keys[found[i]]
		if not out.has(key):
			out[key] = []
		for k in [key, keys[found[i + 1]]]:
			if nodes[k]["kind"] == "policy" and not (out[key] as Array).has(k):
				out[key].append(k)
	return out


## A name for every policy and statistic, each set where it belongs visibly to its
## own node. One rule for all of them (class Names, below): a name is tried all round its node,
## on one line and on two, against the node and a little off it; every place is scored and the
## best kept. A place is ruled out when another node is as near the name as its own, when the
## name would touch another node, another name, the group ring, the rim's lettering or the
## board's edge, or when it would stand over or under another name so that the two read as one;
## among the places left, the nearest to where a name is looked for wins (a policy's towards
## the centre, a statistic's away from it; the rim is outside). Where no place beside the node
## is clear, the name moves out and a leader line joins it to its node (node["leader"], drawn in
## muted ink). Every name is then tried again among its neighbours' until none moves. No name
## is dropped: one left in a place that was ruled out counts in `_label_faults`. Done when the
## board is laid out, never by the frame. Then the groups, each just outside its
## arc: all of them when every one fits, else none (each shows its own when pointed at).
func _place_labels_once(keep := false) -> void:
	var faults_before := _label_faults
	_label_faults = 0
	if size.x < 10.0 or size.y < 10.0:
		return
	_read_names()
	for key in nodes:
		if not _name_forms.has(key):
			nodes[key]["label_rect"] = Rect2()
			nodes[key]["rest"] = false
			nodes[key]["leader"] = PackedVector2Array()
	# Names of one rank in the order of their keys, so that a policy more or less on
	# the board does not change the order the others are placed in.
	var ranked: Array = []
	for i in _name_keys.size():
		ranked.append([-_label_rank(_name_keys[i]), i])
	ranked.sort()
	var keys: Array = ranked.map(func(r: Array) -> String: return _name_keys[r[1]])
	var names := _names_board()
	_add_names(names, keys, keep)
	names.place()
	var hard := _take_names(names, keys)
	# And where any name is left without a clear place (on a full board a name held
	# can keep another from the place it needs).
	_hard = hard
	if _held:
		return  # a statistic moved, the names round it held (_mend)
	if keep and (_label_faults > faults_before or _label_faults > 0):
		# First only the names near those left without a clear place are placed
		# afresh, the others held (all placed afresh, a crowded board's names found new faults).
		if _release.is_empty() and not hard.is_empty():
			for key in hard:
				for other in keys:
					if (nodes[other]["pos"] as Vector2).distance_to(nodes[key]["pos"]) < 140.0 * _unit:
						_release[other] = true
			_held = true  # no further way: what the names near them find stands
			_place_labels_once(true)
			_held = false
			_release = {}
			return
		_place_labels_once(false)  # held names left one without a clear place: all are placed afresh
		return
	# A statistic's name must stand; a policy's at rest may give way. Where a statistic
	# is left without a clear place and policies' names stand, all are placed again without them.
	# First only the areas of the policies named near it fall quiet.
	if _label_faults > 0 and not _named.is_empty() and not _names_dropped and not _two_rows:
		var hushed := false
		for key in hard:
			for other in _named:
				var name := area_of(other)
				if not _quiet.has(name) and (nodes[other]["pos"] as Vector2).distance_to(nodes[key]["pos"]) < 160.0 * _unit:
					_quiet[name] = true
					hushed = true
		if hushed:
			_place_labels_once(false)
			return
		_names_dropped = true
		_place_labels_once(false)
		_names_dropped = false


## What the names keep clear of beside the nodes and one another: the board's edge, the middle, the
## rim's lettering, the boxes over the board and the flags.
func _names_board() -> Names:
	var names := Names.new()
	names.unit = _unit
	names.board = size
	names.keep = _c
	if _group_ring != null:
		names.keep_r = _group_ring.rx + _group_band / 2.0 + (ARC_OFFSET + ARC_WIDTH + 3.0) * _unit
	elif nodes.has("centre"):
		names.keep_r = float(nodes["centre"]["r"]) + 4.0 * _unit
	if _rim_ring != null:
		names.rim = Vector2(_rim_ring.rx, _rim_ring.ry)
	if _rim_boxes.is_empty():
		for g in _rim:
			names.keep_off(_glyph_box(g).grow(3.0))
		_rim_boxes = names.letters.duplicate()
	else:
		names.letters = _rim_boxes.duplicate()
	# On a full rim: room for the chevron after each area's name, and for its count where some of its
	# policies have no name.
	for a in areas:
		if not _two_rows or int(a["rim_to"]) <= int(a["rim_from"]):
			continue
		var last: Array = _rim[int(a["rim_to"]) - 1]
		if (a["policies"] as Array).any(func(k: String) -> bool: return _gone.has(k)):
			for g in _count_glyphs(a, _in_force(a)):
				names.keep_off(_glyph_box(g).grow(3.0))
				last = g
		last = last.duplicate()
		last[1] += Vector2.from_angle(last[2]) * (float(last[3]) + 3.0 * _unit)
		names.keep_off(_glyph_box(last))
	for box in keep_clear:
		names.keep_off(box)
	for key in node_flags:
		if nodes.has(key) and not _plain:
			for i in (node_flags[key] as Array).size():
				names.keep_off(flag_box(nodes[key], i).grow(2.0))
	if _try_flag != "":
		names.keep_off(flag_box(nodes[_try_flag], 0).grow(2.0))
	return names


## Gives each of these nodes and its name to be placed; with `keep`, holds those that stood.
func _add_names(names: Names, keys: Array, keep: bool) -> void:
	var gauge := _gauge_reach()  # as node_reach has it
	names.expect(keys.size())
	for i in keys.size():
		var key: String = keys[i]
		var node: Dictionary = nodes[key]
		var policy: bool = node["kind"] == "policy"
		var at: Vector2 = node["pos"]
		var reach: float = node["r"] + (gauge if policy else 0.0)
		var forms: Array = _name_forms[key]
		if _hidden.has(key) or (policy and (_names_dropped or not named_at_rest(key))):
			# A policy whose name does not stand at rest is only in the way of the others'.
			# So is a statistic whose name gave way (_give_way).
			names.add(i, at, reach, 2.0 * _unit, 0, [], forms[2])
			continue
		var halves: Array = forms[1]
		if forms[3] > 0.0:
			node["figure_room"] = forms[3]
		# Where its name is looked for first: a policy's towards the centre, a statistic's away
		# from it; beside the node down the board's sides, over or under it elsewhere.
		var out := at - _c
		out = Vector2(out.x / maxf(size.x, 1.0), out.y / maxf(size.y, 1.0)).normalized()
		var way := Vector2(signf(out.x) if out.x != 0.0 else 1.0, 0.0) if absf(out.x) > 0.8 else Vector2(0.0, 1.0 if out.y > 0.0 else -1.0)
		if policy and not (_two_rows and int(node.get("rim_row", 0)) == 0):
			way = -way
		var quarter := 0 if way.x > 0.5 else (2 if way.x < -0.5 else (1 if way.y > 0.0 else 3))
		names.add(i, at, reach, (2.0 if policy else 4.0) * _unit, quarter * (Names.TURNS / 4), halves, forms[2])
		# With `keep`, each name that was set stays where it stood if its node has not
		# moved, its box is the same size and the place is still clear; only the others are placed.
		if keep and node.get("rest", false) and node.has("name_place") and not _release.has(key):
			var p: Array = node["name_place"]
			if (node["name_pos"] as Vector2).is_equal_approx(at) and int(p[3]) < halves.size() \
					and (halves[int(p[3])] as Vector2).is_equal_approx(node["name_half"]):
				names.hold(i, node["name_at"], p)


## Takes back where each name stands. The statistics whose names found no clear place.
func _take_names(names: Names, keys: Array) -> Array:
	var hard: Array = []
	_named = {}
	for i in keys.size():
		var node: Dictionary = nodes[keys[i]]
		var policy: bool = node["kind"] == "policy"
		var cost := names.cost(i)
		# A name with no clear place is not shown at rest (its disc shows it when pointed
		# at); only a statistic's name is always placed.
		if names.silent[i] == 1 or (policy and cost >= Names.HARD):
			_drop_name(node)
			continue
		if policy:
			_named[keys[i]] = true
		var rect := names.rect(i)
		var form := names.form(i)
		var c: Vector2 = node["pos"]
		node["label_rect"] = rect
		node["lines"] = _name_forms[keys[i]][0][form]
		node["rest"] = true
		node["leader"] = names.leader(i)
		node["name_place"] = [names.prior(i), names.level(i), 0, form]
		node["name_at"] = rect.get_center() - c
		node["name_pos"] = c
		node["name_half"] = rect.size / 2.0
		# Which side of its box the words stand against: the side by its node.
		node["align"] = -1 if rect.position.x >= c.x - 1.0 else (1 if rect.end.x <= c.x + 1.0 else 0)
		if cost >= Names.HARD:
			_label_faults += 1
			hard.append(keys[i])
	return hard


## What placing the names needs of each policy's and statistic's name, read once for a size of type
## and of node: [its lines on one line and on two, half the width and height of each, its size, the
## room for its figure or 0]; and their keys in order.
var _name_forms := {}
var _name_keys: Array = []
var _names_read := Vector3.ZERO  # the unit, the nodes' scale and _plain they were read at


func _read_names() -> void:
	var now := Vector3(_unit, _node_scale, 1.0 if _plain else 0.0)
	if now == _names_read and not _name_forms.is_empty():
		return
	_names_read = now
	_name_forms = {}
	_mark_figured()
	var font := Palette.display(500)
	for key in nodes:
		var node: Dictionary = nodes[key]
		if node["kind"] not in ["policy", "indicator"]:
			continue
		var size_px := node_label_size(node)
		var text := str(node["label"])
		var line := float(size_px) + 2.0
		var whole := _text_w(font, text, size_px)
		var split := _wrapped(text, font, size_px)
		var forms: Array = []
		var halves: Array = []
		# On one line unless it is very long; on two where that is narrower.
		if split.size() < 2 or whole <= 130.0 * _unit:
			forms.append(PackedStringArray([text]))
			halves.append(Vector2(whole, line) / 2.0)
		if split.size() == 2:
			forms.append(split)
			halves.append(Vector2(_lines_w(font, split, size_px), line * 2.0) / 2.0)
		# A figure under the name takes a row of the box, as wide as the room kept for it, which
		# depends only on the figure's shape (see _figure_room).
		var room := _figure_room(node) if node.get("figured", false) else 0.0
		if room > 0.0:
			for k in halves.size():
				halves[k] = Vector2(maxf(halves[k].x, room / 2.0), halves[k].y + (figure_size(node) + 2.0) / 2.0)
		_name_forms[key] = [forms, halves, size_px, room]
	_name_keys = _name_forms.keys()
	_name_keys.sort()


## A node left without its name at rest.
func _drop_name(node: Dictionary) -> void:
	for field in ["lines", "name_place", "name_at", "name_pos", "name_half", "align"]:
		node.erase(field)
	node["label_rect"] = Rect2()
	node["leader"] = PackedVector2Array()
	node["rest"] = false


## Whether a policy's name stands at rest. In an area in one row, every policy's,
## where the area has room for them (not `_quiet`); and wherever it matters now (`matters_now`). The
## rest show their names when pointed at, when the keys are on them, and in their area opened.
func named_at_rest(key: String) -> bool:
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty() or n["kind"] != "policy":
		return false
	if _two_rows:
		return (not _gone.has(key) and (_start_set.is_empty() or _start_set.has(key))) or _pressing(key)
	var area := area_of(key)
	if not _quiet.has(area) and _in_one_row(area):
		return true
	return _pressing(key)


## Whether an area's policies stand in one row (on a rim in two rows, an area with
## the room keeps one).
func _in_one_row(name: String) -> bool:
	var a := area_named(name)
	if a.is_empty():
		return false
	for key in a["policies"]:
		if nodes.has(key) and int(nodes[key].get("rim_row", 0)) != 0:
			return false
	return true


## Whether a policy matters now: a National Taboo's policy, a pledge's, one moved from
## where the game began or brought in since, one with a bill waiting, one a situation has flagged.
## While the layout places the nodes (`_plain`) none does, so where they stand never depends on
## the month it was laid out.
func matters_now(key: String) -> bool:
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty() or n["kind"] != "policy":
		return false
	return taboo.has(key) or pledged.has(key) or node_flags.has(key) or n.get("ghost", false) \
		or int(n.get("waiting", 0)) > 0 or not (n.get("away", {}) as Dictionary).is_empty() \
		or (not _start_set.is_empty() and not _start_set.has(key))


## The policies to name at rest now (key -> true).
func _named_now() -> Dictionary:
	var out := {}
	for key in nodes:
		if named_at_rest(key):
			out[key] = true
	return out


## The policies that matter now (key -> true).
func _pressing_now() -> Dictionary:
	var out := {}
	for key in nodes:
		if matters_now(key):
			out[key] = true
	return out


## The names placed again when the policies that matter now are no longer those that
## were (a few times a term: a law moved, a bill put, a situation begun).
var _named_for := {}


func _renamed() -> void:
	if _unplaceable() or _plain_names.is_empty():
		return
	if _pressing_now() == _named_for:
		return
	_relabel()
	queue_layers()


## Where a policy's name stands when it is pointed at but has no name at rest: towards
## the middle of the board, against its gauge (its tag then keeps clear of its node: `_tag_clear`).
func _hover_name(n: Dictionary) -> void:
	var font := Palette.display(500)
	var size_px := node_label_size(n)
	var text := str(n["label"])
	var whole := _text_w(font, text, size_px)
	var split := wrap_label(text, font, size_px, 0.0)
	var lines := PackedStringArray([text]) if split.size() < 2 or whole <= 130.0 * _unit else split
	var half := Vector2(_lines_w(font, lines, size_px), lines.size() * (size_px + 2.0)) / 2.0
	var dir := (_c - (n["pos"] as Vector2)).normalized()
	var d := node_reach(n) + 4.0 * _unit + absf(dir.x) * half.x + absf(dir.y) * half.y
	n["hover_rect"] = Rect2((n["pos"] as Vector2) + dir * d - half, half * 2.0)
	n["hover_lines"] = lines


## The box of a node's name as drawn now: its place at rest, else where it stands when
## pointed at; and its lines.
func name_rect(n: Dictionary) -> Rect2:
	var rect: Rect2 = n.get("label_rect", Rect2())
	return rect if rect.size != Vector2.ZERO else n.get("hover_rect", Rect2())


func name_lines(n: Dictionary) -> PackedStringArray:
	if (n.get("label_rect", Rect2()) as Rect2).size == Vector2.ZERO and n.has("hover_lines"):
		return n["hover_lines"]
	return n.get("lines", PackedStringArray([n["label"]]))


## The statistics whose figure stands under their name at rest: those of the largest
## size the board gives statistics, when there are no more than twelve of them.
func _mark_figured() -> void:
	var top := 0
	var count := 0
	for key in nodes:
		if nodes[key]["kind"] == "indicator":
			if int(nodes[key]["tier"]) > top:
				top = int(nodes[key]["tier"])
				count = 0
			if int(nodes[key]["tier"]) == top:
				count += 1
	for key in nodes:
		var n: Dictionary = nodes[key]
		n["figured"] = n["kind"] == "indicator" and int(n["tier"]) == top and count <= 12 and fmt != null


## The figure printed under a node's name at rest, or "" (for the checks).
func figure_of(key: String) -> String:
	var n: Dictionary = nodes.get(key, {})
	return str(n["value"]) if n.get("figured", false) and n.get("rest", false) else ""


## The size of a statistic's figure under its name.
func figure_size(n: Dictionary) -> int:
	return maxi(12, int(roundf(node_label_size(n) * 0.86)))


## The width kept for a statistic's figure: its own and one figure more (a large number
## has three figures, so "£998bn" grows to no more than "£1.01tn"), and never
## less than seven figures, so a figure that grows month by month seldom needs the names placed
## again.
## Measured with every digit taken as a nought, so the room changes only when the
## figure's shape does. While the layout places the nodes, the room is that of the game's
## first figure, so that where the nodes stand does not depend on the month it was laid out.
func _figure_room(n: Dictionary) -> float:
	var body := Palette.text(500)
	var px := figure_size(n)
	var least := _text_w(body, "0000000", px)
	var shape := _digits.sub(str(n.get("start_figure" if _plain else "value", "")), "0", true)
	return ceilf(maxf(_text_w(body, shape, px) + _text_w(body, "0", px), least))


## The placing of names (see _place_labels). Worked out by the engine's
## library (NamePlacer, crates/godot/src/names.rs, with what a place costs and why); here are
## the numbers it takes and gives back.
class Names:
	## What a place that is ruled out costs: the least bad is still found, and counted.
	const HARD := 1000.0
	## The ways round a node a name is tried.
	const TURNS := 16
	const IN := 15  # the numbers given for each node
	const OUT := 13  # and given back

	var unit := 1.0
	var board := Vector2.ZERO
	var keep := Vector2.ZERO  # the middle of the group ring (or the centre), and how far from it names keep
	var keep_r := 0.0
	var rim := Vector2.ZERO  # half the width and the height of the rim's ring, about the same middle
	var letters := PackedFloat64Array()  # the boxes of the rim's letters, and of what else names keep off
	var text_px := 12.0  # the largest text among the names
	var silent := PackedByteArray()  # a node with no name to place (`add` with no forms): only in the way
	var tried := 0  # how many places have been costed
	var _given := PackedFloat64Array()
	var _out := PackedFloat64Array()


	## How many nodes are to be added.
	func expect(count: int) -> void:
		_given.resize(count * IN)
		_given.fill(0.0)
		silent.resize(count)


	func keep_off(box: Rect2) -> void:
		letters.append_array([box.position.x, box.position.y, box.size.x, box.size.y])


	## Node `i` at `pos` and its name: how far the node reaches, the gap to a name against it, the
	## turn its name is looked for first, half the width and height of the name on one line, and
	## on two, and its text's size.
	func add(i: int, pos: Vector2, node_reach: float, node_touch: float, turn: int, forms: Array, size_px: int) -> void:
		var from := i * IN
		_given[from] = pos.x
		_given[from + 1] = pos.y
		_given[from + 2] = node_reach
		_given[from + 3] = node_touch
		_given[from + 4] = turn
		_given[from + 5] = forms.size()
		for k in forms.size():
			_given[from + 6 + 2 * k] = forms[k].x
			_given[from + 7 + 2 * k] = forms[k].y
		_given[from + 10] = INF
		text_px = maxf(text_px, float(size_px))
		silent[i] = 1 if forms.is_empty() else 0


	## Keeps the name of node `i` where it stood, if it is still clear there: its middle
	## `at` from its node's, in the place `p` it had ([cost before anything near, level, turn, form]).
	func hold(i: int, at: Vector2, p: Array) -> void:
		var from := i * IN + 10
		_given[from] = at.x
		_given[from + 1] = at.y
		_given[from + 2] = p[0]
		_given[from + 3] = p[1]
		_given[from + 4] = p[3]


	func place() -> void:
		_out = NamePlacer.place(PackedFloat64Array([unit, board.x, board.y, keep.x, keep.y, keep_r, rim.x, rim.y, text_px]), letters, _given)
		tried = int(_out[0])


	func rect(i: int) -> Rect2:
		var at := 1 + i * OUT
		return Rect2(_out[at] - _out[at + 2], _out[at + 1] - _out[at + 3], _out[at + 2] * 2.0, _out[at + 3] * 2.0)


	## Which form the name takes, how far off its node it stands (its level), what its place costs,
	## and what it costs before anything near it.
	func form(i: int) -> int:
		return int(_out[1 + i * OUT + 4])


	func level(i: int) -> int:
		return int(_out[1 + i * OUT + 5])


	func cost(i: int) -> float:
		return _out[1 + i * OUT + 6]


	func prior(i: int) -> float:
		return _out[1 + i * OUT + 7]


	## A name's leader, from its node's edge to the name, or nothing.
	func leader(i: int) -> PackedVector2Array:
		var at := 1 + i * OUT + 8
		return PackedVector2Array([Vector2(_out[at + 1], _out[at + 2]), Vector2(_out[at + 3], _out[at + 4])]) if _out[at] > 0.0 else PackedVector2Array()


	## True when a segment passes through the box of half-width `a` and half-height `b` about (mx, my).
	static func _segment_meets(x0: float, y0: float, x1: float, y1: float, mx: float, my: float, a: float, b: float) -> bool:
		var t0 := 0.0
		var t1 := 1.0
		var dx := x1 - x0
		var dy := y1 - y0
		for edge in [[-dx, x0 - (mx - a)], [dx, mx + a - x0], [-dy, y0 - (my - b)], [dy, my + b - y0]]:
			var p: float = edge[0]
			var q: float = edge[1]
			if absf(p) < 1e-9:
				if q < 0.0:
					return false
			else:
				var r := q / p
				if p < 0.0:
					if r > t1:
						return false
					t0 = maxf(t0, r)
				else:
					if r < t0:
						return false
					t1 = minf(t1, r)
		return t0 <= t1


## The groups' names, all at rest when every one fits outside its arc, else none.
## Once the nodes' own names stand (_finish_names), not at every try.
func _place_group_labels(placed: Array, font: Font) -> void:
	var rects := {}
	var all_fit := true
	for key in keys_of("group"):
		var found := _group_label(nodes[key], key, placed + rects.values(), font)
		nodes[key]["label_rect"] = found[1]
		all_fit = all_fit and found[0].size != Vector2.ZERO
		rects[key] = found[1]
	for key in rects:
		nodes[key]["rest"] = all_fit


## A group's short name on one line just outside its approval arc, along the
## ring's outward normal at the middle of its arc, in the smallest labels' size: [rect if
## clear of everything in `placed`, else empty; the rect itself, for when pointed at].
func _group_label(node: Dictionary, key: String, placed: Array, font: Font) -> Array:
	var size_px := _small_label()
	node["lines"] = PackedStringArray([str(node["label"])])
	var w := _text_w(font, str(node["label"]), size_px)
	var h := size_px + 4.0
	var mid := (float(node["f0"]) + float(node["f1"])) / 2.0
	var p := _group_ring.offset_at(mid, ring_reach() + 3.0 * _unit)
	var normal := (p - _c).normalized()
	var reach := absf(normal.x) * w / 2.0 + absf(normal.y) * h / 2.0
	var rect := Rect2(p + normal * (reach + 1.0) - Vector2(w, h) / 2.0, Vector2(w, h))
	return [rect if _clear(rect, key, placed) else Rect2(), rect]


## Which labels claim their room first: the largest nodes, indicators before policies of the
## same size; the groups last, the longest arcs first. Among the policies and
## statistics the most hemmed in go first (class Names), and this settles only those as hemmed
## in as each other.
func _label_rank(key: String) -> float:
	var n: Dictionary = nodes[key]
	if n["kind"] == "group":
		return -100.0 + float(n.get("seg_len", 0.0)) / 1000.0
	return float(n["tier"]) * 10.0 + {"indicator": 1.0}.get(n["kind"], 0.0) + float(n["r"]) / 1000.0


func _clear(rect: Rect2, own: String, placed: Array) -> bool:
	if not Rect2(Vector2.ZERO, size).grow(-4.0).encloses(rect):
		return false
	if _ring_touches(rect):
		return false
	for key in nodes:
		if key == own:
			continue
		var n: Dictionary = nodes[key]
		if _rect_circle(rect, n["pos"], n["r"] + 3.0 * _unit):
			return false
	for r in placed:
		if (r as Rect2).grow(3.0).intersects(rect):
			return false
	for g in _rim:
		if _glyph_box(g).intersects(rect.grow(2.0)):
			return false
	# Nor on the leader of another node's name.
	for key in nodes:
		var leader: PackedVector2Array = nodes[key].get("leader", PackedVector2Array())
		if key != own and leader.size() == 2 and Names._segment_meets(leader[0].x, leader[0].y, leader[1].x, leader[1].y,
				rect.get_center().x, rect.get_center().y, rect.size.x / 2.0 + 2.0, rect.size.y / 2.0 + 2.0):
			return false
	return true


## The box a letter of the rim's area names takes (upright, a little generous).
static func _glyph_box(g: Array) -> Rect2:
	var half := Vector2(maxf(float(g[3]), float(g[4]) * 0.6) / 2.0 + 2.0, float(g[4]) / 2.0 + 2.0)
	return Rect2((g[1] as Vector2) - half, half * 2.0)


## True when a rectangle reaches into the group ring (its band, its approval
## arcs and the families' names inside it).
func _ring_touches(rect: Rect2) -> bool:
	if _group_ring == null:
		return false
	var d := _group_band / 2.0 + (ARC_OFFSET + ARC_WIDTH + 2.0) * _unit
	for i in 5:
		for j in 5:
			if _group_ring.encloses(rect.position + rect.size * Vector2(i / 4.0, j / 4.0), d):
				return true
	return false


## The square `half` pixels to each side of a point.
static func _square(at: Vector2, half: float) -> Rect2:
	return Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)


## Whether a box comes within `r` of a point.
static func _rect_circle(rect: Rect2, c: Vector2, r: float) -> bool:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) < r


## The size of a large node's name.
func label_size() -> int:
	return int(roundf(clampf(14.0 * _unit, 13.0, 22.0)))


## The size of the smallest labels.
func _small_label() -> int:
	return maxi(12, int(roundf(label_size() * 0.86)))


## How far from its middle a node is drawn at rest: a policy to the outer edge of
## its gauge, any other node to its own edge. A name is set against this, and measured from it.
func node_reach(n: Dictionary) -> float:
	return float(n["r"]) + (_gauge_reach() if n["kind"] == "policy" else 0.0)


## How far a policy's gauge reaches out from its disc, to its outer edge.
func _gauge_reach() -> float:
	return gauge_offset() + GAUGE_WIDTH / 2.0 * _unit


## Two sizes of label, the larger for the largest nodes.
func node_label_size(n: Dictionary) -> int:
	# A crowded rim's smaller nodes take smaller labels too (never
	# under 12 pixels).
	if n["kind"] == "group":
		return _small_label()  # as the smallest labels
	var crowd := _node_scale if n["kind"] in ["policy", "indicator"] else 1.0
	var full := label_size() if n["tier"] == 3 else _small_label()
	return maxi(12, int(roundf(full * lerpf(1.0, crowd, 0.6))))


## A string's width, measured once.
## Kept by font and size, then text, so no key is formatted on each call.
func _text_w(font: Font, text: String, size_px: int) -> float:
	var by_size: Dictionary = _widths.get(font, {})
	if by_size.is_empty():
		_widths[font] = by_size
	var by_text: Dictionary = by_size.get(size_px, {})
	if by_text.is_empty():
		by_size[size_px] = by_text
	var w: Variant = by_text.get(text)
	if w == null:
		w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		by_text[text] = w
	return w


## The width of the longest of some lines.
func _lines_w(font: Font, lines: PackedStringArray, size_px: int) -> float:
	var w := 0.0
	for line in lines:
		w = maxf(w, _text_w(font, line, size_px))
	return w


## A name on two lines (wrap_label), worked out once for a layout.
func _wrapped(text: String, font: Font, size_px: int) -> PackedStringArray:
	var by_text: Dictionary = _wraps.get_or_add(size_px, {})
	if not by_text.has(text):
		by_text[text] = wrap_label(text, font, size_px, 0.0)
	return by_text[text]


var _wraps := {}  # text size -> name -> its lines (_wrapped: the names' own font only)


## A string drawn from its shaped line, kept by font, size and text. The font's own
## cache holds 64 lines, fewer than the board's names, so every redraw shaped them all again.
## Drawn as draw_string and draw_string_outline draw it: the line's top is the baseline less
## its ascent.
func _draw_text(canvas: CanvasItem, font: Font, at: Vector2, text: String, size_px: int, colour: Color, outline := 0) -> void:
	var by_size: Dictionary = _shaped.get(font, {})
	if by_size.is_empty():
		_shaped[font] = by_size
	var by_text: Dictionary = by_size.get(size_px, {})
	if by_text.is_empty():
		by_size[size_px] = by_text
	var line: TextLine = by_text.get(text)
	if line == null:
		if by_text.size() > 400:
			by_text.clear()  # figures change month by month: the old ones go
		line = TextLine.new()
		line.add_string(text, font, size_px)
		by_text[text] = line
	var top := at - Vector2(0.0, line.get_line_ascent())
	if outline > 0:
		line.draw_outline(canvas.get_canvas_item(), top, outline, colour)
	else:
		line.draw(canvas.get_canvas_item(), top, colour)


var _shaped := {}  # font -> size -> text -> TextLine


## Splits a label into at most two lines of at most `width` pixels, never cutting a word.
static func wrap_label(text: String, font: Font, size_px: int, width: float) -> PackedStringArray:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x <= width:
		return PackedStringArray([text])
	var words := text.split(" ")
	var best := PackedStringArray([text])
	var best_w := INF
	for cut in range(1, words.size()):
		var a := " ".join(words.slice(0, cut))
		var b := " ".join(words.slice(cut))
		var w := maxf(font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x, font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x)
		if w < best_w:
			best_w = w
			best = PackedStringArray([a, b])
	return best


## For the board check: pairs of nodes (or labels shown at rest) that overlap, as text;
## and labels in the group ring, and the ring's own faults.
func overlaps() -> PackedStringArray:
	var out := ring_problems()
	var keys := order
	for i in keys.size():
		var a: Dictionary = nodes[keys[i]]
		for j in range(i + 1, keys.size()):
			var b: Dictionary = nodes[keys[j]]
			if (a["pos"] as Vector2).distance_to(b["pos"]) < a["r"] + b["r"] + 2.0:
				out.append("%s and %s" % [keys[i], keys[j]])
		if a.get("rest", false):
			if not Rect2(Vector2.ZERO, size).encloses(a["label_rect"]):
				out.append("label of %s off the board" % keys[i])
			if a["kind"] != "group" and _ring_touches(a["label_rect"]):
				out.append("label of %s in the group ring" % keys[i])
			# No label on the rim's area names; the rim's arcs break behind labels.
			for g in _rim:
				if _glyph_box(g).intersects(a["label_rect"]):
					out.append("label of %s on the rim's name" % keys[i])
					break
			for j in keys.size():
				if j == i:
					continue
				var b: Dictionary = nodes[keys[j]]
				if _rect_circle(a["label_rect"], b["pos"], b["r"]):
					out.append("label of %s and %s" % [keys[i], keys[j]])
				if b.get("rest", false) and j > i and (a["label_rect"] as Rect2).intersects(b["label_rect"]):
					out.append("labels of %s and %s" % [keys[i], keys[j]])
		if a["kind"] != "group" and a["kind"] != "centre" and _group_ring != null:
			if _group_ring.encloses(a["pos"], _group_band / 2.0 + (ARC_OFFSET + ARC_WIDTH) * _unit + a["r"]):
				out.append("%s in the group ring" % keys[i])
		var r: float = a["r"]
		if not Rect2(Vector2.ZERO, size).grow(-2.0).encloses(_square(a["pos"], r)):
			out.append("%s off the board" % keys[i])
	return out


# ---------------------------------------------------------------------------- areas

## An area opened by its name on the rim. Its policies move to a card at the middle of
## the board, laid out in columns, each disc with its whole name beside it; the rest of the board
## dims but for the statistics those policies move. The card covers the voter groups and the
## centre, which no policy's line reaches while it is open. Its name again, Esc or a click
## outside closes it, and each disc goes back to its place on the rim.

## The area of this name ({} for none).
func area_named(name: String) -> Dictionary:
	for a in areas:
		if str(a["name"]) == name:
			return a
	return {}


## The name of the area a policy (on the board or not) belongs to, or "".
func area_of(key: String) -> String:
	for a in areas:
		if (a.get("all", a["policies"]) as Array).has(key) or (a["policies"] as Array).has(key):
			return str(a["name"])
	return ""


## The key the keys light an area's name by, and back.
static func area_key(name: String) -> String:
	return "area:" + name


static func is_area_key(key: String) -> bool:
	return key.begins_with("area:")


## Opens the area a policy belongs to (search, Add policy), unless it is open already.
func open_area_of(key: String) -> void:
	var name := area_of(key)
	if name != "" and name != open_area:
		open_the_area(name)


## The area's name pressed: opens it, or closes it when it is the one open.
func toggle_area(name: String) -> void:
	if name == open_area:
		close_area()
	else:
		open_the_area(name)


## Opens an area; the one open, if any, is shut for it.
func open_the_area(name: String) -> void:
	var a := area_named(name)
	if a.is_empty() or (a["policies"] as Array).filter(func(k): return nodes.has(k)).is_empty() or demo:
		return
	if open_area != "":
		_close_now()
	var was := _stood(a["policies"])
	_open_now(name)
	_move_open(was, true)


func close_area() -> void:
	if open_area == "":
		return
	var was := _stood(_open_keys)
	_close_now()
	_move_open(was, false)


## Where these nodes stand, for _move_open.
func _stood(keys: Array) -> Dictionary:
	var out := {}
	for key in keys:
		if nodes.has(key):
			out[key] = nodes[key]["pos"]
	return out


## The discs glide from where they stood (`was`) to where they stand now, and the card fades in or
## out, in OPEN_TIME with the board's own ease. A run without a display shows the end at once.
func _move_open(was: Dictionary, opening: bool) -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	for key in was:
		if nodes.has(key):
			nodes[key]["from_pos"] = was[key]
	_card_alpha = 1.0 if opening else 0.0
	_open_k = 1.0
	var land := func() -> void:
		for key in was:
			if nodes.has(key):
				nodes[key].erase("from_pos")
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		land.call()
	else:
		_open_k = 0.0
		_open_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_open_tween.tween_method(func(k: float) -> void:
			_open_k = k
			_card_alpha = k if opening else 1.0 - k
			_redraw_nodes()
			_link_layer.queue_redraw(), 0.0, 1.0, OPEN_TIME)
		_open_tween.tween_callback(func() -> void:
			land.call()
			queue_layers())
	if _link_key != "":
		_set_links(links_for(_link_key))
	queue_layers()


## Where a node is drawn now: on its way while an area opens or closes.
func drawn_pos(n: Dictionary) -> Vector2:
	if _open_k < 1.0 and n.has("from_pos"):
		return (n["from_pos"] as Vector2).lerp(n["pos"], _open_k)
	return n["pos"]


var _card_alpha := 0.0


## Lays the area out open, at once: its policies in the card, what they had at rest kept.
func _open_now(name: String) -> void:
	var a := area_named(name)
	var keys: Array = (a["policies"] as Array).filter(func(k): return nodes.has(k))
	if keys.is_empty():
		return
	open_area = name
	_open_keys = keys
	_open_set.clear()
	_open_saved.clear()
	for key in keys:
		_open_set[key] = true
		_open_saved[key] = _picked(nodes[key], ["pos", "r", "hover_rect", "hover_lines"] + NAME_FIELDS)
	_light_open()
	var plan := _card_plan(keys)
	_open_card = plan["card"]
	_open_head = plan["head"]
	_open_head_px = plan["head_px"]
	for key in keys:
		var n: Dictionary = nodes[key]
		var item: Array = plan["items"][key]
		n["pos"] = item[0]
		n["r"] = plan["r"]
		n["label_rect"] = item[1]
		n["lines"] = item[2]
		n["open_row"] = item[3]
		n["rest"] = true
		n["leader"] = PackedVector2Array()
		n["align"] = -1
	_speak()


## Lights the statistics the open area's policies move, as the effects table has them.
func _light_open() -> void:
	_open_lit.clear()
	for key in _open_keys:
		for other in linked(key):
			if nodes.has(other) and nodes[other]["kind"] == "indicator":
				_open_lit[other] = true


## Puts every policy of the open area back as it stood at rest, at once.
func _close_now() -> void:
	for key in _open_saved:
		if not nodes.has(key):
			continue
		var n: Dictionary = nodes[key]
		for field in NAME_FIELDS + ["hover_rect", "hover_lines", "open_row"]:
			n.erase(field)
		n.merge(_open_saved[key], true)
	open_area = ""
	_open_keys = []
	_open_set.clear()
	_open_saved.clear()
	_open_lit.clear()
	_speak()


## The board is laid out at rest: an area open is shut for it, and its name returned.
func _shut_for_layout() -> String:
	var was := open_area
	if was != "":
		_close_now()
	return was


func _reopen(name: String) -> void:
	if name != "" and not area_named(name).is_empty():
		_open_now(name)
		if _link_key != "" and nodes.has(_link_key):
			_set_links(links_for(_link_key))


## The card of an open area: its box, where its heading stands and its size, its discs' radius, and for each
## policy [where its disc stands, its name's box, its name's lines, the row it takes]. Columns
## filled downwards, each as wide as its names; 1 to 8 columns, placed as below.
## Where no place is clear of the lit statistics, the card is laid out again
## tighter (its discs at the least, closer rows) and the better of the two kept.
func _card_plan(keys: Array) -> Dictionary:
	var plan := _card_try(keys, false)
	if float(plan["score"]) < 1e4:
		return plan
	# And where that is not clear either, with its longer names on two lines, so that
	# it is narrower.
	for narrow in [false, true]:
		var tight := _card_try(keys, true, narrow)
		if float(tight["score"]) < float(plan["score"]):
			plan = tight
		if float(plan["score"]) < 1e4:
			break
	return plan


func _card_try(keys: Array, tight: bool, narrow := false) -> Dictionary:
	var u := _unit
	var k := _small()
	var r := DISC_LEAST + 2.0 if tight else clampf(RADIUS[2] * u * k * 0.8, DISC_LEAST + 2.0, RADIUS[2] * u * k)
	var reach := r + gauge_offset() + GAUGE_WIDTH / 2.0 * u
	var size_px := _small_label()
	var font := Palette.display(500)
	var line_h := size_px + 2.0
	var most := (80.0 if narrow else 200.0) * maxf(u, 1.0)
	var lines_of := {}
	var width_of := {}  # each name's width, so each column is as wide as its own
	for key in keys:
		var text := str(nodes[key]["label"])
		var lines := PackedStringArray([text])
		if _text_w(font, text, size_px) > most:
			lines = wrap_label(text, font, size_px, 0.0)
		lines_of[key] = lines
		width_of[key] = _lines_w(font, lines, size_px)
	var two := lines_of.values().any(func(l): return (l as PackedStringArray).size() > 1)
	var row_h := maxf(2.0 * reach + (4.0 if tight else 8.0) * u, (2.0 if two else 1.0) * line_h + (4.0 if tight else 8.0) * u)
	var gap := 8.0 * u
	var col_gap := (12.0 if tight else 16.0) * u
	var pad := (12.0 if tight else 16.0) * u
	var head_px := maxi(12, int(roundf(13.0 * u)))
	var head_h := head_px + 12.0 * u
	var room := Rect2(Vector2.ZERO, size).grow(-8.0)
	# The card stands beside its own area, on the board, clear of the
	# approval medallion, of every lit statistic and its name, and of the areas' names; among the
	# places that are, the nearest its area. Each shape (1 to 8 columns) is tried at points over
	# the board every 16 px.
	var avoid := _card_avoids()
	var home := _c
	var step := 8.0 if tight else 16.0  # a tight card looks at places between too
	var own := area_named(open_area)
	if not own.is_empty() and own.has("name_at"):
		home = _c + ((own["name_at"] as Vector2) - _c) * 0.75
	var best := {}
	var best_score := INF
	for cols in range(1, mini(keys.size(), 8) + 1):
		var rows := int(ceil(float(keys.size()) / cols))
		var widths := _card_columns(keys, rows, width_of, reach, gap)
		var w := 2.0 * pad + _sum(widths) + (widths.size() - 1) * col_gap
		var h := 2.0 * pad + head_h + rows * row_h
		if w > room.size.x or h > room.size.y:
			continue
		var found := _card_spot(w, h, room, home, step, avoid, best_score)
		if not found.is_empty():
			best_score = found[0]
			best = {"card": found[1], "rows": rows, "widths": widths, "score": best_score}
	if best.is_empty():
		var widths := _card_columns(keys, keys.size(), width_of, reach, gap)
		var box := Vector2(2.0 * pad + float(widths[0]), 2.0 * pad + head_h + keys.size() * row_h)
		best = {"card": Rect2(_c - box / 2.0, box), "rows": keys.size(), "widths": widths, "score": INF}
	var card: Rect2 = best["card"]
	var rows: int = best["rows"]
	var col_ws: Array = best["widths"]
	var items := {}
	for i in keys.size():
		var col := i / rows
		var row := i % rows
		var left := 0.0
		for c in col:
			left += float(col_ws[c]) + col_gap
		var col_w := float(col_ws[col])
		var at := card.position + Vector2(pad + reach + left, pad + head_h + row * row_h + row_h / 2.0)
		var lines: PackedStringArray = lines_of[keys[i]]
		var name := Rect2(at.x + reach + gap, at.y - lines.size() * line_h / 2.0, width_of[keys[i]], lines.size() * line_h)
		var whole := Rect2(at.x - reach - 4.0 * u, at.y - row_h / 2.0, col_w + 8.0 * u, row_h)
		items[keys[i]] = [at, name, lines, whole]
	return {"card": card, "head": card.position + Vector2(pad, pad + head_px * 0.85), "r": r, "items": items, "head_px": head_px, "score": best["score"]}


## What an open area's card keeps off: [[[box, cost], ...], the discs of the statistics not lit].
func _card_avoids() -> Array:
	var keep_out: Array = []
	if nodes.has("centre"):
		keep_out.append([_square(_c, float(nodes["centre"]["r"]) + 4.0 * _unit), 1e5])
	for g in _rim:
		# The open area's own name must show (it closes the area); another
		# area's, dimmed while one is open, the card covers only where nothing else will do.
		keep_out.append([_glyph_box(g).grow(2.0), 1e5 if str(g[0]) == open_area else 300.0])
	var dim: Array = []
	for key in nodes:
		var n: Dictionary = nodes[key]
		if n["kind"] != "indicator":
			continue
		var disc := _square(n["pos"], float(n["r"]) + 4.0)
		if not _open_lit.has(key):
			dim.append(disc)
			continue
		keep_out.append([disc, 1e4])
		if n.get("rest", false) and (n["label_rect"] as Rect2).size != Vector2.ZERO:
			keep_out.append([(n["label_rect"] as Rect2).grow(4.0), 1e4])
		elif _hidden.has(key):
			# A name that gave way shows while its area is open, so the card leaves it clear.
			keep_out.append([name_rect(n).grow(4.0), 2e3])
	return [keep_out, dim]


## The place in `room` for a card `w` by `h` that costs least by its distance from `home` and what it
## covers of `avoid` (_card_avoids), tried every `step` px: [cost, box], or [] when none costs
## less than `best_score`.
func _card_spot(w: float, h: float, room: Rect2, home: Vector2, step: float, avoid: Array, best_score: float) -> Array:
	var best: Array = []
	# The places nearest the area first: once one costs less than the next is from home, the
	# rest cannot do better.
	var spots: Array = []
	var y := room.position.y
	while y + h <= room.end.y:
		var x := room.position.x
		while x + w <= room.end.x:
			spots.append([(Vector2(x, y) + Vector2(w, h) / 2.0).distance_to(home) + w * h / 4000.0, x, y])
			x += step
		y += step
	spots.sort_custom(func(p, q): return p[0] < q[0])
	for spot in spots:
		var score: float = spot[0]
		if score >= best_score:
			break
		var card := Rect2(spot[1], spot[2], w, h)
		for item in avoid[0]:
			if (item[0] as Rect2).intersects(card):
				score += item[1]
				if score >= best_score:
					break
		if score >= best_score:
			continue
		for d in avoid[1]:
			if (d as Rect2).intersects(card):
				score += 6.0
		if score < best_score:
			best_score = score
			best = [score, card]
	return best


var _open_head_px := 12


## The widths of a card's columns of `rows` policies each, each as wide
## as its own disc, gap and longest name.
func _card_columns(keys: Array, rows: int, width_of: Dictionary, reach: float, gap: float) -> Array:
	var widths: Array = []
	for i in keys.size():
		var col := i / rows
		if col >= widths.size():
			widths.append(0.0)
		widths[col] = maxf(widths[col], 2.0 * reach + gap + float(width_of[keys[i]]))
	return widths


func _sum(values: Array) -> float:
	var total := 0.0
	for v in values:
		total += float(v)
	return total


## The area whose name on the rim is under a point, or "".
func area_at(point: Vector2) -> String:
	for a in areas:
		var band: PackedVector2Array = a.get("band", PackedVector2Array())
		if band.size() > 2 and Geometry2D.is_point_in_polygon(point, band):
			return str(a["name"])
	return ""


func _set_area_hover(name: String) -> void:
	if name == area_hover:
		return
	area_hover = name
	_base.queue_redraw()


## For the checks: the open card's box (empty when no area is open).
func open_card() -> Rect2:
	return _open_card if open_area != "" else Rect2()


## For the checks: the statistics lit while the area is open.
func open_lit() -> Array:
	return _open_lit.keys()


## The open area's card: a card of the house (white, a hairline edge, a soft shadow), the area's
## name at its head in small capitals, the row under the pointer tinted as a row that opens is.
func _draw_card() -> void:
	if _card_alpha <= 0.0 or _open_card.size == Vector2.ZERO:
		return
	var box := Palette.card(0, 6, 1)
	box.bg_color = Color(box.bg_color, _card_alpha)
	box.border_color = Color(box.border_color, _card_alpha)
	box.shadow_color = Color(box.shadow_color, box.shadow_color.a * _card_alpha)
	box.draw(_pen.get_canvas_item(), _open_card)
	if open_area == "":
		return
	var head := Palette.display(600, 2)
	_draw_text(_pen, head, _open_head, str(open_area).to_upper(), _open_head_px, Color(Palette.INK, _card_alpha))
	if _open_set.has(hover) and nodes.has(hover):
		_pen.draw_rect(nodes[hover].get("open_row", Rect2()), Color(Palette.HOVER, _card_alpha))


# ---------------------------------------------------------------------------- input

func queue_layers() -> void:
	_redraw([_base, _link_layer, _fx_layer])
	_redraw_nodes()


## Draws again every node and name.
func _redraw_nodes() -> void:
	_redraw([_policy_layer, _name_layer])
	_redraw_figures()


## Draws again what a month moves: the statistics, the groups, the centre and their figures. The
## policies and their names, most of the board, stay as drawn.
func _redraw_figures() -> void:
	_redraw([_node_layer, _figure_layer])


func _redraw(layers: Array) -> void:
	for layer in layers:
		if layer != null:
			layer.queue_redraw()


## The node under a point of the board ("" for none). A group is its arc: the
## band and its approval arc, between its ends.
func node_at(point: Vector2) -> String:
	var best := ""
	var best_d := INF
	# An area open: a row of its card (its disc and its name), or a statistic lit by it.
	if open_area != "":
		for key in _open_keys:
			if nodes.has(key) and (nodes[key].get("open_row", Rect2()) as Rect2).has_point(point):
				return key
		for key in _open_lit:
			if nodes.has(key):
				var d := (nodes[key]["pos"] as Vector2).distance_to(point)
				if d <= float(nodes[key]["r"]) + 4.0 and d < best_d:
					best = key
					best_d = d
		return best
	for key in order:
		var n: Dictionary = nodes[key]
		if n["kind"] == "group":
			if _on_arc(n, point):
				return key
			continue
		var d := (n["pos"] as Vector2).distance_to(point)
		# One hit shape, unchanged by the hover lift, a little wider for the
		# node pointed at now, so its edge never flickers in and out.
		var r: float = n["r"] + (10.0 if key == hover else 4.0)
		if d <= r and d < best_d:
			best = key
			best_d = d
	return best


func _on_arc(n: Dictionary, point: Vector2) -> bool:
	if _group_ring == null:
		return false
	var q := point - _c
	var f := _group_ring.fraction(fposmod(atan2(q.y, q.x) + PI / 2.0, TAU))
	var f0 := float(n["f0"])
	var f1 := float(n["f1"])
	var slack := 2.0 / _group_ring.length()
	if not (fposmod(f - f0 + slack, 1.0) <= f1 - f0 + 2.0 * slack):
		return false
	var on := _group_ring.at(f)
	var d := q.length() - (on - _c).length()
	return d >= -_group_band / 2.0 - 2.0 and d <= _group_band / 2.0 + (ARC_OFFSET + ARC_WIDTH + 3.0) * _unit


## The board cannot be moved: the pointer points and clicks, the wheel and a
## drag do nothing.
func _gui_input(event: InputEvent) -> void:
	if not input_enabled or demo or laying:
		return
	if event is InputEventKey:
		_key_input(event as InputEventKey)
	elif event is InputEventMouseMotion:
		var key := node_at(event.position)
		if key != "" and key != hover and by_key:
			# The pointer takes over from the keys: the arrows go on from where it is.
			key_lit = key
			_set_by_key(false)
		_point(key)
		# An area's name under the pointer looks as a link does there.
		_set_area_hover(area_at(event.position) if key == "" else "")
		if area_hover != "":
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var key := node_at(event.position)
			if by_key:
				_set_by_key(false)  # after a click no ring is drawn: the pointer has it
			if key != "":
				key_lit = key
				node_pressed.emit(key)
			else:
				# An area's name opens it (or shuts it, when open); a click anywhere else
				# shuts the area open.
				var area := area_at(event.position)
				if area != "":
					key_lit = area_key(area)
					toggle_area(area)
				elif open_area != "":
					close_area()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		set_hover("")
	elif what == NOTIFICATION_FOCUS_ENTER:
		# The keyboard back on the board by the keys (a popup closed, or Tab): the node
		# the arrows were on is lit again as they left it.
		if by_key and key_lit != "" and nodes.has(key_lit) and has_focus(true):
			set_hover(key_lit)
		elif Focus.by_key_now() and has_focus(true):
			# Brought to the board by a key (Tab, an arrow, a card closed by a key), the
			# board shows where the keyboard is at once: the node last lit (or opened), else the
			# centre, with its ring; the first arrow then moves from it.
			light_by_key.call_deferred(_first_lit())
		_redraw_nodes()
		_speak()
	elif what == NOTIFICATION_FOCUS_EXIT:
		if by_key and hover == key_lit and hover != "":
			set_hover("")
		_redraw_nodes()


# ---------------------------------------------------------------------------- keyboard

## The board by the keyboard. The arrows step from the node they are on to the
## nearest node in that direction on the screen (step_from); with none lit, the first arrow
## lights the node last opened, or the centre; Home goes to the centre. Enter or Space opens
## what a click on it opens; Esc puts the light out. With nothing lit, Space and Enter are left
## for the month (main.gd) and Esc for whatever is open; Tab leaves the board as before.
func _key_input(event: InputEventKey) -> void:
	if not event.pressed:
		return
	var mods := event.ctrl_pressed or event.alt_pressed or event.meta_pressed
	var dir := Vector2.ZERO
	if not mods and not event.shift_pressed:
		for i in ARROWS.size():
			if event.is_action_pressed(ARROW_KEYS[i], true):
				dir = ARROWS[i]
				break
	if dir != Vector2.ZERO:
		if not by_key or not (nodes.has(key_lit) or _area_lit()):
			# Nothing lit by the keys: the first arrow lights the node the pointer or a popup
			# last had, or the centre, and goes nowhere yet.
			light_by_key(key_lit if nodes.has(key_lit) else (_last_opened if nodes.has(_last_opened) else "centre"))
		else:
			var next := step_from(key_lit, dir)
			if next != "":
				light_by_key(next)
		accept_event()
	elif event.keycode == KEY_HOME and not mods:
		light_by_key("centre")
		accept_event()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not mods:
		if by_key and _area_lit():
			# Enter on an area's name opens it, and the keys go to its first policy;
			# on the name of the area open, shuts it.
			accept_event()
			if not event.echo:
				var name := key_lit.trim_prefix("area:")
				toggle_area(name)
				if open_area == name and not _open_keys.is_empty():
					light_by_key(_open_keys[0])
		elif by_key and nodes.has(key_lit):
			accept_event()  # never the month as well
			if not event.echo:
				node_pressed.emit(key_lit)
	elif event.keycode == KEY_ESCAPE and open_area != "":
		# Esc shuts the area open; the keys, if they were in it, stand on its name.
		var name := open_area
		close_area()
		if by_key:
			light_by_key(area_key(name))
		accept_event()
	elif event.keycode == KEY_ESCAPE and by_key and key_lit != "":
		key_lit = ""
		_set_by_key(false)
		set_hover("")
		accept_event()


## The node the keyboard starts from: the one last lit by the keys, else the one
## whose popup was last open, else the centre.
func _first_lit() -> String:
	if nodes.has(key_lit) or _area_lit():
		return key_lit
	return _last_opened if nodes.has(_last_opened) else "centre"


## The keyboard to the board by the keys, a node lit with its ring (main.gd's
## Focus.home where Next month cannot take it).
func take_keyboard() -> void:
	light_by_key(_first_lit())


## Lights `key` as the pointer does (its links, its name, its tag), with the
## keyboard's ring round it.
func light_by_key(key: String) -> void:
	if is_area_key(key) and area_named(key.trim_prefix("area:")).has("band"):
		# The keys on an area's name: its ring, nothing pointed at.
		key_lit = key
		if not has_focus(true):
			grab_focus()
		_set_by_key(true)
		set_hover("")
		_speak()
		_redraw_nodes()
		return
	if not nodes.has(key):
		return
	key_lit = key
	if not has_focus(true):
		grab_focus()  # shown, not hidden: the board now holds the keyboard by the keys
	_set_by_key(true)
	set_hover(key)
	_speak()


func _set_by_key(on: bool) -> void:
	if by_key == on:
		return
	by_key = on
	_redraw_nodes()
	_speak()


## The node the arrow `dir` (one of ARROWS) goes to from `from`, or ""
## at the board's edge. A node lies in that direction when it is within 45 degrees of it, so
## each node round another lies in one direction only, as on a grid; of those, the nearest,
## a step aside counting as two along. Where none is within 45 degrees, the nearest anywhere on
## that side. The arrows are the screen's directions everywhere, the rings included: round the
## ring of voter groups (and the rings of statistics and policies) Left and Right walk its top
## and bottom, Up and Down its sides.
func step_from(from: String, dir: Vector2) -> String:
	var targets := _key_targets()
	if not targets.has(from):
		return ""
	var sig := targets.hash()
	if sig != _steps_sig:
		_steps_sig = sig
		_steps = _find_steps(targets)
	return _steps[from][ARROWS.find(dir)]


## Where each arrow goes from each place on the board: the nearest in its direction.
## A node that is the nearest from nowhere would never be reached, so the arrow that comes
## closest to it goes to it instead, as long as every other place can still be reached.
func _find_steps(targets: Dictionary) -> Dictionary:
	var beside := {}
	var rim := _rim_order()
	for i in rim.size() if rim.size() > 1 else 0:
		beside[rim[i]] = [rim[i - 1], rim[(i + 1) % rim.size()]]
	var steps := {}
	for from in targets:
		var to := PackedStringArray()
		for dir in ARROWS:
			to.append(_nearest_step(from, dir, targets, beside.get(from, [])))
		steps[from] = to
	var start: String = "centre" if targets.has("centre") else str(targets.keys()[0])
	var seen := _steps_reach(steps, start)
	for key in targets:
		if seen.has(key):
			continue
		var ways: Array = []  # [score, from, arrow]
		for from in seen:
			var v: Vector2 = (targets[key] as Vector2) - (targets[from] as Vector2)
			for i in ARROWS.size():
				var along := v.dot(ARROWS[i])
				var aside := absf(v.cross(ARROWS[i]))
				if along >= 1.0 and aside <= along:
					ways.append([along + 2.0 * aside, from, i])
		ways.sort()
		for way in ways:
			var was: PackedStringArray = steps[way[1]]
			var now := was.duplicate()
			now[way[2]] = key
			steps[way[1]] = now
			var reach := _steps_reach(steps, start)
			if reach.size() > seen.size() and reach.has_all(seen.keys()):
				seen = reach
				break
			steps[way[1]] = was
	return steps


## Every place the arrows reach from `start`.
func _steps_reach(steps: Dictionary, start: String) -> Dictionary:
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		for next in steps[queue.pop_back()]:
			if next != "" and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen


const ARROWS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
const ARROW_KEYS := ["ui_left", "ui_right", "ui_up", "ui_down"]
var _steps := {}  # place -> where each of ARROWS goes from it (_find_steps)
var _steps_sig := 0  # the places it was worked out for


## The nearest place from `from` in the direction `dir`, or "": on a crowded rim, where it runs at 45
## degrees, a policy could be the nearest in no direction, so a policy's neighbours along the rim
## (`beside`) come first; then all within 45 degrees of the arrow; then all on that side.
func _nearest_step(from: String, dir: Vector2, targets: Dictionary, beside: Array) -> String:
	var at: Vector2 = targets[from]
	var looks := [[targets, true], [targets, false]]  # [the places looked among, within 45 degrees]
	if open_area == "" and nodes.has(from) and nodes[from]["kind"] == "policy":
		looks.push_front([beside, true])
	for look in looks:
		var best := ""
		var best_score := INF
		for key in look[0]:
			if key == from or not targets.has(key):
				continue
			var v: Vector2 = (targets[key] as Vector2) - at
			var along := v.dot(dir)
			var aside := absf(v.cross(dir))
			if along < 1.0 or (look[1] and aside > along):
				continue
			var score := along + 2.0 * aside
			if score < best_score:
				best = key
				best_score = score
		if best != "":
			return best
	return ""


## The policies in their order round the rim.
func _rim_order() -> Array:
	var rim: Array = keys_of_unordered("policy").filter(func(k): return nodes[k].has("ring_f"))
	rim.sort_custom(func(a, b): return float(nodes[a]["ring_f"]) < float(nodes[b]["ring_f"]))
	return rim


## What the arrows step between, and where each stands: every node and every area's
## name; while an area is open, its policies and its name only.
func _key_targets() -> Dictionary:
	var out := {}
	if open_area != "":
		for key in _open_keys:
			if nodes.has(key):
				out[key] = nodes[key]["pos"]
	else:
		for key in order:
			out[key] = nodes[key]["pos"]
	for a in areas:
		if a.has("band") and (open_area == "" or open_area == str(a["name"])):
			out[area_key(str(a["name"]))] = a["name_at"]
	return out


## What a screen reader is given for the board. Its name says what it holds or,
## while the arrows are on a node, that node (its name, kind, figure and change), so that is
## what is announced as they move; the board's summary is then its description.
func _speak() -> void:
	if _summary == "":
		return
	var key := key_lit if by_key and (nodes.has(key_lit) or _area_lit()) else ""
	var said := Focus.plain(_summary if key == "" else spoken(key))  # no invisible characters
	if accessibility_name != said:
		accessibility_name = said
	var about := "" if key == "" else _summary
	if accessibility_description != about:
		accessibility_description = about


## A node in words, as its tag shows it ("Unemployment, statistic: 4.3%  +0.1 pts").
func spoken(key: String) -> String:
	if is_area_key(key):
		# An area's name, as the rim says it, with how many policies it holds.
		var a := area_named(key.trim_prefix("area:"))
		var count := (a.get("policies", []) as Array).size()
		var named := (a.get("policies", []) as Array).filter(func(k: String) -> bool: return nodes[k].get("rest", false)).size()
		return "%s, area: %s%s%s" % [str(a.get("name", "")), _count(count, "policy", "policies"),
			", %d named" % named if int(a.get("count", 0)) > 0 else "", ", open" if open_area == str(a.get("name", "")) else ""]
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty():
		return ""
	if n["kind"] == "centre":
		var words := PackedStringArray()
		for field in ["figure", "change", "election", "seats"]:  # no capital at the centre; the seats now
			if str(centre.get(field, "")) != "":
				words.append(str(centre[field]))
		return "Government, approval: " + ", ".join(words)
	var kind: String = {"policy": "policy", "indicator": "statistic", "group": "voter group"}.get(str(n["kind"]), "")
	var out := "%s, %s" % [str(n.get("long_label", n["label"])), kind]
	var detail := tag_detail(n)
	if detail != "":
		out += ": " + detail
	if int(n.get("waiting", 0)) > 0 and not n.get("ghost", false):
		out += ", a change waiting"
	var flags: int = (node_flags.get(key, []) as Array).size()
	if flags > 0:
		out += ", " + _count(flags, "situation", "situations")
	return out


static func _count(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


## The pointer over `key` ("" over nothing): a new node is taken at once, but
## leaving one waits a moment, so crossing a gap or an edge does not blink the links.
func _point(key: String) -> void:
	if key == "" and hover != "":
		if _leave.is_stopped():
			_leave.start(LEAVE_GRACE)
		return
	set_hover(key)


## Points at a node (the pointer's, or a script's): lifts it and shows its links.
func set_hover(key: String) -> void:
	if _leave != null:
		_leave.stop()
	if key == hover:
		return
	if hover != "":
		_lift.erase(hover)
	hover = key
	if key != "":
		_lift[key] = 1.0
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if key != "" else Control.CURSOR_ARROW
	_focus_changed()
	hover_changed.emit(key)


## Keeps a node's links shown while its popup is open ("" to let go).
func select(key: String) -> void:
	selected = key
	if key != "":
		_last_opened = key  # where the first arrow starts
	_focus_changed()


## The table of effects is whole: the links on screen are drawn with it. Nothing else on the board
## shows it.
func effects_done() -> void:
	if not _stale_levers.is_empty():
		# Only lines that a changed lever drew are old. Others stay as they are while looked at.
		var old := _waits_for_table(focus_key())
		_stale_levers.clear()
		if old:
			_show_fresh_links()
	if open_area != "":  # opened, or opened again by a load, before its effects were in
		_light_open()
		queue_layers()
	_link_layer.queue_redraw()


## What was measured of a lever is from its old setting: it goes, its lines with it, until it is measured
## again. Lines held under the pointer meanwhile are drawn afresh once the table is whole.
func forget_effects(lever: String) -> void:
	if not effects.erase(lever):
		return
	_scales.clear()
	_stale_levers[lever] = true
	_show_fresh_links()


## Whether the links of `key` hold a lever changed since the table was whole. They are drawn once, when the
## table is whole again, so they change one time and not twice.
func _waits_for_table(key: String) -> bool:
	if _stale_levers.is_empty():
		return false
	var levers: Array = Array(nodes.get(key, {}).get("levers", []))
	return not key.begins_with("policy:") or levers.any(func(l): return _stale_levers.has(l))


func _show_fresh_links() -> void:
	var key := focus_key()
	if key == "" or key != _link_key or not nodes.has(key):
		return
	var fresh := links_for(key)
	if not _same_links(fresh, _links):
		_set_links(fresh)
		link_sets += 1
		_link_layer.queue_redraw()


## New measured effects arrived. The links on screen stay steady. The same
## links are updated in place; others already shown are kept until the pointer moves on (the
## table's other levers shift each row's scale, which would reshuffle them while looked at);
## where none is shown they fade in.
## Nothing is redrawn when no link is shown.
func effects_changed() -> void:
	_scales.clear()
	var key := focus_key()
	if key == "" or key != _link_key or not nodes.has(key):
		return
	var fresh := links_for(key)
	if _same_links(fresh, _links):
		var moved := false
		for i in fresh.size():
			moved = moved or absf(float(_links[i]["strength"]) - float(fresh[i]["strength"])) > 0.02
			_links[i]["strength"] = fresh[i]["strength"]
		if moved:
			_link_layer.queue_redraw()
		return
	# A line from the standing table is measured from the start and does not wait for
	# the effects; only lines measured from the effects hold the set steady.
	if _links.any(func(l): return not l.get("table", false)) or _waits_for_table(key):
		return
	_set_links(fresh)
	link_sets += 1
	_link_fade = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_link_fade", 1.0, 0.25)
	_wake()
	queue_layers()


static func _same_links(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i]["from"] != b[i]["from"] or a[i]["to"] != b[i]["to"] or a[i]["sign"] != b[i]["sign"]:
			return false
	return true


func focus_key() -> String:
	return hover if hover != "" else selected


## The links shown, and the keys they touch.
func _set_links(links: Array) -> void:
	_links = links
	_linked.clear()
	for link in _links:
		_linked[link["from"]] = true
		_linked[link["to"]] = true
		link["tone"] = link_tone(link)
	_tessellate()


## A link's colour by what it does to what it reaches: "better" when good for it
## (by its `better`; for a group, approval up), "worse" when bad, "steady" when neither can be
## said.
func link_tone(link: Dictionary) -> String:
	var better := str(nodes.get(link["to"], {}).get("better", ""))
	if better == "" or float(link["sign"]) == 0.0:
		return "steady"
	return "better" if (float(link["sign"]) > 0.0) == (better == "high") else "worse"


func _focus_changed() -> void:
	var key := focus_key()
	if key == _link_key:
		return
	_link_key = key
	_set_links(links_for(key))
	link_sets += 1
	_link_fade = 1.0
	if _tween_links != null and _tween_links.is_valid():
		_tween_links.kill()
	_draw_in = 0.0
	_tween_links = create_tween()
	_tween_links.tween_property(self, "_draw_in", 1.0, 0.15)
	# The board dims at once, in one redraw of its nodes (a fade would redraw
	# them every frame it lasts, and they are the costliest layer); the links still draw in.
	_dim = str(nodes.get(key, {}).get("kind", "")) in ["policy", "indicator", "group"]
	_wake()
	# The links and the nodes. The rim's arcs and names do not change with the focus,
	# and drawing them took about 13 ms.
	_link_layer.queue_redraw()
	_redraw_nodes()


func _wake() -> void:
	set_process(true)
	_animating = true


## Layers are redrawn only while something on them moves: a link drawing in or
## fading, the board dimming round a node, a node lifting, a pulse; and the links' flow while
## the pointer is on a node (not while a popup holds them, when they stand still). One more
## frame after the last movement draws them at rest.
func _process(delta: float) -> void:
	var links_moving := _draw_in < 1.0 or _link_fade < 1.0 or (not _links.is_empty() and hover != "" and input_enabled)
	if links_moving:
		_flow += delta
	if not _pulses.is_empty():
		for key in _pulses.keys():
			_pulses[key] += delta
			if _pulses[key] > 1.0:
				_pulses.erase(key)
		_fx_layer.queue_redraw()
	var moving := links_moving or not _pulses.is_empty()
	if links_moving or (_animating and not moving):
		_link_layer.queue_redraw()
	if not moving:
		if _animating:
			_fx_layer.queue_redraw()
		_animating = false
		set_process(false)
	else:
		_animating = true


# ---------------------------------------------------------------------------- links

## The links of a node: a policy's measured effects a year on; an indicator's or a
## group's strongest causes among the policies, the same table read the other way. None before the
## effects are measured.
func links_for(key: String) -> Array:
	var node: Dictionary = nodes.get(key, {})
	if node.is_empty() or node.get("ghost", false):
		return []  # a policy not in force yet: its popup's "In a year" says what it would do
	if node["kind"] == "policy":
		return _links_from(key)
	return _links_to(key) if node["kind"] in ["indicator", "group"] else []


## What a policy moves.
func _links_from(key: String) -> Array:
	var out: Array = []
	var by_row := {}  # a row's node, looked up once
	for t in _targets():
		var r := str(nodes[t]["row"]).trim_prefix("-")
		if not by_row.has(r):
			by_row[r] = t
	var best := {}  # target key -> signed strength
	# A policy of several levers is measured by its first, the one its gauge shows (the
	# basic rate for Income tax), so a link's direction always means "raising this".
	# Each effect is weighed against the target's own scale, what a typical
	# policy does to it, so a rate and an amount of money compare fairly.
	var lever: String = nodes[key]["levers"][0]
	for row in effects.get(lever, {}):
		var target: String = by_row.get(row, "")
		if target == "" or not moves_row(key, row):
			continue  # not on the board, or a move the scenario does not stand behind
		var raw := float(effects[lever][row])
		if absf(raw) >= LINK_FLOOR:
			best[target] = raw / maxf(_row_scale(row), 1e-12)
	# Nothing is drawn before a move is measured. The lines read from the formulas
	# joined anything that shares a term ("Tuition fee cap" to "Months to exit day") and
	# meant nothing (docs/DESIGN.md, rule 9).
	# Ranked by that weight, capped at ten times the typical (a row few policies touch can
	# swing wildly), times the importance of the node (its size, squared).
	var score := func(k: String) -> float: return minf(absf(best[k]), 10.0) * pow(float(nodes[k]["tier"]), 2.0)
	var ranked := best.keys()
	ranked.sort_custom(func(a, b): return score.call(a) > score.call(b))
	var chosen: Array = ranked.filter(func(t): return nodes[t]["kind"] == "indicator").slice(0, MAX_LINKS)
	# The budget balance is always shown for a policy that moves it.
	var balance: String = by_row.get(str(budget_row), "")
	if balance != "" and best.has(balance) and not chosen.has(balance):
		chosen.append(balance)
	var top_score := 1e-12
	for t in chosen:
		top_score = maxf(top_score, score.call(t))
	for t in chosen:
		out.append({"from": key, "to": t, "sign": signf(best[t]), "strength": clampf(score.call(t) / top_score, 0.15, 1.0), "measured": true})
	if _open_set.has(key):
		return out  # the groups lie under the open area's card
	# A line to a group only while the law stands away from where the game began,
	# or has a change waiting: what it does to the group now, or what the change would do.
	var stands: Array = []
	for g in keys_of("group"):
		var w := standing_weight(key, g)
		if not w.is_empty():
			stands.append([g, w])
	stands.sort_custom(func(x, y): return absf(x[1][0]) > absf(y[1][0]))
	# From the table, the five groups the policy's card lists ("Most affected now"), no more.
	var by_table: bool = not stands.is_empty() and stands[0][1][2]
	stands = stands.slice(0, MAX_TABLE_GROUP_LINKS if by_table else MAX_GROUP_LINKS)
	var top := 1e-12
	for item in stands:
		top = maxf(top, absf(item[1][0]))
	for item in stands:
		var w: Array = item[1]
		out.append({"from": key, "to": item[0], "sign": signf(w[0]), "strength": group_strength(w, top), "measured": w[1], "table": w[2]})
	return out


## What moves a statistic or a group.
func _links_to(key: String) -> Array:
	var causes := movers(key)
	var top := 1e-12
	for c in causes:
		top = maxf(top, absf(c[1]))
	var grouped: bool = nodes[key]["kind"] == "group"
	var out: Array = []
	for c in causes.slice(0, MAX_LINKS):
		var strength: float = group_strength(c.slice(1), top) if grouped else absf(c[1]) / top
		out.append({"from": c[0], "to": key, "sign": signf(c[1]), "strength": strength, "measured": c[2], "table": grouped and c[3]})
	return out


## The policies that move an indicator or group most: [policy key, signed strength,
## true], strongest first; none before the effects are measured.
## For a group, only the laws that stand away from where the game began or have a
## change waiting: [policy key, signed weight, measured, in points]. The weight is the group's
## approval in points from `set_standing`'s table where one is given ("in points" true); else
## the effects table's step times the way the law has moved (or the change waiting would move it).
func movers(key: String) -> Array:
	var node: Dictionary = nodes.get(key, {})
	if str(node.get("kind", "")) == "group":
		var out: Array = []
		for p in keys_of("policy"):
			var w := standing_weight(p, key)
			if not w.is_empty():
				out.append([p, w[0], w[1], w[2]])
		out.sort_custom(func(a, b): return absf(a[1]) > absf(b[1]))
		return out
	return movers_for(str(node.get("row", "")), str(node.get("name", "")))


## The table of what each law that stands away from where the game began does to each
## group now: {policy key: {group key: signed points of approval}}. Given, it decides the lines
## between laws standing away and groups (a change waiting still shows its preview).
var _standing := {}
## Points of approval at which a line from the table is at its thickest.
const STANDING_FULL := 2.0
## A figure from the table below this draws no line: the group's card prints the
## same figure to one place and leaves out a row that would read nought, so the board does too.
const STANDING_LEAST := 0.05


func set_standing(table: Dictionary) -> void:
	_standing = table
	_show_fresh_links()


## Which way a lever stands from `from` to `to`: +1, -1, or 0 where it has not moved.
## A setting that is not a number counts as +1 when it differs.
static func lever_way(from: Variant, to: Variant) -> float:
	if from == null or to == null:
		return 0.0
	if typeof(from) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL] and typeof(to) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
		var d := float(to) - float(from)
		return 0.0 if absf(d) <= 1e-9 * maxf(1.0, absf(float(from))) else signf(d)
	return 0.0 if str(from) == str(to) else 1.0


## What policy `p` does to group `g` now, as a line on the board: [signed weight,
## measured, in points], or [] for no line. A change waiting: its preview (the step's effect times
## the way the change goes). A law standing away from where the game began: the table's points
## where `set_standing` gave a table; else the step's effect times the way it has moved. A law at
## its start with nothing waiting: no line.
func standing_weight(p: String, g: String) -> Array:
	var n: Dictionary = nodes.get(p, {})
	var group: Dictionary = nodes.get(g, {})
	if n.is_empty() or group.is_empty():
		return []
	var ahead: Dictionary = n.get("ahead", {})
	var away: Dictionary = n.get("away", {})
	var ways := ahead if not ahead.is_empty() else away
	if ways.is_empty():
		return []
	if ahead.is_empty() and not _standing.is_empty():
		var pts := float((_standing.get(p, {}) as Dictionary).get(g, 0.0))
		return [pts, true, true] if absf(pts) >= STANDING_LEAST else []
	var row_key := str(group.get("row", ""))
	var row := row_key.trim_prefix("-")
	var flip := -1.0 if row_key.begins_with("-") else 1.0
	var sum := 0.0
	for lever in ways:
		if effects.has(lever) and effects[lever].has(row) and absf(float(effects[lever][row])) >= LINK_FLOOR:
			sum += float(effects[lever][row]) * float(ways[lever]) * flip
	return [sum, true, false] if sum != 0.0 else []  # nought too while nothing is measured


## A line's thickness to a group: by the table's points against STANDING_FULL, or,
## with no table, against the strongest line shown (`top`).
static func group_strength(w: Array, top: float) -> float:
	if w.size() > 2 and w[2]:
		return clampf(absf(float(w[0])) / STANDING_FULL, 0.15, 1.0)
	return clampf(absf(float(w[0])) / maxf(top, 1e-12), 0.15, 1.0)


## The same for any result row (a "-" in front negates) and its catalogue entry, on the
## board or not (a budget line).
func movers_for(row_key: String, name: String) -> Array:
	var row := row_key.trim_prefix("-")
	var flip := -1.0 if row_key.begins_with("-") else 1.0
	var out: Array = []
	for p in keys_of("policy"):
		var moved: Dictionary = effects.get(nodes[p]["levers"][0], {})
		if moves_row(p, row) and moved.has(row) and absf(float(moved[row])) >= LINK_FLOOR:
			out.append([p, float(moved[row]) * flip, true])
	# No policy is named from the formulas alone (Exit day was "driven by" Prescriptions).
	out.sort_custom(func(a, b): return absf(a[1]) > absf(b[1]))
	return out


## Whether policy `p` may be shown to move `row`: always, unless the scenario lists
## what it moves (`moves`) and the row is not among them.
func moves_row(p: String, row: String) -> bool:
	var n: Dictionary = nodes.get(p, available.get(p, {}))
	return not n.has("moves") or (n["moves"] as PackedStringArray).has(row.trim_prefix("-"))


## A row's own scale: how much a typical lever moves it in the effects table (the median
## of the moves above the floor), so a policy's effect counts by how unusual it is.
func _row_scale(row: String) -> float:
	if not _scales.has(row):
		var moves: Array = []
		for lever in effects:
			var m := absf(float(effects[lever].get(row, 0.0)))
			if m >= LINK_FLOOR:
				moves.append(m)
		moves.sort()
		_scales[row] = moves[moves.size() / 2] if not moves.is_empty() else 1.0
	return _scales[row]


func _targets() -> Array:
	return Array(order).filter(func(k): return nodes[k]["kind"] in ["indicator", "group"])


## For tests and the popups: the keys a node links to (or from) now.
func linked(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for link in links_for(key):
		out.append(link["to"] if link["from"] == key else link["from"])
	return out


## The links' curves, worked out once per change of focus, in layout coordinates.
## Of the bends tried (`route`), the one that keeps off the centre medallion and the
## edge of the board, then crosses fewest names shown (the names of the nodes lit), then bends
## least.
func _tessellate() -> void:
	for link in _links:
		var best: Array = []
		var best_cost := INF
		for bend in LINK_BENDS:
			var tried := route(link, bend)
			var cost := float(tried[1]) * 100000.0 + float(tried[2]) * 100.0 + absf(bend)
			if cost < best_cost:
				best = tried
				best_cost = cost
		link["points"] = best[0]
		link["crossed"] = best[2]  # for the checks
	place_link_tags()


## A link's curve at `bend` (a share of the distance between its ends, towards the
## centre when positive), as [points, points under the centre medallion or off the board, points
## on a name shown]. For the drawing and the checks.
func route(link: Dictionary, bend: float) -> Array:
	var a: Dictionary = nodes[link["from"]]
	var b: Dictionary = nodes[link["to"]]
	var pa: Vector2 = _link_end(a)
	var pb: Vector2 = _link_end(b)
	var mid := (pa + pb) / 2.0
	var normal := (pb - pa).orthogonal().normalized()
	# Bend towards the centre, so links sweep round the inside of the board.
	if normal.dot(_c - mid) < 0.0:
		normal = -normal
	# Never under the centre medallion. A link into a group arrives at
	# its arc's outer edge, at its middle, coming straight in from outside the ring (see _curve),
	# so it never runs along the neighbouring arcs to get there.
	var keep_out: float = nodes["centre"]["r"] + 10.0 * _unit if nodes.has("centre") and open_area == "" else 0.0
	var room := Rect2(Vector2.ZERO, size).grow(-4.0 * _unit).abs()
	var names := _lit_names()
	var points := _curve(a, b, mid + normal * pa.distance_to(pb) * bend)
	var hard := 0
	var crossed := 0
	for i in points.size():
		if points[i].distance_to(_c) < keep_out:
			hard += 50  # under the medallion counts above off the board (far above)
		elif room.has_area() and not room.has_point(points[i]):
			hard += 1
		var half_way := points[i].lerp(points[mini(i + 1, points.size() - 1)], 0.5)
		for rect in names:
			if (rect as Rect2).has_point(points[i]) or (rect as Rect2).has_point(half_way):
				crossed += 1
	return [points, hard, crossed]


## The names shown bright while links are: of the node pointed at or open and of the
## nodes its links join (a group's name is set apart, on its arc).
func _lit_names() -> Array:
	var names: Array = []
	for key in _linked.keys() + [hover, selected]:
		if nodes.has(key) and nodes[key]["kind"] != "group":
			var rect: Rect2 = nodes[key].get("label_rect", Rect2())
			if rect.size != Vector2.ZERO:
				names.append(rect.grow(2.0 * _unit))
	return names


## The bends a link's curve tries, gentlest first, either way round.
const LINK_BENDS := [0.22, -0.22, 0.12, -0.12, 0.32, -0.32, 0.42, -0.42, 0.55, -0.55, 0.7, -0.7, 0.85, -0.85]
## The gap a link keeps from the edge of what it joins (a node's ring or gauge, a
## group's gauge), at a unit of 1, and from a statistic's badge.
const LINK_GAP := 5.0


## Where a link meets a node: a group at the outer edge of its arc's middle; others at their centre.
func _link_end(n: Dictionary) -> Vector2:
	if n["kind"] == "group" and _group_ring != null and n.has("f0"):
		return _group_ring.offset_at((float(n["f0"]) + float(n["f1"])) / 2.0, ring_reach() + LINK_GAP * _unit)
	return n["pos"]


## How far a node's drawing reaches from its middle for its links (`node_reach`), a
## node pointed at or open being lifted a little.
func link_reach(n: Dictionary) -> float:
	return node_reach(n) + (float(n["r"]) * 0.06 if n["key"] == hover or n["key"] == selected else 0.0)


## Where a link leaves or reaches a node that is not a group: on the circle a gap out
## from its drawing, the way `toward` lies, turned round the node by the least that keeps the
## head (`reach` long, out from that point) a gap clear of the node's badge.
func _end_point(n: Dictionary, toward: Vector2, reach: float) -> Vector2:
	var c: Vector2 = n["pos"]
	var out := link_reach(n) + LINK_GAP * _unit
	var way := (toward - c).normalized()
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	if n["kind"] != "indicator" or int(n.get("trend", 0)) == 0:
		return c + way * out
	for turn in END_TURNS:
		var w := way.rotated(deg_to_rad(turn))
		if head_clear(n, c + w * out, w, reach):
			return c + w * out
	return c + way * out


## The turns round a node an end is tried at, in degrees, least first.
const END_TURNS := [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 75.0, -75.0, 90.0, -90.0, 110.0, -110.0]


## Whether a head with its tip at `tip`, lying out along `out` for `reach` (HEAD_SPREAD
## of that each side at its base), stands a gap clear of the badge of the statistic `n`.
func head_clear(n: Dictionary, tip: Vector2, out: Vector2, reach: float) -> bool:
	if n["kind"] != "indicator" or int(n.get("trend", 0)) == 0:
		return true
	var disc := badge_disc(n)
	var centre: Vector2 = disc[0]
	var side := out.orthogonal() * reach * HEAD_SPREAD
	var corners := PackedVector2Array([tip, tip + out * reach + side, tip + out * reach - side])
	if Geometry2D.is_point_in_polygon(centre, corners):
		return false
	for i in 3:
		var nearest := Geometry2D.get_closest_point_to_segment(centre, corners[i], corners[(i + 1) % 3])
		if nearest.distance_to(centre) < float(disc[1]) + LINK_GAP * _unit:
			return false
	return true


func _curve(a: Dictionary, b: Dictionary, control: Vector2) -> PackedVector2Array:
	var pa: Vector2 = _link_end(a)
	var pb: Vector2 = _link_end(b)
	var head := link_head(link_width(_unit), _unit)
	var start: Vector2 = pa if a["kind"] == "group" else _end_point(a, control, 4.0 * _unit)
	var end: Vector2 = pb if b["kind"] == "group" else _end_point(b, control, head)
	# At a group's end the curve's handle points straight out of the ring, so the
	# link comes in square to the arc.
	var c1 := control
	var reach := clampf(start.distance_to(end) * 0.35, 30.0 * _unit, 160.0 * _unit)
	if a["kind"] == "group":
		c1 = start + (start - _c).normalized() * reach
	# The way the head points: square into a group's arc, else at the node's middle. The curve ends at
	# the head's back coming in that way, and runs on straight to the
	# tip under the head, so the line meets the head along its middle on every bend.
	var into := (_c - end).normalized() if b["kind"] == "group" else ((b["pos"] as Vector2) - end).normalized()
	var back := end - into * head * (1.0 - HEAD_NOTCH)
	var c2 := back - into * (reach if b["kind"] == "group" else minf(reach, start.distance_to(back) * 0.3))
	# A step of about 6 px along the curve's frame (never fewer than 24), so a tight bend
	# shows no corners. And two more in its last step, where the curve turns into the
	# head's way (a long link's last step met the straight piece under its head at a corner).
	var steps := clampi(ceili((start.distance_to(c1) + c1.distance_to(c2) + c2.distance_to(back)) / (6.0 * _unit)), 24, 96)
	var ts: Array = []
	for i in steps + 1:
		if i == steps:
			ts.append(1.0 - 0.5 / steps)
			ts.append(1.0 - 0.2 / steps)
		ts.append(float(i) / steps)
	var points := PackedVector2Array()
	for t: float in ts:
		var u := 1.0 - t
		points.append(start * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + back * t * t * t)
	points.append(end)
	return points


# ---------------------------------------------------------------------------- refresh

## Each node's state from the game: `value_of(row)` and `before_of(row)` read result rows
## (a "-" in front negates), `lever_of(name)` a lever's setting and `start_of(name)` where it
## began, `pending` the changes waiting. Nodes that moved notably pulse. A
## group's "state" is its approval's "good", "mixed" or "bad", or "none".
func refresh(value_of: Callable, before_of: Callable, lever_of: Callable, start_of: Callable, pending: Dictionary, pulse := false) -> void:
	finish_laying()
	# Policies come onto the board and leave it as bills pass.
	var relayout := _sync(lever_of, pending, value_of)
	var regroup := false
	var refigured := false
	var reworth := false  # a policy's money first known, which orders the names (keeps_before)
	# What each statistic and group showed before the month, for the motion to it.
	var motion := pulse and _moving()
	var before := {}
	if motion:
		_freeze_moves()
		for key in nodes:
			var n: Dictionary = nodes[key]
			if n["kind"] in ["indicator", "group"]:
				before[key] = [shown_value(n), shown_fraction(n), int(n.get("trend", 0))]
	var policies_moved := false  # a policy is drawn otherwise than it was
	for key in nodes:
		var n: Dictionary = nodes[key]
		if n["kind"] == "policy":
			var drawn := _policy_look(n)
			reworth = _read_policy(n, lever_of, start_of, pending, relayout or pulse) or reworth
			policies_moved = policies_moved or _policy_look(n) != drawn
		elif n["kind"] in ["indicator", "group"]:
			_read_figure(n, value_of, before_of, pulse)
			if n["kind"] == "indicator":
				refigured = _read_indicator(n, value_of, start_of) or refigured
			else:
				regroup = _read_group(n, value_of, start_of) or regroup
	# A statistic that is over before the board has shown it (a game loaded late) keeps its place too, with the
	# room its first figure takes.
	for key in _over:
		refigured = _read_indicator(_over[key][0], value_of, start_of) or refigured
	if motion:
		_move_from(before)
	if not _pulses.is_empty():
		_wake()
	# A figure under a name wider than the room kept for it has the names placed
	# again, round those that need not move (never by the frame: once in a month at most).
	# And one that has shrunk below it, from where the layout set them (_relabel).
	var outgrown := false
	for key in nodes:
		var n: Dictionary = nodes[key]
		if n.get("figured", false) and n.get("rest", false) and _figure_room(n) != float(n.get("figure_room", 0.0)):
			outgrown = true
	# The policies in force when the game began are taken again when the board changes and each month
	# (the first month's settings are known only once it has run).
	var unlaid := _start_set.is_empty()
	var rebase := (relayout or regroup or pulse or unlaid) and _take_start(lever_of, start_of)
	if regroup or refigured or reworth or (rebase and unlaid) or _laid_sig == "":
		layout()
	elif relayout or rebase:
		_relayout_smoothly()  # the nodes that move glide to their places
	elif outgrown:
		_relabel()
	_speak()  # the lit node's figure, for a screen reader, as it now stands
	_renamed()  # a law moved, a bill put or passed: which policies are named at rest
	# A month moves the figures; the policies only when a bill has. The other layers change only
	# when the board is laid out again.
	if regroup or refigured or reworth or relayout or rebase or outgrown:
		queue_layers()
	else:
		if policies_moved:
			_redraw([_policy_layer, _name_layer])
		if not in_motion():
			_redraw_figures()  # else the motion draws them, from as they stand


## A policy's gauge, words and money. True when its money, which orders the names, is new;
## `again` has the money reckoned again.
func _read_policy(n: Dictionary, lever_of: Callable, start_of: Callable, pending: Dictionary, again: bool) -> bool:
	var lever: String = n["levers"][0]
	var entry: Dictionary = _entries.get(lever, {})
	var now: Variant = lever_of.call(lever)
	var start: Variant = start_of.call(lever)
	n["fraction"] = _gauge(entry, now, start)
	n["pending"] = -1.0
	n["waiting"] = 0
	for l in n["levers"]:
		if pending.has(l):
			n["waiting"] += 1
	if pending.has(lever):
		n["pending"] = _gauge(entry, pending[lever], start)
	# Which of its levers stand away from where the game began (the 2024
	# settings), and which way; and which way a change waiting would move each. Only these
	# draw a line to a group.
	n["start_fraction"] = _gauge(entry, start, start) if start != null else -1.0
	var away := {}
	var ahead := {}
	for l in n["levers"]:
		var l_now: Variant = lever_of.call(l)
		var l_start: Variant = start_of.call(l)
		if l_now != null and l_start != null and lever_way(l_start, l_now) != 0.0:
			away[l] = lever_way(l_start, l_now)
		if pending.has(l) and lever_way(l_now, pending[l]) != 0.0:
			ahead[l] = lever_way(l_now, pending[l])
	n["away"] = away
	n["ahead"] = ahead
	var reworth := false
	if again or not n.has("money"):
		var money := _money(n, start_of)
		if money != float(n.get("money", -1.0)):
			n["money"] = money
			reworth = _two_rows
	n["value"] = fmt.value(entry, now, false, false) if fmt != null and now != null else ""
	if n.get("ghost", false):
		n["fraction"] = -1.0
		n["value"] = "to be introduced: %s" % fmt.value(entry, pending[lever], false, false) if fmt != null else ""
	elif pending.has(lever) and is_off(n, pending[lever]):
		n["value"] += " · to be repealed"
	# Its further settings that stand away from the start or have a bill waiting: the one, or how many.
	var moved := Array(n["levers"]).slice(1).filter(func(l): return away.has(l) or ahead.has(l))
	if moved.size() == 1 and fmt != null:
		var further: Dictionary = _entries.get(moved[0], {})
		n["value"] += " · %s: %s" % [further.get("label", moved[0]), fmt.value(further, pending.get(moved[0], lever_of.call(moved[0])), false, false)]
	elif moved.size() > 1:
		n["value"] += " · %d more settings moved" % moved.size()
	return reworth


## A statistic's or a group's figure and how it moved since the month before.
func _read_figure(n: Dictionary, value_of: Callable, before_of: Callable, pulse: bool) -> void:
	var entry: Dictionary = _entries.get(n["name"], {})
	var now: Variant = value_of.call(n["row"])
	var was: Variant = before_of.call(n["row"])
	n["value"] = fmt.value(entry, now, true, false) if fmt != null else ""
	n["trend"] = 0
	# Before the first month there is nothing to show yet, and it says so.
	n["change"] = "awaiting the first month's figures" if now == null else ""
	if now != null and was != null and typeof(now) != TYPE_BOOL:
		var d := float(now) - float(was)
		var scale := maxf(absf(float(was)), 1e-9)
		var notable := absf(d) * 100.0 >= 0.1 if fmt != null and fmt.is_rate(entry) else absf(d) / scale >= 0.005
		n["trend"] = 0 if d == 0.0 else (1 if d > 0.0 else -1)
		n["change"] = fmt.change(entry, d, now) if fmt != null else ""  # beside its figure, in its places
		if pulse and notable:
			_pulses[n["key"]] = 0.0
	# A figure that means nothing now (no exit day ahead, no whips' count yet) is a dash.
	if not is_known(n, value_of):
		n["value"] = "–"
		n["change"] = ""
		n["trend"] = 0


## A statistic's state. True when the figure the layout keeps room for is new.
func _read_indicator(n: Dictionary, value_of: Callable, start_of: Callable) -> bool:
	var now: Variant = value_of.call(n["row"])
	n["state"] = indicator_state(str(n["better"]))
	# The figure of the game's first month, which the layout keeps room
	# for (_figure_room), once it is known.
	if not n.has("start_figure") and now != null and fmt != null:
		var row := str(n["row"])
		var first: Variant = start_of.call(row.trim_prefix("-"))
		if first is float and row.begins_with("-"):
			first = -first  # a row the scenario shows turned round
		n["start_figure"] = fmt.value(_entries.get(n["name"], {}), first if first != null else now, true, false)
		return true
	return false


## A group's approval and its share of adults. True when its share is new.
func _read_group(n: Dictionary, value_of: Callable, start_of: Callable) -> bool:
	var now: Variant = value_of.call(n["row"])
	# The arc shows approval; a group whose approval is nought for a
	# reason the scenario gives (no governing candidate stands) shows a dash.
	n["fraction"] = clampf(float(now), 0.0, 1.0) if now != null else -1.0
	if now != null and absf(float(now)) < 0.0005 and str(n.get("note", "")) != "":
		n["value"] = "–"
		n["change"] = ""
		n["trend"] = 0
		n["fraction"] = -1.0
	var f: float = n["fraction"]
	n["state"] = "none" if f < 0.0 else ("good" if f >= approval_good else ("bad" if f < approval_bad else "mixed"))
	# The arcs take their lengths from the shares once they are first
	# known, and keep them, so the ring never shifts from month to month.
	# The shares of the game's first month, so a loaded game has the same
	# arcs as the game that was saved.
	var share_row := str(n.get("share", ""))
	var share: Variant = null
	if share_row != "" and value_of.call(share_row) != null:
		share = start_of.call(share_row)
		if share == null or (share is float and is_nan(share)):
			share = value_of.call(share_row)
	if share != null and float(n["share_value"]) < 0.0:
		n["share_value"] = float(share)
		return true
	return false


## Sets in motion what each statistic and group shows, from what it showed `before` the month.
func _move_from(before: Dictionary) -> void:
	for key in before:
		if not nodes.has(key):
			continue
		var n: Dictionary = nodes[key]
		var b: Array = before[key]
		var m: Dictionary = {}
		if str(b[0]) != str(n["value"]):
			m["value"] = b[0]
		if n["kind"] == "group" and float(b[1]) >= 0.0 and float(n["fraction"]) >= 0.0 and float(b[1]) != float(n["fraction"]):
			m["fraction"] = b[1]
		if int(b[2]) != int(n["trend"]):
			m["trend"] = b[2]
		if m.is_empty():
			_moves.erase(key)
		else:
			_moves[key] = m
	_start_motion()


## Takes the policies in force when the game began, which the layout starts from. True when the
## board stands on others. A board laid out before the start was known does so only where the
## policies it was laid out with are not those of the start.
func _take_start(lever_of: Callable, start_of: Callable) -> bool:
	var base := {}
	for a in areas:
		for key in a.get("all", []):
			var n := policy_node(key)
			var lever: String = n["levers"][0]
			var at: Variant = start_of.call(lever)
			if not is_off(n, at if at != null else lever_of.call(lever)):
				base[key] = true
	if base == _start_set:
		return false
	var unlaid := _start_set.is_empty()
	_start_set = base
	_order_nodes()
	return not unlaid or areas.any(func(a): return a.get("all", []).any(func(key): return base.has(key) != _laid.has(key)))


## All that a refresh sets of what is drawn of a policy (_draw_policy).
static func _policy_look(n: Dictionary) -> Array:
	return [n.get("ghost"), n.get("fraction"), n.get("pending"), n.get("waiting"), n.get("start_fraction"), (n.get("away", {}) as Dictionary).is_empty()]


## A policy's money a year when the game began, in minor units: what its own settings spend or
## raise; for a tax or a benefit set by a rate, the row of its name that adds it up (income_tax,
## universal_credit_total); nought where the game keeps no such figure.
func _money(n: Dictionary, start_of: Callable) -> float:
	var sum := 0.0
	for lever in n["levers"]:
		sum += _a_year(str(lever), start_of)
	if sum > 0.0:
		return sum
	var own := str(n["key"]).trim_prefix("policy:")
	for name in [own, own + "_total"]:
		if str(_entries.get(name, {}).get("kind", "lever")) != "lever":
			sum = maxf(sum, _a_year(name, start_of))
	return sum


func _a_year(name: String, start_of: Callable) -> float:
	var entry: Dictionary = _entries.get(name, {})
	var unit := str(entry.get("unit", ""))
	if not entry.get("money", false) or unit.count("/") != 1:
		return 0.0
	var times: float = {"month": 12.0, "year": 1.0}.get(unit.get_slice("/", 1), 0.0)
	if times == 0.0:
		return 0.0
	var at: Variant = start_of.call(str(entry["row"]) if str(entry.get("row", "")) != "" else name)
	return absf(float(at)) * times if at is float or at is int else 0.0


## An indicator's colour is what kind of thing it measures: "better" (green)
## for a good thing (`better = "high"`), "worse" (red) for a bad thing ("low"), "steady"
## (blue) for the rest. How it has moved is the trend badge's to say.
static func indicator_state(better: String) -> String:
	return {"high": "better", "low": "worse"}.get(better, "steady")


## Lays the board out again with the nodes gliding to their new places (the
## groups take their sizes once their shares are first known), so nothing jumps.
func _relayout_smoothly() -> void:
	var before := _places_now()
	# A node that came onto the board appears where it is set.
	for key in nodes:
		if not _laid.has(key):
			before.erase(key)
	layout()
	_glide(before)


## What of a node's name the layout sets.
const NAME_FIELDS := ["ring_f", "label_rect", "lines", "rest", "leader", "name_place", "name_at", "name_pos", "name_half", "align", "figure_room"]


## Those of a node's `fields` that it has.
static func _picked(n: Dictionary, fields: Array) -> Dictionary:
	var out := {}
	for field in fields:
		if n.has(field):
			out[field] = n[field]
	return out


## Where every node stands now, its size and its name, for _glide
## (and where each area begins, under "areas").
func _places_now() -> Dictionary:
	var before := {}
	for key in nodes:
		var n: Dictionary = nodes[key]
		var kept := [n["pos"], n["r"]]
		for field in NAME_FIELDS:
			kept.append(n.get(field))
		before[key] = kept
	before["areas"] = areas.map(func(a): return [a.get("from", 0.0), a.get("to", 0.0)])
	return before


## The nodes that moved since `before` glide from there to their new places.
func _glide(before: Dictionary) -> void:
	var after := {}
	for key in nodes:
		if before.has(key) and before[key][0] != Vector2.ZERO and (before[key][0] != nodes[key]["pos"] or before[key][1] != nodes[key]["r"]):
			after[key] = [nodes[key]["pos"], nodes[key]["r"]]
	if after.is_empty() or DisplayServer.get_name() == "headless":
		return
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide_tween = tween  # the next layout stops it, so it cannot undo that layout
	tween.tween_method(func(k: float) -> void:
		for key in after:
			if nodes.has(key):
				nodes[key]["pos"] = (before[key][0] as Vector2).lerp(after[key][0], k)
				nodes[key]["r"] = lerpf(before[key][1], after[key][1], k)
		if _link_key != "":
			_tessellate()
		queue_layers(), 0.0, 1.0, 0.3)


## How the names now stand, to go back to: every place, the faults and the names with no clear place.
func _standing_now() -> Array:
	return [_places_now(), _label_faults, _hard]


func _back_to(stood: Array) -> void:
	_restore(stood[0])
	_label_faults = stood[1]
	_hard = stood[2]


## Puts every node, its name and the areas back where `_places_now` found them.
func _restore(before: Dictionary) -> void:
	for key in before:
		if nodes.has(key):
			var n: Dictionary = nodes[key]
			var kept: Array = before[key]
			n["pos"] = kept[0]
			n["r"] = kept[1]
			for i in NAME_FIELDS.size():
				if kept[i + 2] == null:
					n.erase(NAME_FIELDS[i])
				else:
					n[NAME_FIELDS[i]] = kept[i + 2]
	var ends: Array = before["areas"]
	var moved := false
	for i in mini(ends.size(), areas.size()):
		moved = moved or areas[i].get("from", 0.0) != ends[i][0] or areas[i].get("to", 0.0) != ends[i][1]
		areas[i]["from"] = ends[i][0]
		areas[i]["to"] = ends[i][1]
	if moved:
		_set_rim()


## The areas' arcs and names along the rim, and the spokes between them, from where
## each area begins and ends.
func _set_rim() -> void:
	_clear_rim()
	for a in areas:
		_name_area(a)


## Where `value` of a policy's first lever falls on its gauge (0 to 1, -1 for none).
func gauge_at(key: String, value: Variant, start_value: Variant) -> float:
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty() or n["kind"] != "policy" or (n["levers"] as PackedStringArray).is_empty():
		return -1.0
	return _gauge(_entries.get(str(n["levers"][0]), {}), value, start_value)


## Where a setting sits in its range, 0 to 1, for the gauge. Spending lines have ranges far
## wider than play (up to ten times the start); a gauge over those would never move, so for
## a range more than four times the start the gauge reads 0 to twice the start.
func _gauge(entry: Dictionary, v: Variant, start_value: Variant) -> float:
	if v == null or not entry.get("has_range", false):
		return -1.0
	var lo := float(entry["min"])
	var hi := float(entry["max"])
	var start := float(start_value) if start_value != null else 0.0
	if start > 0.0 and lo == 0.0 and hi > 4.0 * start:
		hi = 2.0 * start
	if hi <= lo:
		return -1.0
	return clampf((float(v) - lo) / (hi - lo), 0.0, 1.0)


# ---------------------------------------------------------------------------- motion

## Whether a month's change moves into place: only on a board shown on a screen (a run
## without a display, the checks, reads the new state at once), and never on the key's samples.
func _moving() -> bool:
	return not demo and is_inside_tree() and DisplayServer.get_name() != "headless"


## A motion stopped part-way (the next month came first) is held where it stands, so
## the next one starts from what the player sees. `_start_motion` always follows.
func _freeze_moves() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if _move_k >= 1.0:
		_moves.clear()
	for key in _moves.keys():
		var m: Dictionary = _moves[key]
		var held := {}
		if key == "centre":
			if m.has("figure"):
				held["figure"] = shown_figure()
			if m.has("rim"):
				held["rim"] = shown_rim()
			if m.has("seats"):
				held["seats"] = shown_seats()
		elif nodes.has(key):
			if m.has("value"):
				held["value"] = shown_value(nodes[key])
			if m.has("fraction"):
				held["fraction"] = shown_fraction(nodes[key])
		if held.is_empty():
			_moves.erase(key)
		else:
			_moves[key] = held
	_move_k = 0.0


## Runs what has moved from where it was to where it is now: 0.35 s, easing out. It takes
## no input and blocks none. Each step redraws the node layer alone; at the end the motion is
## cleared and nothing is redrawn again until something changes.
func _start_motion() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if _moves.is_empty() or not is_inside_tree():
		_moves.clear()
		_move_k = 1.0
		return
	_move_k = 0.0
	_move_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_move_tween.tween_method(func(k: float) -> void:
		_move_k = k
		_redraw_figures(), 0.0, 1.0, MOVE_TIME)
	_move_tween.tween_callback(func() -> void:
		_moves.clear()
		_move_k = 1.0
		_redraw_figures())
	# From the next frame: this one has the month's own work, and would draw what is shown already.
	var tween := _move_tween
	tween.pause()
	get_tree().process_frame.connect(func() -> void:
		if tween.is_valid():
			tween.play(), CONNECT_ONE_SHOT)


## True while a month's change is still moving into place (for the checks).
func in_motion() -> bool:
	return _move_k < 1.0 and not _moves.is_empty()


## A figure as drawn: counted from last month's while the motion runs.
func _counted(key: String, field: String, now: String) -> String:
	var m: Dictionary = _moves.get(key, {})
	if _move_k >= 1.0 or not m.has(field):
		return now
	return count_between(str(m[field]), now, _move_k)


## A node's figure as drawn.
func shown_value(n: Dictionary) -> String:
	return _counted(str(n["key"]), "value", str(n.get("value", "")))


## A group's gauge as drawn.
func shown_fraction(n: Dictionary) -> float:
	var m: Dictionary = _moves.get(n["key"], {})
	if _move_k >= 1.0 or not m.has("fraction"):
		return float(n.get("fraction", -1.0))
	return lerpf(float(m["fraction"]), float(n["fraction"]), _move_k)


## The centre's approval figure as drawn.
func shown_figure() -> String:
	return _counted("centre", "figure", str(centre.get("figure", "–")))


## The centre's seats line as drawn.
func shown_seats() -> String:
	return _counted("centre", "seats", str(centre.get("seats", "")))


## The part of the term gone, as the centre's rim draws it.
func shown_rim() -> float:
	var m: Dictionary = _moves.get("centre", {})
	var now := term_gone()
	if _move_k >= 1.0 or not m.has("rim") or now < 0.0 or float(m["rim"]) < 0.0:
		return now
	return lerpf(float(m["rim"]), now, _move_k)


## How much of the term has passed, 0 to 1, from the months to the election the centre
## names ("Election in 54 months", "Election this month"); -1 when it names none (out of office).
func term_gone() -> float:
	var words := str(centre.get("election", ""))
	var left := -1
	if centre.has("months"):
		left = int(centre["months"])
	elif words.begins_with("Election"):
		var found := _months_said.search(words)
		left = int(found.get_string(1)) if found != null else (1 if words.contains("next month") else 0)
	if left < 0:
		return -1.0
	return clampf(1.0 - float(left) / float(maxi(term, 1)), 0.0, 1.0)


## A figure part-way from `from` to `to` (k from 0 to 1), its numbers counted in the
## places and form of `to`: "33.1%" to "33.9%" reads "33.5%" half-way. Two figures not of one form
## ("£980m" and "£1.02bn") give `to` at once.
func count_between(from: String, to: String, k: float) -> String:
	if k >= 1.0 or from == to:
		return to
	var a := _number.search_all(from)
	var b := _number.search_all(to)
	if a.is_empty() or a.size() != b.size() or _number.sub(from, "#", true) != _number.sub(to, "#", true):
		return to
	var out := ""
	var at := 0
	for i in b.size():
		var said := b[i].get_string()
		var dot := said.find(".")
		var places := said.length() - dot - 1 if dot >= 0 else 0
		var v := lerpf(_figure(a[i].get_string()), _figure(said), k)
		var text := Format.grouped(v, places)
		if not said.contains(","):
			text = text.replace(",", "")
		out += to.substr(at, b[i].get_start() - at) + text
		at = b[i].get_end()
	return out + to.substr(at)


static func _figure(said: String) -> float:
	return said.replace("\u2212", "-").replace("\u2060", "").replace(",", "").to_float()


# ---------------------------------------------------------------------------- drawing

func _alpha(key: String) -> float:
	if searching and not matches.has(key) and key != "centre":
		return 0.18  # faded further
	# An area open: its policies and the statistics they move stand out, the rest fades.
	if open_area != "" and not _open_set.has(key) and not _open_lit.has(key):
		return 0.18
	var focus := focus_key()
	if focus == "" or focus == "centre" or not _dim:
		return 1.0
	if key == focus or _linked.has(key):
		return 1.0
	return 0.18  # faded further


## The colour of a state: an indicator's, a group's approval, a link's tone.
static func state_colour(state: String) -> Color:
	match state:
		"better", "good":
			return Palette.BETTER
		"worse", "bad":
			return Palette.WORSE
		"mixed":
			return Palette.MIXED
		"none":
			return Palette.NO_FIGURE
		"plain":
			return Color(Palette.INK, 0.6)  # 3 to 1 on the paper to its darkest corner
	return Palette.STEADY


var _base_memo := []
var _base_items: Array = []  # each arc's pieces (PackedVector2Array) and ticks ([from, to]), in order


## True when a point is in any of the boxes.
static func _in_any(boxes: Array[Rect2], p: Vector2) -> bool:
	for r in boxes:
		if r.has_point(p):
			return true
	return false


## A piece of an area's arc left between two names is drawn only when it is long enough to read as
## a line, in pixels.
const RUN_LEAST := 16.0


## How long a line of points is, in pixels.
static func _run_length(run: PackedVector2Array) -> float:
	var out := 0.0
	for i in range(1, run.size()):
		out += run[i].distance_to(run[i - 1])
	return out


## No faint dotted guides along the two rings, nor dotted spokes between the areas: a dotted line is what the
## board draws for a link for the worse. The rim's arcs, with
## their ticks and names, already part the areas.
func _draw_base() -> void:
	# Each area's arc along the rim, with ticks at its ends; its name set along it.
	# The arc breaks behind a label that crosses it, as it does behind the name.
	var labels: Array[Rect2] = []
	for key in order:
		if nodes[key].get("rest", false):
			labels.append((nodes[key]["label_rect"] as Rect2).grow(4.0))
	# The arcs' pieces are worked out again only when the arcs or the names move.
	var memo := [labels, _arcs.duplicate(), _arc_ends.duplicate(), _c]
	if memo != _base_memo:
		_base_memo = memo
		_base_items.clear()
		for k in _arcs.size():
			var pts: PackedVector2Array = _arcs[k]
			if pts.size() > 1:
				var run := PackedVector2Array()
				var whole := []  # the pieces long enough to draw
				for j in pts.size() + 1:
					var p: Vector2 = pts[mini(j, pts.size() - 1)]
					var halfway: Vector2 = (p + pts[j - 1]) / 2.0 if j > 0 else p
					if j == pts.size() or _in_any(labels, p) or _in_any(labels, halfway):
						if _run_length(run) >= RUN_LEAST:
							whole.append(run)
						run = PackedVector2Array()
					else:
						run.append(p)
				_base_items.append_array(whole)
				# A tick at the area's end, where its arc reaches it.
				var end := pts[0] if _arc_ends[k] == 0 else pts[-1]
				var n := (end - _c).normalized()
				if whole.any(func(r: PackedVector2Array) -> bool: return r[0] == end or r[-1] == end):
					_base_items.append([end - n * 4.0, end + n * 4.0])
	var ink := Color(Palette.INK, 0.55)
	for item in _base_items:
		if item is PackedVector2Array:
			_base.draw_polyline(item, ink, 1.5, true)
		else:
			_base.draw_line(item[0], item[1], ink, 1.5)
	var font := Palette.display_turned(600, 2)
	# An area's name opens it. It stays in ink, with a small chevron after it; under the
	# pointer its band takes the hover tint (and the pointer the hand), and the open area's stands
	# in the chosen tint with its ink edge; the others fade while one is open.
	var colours := []
	colours.resize(_rim.size())
	colours.fill(Palette.INK)
	var chevrons := []  # [glyph, colour] of each area's last letter
	for a in areas:
		var band: PackedVector2Array = a.get("band", PackedVector2Array())
		var name := str(a["name"])
		var colour := Palette.INK
		if open_area != "" and name != open_area:
			colour = Color(colour, 0.35)
		if band.size() > 2 and name == open_area:
			_base.draw_colored_polygon(band, Palette.CHOSEN)
			_base.draw_polyline(_closed(band), Palette.INK, 1.0, true)
		elif band.size() > 2 and name == area_hover:
			_base.draw_colored_polygon(band, Palette.HOVER)
		var last := mini(int(a.get("rim_to", 0)), _rim.size()) - 1
		for i in range(int(a.get("rim_from", 0)), last + 1):
			colours[i] = colour
		if last >= int(a.get("rim_from", 0)):
			var counted: Array = a.get("count_glyphs", [])
			for g in counted:
				_draw_glyph(font, g, Color(Palette.MUTED, colour.a))
			chevrons.append([counted[-1] if not counted.is_empty() else _rim[last], Color(colour, colour.a * 0.7)])
	for i in _rim.size():
		_draw_glyph(font, _rim[i], colours[i])
	for c in chevrons:
		var g: Array = c[0]
		var s := float(g[4]) * 0.34
		var x := float(g[3]) / 2.0 + 3.0 * _unit + s * 0.5
		_base.draw_set_transform(g[1], g[2], Vector2.ONE)
		_base.draw_polyline(PackedVector2Array([Vector2(x - s * 0.3, -s * 0.6), Vector2(x + s * 0.3, 0.0), Vector2(x - s * 0.3, s * 0.6)]), c[1], maxf(1.5, 1.5 * _unit), true)
	for g in _families:
		_draw_glyph(font, g, Palette.MUTED)
	_base.draw_set_transform(Vector2.ZERO)


## One letter of a name set along the rim: [letter, place, turn, width, size].
func _draw_glyph(font: Font, g: Array, colour: Color) -> void:
	_base.draw_set_transform(g[1], g[2], Vector2.ONE)
	_base.draw_string(font, Vector2(-g[3] / 2.0, g[4] * 0.36), g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, g[4], colour)


## A line closed: its first point again at its end.
static func _closed(line: PackedVector2Array) -> PackedVector2Array:
	var out := line.duplicate()
	out.append(line[0])
	return out


func _draw_links() -> void:
	var flowing := hover != "" and input_enabled
	for link in _links:
		var points: PackedVector2Array = link["points"]
		var count := maxi(2, int(ceil(points.size() * _draw_in)))
		var pts := points.slice(0, count) if count < points.size() else points
		var colour := state_colour(str(link.get("tone", "plain")))
		colour.a *= _link_fade
		# One stroke for every link; how strong it is shows in the order the links are
		# chosen and in how fast its dots or dashes run.
		var width := link_width(_unit)
		var tone := str(link.get("tone", "plain"))
		# The line stops where its head begins, so a hollow head is clear inside and
		# a line ends square under a solid one.
		# It stops just inside the notch at the head's back, so no end shows past the
		# head or beside the notch, and none shows through a hollow head.
		var head := link_head(width, _unit)
		var whole := _draw_in >= 1.0 and pts.size() >= 3
		if whole:
			var cut := line_stop(head)
			if link_form(tone) == "dots":
				cut = head + link_dots(width, _unit).x * 1.5  # no dot inside the hollow head
			pts = _trim_end(pts, cut)
		# Three forms, told apart without colour (`link_form`): for the better an
		# unbroken line, for the worse round dots well apart with nothing under them, for neither
		# (and a link not yet measured) dashes over a faint line. Long
		# and short dashes look the same to a reader who does not see red from green. While pointed at, the dots and dashes run, faster for a
		# stronger link; the line cannot, and its head says the way (still while a
		# popup holds them). No form costs more to draw than the dashes did.
		var phase := _flow * (30.0 + 50.0 * float(link["strength"])) * _unit if flowing else 0.0
		match link_form(tone):
			"line":
				_link_layer.draw_polyline(pts, colour, width, true)
			"dots":
				var dot := link_dots(width, _unit)
				_dots(pts, colour, dot.x, dot.y, phase)
			_:
				var dash := link_dash(tone)
				_link_layer.draw_polyline(pts, Color(colour, 0.28 * _link_fade), width, true)
				_dashes(pts, colour, width, dash.x * _unit, dash.y * _unit, phase)
		if whole:
			var tip := points[points.size() - 1]
			# Along the curve's end, which comes in on the line to the node's middle (to a
			# group's arc, square to it).
			var dir := (tip - points[points.size() - 2]).normalized()
			var target: Dictionary = nodes.get(link["to"], {})
			if target.get("kind", "group") != "group":
				dir = ((target["pos"] as Vector2) - tip).normalized()  # at the node's middle
			# A link whose last points meet has no way to point: its head was drawn with
			# NaN corners, with a warning on each frame drawn.
			if dir != Vector2.ZERO:
				_arrowhead(_link_layer, tip, dir, width, colour, link_head_hollow(tone))
			if link.has("tag_at"):
				_sign_tag(_link_layer, link["tag_at"], float(link["sign"]) >= 0.0, colour, _link_fade)


## The head of a link's arrow at `tip`, pointing along `dir`.
## Hollow (its outline) on a link for the worse, as every mark for the worse is.
## One size for both (`link_head`), large enough that the hollow head's hole stays open
## at the thinnest link on the smallest screen.
## A narrow dart with a shallow notch at its back (`head_shape`), its tip exactly on
## the link's end. It is drawn from its exact corners at the screen's own pixels, turned to the
## link's way before it is made, so it is as sharp at a slant as upright.
func _arrowhead(canvas: CanvasItem, tip: Vector2, dir: Vector2, width: float, colour: Color, hollow := false) -> void:
	var to_screen := Palette.pixel_transform(canvas)
	var scale := to_screen.get_scale().x
	var head := link_head(width, _unit)
	var rings := head_shape(to_screen * tip, dir, head * scale, link_head_edge(head) * scale, hollow)
	var made := Palette.shape_texture(rings)
	var box: Rect2 = made[1]
	var back := to_screen.affine_inverse()
	canvas.draw_texture_rect(made[0], Rect2(back * box.position, box.size / scale), false, colour)


## A link's head as rings of points (`Palette.shape_texture`): its tip at `tip`,
## pointing along `dir`, `head` long and HEAD_SPREAD of that each side, its back notched HEAD_NOTCH
## of its length; hollow, its outline `edge` thick inside that edge, mitred.
static func head_shape(tip: Vector2, dir: Vector2, head: float, edge: float, hollow: bool) -> Array:
	var along := dir.normalized()
	var side := along.orthogonal()
	var back := tip - along * head
	var outer := PackedVector2Array([tip, back + side * head * HEAD_SPREAD, tip - along * head * (1.0 - HEAD_NOTCH), back - side * head * HEAD_SPREAD])
	return [outer, Palette.inset(outer, edge)] if hollow else [outer]


## A link's points with `cut` taken off its end, the last point moved back along it.
static func _trim_end(pts: PackedVector2Array, cut: float) -> PackedVector2Array:
	var out := pts.duplicate()
	var left := cut
	while out.size() > 2:
		var last := out[out.size() - 1]
		var before := out[out.size() - 2]
		var step := last.distance_to(before)
		if step > left:
			out[out.size() - 1] = last.lerp(before, left / step)
			return out
		left -= step
		out.remove_at(out.size() - 1)
	return out


## A link's arrowhead: its length for a link `width` across at the board's `unit`, the
## same for a solid head and a hollow one; its half-base is HEAD_SPREAD of its length.
## A narrow dart, 1.56 times as long as it is wide, its
## back notched a tenth of its length; 4.5 of the link's widths long, and never under 17 px, the
## least at which a hollow head's hole stays 2 px from its middle to its edge.
const HEAD_SPREAD := 0.32
const HEAD_NOTCH := 0.1


static func link_head(width: float, unit: float) -> float:
	return maxf(maxf(width * 4.5, 17.0 * unit), 17.0)


## How far back from the tip a link's line stops under a head `head` long: half a pixel
## inside the notch at its back, so the line's end is hidden in a solid head and meets a hollow
## one's outline there.
static func line_stop(head: float) -> float:
	return head * (1.0 - HEAD_NOTCH) - 0.5


## Every link's one stroke, at the board's `unit`, on a half pixel.
static func link_width(unit: float) -> float:
	return maxf(1.5, snappedf(2.0 * unit, 0.5))


## The outline of a hollow head.
## A twelfth of the head's length, never under 1.5 px: about the link's own weight.
static func link_head_edge(head: float) -> float:
	return maxf(1.5, head / 12.0)


## The radius of the circle that fits in a hollow head's hole, in px: what shows it is
## hollow (contrast.gd holds it at 2 px or more at every link's width and every size of screen).
## The head is a notched dart: the circle's middle lies on its axis, held in by the
## front sides and the notch.
static func link_head_hole(width: float, unit: float) -> float:
	var head := link_head(width, unit)
	var rings := head_shape(Vector2.ZERO, Vector2.RIGHT, head, link_head_edge(head), true)
	var hole: PackedVector2Array = rings[1]
	var best := 0.0
	for i in 400:
		var at := Vector2(-head * (i + 0.5) / 400.0, 0.0)
		if not Geometry2D.is_point_in_polygon(at, hole):
			continue
		var least := INF
		for k in hole.size():
			least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, hole[k], hole[(k + 1) % hole.size()])))
		best = maxf(best, least)
	return best


## A link's form by its tone: "line" for the better, "dots" for the worse, "dashes" for
## neither and for a link not yet measured (contrast.gd holds the three apart).
static func link_form(tone: String) -> String:
	match tone:
		"better":
			return "line"
		"worse":
			return "dots"
	return "dashes"


## The dots of a link for the worse, [radius, period] in px for a link `width` across
## at the board's `unit`: round, wider than the link would be, and at least two of their own
## widths apart, so they read as dots and not as a broken line; never closer than the dashes'
## period, so a link of dots is no more to draw than one of dashes.
static func link_dots(width: float, unit: float) -> Vector2:
	var radius := maxf(maxf(width * 0.55, 1.8 * unit), 1.75)  # smaller
	return Vector2(radius, maxf(LINK_PERIOD * unit, radius * 6.0))


## A link's dashes, [dash, gap] at a unit of 1, one period (23) for all.
## Only a link that is neither good nor bad (or not yet measured) is drawn in dashes now
## (`link_form`); the better is a line, the worse dots.
const LINK_PERIOD := 20.0  # closer


static func link_dash(_tone: String) -> Vector2:
	return Vector2(12.0, LINK_PERIOD - 12.0)


## Whether a link's arrowhead is drawn hollow: for the worse.
static func link_head_hollow(tone: String) -> bool:
	return tone == "worse"


## Which way a link moves what it reaches, as a glyph by its arrowhead: a small
## square of card with a plus (it rises) or a minus (it falls), so colour says good or bad
## and never also the direction.
## On a link that is neither good nor bad for what it reaches alone (`sign_tagged`),
## back along its own link (`place_link_tags`), and never under 14 px: they were "tiny and pile up
## on top of each other" where links arrive, and nobody was sure what they
## meant.
func _sign_tag(canvas: CanvasItem, at: Vector2, rise: bool, colour: Color, alpha := 1.0) -> void:
	var s := sign_half()
	var tag := Rect2(at - Vector2(s, s), Vector2(s, s) * 2.0)
	canvas.draw_rect(tag, Color(Palette.CARD, alpha))
	canvas.draw_rect(tag, colour, false, maxf(1.5, 2.0 * _unit))
	canvas.draw_line(at - Vector2(s * 0.55, 0), at + Vector2(s * 0.55, 0), colour, maxf(2.0, 2.2 * _unit))
	if rise:
		canvas.draw_line(at - Vector2(0, s * 0.55), at + Vector2(0, s * 0.55), colour, maxf(2.0, 2.2 * _unit))


## Half a sign tag's side.
func sign_half() -> float:
	return maxf(7.0, 7.0 * _unit)


## Whether a link wears the tag of its sign: only a measured link that is neither good
## nor bad for what it reaches (what it reaches has no better way). A link for the better or the
## worse says so by its dashes and its head, and what it reaches says by its ring which way is
## better, so "+" there was a second mark for one thing; the lit node's card says each figure
## ("Driven by": "Lowers it", "Raises it"). Where no way is better the tag is the one
## thing that says which way the link moves it.
static func sign_tagged(link: Dictionary) -> bool:
	return bool(link.get("measured", false)) and str(link.get("tone", "")) == "steady" and float(link.get("sign", 0.0)) != 0.0


## Each tagged link's tag, back along its own link from the arrowhead, the strongest
## link's nearest: the first place from TAG_BACK behind the arrowhead to half the link's length
## where it lies a gap of TAG_APART clear of every tag already placed, and clear of every disc and
## of the names of the nodes lit, else clear of the tags at least; a link with no such place shows
## none. Where links arrive together the tags so stand apart, each on its own link. The links' tags as boxes, for the tag of the lit node and the
## checks (`link_tag_boxes`).
func place_link_tags() -> void:
	_link_tags.clear()
	var half := sign_half()
	var names: Array = []
	for key in _linked:
		if nodes.has(key) and nodes[key]["kind"] != "group" and (nodes[key]["label_rect"] as Rect2).size != Vector2.ZERO:
			names.append(nodes[key]["label_rect"])
	var order_by := _links.duplicate()
	order_by.sort_custom(func(a, b): return float(a["strength"]) > float(b["strength"]))
	for link in order_by:
		link.erase("tag_at")
		if not sign_tagged(link):
			continue
		var pts: PackedVector2Array = link.get("points", PackedVector2Array())
		if pts.size() < 3:
			continue
		var head := link_head(link_width(_unit), _unit)
		var total := _run_length(pts)
		var fallback := Vector2.INF
		var placed := Vector2.INF
		var back := head + half + TAG_BACK * _unit
		while back <= maxf(total * 0.5, head + half * 2.0 + TAG_BACK * _unit):
			var at := _back_along(pts, back)
			var box := _square(at, half)
			back += 3.0
			if _link_tags.any(func(r): return (r as Rect2).grow(TAG_APART * _unit).intersects(box)):
				continue
			if fallback == Vector2.INF:
				fallback = at
			if nodes.values().any(func(m): return m["kind"] != "centre" and _rect_circle(box, m["pos"], float(m["r"]) + 2.0)):
				continue
			if names.any(func(r): return (r as Rect2).intersects(box)):
				continue
			placed = at
			break
		if placed == Vector2.INF:
			placed = fallback
		if placed != Vector2.INF:
			link["tag_at"] = placed
			_link_tags.append(_square(placed, half))


## How far behind its arrowhead a sign tag stands at the least, and the gap it keeps from
## another (at a unit of 1).
const TAG_BACK := 16.0
const TAG_APART := 8.0


## The point `back` px back along a line from its last point.
static func _back_along(pts: PackedVector2Array, back: float) -> Vector2:
	var walked := 0.0
	for i in range(pts.size() - 1, 0, -1):
		var step := pts[i].distance_to(pts[i - 1])
		if walked + step >= back and step > 0.0:
			return pts[i].lerp(pts[i - 1], (back - walked) / step)
		walked += step
	return pts[0]


## For the checks: the boxes of the sign tags on the links shown.
func link_tag_boxes() -> Array:
	return _link_tags.duplicate()


func _dashes(pts: PackedVector2Array, colour: Color, width: float, dash: float, gap: float, phase: float) -> void:
	var period := dash + gap
	var walked := fposmod(-phase, period)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var length := a.distance_to(b)
		var t := 0.0
		while t < length:
			var in_dash := fposmod(walked + t, period)
			var run := (dash - in_dash) if in_dash < dash else (period - in_dash)
			var stop := minf(length, t + run)
			if in_dash < dash:
				_link_layer.draw_line(a.lerp(b, t / length), a.lerp(b, stop / length), colour, width, true)
			t = stop + 0.001
		walked += length


## Round dots along a link, `period` apart from centre to centre, moved on by `phase`.
func _dots(pts: PackedVector2Array, colour: Color, radius: float, period: float, phase: float) -> void:
	var next := fposmod(phase, period)  # how far along the path the next dot stands
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var length := a.distance_to(b)
		while next <= length and length > 0.0:
			_link_layer.draw_circle(a.lerp(b, next / length), radius, colour, true, -1.0, true)
			next += period
		next -= length


## The policies on the board, but those on the open area's card (_draw_figures).
func _draw_policies() -> void:
	_pen = _policy_layer
	if _open_set.is_empty():
		_draw_card()  # an area closing: its card fading under the discs going home
	for key in order:
		if nodes[key]["kind"] == "policy" and not _open_set.has(key):
			_draw_policy(nodes[key], _alpha(key))


func _draw_nodes() -> void:
	_pen = _node_layer
	for key in order:
		var n: Dictionary = nodes[key]
		match n["kind"]:
			"indicator":
				_draw_indicator(n, _alpha(key))
			"group":
				_draw_group(n, _alpha(key))
			"centre":
				_draw_centre(n)
	# The lit node: a broad yellow ring between ink hairlines (one inside
	# too), under the labels, so its own name still reads.
	if lit != "" and nodes.has(lit) and not _open_set.has(lit):
		var ln: Dictionary = nodes[lit]
		_draw_lit_ring(ln, ln["r"] if ln["kind"] != "group" else _group_band * 0.75)
	# A small flag on each node a situation in force belongs to.
	for key in node_flags:
		if nodes.has(key) and not _open_set.has(key):
			_draw_node_flags(nodes[key], node_flags[key], _alpha(key))
	# The keyboard's ring, under the names: drawn over them it struck through the
	# figure of a tag set over its own node (Fuel duty's at 1366x768), which names it as well.
	if not _open_set.has(key_lit):
		_draw_key_ring()


## The ring round the lit node, whose own edge is `r` from its middle.
func _draw_lit_ring(n: Dictionary, r: float) -> void:
	var lr := r + 7.0 * _unit
	_pen.draw_arc(n["pos"], lr, 0, TAU, 64, Palette.WAITING, 5.0 * _unit, true)
	_pen.draw_arc(n["pos"], lr + 3.5 * _unit, 0, TAU, 64, Palette.INK, 1.5 * _unit, true)
	_pen.draw_arc(n["pos"], lr - 3.5 * _unit, 0, TAU, 64, Palette.INK, 1.0 * _unit, true)


## The policies' names, after every node, so no disc covers one.
func _draw_names() -> void:
	_pen = _name_layer
	for key in order:
		if nodes[key]["kind"] == "policy" and not _open_set.has(key) and key != hover:
			_draw_label(nodes[key])


func _draw_figures() -> void:
	_pen = _figure_layer
	for key in order:
		if nodes[key]["kind"] != "policy" and key != hover:
			_draw_label(nodes[key])
	# The tag of the node pointed at last, so no name lies over it.
	if nodes.has(hover) and not _open_set.has(hover):
		_draw_label(nodes[hover])
	if _open_set.is_empty():
		return
	# The open area's card over the board, its policies on it with their names.
	_draw_card()
	for key in _open_keys:
		if nodes.has(key):
			_draw_policy(nodes[key], _alpha(key))
	if _open_set.has(lit) and nodes.has(lit):
		_draw_lit_ring(nodes[lit], nodes[lit]["r"])
	if _open_set.has(key_lit):
		_draw_key_ring()
	for key in _open_keys:
		if nodes.has(key):
			_draw_label(nodes[key])


## The keyboard's ring, round the node the arrows are on while the board holds the
## keyboard by the keys (never after a click): the house focus colour (Palette.FOCUS, as every
## control's ring), at least 2 px, outside the node's gauge, badge-side clear; round a voter
## group, its arc and its approval together.
func _draw_key_ring() -> void:
	if not key_ring_shown():
		return
	var width := maxf(2.5, 3.0 * _unit)
	if is_area_key(key_lit):
		# Round an area's name on the rim, the band it stands in.
		var band: PackedVector2Array = area_named(key_lit.trim_prefix("area:")).get("band", PackedVector2Array())
		if band.size() > 2:
			_pen.draw_polyline(_closed(band), Palette.FOCUS, width, true)
		return
	var n: Dictionary = nodes[key_lit]
	if n["kind"] == "group" and _group_ring != null and n.has("f0"):
		var length := _group_ring.length()
		var past := 1.5 * _unit / length  # into the gap between two arcs, not over the next
		var band := _band(_group_ring, float(n["f0"]) - past, float(n["f1"]) + past, ring_reach() + 3.0 * _unit, -_group_band / 2.0 - 3.0 * _unit)
		_pen.draw_polyline(_closed(band), Palette.FOCUS, width, true)
		return
	var reach: float = n["r"] + 5.0 * _unit
	if n["kind"] == "centre":
		reach = n["r"] + 8.0 * _unit  # clear of the medallion's shadow, short of the families' names
	elif n["kind"] == "policy":
		reach = n["r"] + gauge_offset() + (GAUGE_WIDTH + 4.0) * _unit
	_pen.draw_arc(n["pos"], reach + width / 2.0, 0, TAU, 64, Palette.FOCUS, width, true)


## True while the keyboard's ring is drawn (for _draw_key_ring and the checks).
func key_ring_shown() -> bool:
	return by_key and (nodes.has(key_lit) or _area_lit()) and has_focus(true)


## True while the keys are on an area's name.
func _area_lit() -> bool:
	return is_area_key(key_lit) and area_named(key_lit.trim_prefix("area:")).has("band")


## A pennant per situation at a node's upper left, on a staff, in its tone.
func _draw_node_flags(n: Dictionary, tones: Array, a: float) -> void:
	var s := _flag_size(n)
	for i in tones.size():
		var foot := _flag_foot(n, i)
		var top := foot + Vector2(0, -s * 2.0)
		_pen.draw_line(foot, top, Color(Palette.INK, a), maxf(1.5, 1.4 * _unit))
		var colour: Color = {"good": Palette.BETTER, "bad": Palette.WORSE}.get(str(tones[i]), Palette.STEADY)
		var cloth := PackedVector2Array([top, top + Vector2(-s * 1.4, s * 0.1), top + Vector2(-s * 1.0, s * 0.5), top + Vector2(-s * 1.4, s * 0.9), top + Vector2(0, s)])
		if flag_hollow(str(tones[i])):
			# A bad situation's flag is hollow, card stock edged in its red (rule 17), as
			# the strip's pennant, which says it in words, cannot be: its words stand on its fill.
			_pen.draw_colored_polygon(cloth, Color(Palette.CARD, a))
			cloth.append(top)
			_pen.draw_polyline(cloth, Color(colour, a), maxf(2.0, 1.8 * _unit), true)
			continue
		_pen.draw_colored_polygon(cloth, Color(colour, a))
		cloth.append(top)
		_pen.draw_polyline(cloth, Color(Palette.INK, a), maxf(1.0, _unit), true)


## Whether a situation's flag on the board is drawn hollow: a bad situation.
static func flag_hollow(tone: String) -> bool:
	return tone == "bad"


## A node's flags: the size of one, where the i-th one's pole stands, and the box
## it takes (its pole and its cloth), which the names keep clear of.
func _flag_size(n: Dictionary) -> float:
	return maxf(7.0, float(n["r"]) * 0.32) * clampf(_unit, 0.85, 1.6)


func _flag_foot(n: Dictionary, i: int) -> Vector2:
	var r: float = n["r"]
	return n["pos"] + Vector2(-r * 0.62 - i * _flag_size(n) * 1.3, -r * 0.62)


func flag_box(n: Dictionary, i: int) -> Rect2:
	var s := _flag_size(n)
	var foot := _flag_foot(n, i)
	return Rect2(foot + Vector2(-s * 1.4, -s * 2.0), Vector2(s * 1.4 + 1.0, s * 2.0))


## How many flags each flagged node has, to tell when that changes.
static func _flag_counts(flags: Dictionary) -> Dictionary:
	var out := {}
	for key in flags:
		out[key] = (flags[key] as Array).size()
	return out


## Search: dims every node but `keys` (empty with `on` false: nothing dimmed).
func set_search(keys: Array, on: bool) -> void:
	var fresh := {}
	for k in keys:
		fresh[k] = true
	if on == searching and fresh == matches:
		return
	matches = fresh
	searching = on
	_redraw_nodes()


## Lights a node ("" for none) with a ring and a short pulse.
func light(key: String) -> void:
	if key == lit:
		return
	lit = key
	# A policy found with no name at rest is shown in its area, opened.
	if key != "" and nodes.has(key) and nodes[key]["kind"] == "policy" and not nodes[key].get("rest", false):
		open_area_of(key)
	if key != "" and nodes.has(key):
		_pulses[key] = 0.0
		_wake()
	_fx_layer.queue_redraw()
	_redraw_nodes()


func _radius(n: Dictionary) -> float:
	return n["r"] * (1.0 + 0.06 * _lift.get(n["key"], 0.0)) * _appear.get(n["key"], 1.0)


## A pictogram drawn from its vectors at the size it has here, on whole pixels.
func _icon(texture: Texture2D, c: Vector2, half: float, colour: Color) -> void:
	var px := maxi(2, int(roundf(half * 2.0)))
	var at := (c - Vector2(px, px) * 0.5).round()
	_pen.draw_texture_rect(Palette.sized(texture, px), Rect2(at, Vector2(px, px)), false, colour)
	icons_drawn[px] = int(icons_drawn.get(px, 0)) + 1


## For the checks: the sizes pictograms were drawn at since the last count, each with how many.
var icons_drawn := {}


func _draw_policy(n: Dictionary, a: float) -> void:
	var c := drawn_pos(n)  # on its way while an area opens or closes
	var r := _radius(n)
	var ink := Color(Palette.INK, a)
	var waiting: bool = n.get("waiting", 0) > 0
	if n.get("ghost", false):
		# A policy whose bill to introduce waits: a dashed outline on paper, its
		# pictogram faint, the setting proposed on the gauge and the waiting mark.
		_pen.draw_circle(c, r, Color(Palette.WAITING.lerp(Palette.PAPER, 0.75), 0.85 * a), true, -1.0, true)
		for k in 16:
			_pen.draw_arc(c, r, TAU * k / 16.0, TAU * (k + 0.55) / 16.0, 6, ink, maxf(2.0, 2.0 * _unit), true)
		_icon(n["icon"], c, r * 0.6, Color(Palette.INK, 0.45 * a))
		_waiting_mark(c, r, a)
		return
	_pen.draw_circle(c, r, Color(Palette.CARD, a) if not waiting else Color(Palette.WAITING.lerp(Palette.CARD, 0.55), a), true, -1.0, true)
	_pen.draw_arc(c, r, 0, TAU, 48, ink, maxf(2.0, 2.0 * _unit), true)
	if n["key"] == selected:
		_selected_ring(c, r, a)
	_icon(n["icon"], c, r * 0.6, ink)
	# The gauge: where the setting sits in its range, round the outside from the lower left.
	var gr := r + gauge_offset()
	var from := PI * 0.75
	var sweep := PI * 1.5
	_pen.draw_arc(c, gr, from, from + sweep, 40, Color(Palette.INK, 0.2 * a), GAUGE_WIDTH * _unit, true)
	var f: float = n["fraction"]
	if f >= 0.0:
		_pen.draw_arc(c, gr, from, from + sweep * maxf(f, 0.02), 40, Color(Palette.BLUE, a), GAUGE_WIDTH * _unit, true)
	# A law that stands away from where the game began wears a short ink tick across
	# its gauge at that place, so its distance from it shows. A law at its start shows nothing more.
	var sf := float(n.get("start_fraction", -1.0))
	if sf >= 0.0 and not (n.get("away", {}) as Dictionary).is_empty():
		_gauge_tick(c, gr, from + sweep * sf, ink, 2.0)
	# A short tick in the taboo's red where its line falls.
	var line := float((taboo.get(n["key"], {}) as Dictionary).get("line", -1.0))
	if line >= 0.0:
		_gauge_tick(c, gr, from + sweep * line, Color(Taboo.COLOUR, a), 3.0)
	var pf: float = n["pending"]
	if pf >= 0.0:
		var angle := from + sweep * pf
		var dir := Vector2(cos(angle), sin(angle))
		_pen.draw_line(c + dir * (gr - 6.0 * _unit), c + dir * (gr + 6.0 * _unit), Color(Palette.PENDING, a), 4.0 * _unit)
	if waiting:
		_waiting_mark(c, r, a)
	_taboo_mark(n, c, r, a)


## A National Taboo's mark at the node's top left (the waiting mark is at its top right).
func _taboo_mark(n: Dictionary, c: Vector2, r: float, a: float) -> void:
	if not taboo.has(n["key"]):
		return
	Taboo.draw_mark(_pen, c + Vector2(-r * 0.72, -r * 0.72), 7.0 * _unit, bool(taboo[n["key"]].get("broken", false)), a)


## A short tick across a policy's gauge, `wide` px at the least.
func _gauge_tick(c: Vector2, gr: float, angle: float, colour: Color, wide: float) -> void:
	var way := Vector2(cos(angle), sin(angle))
	var half := (GAUGE_WIDTH * 0.5 + 3.0) * _unit
	_pen.draw_line(c + way * (gr - half), c + way * (gr + half), colour, maxf(wide, wide * _unit), true)


## A change waiting: a yellow mark with an ink edge at the node's top right.
func _waiting_mark(c: Vector2, r: float, a: float) -> void:
	var m := c + Vector2(r * 0.72, -r * 0.72)
	_pen.draw_circle(m, 6.0 * _unit, Color(Palette.WAITING, a), true, -1.0, true)
	_pen.draw_arc(m, 6.0 * _unit, 0, TAU, 16, Color(Palette.INK, a), 1.5, true)


## The ring round the node whose popup is open: yellow between two ink hairlines.
## Yellow alone is 1.3 to 1 on the ground, so it always has an ink edge.
func _selected_ring(c: Vector2, r: float, a: float) -> void:
	_pen.draw_arc(c, r + 3.0 * _unit, 0, TAU, 48, Color(Palette.WAITING, a), 3.0 * _unit, true)
	_pen.draw_arc(c, r + 5.0 * _unit, 0, TAU, 48, Color(Palette.INK, a), maxf(1.0, _unit), true)
	_pen.draw_arc(c, r + 1.0 * _unit, 0, TAU, 48, Color(Palette.INK, a), maxf(1.0, _unit), true)


## An indicator: a ring on paper, its pictogram inside. The ring is green for a
## good thing, red for a bad thing, blue for the rest. Or, with `rings_plain`, one
## neutral ink for all.
func _draw_indicator(n: Dictionary, a: float) -> void:
	var c: Vector2 = n["pos"]
	var r := _radius(n)
	_pen.draw_circle(c, r, Color(Palette.PAPER.lerp(Palette.CARD, 0.6), a), true, -1.0, true)
	var band := maxf(3.0, r * 0.22)
	var state := str(n.get("state", "steady"))
	var ring := Palette.LINE if rings_plain else state_colour(state)
	if ring_broken(state, rings_plain):
		# A statistic of which less is better (a bad thing: crime, poverty) wears its
		# ring broken, so that it is told from one of which more is better by shape as well as
		# by red and green, which one man in twelve sees poorly. The plain rings say no kind.
		_broken_ring(c, r - band / 2.0, band, Color(ring, a))
	else:
		_pen.draw_arc(c, r - band / 2.0, 0, TAU, 48, Color(ring, a), band, true)
	if pledged.has(n["key"]):
		Pledges.draw_mark(_pen, c, r, _unit, a)
	if n["key"] == selected:
		_selected_ring(c, r, a)
	_icon(n["icon"], c, r * 0.5, Color(Palette.INK, a))
	_badge(n, c, r, a)
	_taboo_mark(n, c, r, a)


## Whether a statistic's ring is drawn broken: where less is better (its state
## "worse", by its `better`), unless the rings are plain. For the drawing and the checks.
static func ring_broken(state: String, plain := false) -> bool:
	return not plain and state == "worse"


## A ring drawn as dashes with short gaps between them, each dash about five times
## as long as the band is broad, never fewer than six, the first centred at the top.
## Gaps at least one and a half times the band, measured on its inner edge where
## they are narrowest, and fewer, longer dashes (about three gaps long, five at the least): at
## 1366x768 six gaps of 2 px in a band of 3 read as a texture, not as a ring broken.
func _broken_ring(c: Vector2, radius: float, band: float, colour: Color) -> void:
	var inner := maxf(radius - band / 2.0, 1.0)
	var gap_px := maxf(band * 1.5, 4.5)
	var gap := gap_px / inner
	var count := clampi(roundi(TAU * radius / (gap_px * 4.0)), 5, 12)
	var step := TAU / count
	gap = minf(gap, step * 0.45)
	for i in count:
		var mid := -PI / 2.0 + step * i
		_pen.draw_arc(c, radius, mid - (step - gap) / 2.0, mid + (step - gap) / 2.0, 8, colour, band, true)


## A group as its arc of the ring: a white tile with a thin grey edge,
## its pictogram in the middle; just outside it, its approval arc: a faint track the arc's
## length, filled from its start in proportion to approval: green (BETTER) from the scenario's
## good mark, slate blue (MIXED) between, red (WORSE) under the floor, drawn hollow; pale grey
## (NO_FIGURE) along its length where there is no figure.
func _draw_group(n: Dictionary, a: float) -> void:
	if not n.has("band_poly"):
		return
	var poly: PackedVector2Array = n["band_poly"]
	_pen.draw_colored_polygon(poly, Color(Palette.HOVER if n["key"] in [hover, selected] else Palette.CARD, a))
	var edge := _closed(poly)
	if n["key"] == selected:
		# Yellow under the ink edge, not in place of it.
		_pen.draw_polyline(edge, Color(Palette.WAITING, a), 6.0 * _unit, true)
		_pen.draw_polyline(edge, Color(Palette.INK, a), maxf(1.5, 1.5 * _unit), true)
	else:
		# The wheel is the busiest part of the board: its tiles' edges are a rule.
		_pen.draw_polyline(edge, Color(Palette.RULE, a), maxf(1.0, _unit), true)
		if n["key"] == hover:
			_pen.draw_polyline(edge, Color(Palette.INK, a), 2.5 * _unit, true)
	var half := minf(_group_band * 0.36, float(n["seg_len"]) * 0.4)
	_icon(n["icon"], n["pos"], half, Color(Palette.INK, a))
	var track: PackedVector2Array = n["track"]
	var state := str(n.get("state", "none"))
	var width := ARC_WIDTH * _unit
	# What is filled is edged in ink, so how far a gauge has filled shows against
	# its light track and the paper. A gauge with no figure is pale grey inside an ink
	# edge a pixel and a half each side: the grey alone is under 3 to 1 on the paper (against the
	# ink it is well over; tests/contrast_check.gd holds it). A solid gauge's ink edge
	# is a pixel each side (below).
	var key_line := width + 2.0 * maxf(1.5, 1.5 * _unit)
	if state == "none":
		_pen.draw_polyline(track, Color(Palette.INK, a), key_line, true)
		_pen.draw_polyline(track, Color(Palette.NO_FIGURE, a), width, true)
		return
	_pen.draw_polyline(track, Color(Palette.INK, 0.08 * a), width, true)  # a lighter empty track
	# A gauge from nought to APPROVAL_FULL, so 20% and 45% read apart at a glance.
	var f := clampf(shown_fraction(n) / APPROVAL_FULL, 0.0, 1.0)  # as it moves
	if f > 0.0:
		var upto := maxi(2, int(roundf((track.size() - 1) * f)) + 1)
		var filled := track.slice(0, upto)
		if gauge_hollow(state):
			# Approval under the scenario's floor is drawn hollow (rule 17: hollow is for
			# the worse; the audit's finding 21: good, mixed and bad were one solid shape in three
			# colours): an edge of its red, as broad as the ink edge round a solid one, with card
			# stock inside. Red stands on the paper at 3 to 1 by itself, so it needs no ink edge.
			_pen.draw_polyline(filled, Color(state_colour(state), a), key_line, true)
			# The card inside stops short of both ends, so the red closes round it (an edge open at
			# its ends read as stripes, not as a hollow gauge).
			var inside := _trimmed(filled, gauge_edge(width))
			if inside.size() >= 2:
				_pen.draw_polyline(inside, Color(Palette.CARD, a), maxf(1.5, key_line - 2.0 * gauge_edge(width)), true)
		else:
			# The ink edge round a solid gauge is a pixel each side (a pixel and a
			# half before), to lighten the wheel.
			_pen.draw_polyline(filled, Color(Palette.INK, a), width + 2.0 * maxf(1.0, _unit), true)
			_pen.draw_polyline(filled, Color(state_colour(state), a), width, true)


## A line with `cut` px taken off each end (empty when it is shorter than that).
static func _trimmed(line: PackedVector2Array, cut: float) -> PackedVector2Array:
	var total := _run_length(line)
	if total <= 2.0 * cut + 1.0:
		return PackedVector2Array()
	var out := PackedVector2Array()
	var walked := 0.0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var step := a.distance_to(b)
		var t0 := clampf((cut - walked) / step, 0.0, 1.0) if step > 0.0 else 0.0
		var t1 := clampf((total - cut - walked) / step, 0.0, 1.0) if step > 0.0 else 0.0
		if t1 > t0:
			if out.is_empty():
				out.append(a.lerp(b, t0))
			out.append(a.lerp(b, t1))
		walked += step
	return out


## Whether a group's gauge is drawn hollow: its approval is under the floor ("bad").
## For the drawing and the checks (contrast.gd `sign_faults`).
static func gauge_hollow(state: String) -> bool:
	return state == "bad"


## The red edge of a hollow gauge, for a gauge `width` across: a third of it each side
## and at least 2.5 px, so the card inside is a third.
static func gauge_edge(width: float) -> float:
	return maxf(2.5, width / 3.0 + 1.0)


## A node's rise or fall last month: a solid triangle on a small round badge at its upper
## right, green or red where the board says which way is better, ink where it does not.
## A move for the worse is a hollow badge, a ring of red round a red triangle on card
## stock, so that it is told from one for the better (solid) by shape as well as colour. The
## triangle says which way it moved; the shape, as the colour, whether that is good.
## The badge is the top bar's arrow (Palette.draw_arrow), so one mark means one thing in
## both places (the audit's finding 3: the solid badge had its triangle knocked out in paper and
## read as the hollow arrow, "worse", on every move for the better): a solid triangle for the
## better, its outline for the worse, a solid ink one for neither, in the fill of its kind (rule
## 13), on a small disc of card stock that keeps it clear of the ring it sits on. With `rings =
## "plain"` it is drawn the same: it carries the verdict there alone.
## The colour-blind reader could not tell the three apart on the board at their true size
## ("about 6 pixels wide"): the disc had a radius of 7 px on every node
## at 1366x768, 1440x900 and 1920x1080 alike, its arrow 9.5 by 8.3 px, and the hollow arrow's
## 1.5 px outline left a hole a pixel or so across, so it read as solid. The disc is now at least
## BADGE_LEAST, the arrow broader (Palette.arrow_points) and its outline 2 px, so the hole is half
## the arrow; and neither is a plain arrow, not a solid one in ink (Palette.arrow_kind). The disc
## stands a little further out on a small node, so it covers its ring's edge, not its pictogram.
func _badge(n: Dictionary, c: Vector2, r: float, a: float) -> void:
	var trend: int = n["trend"]
	# A badge that comes, turns or goes as a month turns grows in or shrinks away.
	var grow := 1.0
	var moved: Dictionary = _moves.get(n["key"], {})
	if _move_k < 1.0 and moved.has("trend"):
		if trend == 0:
			trend = int(moved["trend"])
			grow = 1.0 - _move_k
		else:
			grow = _move_k
	if trend == 0 or grow <= 0.05:
		return
	var s := badge_radius(r) * grow
	var m := c + (n.get("badge_at", badge_offset(r)) as Vector2) * (r / maxf(float(n["r"]), 0.001))  # it lifts with its node
	m = m.floor() + Vector2(0.5, 0.5)  # on a pixel's middle, as its arrow's tip is (an odd width)
	_pen.draw_circle(m, s, Color(Palette.CARD, a), true, -1.0, true)
	# Moved a little the way it points, so the triangle, heavier at its base, sits in the middle
	# of the disc.
	Palette.draw_arrow(_pen, m - Vector2(0, s * 0.08 * trend), s * BADGE_ARROW, trend, Bar.verdict(str(n["better"]), trend), a)


## The square a statistic's trend arrow is drawn in at rest (as `_badge` draws it): for
## the checks.
func badge_arrow_rect(n: Dictionary) -> Rect2:
	var r := float(n["r"])
	var s := badge_radius(r)
	var m := ((n["pos"] as Vector2) + (n.get("badge_at", badge_offset(r)) as Vector2)).floor() + Vector2(0.5, 0.5)
	return Palette.arrow_box(m - Vector2(0, s * 0.08 * int(n.get("trend", 0))), s * BADGE_ARROW)


## The badge's disc, and the arrow's size in it (its corners stay inside the disc).
## 1.62, was 1.7: the broader arrow's corners stay inside the disc.
## 1.45: the sharp triangle, 11 px across on the smallest disc (20 px), stands clear
## of the disc's edge.
const BADGE_ARROW := 1.45
## The least radius of the badge's disc: its arrow is then 16 px, 14.6 by 12.6 px drawn,
## and a hollow one's hole 7.6 by 6.6 px inside a 2 px outline, which reads as hollow at a glance.
## The arrow on it is now 11 by 10 px, its outline 1.5 px.
const BADGE_LEAST := 10.0


static func badge_radius(r: float) -> float:
	return maxf(BADGE_LEAST, r * 0.32)


## Where the badge's disc stands from its node's middle: at the upper right, on the
## ring's edge (half a disc's radius beyond it at the least, so a small node's pictogram shows).
static func badge_offset(r: float) -> Vector2:
	var out := maxf(r * 1.05, r + badge_radius(r) * 0.35)
	return Vector2(1.0, -1.0) * out / sqrt(2.0)


## The badge's disc on the board, [centre, radius], for a node that wears one (for the
## checks: it stands clear of every name and every other node).
func badge_disc(n: Dictionary) -> Array:
	return [(n["pos"] as Vector2) + n.get("badge_at", badge_offset(float(n["r"]))), badge_radius(float(n["r"]))]


## Where each statistic's badge stands, once the names are placed: at the upper right
## of its node where its arrow lies clear of every name and its disc of every other node; else
## the first way round that is (never the upper left, where a situation's flag stands); else the
## upper right. The badge is larger now, and at the upper right it stood on its own name's
## letters (Gilt yield's, Bank Rate's at 1366x768). Kept for every statistic, since which of them
## wear one changes by the month and the board is not laid out again for it. A name may still lie
## on the edge of a badge's disc (drawn over it, edged in paper), not on its arrow.
func _place_badges() -> void:
	var names: Array = []
	var discs := {}  # each policy and statistic: [its middle, its radius]
	for key in order:
		if nodes[key].get("rest", false):
			names.append((nodes[key]["label_rect"] as Rect2).grow(1.0))
		if nodes[key]["kind"] in ["policy", "indicator"]:
			discs[key] = [nodes[key]["pos"], float(nodes[key]["r"])]
	for key in order:
		var n: Dictionary = nodes[key]
		if n["kind"] != "indicator":
			continue
		n.erase("badge_at")
		var r := float(n["r"])
		var out := badge_offset(r).length()
		var reach := out + badge_radius(r)
		var near: Array = discs.keys().filter(func(k: String) -> bool:
			return k != key and (discs[k][0] as Vector2).distance_to(n["pos"]) < discs[k][1] + reach + 1.0)
		var clear := false
		for degrees in BADGE_WAYS:
			n["badge_at"] = Vector2.RIGHT.rotated(deg_to_rad(degrees)) * out
			var box := badge_arrow_box(n)
			var disc := badge_disc(n)
			if names.any(func(rect): return (rect as Rect2).intersects(box)):
				continue
			if near.any(func(k: String) -> bool: return (discs[k][0] as Vector2).distance_to(disc[0]) < discs[k][1] + disc[1]):
				continue
			if _ring_touches(_square(disc[0], disc[1])):
				continue
			clear = true
			break
		if not clear and badge_clash(n) != "":
			n["badge_at"] = badge_offset(r)


## The ways round a node its badge is tried, in degrees from the right, the upper
## right first (the board's y runs down); the upper left is a situation's flag's.
const BADGE_WAYS := [-45.0, -25.0, -65.0, -5.0, 15.0, 35.0, 55.0, 80.0, 105.0, 180.0, 160.0, 200.0]


## What the badge of a statistic lies on ("" when nothing): a name at rest, by its
## arrow, or another node, by its disc. For the drawing and the checks.
func badge_clash(n: Dictionary) -> String:
	var box := badge_arrow_box(n)
	var disc := badge_disc(n)
	for key in order:
		var other: Dictionary = nodes[key]
		if other.get("rest", false) and (other["label_rect"] as Rect2).grow(1.0).intersects(box):
			return "the name of " + key
		if key != n["key"] and other["kind"] in ["policy", "indicator"] and (other["pos"] as Vector2).distance_to(disc[0]) < float(other["r"]) + float(disc[1]):
			return key
	return ""


## The box the badge's arrow takes, either way it points, with a pixel round it.
func badge_arrow_box(n: Dictionary) -> Rect2:
	var disc := badge_disc(n)
	var arrow := float(disc[1]) * BADGE_ARROW
	var half := Vector2(arrow * 0.45, arrow * 0.39 + float(disc[1]) * 0.08) + Vector2.ONE
	return Rect2((disc[0] as Vector2) - half, half * 2.0)


## The centre: approval, the election and the seats on a disc, the term gone round its edge.
func _draw_centre(n: Dictionary) -> void:
	var c: Vector2 = n["pos"]
	var r: float = n["r"] * (1.0 + 0.03 * _lift.get("centre", 0.0))
	_pen.draw_circle(c, r, Palette.CARD, true, -1.0, true)
	_pen.draw_arc(c, r, 0, TAU, 72, Palette.INK, 2.0 * _unit, true)  # one ring, no hard shadow
	_draw_term_rim(c, r)
	var inner := r - 14.0 * _unit  # the disc inside its inner ring
	var lines := _centre_lines(r, inner)
	var leading := 1.18 if lines.size() <= 5 else 1.08  # a split line: closer set, to stay inside
	var total := 0.0
	for line in lines:
		if str(line[1]) != "":
			total += line[2] * (leading + (line[4] if line.size() > 4 else 0.0) + (SOON_GAP if str(line[3]) == "soon" else 0.0))
	# Set a little above the middle, where the disc is wider for the lower lines.
	var y := c.y - total / 2.0 - r * CENTRE_LIFT
	for line in lines:
		if str(line[1]) == "":
			continue
		var f: Font = line[0]
		var size_px: int = line[2]
		var tone := str(line[3]) if line[3] is String else ""
		var soon := tone == "soon"  # the election is held by the next month run
		if soon:
			tone = ""
			y += size_px * SOON_GAP
		var w := _centre_w(f, str(line[1]), size_px, tone)
		# A line too wide for the medallion is set smaller; as wide
		# as the medallion is where the line stands, and never under 12 pixels.
		var dy := absf(y + size_px * 0.6 - c.y)
		var room := 2.0 * sqrt(maxf(pow(inner, 2.0) - dy * dy, 1.0))  # inside the inner ring, with a margin
		if w > room:
			size_px = maxi(12, int(size_px * room / w))
			w = _centre_w(f, str(line[1]), size_px, tone)
		y += size_px * leading
		if soon:
			# On the yellow that means something waits for the player, edged in ink.
			var box := Rect2(c.x - w / 2.0 - 8.0, y - size_px * 1.08, w + 16.0, size_px * 1.3)
			_pen.draw_rect(box, Palette.WAITING)
			_pen.draw_rect(box, Palette.INK, false, maxf(1.0, 1.5 * _unit))
			_draw_text(_pen, f, Vector2(c.x - w / 2.0, y - size_px * 0.22), str(line[1]), size_px, Palette.INK)
		elif tone != "":
			# The mark and the words centred together, the mark before the words.
			var mark := Palette.mark_room(size_px) if Palette.mark_kind(tone) != "" else 0.0
			Palette.draw_verdict(_pen, f, Vector2(c.x - w / 2.0 + mark, y - size_px * 0.22), str(line[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tone)
		else:
			_draw_text(_pen, f, Vector2(c.x - w / 2.0, y - size_px * 0.22), str(line[1]), size_px, line[3])
		if line.size() > 4:
			y += size_px * float(line[4])


## The centre's lines, each [font, words, size, colour or verdict] and for some the space under it
## as a part of its size, fitted to a disc of radius `r` (`inner` inside its inner ring).
func _centre_lines(r: float, inner: float) -> Array:
	var display := Palette.display(500)
	var caps := Palette.display(600, 2)
	var body := Palette.text(500)
	var soon_line: bool = centre.get("election_soon", false)
	# The change, the election and the seats are set at one size: the seats line, the
	# widest, sets it where the disc is too small for it at the usual size.
	var small := int(maxf(14.0, r * 0.13))
	var seats_w := _centre_w(body, str(centre.get("seats", "")), small, str(centre.get("seats_tone", "neither")))
	if seats_w > SEATS_ROOM * inner:
		small = maxi(12, int(small * SEATS_ROOM * inner / seats_w))
	# Approval and the election only (the top bar keeps political capital). Approval is
	# the largest figure on the screen, then its change, then the election.
	var lines: Array = [
		[caps, centre.get("title", "APPROVAL"), int(maxf(13.0, r * 0.11)), Palette.MUTED],
		[display, shown_figure(), int(r * CENTRE_FIGURE), Palette.INK],
		[body, centre.get("change", ""), small, str(centre.get("change_tone", "nothing"))],
		[Palette.text(700) if soon_line else body, centre.get("election", ""), small,
			"soon" if soon_line else Palette.INK] + ([SOON_GAP] if soon_line else []),
		# The goal: the seats the government would win now against the seats to win.
		[body, shown_seats(), small, str(centre.get("seats_tone", "neither"))],
	]
	# A line's colour, or a verdict's word (the change, the capital), which is drawn with
	# its mark before it (Palette.draw_verdict). A verdict's line set on two keeps the mark on the
	# part that says it only, the other in the verdict's ink: one mark for one verdict.
	# A line too wide for a small medallion even at 12 pixels goes on two.
	var fitted: Array = []
	for k in lines.size():
		var line: Array = lines[k]
		var words := str(line[1])
		# The figure is never broken ("Cr" over "38.96bn"): it is set smaller, to the
		# medallion's width inside its inner ring, so the lines round it are spaced for that size.
		if k == 1:
			var across := 2.0 * inner * 0.94
			var wide := _text_w(line[0], words, int(line[2]))
			if wide > across:
				line = [line[0], words, maxi(12, int(line[2] * across / wide)), line[3]]
			fitted.append(line + [FIGURE_GAP])  # a little air between the figure and its change
			continue
		# The seats stay on one line while they fit the disc at 12 pixels, with their mark and
		# where they stand (under the middle, where the disc is narrower); so does an election
		# on its yellow.
		var splits: bool = _centre_w(line[0], words, 12, str(line[3])) > 2.0 * inner * 0.92 if words == shown_seats() or soon_line and k == 3 \
			else _text_w(line[0], words, maxi(12, int(line[2] * 0.85))) > r * 1.35
		if splits and words.contains(" "):
			# A line in two parts goes on two lines at its point, which goes ("Capital
			# 47.0 ·" was left with it hanging).
			var point := words.find(" · ")
			if point >= 0:
				# The mark on the part that says the verdict ("9.5 short"), after the point.
				fitted.append([line[0], words.left(point), line[2], _ink(line[3])])
				fitted.append([line[0], words.substr(point + 3), line[2], line[3]])
				continue
			var cut := -1  # the space nearest the middle
			for i in words.length():
				if words[i] == " " and (cut < 0 or absi(i - words.length() / 2) < absi(cut - words.length() / 2)):
					cut = i
			fitted.append([line[0], words.left(cut), line[2], line[3]])
			fitted.append([line[0], words.substr(cut + 1), line[2], _ink(line[3])])
		else:
			fitted.append(line)
	return fitted


## The approval figure's size against the centre's radius (0.4 with capital beside it),
## and the space under it, as a part of its size.
const CENTRE_FIGURE := 0.46
const FIGURE_GAP := 0.12
## The room either side of the election line on its yellow, as a part of its size.
const SOON_GAP := 0.3
## How far above the middle the centre's lines are set, as a part of its radius.
const CENTRE_LIFT := 0.05
## The width the seats line may take, as a part of the disc's inner radius.
const SEATS_ROOM := 1.6


## How much of the term has passed: the inside of the centre's rim fills in the main colour
## from the top, round as the months go, over a faint track. Nothing is drawn out of office.
func _draw_term_rim(c: Vector2, r: float) -> void:
	var gone := shown_rim()
	if gone < 0.0:
		return
	var width := maxf(3.0, 4.0 * _unit)
	var at := r - _unit - width / 2.0
	_pen.draw_arc(c, at, 0, TAU, 72, Color(Palette.INK, 0.08), width, true)
	if gone > 0.0:
		_pen.draw_arc(c, at, -PI / 2.0, -PI / 2.0 + TAU * gone, maxi(4, int(72 * gone)), Palette.MAIN, width, true)


## A centre line's width, with its verdict's mark where it wears one.
func _centre_w(f: Font, words: String, size_px: int, tone: String) -> float:
	return _text_w(f, words, size_px) + (Palette.mark_room(size_px) if Palette.mark_kind(tone) != "" else 0.0)


## A centre line's colour: a verdict's ink for its word, without its mark.
static func _ink(line_tone: Variant) -> Color:
	return Palette.VERDICT_INK.get(line_tone, Palette.INK) if line_tone is String else line_tone


func _draw_label(n: Dictionary) -> void:
	if n["kind"] == "centre" or name_rect(n).size == Vector2.ZERO:
		return
	var key: String = n["key"]
	# The tag (value, change) for the node under the pointer only; a node whose
	# popup is open keeps its plain label, never a tag half hidden by the popup.
	# A policy in an open area has its name beside it already, and no tag.
	var focus := hover if not _open_set.has(key) else ""
	# A group linked to the node pointed at is lit on its arc; its name shows only
	# at rest or when pointed at itself, never over a neighbour's.
	# A policy with no name at rest shows it when pointed at, lit or open, not when linked.
	var quiet: bool = (n["label_rect"] as Rect2).size == Vector2.ZERO
	# A statistic whose name gave way shows it under the keys too, and in its area open.
	var shown: bool = n.get("rest", false) or key == hover or key == selected or key == lit \
		or (_hidden.has(key) and (key == key_lit or open_area == str(n.get("area", "")) or _open_lit.has(key))) \
		or (_linked.has(key) and n["kind"] != "group" and not quiet) or (searching and matches.has(key) and matches.size() <= 6)
	if not shown:
		return
	var a := _alpha(key) * (_card_alpha if _open_set.has(key) else 1.0)
	# A name set away from its node is joined to it: a hairline in muted ink, from
	# the node's edge (where it is now: a node may be gliding to a new place) to the name.
	var leader: PackedVector2Array = n.get("leader", PackedVector2Array())
	if leader.size() == 2:
		var from: Vector2 = n["pos"] + (leader[1] - n["pos"]).normalized() * (node_reach(n) + _unit)
		_pen.draw_line(from, leader[1], Color(Palette.MUTED, a), maxf(1.0, 1.2 * _unit), true)
	var frame := _label_frame(n, key == focus)
	var lines: PackedStringArray = frame["lines"]
	var body: Font = frame["body"]
	var centre_at: Vector2 = frame["centre"]
	var y: float = frame["y"]
	var figure := shown_value(n) if frame["figured"] and key != focus else ""  # counted as it moves
	var fpx := figure_size(n)
	if key == focus:
		# The focused node's label sits on a tag of card stock, with its value under it.
		var box: Rect2 = frame["box"]
		var h: float = frame["h"]
		var dsize: int = frame["dsize"]
		var tone: String = frame["tone"]
		var after: String = frame["after"]
		_pen.draw_rect(box, Palette.CARD)
		_pen.draw_rect(box, Palette.INK, false, 1.0)  # a hairline, no hard shadow
		if str(frame["detail"]) != "" or after != "":
			# The figure in muted ink, then its change with its verdict's mark and colour
			# (Palette.draw_verdict), as every other change in the game is: "Unemployment 4.7%
			# +0.04 pts" had no mark, and the colour-blind reader could not tell it was bad.
			var x: float = centre_at.x - float(frame["dw"]) / 2.0
			var base_y := y + h + dsize * 0.95
			var lead := tag_lead(n)
			_draw_text(_pen, body, Vector2(x, base_y), lead, dsize, Palette.MUTED)
			x += _text_w(body, lead, dsize)
			var change := str(n.get("change", "")) if lead != "" else ""
			if change != "":
				x += _text_w(body, "  ", dsize)
				x += Palette.mark_room(dsize) if Palette.mark_kind(tone) != "" else 0.0
				Palette.draw_verdict(_pen, body, Vector2(x, base_y), change, HORIZONTAL_ALIGNMENT_LEFT, -1, dsize, tone)
				x += _text_w(body, change, dsize)
			if after != "":
				_draw_text(_pen, body, Vector2(x, base_y), after, dsize, Palette.MUTED)
	var font := Palette.display(500)
	var size_px := node_label_size(n)
	var texts: Array = Array(lines).map(func(line): return [line, font, Palette.INK, size_px])
	if figure != "":
		texts.append([figure, body, Palette.MUTED, fpx])
	for item in texts:
		var f: Font = item[1]
		var px: int = item[3]
		var w := _text_w(f, item[0], px)
		y += px + 2.0
		var at := Vector2(centre_at.x - w / 2.0, y - px * 0.25)
		if key != focus:
			# The halo stays whole when the name fades, so no link crosses faded words.
			_draw_text(_pen, f, at, item[0], px, Color(Palette.PAPER, 0.9), 8)
		_draw_text(_pen, f, at, item[0], px, Color(item[2], a))


## Where a node's name and, when it is pointed at (`focused`), its tag stand: the name's
## lines, the middle its words are set about and the top of the first line; with a tag, its box
## (kept on the board, off its node and its lit neighbours' names: `_tag_clear`) and its line of
## figures. One reckoning for the drawing and the checks (`tag_box`).
func _label_frame(n: Dictionary, focused: bool) -> Dictionary:
	var key: String = n["key"]
	var font := Palette.display(500)
	var body := Palette.text(500)
	var size_px := node_label_size(n)
	var rect: Rect2 = name_rect(n)
	var centre_at := rect.get_center()
	var lines: PackedStringArray = name_lines(n)
	var detail := tag_detail(n) if focused else ""
	# Words after the change, in muted ink. None while the effects table comes
	# in ("measuring its effects…" was read as the game being stuck): the name and the detail only.
	var after := ""
	# A group's name alone at rest; its approval and change when pointed at.
	# A statistic of the largest size has its figure under its name, small and in
	# muted ink, in room kept for it in its name's box (the tag says it when pointed at). The
	# words stand against the side of the box nearest the node, so the room kept for a wider
	# figure never shows as a gap between a name and its node.
	var figured: bool = n.get("figured", false) and str(n.get("value", "")) != ""
	var fpx := figure_size(n)
	var h := lines.size() * (size_px + 2.0)
	var y := centre_at.y - (h + (fpx + 2.0 if figured else 0.0)) / 2.0
	var block := _lines_w(font, lines, size_px)
	if figured:
		block = maxf(block, _text_w(body, str(n["value"]), fpx))
	var align := int(n.get("align", 0))
	if align < 0:
		centre_at.x = rect.position.x + block / 2.0
	elif align > 0:
		centre_at.x = rect.end.x - block / 2.0
	var out := {"lines": lines, "body": body, "figured": figured, "centre": centre_at, "y": y, "h": h, "detail": detail, "after": after}
	if not focused:
		return out
	var w := _lines_w(font, lines, size_px)
	var dsize := maxi(12, int(size_px * 0.95))
	var tone := tag_tone(n)
	var dw := _tag_line_w(body, n, dsize, tone) + (_text_w(body, after, dsize) if after != "" else 0.0)
	if detail != "" or after != "":
		w = maxf(w, dw)
	var box := Rect2(centre_at.x - w / 2.0 - 8.0, y - 5.0, w + 16.0, h + (dsize + 4.0 if detail != "" or after != "" else 0.0) + 10.0)
	# Kept on the board.
	box.position = box.position.clamp(Vector2(4, 4), (size - box.size - Vector2(4, 4)).max(Vector2(4, 4)))
	box = _tag_clear(box, n)  # and clear of the lit neighbours' names
	var shift := box.position - Vector2(centre_at.x - w / 2.0 - 8.0, y - 5.0)
	out["centre"] = centre_at + shift
	out["y"] = y + shift.y
	out.merge({"box": box, "dsize": dsize, "tone": tone, "dw": dw}, true)
	return out


## For the checks: the box of the tag of the node pointed at (an empty one when none).
func tag_box() -> Rect2:
	if hover == "" or not nodes.has(hover) or nodes[hover]["kind"] == "centre" or name_rect(nodes[hover]).size == Vector2.ZERO or _open_set.has(hover):
		return Rect2()
	return _label_frame(nodes[hover], true)["box"]


## The line under a node's name on its tag when pointed at: its figure and last month's change.
## A group's figure says which of its two figures it is (Parliament's table gives a
## group its share of adults and its approval; the arc, and so the tag, is the approval).
static func tag_detail(n: Dictionary) -> String:
	var value := tag_lead(n)
	if value == "":
		return ""
	return value + (("  " + str(n["change"])) if str(n.get("change", "")) != "" else "")


## The tag's figure, before its change.
static func tag_lead(n: Dictionary) -> String:
	var value := str(n.get("value", ""))
	if value != "" and n["kind"] == "group":
		value = group_word + " " + value  # "Coalition" where more than one party governs
	return value


## The verdict the tag's change carries, as the badge's: "good", "bad" or "neither" for a
## move, "nothing" (muted, no mark) when there is none ("awaiting the first month's figures").
static func tag_tone(n: Dictionary) -> String:
	var trend := int(n.get("trend", 0))
	if trend == 0 or not n["kind"] in ["indicator", "group"]:
		return "nothing"
	return Bar.verdict(str(n.get("better", "")), trend)


## The width of the tag's line of figures, its change's mark included.
func _tag_line_w(font: Font, n: Dictionary, size_px: int, tone: String) -> float:
	var lead := tag_lead(n)
	if lead == "":
		return 0.0
	var change := str(n.get("change", ""))
	var w := _text_w(font, lead, size_px)
	if change != "":
		w += _text_w(font, "  ", size_px) + _text_w(font, change, size_px)
		w += Palette.mark_room(size_px) if Palette.mark_kind(tone) != "" else 0.0
	return w


## A lit node's tag (its name over its figure) never lies over the node and the ring
## round it, for the pointer and the keys alike: the tag is taller than the name it stands for,
## and at 1366x768 Income tax's covered its own node and half the keyboard's ring. It moves
## away from the node, the way its name lies from it, until it is clear (else the first way
## round that is), and stays on the board. A group's tag stands off its ring already.
## Nor over the names of the nodes its links run to, which are the names the player is
## reading at that moment ("GDP £2.90tn" lay over "Public investment"), nor
## their discs, nor the tags on its links. The nearest place clear of all of them, out to
## TAG_ROOM from where its name lies, in sixteen ways round; where there is none, the place
## that covers least of them (never its own node), the nearer the better.
func _tag_clear(box: Rect2, n: Dictionary) -> Rect2:
	var own: bool = n["kind"] in ["policy", "indicator"]
	if not own and n["kind"] != "group":
		return box
	var memo := [str(n["key"]), box, _linked.keys(), size, _link_tags.size()]
	if memo == _tag_memo:
		return _tag_placed
	var at: Vector2 = n["pos"]
	var reach := node_reach(n) + (GAUGE_WIDTH + 4.0) * _unit + maxf(2.5, 3.0 * _unit) + 2.0
	var low := Vector2(4, 4)
	var high := (size - box.size - Vector2(4, 4)).max(low)
	var names: Array = []  # what the tag keeps off, as boxes: the lit neighbours' names and tags
	var discs: Array = []  # and their discs, [centre, radius]
	for key in _linked:
		if key == n["key"] or not nodes.has(key):
			continue
		var other: Dictionary = nodes[key]
		discs.append([other["pos"], float(other["r"]) + 2.0 * _unit])
		if other["kind"] != "group" and (other["label_rect"] as Rect2).size != Vector2.ZERO:
			names.append((other["label_rect"] as Rect2).grow(2.0))
	for tag in _link_tags:
		names.append((tag as Rect2).grow(2.0))
	var in_ring := _ring_touches(box)
	var best := box
	var least := INF
	var step := 4.0
	var rings := int(TAG_ROOM * maxf(_unit, 1.0) / step)
	for k in rings + 1:
		for i in (1 if k == 0 else 16):
			var dir := Vector2.RIGHT.rotated(TAU * i / 16.0)
			var moved := box
			moved.position = (box.position + dir * step * k).clamp(low, high)
			if own and _rect_circle(moved, at, reach):
				continue
			if not own and _ring_touches(moved) and not in_ring:
				continue
			var cost := 0.0
			for r in names:
				var o := (r as Rect2).intersection(moved)
				cost += o.get_area()
			for d in discs:
				if _rect_circle(moved, d[0], d[1]):
					cost += 0.5 * float(d[1]) * float(d[1])
			if cost <= 0.0:
				_tag_memo = memo
				_tag_placed = moved
				return moved
			cost += step * k * 0.5  # nearer is better, where nothing is clear
			if cost < least:
				least = cost
				best = moved
	if own and _rect_circle(best, at, reach):
		best = box
	_tag_memo = memo
	_tag_placed = best
	return best


## How far a lit node's tag may move from where its name lies (at a unit of 1).
const TAG_ROOM := 120.0
var _tag_memo := []
var _tag_placed := Rect2()


## The rings that spread from a figure that moved notably.
func _draw_effects() -> void:
	for key in _pulses:
		if not nodes.has(key):
			continue
		var n: Dictionary = nodes[key]
		var t: float = _pulses[key]
		for k in 2:
			var phase := (t - k * 0.25) / 0.75
			if phase < 0.0 or phase > 1.0:
				continue
			var r: float = n["r"] + (6.0 + 18.0 * phase) * _unit
			# Yellow is only for what waits for the player. In ink, since a green
			# pulse would read as "better".
			_fx_layer.draw_arc(n["pos"], r, 0, TAU, 48, Color(Palette.INK, (1.0 - phase) * 0.6), 2.0 * _unit, true)
