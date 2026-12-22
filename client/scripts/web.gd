extends Control
## Stage S13.2: the board, the game's one screen. A cause-and-effect graph laid out as an
## ellipse that reads inward from cause to people: the player's policies on the outer ring
## in arcs by area (the area names set along the rim), the indicators on the middle ring in
## their area's sector, interest groups round the centre, and at the centre the government's
## approval, the months to the election and its political capital. Stage S32: the centre has
## approval and the election only, its rim filling as the term passes; every statistic's ring is
## in one ink; what a month changes moves into place.
##
## The layout is authored, from the scenario's `[play.web]` (or, for a scenario without
## one, made from the levers' groups and the headline and watch rows), and placed by rule,
## so it never shifts between visits. Shape says the kind of node, size its importance
## (three tiers). Links appear only for the node under the pointer or the one selected.
## Nodes, links and effects are separate canvas items, so a hover redraws only what moved.
##
## Stage S13.4: the interest groups take a band of their own round a smaller centre, in
## families, sized by their share of the electorate, with approval as a gauge and a figure;
## every node is labelled at rest where its label has room; a policy's links are its
## strongest effects on indicators and on groups, each weighed against the target's own
## scale (what a typical policy does to it), and always the budget balance when it moves it.
##
## Stage S14.1: the board is the screen. It cannot be dragged or zoomed; it fills the room it
## is given and only a change of window changes it. The groups are one ring round the centre:
## each group an arc of it, the families apart and named once inside it, each arc as long as
## the group's share of its family (never too short for its pictogram), and outside each its
## approval arc, coloured against the scenario's thresholds. An indicator's ring says what
## kind of thing it measures: green a good thing (`better = "high"`), red a bad thing
## (`better = "low"`), blue the rest; links green when good
## for what they reach, red when bad, blue when neither, with + or - at the arrowhead. The
## situations live on a strip of their own above the board (main.gd).
##
## Stage S19: every policy's and statistic's name belongs visibly to its own node: set beside
## it where no other node is as near, else moved out and joined to it by a leader line
## (_place_labels and class Names; tests/board_check.gd holds what "belongs" means).

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")  # stage S32: a figure counted as it moves
const Focus := preload("res://scripts/focus.gd")  # stage S25: whether a key brought the keyboard
const Pledges := preload("res://scripts/pledges.gd")  # stage S33: the mark a pledged statistic wears
const Taboo := preload("res://scripts/taboo.gd")  # stage S49.7: the National Taboo's mark

signal node_pressed(key: String)
signal hover_changed(key: String)

## Node radius by tier, in pixels at a unit scale of 1.
const RADIUS := [0.0, 17.0, 22.0, 29.0]
## Links shown for a policy: the strongest few, above a small threshold.
const MAX_LINKS := 7
const LINK_FLOOR := 0.0005
## Stage S13.4: a policy's links to groups, besides its links to indicators.
const MAX_GROUP_LINKS := 3
## Stage S32: a law standing away from where the game began draws lines to the five groups it moves
## most by the standing table, the five its card lists.
const MAX_TABLE_GROUP_LINKS := 5
## Stage S14.5: where the first area may begin, in half turns before the top, in order of trial.
## Stage S50.1: five more, between and beyond (a board grown to 140 policies found none clear).
const START_TURNS := [0.22, 0.16, 0.28, 0.10, 0.34, 0.19, 0.25, 0.13, 0.31, 0.04, 0.40, 0.07, 0.37, 0.01, 0.43, 0.46]
## Stage S14.1: the group ring, in pixels at a unit scale of 1: the band's thickness, the gap
## between two families and between two groups of a family, and the approval arc's offset
## from the band and thickness.
const RING_BAND := 34.0
## Stage S15.3: a group's arc is never shorter than this many times the band's thickness (room
## for its pictogram, set square).
const ARC_LEAST := 1.02
const FAMILY_GAP := 16.0
const SEGMENT_GAP := 3.0
const ARC_OFFSET := 3.0
const ARC_WIDTH := 5.0  # stage S31: thinner (was 7)
## Stage S14.4: approval that fills a group's arc: the arc is a gauge from nought to this.
const APPROVAL_FULL := 0.6
## Stage S19: how many places for names a layout tries, over all the beginnings of the rim,
## before it keeps the best beginning found. Stage S50.1: more, for the five more beginnings
## (each first looked at quickly, so a board that finds a clear one soon does not use it).
const LAYOUT_WORK := 900000
## Stage S19: a policy's gauge, in pixels at a unit scale of 1: how far outside its disc the
## gauge's middle line runs, and its thickness.
const GAUGE_OFFSET := 6.0
const GAUGE_WIDTH := 3.0
## Stage S20: an automatic board has a policy per lever up to this many levers, else a policy
## per lever group.
const AUTO_EACH_MOST := 30
## Stage S20: a policy brought in that would move more than SQUEEZE_FROM nodes at their full
## spacing lets the gaps near it close to this share of their room instead.
const SQUEEZE := 0.8
const SQUEEZE_FROM := 2
## Stage S50: a rim whose policies in one row would be drawn smaller than this share of their size
## takes them in two rows, set between each other (as does one whose discs in one row would come
## too near each other at their least size: _settle_row). The 2017 game's 40 policies (0.4 to
## 0.5 of their size) and the 2025 game's keep one row, as before.
const TWO_ROWS_BELOW := 0.36
## Stage S50: the least radius of a policy's disc, in px: with the 4 px round it that a click takes
## (node_at), a target of 24 px (WCAG 2.5.8), as stage S24 set for a crowded rim.
const DISC_LEAST := 8.0
## Stage S50: the most policies an open area lays out in its card.
const OPEN_MOST := 20
## Stage S50: how long an area takes to open or close, in seconds (the board's own moves take 0.3).
const OPEN_TIME := 0.3

var fmt: RefCounted
## key -> node: {key, kind ("policy", "indicator", "group", "flag", "centre"), label, icon,
## tier, area, levers, row, name (catalogue entry), better, doc, pos, r, label_rect, ...}
## Stage S19: its name at rest is `lines` set in `label_rect`; `leader` is the line that joins
## a name set away from its node to it (two points, from the node's edge to the name), or empty.
var nodes := {}
var order: PackedStringArray = []  # node keys in drawing order
var areas: Array = []  # {name, icon, policies: [key], indicators: [key], from, to (polar angles)}
var hidden_levers: PackedStringArray = []  # levers the board leaves out
var groups: Array = []  # [play.web] groups
## Stage S13.5: policies not in force (their lever at its `off` setting, no bill waiting to
## bring them in): key -> node, kept off the board and offered by the Add policy sheet
## (stage S15.1). A policy whose bill to introduce waits is on the board as a ghost.
var available := {}
var _appear := {}  # key -> 0..1, a policy just come into force growing onto the board
## Measured effects a year on, from the bridge: lever -> {row: signed strength}.
var effects := {}
## Stage S13.4: the row a policy always links to when it moves it ([play.web] `balance`).
var budget_row := "budget_balance"
var _scales := {}  # row -> the most any lever moves it in the effects table
## True when the board came from [play.web]; false for an automatic one.
var authored := false
## Stage S32: the centre shows approval and the election only. A "capital" the screen still sets
## is neither drawn nor spoken: the top bar keeps political capital.
var centre := {}:  # approval, its change and the election's texts for the centre medallion
	set(value):
		# Stage S32: a new figure counts up or down from the one shown.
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
		_speak()  # stage S24: what a screen reader is told of the centre, when the arrows are on it
var hover := ""
var selected := ""
## While a popup or sheet is open the board takes no input.
var input_enabled := true
## Stage S14.1: approval from which a group's arc is green, and below which it is red
## ([play.web] approval_good, approval_bad).
var approval_good := 0.38
## Stage S26: the word for a group's figure (its backing of the government), set by the screen
## from PoliticsPanel.approval_word(): "Approval", or "Coalition" where more than one party
## governs. For a group's tag and its spoken name, and the key's rows.
static var group_word := "Approval"
## Stage S15.3: the scenario's [play.web], for the screens that read presentation keys from it.
var play_web := {}
var approval_bad := 0.28
## Stage S20: [play.web] `rings = "plain"`: every statistic's ring in one neutral ink, green and
## red left to the badge of how it moved last month.
## Stage S32: plain is the default (the owner's decision 1). A scenario that says `rings = "kind"`
## keeps the ring's colour by what kind of thing a statistic measures, as since stage S14.1.
var rings_plain := true
## Stage S32: whether a scenario's [play.web] has plain rings: yes unless it says `rings = "kind"`.
static func plain_rings(web: Dictionary) -> bool:
	return str(web.get("rings", "plain")) != "kind"


## Stage S14.1: a board drawn for the key (main.gd): its nodes are set by hand, never laid out.
var demo := false
## Stage S32: the term in months ([play] term), for the rim of the centre that fills as it passes.
var term := 60
## Stage S32: motion when a month turns. While it runs, what a node showed before the month:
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
## Stage S14.4: true while the effects table comes in (main.gd sets it). Stage S31: the board
## shows no words for it.
var measuring := false
## Stage S15.1: search: while `searching`, nodes not in `matches` (key -> true) are dimmed.
var searching := false
var matches := {}
## Stage S15.1: a node lit by search or a situation: a ring round it, easy to find anywhere.
var lit := ""
## Stage S33: the statistics the player has pledged on (key -> true): each wears a ring of the main colour.
var pledged := {}:
	set(value):
		if value != pledged:
			pledged = value
			if _node_layer != null:
				_node_layer.queue_redraw()
			_renamed()  # stage S50: a pledge's policy is named at rest
## Stage S49.7: the National Taboos on the board: node key -> {broken (its line crossed, or its
## blow still fading), line (where the line falls on the policy's gauge, 0 to 1, or -1)}. Each
## wears the taboo's mark at its top left, and a policy's gauge a short red tick at its line.
var taboo := {}:
	set(value):
		if value != taboo:
			taboo = value
			if _node_layer != null:
				_node_layer.queue_redraw()
			_renamed()  # stage S50: a National Taboo's policy is named at rest
## Stage S15.1: situations on nodes: key -> [tone ("good", "bad", "plain")], a small flag each.
## Stage S21: the names stand clear of the flags (a flag over Debt to GDP's figure overprinted
## it), so a change in which nodes are flagged, a few times a term, places the names again round
## those that need not move; never by the frame.
var node_flags := {}:
	set(value):
		var was := _flag_counts(node_flags)
		node_flags = value
		if _flag_counts(node_flags) != was and not nodes.is_empty() and size.x >= 10.0 and size.y >= 10.0 and not demo:
			_relabel()
			queue_layers()
		else:
			_renamed()  # stage S50: a flagged policy is named at rest

## Stage S37: boxes over the board (in its own coordinates) that the names keep clear of: the
## pledge tracker in the corner. Changed a few times a game; the names are placed again then.
var keep_clear: Array = []:
	set(value):
		if value == keep_clear:
			return
		keep_clear = value
		if not nodes.is_empty() and size.x >= 10.0 and size.y >= 10.0 and not demo:
			_relabel()
			queue_layers()

var _entries := {}
var _consumers := {}
var _unit := 1.0
## Stage S13.6: smaller nodes on a crowded board: the rim's and the groups' own factors.
var _node_scale := 1.0
var _group_scale := 1.0
var _c := Vector2.ZERO
var _rim: Array = []  # [glyph, position, angle, rect] for the area names along the rim
var _arcs: Array = []  # per area, the rim arc's points (in two pieces, either side of its name)
var _arc_ends: Array = []  # for each piece, the end of the area's arc it holds: 0 the start, 1 the end
var _group_ring: Ring  # the groups' ring (the band's middle line), or null
var _rim_ring: Ring  # stage S19: the ring the areas' names and arcs are set along
var _group_band := 0.0  # its thickness in pixels
var _families: Array = []  # glyphs of the families' names, as _rim's
var _links: Array = []  # {from, to, sign, strength, measured, points, tone, tag_at}
var _link_tags: Array = []  # stage S27: the sign tags' boxes on the links shown
var _linked := {}  # stage S14.1: the keys the links shown touch
var _link_key := ""
var _draw_in := 1.0
var _flow := 0.0
var _dim := 0.0
var _lift := {}  # key -> 0..1
var _lift_tweens := {}
var _pulses := {}  # key -> seconds since the pulse began
var _animating := false  # stage S14.1: a layer moved last frame and wants one still frame after
var _widths := {}  # stage S14.1: measured strings, font -> size -> text -> width (stage S31)
var _label_faults := 0  # stage S19: the names the last layout left without a clear place
var _label_work := 0  # and how many places it tried for them
var _outer_ring: Ring  # stage S20: the policies' ring, and the gap between two areas on it
var _area_gap := 0.0
var _inner_ring: Ring  # stage S20: the back row's ring, where the spokes between areas end
var _ring_start := 0.0  # stage S20: how far round the outer ring the first area begins
var _start_set := {}  # stage S31: the policies in force when the game began (key -> true)
var _laid := {}  # stage S31: the nodes on the board when it was last laid out
## Stage S50.1: the most policies a rim keeps slots for, those on the board and those that can be
## brought in (layout): beyond it the discs would be too small or too close.
const RESERVE_MOST := 100
var _laid_sig := ""  # stage S50.1: what the rim was last laid out for (_layout_sig) ...
var _laid_places := {}  # ... the places it found (_places_now) ...
var _laid_quiet := {}  # ... the areas whose names fell quiet ...
var _laid_faults := 0  # ... and its faults (layout)
var _laid_hidden := {}  # ... and the statistics whose names gave way
## Stage S50.1: the statistics whose names give way at rest on a crowded board (key -> true), set
## once from the layout (_give_way), so the same board shows the same names every month.
var _hidden := {}
var _plain := false  # stage S31: names placed for the first month's figures, without the flags
var _plain_names := {}  # stage S31: each name as the layout set it, before figures and flags
var _plain_faults := 0
var _glide_tween: Tween
var _digits := RegEx.create_from_string("[0-9]")
var _tween_links: Tween
var _tween_dim: Tween
## Stage S13.6: how many times the set of links shown has been replaced (for the checks:
## a link set held steady under the pointer), the links' fade when measured ones replace
## those from the formulas, and the short grace before a hover ends.
var link_sets := 0
var _link_fade := 1.0
var _leave: Timer
const LEAVE_GRACE := 0.15
## Stage S24: the board by the keyboard. `key_lit` is the node the arrows are on ("" for none);
## `by_key` is true while the keys, not the pointer, put it there (only then is its ring drawn,
## and only then do Enter, Space and Esc act on it). `_last_opened` is the node whose popup was
## last open, where the first arrow starts.
var key_lit := ""
var by_key := false
var _last_opened := ""
var _summary := ""  # "The board: N policies, M statistics, K voter groups", for a screen reader
## Stage S50: the rim in two rows (see TWO_ROWS_BELOW), and how far out from the policies' ring
## the outer row and the inner row stand.
var _two_rows := false
var _row_out := 0.0
var _row_in := 0.0
## Stage S50: the policies whose names stand at rest (named_at_rest), as last placed.
var _named := {}
## Stage S50: the area opened by its name on the rim ("" for none): its policies laid out in a card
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
var _closing: Array = []  # stage S50: the keys still moving back to the rim as an area closes
## Stage S50: the area whose name is under the pointer ("" for none).
var area_hover := ""
var _base: Control
var _link_layer: Control
var _node_layer: Control
var _fx_layer: Control


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	# Stage S24: the board draws its own focus ring, round the node the arrows are on (_draw_nodes).
	set_meta("focus_drawn", true)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for layer in ["base", "links", "nodes", "effects"]:
		var c := Control.new()
		c.name = layer
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(c)
	_base = get_node("base")
	_link_layer = get_node("links")
	_node_layer = get_node("nodes")
	_fx_layer = get_node("effects")
	_base.draw.connect(_draw_base)
	_link_layer.draw.connect(_draw_links)
	_node_layer.draw.connect(_draw_nodes)
	_fx_layer.draw.connect(_draw_effects)
	# Stage S14.1: only the window changes the board's size; it is laid out again at once.
	resized.connect(layout)
	_leave = Timer.new()
	_leave.one_shot = true
	_leave.timeout.connect(func() -> void: set_hover(""))
	add_child(_leave)


# ---------------------------------------------------------------------------- building

## Builds the board from the catalogue (name -> entry), the scenario's [play] table and the
## player's levers. `label_of` gives a result row's label as the screen shows it. Stage
## S13.5: `lever_of` and `pending` (as for refresh) decide which policies are in force.
func build(entries: Dictionary, play: Dictionary, levers: Array, label_of: Callable, lever_of := Callable(), pending := {}) -> void:
	_entries = entries
	_consumers.clear()
	for name in entries:
		var entry: Dictionary = entries[name]
		for list in [entry.get("inputs", PackedStringArray()), entry.get("lagged_inputs", PackedStringArray())]:
			for used in list:
				if not _consumers.has(used):
					_consumers[used] = PackedStringArray()
				if not (_consumers[used] as PackedStringArray).has(name):
					_consumers[used].append(name)
	nodes.clear()
	_laid_sig = ""  # stage S50.1: new nodes, laid out afresh
	available.clear()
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
	play_web = web
	approval_good = float(web.get("approval_good", 0.38))
	approval_bad = float(web.get("approval_bad", 0.28))
	rings_plain = plain_rings(web)
	term = maxi(1, int(play.get("term", 60)))  # stage S32: for the centre's rim
	var player := {}
	for entry in levers:
		player[str(entry["name"])] = entry
	if authored:
		for area in web.get("areas", []):
			var a := {"name": str(area.get("name", "")), "icon": str(area.get("icon", "")), "policies": [], "indicators": []}
			for p in area.get("policies", []):
				var own := PackedStringArray()
				for lever in p.get("levers", []):
					if player.has(str(lever)) and not hidden_levers.has(str(lever)):
						own.append(str(lever))
				if own.is_empty():
					continue
				var key := "policy:" + str(p.get("key", own[0]))
				# Stage S15.3: [play] `labels` may give a policy a shorter name for the board, by its
				# key; its popup keeps the whole name.
				var long := str(p.get("label", entries[own[0]].get("label", own[0])))
				var pk := str(p.get("key", ""))
				var own_row: bool = rows.has(pk) and str(entries.get(rows[pk], {}).get("kind", "")) != "lever"  # a statistic's label, not this
				var short: String = long if own_row else str(play.get("labels", {}).get(pk, long))
				_add(key, "policy", short, str(p.get("icon", "")), int(p.get("size", 2)), a["name"], own, "", own[0])
				nodes[key]["long_label"] = long
				# Stage S47: the statistics the scenario says this policy moves (`moves`, by row): its
				# links and the "Driven by" lists show only these, as measured. Without the key, all.
				if p.has("moves"):
					nodes[key]["moves"] = PackedStringArray(Array(p["moves"]).map(func(r): return str(r)))
				a["policies"].append(key)
				# Stage S13.5: how its first lever reads (levels, a unit, what an amount is for),
				# written into the catalogue entry so every screen says it the same way; and the
				# setting at which it is not in force, held as the engine stores it.
				_describe(entries.get(own[0], {}), p)
				nodes[key]["line"] = str(p.get("line", ""))
				if p.has("off") and own.size() == 1:
					var off := float(p["off"])
					nodes[key]["off"] = off
					nodes[key]["off_stored"] = off * (fmt.minor if fmt != null and entries[own[0]].get("money", false) else 1)
			for i in area.get("indicators", []):
				var row := str(i.get("row", ""))
				if not rows.has(row.trim_prefix("-")):
					continue
				_describe(entries.get(rows[row.trim_prefix("-")], {}), i)
				var key := "indicator:" + row
				_add(key, "indicator", label_of.call(row), str(i.get("icon", "")), int(i.get("size", 2)), a["name"],
					PackedStringArray(), row, rows[row.trim_prefix("-")], str(i.get("better", "")))
				if str(i.get("known", "")) != "":  # stage S43.10: a row true while the figure means something
					nodes[key]["known"] = str(i["known"])
				a["indicators"].append(key)
			a["all"] = a["policies"].duplicate()
			if not a["policies"].is_empty() or not a["indicators"].is_empty():
				areas.append(a)
		# A lever the table does not place (a mod's, say) gets a policy of its own, in the
		# area of its group's name, or a new area of that name.
		var placed := {}
		for key in nodes:
			for lever in nodes[key]["levers"]:
				placed[lever] = true
		for entry in levers:
			var lever := str(entry["name"])
			if placed.has(lever) or hidden_levers.has(lever):
				continue
			var group := str(entry.get("group", "")) if str(entry.get("group", "")) != "" else "Other"
			var home: Dictionary = {}
			for a in areas:
				if a["name"] == group:
					home = a
			if home.is_empty():
				home = {"name": group, "icon": "", "policies": [], "indicators": [], "all": []}
				areas.append(home)
			var key := "policy:" + lever
			# Stage S21: drawn with the pictogram its lever names (`icon`, a file in client/icons),
			# else its area's, so a mod's policy in Tax looks like the policies beside it; the
			# generic gear only in an area of its own.
			var icon := str(entry.get("icon", ""))
			if icon == "" or not ResourceLoader.exists("res://icons/%s.svg" % icon):
				icon = str(home.get("icon", ""))
			_add(key, "policy", str(entry.get("label", lever)), icon, 2, group, PackedStringArray([lever]), "", lever)
			home["policies"].append(key)
			home["all"].append(key)
	else:
		_automatic(entries, play, levers, rows, label_of)
	for g in groups:
		var row := str(g.get("row", ""))
		if not rows.has(row):
			continue
		var key := "group:" + str(g.get("key", row))
		_add(key, "group", str(g.get("label", row)), str(g.get("icon", "group")), 2, "", PackedStringArray(), row, rows[row], "high")
		# Stage S13.4: its family on the board, its share of the electorate (which sizes it),
		# the flag that picks its households, and what to say for an approval of nought.
		for field in ["share", "family", "households", "note", "estimate"]:
			nodes[key][field] = str(g.get(field, ""))
		nodes[key]["share_value"] = -1.0
	_add("centre", "centre", "Government", "vote", 3, "", PackedStringArray(), "", "", "")
	# Stage S22: the government's approval is better higher in every scenario, whatever the
	# scenario's table says of it (the hung parliament's said nothing, and its rise was in ink).
	var politics: Dictionary = play.get("politics", {})
	for row in [str(politics.get("support", "")), str(politics.get("own", ""))]:
		if row != "" and nodes.has("indicator:" + row):
			nodes["indicator:" + row]["better"] = "high"
	selected = ""
	hover = ""
	if lever_of.is_valid():
		_sync(lever_of, pending)
	_order_nodes()  # also for a board with no size yet (no display)
	layout()


## Stage S13.5: copies a [play.web] item's description of its value into a catalogue entry.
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
		entry["places"] = int(item["places"])  # stage S47: a rate's places ("0.25%")


## Stage S13.5: the policy nodes, on the board or not.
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
	for a in areas:
		if a["name"] == area:
			for key in a["all"]:
				if available.has(key):
					out.append(key)
	return out


## Stage S13.5: puts each policy on the board or off it: in force (its lever off its `off`
## setting), a ghost (a bill to introduce it waiting) or available to introduce (stage S15.1:
## offered by the Add policy sheet, not on the board). A ghost that
## comes into force grows onto the board. True when the board changed.
func _sync(lever_of: Callable, pending: Dictionary) -> bool:
	var changed := false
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
		for key in [hover, selected, _link_key]:
			if key != "" and not nodes.has(key):
				hover = "" if hover == key else hover
				selected = "" if selected == key else selected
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
				_node_layer.queue_redraw(), 0.001, 1.0, 0.6)
			tween.tween_callback(func() -> void: _appear.erase(key))
	return changed


## A board for a scenario without [play.web]: an area per lever group (in the order the
## model names them), one policy per lever, and the headline and watch rows as indicators,
## each in the sector of the area whose levers reach it, or the emptiest.
## Stage S20: a model with more levers than AUTO_EACH_MOST (the United Kingdom's has a hundred)
## has a policy per lever group instead, holding the group's levers as Income tax holds its
## seven on the designed board, named by the group (or by its lever, where it has one), larger
## for a group of five or more, all in one area: a hundred discs a rim's length apart left no
## room for their names, which overprinted one another.
func _automatic(entries: Dictionary, play: Dictionary, levers: Array, rows: Dictionary, label_of: Callable) -> void:
	var by_name := {}
	# Stage S21: what the board makes itself is named for what it is: an area of levers with no
	# group of the model's is not named on the rim (its policies' popups still say "Policy"), and
	# a statistic belongs to no area (its popup says "Statistic", never the name of an area of
	# policies over it).
	if levers.size() > AUTO_EACH_MOST:
		var area := {"name": "", "icon": "", "policies": [], "indicators": [], "unnamed": true}
		areas.append(area)
		var held := {}  # group -> its levers, in the model's order
		for entry in levers:
			var group := str(entry.get("group", "")) if str(entry.get("group", "")) != "" else "Policy"
			if not held.has(group):
				held[group] = PackedStringArray()
			held[group].append(str(entry["name"]))
		for group in held:
			var own: PackedStringArray = held[group]
			var label := str(group) if own.size() > 1 else str(entries.get(own[0], {}).get("label", own[0]))
			var key := "policy:" + own[0]
			# Stage S22: the group's pictogram, else its one lever's (an automatic board was all gears).
			var icon := pictogram_for(str(group)) if own.size() > 1 else lever_pictogram(entries.get(own[0], {}), str(group))
			_add(key, "policy", label, icon, 3 if own.size() >= 5 else 2, "Policy", own, "", own[0])
			area["policies"].append(key)
	else:
		for entry in levers:
			var group := str(entry.get("group", "")) if str(entry.get("group", "")) != "" else "Policy"
			if not by_name.has(group):
				by_name[group] = {"name": group, "icon": pictogram_for(group), "policies": [], "indicators": [], "unnamed": str(entry.get("group", "")) == ""}
				areas.append(by_name[group])
			var key := "policy:" + str(entry["name"])
			# A small board labels every policy; a large one only on hover and zoom.
			# Stage S22: drawn with its lever's pictogram, else its group's (see lever_pictogram).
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
		# Stage S22: a statistic's own pictogram where client/icons has one of its name, else the
		# neutral mark (it wore the crossed arrows, which mark a situation).
		var icon := pictogram_for(str(k).trim_prefix("-"))
		if icon == "":
			icon = pictogram_for(str(label_of.call(k)))
		_add(key, "indicator", label_of.call(k), icon, 3 if headline.has(k) else 2, "", PackedStringArray(), k, name)
		home["indicators"].append(key)


## Stage S22: on an automatic board, a lever's pictogram: the one it names (`icon`, which the
## bridge passes), else its group's (pictogram_for), else "" (the gear, a policy's own mark).
static func lever_pictogram(entry: Dictionary, group: String) -> String:
	var icon := str(entry.get("icon", ""))
	if icon != "" and ResourceLoader.exists("res://icons/%s.svg" % icon):
		return icon
	return pictogram_for(group)


## Stage S22: the pictogram in client/icons a name sensibly stands for, or "": the name as a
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


## Stage S43.10: whether a node's figure means something now: true unless the scenario names a row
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
	# Stage S22: a statistic with no pictogram of its own wears the neutral mark (Palette.icon of
	# ""), never the crossed arrows that head a situation.
	var fallback := {"policy": "policy", "indicator": "", "group": "group", "centre": "vote"}
	nodes[key] = {"key": key, "kind": kind, "label": label, "tier": clampi(tier, 1, 3), "area": area, "levers": levers,
		"row": row, "name": name, "better": better, "doc": str(entry.get("doc", "")),
		"icon": Palette.icon(icon if icon != "" else fallback.get(kind, "policy")), "pos": Vector2.ZERO, "r": 10.0,
		"label_rect": Rect2(), "fraction": -1.0, "pending": -1.0, "trend": 0, "value": "", "change": ""}


## Everything `start` reaches downstream through the formulas' inputs, stopping at the
## first node in `shown` on each path (the S12 reach search).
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


## What a value's formula reads (data columns and parameters left out: they never change).
func inputs_of(name: String) -> PackedStringArray:
	var entry: Dictionary = _entries.get(name, {})
	var out := PackedStringArray()
	for list in [entry.get("inputs", PackedStringArray()), entry.get("lagged_inputs", PackedStringArray())]:
		for used in list:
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
	var c := Vector2.ZERO
	var s := PackedFloat64Array()  # cumulative length, normalised to 1
	var phi := PackedFloat64Array()  # polar angle from the top, clockwise, 0..TAU
	var t := PackedFloat64Array()
	const N := 720

	func _init(centre: Vector2, a: float, b: float) -> void:
		c = centre
		rx = maxf(a, 1.0)
		ry = maxf(b, 1.0)
		var total := 0.0
		var last := Vector2.ZERO
		for i in N + 1:
			var u := -PI / 2.0 + TAU * float(i) / N
			var p := Vector2(rx * cos(u), ry * sin(u))
			if i > 0:
				total += p.distance_to(last)
			last = p
			s.append(total)
			t.append(u)
			phi.append(fposmod(atan2(p.y, p.x) + PI / 2.0, TAU) if i < N else TAU)
		for i in s.size():
			s[i] /= total
		phi[0] = 0.0

	func length() -> float:
		return PI * (3.0 * (rx + ry) - sqrt((3.0 * rx + ry) * (rx + 3.0 * ry)))

	## The point at a fraction of the way round, from the top, clockwise.
	func at(f: float) -> Vector2:
		f = fposmod(f, 1.0)
		var i := s.bsearch(f)
		i = clampi(i, 1, N)
		var k := (f - s[i - 1]) / maxf(s[i] - s[i - 1], 1e-12)
		var u := lerpf(t[i - 1], t[i], k)
		return c + Vector2(rx * cos(u), ry * sin(u))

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

	## Stage S14.1: the point `d` pixels outside the ring (inside for a negative `d`) at a
	## fraction of the way round, on the ellipse of the same centre that far wider and taller.
	func offset_at(f: float, d: float) -> Vector2:
		f = fposmod(f, 1.0)
		var i := clampi(s.bsearch(f), 1, N)
		var k := (f - s[i - 1]) / maxf(s[i] - s[i - 1], 1e-12)
		var u := lerpf(t[i - 1], t[i], k)
		return c + Vector2((rx + d) * cos(u), (ry + d) * sin(u))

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
		return pow(q.x / (rx + d), 2.0) + pow(q.y / (ry + d), 2.0) < 1.0


## Places every node for the board's current size: the board fills the room it is given.
## Stage S31: the board is laid out the same way whatever came before, so a loaded game shows
## it as it was saved. Stage S50.1: every policy the scenario offers is laid out, in force or
## not, and those not on the board are then taken off, each leaving its slot free. The nodes are placed
## with room for the first month's figures and without the flags; the names are then placed
## again for the figures and flags now shown (_relabel).
func layout() -> void:
	if demo or nodes.is_empty() or size.x < 10.0 or size.y < 10.0:
		return
	if _glide_tween != null and _glide_tween.is_valid():
		_glide_tween.kill()
	var reopen := _shut_for_layout()  # stage S50: laid out at rest, the open area opened again after
	_plain = true
	var lit_was := key_lit
	# Stage S50.1: every policy that can be brought in has its slot kept in its area: the rim is
	# laid out with all of them, and those not on the board are then taken off, leaving their
	# slots free. A policy brought in takes its own slot, so nothing else moves, whatever the
	# board holds (stage S31 laid out the policies in force at the start, and fitted the others
	# in among them, which moved the nodes beside them).
	# A rim that would hold more than RESERVE_MOST policies so keeps no slots (it is laid out again
	# when one is brought in).
	var present: Array = []
	var spare: Array = []
	var on_rim := 0
	for a in areas:
		present.append(a["policies"])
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
	if not spare.is_empty():
		_order_nodes()
	# Stage S50.1: the same board at the same size is laid out once; laid out again, the places
	# found are set back (a policy brought in or taken off, a check that lays it out again).
	var sig := _layout_sig()
	if sig == _laid_sig:
		_restore(_laid_places)
		_quiet = _laid_quiet.duplicate()
		_hidden = _laid_hidden.duplicate()
		_label_faults = _laid_faults
	else:
		_hidden = {}
		_lay_out()
		_give_way()
		_laid_sig = sig
		_laid_places = _places_now()
		_laid_quiet = _quiet.duplicate()
		_laid_hidden = _hidden.duplicate()
		_laid_faults = _label_faults
	if not spare.is_empty():
		# Their names go with them; every other name stays where the layout set it.
		for key in spare:
			nodes.erase(key)
			_named.erase(key)
		for i in areas.size():
			areas[i]["policies"] = present[i]
		_order_nodes()
		if _link_key != "":
			_tessellate()
	if lit_was != "" and nodes.has(lit_was) and key_lit != lit_was:
		key_lit = lit_was
		_speak()
	_plain_names.clear()
	for key in nodes:
		var kept := {}
		for field in NAME_FIELDS:
			if nodes[key].has(field):
				kept[field] = nodes[key][field]
		_plain_names[key] = kept
	_plain_faults = _label_faults
	_plain = false
	_laid.clear()
	for key in nodes:
		_laid[key] = true
	if not node_flags.is_empty() or not _named_now().is_empty() or nodes.keys().any(func(k): return nodes[k].get("figured", false) and _figure_room(nodes[k]) != float(nodes[k].get("figure_room", 0.0))):
		_relabel()
	_reopen(reopen)
	queue_layers()


## Stage S31: the names placed again for the figures and the flags now shown, from where the
## layout set them, so that they too depend only on the board and what it shows.
func _relabel() -> void:
	var reopen := _shut_for_layout()
	_named_for = _named_now()
	_hidden = _laid_hidden.duplicate()
	_plain_back()
	_place_labels(true)
	# Stage S50.1: where the names that matter now (a bill's, say) or a flag leave the statistics'
	# names worse placed than the layout left them, the policies' names stand only when pointed at:
	# first round the names the layout set, held, then with those near a fault placed afresh, then
	# all. The way with the fewest faults is kept, and a statistic's name still at fault gives way.
	for way in 3:
		if _label_faults <= _plain_faults:
			break
		var got := _places_now()
		var got_faults := _label_faults
		var got_hard := _hard
		var got_quiet := _quiet.duplicate()
		_plain_back()
		_names_dropped = true
		if way == 0:
			_place_held()
		else:
			_place_labels(way == 1)
		_names_dropped = false
		if _label_faults >= got_faults:
			_restore(got)
			_label_faults = got_faults
			_hard = got_hard
			_quiet = got_quiet
	if _label_faults > _plain_faults:
		_give_way()
	_reopen(reopen)


## Stage S50.1: the names as the layout set them (_relabel).
func _plain_back() -> void:
	for key in _plain_names:
		if nodes.has(key):
			for field in NAME_FIELDS:
				if field != "ring_f":
					nodes[key].erase(field)
			nodes[key].merge(_plain_names[key], true)
	_label_faults = _plain_faults


## Stage S50.1: a statistic's name stands at rest only where it is clear of every other name,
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
			var before := _places_now()
			var hard := _hard
			_hidden[other] = true
			_place_held()
			if _names_at_fault().size() < bad.size():
				gave = true
				break
			_hidden.erase(other)
			_restore(before)
			_hard = hard
		if not gave:
			_hidden[key] = true
			_place_held()
	var back: Array = _hidden.keys()
	back.sort_custom(func(a, b): return _stays_before(a, b, rank))
	for key in back:
		var before := _places_now()
		var hard := _hard
		var faults := _label_faults
		_hidden.erase(key)
		_place_held()
		if not nodes[key].get("rest", false) or not _names_at_fault().is_empty() or _label_faults > faults:
			_hidden[key] = true
			_restore(before)
			_hard = hard
			_label_faults = faults


## Stage S50.1: the names placed again with those clear where they stand held.
func _place_held() -> void:
	_held = true
	_place_labels_once(true)
	_held = false
	_label_faults += _name_faults().size()


## Stage S50.1: the statistics whose names stand at rest and are not clear.
func _names_at_fault() -> Array:
	var bad: Array = _hard.filter(func(k): return nodes.has(k) and nodes[k]["kind"] == "indicator" and not _hidden.has(k))
	for key in _name_faults():
		if nodes[key]["kind"] == "indicator" and not bad.has(key) and not _hidden.has(key):
			bad.append(key)
	return bad


## Stage S50.1: the three nearest statistics to `key` that matter less, their names at rest.
func _lesser_near(key: String) -> Array:
	var at: Vector2 = nodes[key]["pos"]
	var out: Array = keys_of_unordered("indicator").filter(func(k): return k != key and not _hidden.has(k) and not _matters(k) \
		and nodes[k].get("rest", false) and at.distance_to(nodes[k]["pos"]) < 150.0 * _unit)
	out.sort_custom(func(a, b): return at.distance_to(nodes[a]["pos"]) < at.distance_to(nodes[b]["pos"]))
	return out.slice(0, 3)


## Stage S50.1: whether a statistic's name matters at rest: pledged, a taboo's, or with a figure.
func _matters(key: String) -> bool:
	return pledged.has(key) or taboo.has(key) or bool(nodes[key].get("figured", false))


## Stage S50.1: whether statistic `a`'s name keeps its place at rest before `b`'s (_give_way).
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


## Stage S50.1: whether a statistic's name gave way at rest (for the drawing and the checks).
func gave_way(key: String) -> bool:
	return _hidden.has(key)


## Stage S50.1: what a layout depends on: the board's size, its areas and nodes in order, and
## what sizes each node and its name at rest (a group's share, a statistic's starting figure).
func _layout_sig() -> String:
	var parts := PackedStringArray([str(size), str(demo)])
	for a in areas:
		parts.append("%s|%s|%s" % [a["name"], a["policies"], a["indicators"]])
	for key in order:
		var n: Dictionary = nodes[key]
		parts.append("%s|%s|%s|%s|%s|%s" % [key, n.get("label", ""), n.get("tier", ""), n.get("start_figure", ""),
			n.get("share_value", ""), n.get("long_label", "")])
	return "\n".join(parts)


## Lays the board out afresh: the nodes now on it, with no regard to where they stood.
func _lay_out() -> void:
	# Stage S14.5: where round the rim the first area begins decides which areas sit at the
	# crowded top and bottom; a few beginnings are tried and the first kept that gives every
	# node's name a clear place (stage S19: beside its own node or on a leader; else the one
	# that leaves fewest without).
	# Stage S19: a board too full for every name is not tried from every beginning: once
	# LAYOUT_WORK places have been tried, the best beginning so far is kept (a second or two,
	# where the search for a beginning that labelled every node used to take four).
	# Stage S50 (third pass): where no beginning gives a rim in one row with every statistic's
	# name clear, the rim in two rows is tried too (a model grown by a few statistics or policies
	# can leave one row too crowded), and the layout with fewest faults kept.
	# Stage S50 (third pass): the first beginning is laid out in full; the others are first
	# looked at quickly (_quick: are the statistics' names clear?), and only one that passes is
	# laid out in full, so a crowded board does not take seconds.
	# Stage S50.1: every beginning is first looked at quickly, the first too (a crowded board's
	# first beginning laid out in full and found wanting cost seconds), and where none passes the
	# best few (MEND_STARTS) are laid out in turn with their statistics moved to free their names
	# (_mend), until one is clear; else the one with fewest faults is kept.
	var looked: Array = []  # [score, order looked at, beginning, mode, whether in two rows]
	var in_two := {}  # stage S50.1: the beginnings that took two rows of themselves: not looked at again
	for mode in 2:
		if mode == 1 and _two_rows:
			break  # the rim was in two rows already
		var work := 0
		for turn in START_TURNS:
			if mode == 1 and in_two.has(turn):
				continue
			_quick = true
			_layout_from(turn, mode == 1)
			_quick = false
			if _two_rows:
				in_two[turn] = true
			work += _label_work
			if _label_faults == 0 and not _crowded:
				_layout_from(turn, mode == 1)
				work += _label_work
				if _label_faults == 0:
					return
			var score := _label_faults + (100 if _crowded else 0)  # discs too close: worst of all
			looked.append([score, looked.size(), turn, mode, _two_rows])
			if work > LAYOUT_WORK:
				break
	looked.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var best: Array = []
	var fewest := 1 << 30
	var last: Array = []
	_mending = true
	var starts: Array = looked.slice(0, MEND_STARTS if int(looked[0][0]) < 100 else 1)
	# The rim in one row comes first, where a beginning keeps it (DESIGN rule 31: two rows last).
	var one_row: Array = looked.filter(func(a): return not a[4] and int(a[0]) < 100)
	if not one_row.is_empty():
		starts.erase(one_row[0])
		starts.push_front(one_row[0])
		starts = starts.slice(0, MEND_STARTS)
	for start in starts:
		_layout_from(start[2], start[3] == 1)
		last = start
		var left := _label_faults + (100 if _crowded else 0)
		if left < fewest:
			fewest = left
			best = start
		if left == 0:
			break
	if best != last:
		_layout_from(best[2], best[3] == 1)
	_mending = false


var _quick := false  # stage S50: a beginning of the rim only looked at (_lay_out)
var _row_boost := {}  # stage S50.1: area name -> how much more of the rim it asks in two rows
var _row_rounds := 0  # stage S50.1: how many times each has asked, this beginning
var _boosting := 0  # stage S50.1: how many times the rim has been laid out again for it
var _crowded := false  # stage S50.1: the rim's two rows left two discs too close (_layout_from)
var _flat_need: Array = []  # stage S50.1: each area's least share of the statistics' ring above and below the groups (_allocate)
var _hard: Array = []  # stage S50.1: the statistics whose names found no clear place (_place_labels_once)
var _release := {}  # stage S50.1: names not held in placing the names again (_place_labels_once)
var _held := false  # stage S50.1: names placed round those held, with no other way tried (_mend)
var _mending := false  # stage S50.1: the layout kept where no beginning passed mends its statistics (_mend)
## Stage S50.1: how many beginnings of the rim are laid out in full and mended (_lay_out).
const MEND_STARTS := 2
## Stage S50.1: how much work _mend may do, in names placed again round those held (some 40 ms
## each; placing all again counts five), and how many places for each statistic are tried so.
const MEND_MOST := 20
const MEND_AFRESH := 1
## Stage S50.1: the ways a statistic whose name has no clear place is moved to make one (_mend),
## in units: outwards and along the ring (_mend_steps).
const MEND_OUT := [0.0, 10.0, -8.0, 18.0, 26.0, 34.0, 44.0]
const MEND_ALONG := [0.0, 10.0, -10.0, 18.0, -18.0, 28.0, -28.0]


## Stage S50.1: a statistic whose name finds no clear place (against the group ring, say, where a
## crowded rim leaves the statistics little room) is moved a little, out from the centre or along
## its ring, where its disc stands clear, and its name placed again round the others, held; the
## first move that leaves fewer faults is kept. Bounded: a few moves for each such statistic.
func _mend() -> void:
	var tries := 0
	for once in 3:
		if _label_faults == 0:
			return
		var bad: Array = _hard.filter(func(k): return nodes.has(k) and nodes[k]["kind"] == "indicator")
		for key in _name_faults():
			if nodes[key]["kind"] == "indicator" and not bad.has(key):
				bad.append(key)
		if bad.is_empty():
			return
		var mended := false
		for key in bad:
			var n: Dictionary = nodes[key]
			var home: Vector2 = n["pos"]
			var out := (home - _c).normalized()
			var along := Vector2(-out.y, out.x)
			var before := _places_now()
			var faults := _label_faults
			var hard := _hard
			# First its place is swapped with each other statistic's of its area (a long name
			# goes where there is room for it) ...
			var area: Dictionary = area_named(area_of(key))
			var stats: Array = area.get("indicators", [])
			var swapped := false
			for other in stats.duplicate():
				if other == key or not nodes.has(other) or tries >= MEND_MOST:
					continue
				_swap_places(area, key, other)
				if not _disc_clear(key, nodes[key]["pos"]) or not _disc_clear(other, nodes[other]["pos"]):
					_swap_places(area, key, other)  # discs of other sizes: the swap does not fit
					continue
				tries += 5
				_held = true
				_place_labels_once(false)
				_held = false
				_label_faults += _name_faults().size()
				if _label_faults < faults:
					swapped = true
					break
				_swap_places(area, key, other)
				_restore(before)
				_label_faults = faults
				_hard = hard
			if swapped:
				mended = true
				if _label_faults == 0:
					return
				continue
			# ... then it is moved a little.
			var clear := 0
			for step in _mend_steps():
				var p: Vector2 = home + (out * step.x + along * step.y) * _unit
				if not _disc_clear(key, p):
					continue
				if tries >= MEND_MOST:
					_restore(before)
					_label_faults = faults
					_hard = hard
					return
				tries += 1
				n["pos"] = p
				_held = true
				_place_labels_once(true)
				_label_faults += _name_faults().size()
				# The first place clear for the disc is tried with every name placed again
				# too (some five times the work).
				clear += 1
				if _label_faults >= faults and clear <= MEND_AFRESH:
					tries += 5
					_place_labels_once(false)
					_label_faults += _name_faults().size()
				_held = false
				if _label_faults < faults:
					mended = true
					break
				_restore(before)
				_label_faults = faults
				_hard = hard
			if _label_faults == 0:
				return
		if not mended:
			return


## Stage S50.1: two statistics of an area change places (and places in its order).
func _swap_places(area: Dictionary, a: String, b: String) -> void:
	for field in ["pos", "ring_f", "rim_row"]:
		var x: Variant = nodes[a].get(field)
		var y: Variant = nodes[b].get(field)
		if x != null and y != null:
			nodes[a][field] = y
			nodes[b][field] = x
	var stats: Array = area["indicators"]
	var i := stats.find(a)
	var j := stats.find(b)
	stats[i] = b
	stats[j] = a
	_order_nodes()


## Stage S50.1: the moves _mend tries, nearest first.
static func _mend_steps() -> Array:
	var steps: Array = []
	for o in MEND_OUT:
		for a in MEND_ALONG:
			if o != 0.0 or a != 0.0:
				steps.append(Vector2(o, a))
	steps.sort_custom(func(x, y): return x.length() < y.length())
	return steps


## Stage S50.1: two statistics whose discs stand too close (two rows of them on a short share)
## are set apart: one is moved, as _mend moves one, to the nearest place clear of every disc.
func _part_statistics() -> void:
	for once in 8:
		var pair := _stats_close()
		if pair.is_empty():
			return
		var moved := false
		for key in [pair[1], pair[0]]:
			var n: Dictionary = nodes[key]
			var home: Vector2 = n["pos"]
			var out := (home - _c).normalized()
			var along := Vector2(-out.y, out.x)
			for step in _mend_steps():
				var p: Vector2 = home + (out * step.x + along * step.y) * _unit
				if _disc_clear(key, p, false):
					n["pos"] = p
					moved = true
					break
			if moved:
				break
		if not moved:
			return


## Stage S50.1: two statistics whose discs (with the room a click takes) stand too close, or [].
func _stats_close() -> Array:
	var keys: Array = keys_of_unordered("indicator")
	for i in keys.size():
		var a: Dictionary = nodes[keys[i]]
		for j in range(i + 1, keys.size()):
			var b: Dictionary = nodes[keys[j]]
			var d := (a["pos"] as Vector2).distance_to(b["pos"])
			if d < node_reach(a) + node_reach(b) + 1.5 or d < float(a["r"]) + float(b["r"]) + 8.5:
				return [keys[i], keys[j]]
	return []


## Stage S50.1: whether a statistic's disc at `p` stands clear of every other node (with the room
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
		var rim := _outer_ring.offset_at(_outer_ring.fraction(a), 0.0).distance_to(_c)
		if p.distance_to(_c) > rim - (RADIUS[3] * 2.0 + 8.0) * _unit:
			return false
	return true


## The layout with the first area beginning `turn` of a half turn before the top.
func _layout_from(turn: float, two := false) -> void:
	if _boosting == 0:
		_row_boost = {}
		_row_rounds = 0
	_area_scale = {}  # stage S50
	_area_rows = {}
	_widths.clear()
	_shaped.clear()
	_unit = clampf(minf(size.x / 1.55, size.y) / 800.0, 0.72, 2.2)
	var u := _unit
	_c = size / 2.0 + Vector2(0, 6.0 * u)
	var rim_room := 34.0 * u  # the area names outside the policies
	var outer := Ring.new(_c, size.x / 2.0 - rim_room - RADIUS[3] * u - 14.0 * u, size.y / 2.0 - rim_room - RADIUS[3] * u - 6.0 * u)
	var gap := (RADIUS[3] * 2.0 + 44.0 + 12.0 * clampf(1.6 - _unit, 0.0, 1.0)) * u  # between the policy ring and the indicator ring (stage S14.4: a little more on a small screen, for the labels)
	var middle := Ring.new(_c, outer.rx - gap * 1.1, outer.ry - gap)
	# Stage S13.4: a closer back row when groups need the room inside it.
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
	var p_need := []
	var i_need := []
	var name_need := []  # stage S50: what each area's name on the rim needs
	for a in areas:
		var p := area_gap
		for key in a["policies"]:
			p += (2.0 * RADIUS[nodes[key]["tier"]] + 32.0) * u  # stage S13.5: room for labels on a fuller rim
			if nodes[key]["tier"] == 3:  # a label at rest wants room beside its node too
				p += 26.0 * u
		var m := area_gap
		for key in a["indicators"]:
			m += (2.0 * RADIUS[nodes[key]["tier"]] + 20.0) * u
		var name_font := Palette.display_turned(600, 2)
		var name_w := name_font.get_string_size(str(a["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(roundf(14.0 * u))).x
		p_need.append(maxf(p, name_w * 1.15 + area_gap))
		name_need.append(name_w * 1.15 + area_gap)
		i_need.append(m)
		a["rows"] = 1
	# Stage S50.1: above and below the group ring the statistics' names stand side by side, over or
	# under their nodes, in two staggered levels at most: an area there takes at least half the
	# width of its statistics' names (down the sides they stack, and their discs set the need).
	_mark_figured()
	_flat_need = []
	var name_font := Palette.display(500)
	for a in areas:
		var w := area_gap
		for key in a["indicators"]:
			var n: Dictionary = nodes[key]
			var px := node_label_size(n)
			var text := str(n["label"])
			var wide := _text_w(name_font, text, px)
			var split := wrap_label(text, name_font, px, 0.0)
			if split.size() == 2:
				wide = minf(wide, maxf(_text_w(name_font, split[0], px), _text_w(name_font, split[1], px)))
			if n.get("figured", false):
				wide = maxf(wide, _figure_room(n))
			w += (wide + 8.0 * u) * 0.5
		_flat_need.append(w)
	var start := outer.fraction(TAU - PI * turn) if areas.size() > 2 else 0.0
	_ring_start = start
	var shares := _allocate(p_need, i_need, start, outer, middle)
	var total_share := 0.0
	for s in shares:
		total_share += s
	# Stage S14.1: labels at the top and bottom of the rim sit side by side and want more of
	# its length than those down the sides, which stack: the areas there take more room (the
	# nodes' size still follows the plain need).
	var f0 := start
	var weighted := []
	for i in areas.size():
		var share: float = shares[i] / total_share
		weighted.append(p_need[i] * (1.0 + 0.0 * absf(cos(outer.angle(f0 + share / 2.0)))))
		f0 += share
	shares = _allocate(weighted, i_need, start, outer, middle)
	var weighted_total := 0.0
	for s in shares:
		weighted_total += s
	for i in shares.size():
		shares[i] *= total_share / weighted_total
	# Stage S13.6: a board with more nodes than its rings hold draws them smaller, never
	# overlapping (down to two thirds of their size).
	var fits := outer.length() / total_share
	_node_scale = clampf(fits, 0.66, 1.0)
	# Stage S50: a rim too short for its policies in one row takes them in two (_rows).
	_two_rows = two or fits < TWO_ROWS_BELOW
	if not _two_rows and fits < 1.0:
		# Stage S50 (second pass): an area's share of the rim follows its statistics as much as its
		# policies, and a disc is never drawn under DISC_LEAST: an area whose share is shorter than
		# its discs need at their size as drawn (with 1.5 px between gauges) asks for more, a few
		# times, the room coming from areas with length to spare.
		var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * u
		var k := clampf(0.75 + 0.2 * u, 0.9, 1.0)
		var scale := _node_scale
		if fits < 0.55:
			scale = clampf(0.66 * fits / 0.62, minf(8.0 / (RADIUS[1] * u * k), 0.66), 0.66)
		var boost := []
		var least := []  # each area's length in px for its discs at the step they need
		for i in areas.size():
			boost.append(1.0)
			var px := area_gap
			for key in areas[i]["policies"]:
				px += 2.0 * (maxf(RADIUS[nodes[key]["tier"]] * u * scale * k, DISC_LEAST) + gauge) + 6.0  # 1.5 px between gauges, and the rim's curve
			least.append(px)
		for attempt in 8:
			var floor_need := []
			for i in areas.size():
				floor_need.append(maxf(float(p_need[i]) * float(boost[i]), float(name_need[i])))
			var floored := _allocate(floor_need, i_need, start, outer, middle)
			var floored_total := 0.0
			for v in floored:
				floored_total += v
			var short := false
			for i in areas.size():
				var span: float = floored[i] / floored_total * outer.length()
				if span < float(least[i]):
					boost[i] = float(boost[i]) * float(least[i]) / maxf(span, 1.0) * 1.03
					short = true
			shares = floored
			total_share = floored_total
			if not short:
				break
	if _two_rows:
		var full := RADIUS[2] * u * clampf(0.75 + 0.2 * u, 0.9, 1.0)
		var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * u
		for i in areas.size():
			p_need[i] = maxf(area_gap + (areas[i]["policies"] as Array).size() * (full + gauge + 3.0), name_need[i])
			# Stage S50: the policies no longer push the statistics apart, so each statistic
			# asks for room for its name beside it.
			i_need[i] = float(i_need[i]) + (areas[i]["indicators"] as Array).size() * 24.0 * u
		shares = _share_rows(p_need, i_need, start, outer, middle)
		total_share = 0.0
		for s in shares:
			total_share += s
		_rows(outer, shares, total_share, full, gauge)
	# Stage S24: a rim far shorter than its policies need (1440x900: 0.46 of it, where the other
	# sizes played at have 0.62 to 0.66) set two discs 3 px apart and their hit circles over one
	# another (Fuel duty and Transport): there the discs are smaller still, never so small that
	# the least of them takes under 24 px with its margin (node_at).
	if fits < 0.55 and not _two_rows:
		var least := 8.0 / (RADIUS[1] * u * clampf(0.75 + 0.2 * u, 0.9, 1.0))
		_node_scale = clampf(0.66 * fits / 0.62, minf(least, 0.66), 0.66)
	var rim := Ring.new(_c, outer.rx + RADIUS[3] * u + 16.0 * u, outer.ry + RADIUS[3] * u + 12.0 * u)
	_rim_ring = rim
	_arcs.clear()
	_arc_ends.clear()
	_rim.clear()
	var f := start
	_next_row = 0
	for i in areas.size():
		var a: Dictionary = areas[i]
		var share: float = shares[i] / total_share
		var pad := area_gap * 0.5 / outer.length()
		a["pf0"] = f + pad
		a["pf1"] = f + share - pad
		if _two_rows:
			_place_rows(a["policies"], outer, f + pad, f + share - pad, false)
		else:
			_place_row(a["policies"], outer, f + pad, f + share - pad)
		var from := outer.angle(f)
		var to := outer.angle(f + share)
		a["from"] = from
		a["to"] = to
		var m0 := middle.fraction(from)
		var m1 := m0 + _span(middle, from, to)
		var mpad := area_gap * 0.5 / middle.length()
		if a["rows"] == 2:
			var front := []
			var back := []
			for k in a["indicators"].size():
				(front if k % 2 == 0 else back).append(a["indicators"][k])
			_place_row(front, middle, m0 + mpad, m1 - mpad)
			var i0 := inner.fraction(from)
			var i1 := i0 + _span(inner, from, to)
			var ipad := area_gap * 0.5 / inner.length()
			# The back row sits between the front row's nodes.
			var step := (i1 - i0 - 2.0 * ipad) / maxf(front.size(), 1)
			_place_row(back, inner, i0 + ipad + step * 0.5, i1 - ipad + (step * 0.5 if back.size() < front.size() else 0.0))
		else:
			_place_row(a["indicators"], middle, m0 + mpad, m1 - mpad)
		var polar_share := fposmod(to - from, TAU)
		_rim_name(a, rim, from + polar_share * 0.5, polar_share)
		f += share
	if not _quick:
		_part_statistics()
	_crowded = false
	if _two_rows:
		_settle_rows(outer)  # stage S50
		_crowded = rows_short() < 0.0  # stage S50.1: no rows found that keep every disc clear
		# Stage S50.1: an area whose discs stay too close asks for more of the rim, a few times
		# (its rows on the inner side of a curve are shorter than its share allows for).
		if _crowded and not _quick and _row_rounds < 16:
			_row_rounds += 1
			for name in _short_areas():
				_row_boost[name] = float(_row_boost.get(name, 1.0)) * 1.15
			_boosting += 1
			_layout_from(turn, true)
			_boosting -= 1
			return
	elif not _settle_row(outer):
		_layout_from(turn, true)  # stage S50: one row will not hold them
		return
	# Interest groups on a ring round the centre; the centre itself. Stage S13.4: with groups
	# the medallion is smaller, so the groups have a band of their own.
	var group_keys := keys_of_unordered("group")  # the scenario's order (dictionaries keep it)
	var centre_r := clampf(minf(inner.ry, middle.ry) * 0.62, 70.0 * u, 128.0 * u)
	_group_ring = null
	_families.clear()
	if not group_keys.is_empty():
		# Stage S14.4: the ring first, as large as the indicators allow; the medallion fills
		# what is inside it, leaving room for the families' names.
		_place_groups(group_keys)
		centre_r = clampf(_group_ring.rx - _group_band / 2.0 - 30.0 * u, maxf(58.0 * u, 64.0), 120.0 * u)
	nodes["centre"]["pos"] = _c
	nodes["centre"]["r"] = centre_r
	_order_nodes()
	if _quick:
		# Stage S50 (third pass): a quick look at a beginning of the rim (_lay_out): the
		# statistics' names with only the policies' that matter now.
		_quiet = {}
		for a in areas:
			_quiet[str(a["name"])] = true
		_place_labels_once(false)
		_label_faults += _name_faults().size()
	else:
		_place_labels()
		if _mending:
			_mend()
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
		var total := 0.0
		for s in shares:
			total += s
		var f := start
		var short := false
		for i in areas.size():
			var share: float = shares[i] / total
			var span := _span(middle, outer.angle(f), outer.angle(f + share)) * middle.length()
			# Stage S14.4: a second row only down the sides; above and below the group ring
			# there is height for one, so an area there takes more of the rim instead.
			# Stage S50.1: on a rim whose policies' discs came too close, at the top and bottom too.
			var side := absf(sin(outer.angle(f + share / 2.0))) > 0.8 or groups.is_empty() or _row_rounds > 0
			var rows := 1 if i_need[i] <= span or not side else 2
			areas[i]["rows"] = rows
			var wanted: float = i_need[i] / rows
			if not side and i < _flat_need.size():
				wanted = maxf(wanted, float(_flat_need[i]))  # stage S50.1
			if wanted > span * 1.001:
				shares[i] *= wanted / span
				short = true
			f += share
		if not short:
			break
	return shares


## Stage S50: each area's share of a rim in two rows. First what each area cannot do without: its
## policies' discs at their least (DISC_LEAST) and its statistics' discs side by side (through
## _allocate, which knows how far an angle reaches on the middle ring). What is left of the rim
## goes to the areas in proportion to how far that falls short of what they would like
## (`p_need` and `i_need`, again through _allocate), the statistics first. Down the sides an
## area's statistics stand in two rows only where one is too short for their discs side by side:
## on a full board a back row's names have little room.
func _share_rows(p_need: Array, i_need: Array, start: float, outer: Ring, middle: Ring) -> Array:
	var u := _unit
	var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * u
	var p_least := []
	var i_least := []
	for i in areas.size():
		var boost := float(_row_boost.get(str(areas[i]["name"]), 1.0))  # stage S50.1
		p_least.append(minf(float(p_need[i]) * boost, _area_gap + (areas[i]["policies"] as Array).size() * (DISC_LEAST + gauge + 5.0) * boost))
		var m := _area_gap
		for key in areas[i]["indicators"]:
			m += (2.0 * RADIUS[nodes[key]["tier"]] + 8.0) * u
		i_least.append(minf(m, float(i_need[i])))
	# The inner row runs on a shorter ellipse than the ring, the more so down the sides: an area's
	# policies want as much more of the ring as its inner row there is shorter.
	var p_want := p_need.duplicate()
	for i in areas.size():
		p_want[i] = float(p_want[i]) * float(_row_boost.get(str(areas[i]["name"]), 1.0))
	var d_in := -3.5 * (DISC_LEAST + gauge) - 4.0 * u
	var first := _allocate(p_least, i_least, start, outer, middle)
	var first_total := 0.0
	for x in first:
		first_total += x
	var f0 := start
	for i in areas.size():
		var f1: float = f0 + float(first[i]) / first_total
		var c := _path_length(outer.path(f0, f1, d_in, 3.0)) / maxf(_path_length(outer.path(f0, f1, 0.0, 3.0)), 1.0)
		c = clampf(c, 0.5, 1.0)
		p_least[i] = _area_gap + (float(p_least[i]) - _area_gap) / c
		p_want[i] = _area_gap + (float(p_want[i]) - _area_gap) / c
		f0 = f1
	# The statistics' names are served before the policies' comfort: the least, then the
	# statistics as they would like with the policies at their least, then all as they would like.
	var length := outer.length()
	var shares := _allocate(p_least, i_least, start, outer, middle)
	for next in [_allocate(p_least, i_need, start, outer, middle), _allocate(p_want, i_need, start, outer, middle)]:
		var have := 0.0
		var short_total := 0.0
		for i in areas.size():
			have += float(shares[i])
			short_total += maxf(float(next[i]) - float(shares[i]), 0.0)
		if have >= length or short_total <= 0.0:
			break
		var spare := minf(length - have, short_total)
		for i in areas.size():
			shares[i] = float(shares[i]) + spare * maxf(float(next[i]) - float(shares[i]), 0.0) / short_total
	var total := 0.0
	for s in shares:
		total += s
	var f := start
	for i in areas.size():
		var share: float = shares[i] / total
		var span := _span(middle, outer.angle(f), outer.angle(f + share)) * middle.length()
		var side := absf(sin(outer.angle(f + share / 2.0))) > 0.8 or groups.is_empty()
		areas[i]["rows"] = 2 if float(i_least[i]) > span and side else 1
		f += share
	return shares


static func _path_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i].distance_to(points[i - 1])
	return total


## How far round a ring the polar angles from rom to 	o (clockwise) reach, as a fraction.
func _span(ring: Ring, from: float, to: float) -> float:
	var s := fposmod(ring.fraction(to) - ring.fraction(from), 1.0)
	return s if s > 1e-6 else 1.0  # the whole way round


func keys_of_unordered(kind: String) -> Array:
	return nodes.keys().filter(func(k): return nodes[k]["kind"] == kind)


## Stage S50: the size of the discs and where the two rows stand, for a rim of `total` (in the
## same terms as `shares`) on `outer`: each policy has a step along the rim; a disc is as large as
## the step allows (never over `full`, nor under DISC_LEAST), and the rows stand far enough apart
## that two neighbours, one in each row, keep clear of each other's gauges. The outer row's discs
## reach no further out than the largest disc of one row did, so the rim's names keep their room.
var _two_r := 0.0


func _rows(outer: Ring, shares: Array, total: float, full: float, gauge: float) -> void:
	var step := INF  # the least step between two policies along the rim, in px
	for i in areas.size():
		var count := (areas[i]["policies"] as Array).size()
		if count > 0:
			var room: float = shares[i] / total * outer.length() - _area_gap
			step = minf(step, room / count)
	if step == INF:
		step = full * 2.0
	_two_r = clampf(minf(step - gauge - 2.0, step - 4.0), DISC_LEAST, full)
	# The arc between two neighbours is a little longer than the straight line, and the inner row's
	# a little shorter than the ring's: a tenth is allowed for both.
	_row_along = step * 0.9
	# The two rows take no more depth than one row of the largest discs did (and the 4 px the outer
	# row stands in from its reach beyond 2), so the statistics inside keep their room.
	var outer_reach := RADIUS[3] * _unit * clampf(0.75 + 0.2 * _unit, 0.9, 1.0) + gauge
	while _two_r > DISC_LEAST and 2.0 * (_two_r + gauge) + _rows_apart(_two_r + gauge) > 2.0 * outer_reach - 2.0 * _unit:
		_two_r = maxf(_two_r - 0.5, DISC_LEAST)
	# A rim where every area has room for its policies in one row at a larger size draws them so.
	var one_r := full
	for i in areas.size():
		var count := (areas[i]["policies"] as Array).size()
		if count > 0:
			one_r = minf(one_r, ((shares[i] / total * outer.length() - _area_gap) / count - 8.0) / 2.0 - gauge - 0.5)
	if one_r > _two_r:
		_two_r = one_r
	_set_rows(_two_r)
	_node_scale = clampf(_two_r / full, 0.66, 1.0)


var _row_along := 0.0


## Stage S50: how far apart the two rows stand for discs of `reach` (the disc and its gauge): far
## enough that two neighbours, a step apart along the rim and one in each row, keep 4 px between
## them, and never so near that the rows read as one.
func _rows_apart(reach: float) -> float:
	return maxf(sqrt(maxf(pow(2.0 * reach + 4.0, 2.0) - _row_along * _row_along, 0.0)), reach * 1.25)


func _set_rows(r: float) -> void:
	_two_r = r
	var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit
	var outer_reach := RADIUS[3] * _unit * clampf(0.75 + 0.2 * _unit, 0.9, 1.0) + gauge
	# The outer row stands 6 px inside the largest disc's reach, clear of the area names' letters
	# (the rim's ring is nearer the discs at the top and bottom than down the sides).
	_row_out = maxf(outer_reach - (r + gauge) - 6.0 * _unit, 0.0)
	_row_in = _row_out - _rows_apart(r + gauge)


## Stage S50: the two rows set again until no two neighbours on the rim come nearer than their
## gauges and 1 px, or the 4 px round each a click takes: where the rim bends most the inner row
## is shorter than the step allowed for. An area that kept a place free at its end, where two
## discs come too near, first gives it up; then the discs grow smaller, then the rows move apart.
func _settle_rows(ring: Ring) -> void:
	_not_free = {}
	_flipped = {}
	var best := -INF
	var best_state: Array = []
	for attempt in 40:
		_place_all_rows(ring)
		var short := rows_short()
		if short >= 0.0:
			return
		if short > best:
			best = short
			best_state = [_two_r, _row_in, _not_free.duplicate(), _flipped.duplicate()]
		var names: Array = _short_pair.map(func(k): return area_of(k))
		var gave := false
		for name in names:
			if name != "" and not _not_free.has(name):
				_not_free[name] = true
				gave = true
		if gave:
			continue
		var same: bool = _short_pair.size() == 2 and int(nodes[_short_pair[0]].get("rim_row", 0)) == int(nodes[_short_pair[1]].get("rim_row", 0))
		if same and names[0] == names[1] and not _flipped.has(names[0]):
			_flipped[names[0]] = true  # the area begins in its other row: one fewer in the inner
		elif same:
			_row_in += 1.0  # two in one row too near: the inner row, shorter the deeper it is, comes out
		elif _two_r > DISC_LEAST:
			_set_rows(maxf(_two_r - 0.5, DISC_LEAST))
		else:
			_row_in -= 1.0
	# None clear: the nearest to it.
	if not best_state.is_empty():
		_two_r = best_state[0]
		_row_in = best_state[1]
		_not_free = best_state[2]
		_flipped = best_state[3]
		_place_all_rows(ring)


## Stage S50 (second pass): a rim in one row with two discs nearer than their gauges and 1 px,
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
			var least: float = DISC_LEAST / (RADIUS[int(nodes[key]["tier"])] * _unit * _node_scale * clampf(0.75 + 0.2 * _unit, 0.9, 1.0))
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


var _area_rows := {}  # stage S50: the areas of a rim in one row that take two rows of their own


## Stage S50: an area's policies in two rows of their own on a rim in one row, by turns a little
## outside and a little inside the ring, each disc as large as the step along the rim allows.
func _place_zigzag(keys: Array, ring: Ring, f0: float, f1: float) -> void:
	var n := keys.size()
	if n == 0:
		return
	var k := clampf(0.75 + 0.2 * _unit, 0.9, 1.0)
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


var _area_scale := {}  # stage S50: area name -> how much smaller its policies are drawn (_settle_row)


func _place_all_rows(ring: Ring) -> void:
	_next_row = 0
	for a in areas:
		if a.has("pf0"):
			_place_rows(a["policies"], ring, a["pf0"], a["pf1"], not _not_free.has(a["name"]), _flipped.has(a["name"]))


var _flipped := {}  # stage S50: the areas that begin in the other row (_settle_rows)


## Stage S50: the least room to spare between two policies near each other on the rim, in px
## (under nought: too near).
var _short_pair: Array = []  # the two policies nearest each other when rows_short last looked


func rows_short() -> float:
	var keys: Array = keys_of_unordered("policy")
	keys.sort_custom(func(x, y): return fposmod(float(nodes[x].get("ring_f", 0.0)) - _ring_start, 1.0) < fposmod(float(nodes[y].get("ring_f", 0.0)) - _ring_start, 1.0))
	var least := INF
	for i in keys.size():
		for k in [1, 2, 3]:
			if keys.size() <= k:
				continue
			var a: Dictionary = nodes[keys[i]]
			var b: Dictionary = nodes[keys[(i + k) % keys.size()]]
			var d := (a["pos"] as Vector2).distance_to(b["pos"])
			var sh := minf(d - node_reach(a) - node_reach(b) - 1.5, d - float(a["r"]) - float(b["r"]) - 8.5)
			if sh < least:
				_short_pair = [keys[i], keys[(i + k) % keys.size()]]
			least = minf(least, sh)
	return least


## Stage S50.1: the areas with two policies' discs nearer than rows_short allows.
func _short_areas() -> Array:
	var keys: Array = keys_of_unordered("policy")
	keys.sort_custom(func(x, y): return fposmod(float(nodes[x].get("ring_f", 0.0)) - _ring_start, 1.0) < fposmod(float(nodes[y].get("ring_f", 0.0)) - _ring_start, 1.0))
	var out: Array = []
	for i in keys.size():
		for k in [1, 2, 3]:
			if keys.size() <= k:
				continue
			var a: Dictionary = nodes[keys[i]]
			var b: Dictionary = nodes[keys[(i + k) % keys.size()]]
			var d := (a["pos"] as Vector2).distance_to(b["pos"])
			if d - node_reach(a) - node_reach(b) - 1.5 < 0.0 or d - float(a["r"]) - float(b["r"]) - 8.5 < 0.0:
				for key in [keys[i], keys[(i + k) % keys.size()]]:
					if not out.has(area_of(key)):
						out.append(area_of(key))
	return out


## Stage S50: an area's policies in two rows along the rim, by turns in the outer and the inner
## row, each a step on from the last, so that the two rows sit between each other. An area starts
## in the row the area before it did not end in (_next_row), so that two areas' neighbours across
## the gap between them are never both in the inner row, where the rim is shortest.
var _next_row := 0
var _names_dropped := false  # stage S50: policies' names left out for the statistics' (_place_labels)
var _not_free := {}  # the areas that keep no place free at their ends (_settle_rows)


func _place_rows(keys: Array, ring: Ring, f0: float, f1: float, free := false, flip := false) -> void:
	var n := keys.size()
	# An area with room for its policies in one row has them in one, the outer.
	var one := (f1 - f0) * ring.length() / maxf(n, 1) >= 2.0 * (_two_r + (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit) + 8.0
	# Where the area has room for one more at no less than the rim's least step, a place is kept
	# free at its end (stage S50.1: a policy brought in has a slot of its own, see layout).
	var slots := n
	var reach := _two_r + (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit
	var pitch := (f1 - f0) * ring.length() / (n + 1)
	var across := sqrt(pow(0.85 * pitch, 2.0) + pow(_row_out - _row_in, 2.0))
	if free and not one and n > 0 and across >= 2.0 * reach + 1.5 and 1.7 * pitch >= maxf(2.0 * reach + 1.5, 2.0 * _two_r + 8.5):
		slots = n + 1
	# Stage S50 (second pass): an area in one row takes the largest discs its room allows (never
	# over a middle-sized policy's), standing as far out as the two rows' outer row reaches.
	var most := _two_r
	if one and n > 0:
		var gauge := (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit
		most = maxf(((f1 - f0) * ring.length() / n - 8.0) / 2.0 - gauge - 0.5, _two_r)
	var first := 1 - _next_row if flip else _next_row
	for k in n:
		var node: Dictionary = nodes[keys[k]]
		node["ring_f"] = f0 + (f1 - f0) * (float(k) + 0.5) / float(slots)
		node["rim_row"] = 0 if one else (k + first) % 2
		_next_row = 1 - int(node["rim_row"])
		# In one row each disc its own size, as on a rim in one row, as far as the room allows.
		var r := clampf(RADIUS[node["tier"]] * _unit * clampf(0.75 + 0.2 * _unit, 0.9, 1.0), _two_r, most) if one else _two_r
		node["pos"] = ring.offset_at(node["ring_f"], _row_out + _two_r - r if node["rim_row"] == 0 else _row_in)
		node["r"] = r


func _place_row(keys: Array, ring: Ring, f0: float, f1: float) -> void:
	var n := keys.size()
	if n > 0 and nodes[keys[0]]["kind"] == "policy" and _area_rows.has(str(nodes[keys[0]].get("area", ""))):
		_place_zigzag(keys, ring, f0, f1)  # stage S50
		return
	for k in n:
		var node: Dictionary = nodes[keys[k]]
		node["ring_f"] = f0 + (f1 - f0) * (float(k) + 0.5) / float(n)
		node["pos"] = ring.at(node["ring_f"])
		node["r"] = RADIUS[node["tier"]] * _unit * _node_scale * clampf(0.75 + 0.2 * _unit, 0.9, 1.0)  # stage S14.1: a little smaller on a small screen
		if node["kind"] == "policy":
			# Stage S50: never under DISC_LEAST; a disc held at it stands that much further in, its
			# outer edge where it was, clear of the areas' names.
			var natural: float = node["r"] * float(_area_scale.get(str(node.get("area", "")), 1.0))
			node["r"] = maxf(natural, DISC_LEAST)
			if natural < DISC_LEAST:
				node["pos"] = ring.offset_at(node["ring_f"], natural - DISC_LEAST)
			node["rim_row"] = 0


## Stage S14.4: the groups as one circle round the centre medallion, as large as the
## indicators allow (never smaller than its arcs need). Each family takes room for its
## number of groups, apart from the next by FAMILY_GAP; inside it each group's arc is its
## share of the family, never shorter than its pictogram needs. The first family is centred
## at the top; the families' names are set once, inside the circle.
func _place_groups(keys: Array) -> void:
	var u := _unit
	var band := RING_BAND * u
	_group_band = band
	var reach := ring_reach()  # from the middle line to the approval arc's outer edge
	var families: Array = []  # [name, [keys]]
	for key in keys:
		var family := str(nodes[key]["family"])
		if families.is_empty() or families[-1][0] != family:
			families.append([family, []])
		families[-1][1].append(key)
	var gaps := families.size() * FAMILY_GAP * u + (keys.size() - families.size()) * SEGMENT_GAP * u
	var free := INF  # the radius the indicators leave, to the ring's outer edge
	for key in keys_of_unordered("indicator"):
		free = minf(free, (nodes[key]["pos"] - _c).length() - nodes[key]["r"] - 8.0 * u)
	free = minf(free, minf(size.x, size.y) * 0.45 + reach)
	# Stage S15.1: more groups than the ring's free holds at full thickness (thirty on a small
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
			n["band_poly"] = _band_polygon(n["f0"], n["f1"], band / 2.0)
			n["track"] = _group_ring.path(n["f0"], n["f1"], band / 2.0 + (ARC_OFFSET + ARC_WIDTH / 2.0) * u, 3.0)
			f = n["f1"] + SEGMENT_GAP * u / length
		f -= SEGMENT_GAP * u / length
		var mid := (start + f) / 2.0
		var text := str(families[i][0]).to_upper()
		names.append([text, text_ring.fraction(_group_ring.angle(mid)), name_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x / text_ring.length()])
		f += FAMILY_GAP * u / length
	# Stage S15.3: every family named once. A name longer than its family's arc takes room from
	# its neighbours' where theirs are shorter: the names are pushed apart round the ring until
	# none overlaps (when they cannot all fit, the last are left out).
	var pad := 14.0 * u / text_ring.length()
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
			_curved_text(n[0], text_ring, n[1], INF, name_px, _families)


## How far the group ring reaches out from its middle line: the band and the approval arc.
func ring_reach() -> float:
	return ring_reach_for(_group_band if _group_band > 0.0 else RING_BAND * _unit)


func ring_reach_for(band: float) -> float:
	return band / 2.0 + (ARC_OFFSET + ARC_WIDTH) * _unit


## Stage S14.1: lengths in proportion to `shares` that add up to `room`, none under `least`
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


## The band of a group's arc, `half` pixels either side of the ring's middle line.
func _band_polygon(f0: float, f1: float, half: float) -> PackedVector2Array:
	var outside := _group_ring.path(f0, f1, half, 4.0)
	var inside := _group_ring.path(f0, f1, -half, 4.0)
	inside.reverse()
	return outside + inside


## Stage S14.1: for the board check: what is wrong with the group ring, as text: a group's arc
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
## Stage S21: always the area's whole name, as Add policy and the popups say it: at the rim's
## size where it fits its arc, else smaller (never under 12 pixels), else on two lines, the
## second set outside the first's (the rim's outer side has the room; inside are the policies).
## Until stage S21 a name too long for its arc lost all after its "and" (LAW for Law and order),
## so the same area had a shorter name in a larger window. An area the board named itself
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
		var split := wrap_label(text, font, size_px, 0.0)
		if smaller >= 12 or split.size() < 2:
			size_px = maxi(12, smaller)
		else:
			lines = split
			var wide := maxf(_text_w(font, split[0], size_px), _text_w(font, split[1], size_px))
			size_px = clampi(int(floorf(size_px * room / wide)), 12, size_px)
		width = 0.0
		for line in lines:
			width = maxf(width, _text_w(font, line, size_px))
	a["rim_lines"] = lines  # for the checks
	var fa := ring.fraction(middle - share * 0.44)
	var fb := ring.fraction(middle + share * 0.44)
	if fb < fa:
		fb += 1.0
	# Stage S13.4: the arc breaks behind the name, so no letter is struck through.
	var fm := f_mid if f_mid >= fa else f_mid + 1.0
	var half := (width / 2.0 + 10.0 * _unit) * per if not lines.is_empty() else 0.0
	for piece in [[fa, fm - half, 0], [fm + half, fb, 1]]:
		if piece[1] - piece[0] <= per:
			continue
		var arc := PackedVector2Array()
		for i in 61:
			arc.append(ring.at(lerpf(piece[0], piece[1], i / 60.0)))
		_arcs.append(arc)
		_arc_ends.append(piece[2])  # which end of the area's arc gets a tick: 0 its start, 1 its end
	# Stage S50: the name is pressed to open the area: its letters (_rim, from rim_from to rim_to)
	# and the band they stand in, which takes the pointer and wears the chosen tint when it is open.
	a["rim_from"] = _rim.size()
	a.erase("band")
	if not lines.is_empty():
		var out_d := (float(size_px) * 1.1 if lines.size() == 2 else 0.0) + size_px * 0.5 + 5.0 * _unit
		var in_d := -(size_px * 0.5 + 5.0 * _unit)
		var f0 := f_mid - (width / 2.0 + 8.0 * _unit) * per
		var f1 := f_mid + (width / 2.0 + 8.0 * _unit) * per
		var outside := ring.path(f0, f1, out_d, 4.0)
		var inside := ring.path(f0, f1, in_d, 4.0)
		inside.reverse()
		a["band"] = outside + inside
		a["name_at"] = ring.offset_at(f_mid, (out_d + in_d) / 2.0)
	if lines.size() == 2:
		# Read top line first: over the top half the line further out is the upper one, along the
		# bottom the one nearer the centre; so the first line is outside there, the second here.
		var step := float(size_px) * 1.1
		var top := cos(ring.angle(f_mid)) > -0.05
		for k in 2:
			var out := step if (k == 0) == top else 0.0
			var line_ring := Ring.new(ring.c, ring.rx + out, ring.ry + out) if out > 0.0 else ring
			_curved_text(lines[k], line_ring, line_ring.fraction(middle), INF, size_px, _rim)
	elif lines.size() == 1:
		_curved_text(lines[0], ring, f_mid, INF, size_px, _rim)
	a["rim_to"] = _rim.size()


## Stage S14.1: letters set along a ring, centred at the fraction `f_mid` of the way round,
## upright everywhere (clockwise over the top half, anticlockwise along the bottom), each
## [glyph, position, angle, width, size] appended to `out`; nothing when wider than `room`
## pixels. Returns the width set.
func _curved_text(text: String, ring: Ring, f_mid: float, room: float, size_px: int, out: Array) -> float:
	var font := Palette.display_turned(600, 2)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	if width > room:
		return 0.0
	var per := 1.0 / ring.length()
	var top := cos(ring.angle(f_mid)) > -0.05
	var x := -width / 2.0
	for ch in text:
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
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
	for kind in ["centre", "group", "indicator", "policy"]:
		for key in nodes:
			if nodes[key]["kind"] == kind:
				order.append(key)
				counts[kind] = int(counts.get(kind, 0)) + 1
	# Stage S24: what the board is, for a screen reader, said again only when its nodes change.
	_summary = "The board: %s, %s, %s" % [_count(counts.get("policy", 0), "policy", "policies"),
		_count(counts.get("indicator", 0), "statistic", "statistics"), _count(counts.get("group", 0), "voter group", "voter groups")]
	if key_lit != "" and not nodes.has(key_lit):
		key_lit = ""
	_speak()


## Stage S50 (second pass): the names placed, area by area as far as crowding forces. In an area
## in one row every policy's name stands at rest; an area where one of its policies' names cannot
## stand clear (`_name_faults`: board_check's rule, a name read as its own node's), or makes a
## statistic's name fail, falls quiet: its policies keep their discs and drop their names (those
## that matter now keep theirs), and the names are placed again. An area in two rows names only
## the policies that matter now.
func _place_labels(keep := false) -> void:
	if not keep:
		_quiet = {}  # stage S50.1: names placed again round those kept keep the quiet areas too
	var work := 0
	for attempt in 8:
		var stood := _named_now().hash()
		_place_labels_once(keep)  # stage S50.1: names kept in every attempt (an area fallen quiet only loses its own)
		work += _label_work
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
		# Stage S50.1: names still at fault once the areas to blame fell quiet: every area falls
		# quiet (a crowded board tried area by area placed every name eight times, seconds).
		if attempt >= 1 or (not keep and _named_now().hash() == stood):
			for a in areas:
				_quiet[str(a["name"])] = true
			if not keep and _named_now().hash() == stood:
				break  # the same names stand: placed again they would find the same places
	_label_work = work
	# Stage S50 (third pass): a statistic's name that still does not read as its own counts as a
	# fault in choosing where round the rim the areas begin (_lay_out), as one with no place does.
	_label_faults += _name_faults().size()


var _quiet := {}  # stage S50: the areas whose policies' names do not stand at rest (_place_labels)


## Stage S50: the names shown at rest that do not read as their own node's, by board_check's rule
## (`label_faults` there: clear of its own node and near it, or on a short leader; every other
## node plainly further; clear of the other names): key -> the policies to blame, each a policy
## whose name is at fault or whose name or disc stands in a statistic's way.
func _name_faults() -> Dictionary:
	var out := {}
	var u := _unit
	var near := maxf(6.0, 8.0 * u)
	var lead := maxf(4.0, 4.0 * u)
	var keys: Array = Array(order).filter(func(k): return nodes[k]["kind"] in ["policy", "indicator"])
	var shown: Array = []
	for key in order:
		var n: Dictionary = nodes[key]
		if n["kind"] != "centre" and n.get("rest", false) and (n["label_rect"] as Rect2).size != Vector2.ZERO:
			shown.append(key)
	var blame := func(key: String, other: String) -> void:
		if not out.has(key):
			out[key] = []
		for k in [key, other]:
			if k != "" and nodes.has(k) and nodes[k]["kind"] == "policy" and not (out[key] as Array).has(k):
				out[key].append(k)
	for key in keys:
		if not shown.has(key):
			continue
		var n: Dictionary = nodes[key]
		var rect: Rect2 = n["label_rect"]
		var own := _gap_to(rect, n["pos"], node_reach(n))
		var own_side := _side_gap_to(rect, n["pos"], node_reach(n))
		var leader: PackedVector2Array = n.get("leader", PackedVector2Array())
		var led := leader.size() == 2
		if own < 1.0 or (led and leader[0].distance_to(leader[1]) > 48.0 * u) or (not led and own > near):
			blame.call(key, "")
		for other in keys:
			if other == key:
				continue
			var m: Dictionary = nodes[other]
			var reach := node_reach(m)
			var g := _gap_to(rect, m["pos"], reach)
			if g < 3.0 or (led and (g < near or _side_gap_to(rect, m["pos"], reach) < near + lead)) \
					or (not led and g < own + lead) or (not led and _side_gap_to(rect, m["pos"], reach) < own_side + 2.0 * lead) \
					or (led and Geometry2D.get_closest_point_to_segment(m["pos"], leader[0], leader[1]).distance_to(m["pos"]) < reach + 2.0):
				blame.call(key, other)
		if led:
			for other in shown:
				if other != key and _segment_through(leader[0], leader[1], (nodes[other]["label_rect"] as Rect2).grow(1.0)):
					blame.call(key, other)
	for i in shown.size():
		var a: Rect2 = nodes[shown[i]]["label_rect"]
		var a_px: float = node_label_size(nodes[shown[i]])
		for j in range(i + 1, shown.size()):
			var b: Rect2 = nodes[shown[j]]["label_rect"]
			var px: float = maxf(a_px, node_label_size(nodes[shown[j]]))
			var across := maxf(a.position.x - b.end.x, b.position.x - a.end.x)
			var down := maxf(a.position.y - b.end.y, b.position.y - a.end.y)
			var wrong := (across < 0.0 and down < 0.0) or (down < 0.0 and across < maxf(8.0, px * 2.0 / 3.0)) \
					or (across < 0.0 and (down < 2.0 or (-across > 0.5 * minf(a.size.x, b.size.x) and down < maxf(6.0, px * 0.5)))) \
					or (across >= 0.0 and down >= 0.0 and maxf(across, down) < 2.0)
			if wrong:
				blame.call(shown[i], shown[j])
				blame.call(shown[j], shown[i])
	return out


static func _gap_to(rect: Rect2, c: Vector2, r: float) -> float:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) - r


static func _side_gap_to(rect: Rect2, c: Vector2, r: float) -> float:
	var m := rect.get_center()
	var least := INF
	for at in [Vector2(m.x, rect.position.y), Vector2(m.x, rect.end.y), Vector2(rect.position.x, m.y), Vector2(rect.end.x, m.y)]:
		least = minf(least, (at as Vector2).distance_to(c))
	return least - r


static func _segment_through(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for k in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[k], corners[(k + 1) % 4]) != null:
			return true
	return false


## Stage S19: a name for every policy and statistic, each set where it belongs visibly to its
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
## board is laid out, never by the frame. Stage S14.4: then the groups, each just outside its
## arc: all of them when every one fits, else none (each shows its own when pointed at).
func _place_labels_once(keep := false) -> void:
	var faults_before := _label_faults
	_label_faults = 0
	var hard: Array = []  # stage S50: the statistics whose names found no clear place
	if size.x < 10.0 or size.y < 10.0:
		return
	var font := Palette.display(500)
	# Stage S20: with `keep`, each name that was set stays where it stood if its node has not
	# moved, its box is the same size and the place is still clear; only the others are placed.
	var was := {}
	for key in nodes:
		var n: Dictionary = nodes[key]
		if keep and not _release.has(key) and n.get("rest", false) and n.has("name_place") and n["kind"] in ["policy", "indicator"]:
			was[key] = n
		n["label_rect"] = Rect2()
		n["rest"] = false
		n["leader"] = PackedVector2Array()
	var keys: Array = Array(order).filter(func(k): return nodes[k]["kind"] in ["policy", "indicator"])
	# Stage S50.1: names of one rank in the order of their keys, so that a policy more or less on
	# the board does not change the order the others are placed in.
	var ranks := {}
	for key in keys:
		ranks[key] = _label_rank(key)
	keys.sort_custom(func(a, b): return ranks[a] > ranks[b] or (ranks[a] == ranks[b] and str(a) < str(b)))
	_mark_figured()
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
	for g in _rim:
		names.letters.append(_glyph_box(g).grow(3.0))
	for box in keep_clear:
		names.letters.append(box)  # stage S37
	for key in node_flags:
		if nodes.has(key) and not _plain:
			for i in (node_flags[key] as Array).size():
				names.letters.append(flag_box(nodes[key], i).grow(2.0))
	var texts: Array = []  # for each key, its name's lines on one line and on two
	var named := {} if _names_dropped else _named_now()  # stage S50: the policies whose names stand at rest
	for key in keys:
		var node: Dictionary = nodes[key]
		var size_px := node_label_size(node)
		if (node["kind"] == "policy" and not named.has(key)) or _hidden.has(key):
			# Stage S50: a policy whose name does not stand at rest is only in the way of the others'.
			# Stage S50.1: so is a statistic whose name gave way (_give_way).
			names.add(node["pos"], node_reach(node), 2.0 * _unit, 0, [], size_px)
			texts.append([])
			continue
		var text := str(node["label"])
		var line := float(size_px) + 2.0
		var whole := _text_w(font, text, size_px)
		var split := wrap_label(text, font, size_px, 0.0)
		var forms: Array = []
		var halves: Array = []
		# On one line unless it is very long; on two where that is narrower.
		if split.size() < 2 or whole <= 130.0 * _unit:
			forms.append(PackedStringArray([text]))
			halves.append(Vector2(whole, line) / 2.0)
		if split.size() == 2:
			forms.append(split)
			halves.append(Vector2(maxf(_text_w(font, split[0], size_px), _text_w(font, split[1], size_px)), line * 2.0) / 2.0)
		# Stage S20: a figure under the name takes a row of the box, as wide as the room kept for it.
		if node.get("figured", false):
			var fpx := figure_size(node)
			# Stage S31: the room kept depends only on the figure's shape (see _figure_room).
			node["figure_room"] = _figure_room(node)
			for k in halves.size():
				halves[k] = Vector2(maxf(halves[k].x, float(node["figure_room"]) / 2.0), halves[k].y + (fpx + 2.0) / 2.0)
		texts.append(forms)
		# Where its name is looked for first: a policy's towards the centre, a statistic's away
		# from it; beside the node down the board's sides, over or under it elsewhere.
		var out: Vector2 = node["pos"] - _c
		out = Vector2(out.x / maxf(size.x, 1.0), out.y / maxf(size.y, 1.0)).normalized()
		var way := Vector2(signf(out.x) if out.x != 0.0 else 1.0, 0.0) if absf(out.x) > 0.8 else Vector2(0.0, 1.0 if out.y > 0.0 else -1.0)
		if node["kind"] == "policy":
			way = -way
		var quarter := 0 if way.x > 0.5 else (2 if way.x < -0.5 else (1 if way.y > 0.0 else 3))
		names.add(node["pos"], node_reach(node), (2.0 if node["kind"] == "policy" else 4.0) * _unit, quarter * (Names.TURNS / 4), halves, size_px)
		if was.has(key):
			var p: Array = node["name_place"]
			if (node["name_pos"] as Vector2).is_equal_approx(node["pos"]) and int(p[3]) < halves.size() \
					and (halves[int(p[3])] as Vector2).is_equal_approx(node["name_half"]):
				names.hold(node["name_at"], p)
	names.place()
	var rects: Array = []
	_named = {}
	for i in keys.size():
		var node: Dictionary = nodes[keys[i]]
		# Stage S50: a name with no clear place is not shown at rest (its disc shows it when pointed
		# at); only a statistic's name is always placed.
		if names.silent[i] == 1 or (node["kind"] == "policy" and names.cost[i] >= Names.HARD):
			for field in ["label_rect", "lines", "leader", "name_place", "name_at", "name_pos", "name_half", "align"]:
				node.erase(field)
			node["label_rect"] = Rect2()
			node["leader"] = PackedVector2Array()
			node["rest"] = false
			continue
		if node["kind"] == "policy":
			_named[keys[i]] = true
		var rect := names.rect(i)
		node["label_rect"] = rect
		node["lines"] = texts[i][names.form[i]]
		node["rest"] = true
		node["leader"] = names.leader(i)
		node["name_place"] = [names.prior[i], names.level[i], 0, names.form[i]]
		node["name_at"] = rect.get_center() - (node["pos"] as Vector2)
		node["name_pos"] = node["pos"]
		node["name_half"] = rect.size / 2.0
		# Stage S20: which side of its box the words stand against: the side by its node.
		var c: Vector2 = node["pos"]
		node["align"] = -1 if rect.position.x >= c.x - 1.0 else (1 if rect.end.x <= c.x + 1.0 else 0)
		rects.append(rect)
		if names.cost[i] >= Names.HARD:
			_label_faults += 1
			hard.append(keys[i])
	_label_work = names.tried
	for key in keys:
		if not nodes[key].get("rest", false):
			_hover_name(nodes[key])
	_place_badges()
	# Stage S50: and where any name is left without a clear place (on a full board a name held
	# can keep another from the place it needs).
	_hard = hard
	if _held:
		_place_group_labels(rects, font)  # stage S50.1: a statistic moved, the names round it held (_mend)
		return
	if keep and (_label_faults > faults_before or _label_faults > 0):
		# Stage S50.1: first only the names near those left without a clear place are placed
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
	# Stage S50: a statistic's name must stand; a policy's at rest may give way. Where a statistic
	# is left without a clear place and policies' names stand, all are placed again without them.
	# Stage S50 (second pass): first only the areas of the policies named near it fall quiet.
	if _label_faults > 0 and not _named.is_empty() and not _names_dropped:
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
		return
	_place_group_labels(rects, font)


## Stage S50: whether a policy's name stands at rest. In an area in one row, every policy's,
## where the area has room for them (not `_quiet`); and wherever it matters now (`matters_now`). The
## rest show their names when pointed at, when the keys are on them, and in their area opened.
func named_at_rest(key: String) -> bool:
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty() or n["kind"] != "policy":
		return false
	var area := area_of(key)
	if not _quiet.has(area) and _in_one_row(area):
		return true
	return not _plain and matters_now(key)


## Stage S50: whether an area's policies stand in one row (on a rim in two rows, an area with
## the room keeps one).
func _in_one_row(name: String) -> bool:
	var a := area_named(name)
	if a.is_empty():
		return false
	for key in a["policies"]:
		if nodes.has(key) and int(nodes[key].get("rim_row", 0)) != 0:
			return false
	return true


## Stage S50: whether a policy matters now: a National Taboo's policy, a pledge's, one moved from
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


## Stage S50: the policies to name at rest now (key -> true).
func _named_now() -> Dictionary:
	var out := {}
	for key in nodes:
		if named_at_rest(key):
			out[key] = true
	return out


## Stage S50: the names placed again when the policies to name at rest are no longer those that
## were (a few times a term: a law moved, a bill put, a situation begun).
var _named_for := {}


func _renamed() -> void:
	if nodes.is_empty() or size.x < 10.0 or size.y < 10.0 or demo or _plain_names.is_empty():
		return
	var now := _named_now()
	if now == _named_for:
		return
	_named_for = now
	_relabel()
	queue_layers()


## Stage S50: where a policy's name stands when it is pointed at but has no name at rest: towards
## the middle of the board, against its gauge (its tag then keeps clear of its node: `_tag_clear`).
func _hover_name(n: Dictionary) -> void:
	var font := Palette.display(500)
	var size_px := node_label_size(n)
	var text := str(n["label"])
	var whole := _text_w(font, text, size_px)
	var split := wrap_label(text, font, size_px, 0.0)
	var lines := PackedStringArray([text]) if split.size() < 2 or whole <= 130.0 * _unit else split
	var w := 0.0
	for line in lines:
		w = maxf(w, _text_w(font, line, size_px))
	var half := Vector2(w, lines.size() * (size_px + 2.0)) / 2.0
	var dir := (_c - (n["pos"] as Vector2)).normalized()
	var d := node_reach(n) + 4.0 * _unit + absf(dir.x) * half.x + absf(dir.y) * half.y
	n["hover_rect"] = Rect2((n["pos"] as Vector2) + dir * d - half, half * 2.0)
	n["hover_lines"] = lines


## Stage S50: the box of a node's name as drawn now: its place at rest, else where it stands when
## pointed at; and its lines.
func name_rect(n: Dictionary) -> Rect2:
	var rect: Rect2 = n.get("label_rect", Rect2())
	return rect if rect.size != Vector2.ZERO else n.get("hover_rect", Rect2())


func name_lines(n: Dictionary) -> PackedStringArray:
	if (n.get("label_rect", Rect2()) as Rect2).size == Vector2.ZERO and n.has("hover_lines"):
		return n["hover_lines"]
	return n.get("lines", PackedStringArray([n["label"]]))


## Stage S20: the statistics whose figure stands under their name at rest: those of the largest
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


## Stage S20: the figure printed under a node's name at rest, or "" (for the checks).
func figure_of(key: String) -> String:
	var n: Dictionary = nodes.get(key, {})
	return str(n["value"]) if n.get("figured", false) and n.get("rest", false) else ""


## Stage S20: the size of a statistic's figure under its name.
func figure_size(n: Dictionary) -> int:
	return maxi(12, int(roundf(node_label_size(n) * 0.86)))


## Stage S20: the width kept for a statistic's figure: its own and two figures more, and never
## less than seven figures, so a figure that grows month by month seldom needs the names placed
## again.
## Stage S31: measured with every digit taken as a nought, so the room changes only when the
## figure's shape does. While the layout places the nodes, the room is that of the game's
## first figure, so that where the nodes stand does not depend on the month it was laid out.
func _figure_room(n: Dictionary) -> float:
	var body := Palette.text(500)
	var px := figure_size(n)
	var least := _text_w(body, "0000000", px)
	var shape := _digits.sub(str(n.get("start_figure" if _plain else "value", "")), "0", true)
	return ceilf(maxf(_text_w(body, shape, px) + _text_w(body, "00", px), least))


## Stage S19: the placing of names (see _place_labels). The nodes are held as plain arrays of
## numbers, and each node's neighbours nearest first, so that trying some thousands of places
## costs a few tens of milliseconds.
class Names:
	## What a place that is ruled out costs: the least bad is still found, and counted.
	const HARD := 1000.0
	## The ways round a node a name is tried.
	const TURNS := 16
	## How far off its node a name is tried, in pixels at a unit scale of 1 (the first is the
	## node's own: against it); from the third on it is joined to its node by a leader.
	const OFF := [0.0, 7.0, 13.0, 20.0, 28.0, 36.0, 44.0]
	const LED_FROM := 2
	## What a place costs before anything is near it: by how far off its node it is ...
	const OFF_COST := [0.0, 0.6, 8.0, 8.6, 9.4, 10.4, 11.6]
	## ... a quarter turn from where the name is looked for, and standing on two lines.
	const TURN_COST := 1.0
	const TWO_LINE_COST := 0.3
	## What stands near a place adds to its cost, though it does not rule it out: the name askew
	## of its node (neither over, under nor squarely beside it), another node close by, and
	## another node nearer the name's middle than its own; never more, together, than SOFT_MOST,
	## so that a clear place beside a node is always taken before one on a leader.
	const SKEW_COST := 0.6
	const CROWD_COST := 1.5
	const MIDDLE_COST := 2.0
	const SOFT_MOST := 5.0
	## While a neighbour's name is not yet set, the place it would take first (against its node,
	## where it is looked for, at its narrowest) is kept for it at this cost, so that the first
	## names set do not take the only room the next ones have.
	const KEPT_COST := 2.5
	## A name on a leader costs this much more outside the rim: its leader would cross the
	## area's arc.
	const OUTSIDE_COST := 3.0
	## The places tried, after which names without a clear place are left as they are (a board
	## with room for every name takes a third as many at 1366x768, and fewer on a larger screen).
	const WORK_MOST := 36000

	var unit := 1.0
	var board := Vector2.ZERO
	var keep := Vector2.ZERO  # the middle of the group ring (or the centre), and how far from it names keep
	var keep_r := 0.0
	var rim := Vector2.ZERO  # half the width and the height of the rim's ring, about the same middle
	var letters: Array = []  # the boxes of the rim's letters
	var count := 0
	var x := PackedFloat64Array()
	var y := PackedFloat64Array()
	var reach := PackedFloat64Array()
	var touch := PackedFloat64Array()  # the gap between a node and a name against it
	var prefer := PackedInt32Array()  # the turn a name is looked for first
	var halves: Array = []  # for each node, half the width and height of its name on one line, and on two
	var text_px := 12.0  # the largest text among the names
	# Where each name is now: its middle, half its width and height, which form, how far off.
	var placed := PackedByteArray()
	var cx := PackedFloat64Array()
	var cy := PackedFloat64Array()
	var ha := PackedFloat64Array()
	var hb := PackedFloat64Array()
	var form := PackedInt32Array()
	var level := PackedInt32Array()
	var cost := PackedFloat64Array()
	var far := PackedFloat64Array()  # how far from its node a name reaches
	var far_most := PackedFloat64Array()  # the furthest it has reached, in any place it has had
	var span_near := PackedFloat64Array()  # how far from its node a name beside it could reach
	var led := PackedByteArray()
	var home_x := PackedFloat64Array()  # the place kept for a name not yet set: its middle and its halves
	var home_y := PackedFloat64Array()
	var home_a := PackedFloat64Array()
	var home_b := PackedFloat64Array()
	var lx0 := PackedFloat64Array()  # a leader, from the node's edge to the name
	var ly0 := PackedFloat64Array()
	var lx1 := PackedFloat64Array()
	var ly1 := PackedFloat64Array()
	var _near: Array = []  # for each node, the others near enough to matter, nearest first
	var _near_d: Array = []  # and how far off each is
	var _letters: Array = []  # for each node, the rim's letters its name could reach
	var _cos := PackedFloat64Array()
	var _sin := PackedFloat64Array()
	var _places: Array = []  # every place tried, cheapest first: [cost, level, turns from the preferred, form]
	static var _all_places: Array = []
	var _far_most := 0.0
	var _reach_most := 0.0
	var _turn_order := PackedInt32Array()  # the nodes, the most hemmed in first
	# While `_gather` is set, _cost notes what rules a place out: the names in its way (which
	# might move), or something that cannot move (`_blocked`).
	var _gather := false
	var _blocked := false
	var _hit := PackedInt32Array()
	var tried := 0  # how many places have been costed
	# Stage S20: names kept where they stood when the board changed (a policy came or went, a
	# figure outgrew its room): each held name's place, as `held_at` (its middle from its node's),
	# the form and level it had and what that place cost before anything near it; a held name
	# still clear there is `frozen` and stays; the rest are placed round it.
	var held := PackedByteArray()
	var silent := PackedByteArray()  # stage S50: a node with no name to place (`add` with no forms): only in the way
	var held_at: Array = []
	var held_place: Array = []
	var frozen := PackedByteArray()
	var prior := PackedFloat64Array()  # what each name's place costs before anything near it
	# The distances the rule holds names to, in pixels (each a little more than the check asks).
	var _near_px := 0.0  # the furthest off its node a name stands without a leader
	var _lead := 0.0  # how much further from a name every other node's edge is than its own
	var _lead_mid := 0.0  # the same, measured to the middles of the name's sides
	var _clear := 0.0  # the least between a name and another node
	var _side := 0.0  # between two names on the same rows
	var _row := 0.0  # between two names one over the other
	var _stack := 0.0  # the same, where one covers most of the other's width
	var _soft := 0.0  # within this of too close, another node still crowds a name


	func add(pos: Vector2, node_reach: float, node_touch: float, turn: int, forms: Array, size_px: int) -> void:
		x.append(pos.x)
		y.append(pos.y)
		reach.append(node_reach)
		touch.append(node_touch)
		prefer.append(turn)
		halves.append(forms)
		text_px = maxf(text_px, float(size_px))
		silent.append(1 if forms.is_empty() else 0)
		held.append(0)
		held_at.append(Vector2.ZERO)
		held_place.append([])
		count += 1


	## Stage S20: keeps the last name added where it stood: its middle `at` from its node's, in
	## the place `p` of _places it had ([cost before anything near, level, turn, form]).
	func hold(at: Vector2, p: Array) -> void:
		held[count - 1] = 1
		held_at[count - 1] = at
		held_place[count - 1] = p


	func rect(i: int) -> Rect2:
		return Rect2(cx[i] - ha[i], cy[i] - hb[i], ha[i] * 2.0, hb[i] * 2.0)


	## A name's leader, from its node's edge to the name, or nothing.
	func leader(i: int) -> PackedVector2Array:
		return PackedVector2Array([Vector2(lx0[i], ly0[i]), Vector2(lx1[i], ly1[i])]) if led[i] == 1 else PackedVector2Array()


	func place() -> void:
		_near_px = maxf(6.0, 8.0 * unit)
		_lead = maxf(4.0, 4.0 * unit) + 0.5
		_lead_mid = maxf(8.0, 8.0 * unit) + 0.5
		_clear = 3.5
		_side = maxf(8.0, text_px * 2.0 / 3.0) + 0.5
		_row = 2.5
		_stack = maxf(6.0, text_px * 0.5) + 0.5
		_soft = 16.0 * unit
		for k in TURNS:
			_cos.append(cos(TAU * k / TURNS))
			_sin.append(sin(TAU * k / TURNS))
		if _all_places.is_empty():  # the same for every board: worked out once
			for l in OFF.size():
				for k in range(-TURNS / 2 + 1, TURNS / 2 + 1):
					for f in 2:
						_all_places.append([OFF_COST[l] + TURN_COST * absf(k) / (TURNS / 4.0) + TWO_LINE_COST * f, l, k, f])
			_all_places.sort_custom(func(p, q): return p[0] < q[0])
		_places = _all_places
		for list in [placed, form, level, led, cx, cy, ha, hb, cost, far, far_most, span_near, lx0, ly0, lx1, ly1, home_x, home_y, home_a, home_b, frozen, prior]:
			list.resize(count)
			list.fill(0)
		for i in count:
			if silent[i] == 1:
				continue
			var narrow: Vector2 = halves[i][-1]
			var at := _beside(prefer[i], narrow.x, narrow.y, reach[i] + touch[i])
			home_x[i] = x[i] + at.x
			home_y[i] = y[i] + at.y
			home_a[i] = narrow.x
			home_b[i] = narrow.y
			_far_most = maxf(_far_most, at.length() + narrow.length())
		# Each node's neighbours: those whose own names, or whose discs, a name of this node's
		# could come near.
		var span := PackedFloat64Array()
		for i in count:
			var most := 0.0
			for h in halves[i]:
				most = maxf(most, (h as Vector2).x + (h as Vector2).y)
			span.append(reach[i] + OFF[-1] * unit + 2.0 * most)
			span_near[i] = reach[i] + OFF[LED_FROM - 1] * unit + 2.0 * most
			_reach_most = maxf(_reach_most, reach[i])
		for i in count:
			var found: Array = []  # (how far, which), so that sorting them puts the nearest first
			for j in count:
				if j != i:
					var d := sqrt((x[i] - x[j]) * (x[i] - x[j]) + (y[i] - y[j]) * (y[i] - y[j]))
					if d < span[i] + span[j] + _side:
						found.append(Vector2(d, j))
			found.sort()
			var list := PackedInt32Array()
			var dist := PackedFloat64Array()
			for item in found:
				list.append(int((item as Vector2).y))
				dist.append((item as Vector2).x)
			_near.append(list)
			_near_d.append(dist)
			var mine: Array = []
			var here := Rect2(x[i], y[i], 0.0, 0.0).grow(span[i])
			for box in letters:
				if here.intersects(box):
					mine.append(box)
			_letters.append(mine)
		# Every name in turn, the most hemmed in first (those with room adapt to them), then
		# again while its neighbours' move.
		var room: Array = []
		for i in count:
			var free := 1e9
			if not _near[i].is_empty():
				free = _near_d[i][0] - reach[i] - reach[_near[i][0]]
			room.append(Vector2(free, i))
		room.sort()
		for item in room:
			if silent[int((item as Vector2).y)] == 0:
				_turn_order.append(int((item as Vector2).y))
		var moved := PackedByteArray()
		moved.resize(count)
		moved.fill(1)
		# Stage S20: the names held where they stood: each stays (frozen) where it is still clear
		# of everything round it, the new names and those that must move being placed round them.
		if held.has(1):
			for i in count:
				if held[i] == 1 and int(held_place[i][3]) < (halves[i] as Array).size():
					_put(i, held_place[i], held_at[i], float(held_place[i][0]))
			for i in count:
				if placed[i] == 0:
					continue
				var p: Array = held_place[i]
				var off: float = touch[i] if p[1] == 0 else OFF[p[1]] * unit
				placed[i] = 0
				var c := _cost(i, cx[i], cy[i], ha[i], hb[i], off, held_at[i], p[1] >= LED_FROM, float(p[0]), INF)
				if c < HARD:
					placed[i] = 1
					cost[i] = c
					frozen[i] = 1
					moved[i] = 0
		_settle(moved, 6)
		# A name still without a clear place takes one from the names in its way, where they
		# can find another; then a name on a leader takes a place beside its node the same way,
		# where those in its way find places beside theirs. What moved lets its neighbours
		# settle once more.
		moved.fill(0)
		var any := false
		for ceiling in [HARD, OFF_COST[LED_FROM]]:
			for i in _turn_order:
				if cost[i] >= ceiling and tried < WORK_MOST and frozen[i] == 0:
					var before := [cx.duplicate(), cy.duplicate()]
					if _make_room(i, ceiling):
						any = true
						for j in count:
							if cx[j] != before[0][j] or cy[j] != before[1][j]:
								moved[j] = 1
		if any:
			_settle(moved, 3)


	## Every name not yet set, or whose neighbours moved, is placed (again), the most hemmed in
	## first, until none moves or `sweeps` are done.
	func _settle(moved: PackedByteArray, sweeps: int) -> void:
		for sweep in sweeps:
			var now := PackedByteArray()
			now.resize(count)
			now.fill(0)
			var any := false
			for i in _turn_order:
				if frozen[i] == 1:
					continue  # stage S20: held where it stood
				# Again only where a name that moved could have stood, or stands, in its way.
				var again := placed[i] == 0
				if not again:
					var list: PackedInt32Array = _near[i]
					var dist: PackedFloat64Array = _near_d[i]
					var mine := maxf(span_near[i], far[i]) + _side
					for n in list.size():
						if dist[n] > mine + _far_most:
							break
						var j := list[n]
						if (moved[j] == 1 or now[j] == 1) and dist[n] <= mine + far_most[j]:
							again = true
							break
				if again and (placed[i] == 0 or tried < WORK_MOST) and _place(i) == 1:
					now[i] = 1
					any = true
			moved = now
			if not any:
				break


	## For a name whose place costs `ceiling` or more (it has no clear place; or, it is on a
	## leader): the cheapest place under that which only other names rule out, kept if each of
	## those (three at most) then finds a place under `ceiling` of its own, and the names
	## together are the better for it. True when it did.
	func _make_room(i: int, ceiling: float) -> bool:
		var forms: Array = halves[i]
		var tries := 0
		for p in _places:
			if p[0] >= ceiling:
				break
			if p[3] >= forms.size():
				continue
			var half: Vector2 = forms[p[3]]
			var off: float = touch[i] if p[1] == 0 else OFF[p[1]] * unit
			var at := _beside(posmod(prefer[i] + p[2], TURNS), half.x, half.y, reach[i] + off)
			placed[i] = 0
			_gather = true
			_blocked = false
			_hit = PackedInt32Array()
			_cost(i, x[i] + at.x, y[i] + at.y, half.x, half.y, off, at, p[1] >= LED_FROM, p[0], INF)
			_gather = false
			placed[i] = 1
			if _blocked or _hit.is_empty() or _hit.size() > 3:
				continue
			# Stage S20: a name held where it stood moves only to give another a clear place.
			if ceiling < HARD and Array(_hit).any(func(j): return frozen[j] == 1):
				continue
			if tried >= WORK_MOST:
				break
			tries += 1
			var kept := [placed.duplicate(), cx.duplicate(), cy.duplicate(), ha.duplicate(), hb.duplicate(), form.duplicate(), level.duplicate(),
				cost.duplicate(), far.duplicate(), led.duplicate(), lx0.duplicate(), ly0.duplicate(), lx1.duplicate(), ly1.duplicate(), prior.duplicate()]
			var in_way := _hit.duplicate()
			var was := cost[i]
			for j in in_way:
				was += cost[j]
			_put(i, p, at, p[0])
			var fits := true
			for j in in_way:
				if _place(j, ceiling) < 0:
					fits = false
					break
			if fits:
				placed[i] = 0
				cost[i] = _cost(i, cx[i], cy[i], ha[i], hb[i], off, at, led[i] == 1, p[0], INF)
				placed[i] = 1
				var now := cost[i]
				for j in in_way:
					now += cost[j]
				if cost[i] < ceiling and now < was:
					for j in in_way:
						frozen[j] = 0
					return true
			placed = kept[0]
			cx = kept[1]
			cy = kept[2]
			ha = kept[3]
			hb = kept[4]
			form = kept[5]
			level = kept[6]
			cost = kept[7]
			far = kept[8]
			led = kept[9]
			lx0 = kept[10]
			ly0 = kept[11]
			lx1 = kept[12]
			ly1 = kept[13]
			prior = kept[14]
			if tries >= 8:
				break
		return false


	## Sets a name at a place: `p` of _places, its middle `at` from its node's.
	func _put(i: int, p: Array, at: Vector2, what_it_costs: float) -> void:
		var half: Vector2 = halves[i][p[3]]
		cx[i] = x[i] + at.x
		cy[i] = y[i] + at.y
		ha[i] = half.x
		hb[i] = half.y
		form[i] = p[3]
		level[i] = p[1]
		cost[i] = what_it_costs
		prior[i] = p[0]
		far[i] = at.length() + half.length()
		far_most[i] = maxf(far_most[i], far[i])
		_far_most = maxf(_far_most, far[i])
		led[i] = 1 if p[1] >= LED_FROM else 0
		if led[i] == 1:
			var ends := _leader(i, cx[i], cy[i], half.x, half.y)
			lx0[i] = ends[0]
			ly0[i] = ends[1]
			lx1[i] = ends[2]
			ly1[i] = ends[3]
		placed[i] = 1


	## Finds the best place for a name among those of its neighbours that are set, costing
	## less than `limit`: 1 when it moved, 0 when it stays, -1 when there is no such place (it
	## is left as it was).
	func _place(i: int, limit := INF) -> int:
		var was := placed[i]
		var before := Vector3(cx[i], cy[i], ha[i])
		placed[i] = 0
		var best := limit
		var best_at := Vector2.ZERO
		var best_place: Array = []
		var forms: Array = halves[i]
		for p in _places:
			if p[0] >= best:
				break
			if p[3] >= forms.size():
				continue
			var half: Vector2 = forms[p[3]]
			var off: float = touch[i] if p[1] == 0 else OFF[p[1]] * unit
			var turn: int = posmod(prefer[i] + p[2], TURNS)
			var at := _beside(turn, half.x, half.y, reach[i] + off)
			var c := _cost(i, x[i] + at.x, y[i] + at.y, half.x, half.y, off, at, p[1] >= LED_FROM, p[0], best)
			if c < best:
				best = c
				best_at = at
				best_place = p
		if best_place.is_empty():
			placed[i] = was
			return -1
		_put(i, best_place, best_at, best)
		return 1 if was == 0 or not before.is_equal_approx(Vector3(cx[i], cy[i], ha[i])) else 0


	## Where the middle of a box of half-width `a` and half-height `b` stands, from a node's
	## middle, when it lies `turn` round the node with its nearest point `d` from that middle:
	## squarely over, under or beside the node where the turn allows, else corner to it.
	func _beside(turn: int, a: float, b: float, d: float) -> Vector2:
		var ct := absf(_cos[turn])
		var st := absf(_sin[turn])
		var far_off: float
		if st > 1e-6 and (d + b) / st * ct <= a:
			far_off = (d + b) / st
		elif ct > 1e-6 and (d + a) / ct * st <= b:
			far_off = (d + a) / ct
		else:
			var m := a * ct + b * st
			far_off = m + sqrt(maxf(m * m - (a * a + b * b - d * d), 0.0))
		return Vector2(_cos[turn], _sin[turn]) * far_off


	## A leader's ends for a name of node `i` at (px, py): from the node's edge to the nearest
	## point of the name's box.
	func _leader(i: int, px: float, py: float, a: float, b: float) -> PackedFloat64Array:
		var qx := clampf(x[i], px - a, px + a)
		var qy := clampf(y[i], py - b, py + b)
		var d := maxf(sqrt((qx - x[i]) * (qx - x[i]) + (qy - y[i]) * (qy - y[i])), 1e-6)
		return PackedFloat64Array([x[i] + (qx - x[i]) / d * reach[i], y[i] + (qy - y[i]) / d * reach[i], qx, qy])


	## What a place costs: `prior` and what stands near it. A place ruled out costs HARD or
	## more. Gives up once over `limit` (a better place is known).
	func _cost(i: int, px: float, py: float, a: float, b: float, off: float, at: Vector2, is_led: bool, prior: float, limit: float) -> float:
		tried += 1
		var c := prior
		# The board's edge, the group ring and the rim's letters.
		if px - a < 4.0 or py - b < 4.0 or px + a > board.x - 4.0 or py + b > board.y - 4.0:
			c += 5.0 * HARD
		if keep_r > 0.0:
			var kx := maxf(absf(keep.x - px) - a, 0.0)
			var ky := maxf(absf(keep.y - py) - b, 0.0)
			if kx * kx + ky * ky < keep_r * keep_r:
				c += 5.0 * HARD
		var lead_x0 := 0.0
		var lead_y0 := 0.0
		var lead_x1 := 0.0
		var lead_y1 := 0.0
		if is_led:
			var ends := _leader(i, px, py, a, b)
			lead_x0 = ends[0]
			lead_y0 = ends[1]
			lead_x1 = ends[2]
			lead_y1 = ends[3]
			if rim.x > 0.0 and pow((px - keep.x) / rim.x, 2.0) + pow((py - keep.y) / rim.y, 2.0) > 1.0:
				c += OUTSIDE_COST
		for box in _letters[i]:
			var r: Rect2 = box
			if (px + a > r.position.x and px - a < r.end.x and py + b > r.position.y and py - b < r.end.y) \
					or (is_led and _segment_meets(lead_x0, lead_y0, lead_x1, lead_y1, r.position.x + r.size.x / 2.0, r.position.y + r.size.y / 2.0, r.size.x / 2.0, r.size.y / 2.0)):
				c += 5.0 * HARD
				break
		if c >= limit:
			return c
		if c >= HARD:
			_blocked = true
		# How near its own node it reads: to the middles of its sides.
		var own_mid := minf(sqrt(at.x * at.x + (absf(at.y) - b) * (absf(at.y) - b)), sqrt((absf(at.x) - a) * (absf(at.x) - a) + at.y * at.y)) - reach[i]
		var list: PackedInt32Array = _near[i]
		var dist: PackedFloat64Array = _near_d[i]
		var out := at.length() + sqrt(a * a + b * b)  # how far from its node the name reaches
		var node_cut := out + _reach_most + _soft + _lead_mid + maxf(off + maxf(a, b), at.length())
		var name_cut := out + _far_most + _side
		var own_middle := at.length() - reach[i]  # from its own node's edge to the name's middle
		var crowd := 0.0 if is_led else SKEW_COST * minf(absf(at.x), absf(at.y)) / _soft
		for n in list.size():
			var d := dist[n]
			if d > node_cut and d > name_cut:
				break
			var j := list[n]
			var before := c
			if d <= node_cut:
				# The other node: not touched, and not as near the name as its own.
				var dx := absf(x[j] - px)
				var dy := absf(y[j] - py)
				var ex := dx - a
				var ey := dy - b
				var gx := maxf(ex, 0.0)
				var gy := maxf(ey, 0.0)
				var g := sqrt(gx * gx + gy * gy) - reach[j]
				if g < _clear:
					c += 3.0 * HARD + (_clear - g) * 40.0
				elif is_led:
					if g < _near_px + 1.0:
						c += HARD + (_near_px + 1.0 - g) * 40.0
					else:
						var mid := minf(sqrt(dx * dx + ey * ey), sqrt(ex * ex + dy * dy)) - reach[j]
						if mid < _near_px + _lead:
							c += HARD + (_near_px + _lead - mid) * 40.0
				elif g < off + _lead:
					c += HARD + (off + _lead - g) * 40.0
				else:
					var mid := minf(sqrt(dx * dx + ey * ey), sqrt(ex * ex + dy * dy)) - reach[j]
					var over := mid - own_mid - _lead_mid
					if over < 0.0:
						c += HARD - over * 40.0
					else:
						if over < _soft:
							crowd += CROWD_COST * (1.0 - over / _soft)
						var nearer := own_middle + _lead_mid - (sqrt(dx * dx + dy * dy) - reach[j])
						if nearer > 0.0:
							crowd += MIDDLE_COST * minf(nearer / _soft, 1.0)
				if is_led and _point_to_segment(x[j], y[j], lead_x0, lead_y0, lead_x1, lead_y1) < reach[j] + 3.0:
					c += HARD
				if _gather and c >= before + HARD:
					_blocked = true
					before = c
			if placed[j] == 1 and d <= out + far[j] + _side:
				# The other name: clear of it, and not stacked with it.
				var across := absf(cx[j] - px) - (ha[j] + a)
				var down := absf(cy[j] - py) - (hb[j] + b)
				if across < _side and down < _stack:
					if across < 0.0 and down < 0.0:
						c += 3.0 * HARD + minf(-across, -down) * 40.0
					elif down < 0.0:
						c += HARD + (_side - across) * 40.0
					elif across < 0.0:
						var need := _stack if -across > minf(ha[j], a) else _row
						if down < need:
							c += HARD + (need - down) * 40.0
					elif maxf(across, down) < 3.0:
						c += HARD
				if is_led and _segment_meets(lead_x0, lead_y0, lead_x1, lead_y1, cx[j], cy[j], ha[j] + 2.0, hb[j] + 2.0):
					c += HARD
				if led[j] == 1:
					if _segment_meets(lx0[j], ly0[j], lx1[j], ly1[j], px, py, a + 2.0, b + 2.0):
						c += HARD
					if is_led and Geometry2D.segment_intersects_segment(Vector2(lead_x0, lead_y0), Vector2(lead_x1, lead_y1), Vector2(lx0[j], ly0[j]), Vector2(lx1[j], ly1[j])) != null:
						c += HARD
				if _gather and c >= before + HARD:
					_hit.append(j)
			elif placed[j] == 0 and not is_led and silent[j] == 0:
				# A name not yet set: the place kept for it.
				var across := absf(home_x[j] - px) - (home_a[j] + a)
				var down := absf(home_y[j] - py) - (home_b[j] + b)
				if across < _side and down < _stack and (across < 0.0 or down < 0.0):
					crowd += KEPT_COST
			if c >= limit:
				return c
		return c + minf(crowd, SOFT_MOST)


	static func _point_to_segment(px: float, py: float, x0: float, y0: float, x1: float, y1: float) -> float:
		var dx := x1 - x0
		var dy := y1 - y0
		var t := clampf(((px - x0) * dx + (py - y0) * dy) / maxf(dx * dx + dy * dy, 1e-9), 0.0, 1.0)
		var qx := x0 + dx * t - px
		var qy := y0 + dy * t - py
		return sqrt(qx * qx + qy * qy)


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


## Stage S14.4: the groups' names, all at rest when every one fits outside its arc, else none.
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


## Stage S14.4: a group's short name on one line just outside its approval arc, along the
## ring's outward normal at the middle of its arc, in the smallest labels' size: [rect if
## clear of everything in `placed`, else empty; the rect itself, for when pointed at].
func _group_label(node: Dictionary, key: String, placed: Array, font: Font) -> Array:
	var size_px := maxi(12, int(roundf(label_size() * 0.86)))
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
## same size; the groups last, the longest arcs first. Stage S19: among the policies and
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
	# Stage S19: nor on the leader of another node's name.
	for key in nodes:
		var leader: PackedVector2Array = nodes[key].get("leader", PackedVector2Array())
		if key != own and leader.size() == 2 and Names._segment_meets(leader[0].x, leader[0].y, leader[1].x, leader[1].y,
				rect.get_center().x, rect.get_center().y, rect.size.x / 2.0 + 2.0, rect.size.y / 2.0 + 2.0):
			return false
	return true


## Stage S14.4: the box a letter of the rim's area names takes (upright, a little generous).
static func _glyph_box(g: Array) -> Rect2:
	var half := Vector2(maxf(float(g[3]), float(g[4]) * 0.6) / 2.0 + 2.0, float(g[4]) / 2.0 + 2.0)
	return Rect2((g[1] as Vector2) - half, half * 2.0)


## Stage S14.1: true when a rectangle reaches into the group ring (its band, its approval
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


static func _rect_circle(rect: Rect2, c: Vector2, r: float) -> bool:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) < r


func label_size() -> int:
	return int(roundf(clampf(14.0 * _unit, 13.0, 22.0)))


## Stage S19: how far from its middle a node is drawn at rest: a policy to the outer edge of
## its gauge, any other node to its own edge. A name is set against this, and measured from it.
func node_reach(n: Dictionary) -> float:
	return float(n["r"]) + ((GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * _unit if n["kind"] == "policy" else 0.0)


## Stage S13.4: two sizes of label, the larger for the largest nodes.
func node_label_size(n: Dictionary) -> int:
	# Stage S13.6: a crowded rim's smaller nodes take smaller labels too (stage S14.1: never
	# under 12 pixels).
	if n["kind"] == "group":
		return maxi(12, int(roundf(label_size() * 0.86)))  # stage S14.4: as the smallest labels
	var crowd := _node_scale if n["kind"] in ["policy", "indicator"] else 1.0
	var full := label_size() if n["tier"] == 3 else maxi(12, int(roundf(label_size() * 0.86)))
	return maxi(12, int(roundf(full * lerpf(1.0, crowd, 0.6))))


## Stage S14.1: a string's width, measured once.
## Stage S31: kept by font and size, then text, so no key is formatted on each call.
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


## Stage S31: a string drawn from its shaped line, kept by font, size and text. The font's own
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


var _shaped := {}  # stage S31: font -> size -> text -> TextLine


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
## stage S14.1: and labels in the group ring, and the ring's own faults.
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
			# Stage S14.4: no label on the rim's area names; the rim's arcs break behind labels.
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
		if not Rect2(Vector2.ZERO, size).grow(-2.0).encloses(Rect2(a["pos"] - Vector2(r, r), Vector2(r, r) * 2.0)):
			out.append("%s off the board" % keys[i])
	return out


# ---------------------------------------------------------------------------- stage S50: areas

## Stage S50: an area opened by its name on the rim. Its policies move to a card at the middle of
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


func open_the_area(name: String) -> void:
	var a := area_named(name)
	if a.is_empty() or (a["policies"] as Array).filter(func(k): return nodes.has(k)).is_empty() or demo:
		return
	if open_area != "":
		_close_now()
	var was := {}
	for key in a["policies"]:
		if nodes.has(key):
			was[key] = nodes[key]["pos"]
	_open_now(name)
	_move_open(was, true)


func close_area() -> void:
	if open_area == "":
		return
	var was := {}
	for key in _open_keys:
		if nodes.has(key):
			was[key] = nodes[key]["pos"]
	_close_now()
	_move_open(was, false)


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
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		for key in was:
			if nodes.has(key):
				nodes[key].erase("from_pos")
	else:
		_open_k = 0.0
		_open_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_open_tween.tween_method(func(k: float) -> void:
			_open_k = k
			_card_alpha = k if opening else 1.0 - k
			_node_layer.queue_redraw()
			_link_layer.queue_redraw(), 0.0, 1.0, OPEN_TIME)
		_open_tween.tween_callback(func() -> void:
			for key in was:
				if nodes.has(key):
					nodes[key].erase("from_pos")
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
		var n: Dictionary = nodes[key]
		var kept := {"pos": n["pos"], "r": n["r"]}
		for field in NAME_FIELDS + ["hover_rect", "hover_lines"]:
			if n.has(field):
				kept[field] = n[field]
		_open_saved[key] = kept
	var plan := _card_plan(keys)
	_open_card = plan["card"]
	_open_head = plan["head"]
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
	_open_lit.clear()
	for key in keys:
		for other in linked(key):
			if nodes.has(other) and nodes[other]["kind"] == "indicator":
				_open_lit[other] = true
	_speak()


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


## The card of an open area: its box, where its heading stands, its discs' radius, and for each
## policy [where its disc stands, its name's box, its name's lines, the row it takes]. Columns
## filled downwards, each as wide as its names; 1 to 8 columns, placed as below. Stage S50
## (second pass): where no place is clear of the lit statistics, the card is laid out again
## tighter (its discs at the least, closer rows) and the better of the two kept.
func _card_plan(keys: Array) -> Dictionary:
	var plan := _card_try(keys, false)
	if float(plan["score"]) < 1e4:
		return plan
	# Stage S50.1: and where that is not clear either, with its longer names on two lines, so that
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
	var k := clampf(0.75 + 0.2 * u, 0.9, 1.0)
	var r := clampf(RADIUS[2] * u * k * 0.8, DISC_LEAST + 2.0, RADIUS[2] * u * k)
	if tight:
		r = DISC_LEAST + 2.0
	var reach := r + (GAUGE_OFFSET + GAUGE_WIDTH / 2.0) * u
	var size_px := maxi(12, int(roundf(label_size() * 0.86)))
	var font := Palette.display(500)
	var line_h := size_px + 2.0
	var most := (80.0 if narrow else 200.0) * maxf(u, 1.0)
	var lines_of := {}
	var width_of := {}  # stage S50 (second pass): each name's width, so each column is as wide as its own
	for key in keys:
		var text := str(nodes[key]["label"])
		var lines := PackedStringArray([text])
		if _text_w(font, text, size_px) > most:
			lines = wrap_label(text, font, size_px, 0.0)
		lines_of[key] = lines
		var lw := 0.0
		for line in lines:
			lw = maxf(lw, _text_w(font, line, size_px))
		width_of[key] = lw
	var two := lines_of.values().any(func(l): return (l as PackedStringArray).size() > 1)
	var row_h := maxf(2.0 * reach + (4.0 if tight else 8.0) * u, (2.0 if two else 1.0) * line_h + (4.0 if tight else 8.0) * u)
	var gap := 8.0 * u
	var col_gap := (12.0 if tight else 16.0) * u
	var pad := (12.0 if tight else 16.0) * u
	var head_px := maxi(12, int(roundf(13.0 * u)))
	var head_h := head_px + 12.0 * u
	var lit: Array = []
	for key in keys:
		for other in linked(key):
			if nodes.has(other) and nodes[other]["kind"] == "indicator" and not lit.has(other):
				lit.append(other)
	var room := Rect2(Vector2.ZERO, size).grow(-8.0)
	# Stage S50 (second pass): the card stands beside its own area, on the board, clear of the
	# approval medallion, of every lit statistic and its name, and of the areas' names; among the
	# places that are, the nearest its area. Each shape (1 to 6 columns) is tried at points over
	# the board every 16 px.
	var keep_out: Array = []  # [rect, cost]
	if nodes.has("centre"):
		var cr := float(nodes["centre"]["r"]) + 4.0 * u
		keep_out.append([Rect2(_c - Vector2(cr, cr), Vector2(cr, cr) * 2.0), 1e5])
	for g in _rim:
		# Stage S50 (second pass): the open area's own name must show (it closes the area); another
		# area's, dimmed while one is open, the card covers only where nothing else will do.
		keep_out.append([_glyph_box(g).grow(2.0), 1e5 if str(g[0]) == open_area else 300.0])
	var dim: Array = []
	for key in nodes:
		var n: Dictionary = nodes[key]
		if n["kind"] != "indicator":
			continue
		var nr := float(n["r"]) + 4.0
		var disc := Rect2(n["pos"] - Vector2(nr, nr), Vector2(nr, nr) * 2.0)
		if lit.has(key):
			keep_out.append([disc, 1e4])
			if n.get("rest", false) and (n["label_rect"] as Rect2).size != Vector2.ZERO:
				keep_out.append([(n["label_rect"] as Rect2).grow(4.0), 1e4])
			elif _hidden.has(key):
				# Stage S50.1: a name that gave way shows while its area is open, so the card leaves it clear.
				keep_out.append([name_rect(n).grow(4.0), 2e3])
		else:
			dim.append(disc)
	var home := _c
	var step := 8.0 if tight else 16.0  # stage S50.1: a tight card looks at places between too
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
			for item in keep_out:
				if (item[0] as Rect2).intersects(card):
					score += item[1]
					if score >= best_score:
						break
			if score >= best_score:
				continue
			for d in dim:
				if (d as Rect2).intersects(card):
					score += 6.0
			if score < best_score:
				best_score = score
				best = {"card": card, "rows": rows, "widths": widths, "score": score}
	if best.is_empty():
		var widths := _card_columns(keys, keys.size(), width_of, reach, gap)
		var w := 2.0 * pad + float(widths[0])
		var rows := keys.size()
		best = {"card": Rect2(_c - Vector2(w, 2.0 * pad + head_h + rows * row_h) / 2.0, Vector2(w, 2.0 * pad + head_h + rows * row_h)), "rows": rows, "widths": widths, "score": INF}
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
		var lw := 0.0
		for line in lines:
			lw = maxf(lw, _text_w(font, line, size_px))
		var name := Rect2(at.x + reach + gap, at.y - lines.size() * line_h / 2.0, lw, lines.size() * line_h)
		var whole := Rect2(at.x - reach - 4.0 * u, at.y - row_h / 2.0, col_w + 8.0 * u, row_h)
		items[keys[i]] = [at, name, lines, whole]
	_open_head_px = head_px
	return {"card": card, "head": card.position + Vector2(pad, pad + head_px * 0.85), "r": r, "items": items, "head_px": head_px, "score": best["score"]}


var _open_head_px := 12


## Stage S50 (second pass): the widths of a card's columns of `rows` policies each, each as wide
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


## Where the keys stand on an area's name: its middle.
func _area_point(name: String) -> Vector2:
	var a := area_named(name)
	return a.get("name_at", Vector2.INF)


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
	box.draw(_node_layer.get_canvas_item(), _open_card)
	if open_area == "":
		return
	var head := Palette.display(600, 2)
	_draw_text(_node_layer, head, _open_head, str(open_area).to_upper(), _open_head_px, Color(Palette.INK, _card_alpha))
	if _open_set.has(hover) and nodes.has(hover):
		_node_layer.draw_rect(nodes[hover].get("open_row", Rect2()), Color(Palette.HOVER, _card_alpha))


# ---------------------------------------------------------------------------- input

func queue_layers() -> void:
	for layer in [_base, _link_layer, _node_layer, _fx_layer]:
		if layer != null:
			layer.queue_redraw()


## The node under a point of the board ("" for none). Stage S14.1: a group is its arc: the
## band and its approval arc, between its ends.
func node_at(point: Vector2) -> String:
	var best := ""
	var best_d := INF
	# Stage S50: an area open: a row of its card (its disc and its name), or a statistic lit by it.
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
		# Stage S13.6: one hit shape, unchanged by the hover lift, a little wider for the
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


## Stage S14.1: the board cannot be moved: the pointer points and clicks, the wheel and a
## drag do nothing.
func _gui_input(event: InputEvent) -> void:
	if not input_enabled or demo:
		return
	if event is InputEventKey:
		_key_input(event as InputEventKey)
	elif event is InputEventMouseMotion:
		var key := node_at(event.position)
		if key != "" and key != hover and by_key:
			# Stage S24: the pointer takes over from the keys: the arrows go on from where it is.
			key_lit = key
			_set_by_key(false)
		_point(key)
		# Stage S50: an area's name under the pointer looks as a link does there.
		_set_area_hover(area_at(event.position) if key == "" else "")
		if area_hover != "":
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var key := node_at(event.position)
			if by_key:
				_set_by_key(false)  # stage S24: after a click no ring is drawn: the pointer has it
			if key != "":
				key_lit = key
				node_pressed.emit(key)
			else:
				# Stage S50: an area's name opens it (or shuts it, when open); a click anywhere else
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
		# Stage S24: the keyboard back on the board by the keys (a popup closed, or Tab): the node
		# the arrows were on is lit again as they left it.
		if by_key and key_lit != "" and nodes.has(key_lit) and has_focus(true):
			set_hover(key_lit)
		elif Focus.by_key_now() and has_focus(true):
			# Stage S25: brought to the board by a key (Tab, an arrow, a card closed by a key), the
			# board shows where the keyboard is at once: the node last lit (or opened), else the
			# centre, with its ring; the first arrow then moves from it. (It took a Tab stop and
			# drew nothing.)
			light_by_key.call_deferred(_first_lit())
		if _node_layer != null:
			_node_layer.queue_redraw()
		_speak()
	elif what == NOTIFICATION_FOCUS_EXIT:
		if by_key and hover == key_lit and hover != "":
			set_hover("")
		if _node_layer != null:
			_node_layer.queue_redraw()


# ---------------------------------------------------------------------------- keyboard

## Stage S24: the board by the keyboard. The arrows step from the node they are on to the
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
		if event.is_action_pressed("ui_left", true):
			dir = Vector2.LEFT
		elif event.is_action_pressed("ui_right", true):
			dir = Vector2.RIGHT
		elif event.is_action_pressed("ui_up", true):
			dir = Vector2.UP
		elif event.is_action_pressed("ui_down", true):
			dir = Vector2.DOWN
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
			# Stage S50: Enter on an area's name opens it, and the keys go to its first policy;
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
		# Stage S50: Esc shuts the area open; the keys, if they were in it, stand on its name.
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


## Stage S25: the node the keyboard starts from: the one last lit by the keys, else the one
## whose popup was last open, else the centre.
func _first_lit() -> String:
	if nodes.has(key_lit) or _area_lit():
		return key_lit
	return _last_opened if nodes.has(_last_opened) else "centre"


## Stage S25: the keyboard to the board by the keys, a node lit with its ring (main.gd's
## Focus.home where Next month cannot take it).
func take_keyboard() -> void:
	light_by_key(_first_lit())


## Stage S24: lights `key` as the pointer does (its links, its name, its tag), with the
## keyboard's ring round it.
func light_by_key(key: String) -> void:
	if is_area_key(key) and area_named(key.trim_prefix("area:")).has("band"):
		# Stage S50: the keys on an area's name: its ring, nothing pointed at.
		key_lit = key
		if not has_focus(true):
			grab_focus()
		_set_by_key(true)
		set_hover("")
		_speak()
		_node_layer.queue_redraw()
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
	if _node_layer != null:
		_node_layer.queue_redraw()
	_speak()


## Stage S24: the node the arrow `dir` (a unit vector on the screen) goes to from `from`, or ""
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
	var at: Vector2 = targets[from]
	# Stage S50 (second pass): on a crowded rim, where it runs at 45 degrees a policy could be
	# the nearest in no direction; a policy's neighbours along the rim come first, when they lie
	# within 45 degrees of the arrow.
	if open_area == "" and nodes.has(from) and nodes[from]["kind"] == "policy":
		var best := ""
		var best_score := INF
		for key in _rim_neighbours(from):
			var v: Vector2 = (targets.get(key, at) as Vector2) - at
			var along := v.dot(dir)
			if along >= 1.0 and absf(v.cross(dir)) <= along and along + 2.0 * absf(v.cross(dir)) < best_score:
				best = key
				best_score = along + 2.0 * absf(v.cross(dir))
		if best != "":
			return best
	for cone in [true, false]:
		var best := ""
		var best_score := INF
		for key in targets:
			if key == from:
				continue
			var v: Vector2 = (targets[key] as Vector2) - at
			var along := v.dot(dir)
			var aside := absf(v.cross(dir))
			if along < 1.0 or (cone and aside > along):
				continue
			var score := along + 2.0 * aside
			if score < best_score:
				best = key
				best_score = score
		if best != "":
			return best
	return ""


## Stage S50: the policies either side of a policy along the rim.
func _rim_neighbours(key: String) -> Array:
	var rim: Array = keys_of_unordered("policy").filter(func(k): return nodes[k].has("ring_f"))
	rim.sort_custom(func(a, b): return float(nodes[a]["ring_f"]) < float(nodes[b]["ring_f"]))
	var i := rim.find(key)
	if i < 0 or rim.size() < 2:
		return []
	return [rim[(i + rim.size() - 1) % rim.size()], rim[(i + 1) % rim.size()]]


## Stage S50: what the arrows step between, and where each stands: every node and every area's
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


## Stage S24: what a screen reader is given for the board. Its name says what it holds or,
## while the arrows are on a node, that node (its name, kind, figure and change), so that is
## what is announced as they move; the board's summary is then its description.
func _speak() -> void:
	if _summary == "":
		return
	var key := key_lit if by_key and (nodes.has(key_lit) or _area_lit()) else ""
	var said := Focus.plain(_summary if key == "" else spoken(key))  # stage S25: no invisible characters
	if accessibility_name != said:
		accessibility_name = said
	var about := "" if key == "" else _summary
	if accessibility_description != about:
		accessibility_description = about


## Stage S24: a node in words, as its tag shows it ("Unemployment, statistic: 4.3%  +0.1 pts").
func spoken(key: String) -> String:
	if is_area_key(key):
		# Stage S50: an area's name, as the rim says it, with how many policies it holds.
		var a := area_named(key.trim_prefix("area:"))
		var count := (a.get("policies", []) as Array).size()
		return "%s, area: %s%s" % [str(a.get("name", "")), _count(count, "policy", "policies"), ", open" if open_area == str(a.get("name", "")) else ""]
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty():
		return ""
	if n["kind"] == "centre":
		var words := PackedStringArray()
		for field in ["figure", "change", "election", "seats"]:  # stage S32: no capital at the centre; the seats now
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


## Stage S13.6: the pointer over `key` ("" over nothing): a new node is taken at once, but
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
		_animate_lift(hover, 0.0)
	hover = key
	if key != "":
		_animate_lift(key, 1.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if key != "" else Control.CURSOR_ARROW
	_focus_changed()
	hover_changed.emit(key)


## Keeps a node's links shown while its popup is open ("" to let go).
func select(key: String) -> void:
	selected = key
	if key != "":
		_last_opened = key  # stage S24: where the first arrow starts
	_focus_changed()


## New measured effects arrived. Stage S13.6: the links on screen stay steady. The same
## links are updated in place; links read from the formulas give way once, fading, to
## measured ones; measured links already shown are kept until the pointer moves on (the
## table's other levers shift each row's scale, which would reshuffle them while looked at).
## Stage S14.1: nothing is redrawn when no link is shown.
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
	# Stage S30.3: a line from the standing table is measured from the start and does not wait for
	# the effects; only lines measured from the effects hold the set steady.
	if _links.any(func(l): return l["measured"] and not l.get("table", false)):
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
		if a[i]["from"] != b[i]["from"] or a[i]["to"] != b[i]["to"] or a[i]["sign"] != b[i]["sign"] or a[i]["measured"] != b[i]["measured"]:
			return false
	return true


func focus_key() -> String:
	return hover if hover != "" else selected


## The node pointed at stands a little larger (stage S14.1: at once, one redraw).
func _animate_lift(key: String, to: float) -> void:
	if to > 0.0:
		_lift[key] = to
	else:
		_lift.erase(key)


## The links shown, and the keys they touch.
func _set_links(links: Array) -> void:
	_links = links
	_linked.clear()
	for link in _links:
		_linked[link["from"]] = true
		_linked[link["to"]] = true
		link["tone"] = link_tone(link)
	_tessellate()


## Stage S14.1: a link's colour by what it does to what it reaches: "better" when good for it
## (by its `better`; for a group, approval up), "worse" when bad, "steady" when neither can be
## said, "plain" for a link read from the formulas, not measured.
func link_tone(link: Dictionary) -> String:
	if not link["measured"]:
		return "plain"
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
	# Stage S14.1: the board dims at once, in one redraw of its nodes (a fade would redraw
	# them every frame it lasts, and they are the costliest layer); the links still draw in.
	var dims: bool = key != "" and str(nodes.get(key, {}).get("kind", "")) in ["policy", "indicator", "group"]
	_dim = 1.0 if dims else 0.0
	_wake()
	# Stage S31: the links and the nodes. The rim's arcs and names do not change with the focus,
	# and drawing them took about 13 ms.
	_link_layer.queue_redraw()
	_node_layer.queue_redraw()


func _wake() -> void:
	set_process(true)
	_animating = true


## Stage S14.1: layers are redrawn only while something on them moves: a link drawing in or
## fading, the board dimming round a node, a node lifting, a pulse; and the links' flow while
## the pointer is on a node (not while a popup holds them, when they stand still). One more
## frame after the last movement draws them at rest.
func _process(delta: float) -> void:
	var links_moving := _draw_in < 1.0 or _link_fade < 1.0 or (not _links.is_empty() and hover != "" and input_enabled)
	var nodes_moving := false  # stage S14.1: the node layer redraws on a change, never by the frame
	if links_moving:
		_flow += delta
	if not _pulses.is_empty():
		for key in _pulses.keys():
			_pulses[key] += delta
			if _pulses[key] > 1.0:
				_pulses.erase(key)
		_fx_layer.queue_redraw()
	var moving := links_moving or nodes_moving or not _pulses.is_empty()
	if links_moving or (_animating and not moving):
		_link_layer.queue_redraw()
	if nodes_moving or (_animating and not moving):
		_node_layer.queue_redraw()
	if not moving:
		if _animating:
			_fx_layer.queue_redraw()
		_animating = false
		set_process(false)
	else:
		_animating = true


# ---------------------------------------------------------------------------- links

## The links of a node: a policy's measured effects a year on (or, until they exist, the
## nodes its levers reach through the model's formulas, drawn neutral); an indicator's or a
## group's strongest causes among the policies, the same table read the other way.
func links_for(key: String) -> Array:
	if key == "" or not nodes.has(key):
		return []
	var node: Dictionary = nodes[key]
	var out: Array = []
	var targets := _targets()
	var by_row := {}  # stage S14.1: a row's node, looked up once
	for t in targets:
		var r := str(nodes[t]["row"]).trim_prefix("-")
		if not by_row.has(r):
			by_row[r] = t
	if node.get("ghost", false):
		return out  # stage S13.5: not in force yet; its popup's "In a year" says what it would do
	if node["kind"] == "policy":
		var best := {}  # target key -> [signed strength, measured]
		# A policy of several levers is measured by its first, the one its gauge shows (the
		# basic rate for Income tax), so a link's direction always means "raising this".
		# Stage S13.4: each effect is weighed against the target's own scale, what a typical
		# policy does to it, so a rate and an amount of money compare fairly.
		for lever in (node["levers"] as PackedStringArray).slice(0, 1):
			if effects.has(lever):
				for row in effects[lever]:
					var target: String = by_row.get(row, "")
					if target == "":
						continue
					if not moves_row(key, row):
						continue  # stage S47: a move the scenario does not stand behind
					var raw := float(effects[lever][row])
					var s := raw / maxf(_row_scale(row), 1e-12)
					if absf(raw) >= LINK_FLOOR and (not best.has(target) or absf(s) > absf(best[target][0])):
						best[target] = [s, true]
		# Stage S47: nothing is drawn before a move is measured. The lines read from the formulas
		# joined anything that shares a term ("Tuition fee cap" to "Months to exit day") and
		# meant nothing (docs/DESIGN.md, rule 9).
		# Ranked by that weight, capped at ten times the typical (a row few policies touch can
		# swing wildly), times the importance of the node (its size, squared).
		var score := func(k: String) -> float: return minf(absf(best[k][0]), 10.0) * pow(float(nodes[k]["tier"]), 2.0)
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
			out.append({"from": key, "to": t, "sign": signf(best[t][0]), "strength": clampf(score.call(t) / top_score, 0.15, 1.0) if best[t][1] else 0.35,
				"measured": best[t][1]})
		# Stage S30.3: a line to a group only while the law stands away from where the game began,
		# or has a change waiting: what it does to the group now, or what the change would do.
		var stands: Array = []
		for g in keys_of("group"):
			var w := standing_weight(key, g)
			if not w.is_empty():
				stands.append([g, w])
		stands.sort_custom(func(x, y): return absf(x[1][0]) > absf(y[1][0]))
		# Stage S32: from the table, the five groups the policy's card lists ("Most affected now"), no more.
		var by_table: bool = not stands.is_empty() and stands[0][1][2]
		stands = stands.slice(0, MAX_TABLE_GROUP_LINKS if by_table else MAX_GROUP_LINKS)
		var top := 1e-12
		for item in stands:
			top = maxf(top, absf(item[1][0]))
		for item in stands:
			var w: Array = item[1]
			if _open_set.has(key):
				break  # stage S50: the groups lie under the open area's card
			out.append({"from": key, "to": item[0], "sign": signf(w[0]), "strength": group_strength(w, top), "measured": w[1], "table": w[2]})
	elif node["kind"] in ["indicator", "group"]:
		var causes := movers(key)
		var top := 1e-12
		for c in causes:
			top = maxf(top, absf(c[1]))
		for c in causes.slice(0, MAX_LINKS):
			var strength: float = (group_strength([c[1], c[2], c.size() > 3 and c[3]], top) if node["kind"] == "group" else absf(c[1]) / top) if c[2] else 0.35
			out.append({"from": c[0], "to": key, "sign": signf(c[1]), "strength": strength, "measured": c[2], "table": c.size() > 3 and c[3]})
	return out


## The policies that move an indicator or group most: [policy key, signed strength,
## measured], strongest first; from the structure when nothing is measured yet.
## Stage S30.3: for a group, only the laws that stand away from where the game began or have a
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


## Stage S30.3: the table of what each law that stands away from where the game began does to each
## group now: {policy key: {group key: signed points of approval}}. Given, it decides the lines
## between laws standing away and groups (a change waiting still shows its preview).
var _standing := {}
## Stage S30.3: points of approval at which a line from the table is at its thickest.
const STANDING_FULL := 2.0
## Stage S30.3: a figure from the table below this draws no line: the group's card prints the
## same figure to one place and leaves out a row that would read nought, so the board does too.
const STANDING_LEAST := 0.05


func set_standing(table: Dictionary) -> void:
	_standing = table
	var key := focus_key()
	if key != "" and key == _link_key and nodes.has(key):
		var fresh := links_for(key)
		if not _same_links(fresh, _links):
			_set_links(fresh)
			link_sets += 1
			_link_layer.queue_redraw()


## Stage S30.3: which way a lever stands from `from` to `to`: +1, -1, or 0 where it has not moved.
## A setting that is not a number counts as +1 when it differs.
static func lever_way(from: Variant, to: Variant) -> float:
	if from == null or to == null:
		return 0.0
	if typeof(from) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL] and typeof(to) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
		var d := float(to) - float(from)
		return 0.0 if absf(d) <= 1e-9 * maxf(1.0, absf(float(from))) else signf(d)
	return 0.0 if str(from) == str(to) else 1.0


## Stage S30.3: what policy `p` does to group `g` now, as a line on the board: [signed weight,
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
	var found := false
	for lever in ways:
		if effects.has(lever) and effects[lever].has(row) and absf(float(effects[lever][row])) >= LINK_FLOOR:
			sum += float(effects[lever][row]) * float(ways[lever]) * flip
			found = true
	if found:
		return [sum, true, false] if sum != 0.0 else []
	# Stage S47: not measured yet, no line (the formulas' lines meant nothing).
	return []


## Stage S30.3: a line's thickness to a group: by the table's points against STANDING_FULL, or,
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
		var best := 0.0
		var found := false
		if not moves_row(p, row):
			continue  # stage S47
		for lever in (nodes[p]["levers"] as PackedStringArray).slice(0, 1):
			if effects.has(lever) and effects[lever].has(row):
				var s := float(effects[lever][row]) * flip
				if absf(s) >= LINK_FLOOR and absf(s) > absf(best):
					best = s
					found = true
		if found:
			out.append([p, best, true])
	# Stage S47: no policy is named from the formulas alone (Exit day was "driven by" Prescriptions).
	out.sort_custom(func(a, b): return absf(a[1]) > absf(b[1]))
	return out


## Stage S47: whether policy `p` may be shown to move `row`: always, unless the scenario lists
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


func _target_of_row(row: String, targets: Array) -> String:
	for t in targets:
		if str(nodes[t]["row"]).trim_prefix("-") == row:
			return t
	return ""


## For tests and the popups: the keys a node links to (or from) now.
func linked(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for link in links_for(key):
		out.append(link["to"] if link["from"] == key else link["from"])
	return out


## The links' curves, worked out once per change of focus, in layout coordinates.
## Stage S42: of the bends tried (`route`), the one that keeps off the centre medallion and the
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
	place_link_tags()  # stage S27


## Stage S42: a link's curve at `bend` (a share of the distance between its ends, towards the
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
	# Stage S13.6: never under the centre medallion. Stage S14.5: a link into a group arrives at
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
			hard += 50  # under the medallion counts above off the board (stage S50.1: far above)
		elif room.has_area() and not room.has_point(points[i]):
			hard += 1
		var half_way := points[i].lerp(points[mini(i + 1, points.size() - 1)], 0.5)
		for rect in names:
			if (rect as Rect2).has_point(points[i]) or (rect as Rect2).has_point(half_way):
				crossed += 1
	return [points, hard, crossed]


## Stage S42: the names shown bright while links are: of the node pointed at or open and of the
## nodes its links join (a group's name is set apart, on its arc).
func _lit_names() -> Array:
	var names: Array = []
	for key in _linked.keys() + [hover, selected]:
		if nodes.has(key) and nodes[key]["kind"] != "group":
			var rect: Rect2 = nodes[key].get("label_rect", Rect2())
			if rect.size != Vector2.ZERO:
				names.append(rect.grow(2.0 * _unit))
	return names


## Stage S42: the bends a link's curve tries, gentlest first, either way round.
const LINK_BENDS := [0.22, -0.22, 0.12, -0.12, 0.32, -0.32, 0.42, -0.42, 0.55, -0.55, 0.7, -0.7, 0.85, -0.85]
## Stage S42: the gap a link keeps from the edge of what it joins (a node's ring or gauge, a
## group's gauge), at a unit of 1, and from a statistic's badge.
const LINK_GAP := 5.0


## Where a link meets a node: a group at the outer edge of its arc's middle; others at their centre.
func _link_end(n: Dictionary) -> Vector2:
	if n["kind"] == "group" and _group_ring != null and n.has("f0"):
		return _group_ring.offset_at((float(n["f0"]) + float(n["f1"])) / 2.0, ring_reach() + LINK_GAP * _unit)
	return n["pos"]


## Stage S42: how far a node's drawing reaches from its middle for its links (`node_reach`), a
## node pointed at or open being lifted a little.
func link_reach(n: Dictionary) -> float:
	return node_reach(n) + (float(n["r"]) * 0.06 if n["key"] == hover or n["key"] == selected else 0.0)


## Stage S42: where a link leaves or reaches a node that is not a group: on the circle a gap out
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


## Stage S42: the turns round a node an end is tried at, in degrees, least first.
const END_TURNS := [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 75.0, -75.0, 90.0, -90.0, 110.0, -110.0]


## Stage S42: whether a head with its tip at `tip`, lying out along `out` for `reach` (HEAD_SPREAD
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
	# Stage S14.5: at a group's end the curve's handle points straight out of the ring, so the
	# link comes in square to the arc.
	var c1 := control
	var reach := clampf(start.distance_to(end) * 0.35, 30.0 * _unit, 160.0 * _unit)
	if a["kind"] == "group":
		c1 = start + (start - _c).normalized() * reach
	# Stage S44: the way the head points: square into a group's arc, else at the node's middle
	# (stage S42). The curve ends at the head's back coming in that way, and runs on straight to the
	# tip under the head, so the line meets the head along its middle on every bend.
	var into := (_c - end).normalized() if b["kind"] == "group" else ((b["pos"] as Vector2) - end).normalized()
	var back := end - into * head * (1.0 - HEAD_NOTCH)
	var c2 := back - into * (reach if b["kind"] == "group" else minf(reach, start.distance_to(back) * 0.3))
	# Stage S44: a step of about 6 px along the curve's frame (never fewer than 24), so a tight bend
	# shows no corners. Stage S50.1: and two more in its last step, where the curve turns into the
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
## began, `pending` the changes waiting. Nodes that moved notably pulse. Stage S14.1: a
## group's "state" is its approval's "good", "mixed" or "bad", or "none".
func refresh(value_of: Callable, before_of: Callable, lever_of: Callable, start_of: Callable, pending: Dictionary, pulse := false) -> void:
	# Stage S13.5: policies come onto the board and leave it as bills pass.
	var relayout := _sync(lever_of, pending)
	var regroup := false
	var refigured := false
	# Stage S32: what each statistic and group showed before the month, for the motion to it.
	var motion := pulse and _moving()
	var before := {}
	if motion:
		_freeze_moves()
		for key in nodes:
			var n: Dictionary = nodes[key]
			if n["kind"] in ["indicator", "group"]:
				before[key] = [shown_value(n), shown_fraction(n), int(n.get("trend", 0))]
	for key in nodes:
		var n: Dictionary = nodes[key]
		if n["kind"] == "policy":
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
			# Stage S30.3: which of its levers stand away from where the game began (the 2024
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
			n["value"] = fmt.value(entry, now, false, false) if fmt != null and now != null else ""
			if n.get("ghost", false):
				n["fraction"] = -1.0
				n["value"] = "to be introduced: %s" % fmt.value(entry, pending[lever], false, false) if fmt != null else ""
			elif pending.has(lever) and is_off(n, pending[lever]):
				n["value"] += " · to be repealed"
		elif n["kind"] in ["indicator", "group"]:
			var entry: Dictionary = _entries.get(n["name"], {})
			var now: Variant = value_of.call(n["row"])
			var was: Variant = before_of.call(n["row"])
			n["value"] = fmt.value(entry, now, true, false) if fmt != null else ""
			n["trend"] = 0
			# Stage S13.6: before the first month there is nothing to show yet, and it says so.
			n["change"] = "awaiting the first month's figures" if now == null else ""
			if now != null and was != null and typeof(now) != TYPE_BOOL:
				var d := float(now) - float(was)
				var scale := maxf(absf(float(was)), 1e-9)
				var notable := absf(d) * 100.0 >= 0.1 if fmt != null and fmt.is_rate(entry) else absf(d) / scale >= 0.005
				n["trend"] = 0 if d == 0.0 else (1 if d > 0.0 else -1)
				n["change"] = fmt.change(entry, d, now) if fmt != null else ""  # stage S23: beside its figure, in its places
				if pulse and notable:
					_pulses[key] = 0.0
			# Stage S43.10: a figure that means nothing now (no exit day ahead, no whips' count yet) is a dash.
			if not is_known(n, value_of):
				n["value"] = "–"
				n["change"] = ""
				n["trend"] = 0
			if n["kind"] == "indicator":
				n["state"] = indicator_state(str(n["better"]))
				# Stage S31: the figure of the game's first month, which the layout keeps room
				# for (_figure_room), once it is known.
				if not n.has("start_figure") and now != null and fmt != null:
					var row := str(n["row"])
					var first: Variant = start_of.call(row.trim_prefix("-"))
					if first is float and row.begins_with("-"):
						first = -first  # a row the scenario shows turned round
					n["start_figure"] = fmt.value(entry, first if first != null else now, true, false)
					refigured = true
			if n["kind"] == "group":
				# Stage S13.4: the arc shows approval; a group whose approval is nought for a
				# reason the scenario gives (no governing candidate stands) shows a dash.
				n["fraction"] = clampf(float(now), 0.0, 1.0) if now != null else -1.0
				if now != null and absf(float(now)) < 0.0005 and str(n.get("note", "")) != "":
					n["value"] = "–"
					n["change"] = ""
					n["trend"] = 0
					n["fraction"] = -1.0
				var f: float = n["fraction"]
				n["state"] = "none" if f < 0.0 else ("good" if f >= approval_good else ("bad" if f < approval_bad else "mixed"))
				# Stage S14.1: the arcs take their lengths from the shares once they are first
				# known, and keep them, so the ring never shifts from month to month.
				# Stage S31: the shares of the game's first month, so a loaded game has the same
				# arcs as the game that was saved (it took the shares of the month it was loaded at).
				var share_row := str(n.get("share", ""))
				var share: Variant = null
				if share_row != "" and value_of.call(share_row) != null:
					share = start_of.call(share_row)
					if share == null or (share is float and is_nan(share)):
						share = value_of.call(share_row)
				if share != null and float(n["share_value"]) < 0.0:
					n["share_value"] = float(share)
					regroup = true
	if motion:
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
	if not _pulses.is_empty():
		_wake()
	# Stage S20: a figure under a name wider than the room kept for it has the names placed
	# again, round those that need not move (never by the frame: once in a month at most).
	# Stage S31: and one that has shrunk below it, from where the layout set them (_relabel).
	var outgrown := false
	for key in nodes:
		var n: Dictionary = nodes[key]
		if n.get("figured", false) and n.get("rest", false) and _figure_room(n) != float(n.get("figure_room", 0.0)):
			outgrown = true
	# Stage S31: the policies in force when the game began, which the layout starts from. They
	# are taken again when the board changes and each month (the first month's settings are
	# known only once it has run).
	var rebase := false
	var unlaid := false
	if relayout or regroup or pulse or _start_set.is_empty():
		var base := {}
		for a in areas:
			for key in a.get("all", []):
				var n := policy_node(key)
				var lever: String = n["levers"][0]
				var at: Variant = start_of.call(lever)
				if not is_off(n, at if at != null else lever_of.call(lever)):
					base[key] = true
		if base != _start_set:
			# A board laid out before the start was known needs laying out again only where
			# the policies it was laid out with are not those of the start.
			unlaid = _start_set.is_empty()
			rebase = true
			if unlaid:
				rebase = false
				for a in areas:
					for key in a.get("all", []):
						rebase = rebase or base.has(key) != _laid.has(key)
			_start_set = base
	if regroup or refigured or (rebase and unlaid):
		layout()
	elif relayout or rebase:
		_relayout_smoothly()  # stage S20: the nodes that move glide to their places
	elif outgrown:
		_relabel()
	_speak()  # stage S24: the lit node's figure, for a screen reader, as it now stands
	_renamed()  # stage S50: a law moved, a bill put or passed: which policies are named at rest
	# Stage S31: the figures are on the node layer. The other layers change only when the board
	# is laid out again.
	if regroup or refigured or relayout or rebase or outgrown:
		queue_layers()
	else:
		_node_layer.queue_redraw()


## Stage S14.1: an indicator's colour is what kind of thing it measures: "better" (green)
## for a good thing (`better = "high"`), "worse" (red) for a bad thing ("low"), "steady"
## (blue) for the rest. How it has moved is the trend badge's to say.
static func indicator_state(better: String) -> String:
	return {"high": "better", "low": "worse"}.get(better, "steady")


## Stage S13.6: lays the board out again with the nodes gliding to their new places (the
## groups take their sizes once their shares are first known), so nothing jumps.
func _relayout_smoothly() -> void:
	var before := _places_now()
	# Stage S31: a node that came onto the board appears where it is set.
	for key in nodes:
		if not _laid.has(key):
			before.erase(key)
	layout()
	_glide(before)


## Stage S20: where every node stands now, its size and its name, for _glide
## (and where each area begins, under "areas").
const NAME_FIELDS := ["ring_f", "label_rect", "lines", "rest", "leader", "name_place", "name_at", "name_pos", "name_half", "align", "figure_room"]


func _places_now() -> Dictionary:
	var before := {}
	for key in nodes:
		var n: Dictionary = nodes[key]
		var kept := {}
		for field in NAME_FIELDS:
			if n.has(field):
				kept[field] = n[field]
		before[key] = [n["pos"], n["r"], kept]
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
	_glide_tween = tween  # stage S31: the next layout stops it, so it cannot undo that layout
	tween.tween_method(func(k: float) -> void:
		for key in after:
			if nodes.has(key):
				nodes[key]["pos"] = (before[key][0] as Vector2).lerp(after[key][0], k)
				nodes[key]["r"] = lerpf(before[key][1], after[key][1], k)
		if _link_key != "":
			_tessellate()
		queue_layers(), 0.0, 1.0, 0.3)


func _restore(before: Dictionary) -> void:
	for key in before:
		if nodes.has(key):
			nodes[key]["pos"] = before[key][0]
			nodes[key]["r"] = before[key][1]
			for field in NAME_FIELDS:
				nodes[key].erase(field)
			nodes[key].merge(before[key][2], true)
	var ends: Array = before["areas"]
	var moved := false
	for i in mini(ends.size(), areas.size()):
		moved = moved or areas[i].get("from", 0.0) != ends[i][0] or areas[i].get("to", 0.0) != ends[i][1]
		areas[i]["from"] = ends[i][0]
		areas[i]["to"] = ends[i][1]
	if moved:
		_set_rim()
	_order_nodes()


## Stage S20: the areas' arcs and names along the rim, and the spokes between them, from where
## each area begins and ends.
func _set_rim() -> void:
	_arcs.clear()
	_arc_ends.clear()
	_rim.clear()
	for a in areas:
		var from := float(a["from"])
		var polar_share := fposmod(float(a["to"]) - from, TAU)
		_rim_name(a, _rim_ring, from + polar_share * 0.5, polar_share)


## Where a setting sits in its range, 0 to 1, for the gauge. Spending lines have ranges far
## wider than play (up to ten times the start); a gauge over those would never move, so for
## a range more than four times the start the gauge reads 0 to twice the start.
## Stage S49.7: where `value` of a policy's first lever falls on its gauge (0 to 1, -1 for none).
func gauge_at(key: String, value: Variant, start_value: Variant) -> float:
	var n: Dictionary = nodes.get(key, {})
	if n.is_empty() or n["kind"] != "policy" or (n["levers"] as PackedStringArray).is_empty():
		return -1.0
	return _gauge(_entries.get(str(n["levers"][0]), {}), value, start_value)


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

## Stage S32: whether a month's change moves into place: only on a board shown on a screen (a run
## without a display, the checks, reads the new state at once), and never on the key's samples.
func _moving() -> bool:
	return not demo and is_inside_tree() and DisplayServer.get_name() != "headless"


## Stage S32: a motion stopped part-way (the next month came first) is held where it stands, so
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


## Stage S32: runs what has moved from where it was to where it is now: 0.35 s, easing out. It takes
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
		_node_layer.queue_redraw(), 0.0, 1.0, MOVE_TIME)
	_move_tween.tween_callback(func() -> void:
		_moves.clear()
		_move_k = 1.0
		_node_layer.queue_redraw())


## Stage S32: true while a month's change is still moving into place (for the checks).
func in_motion() -> bool:
	return _move_k < 1.0 and not _moves.is_empty()


## Stage S32: a node's figure as drawn: counted from last month's while the motion runs.
func shown_value(n: Dictionary) -> String:
	var m: Dictionary = _moves.get(n["key"], {})
	if _move_k >= 1.0 or not m.has("value"):
		return str(n.get("value", ""))
	return count_between(str(m["value"]), str(n.get("value", "")), _move_k)


## Stage S32: a group's gauge as drawn.
func shown_fraction(n: Dictionary) -> float:
	var m: Dictionary = _moves.get(n["key"], {})
	if _move_k >= 1.0 or not m.has("fraction"):
		return float(n.get("fraction", -1.0))
	return lerpf(float(m["fraction"]), float(n["fraction"]), _move_k)


## Stage S32: the centre's approval figure as drawn.
func shown_figure() -> String:
	var m: Dictionary = _moves.get("centre", {})
	var now := str(centre.get("figure", "–"))
	if _move_k >= 1.0 or not m.has("figure"):
		return now
	return count_between(str(m["figure"]), now, _move_k)


## Stage S32: the centre's seats line as drawn: its count counted from last month's.
func shown_seats() -> String:
	var m: Dictionary = _moves.get("centre", {})
	var now := str(centre.get("seats", ""))
	if _move_k >= 1.0 or not m.has("seats"):
		return now
	return count_between(str(m["seats"]), now, _move_k)


## Stage S32: the part of the term gone, as the centre's rim draws it.
func shown_rim() -> float:
	var m: Dictionary = _moves.get("centre", {})
	var now := term_gone()
	if _move_k >= 1.0 or not m.has("rim") or now < 0.0 or float(m["rim"]) < 0.0:
		return now
	return lerpf(float(m["rim"]), now, _move_k)


## Stage S32: how much of the term has passed, 0 to 1, from the months to the election the centre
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


## Stage S32: a figure part-way from `from` to `to` (k from 0 to 1), its numbers counted in the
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
		return 0.18  # stage S31: faded further (was 0.22)
	# Stage S50: an area open: its policies and the statistics they move stand out, the rest fades.
	if open_area != "" and not _open_set.has(key) and not _open_lit.has(key):
		return 0.18
	var focus := focus_key()
	if focus == "" or focus == "centre" or _dim <= 0.0:
		return 1.0
	if key == focus or _linked.has(key):
		return 1.0
	return lerpf(1.0, 0.18, _dim)  # stage S31: faded further (was 0.26)


## Stage S14.1: the colour of a state: an indicator's, a group's approval, a link's tone.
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
			return Color(Palette.INK, 0.6)  # stage S17.1: 3 to 1 on the paper to its darkest corner
	return Palette.STEADY


var _base_memo := []
var _base_items: Array = []  # stage S31: each arc's pieces (PackedVector2Array) and ticks ([from, to]), in order


## Stage S31: true when a point is in any of the boxes.
static func _in_any(boxes: Array[Rect2], p: Vector2) -> bool:
	for r in boxes:
		if r.has_point(p):
			return true
	return false


## Stage S27: no faint dotted guides along the two rings, nor dotted spokes between the areas
## (drawn since S13 "as on a printed chart"): no reader could say what they were (S27.1, finding
## 18), and a dotted line is what the board draws for a link for the worse. The rim's arcs, with
## their ticks and names, already part the areas.
func _draw_base() -> void:
	# Each area's arc along the rim, with ticks at its ends; its name set along it. Stage
	# S14.1: the arc breaks behind a label that crosses it, as it does behind the name.
	var labels: Array[Rect2] = []
	for key in order:
		if nodes[key].get("rest", false):
			labels.append((nodes[key]["label_rect"] as Rect2).grow(4.0))
	# Stage S31: the arcs' pieces are worked out again only when the arcs or the names move.
	var memo := [labels, _arcs.duplicate(), _arc_ends.duplicate(), _c]
	if memo != _base_memo:
		_base_memo = memo
		_base_items.clear()
		for k in _arcs.size():
			var pts: PackedVector2Array = _arcs[k]
			if pts.size() > 1:
				var run := PackedVector2Array()
				for j in pts.size():
					var p: Vector2 = pts[j]
					var halfway: Vector2 = (p + pts[j - 1]) / 2.0 if j > 0 else p
					if _in_any(labels, p) or _in_any(labels, halfway):
						if run.size() > 1:
							_base_items.append(run)
						run = PackedVector2Array()
					else:
						run.append(p)
				if run.size() > 1:
					_base_items.append(run)
				var end := 0 if _arc_ends[k] == 0 else pts.size() - 1
				var n := (pts[end] - _c).normalized()
				if not _in_any(labels, pts[end]):  # stage S19: no tick through a name
					_base_items.append([pts[end] - n * 4.0, pts[end] + n * 4.0])
	var ink := Color(Palette.INK, 0.55)
	for item in _base_items:
		if item is PackedVector2Array:
			_base.draw_polyline(item, ink, 1.5, true)
		else:
			_base.draw_line(item[0], item[1], ink, 1.5)
	var font := Palette.display_turned(600, 2)
	# Stage S50: an area's name opens it. It stays in ink, with a small chevron after it; under the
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
			var edge := band.duplicate()
			edge.append(band[0])
			_base.draw_polyline(edge, Palette.INK, 1.0, true)
		elif band.size() > 2 and name == area_hover:
			_base.draw_colored_polygon(band, Palette.HOVER)
		var last := mini(int(a.get("rim_to", 0)), _rim.size()) - 1
		for i in range(int(a.get("rim_from", 0)), last + 1):
			colours[i] = colour
		if last >= int(a.get("rim_from", 0)):
			chevrons.append([_rim[last], Color(colour, colour.a * 0.7)])
	for i in _rim.size():
		var g: Array = _rim[i]
		_base.draw_set_transform(g[1], g[2], Vector2.ONE)
		_base.draw_string(font, Vector2(-g[3] / 2.0, g[4] * 0.36), g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, g[4], colours[i])
	for c in chevrons:
		var g: Array = c[0]
		var s := float(g[4]) * 0.34
		var x := float(g[3]) / 2.0 + 3.0 * _unit + s * 0.5
		_base.draw_set_transform(g[1], g[2], Vector2.ONE)
		_base.draw_polyline(PackedVector2Array([Vector2(x - s * 0.3, -s * 0.6), Vector2(x + s * 0.3, 0.0), Vector2(x - s * 0.3, s * 0.6)]), c[1], maxf(1.5, 1.5 * _unit), true)
	for g in _families:
		_base.draw_set_transform(g[1], g[2], Vector2.ONE)
		_base.draw_string(font, Vector2(-g[3] / 2.0, g[4] * 0.36), g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, g[4], Palette.MUTED)
	_base.draw_set_transform(Vector2.ZERO)


func _draw_links() -> void:
	var flowing := hover != "" and input_enabled
	for link in _links:
		var points: PackedVector2Array = link["points"]
		var count := maxi(2, int(ceil(points.size() * _draw_in)))
		var pts := points.slice(0, count) if count < points.size() else points
		var colour := state_colour(str(link.get("tone", "plain")))
		colour.a *= _link_fade
		# Stage S42: one stroke for every link; how strong it is shows in the order the links are
		# chosen and in how fast its dots or dashes run.
		var width := link_width(_unit)
		var tone := str(link.get("tone", "plain"))
		# Stage S42: the line stops where its head begins, so a hollow head is clear inside and
		# a line ends square under a solid one.
		# Stage S44: it stops just inside the notch at the head's back, so no end shows past the
		# head or beside the notch, and none shows through a hollow head.
		var head := link_head(width, _unit)
		var whole := _draw_in >= 1.0 and pts.size() >= 3
		if whole:
			var cut := line_stop(head)
			if link_form(tone) == "dots":
				cut = head + link_dots(width, _unit).x * 1.5  # no dot inside the hollow head
			pts = _trim_end(pts, cut)
		# Stage S28: three forms, told apart without colour (`link_form`): for the better an
		# unbroken line, for the worse round dots well apart with nothing under them, for neither
		# (and a link not yet measured) dashes over a faint line, as before. In S26 the better was
		# long dashes and the worse short ones over a faint line, and a reader who does not see red
		# from green saw "dark dashes alternating with pale dashes" on both: "I cannot tell help
		# from harm" (S28.1, finding 3). While pointed at, the dots and dashes run, faster for a
		# stronger link; the line cannot, and its head says the way (stage S14.1: still while a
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
			# Stage S44: along the curve's end, which comes in on the line to the node's middle (to a
			# group's arc, square to it).
			var dir := (tip - points[points.size() - 2]).normalized()
			var target: Dictionary = nodes.get(link["to"], {})
			if target.get("kind", "group") != "group":
				dir = ((target["pos"] as Vector2) - tip).normalized()  # stage S42: at the node's middle
			# Stage S31: a link whose last points meet has no way to point: its head was drawn with
			# NaN corners, with a warning on each frame drawn.
			if dir != Vector2.ZERO:
				_arrowhead(_link_layer, tip, dir, width, colour, link_head_hollow(tone))
			if link.has("tag_at"):
				_sign_tag(_link_layer, link["tag_at"], float(link["sign"]) >= 0.0, colour, _link_fade)


## The head of a link's arrow at `tip`, pointing along `dir`.
## Stage S26: hollow (its outline) on a link for the worse, as every mark for the worse is.
## Stage S28: one size for both (`link_head`), large enough that the hollow head's hole stays open
## at the thinnest link on the smallest screen (it was 10 px long there and its hole closed to a
## speck: "only the arrowhead fill, a few pixels, differs").
## Stage S44: a narrow dart with a shallow notch at its back (`head_shape`), its tip exactly on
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


## Stage S44: a link's head as rings of points (`Palette.shape_texture`): its tip at `tip`,
## pointing along `dir`, `head` long and HEAD_SPREAD of that each side, its back notched HEAD_NOTCH
## of its length; hollow, its outline `edge` thick inside that edge, mitred.
static func head_shape(tip: Vector2, dir: Vector2, head: float, edge: float, hollow: bool) -> Array:
	var along := dir.normalized()
	var side := along.orthogonal()
	var back := tip - along * head
	var outer := PackedVector2Array([tip, back + side * head * HEAD_SPREAD, tip - along * head * (1.0 - HEAD_NOTCH), back - side * head * HEAD_SPREAD])
	return [outer, Palette.inset(outer, edge)] if hollow else [outer]


## Stage S42: a link's points with `cut` taken off its end, the last point moved back along it.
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


## Stage S28: a link's arrowhead: its length for a link `width` across at the board's `unit`, the
## same for a solid head and a hollow one; its half-base is HEAD_SPREAD of its length.
## Stage S44: a narrow dart, 1.56 times as long as it is wide (it was a broad triangle, 0.9), its
## back notched a tenth of its length; 4.5 of the link's widths long, and never under 17 px, the
## least at which a hollow head's hole stays 2 px from its middle to its edge.
const HEAD_SPREAD := 0.32
const HEAD_NOTCH := 0.1


static func link_head(width: float, unit: float) -> float:
	return maxf(maxf(width * 4.5, 17.0 * unit), 17.0)


## Stage S44: how far back from the tip a link's line stops under a head `head` long: half a pixel
## inside the notch at its back, so the line's end is hidden in a solid head and meets a hollow
## one's outline there.
static func line_stop(head: float) -> float:
	return head * (1.0 - HEAD_NOTCH) - 0.5


## Stage S42: every link's one stroke, at the board's `unit`, on a half pixel.
static func link_width(unit: float) -> float:
	return maxf(1.5, snappedf(2.0 * unit, 0.5))


## Stage S28: the outline of a hollow head.
## Stage S44: a twelfth of the head's length, never under 1.5 px: about the link's own weight.
static func link_head_edge(head: float) -> float:
	return maxf(1.5, head / 12.0)


## Stage S28: the radius of the circle that fits in a hollow head's hole, in px: what shows it is
## hollow (contrast.gd holds it at 2 px or more at every link's width and every size of screen;
## a badge's hole under 2 px closed, S27).
## Stage S44: the head is a notched dart: the circle's middle lies on its axis, held in by the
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


## Stage S28: a link's form by its tone: "line" for the better, "dots" for the worse, "dashes" for
## neither and for a link not yet measured (contrast.gd holds the three apart).
static func link_form(tone: String) -> String:
	match tone:
		"better":
			return "line"
		"worse":
			return "dots"
	return "dashes"


## Stage S28: the dots of a link for the worse, [radius, period] in px for a link `width` across
## at the board's `unit`: round, wider than the link would be, and at least two of their own
## widths apart, so they read as dots and not as a broken line; never closer than the dashes'
## period, so a link of dots is no more to draw than one of dashes.
static func link_dots(width: float, unit: float) -> Vector2:
	var radius := maxf(maxf(width * 0.55, 1.8 * unit), 1.75)  # stage S31: smaller (was 0.8, 2.4, 2.0)
	return Vector2(radius, maxf(LINK_PERIOD * unit, radius * 6.0))


## Stage S26: a link's dashes, [dash, gap] at a unit of 1, one period (23) for all.
## Stage S28: only a link that is neither good nor bad (or not yet measured) is drawn in dashes now
## (`link_form`); the better is a line, the worse dots.
const LINK_PERIOD := 20.0  # stage S31: closer (was 23)


static func link_dash(_tone: String) -> Vector2:
	return Vector2(12.0, LINK_PERIOD - 12.0)


## Stage S26: whether a link's arrowhead is drawn hollow: for the worse.
static func link_head_hollow(tone: String) -> bool:
	return tone == "worse"


## Stage S14.1: which way a link moves what it reaches, as a glyph by its arrowhead: a small
## square of card with a plus (it rises) or a minus (it falls), so colour says good or bad
## and never also the direction.
## Stage S27: on a link that is neither good nor bad for what it reaches alone (`sign_tagged`),
## back along its own link (`place_link_tags`), and never under 14 px: they were "tiny and pile up
## on top of each other" where links arrive (S27.1, finding 12), and nobody was sure what they
## meant.
func _sign_tag(canvas: CanvasItem, at: Vector2, rise: bool, colour: Color, alpha := 1.0) -> void:
	var s := sign_half()
	var tag := Rect2(at - Vector2(s, s), Vector2(s, s) * 2.0)
	canvas.draw_rect(tag, Color(Palette.CARD, alpha))
	canvas.draw_rect(tag, colour, false, maxf(1.5, 2.0 * _unit))
	canvas.draw_line(at - Vector2(s * 0.55, 0), at + Vector2(s * 0.55, 0), colour, maxf(2.0, 2.2 * _unit))
	if rise:
		canvas.draw_line(at - Vector2(0, s * 0.55), at + Vector2(0, s * 0.55), colour, maxf(2.0, 2.2 * _unit))


## Stage S27: half a sign tag's side.
func sign_half() -> float:
	return maxf(7.0, 7.0 * _unit)


## Stage S27: whether a link wears the tag of its sign: only a measured link that is neither good
## nor bad for what it reaches (what it reaches has no better way). A link for the better or the
## worse says so by its dashes and its head, and what it reaches says by its ring which way is
## better, so "+" there was a second mark for one thing; the lit node's card says each figure
## ("Driven by": "Lowers it", "Raises it"). Where no way is better the tag is the one
## thing that says which way the link moves it.
static func sign_tagged(link: Dictionary) -> bool:
	return bool(link.get("measured", false)) and str(link.get("tone", "")) == "steady" and float(link.get("sign", 0.0)) != 0.0


## Stage S27: each tagged link's tag, back along its own link from the arrowhead, the strongest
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
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var fallback := Vector2.INF
		var placed := Vector2.INF
		var back := head + half + TAG_BACK * _unit
		while back <= maxf(total * 0.5, head + half * 2.0 + TAG_BACK * _unit):
			var at := _back_along(pts, back)
			var box := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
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
			_link_tags.append(Rect2(placed - Vector2(half, half), Vector2(half, half) * 2.0))


## Stage S27: how far behind its arrowhead a sign tag stands at the least, and the gap it keeps from
## another (at a unit of 1).
const TAG_BACK := 16.0
const TAG_APART := 8.0


## Stage S27: the point `back` px back along a line from its last point.
static func _back_along(pts: PackedVector2Array, back: float) -> Vector2:
	var walked := 0.0
	for i in range(pts.size() - 1, 0, -1):
		var step := pts[i].distance_to(pts[i - 1])
		if walked + step >= back and step > 0.0:
			return pts[i].lerp(pts[i - 1], (back - walked) / step)
		walked += step
	return pts[0]


## Stage S27: for the checks: the boxes of the sign tags on the links shown.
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


## Stage S28: round dots along a link, `period` apart from centre to centre, moved on by `phase`.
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


func _draw_nodes() -> void:
	if _open_set.is_empty():
		_draw_card()  # stage S50: an area closing: its card fading under the discs going home
	for key in order:
		if _open_set.has(key):
			continue  # stage S50: on the open area's card, drawn over the board below
		var n: Dictionary = nodes[key]
		var a := _alpha(key)
		match n["kind"]:
			"policy":
				_draw_policy(n, a)
			"indicator":
				_draw_indicator(n, a)
			"group":
				_draw_group(n, a)
			"centre":
				_draw_centre(n)
	# Stage S15.1: the lit node: a broad yellow ring between ink hairlines (stage S31: one inside
	# too), under the labels, so its own name still reads.
	if lit != "" and nodes.has(lit) and not _open_set.has(lit):
		var ln: Dictionary = nodes[lit]
		var lr: float = (ln["r"] if ln["kind"] != "group" else _group_band * 0.75) + 7.0 * _unit
		_node_layer.draw_arc(ln["pos"], lr, 0, TAU, 64, Palette.WAITING, 5.0 * _unit, true)
		_node_layer.draw_arc(ln["pos"], lr + 3.5 * _unit, 0, TAU, 64, Palette.INK, 1.5 * _unit, true)
		_node_layer.draw_arc(ln["pos"], lr - 3.5 * _unit, 0, TAU, 64, Palette.INK, 1.0 * _unit, true)
	# Stage S15.1: a small flag on each node a situation in force belongs to.
	for key in node_flags:
		if nodes.has(key) and not _open_set.has(key):
			_draw_node_flags(nodes[key], node_flags[key], _alpha(key))
	# Labels after every node, so no disc covers one.
	# Stage S24: the keyboard's ring, under the names: drawn over them it struck through the
	# figure of a tag set over its own node (Fuel duty's at 1366x768), which names it as well.
	if not _open_set.has(key_lit):
		_draw_key_ring()
	for key in order:
		if not _open_set.has(key):
			_draw_label(nodes[key])
	if _open_set.is_empty():
		return
	# Stage S50: the open area's card over the board, its policies on it with their names.
	_draw_card()
	for key in _open_keys:
		if nodes.has(key):
			_draw_policy(nodes[key], _alpha(key))
	if _open_set.has(lit) and nodes.has(lit):
		var on: Dictionary = nodes[lit]
		var lr2: float = float(on["r"]) + 7.0 * _unit
		_node_layer.draw_arc(on["pos"], lr2, 0, TAU, 64, Palette.WAITING, 5.0 * _unit, true)
		_node_layer.draw_arc(on["pos"], lr2 + 3.5 * _unit, 0, TAU, 64, Palette.INK, 1.5 * _unit, true)
		_node_layer.draw_arc(on["pos"], lr2 - 3.5 * _unit, 0, TAU, 64, Palette.INK, 1.0 * _unit, true)
	if _open_set.has(key_lit):
		_draw_key_ring()
	for key in _open_keys:
		if nodes.has(key):
			_draw_label(nodes[key])


## Stage S24: the keyboard's ring, round the node the arrows are on while the board holds the
## keyboard by the keys (never after a click): the house focus colour (Palette.FOCUS, as every
## control's ring), at least 2 px, outside the node's gauge, badge-side clear; round a voter
## group, its arc and its approval together.
func _draw_key_ring() -> void:
	if not key_ring_shown():
		return
	var width := maxf(2.5, 3.0 * _unit)
	if is_area_key(key_lit):
		# Stage S50: round an area's name on the rim, the band it stands in.
		var band: PackedVector2Array = area_named(key_lit.trim_prefix("area:")).get("band", PackedVector2Array())
		if band.size() > 2:
			var edge := band.duplicate()
			edge.append(band[0])
			_node_layer.draw_polyline(edge, Palette.FOCUS, width, true)
		return
	var n: Dictionary = nodes[key_lit]
	if n["kind"] == "group" and _group_ring != null and n.has("f0"):
		var length := _group_ring.length()
		var past := 1.5 * _unit / length  # into the gap between two arcs, not over the next
		var f0 := float(n["f0"]) - past
		var f1 := float(n["f1"]) + past
		var outside := _group_ring.path(f0, f1, ring_reach() + 3.0 * _unit, 4.0)
		var inside := _group_ring.path(f0, f1, -_group_band / 2.0 - 3.0 * _unit, 4.0)
		inside.reverse()
		var edge := outside + inside
		edge.append(outside[0])
		_node_layer.draw_polyline(edge, Palette.FOCUS, width, true)
		return
	var reach: float = n["r"] + 5.0 * _unit
	if n["kind"] == "centre":
		reach = n["r"] + 8.0 * _unit  # clear of the medallion's shadow, short of the families' names
	elif n["kind"] == "policy":
		reach = n["r"] + (GAUGE_OFFSET + GAUGE_WIDTH + 4.0) * _unit
	_node_layer.draw_arc(n["pos"], reach + width / 2.0, 0, TAU, 64, Palette.FOCUS, width, true)


## Stage S24: true while the keyboard's ring is drawn (for _draw_key_ring and the checks).
func key_ring_shown() -> bool:
	return by_key and (nodes.has(key_lit) or _area_lit()) and has_focus(true)


## Stage S50: true while the keys are on an area's name.
func _area_lit() -> bool:
	return is_area_key(key_lit) and area_named(key_lit.trim_prefix("area:")).has("band")


## Stage S15.1: a pennant per situation at a node's upper left, on a staff, in its tone.
func _draw_node_flags(n: Dictionary, tones: Array, a: float) -> void:
	var s := _flag_size(n)
	for i in tones.size():
		var foot := _flag_foot(n, i)
		var top := foot + Vector2(0, -s * 2.0)
		_node_layer.draw_line(foot, top, Color(Palette.INK, a), maxf(1.5, 1.4 * _unit))
		var colour: Color = {"good": Palette.BETTER, "bad": Palette.WORSE}.get(str(tones[i]), Palette.STEADY)
		var cloth := PackedVector2Array([top, top + Vector2(-s * 1.4, s * 0.1), top + Vector2(-s * 1.0, s * 0.5), top + Vector2(-s * 1.4, s * 0.9), top + Vector2(0, s)])
		if flag_hollow(str(tones[i])):
			# Stage S26: a bad situation's flag is hollow, card stock edged in its red (rule 17), as
			# the strip's pennant, which says it in words, cannot be: its words stand on its fill.
			_node_layer.draw_colored_polygon(cloth, Color(Palette.CARD, a))
			cloth.append(top)
			_node_layer.draw_polyline(cloth, Color(colour, a), maxf(2.0, 1.8 * _unit), true)
			continue
		_node_layer.draw_colored_polygon(cloth, Color(colour, a))
		cloth.append(top)
		_node_layer.draw_polyline(cloth, Color(Palette.INK, a), maxf(1.0, _unit), true)


## Stage S26: whether a situation's flag on the board is drawn hollow: a bad situation.
static func flag_hollow(tone: String) -> bool:
	return tone == "bad"


## Stage S21: a node's flags: the size of one, where the i-th one's pole stands, and the box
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


## Stage S15.1: search: dims every node but `keys` (empty with `on` false: nothing dimmed).
func set_search(keys: Array, on: bool) -> void:
	var fresh := {}
	for k in keys:
		fresh[k] = true
	if on == searching and fresh == matches:
		return
	matches = fresh
	searching = on
	_node_layer.queue_redraw()


## Stage S15.1: lights a node ("" for none) with a ring and a short pulse.
func light(key: String) -> void:
	if key == lit:
		return
	lit = key
	# Stage S50: a policy found with no name at rest is shown in its area, opened.
	if key != "" and nodes.has(key) and nodes[key]["kind"] == "policy" and not nodes[key].get("rest", false):
		open_area_of(key)
	if key != "" and nodes.has(key):
		_pulses[key] = 0.0
		_wake()
	_fx_layer.queue_redraw()
	_node_layer.queue_redraw()


func _radius(n: Dictionary) -> float:
	return n["r"] * (1.0 + 0.06 * _lift.get(n["key"], 0.0)) * _appear.get(n["key"], 1.0)


## Stage S18.1: a pictogram drawn from its vectors at the size it has here, on whole pixels.
func _icon(texture: Texture2D, c: Vector2, half: float, colour: Color) -> void:
	var px := maxi(2, int(roundf(half * 2.0)))
	var at := (c - Vector2(px, px) * 0.5).round()
	_node_layer.draw_texture_rect(Palette.sized(texture, px), Rect2(at, Vector2(px, px)), false, colour)
	icons_drawn[px] = int(icons_drawn.get(px, 0)) + 1


## For the checks: the sizes pictograms were drawn at since the last count, each with how many.
var icons_drawn := {}


func _draw_policy(n: Dictionary, a: float) -> void:
	var c := drawn_pos(n)  # stage S50: on its way while an area opens or closes
	var r := _radius(n)
	var ink := Color(Palette.INK, a)
	var waiting: bool = n.get("waiting", 0) > 0
	if n.get("ghost", false):
		# Stage S13.5: a policy whose bill to introduce waits: a dashed outline on paper, its
		# pictogram faint, the setting proposed on the gauge and the waiting mark.
		_node_layer.draw_circle(c, r, Color(Palette.WAITING.lerp(Palette.PAPER, 0.75), 0.85 * a), true, -1.0, true)
		for k in 16:
			_node_layer.draw_arc(c, r, TAU * k / 16.0, TAU * (k + 0.55) / 16.0, 6, ink, maxf(2.0, 2.0 * _unit), true)
		_icon(n["icon"], c, r * 0.6, Color(Palette.INK, 0.45 * a))
		var m := c + Vector2(r * 0.72, -r * 0.72)
		_node_layer.draw_circle(m, 6.0 * _unit, Color(Palette.WAITING, a), true, -1.0, true)
		_node_layer.draw_arc(m, 6.0 * _unit, 0, TAU, 16, ink, 1.5, true)
		return
	_node_layer.draw_circle(c, r, Color(Palette.CARD, a) if not waiting else Color(Palette.WAITING.lerp(Palette.CARD, 0.55), a), true, -1.0, true)
	_node_layer.draw_arc(c, r, 0, TAU, 48, ink, maxf(2.0, 2.0 * _unit), true)
	if n["key"] == selected:
		_selected_ring(c, r, a)
	_icon(n["icon"], c, r * 0.6, ink)
	# The gauge: where the setting sits in its range, round the outside from the lower left.
	var gr := r + GAUGE_OFFSET * _unit
	var from := PI * 0.75
	var sweep := PI * 1.5
	_node_layer.draw_arc(c, gr, from, from + sweep, 40, Color(Palette.INK, 0.2 * a), GAUGE_WIDTH * _unit, true)
	var f: float = n["fraction"]
	if f >= 0.0:
		_node_layer.draw_arc(c, gr, from, from + sweep * maxf(f, 0.02), 40, Color(Palette.BLUE, a), GAUGE_WIDTH * _unit, true)
	# Stage S30.3: a law that stands away from where the game began wears a short ink tick across
	# its gauge at that place, so its distance from it shows. A law at its start shows nothing more.
	var sf := float(n.get("start_fraction", -1.0))
	if sf >= 0.0 and not (n.get("away", {}) as Dictionary).is_empty():
		var at := from + sweep * sf
		var way := Vector2(cos(at), sin(at))
		var half := (GAUGE_WIDTH * 0.5 + 3.0) * _unit
		_node_layer.draw_line(c + way * (gr - half), c + way * (gr + half), Color(Palette.INK, a), maxf(2.0, 2.0 * _unit), true)
	_taboo_line(n, c, gr, from, sweep, a)
	var pf: float = n["pending"]
	if pf >= 0.0:
		var angle := from + sweep * pf
		var dir := Vector2(cos(angle), sin(angle))
		_node_layer.draw_line(c + dir * (gr - 6.0 * _unit), c + dir * (gr + 6.0 * _unit), Color(Palette.PENDING, a), 4.0 * _unit)
	if waiting:
		# A change waiting: a yellow mark with an ink edge at the top right.
		var m := c + Vector2(r * 0.72, -r * 0.72)
		_node_layer.draw_circle(m, 6.0 * _unit, Color(Palette.WAITING, a), true, -1.0, true)
		_node_layer.draw_arc(m, 6.0 * _unit, 0, TAU, 16, ink, 1.5, true)
	_taboo_mark(n, c, r, a)


## Stage S49.7: a National Taboo's mark at the node's top left (the waiting mark is at its top right).
func _taboo_mark(n: Dictionary, c: Vector2, r: float, a: float) -> void:
	if not taboo.has(n["key"]):
		return
	Taboo.draw_mark(_node_layer, c + Vector2(-r * 0.72, -r * 0.72), 7.0 * _unit, bool(taboo[n["key"]].get("broken", false)), a)


## Stage S49.7: a short tick in the taboo's red across a policy's gauge where its line falls.
func _taboo_line(n: Dictionary, c: Vector2, gr: float, from: float, sweep: float, a: float) -> void:
	var line := float((taboo.get(n["key"], {}) as Dictionary).get("line", -1.0))
	if line < 0.0:
		return
	var way := Vector2(cos(from + sweep * line), sin(from + sweep * line))
	var half := (GAUGE_WIDTH * 0.5 + 3.0) * _unit
	_node_layer.draw_line(c + way * (gr - half), c + way * (gr + half), Color(Taboo.COLOUR, a), maxf(3.0, 3.0 * _unit), true)


## The ring round the node whose popup is open: yellow between two ink hairlines. Stage S31:
## yellow alone is 1.3 to 1 on the ground, so it always has an ink edge.
func _selected_ring(c: Vector2, r: float, a: float) -> void:
	_node_layer.draw_arc(c, r + 3.0 * _unit, 0, TAU, 48, Color(Palette.WAITING, a), 3.0 * _unit, true)
	_node_layer.draw_arc(c, r + 5.0 * _unit, 0, TAU, 48, Color(Palette.INK, a), maxf(1.0, _unit), true)
	_node_layer.draw_arc(c, r + 1.0 * _unit, 0, TAU, 48, Color(Palette.INK, a), maxf(1.0, _unit), true)


## An indicator: a ring on paper, its pictogram inside. Stage S14.1: the ring is green for a
## good thing, red for a bad thing, blue for the rest. Stage S20: or, with `rings_plain`, one
## neutral ink for all.
func _draw_indicator(n: Dictionary, a: float) -> void:
	var c: Vector2 = n["pos"]
	var r := _radius(n)
	_node_layer.draw_circle(c, r, Color(Palette.PAPER.lerp(Palette.CARD, 0.6), a), true, -1.0, true)
	var band := maxf(3.0, r * 0.22)
	var state := str(n.get("state", "steady"))
	var ring := Palette.LINE if rings_plain else state_colour(state)
	if ring_broken(state, rings_plain):
		# Stage S24: a statistic of which less is better (a bad thing: crime, poverty) wears its
		# ring broken, so that it is told from one of which more is better by shape as well as
		# by red and green, which one man in twelve sees poorly. The plain rings say no kind.
		_broken_ring(c, r - band / 2.0, band, Color(ring, a))
	else:
		_node_layer.draw_arc(c, r - band / 2.0, 0, TAU, 48, Color(ring, a), band, true)
	if pledged.has(n["key"]):
		Pledges.draw_mark(_node_layer, c, r, _unit, a)
	if n["key"] == selected:
		_selected_ring(c, r, a)
	_icon(n["icon"], c, r * 0.5, Color(Palette.INK, a))
	_badge(n, c, r, a)
	_taboo_mark(n, c, r, a)


## Stage S26: whether a statistic's ring is drawn broken: where less is better (its state
## "worse", by its `better`), unless the rings are plain. For the drawing and the checks.
static func ring_broken(state: String, plain := false) -> bool:
	return not plain and state == "worse"


## Stage S24: a ring drawn as dashes with short gaps between them, each dash about five times
## as long as the band is broad, never fewer than six, the first centred at the top.
## Stage S25: gaps at least one and a half times the band, measured on its inner edge where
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
		_node_layer.draw_arc(c, radius, mid - (step - gap) / 2.0, mid + (step - gap) / 2.0, 8, colour, band, true)


## Stage S14.1: a group as its arc of the ring: a white tile with a thin grey edge (stage S31),
## its pictogram in the middle; just outside it, its approval arc: a faint track the arc's
## length, filled from its start in proportion to approval: green (BETTER) from the scenario's
## good mark, slate blue (MIXED) between, red (WORSE) under the floor, drawn hollow; pale grey
## (NO_FIGURE) along its length where there is no figure.
func _draw_group(n: Dictionary, a: float) -> void:
	if not n.has("band_poly"):
		return
	var poly: PackedVector2Array = n["band_poly"]
	var lit: bool = n["key"] == hover or n["key"] == selected
	_node_layer.draw_colored_polygon(poly, Color(Palette.CARD if not lit else Palette.HOVER, a))
	var edge := poly.duplicate()
	edge.append(poly[0])
	if n["key"] == selected:
		# Stage S17.1: yellow under the ink edge, not in place of it.
		_node_layer.draw_polyline(edge, Color(Palette.WAITING, a), 6.0 * _unit, true)
		_node_layer.draw_polyline(edge, Color(Palette.INK, a), maxf(1.5, 1.5 * _unit), true)
	else:
		# Stage S31: the wheel is the busiest part of the board: its tiles' edges are a rule.
		_node_layer.draw_polyline(edge, Color(Palette.RULE, a), maxf(1.0, _unit), true)
	if n["key"] == selected:
		pass
	elif n["key"] == hover:
		_node_layer.draw_polyline(edge, Color(Palette.INK, a), 2.5 * _unit, true)
	var half := minf(_group_band * 0.36, float(n["seg_len"]) * 0.4)
	_icon(n["icon"], n["pos"], half, Color(Palette.INK, a))
	var track: PackedVector2Array = n["track"]
	var state := str(n.get("state", "none"))
	var width := ARC_WIDTH * _unit
	# Stage S17.1: what is filled is edged in ink, so how far a gauge has filled shows against
	# its light track and the paper. Stage S24: a gauge with no figure is pale grey inside an ink
	# edge a pixel and a half each side: the grey alone is under 3 to 1 on the paper (against the
	# ink it is well over; tests/contrast_check.gd holds it). Stage S31: a solid gauge's ink edge
	# is a pixel each side (below).
	var key_line := width + 2.0 * maxf(1.5, 1.5 * _unit)
	if state == "none":
		_node_layer.draw_polyline(track, Color(Palette.INK, a), key_line, true)
		_node_layer.draw_polyline(track, Color(Palette.NO_FIGURE, a), width, true)
		return
	_node_layer.draw_polyline(track, Color(Palette.INK, 0.08 * a), width, true)  # stage S31: a lighter empty track
	# Stage S14.4: a gauge from nought to APPROVAL_FULL, so 20% and 45% read apart at a glance.
	var f := clampf(shown_fraction(n) / APPROVAL_FULL, 0.0, 1.0)  # stage S32: as it moves
	if f > 0.0:
		var upto := maxi(2, int(roundf((track.size() - 1) * f)) + 1)
		var filled := track.slice(0, upto)
		if gauge_hollow(state):
			# Stage S26: approval under the scenario's floor is drawn hollow (rule 17: hollow is for
			# the worse; the audit's finding 21: good, mixed and bad were one solid shape in three
			# colours): an edge of its red, as broad as the ink edge round a solid one, with card
			# stock inside. Red stands on the paper at 3 to 1 by itself, so it needs no ink edge.
			_node_layer.draw_polyline(filled, Color(state_colour(state), a), key_line, true)
			# The card inside stops short of both ends, so the red closes round it (an edge open at
			# its ends read as stripes, not as a hollow gauge).
			var inside := _trimmed(filled, gauge_edge(width))
			if inside.size() >= 2:
				_node_layer.draw_polyline(inside, Color(Palette.CARD, a), maxf(1.5, key_line - 2.0 * gauge_edge(width)), true)
		else:
			# Stage S31: the ink edge round a solid gauge is a pixel each side (a pixel and a
			# half before), to lighten the wheel.
			_node_layer.draw_polyline(filled, Color(Palette.INK, a), width + 2.0 * maxf(1.0, _unit), true)
			_node_layer.draw_polyline(filled, Color(state_colour(state), a), width, true)


## Stage S26: a line with `cut` px taken off each end (empty when it is shorter than that).
static func _trimmed(line: PackedVector2Array, cut: float) -> PackedVector2Array:
	var total := 0.0
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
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


## Stage S26: whether a group's gauge is drawn hollow: its approval is under the floor ("bad").
## For the drawing and the checks (contrast.gd `sign_faults`).
static func gauge_hollow(state: String) -> bool:
	return state == "bad"


## Stage S26: the red edge of a hollow gauge, for a gauge `width` across: a third of it each side
## and at least 2.5 px, so the card inside is a third.
static func gauge_edge(width: float) -> float:
	return maxf(2.5, width / 3.0 + 1.0)


## A node's rise or fall last month: a solid triangle on a small round badge at its upper
## right, green or red where the board says which way is better, ink where it does not.
## Stage S24: a move for the worse is a hollow badge, a ring of red round a red triangle on card
## stock, so that it is told from one for the better (solid) by shape as well as colour. The
## triangle says which way it moved; the shape, as the colour, whether that is good.
## Stage S26: the badge is the top bar's arrow (Palette.draw_arrow), so one mark means one thing in
## both places (the audit's finding 3: the solid badge had its triangle knocked out in paper and
## read as the hollow arrow, "worse", on every move for the better): a solid triangle for the
## better, its outline for the worse, a solid ink one for neither, in the fill of its kind (rule
## 13), on a small disc of card stock that keeps it clear of the ring it sits on. With `rings =
## "plain"` it is drawn the same: it carries the verdict there alone.
## Stage S27: the colour-blind reader could not tell the three apart on the board at their true size
## (S27.1, finding 10: "about 6 pixels wide"): the disc had a radius of 7 px on every node
## at 1366x768, 1440x900 and 1920x1080 alike, its arrow 9.5 by 8.3 px, and the hollow arrow's
## 1.5 px outline left a hole a pixel or so across, so it read as solid. The disc is now at least
## BADGE_LEAST, the arrow broader (Palette.arrow_points) and its outline 2 px, so the hole is half
## the arrow; and neither is a plain arrow, not a solid one in ink (Palette.arrow_kind). The disc
## stands a little further out on a small node, so it covers its ring's edge, not its pictogram.
func _badge(n: Dictionary, c: Vector2, r: float, a: float) -> void:
	var trend: int = n["trend"]
	# Stage S32: a badge that comes, turns or goes as a month turns grows in or shrinks away.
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
	m = m.floor() + Vector2(0.5, 0.5)  # stage S44: on a pixel's middle, as its arrow's tip is (an odd width)
	_node_layer.draw_circle(m, s, Color(Palette.CARD, a), true, -1.0, true)
	# Moved a little the way it points, so the triangle, heavier at its base, sits in the middle
	# of the disc.
	Palette.draw_arrow(_node_layer, m - Vector2(0, s * 0.08 * trend), s * BADGE_ARROW, trend, badge_tone(str(n["better"]), trend), a)


## Stage S42: the square a statistic's trend arrow is drawn in at rest (as `_badge` draws it): for
## the checks.
func badge_arrow_rect(n: Dictionary) -> Rect2:
	var r := float(n["r"])
	var s := badge_radius(r)
	var m := ((n["pos"] as Vector2) + (n.get("badge_at", badge_offset(r)) as Vector2)).floor() + Vector2(0.5, 0.5)
	return Palette.arrow_box(m - Vector2(0, s * 0.08 * int(n.get("trend", 0))), s * BADGE_ARROW)


## Stage S26: the badge's disc, and the arrow's size in it (its corners stay inside the disc).
## Stage S27: 1.62, was 1.7: the broader arrow's corners stay inside the disc.
## Stage S44: 1.45: the sharp triangle, 11 px across on the smallest disc (20 px), stands clear
## of the disc's edge.
const BADGE_ARROW := 1.45
## Stage S27: the least radius of the badge's disc: its arrow is then 16 px, 14.6 by 12.6 px drawn,
## and a hollow one's hole 7.6 by 6.6 px inside a 2 px outline, which reads as hollow at a glance.
## Stage S44: the arrow on it is now 11 by 10 px, its outline 1.5 px.
const BADGE_LEAST := 10.0


static func badge_radius(r: float) -> float:
	return maxf(BADGE_LEAST, r * 0.32)


## Stage S27: where the badge's disc stands from its node's middle: at the upper right, on the
## ring's edge (half a disc's radius beyond it at the least, so a small node's pictogram shows).
static func badge_offset(r: float) -> Vector2:
	var out := maxf(r * 1.05, r + badge_radius(r) * 0.35)
	return Vector2(1.0, -1.0) * out / sqrt(2.0)


## Stage S27: the badge's disc on the board, [centre, radius], for a node that wears one (for the
## checks: it stands clear of every name and every other node).
func badge_disc(n: Dictionary) -> Array:
	return [(n["pos"] as Vector2) + n.get("badge_at", badge_offset(float(n["r"]))), badge_radius(float(n["r"]))]


## Stage S27: where each statistic's badge stands, once the names are placed: at the upper right
## of its node where its arrow lies clear of every name and its disc of every other node; else
## the first way round that is (never the upper left, where a situation's flag stands); else the
## upper right. The badge is larger now, and at the upper right it stood on its own name's
## letters (Gilt yield's, Bank Rate's at 1366x768). Kept for every statistic, since which of them
## wear one changes by the month and the board is not laid out again for it. A name may still lie
## on the edge of a badge's disc (drawn over it, edged in paper), not on its arrow.
func _place_badges() -> void:
	var names: Array = []
	for key in order:
		if nodes[key].get("rest", false):
			names.append((nodes[key]["label_rect"] as Rect2).grow(1.0))
	for key in order:
		var n: Dictionary = nodes[key]
		if n["kind"] != "indicator":
			continue
		n.erase("badge_at")
		var r := float(n["r"])
		var out := badge_offset(r).length()
		for degrees in BADGE_WAYS:
			n["badge_at"] = Vector2.RIGHT.rotated(deg_to_rad(degrees)) * out
			var box := badge_arrow_box(n)
			var disc := badge_disc(n)
			if names.any(func(rect): return (rect as Rect2).intersects(box)):
				continue
			if Array(order).any(func(k): return k != key and nodes[k]["kind"] in ["policy", "indicator"] \
					and (nodes[k]["pos"] as Vector2).distance_to(disc[0]) < float(nodes[k]["r"]) + float(disc[1])):
				continue
			if _ring_touches(Rect2((disc[0] as Vector2) - Vector2.ONE * float(disc[1]), Vector2.ONE * float(disc[1]) * 2.0)):
				continue
			break
		if not n.has("badge_at") or badge_clash(n) != "":
			n["badge_at"] = badge_offset(r)


## Stage S27: the ways round a node its badge is tried, in degrees from the right, the upper
## right first (the board's y runs down); the upper left is a situation's flag's.
const BADGE_WAYS := [-45.0, -25.0, -65.0, -5.0, 15.0, 35.0, 55.0, 80.0, 105.0, 180.0, 160.0, 200.0]


## Stage S27: what the badge of a statistic lies on ("" when nothing): a name at rest, by its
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


## Stage S27: the box the badge's arrow takes, either way it points, with a pixel round it.
func badge_arrow_box(n: Dictionary) -> Rect2:
	var disc := badge_disc(n)
	var arrow := float(disc[1]) * BADGE_ARROW
	var half := Vector2(arrow * 0.45, arrow * 0.39 + float(disc[1]) * 0.08) + Vector2.ONE
	return Rect2((disc[0] as Vector2) - half, half * 2.0)


## Stage S26: the verdict a statistic's badge carries: "good", "bad" or "neither" (no way is better,
## or it did not move). For the drawing and the checks (contrast.gd `sign_faults`).
static func badge_tone(better: String, trend: int) -> String:
	if better == "" or trend == 0:
		return "neither"
	return "bad" if (trend > 0) != (better == "high") else "good"


func _draw_centre(n: Dictionary) -> void:
	var c: Vector2 = n["pos"]
	var r: float = n["r"] * (1.0 + 0.03 * _lift.get("centre", 0.0))
	_node_layer.draw_circle(c, r, Palette.CARD, true, -1.0, true)
	_node_layer.draw_arc(c, r, 0, TAU, 72, Palette.INK, 2.0 * _unit, true)  # stage S31: one ring, no hard shadow
	_draw_term_rim(c, r)
	var display := Palette.display(500)
	var caps := Palette.display(600, 2)
	var body := Palette.text(500)
	var soon_line: bool = centre.get("election_soon", false)
	# Stage S32: the change, the election and the seats are set at one size: the seats line, the
	# widest, sets it where the disc is too small for it at the usual size.
	var small := int(maxf(14.0, r * 0.13))
	var seats_w := _centre_w(body, str(centre.get("seats", "")), small, str(centre.get("seats_tone", "neither")))
	if seats_w > SEATS_ROOM * (r - 14.0 * _unit):
		small = maxi(12, int(small * SEATS_ROOM * (r - 14.0 * _unit) / seats_w))
	# Stage S32: approval and the election only (the top bar keeps political capital). Approval is
	# the largest figure on the screen, then its change, then the election.
	var lines: Array = [
		[caps, centre.get("title", "APPROVAL"), int(maxf(13.0, r * 0.11)), Palette.MUTED],
		[display, shown_figure(), int(r * CENTRE_FIGURE), Palette.INK],
		[body, centre.get("change", ""), small, str(centre.get("change_tone", "nothing"))],
		[Palette.text(700) if soon_line else body, centre.get("election", ""), small,
			"soon" if soon_line else Palette.INK] + ([SOON_GAP] if soon_line else []),
		# Stage S32: the goal: the seats the government would win now against the seats to win.
		[body, shown_seats(), small, str(centre.get("seats_tone", "neither"))],
	]
	# Stage S25: a line's colour, or a verdict's word (the change, the capital), which is drawn with
	# its mark before it (Palette.draw_verdict). A verdict's line set on two keeps the mark on the
	# part that says it only, the other in the verdict's ink: one mark for one verdict.
	# Stage S14.1: a line too wide for a small medallion even at 12 pixels goes on two.
	var fitted: Array = []
	for k in lines.size():
		var line: Array = lines[k]
		var words := str(line[1])
		# Stage S21: the figure is never broken ("Cr" over "38.96bn"): it is set smaller, to the
		# medallion's width inside its inner ring, so the lines round it are spaced for that size.
		if k == 1:
			var across := 2.0 * (r - 14.0 * _unit) * 0.94
			var wide := _text_w(line[0], words, int(line[2]))
			if wide > across:
				line = [line[0], words, maxi(12, int(line[2] * across / wide)), line[3]]
			fitted.append(line + [FIGURE_GAP])  # stage S32: a little air between the figure and its change
			continue
		if words != shown_seats() and words.contains(" ") and _text_w(line[0], words, maxi(12, int(line[2] * 0.85))) > r * 1.35:
			# Stage S17.1: a line in two parts goes on two lines at its point, which goes ("Capital
			# 47.0 ·" was left with it hanging).
			var point := words.find(" · ")
			if point >= 0:
				# Stage S25: the mark on the part that says the verdict ("9.5 short"), after the point.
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
	lines = fitted
	var leading := 1.18 if lines.size() <= 5 else 1.08  # a split line: closer set, to stay inside
	var total := 0.0
	for line in lines:
		if str(line[1]) != "":
			total += line[2] * (leading + (line[4] if line.size() > 4 else 0.0) + (SOON_GAP if str(line[3]) == "soon" else 0.0))
	# Stage S32: set a little above the middle, where the disc is wider for the lower lines.
	var y := c.y - total / 2.0 - r * CENTRE_LIFT
	for line in lines:
		if str(line[1]) == "":
			continue
		var f: Font = line[0]
		var size_px: int = line[2]
		var tone := str(line[3]) if line[3] is String else ""
		var soon := tone == "soon"  # stage S32: the election is held by the next month run
		if soon:
			tone = ""
			y += size_px * SOON_GAP
		var w := _centre_w(f, str(line[1]), size_px, tone)
		# Stage S13.4: a line too wide for the medallion is set smaller; stage S14.1: as wide
		# as the medallion is where the line stands, and never under 12 pixels.
		var dy := absf(y + size_px * 0.6 - c.y)
		var room := 2.0 * sqrt(maxf(pow(r - 14.0 * _unit, 2.0) - dy * dy, 1.0))  # inside the inner ring, with a margin
		if w > room:
			size_px = maxi(12, int(size_px * room / w))
			w = _centre_w(f, str(line[1]), size_px, tone)
		y += size_px * leading
		if soon:
			# Stage S32: on the yellow that means something waits for the player, edged in ink.
			var box := Rect2(c.x - w / 2.0 - 8.0, y - size_px * 1.08, w + 16.0, size_px * 1.3)
			_node_layer.draw_rect(box, Palette.WAITING)
			_node_layer.draw_rect(box, Palette.INK, false, maxf(1.0, 1.5 * _unit))
			_draw_text(_node_layer, f, Vector2(c.x - w / 2.0, y - size_px * 0.22), str(line[1]), size_px, Palette.INK)
		elif tone != "":
			# Stage S25: the mark and the words centred together, the mark before the words.
			var mark := Palette.mark_room(size_px) if Palette.mark_kind(tone) != "" else 0.0
			Palette.draw_verdict(_node_layer, f, Vector2(c.x - w / 2.0 + mark, y - size_px * 0.22), str(line[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tone)
		else:
			_draw_text(_node_layer, f, Vector2(c.x - w / 2.0, y - size_px * 0.22), str(line[1]), size_px, line[3])
		if line.size() > 4:
			y += size_px * float(line[4])


## Stage S32: the approval figure's size against the centre's radius (0.4 with capital beside it),
## and the space under it, as a part of its size.
const CENTRE_FIGURE := 0.46
const FIGURE_GAP := 0.12
## Stage S32: the room either side of the election line on its yellow, as a part of its size.
const SOON_GAP := 0.3
## Stage S32: how far above the middle the centre's lines are set, as a part of its radius.
const CENTRE_LIFT := 0.05
## Stage S32: the width the seats line may take, as a part of the disc's inner radius.
const SEATS_ROOM := 1.6


## Stage S32: how much of the term has passed: the inside of the centre's rim fills in the main colour
## from the top, round as the months go, over a faint track. Nothing is drawn out of office.
func _draw_term_rim(c: Vector2, r: float) -> void:
	var gone := shown_rim()
	if gone < 0.0:
		return
	var width := maxf(3.0, 4.0 * _unit)
	var at := r - _unit - width / 2.0
	_node_layer.draw_arc(c, at, 0, TAU, 72, Color(Palette.INK, 0.08), width, true)
	if gone > 0.0:
		_node_layer.draw_arc(c, at, -PI / 2.0, -PI / 2.0 + TAU * gone, maxi(4, int(72 * gone)), Palette.MAIN, width, true)


## Stage S25: a centre line's width, with its verdict's mark where it wears one.
func _centre_w(f: Font, words: String, size_px: int, tone: String) -> float:
	return _text_w(f, words, size_px) + (Palette.mark_room(size_px) if Palette.mark_kind(tone) != "" else 0.0)


## Stage S25: a centre line's colour: a verdict's ink for its word, without its mark.
static func _ink(line_tone: Variant) -> Color:
	return Palette.VERDICT_INK.get(line_tone, Palette.INK) if line_tone is String else line_tone


func _draw_label(n: Dictionary) -> void:
	if n["kind"] == "centre" or name_rect(n).size == Vector2.ZERO:
		return
	var key: String = n["key"]
	# Stage S16.1: the tag (value, change) for the node under the pointer only; a node whose
	# popup is open keeps its plain label, never a tag half hidden by the popup.
	# Stage S50: a policy in an open area has its name beside it already, and no tag.
	var focus := hover if not _open_set.has(key) else ""
	# Stage S14.1: a group linked to the node pointed at is lit on its arc; its name shows only
	# at rest or when pointed at itself, never over a neighbour's.
	# Stage S50: a policy with no name at rest shows it when pointed at, lit or open, not when linked.
	var quiet: bool = (n["label_rect"] as Rect2).size == Vector2.ZERO
	# Stage S50.1: a statistic whose name gave way shows it under the keys too, and in its area open.
	var shown: bool = n.get("rest", false) or key == hover or key == selected or key == lit \
		or (_hidden.has(key) and (key == key_lit or open_area == str(n.get("area", "")) or _open_lit.has(key))) \
		or (_linked.has(key) and n["kind"] != "group" and not quiet) or (searching and matches.has(key) and matches.size() <= 6)
	if not shown:
		return
	var a := _alpha(key) * (_card_alpha if _open_set.has(key) else 1.0)
	# Stage S19: a name set away from its node is joined to it: a hairline in muted ink, from
	# the node's edge (where it is now: a node may be gliding to a new place) to the name.
	var leader: PackedVector2Array = n.get("leader", PackedVector2Array())
	if leader.size() == 2:
		var from: Vector2 = n["pos"] + (leader[1] - n["pos"]).normalized() * (node_reach(n) + _unit)
		_node_layer.draw_line(from, leader[1], Color(Palette.MUTED, a), maxf(1.0, 1.2 * _unit), true)
	var frame := _label_frame(n, key == focus)
	var lines: PackedStringArray = frame["lines"]
	var body: Font = frame["body"]
	var centre_at: Vector2 = frame["centre"]
	var y: float = frame["y"]
	var figure := shown_value(n) if frame["figured"] and key != focus else ""  # stage S32: counted as it moves
	var fpx := figure_size(n)
	if key == focus:
		# The focused node's label sits on a tag of card stock, with its value under it.
		var box: Rect2 = frame["box"]
		var h: float = frame["h"]
		var dsize: int = frame["dsize"]
		var tone: String = frame["tone"]
		var after: String = frame["after"]
		_node_layer.draw_rect(box, Palette.CARD)
		_node_layer.draw_rect(box, Palette.INK, false, 1.0)  # stage S31: a hairline, no hard shadow
		if str(frame["detail"]) != "" or after != "":
			# Stage S27: the figure in muted ink, then its change with its verdict's mark and colour
			# (Palette.draw_verdict), as every other change in the game is: "Unemployment 4.7%
			# +0.04 pts" had no mark, and the colour-blind reader could not tell it was bad.
			var x: float = centre_at.x - float(frame["dw"]) / 2.0
			var base_y := y + h + dsize * 0.95
			var lead := tag_lead(n)
			_draw_text(_node_layer, body, Vector2(x, base_y), lead, dsize, Palette.MUTED)
			x += _text_w(body, lead, dsize)
			var change := str(n.get("change", "")) if lead != "" else ""
			if change != "":
				x += _text_w(body, "  ", dsize)
				x += Palette.mark_room(dsize) if Palette.mark_kind(tone) != "" else 0.0
				Palette.draw_verdict(_node_layer, body, Vector2(x, base_y), change, HORIZONTAL_ALIGNMENT_LEFT, -1, dsize, tone)
				x += _text_w(body, change, dsize)
			if after != "":
				_draw_text(_node_layer, body, Vector2(x, base_y), after, dsize, Palette.MUTED)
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
			# Stage S31: the halo stays whole when the name fades, so no link crosses faded words.
			_draw_text(_node_layer, f, at, item[0], px, Color(Palette.PAPER, 0.9), 8)
		_draw_text(_node_layer, f, at, item[0], px, Color(item[2], a))


## Stage S27: where a node's name and, when it is pointed at (`focused`), its tag stand: the name's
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
	# Stage S27: words after the change, in muted ink. Stage S31: none while the effects table comes
	# in ("measuring its effects…" was read as the game being stuck): the name and the detail only.
	var after := ""
	# Stage S14.4: a group's name alone at rest; its approval and change when pointed at.
	# Stage S20: a statistic of the largest size has its figure under its name, small and in
	# muted ink, in room kept for it in its name's box (the tag says it when pointed at). The
	# words stand against the side of the box nearest the node, so the room kept for a wider
	# figure never shows as a gap between a name and its node.
	var figured: bool = n.get("figured", false) and str(n.get("value", "")) != ""
	var fpx := figure_size(n)
	var h := lines.size() * (size_px + 2.0)
	var y := centre_at.y - (h + (fpx + 2.0 if figured else 0.0)) / 2.0
	var block := 0.0
	for line in lines:
		block = maxf(block, _text_w(font, line, size_px))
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
	var w := 0.0
	for line in lines:
		w = maxf(w, _text_w(font, line, size_px))
	var dsize := maxi(12, int(size_px * 0.95))
	var tone := tag_tone(n)
	var dw := _tag_line_w(body, n, dsize, tone) + (_text_w(body, after, dsize) if after != "" else 0.0)
	if detail != "" or after != "":
		w = maxf(w, dw)
	var box := Rect2(centre_at.x - w / 2.0 - 8.0, y - 5.0, w + 16.0, h + (dsize + 4.0 if detail != "" or after != "" else 0.0) + 10.0)
	# Kept on the board.
	box.position = box.position.clamp(Vector2(4, 4), (size - box.size - Vector2(4, 4)).max(Vector2(4, 4)))
	box = _tag_clear(box, n)  # stage S25; stage S27: and clear of the lit neighbours' names
	var shift := box.position - Vector2(centre_at.x - w / 2.0 - 8.0, y - 5.0)
	out["centre"] = centre_at + shift
	out["y"] = y + shift.y
	out.merge({"box": box, "dsize": dsize, "tone": tone, "dw": dw}, true)
	return out


## Stage S27: for the checks: the box of the tag of the node pointed at (an empty one when none).
func tag_box() -> Rect2:
	if hover == "" or not nodes.has(hover) or nodes[hover]["kind"] == "centre" or name_rect(nodes[hover]).size == Vector2.ZERO or _open_set.has(hover):
		return Rect2()
	return _label_frame(nodes[hover], true)["box"]


## The line under a node's name on its tag when pointed at: its figure and last month's change.
## Stage S20: a group's figure says which of its two figures it is (Parliament's table gives a
## group its share of adults and its approval; the arc, and so the tag, is the approval).
static func tag_detail(n: Dictionary) -> String:
	var value := tag_lead(n)
	if value == "":
		return ""
	return value + (("  " + str(n["change"])) if str(n.get("change", "")) != "" else "")


## Stage S27: the tag's figure, before its change.
static func tag_lead(n: Dictionary) -> String:
	var value := str(n.get("value", ""))
	if value != "" and n["kind"] == "group":
		value = group_word + " " + value  # stage S26: "Coalition" where more than one party governs
	return value


## Stage S27: the verdict the tag's change carries, as the badge's: "good", "bad" or "neither" for a
## move, "nothing" (muted, no mark) when there is none ("awaiting the first month's figures").
static func tag_tone(n: Dictionary) -> String:
	var trend := int(n.get("trend", 0))
	if trend == 0 or not n["kind"] in ["indicator", "group"]:
		return "nothing"
	return badge_tone(str(n.get("better", "")), trend)


## Stage S27: the width of the tag's line of figures, its change's mark included.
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


## Stage S25: a lit node's tag (its name over its figure) never lies over the node and the ring
## round it, for the pointer and the keys alike: the tag is taller than the name it stands for,
## and at 1366x768 Income tax's covered its own node and half the keyboard's ring. It moves
## away from the node, the way its name lies from it, until it is clear (else the first way
## round that is), and stays on the board. A group's tag stands off its ring already.
## Stage S27: nor over the names of the nodes its links run to, which are the names the player is
## reading at that moment ("GDP £2.90tn" lay over "Public investment": S27.1, finding 12), nor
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
			if own and _covers(moved, at, reach):
				continue
			if not own and _ring_touches(moved) and not in_ring:
				continue
			var cost := 0.0
			for r in names:
				var o := (r as Rect2).intersection(moved)
				cost += o.get_area()
			for d in discs:
				if _covers(moved, d[0], d[1]):
					cost += 0.5 * float(d[1]) * float(d[1])
			if cost <= 0.0:
				_tag_memo = memo
				_tag_placed = moved
				return moved
			cost += step * k * 0.5  # nearer is better, where nothing is clear
			if cost < least:
				least = cost
				best = moved
	if own and _covers(best, at, reach):
		best = box
	_tag_memo = memo
	_tag_placed = best
	return best


## Stage S27: how far a lit node's tag may move from where its name lies (at a unit of 1).
const TAG_ROOM := 120.0
var _tag_memo := []
var _tag_placed := Rect2()


static func _covers(box: Rect2, at: Vector2, reach: float) -> bool:
	var near := Vector2(clampf(at.x, box.position.x, box.end.x), clampf(at.y, box.position.y, box.end.y))
	return near.distance_to(at) < reach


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
			# Stage S32: yellow is only for what waits for the player. Stage S34: in ink, since a green
			# pulse would read as "better".
			_fx_layer.draw_arc(n["pos"], r, 0, TAU, 48, Color(Palette.INK, (1.0 - phase) * 0.6), 2.0 * _unit, true)
