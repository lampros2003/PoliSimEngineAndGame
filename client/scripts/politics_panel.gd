extends PanelContainer
## Politics: the polls, the House of Commons by bloc, the next election. All
## from the scenario's `[play.politics]` table, which names the model's values: voting
## intention, seats and the projection by bloc, which blocs govern, the government's poll
## rating, turnout, the election flag and the months to the next election; and
## the issues voters weigh, each against where it stood at the last election.
## The Parliament sheet, with the House drawn as rows of seats, one dot each.
## The country by group, each group's share, approval and month's change; a row opens the
## group's popup.
## One word for one number: the share of likely voters who back the government is
## "Approval" here as on the top bar.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const CountryMap := preload("res://scripts/country_map.gd")
const Format := preload("res://scripts/format.gd")
const Party := preload("res://scripts/party.gd")
const Bar := preload("res://scripts/bar.gd")  # a change's verdict, as the top bar's
const Taboo := preload("res://scripts/taboo.gd")

## One colour per bloc, in the dimension's order.
## Each at least 3 to 1 against card stock (the gold, the yellow and the grey were
## under it), so a bloc's seats can be told from the sheet they are printed on.
## The colours of Paul Tol's "muted" qualitative scheme (sronpersonalpages.nl/~pault,
## free to use; made to be told apart by readers who do not see red from green), each kept to
## its hue and moved in lightness only as far as it must be: to 3 to 1 on card stock, and so
## that every pair of the nine the UK's blocs use stays apart for normal sight and under
## protanopia and deuteranopia (scripts/contrast.gd `bloc_faults`, which states the distances).
## The old set had the Liberal and Scottish nationalist blocs a gold and a mustard (18.7 apart
## for normal sight, 4.2 for a protanope), and the brick and sage that mean bad and good.
## By bloc, as Tol names his colours and what was done to each:
##   Centre-left           rose    #CC6677, darkened to #C25E6F
##   Centre-right          indigo  #332288, as given
##   Liberal               sand    #DDCC77, darkened to #978A38 (Tol's light sand is 1.6 to 1)
##   Populist right        teal    #44AA99, darkened to #2F9888
##   Green                 green   #117733, as given (a blue-green, not the game's good green)
##   Scottish nationalist  cyan    #88CCEE, darkened to #4A91B1
##   Welsh nationalist     wine    #882255, darkened to #74274B
##   Northern Ireland      purple  #AA4499, darkened to #9C368C
##   Others                pale grey #DDDDDD, darkened to #2C2C2C
##   (a tenth bloc)        olive   #999933, darkened to #8D8D27
## Tol lists them indigo, cyan, teal, green, olive, sand, rose, wine, purple, and sets no order
## for them; here each goes to the bloc it suits: the blocs that most often govern (the first
## two) take colours far from good, bad and the waiting yellow (rose and wine are not brick and the game's
## red, nor Tol's green its sage), and the two yellows of the old set are now a sand and a
## blue. Tol's olive, which at 3 to 1 is sand again, is the tenth, which no scenario's bloc uses.
## The same nine hues again, each at a new lightness and depth of colour, its hue
## kept. The third reading's colour-blind reader could not tell Liberal's seats from Green's,
## Centre-left's from Populist right's, or Welsh nationalist's from Others' (15.3, 12.1 and 13.6
## apart for a protanope: enough for patches, not for dots a few pixels across). A search over
## each hue's lightness and depth (scratchpad s27/lotZ/colour) holds every pair of the nine 21
## apart for a protanope and a deuteranope and 25 for ordinary sight, each 3 to 1 on card stock,
## and no nearer the game's green, red and yellow than before (Green, once 18.5 from the better's
## green and 8.3 for a protanope, is now 23 for every sight). Nine colours dark enough for card
## stock leave a reader without red and green two things to tell them by, lightness and blue
## against yellow: with each hue kept the search found no better than 21, and more (25) asked
## hues turned by up to ten degrees, which the scheme's own would not be. Now:
##   Centre-left           rose    #BD445E      Scottish nationalist  cyan     #046989
##   Centre-right          indigo  #6E50D4      Welsh nationalist     wine     #84044E
##   Liberal               sand    #7D7106      Northern Ireland      purple   #DA5AC5
##   Populist right        teal    #199D8B      Others                grey     #1B1B1B
##   Green                 green   #004217      (a tenth bloc)        olive    #515210
const BLOC_COLOURS := [Color("#bd445e"), Color("#6e50d4"), Color("#7d7106"), Color("#199d8b"), Color("#004217"),
	Color("#046989"), Color("#84044e"), Color("#da5ac5"), Color("#1b1b1b"), Color("#515210")]
## Seats per column of the House.
const SEAT_ROWS := 10
## The room over the House for the rule's words ("326 TO WIN"), and the room its words
## take in all, over the seats and on the one line under them (draw_house's `under`).
const HOUSE_OVER := 18.0
const HOUSE_WORDS := 40.0
## An approval bar's track runs from nought to this, said once at its column's head.
const BAR_FULL := 0.5
## What the issues' percentages measure is said over them, in the scenario's own
## words ([play.politics] `issue_measures` = { issue's label = words }, and `issue_measure`
## for any it does not name). A scenario that gives none gets no heading (the UK's
## words were constants here, keyed on its labels).

## A group's row was pressed: its board key, and where on screen.
signal group_pressed(key: String, origin: Rect2)
## A cause of approval was pressed: the board key of the statistic it follows.
signal cause_pressed(key: String, origin: Rect2)

var fmt: RefCounted
var settings := {}
var _figures: HBoxContainer
## For the checks: the figures shown, by name ("government", "seats", "polls", "turnout"), as
## the words on screen ("polls" is the government's approval). The seats it takes to win are
## marked on the House below.
var figures_shown := {}
var _issues: VBoxContainer  # a head over one row
var _taboos: VBoxContainer  # the National Taboos, each with its figure now
## The taboos shown, label -> figure words (for the checks).
var taboos_shown := {}
## What holds your approval where it stands, the vote's own terms: a head over the
## rows. For the checks: each row as shown, [name, figure].
var _causes: VBoxContainer
var causes_shown: Array = []
## For the checks: what voters weigh beyond the economy, each against the last election, as
## the words on screen, by name.
var issues_shown := {}
## For the checks: each party with a scandal running, by its label, to the months left.
var scandals_shown := {}
var _election: Label
var _bar: Control
var _grid: GridContainer
var _rows: Array = []  # per bloc: {cells: [name, polls, change, seats, projected]}
var _seats := PackedFloat64Array()
var _governing := PackedFloat64Array()
var _groups_fold: Control
## The row of tabs that chooses a section.
var _tabs: HBoxContainer
## The four stances ([play.web] stances), each a scale; and the country by place
## ([play.web] places). For the checks: the stances shown, as {item, value, words, control}.
var stance_rows: Array = []
var _stances: VBoxContainer
var _stances_fold: Control
var _places: GridContainer
var _places_fold: Control
var _place_rows: Array = []
## The country as a map beside the table of places (where the scenario names one:
## [play.web] map), and the place marked out on both: under the pointer on either.
var place_map: Control
## Your party's block under the map, and every party's base groups under the parties.
var party_block: Party.Block
var _bases: GridContainer
var _parties_fold: Control
var party := {}
var place_chosen := -1
## Group key -> {label, row, approval}, for the ends of the stances' scales; and what moved a
## stance last: stance row -> words (set by the screen).
var group_info := {}
var last_moved := {}
var _groups: GridContainer
var _group_rows: Array = []  # {key, row, share, note, cells: [share, bar, approval, change]}
## The scale at the head of each table's column of bars.
var _scales: Array[Control] = []
## The last election night's verdict, [the player's party, its figure, a majority
## or not], for the end of the term; empty before one. The government's verdict
## (the parties in it, "Majority 4" or "Out of office", its colour), as election night says it.
var last_verdict: Array = []
## True while more than one party governs: their total is "Coalition", not "Approval".
var coalition := false
## Set by main the month after an election changed who governs. Backing for the
## government then shows no change ("–" in the tables), since last month's figure was another
## government's.
var new_government := false
## The size a government's verdict ("Majority 4") is set at wherever it stands: at
## the head of Parliament, on election night and at the end of the term, as their figures.
## Its kind of type is "verdict" (Palette.TYPE).
## Election night's plate, a square beside the verdicts; and the width of each of the
## columns of figures in its table of results.
const PLATE_SIDE := 120.0
const RESULT_COLUMN := 56.0
## The caption under a stance's middle: the 2024 settings, from which a stance counts
## (a stance of [play.web] may name its own, `middle`).
const MIDDLE := "2024"


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	# Two columns: the House and the sections on the left; on the right, where the
	# scenario names a map, the country by place, in view whichever section is open.
	var columns := HBoxContainer.new()
	columns.name = "columns"
	columns.add_theme_constant_override("separation", 24)
	add_child(columns)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(box)
	place_map = CountryMap.new()
	place_map.visible = false
	place_map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	place_map.place_entered.connect(_choose_place)
	place_map.place_pressed.connect(func(index: int) -> void:
		_open_fold(_places_fold)
		_choose_place(index))
	columns.add_child(place_map)
	var top := HBoxContainer.new()
	box.add_child(top)
	_election = Label.new()
	_election.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(_election, "lead")  # sizes by kind
	top.add_child(_election)
	# The government's standing as figures, each under its name.
	_figures = HBoxContainer.new()
	_figures.name = "figures"
	_figures.add_theme_constant_override("separation", 32)
	box.add_child(_figures)
	_causes = VBoxContainer.new()
	_causes.name = "approval_causes"
	_causes.add_theme_constant_override("separation", 4)
	_causes.visible = false
	box.add_child(_causes)
	_issues = VBoxContainer.new()
	_issues.name = "issues"
	_issues.add_theme_constant_override("separation", 4)
	_issues.visible = false
	box.add_child(_issues)
	_taboos = VBoxContainer.new()
	_taboos.name = "taboos"
	_taboos.add_theme_constant_override("separation", 4)
	_taboos.visible = false
	box.add_child(_taboos)
	# Your party's block, under the government's figures.
	party_block = Party.Block.new()
	party_block.group_pressed.connect(func(key: String, origin: Rect2) -> void: group_pressed.emit(key, origin))
	box.add_child(party_block)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(600, Palette.em(164))  # 14 more for the rule's words over the House
	_bar.draw.connect(_draw_bar)
	box.add_child(_bar)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 4)
	Palette.rule_rows(_grid)
	# The parties and the groups open one at a time, so the sheet fits the screen.
	# As tabs in one row under the House, so every section's name is in view (as
	# headings stacked one under another, three were below the window's edge at 1366x768).
	_tabs = HBoxContainer.new()
	_tabs.name = "tabs"
	_tabs.add_theme_constant_override("separation", 4)
	_tabs.draw.connect(func() -> void:
		_tabs.draw_line(Vector2(0, _tabs.size.y - 0.5), Vector2(_tabs.size.x, _tabs.size.y - 0.5), Palette.LINE, 1.0))
	box.add_child(_tabs)
	var folds := VBoxContainer.new()
	folds.add_theme_constant_override("separation", 0)
	box.add_child(folds)
	# Under the parties, each one's base groups.
	var parties := VBoxContainer.new()
	parties.name = "parties"
	parties.add_theme_constant_override("separation", 16)
	parties.add_child(_grid)
	_bases = GridContainer.new()
	_bases.name = "bases"
	_bases.columns = 2
	_bases.add_theme_constant_override("h_separation", 16)
	_bases.add_theme_constant_override("v_separation", 4)
	_bases.visible = false
	parties.add_child(_bases)
	_parties_fold = _section("The parties", parties)
	folds.add_child(_parties_fold)
	_stances = VBoxContainer.new()
	_stances.name = "stances"
	_stances.add_theme_constant_override("separation", 12)
	_stances_fold = _section(STANCES_TITLE, _stances)
	_stances_fold.visible = false
	folds.add_child(_stances_fold)
	_groups = GridContainer.new()
	_groups.name = "groups"
	_groups.columns = 5
	_groups.add_theme_constant_override("h_separation", 16)
	_groups.add_theme_constant_override("v_separation", 4)
	Palette.rule_rows(_groups)
	# "The country" is the nation's own line on a chart, and nothing else; these
	# tables are each group's and each place's approval.
	_groups_fold = _section("Approval by group", _groups)
	folds.add_child(_groups_fold)
	_places = GridContainer.new()
	_places.name = "places"
	_places.columns = 5
	_places.add_theme_constant_override("h_separation", 16)
	_places.add_theme_constant_override("v_separation", 4)
	Palette.rule_rows(_places)
	_places.draw.connect(_draw_place_chosen)
	_places.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_choose_place(_place_row_at((event as InputEventMouseMotion).position.y)))
	_places.mouse_exited.connect(func() -> void: _choose_place(-1))
	_places_fold = _section("Approval by place", _places)
	_places_fold.visible = false
	folds.add_child(_places_fold)
	_open_fold(_stances_fold)


## One section of the sheet under its tab. The section is a box as a fold is
## ("fold_" and its name; meta "fold", a callable that shows or hides it; its body second), so
## what opens a fold opens it, and its tab shows while it does. Its first child is the button
## that chooses it, kept out of sight: its tab in the row above is the one the player presses.
func _section(title: String, body: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "fold_" + title.to_lower().replace(" ", "_").replace(",", "")
	box.add_theme_constant_override("separation", 16)
	var chooser := Button.new()
	chooser.visible = false
	chooser.pressed.connect(func() -> void: _open_fold(box))
	box.add_child(chooser)
	box.add_child(body)
	var tab := Button.new()
	tab.name = "tab_" + box.name.trim_prefix("fold_")
	tab.text = title.to_upper()
	tab.theme_type_variation = "Tab"
	tab.toggle_mode = true
	tab.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	tab.pressed.connect(func() -> void: _open_fold(box))
	_tabs.add_child(tab)
	box.visibility_changed.connect(func() -> void:
		tab.visible = box.visible
		# A section that goes leaves its place to the first that shows.
		if not box.visible and body.visible:
			for other in box.get_parent().get_children():
				if other != box and (other as Control).visible and other.has_meta("fold"):
					_open_fold(other)
					break)
	var show := func(on: bool) -> void:
		body.visible = on
		tab.set_pressed_no_signal(on)
		tab.accessibility_name = str(tab.get_meta("title", title)) + (", chosen" if on else "")  # its words and its state, for a reader
	show.call(false)
	box.set_meta("fold", show)
	return box


## `color` is a colour, or a verdict's word ("good", "bad", "neither", "nothing"), which
## Palette.verdict sets with its mark after the alignment.
func _cell(text: String, color: Variant = Palette.TEXT, right := true, kind := "body") -> Label:
	return Palette.cell(text, color, right, kind, 90)


## Shows the panel when the scenario has a [play.politics] table.
func build(play: Dictionary) -> void:
	_bar.custom_minimum_size.y = Palette.em(164)  # the House's words at the size of text now
	settings = play.get("politics", {})
	visible = not settings.is_empty()
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_rows.clear()


## A row per interest group on the board. And the stances and the
## places the scenario's [play.web] gives (`web`). And the map it names, a path
## from the scenario's folder (`folder`).
func build_groups(board: Control, web := {}, folder := "") -> void:
	_build_stances(web.get("stances", []))
	# The stances open first where there are any (the House above shows the
	# parties); else the parties' table.
	if web.get("stances", []).is_empty():
		_open_fold(_parties_fold)
	else:
		_open_fold(_stances_fold)
	_build_places(web.get("places", []))
	_build_map(str(web.get("map", "")), folder, web.get("places", []))
	_build_ring_groups(board)


func _build_ring_groups(board: Control) -> void:
	for child in _groups.get_children():
		_groups.remove_child(child)
		child.queue_free()
	_group_rows.clear()
	var keys: PackedStringArray = board.keys_of("group")
	_groups_fold.visible = not keys.is_empty()
	if keys.is_empty():
		return
	_head_row(_groups)
	group_info.clear()
	for key in keys:
		group_info[key.trim_prefix("group:")] = {"label": str(board.nodes[key]["label"]), "row": str(board.nodes[key]["row"]), "approval": ""}
	for key in keys:
		var node: Dictionary = board.nodes[key]
		var name := Button.new()
		name.name = "group_" + key.trim_prefix("group:")
		name.text = str(node["label"])
		name.theme_type_variation = "LinkRow"
		name.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name.custom_minimum_size = Vector2(Palette.em(190), 0)
		# The group's own pictogram, as its arc of the board's ring wears it and in
		# the board's ink: the ring's pictures and these names teach each other.
		if node.get("icon") is Texture2D:
			name.icon = Palette.sized(node["icon"], 18)
			name.add_theme_constant_override("icon_max_width", 18)
			name.add_theme_constant_override("h_separation", 8)
			for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
				name.add_theme_color_override(state, Palette.INK)
		name.pressed.connect(func() -> void: group_pressed.emit(key, name.get_global_rect()))
		_groups.add_child(name)
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(Palette.em(160), 18)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.draw.connect(func() -> void: _draw_approval(bar))
		var cells := [_cell("–"), bar, _cell("–"), _cell("–", Palette.MUTED)]
		for c in cells:
			_groups.add_child(c)
		_group_rows.append({"key": key, "row": str(node["row"]), "share": str(node.get("share", "")), "note": str(node.get("note", "")),
			"button": name, "cells": cells})


## The head of a table of groups or places. Over the bars, their scale: the track's
## two ends ("0" and "50%"; unmarked, a bar at 36% read as 72%) and the name of the tick that
## crosses every bar. The figures beside the bars are headed "Approval"; the last column holds
## changes and is headed so.
func _head_row(grid: GridContainer) -> void:
	# The scales kept are those still standing in another table. After a game of a model
	# with no table of groups or places, the old scales were freed while still listed; erasing them
	# from the typed list failed with an error, and the list kept them.
	var kept: Array[Control] = []
	kept.assign(_scales.filter(func(c): return is_instance_valid(c) and c.get_parent() != grid and c.get_parent() != null))
	_scales = kept
	# "Share of the electorate", as a group's popup names the same figure.
	for heading in ["", "Share of voters", "scale", "Approval", "Change"]:
		if heading != "scale":
			grid.add_child(_cell(heading, Palette.MUTED, heading != "", "caption"))
			continue
		var scale := Control.new()
		scale.name = "scale"
		scale.custom_minimum_size = Vector2(Palette.em(160), Palette.em(18))
		scale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scale.draw.connect(func() -> void: _draw_scale(scale))
		grid.add_child(scale)
		_scales.append(scale)


## The scale over a column of approval bars: nought at its left end, BAR_FULL at its right (or the
## table's own top, meta "full", where a figure passes it),
## and the tick at the national figure, named.
func _draw_scale(c: Control) -> void:
	var font := Palette.display(600, 1)
	var px := Palette.type_size("caption")  # read with the sheet, it grows with the text
	var w := c.size.x
	var base := c.size.y - 4.0
	var top := float(c.get_meta("full", BAR_FULL))  # as far as the table must reach
	var full := Format.whole_percent(top)
	var full_w := font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var nought_w := font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(font, Vector2(0, base), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)
	c.draw_string(font, Vector2(w - full_w, base), full, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)
	var national := float(c.get_meta("national", -1.0))
	if national < 0.0:
		return
	var x := w * clampf(national / top, 0.0, 1.0)
	c.draw_line(Vector2(x, c.size.y - 8.0), Vector2(x, c.size.y + 2.0), Palette.INK, 2.0)
	var words := "national"
	var words_w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# The tick's name on the side that has room, never over the end's figures ("0" and
	# the scale's top): to the left of the tick where it ends short of the top's figure, else to the
	# right.
	if x - 6.0 - words_w >= nought_w + 8.0 and x - 6.0 <= w - full_w - 8.0:
		c.draw_string(font, Vector2(x - 6.0 - words_w, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)
	elif x + 6.0 + words_w <= w - full_w - 8.0:
		c.draw_string(font, Vector2(x + 6.0, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)


## The stances: each a labelled scale, its ends named with their belief groups.
func _build_stances(list: Array) -> void:
	for child in _stances.get_children():
		_stances.remove_child(child)
		child.queue_free()
	stance_rows.clear()
	_stances_fold.visible = not list.is_empty()
	for item in list:
		var scale := Control.new()
		scale.name = "stance_" + str(item.get("row", ""))
		scale.custom_minimum_size = Vector2(0, Palette.em(76))
		var info := {"item": item, "value": 0.0, "control": scale, "words": ""}
		scale.draw.connect(func() -> void: _draw_stance(scale, info))
		_stances.add_child(scale)
		stance_rows.append(info)


## One stance: a line with ticks and nought in the middle; the marker where the
## government stands; each end's words and its belief group.
## The ends' own words name the scale (a title over it said them again, in the
## other order); each end is numbered between its words and its tick ("The market −3"), and
## the middle under its own, so the marker's place has a scale; each group's figure is said to
## be its approval (bare, it read as the group's share of the country); what moved the stance
## last is under the scale.
func _draw_stance(c: Control, info: Dictionary) -> void:
	var item: Dictionary = info["item"]
	var w := c.size.x
	var body := Palette.text(500)
	var strong := Palette.text(600)
	var value := float(info["value"])
	# Your party's place on the scale, where the game has the party's base.
	var row := str(item.get("row", ""))
	var places: PackedFloat64Array = party.get("places", {}).get(row, PackedFloat64Array())
	var player := int(party.get("player", 0))
	var mine := places[player] if player < places.size() else NAN
	var span := maxf(3.0, ceilf(maxf(absf(value), 0.0 if is_nan(mine) else absf(mine)) * 1.2))
	# The ends' words, the figures and the lines under the scale grow with the text (k).
	var em := Palette.text_scale
	var caps_px := Palette.type_size("caps")
	var px := Palette.type_size("caption")
	var x0 := roundf(200.0 * em)
	var x1 := w - roundf(200.0 * em)
	var y := roundf(26.0 * em)
	# Each end's number takes this much between the scale and the end's words.
	var numbered := roundf(36.0 * em)
	c.draw_line(Vector2(x0, y), Vector2(x1, y), Palette.INK, 2.0)
	for k in range(-int(span), int(span) + 1):
		var x := lerpf(x0, x1, (float(k) + span) / (2.0 * span))
		c.draw_line(Vector2(x, y - (7.0 if k == 0 else 4.0)), Vector2(x, y + (7.0 if k == 0 else 4.0)), Palette.INK if k == 0 else Color(Palette.INK, 0.5), 1.5 if k == 0 else 1.0)
	# The middle is the 2024 settings, and says so ("0" was read as nothing done).
	c.draw_string(body, Vector2((x0 + x1) / 2.0 - 40.0, y + roundf(21.0 * em)), str(item.get("middle", MIDDLE)), HORIZONTAL_ALIGNMENT_CENTER, 80.0, caps_px, Palette.MUTED)
	c.draw_string(body, Vector2(x0 - numbered, y + roundf(5.0 * em)), Format.signed(-span), HORIZONTAL_ALIGNMENT_RIGHT, numbered - 8.0, caps_px, Palette.MUTED)
	c.draw_string(body, Vector2(x1 + 8.0, y + roundf(5.0 * em)), Format.signed(span), HORIZONTAL_ALIGNMENT_LEFT, numbered - 8.0, caps_px, Palette.MUTED)
	var mx := lerpf(x0, x1, (clampf(value, -span, span) + span) / (2.0 * span))
	# Your party's place, a ring in its colour on the line, named under it; the stretch
	# from it to the laws tinted for the worse where the laws stand further from it than in 2024.
	if not is_nan(mine):
		var party_x := lerpf(x0, x1, (clampf(mine, -span, span) + span) / (2.0 * span))
		if float(party.get("away", {}).get(row, 0.0)) > 0.05:
			c.draw_rect(Rect2(minf(party_x, mx), y - 3.0, absf(party_x - mx), 6.0), Color(Palette.WORSE, 0.45))
		c.draw_circle(Vector2(party_x, y), 7.0, BLOC_COLOURS[player % BLOC_COLOURS.size()])
		c.draw_circle(Vector2(party_x, y), 7.0, Palette.INK, false, 1.5, true)
		var said := "party"
		var said_w := body.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, caps_px).x
		var mid := (x0 + x1) / 2.0
		var at := party_x - said_w / 2.0
		# Clear of the middle's "2024": beside it, on the party's side.
		if absf(party_x - mid) < roundf(40.0 * em):
			at = mid + roundf(24.0 * em) if party_x >= mid else mid - roundf(24.0 * em) - said_w
		c.draw_string(body, Vector2(at, y + roundf(21.0 * em)), said, HORIZONTAL_ALIGNMENT_LEFT, -1, caps_px, Palette.MUTED)
	var marker := PackedVector2Array([Vector2(mx, y - 3), Vector2(mx - 9, y - 18), Vector2(mx + 9, y - 18)])
	c.draw_colored_polygon(marker, Palette.WAITING)
	marker.append(marker[0])
	c.draw_polyline(marker, Palette.INK, 1.5, true)
	# Where the marker stands, beside it (at nought the scale's own "2024" says it).
	if absf(value) >= 0.05:
		var stands := Format.signed(value, 1)  # steps along a stance have no unit
		var stands_w := strong.get_string_size(stands, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := mx + 14.0 if mx + 14.0 + stands_w <= x1 - 8.0 else mx - 14.0 - stands_w
		c.draw_string(strong, Vector2(at, y - 7.0), stands, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)
	for end in ["low", "high"]:
		var words := str(item.get(end, ""))
		var group := str(item.get(end + "_group", ""))
		var x := 0.0 if end == "low" else x1 + numbered + 4.0
		var width := x0 - numbered - 4.0 if end == "low" else w - x
		var align := HORIZONTAL_ALIGNMENT_RIGHT if end == "low" else HORIZONTAL_ALIGNMENT_LEFT
		c.draw_string(strong, Vector2(x, y + roundf(5.0 * em)), words, align, width, px, Palette.INK)
		if group_info.has(group):
			c.draw_string(body, Vector2(x, y + roundf(24.0 * em)), str(group_info[group]["label"]), align, width, px, Palette.MUTED)
			if str(group_info[group]["approval"]) != "":
				c.draw_string(body, Vector2(x, y + roundf(42.0 * em)), "approval " + str(group_info[group]["approval"]), align, width, px, Palette.MUTED)
	if str(info["words"]) != "":
		c.draw_string(body, Vector2(x0, y + roundf(42.0 * em)), str(info["words"]), HORIZONTAL_ALIGNMENT_CENTER, x1 - x0, px, Palette.MUTED)


## The regions, off the ring: a row each, as in the groups' table.
func _build_places(list: Array) -> void:
	for child in _places.get_children():
		_places.remove_child(child)
		child.queue_free()
	_place_rows.clear()
	_places_fold.visible = not list.is_empty()
	if list.is_empty():
		return
	_head_row(_places)
	for item in list:
		var name := _cell(str(item.get("label", "")), Palette.TEXT, false)
		name.custom_minimum_size = Vector2(Palette.em(190), 0)
		_places.add_child(name)
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(Palette.em(160), 18)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.mouse_filter = Control.MOUSE_FILTER_PASS
		bar.draw.connect(func() -> void: _draw_approval(bar))
		var cells := [_cell("–"), bar, _cell("–"), _cell("–", Palette.MUTED)]
		for c in cells:
			_places.add_child(c)
		_place_rows.append({"row": str(item.get("row", "")), "share": str(item.get("share", "")), "note": str(item.get("note", "")), "cells": cells,
			"name": name, "label": str(item.get("label", "")), "regions": item.get("regions", [])})


## The map beside the places' table: read from the file the scenario names, each
## place the regions the scenario gives it. No map, or one that cannot be read, and the table
## stands alone (`place_map.error` says why).
func _build_map(file: String, folder: String, list: Array) -> void:
	place_chosen = -1
	place_map.visible = false
	place_map.places = []
	if file == "" or list.is_empty():
		return
	var path := file if file.is_absolute_path() else folder.path_join(file).simplify_path()
	if place_map.read(path) != "":
		push_warning("The map of the country: %s" % place_map.error)
		return
	for g in _place_rows:
		place_map.places.append({"label": g["label"], "regions": g["regions"], "value": null, "silent": false, "note": g["note"]})
	place_map.visible = true


## As the sheet opens: within six months of an election it opens on the parties
## (the polls are what the player needs then; it opened on the stances three months before
## one). `months` is the months to the election, or null.
func opening(months: Variant) -> void:
	if months != null and int(months) > 0 and int(months) <= 6:
		_open_fold(_parties_fold)


## The section of the scales of where the government stands, by its title.
const STANCES_TITLE := "Where the government stands"


## Opens the section titled `title`, as pressing its tab does (a group's card links to
## the scales). False when the sheet has no such section showing.
func open_section(title: String) -> bool:
	var fold := find_child("fold_" + title.to_lower().replace(" ", "_").replace(",", ""), true, false) as Control
	if fold == null or not fold.visible or not fold.has_meta("fold"):
		return false
	_open_fold(fold)
	return true


## Opens one of the sheet's sections and shuts the others, as pressing its heading does.
func _open_fold(fold: Control) -> void:
	for other in fold.get_parent().get_children():
		if other.has_meta("fold"):
			(other.get_meta("fold") as Callable).call(other == fold)
	if is_inside_tree():
		get_tree().call_group("popups", "relayout")


## Marks a place out on the map and in the table (-1 for none).
func _choose_place(index: int) -> void:
	if index == place_chosen:
		return
	place_chosen = index
	place_map.chosen = index
	_places.queue_redraw()


## The place whose row of the table is at height `y`, or -1.
func _place_row_at(y: float) -> int:
	for i in _place_rows.size():
		var name: Control = _place_rows[i]["name"]
		if y >= name.position.y - 2.0 and y <= name.position.y + name.size.y + 2.0:
			return i
	return -1


## The row of the place marked out: the tint of a chosen row behind it, an ink edge at its left.
func _draw_place_chosen() -> void:
	if place_chosen < 0 or place_chosen >= _place_rows.size() or not place_map.visible:
		return
	var name: Control = _place_rows[place_chosen]["name"]
	var row := Rect2(-8.0, name.position.y - 1.0, _places.size.x + 16.0, name.size.y + 2.0)
	_places.draw_rect(row, Palette.CHOSEN)
	_places.draw_rect(Rect2(row.position, Vector2(3, row.size.y)), Palette.INK)


## A group's approval as a bar from nought to a half (or its table's top), with a tick at the national rating
## (both said once, at the column's head: _draw_scale).
func _draw_approval(bar: Control) -> void:
	var v := float(bar.get_meta("approval", 0.0))
	var national := float(bar.get_meta("national", -1.0))
	var top := float(bar.get_meta("full", BAR_FULL))  # its table's scale
	var w := bar.size.x
	bar.draw_rect(Rect2(0, 3, w, bar.size.y - 6), Color(Palette.RULE, 0.5))
	bar.draw_rect(Rect2(0, 3, w * clampf(v / top, 0.0, 1.0), bar.size.y - 6), Palette.BLUE)
	if national >= 0.0:
		var x := w * clampf(national / top, 0.0, 1.0)
		bar.draw_line(Vector2(x, 0), Vector2(x, bar.size.y), Palette.INK, 2.0)


func _show_groups(latest: Callable, previous: Callable) -> void:
	var national: Variant = latest.call(str(settings.get("support", "")))
	# Each table's scale reaches the largest figure it must show, the national tick or
	# a row: half, as before, unless one passes it, then the next tenth above (a coalition's 55%
	# lay at the end of the scale, and its tick's name over "50%").
	for pair in [[_groups, _group_rows], [_places, _place_rows]]:
		var most := float(national) if national != null else 0.0
		for g in pair[1]:
			var v: Variant = latest.call(g["row"])
			if v != null:
				most = maxf(most, float(v))
		var top := BAR_FULL if most <= BAR_FULL + 1e-9 else ceilf(most * 10.0 - 1e-6) / 10.0
		for g in pair[1]:
			(g["cells"][1] as Control).set_meta("full", top)
		for scale in _scales:
			if is_instance_valid(scale) and scale.get_parent() == pair[0]:
				scale.set_meta("full", top)
	for scale in _scales:
		if is_instance_valid(scale):
			scale.set_meta("national", float(national) if national != null else -1.0)
			scale.queue_redraw()
	for key in group_info:
		var a: Variant = latest.call(str(group_info[key]["row"]))
		group_info[key]["approval"] = fmt.percent(float(a)) if a != null else ""
	for info in stance_rows:
		var v: Variant = latest.call(str(info["item"].get("row", "")))
		info["value"] = float(v) if v != null else 0.0
		info["words"] = str(last_moved.get(str(info["item"].get("row", "")), ""))
		(info["control"] as Control).queue_redraw()
	var compare := false
	# Each table's changes in one unit, by format.gd's rule for points, as the top bar
	# says the government's ("−0.08 pts"; it was "−0.1" with no unit here).
	var units: Array[Dictionary] = []
	for list in [_group_rows, _place_rows]:
		var biggest := 0.0
		for g in list:
			var now: Variant = latest.call(g["row"])
			var was: Variant = null if new_government else previous.call(g["row"])
			if now != null and was != null:
				biggest = maxf(biggest, absf(float(now) - float(was)))
		units.append(fmt.column(_rate(), biggest))
	var at := -1
	for g in _group_rows + _place_rows:
		at += 1
		var cells: Array = g["cells"]
		var share: Variant = latest.call(g["share"]) if g["share"] != "" else null
		var now: Variant = latest.call(g["row"])
		var was: Variant = previous.call(g["row"])
		compare = compare or was != null
		if new_government:
			was = null  # the column stays, with "–"
		cells[0].text = fmt.percent(float(share)) if share != null else "–"
		var silent: bool = now != null and absf(float(now)) < 0.0005 and g["note"] != ""
		cells[1].set_meta("approval", 0.0 if now == null or silent else float(now))
		cells[1].set_meta("national", float(national) if national != null else -1.0)
		Focus.tip(cells[1], g["note"] if silent else "")
		cells[1].queue_redraw()
		# A row with no figure says "none" in its cell, as the map does (a dash means not
		# yet known, rule 8); its note, the model's words, stays its tooltip.
		cells[2].text = "–" if now == null else ("none" if silent else fmt.percent(float(now)))
		cells[2].add_theme_color_override("font_color", Palette.MUTED if silent else Palette.TEXT)
		Focus.tip(cells[2], g["note"] if silent else "")
		cells[3].text = "–"
		Palette.verdict(cells[3], "nothing")  # no mark left from a month before
		if now != null and was != null and not silent:
			var d := float(now) - float(was)
			# A signed figure in the good or bad colour, as the month's report says a change
			# (an arrow before it said the sign again). A group's or a place's approval is
			# better higher; nothing is a muted nought in the column's form.
			var unit: Dictionary = units[0 if at < _group_rows.size() else 1]
			cells[3].text = in_points(fmt, d, unit)
			if not fmt.too_small(_rate(), d, unit):
				Palette.verdict(cells[3], "good" if d > 0.0 else "bad")  # with its mark
	_compare(_groups, 4, compare)
	_compare(_places, 4, compare)
	if place_map.visible:
		for i in mini(_place_rows.size(), place_map.places.size()):
			var now: Variant = latest.call(_place_rows[i]["row"])
			var silent: bool = now != null and absf(float(now)) < 0.0005 and _place_rows[i]["note"] != ""
			place_map.places[i]["value"] = now
			place_map.places[i]["silent"] = silent
		place_map.queue_redraw()


## Shows a table's column of changes (`column` of its five), or leaves it out while
## there is no month to compare with, as the
## Budget does. A row hidden keeps its change hidden.
func _compare(grid: GridContainer, column: int, on: bool) -> void:
	grid.columns = 5 if on else 4
	var cells := grid.get_children()
	for i in range(column, cells.size(), 5):
		(cells[i] as Control).visible = on and (cells[i - column] as Control).visible


## A party's name in a table, after a square of its colour.
func _party_name(bloc: int, label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(Palette.square(BLOC_COLOURS[bloc % BLOC_COLOURS.size()]))
	row.add_child(_cell(label, Palette.TEXT, false))
	return row


func _ensure_rows(labels: PackedStringArray) -> void:
	if _rows.size() == labels.size():
		return
	# A party's share in the polls is its approval: the player's party's figure here is
	# the top bar's "Approval", under the same word.
	for heading in ["", "Approval", "Change", "Seats", "If held now"]:
		_grid.add_child(_cell(heading, Palette.MUTED, heading != "", "caption"))
	for i in labels.size():
		var swatch := _party_name(i, labels[i])
		var name := swatch.get_child(1) as Label
		# The column's width is the row's, so a scandal's mark stands right after the name.
		swatch.custom_minimum_size.x = 18.0 + Palette.em(190)
		name.size_flags_horizontal = Control.SIZE_FILL
		var mark := _scandal_mark()
		swatch.add_child(mark)
		_grid.add_child(swatch)
		var cells := [name, _cell("–"), _cell("–", Palette.MUTED), _cell("–"), _cell("–", Palette.MUTED)]
		for c in cells.slice(1):
			_grid.add_child(c)
		_rows.append({"swatch": swatch, "cells": cells, "scandal": mark})


## The mark of a scandal running on a party's row: the megaphone, "Scandal" and the
## months it has left ("Scandal · 3 mo left", as the top bar names a run of months). Ink: a scandal is
## neither good nor bad for the row (it is good news for the player only when the party is not
## theirs, and the strip says so). Hidden while none runs.
func _scandal_mark() -> HBoxContainer:
	var mark := HBoxContainer.new()
	mark.name = "scandal"
	mark.add_theme_constant_override("separation", 4)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.visible = false
	var icon := TextureRect.new()
	icon.texture = Palette.icon("megaphone", 18)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.self_modulate = Palette.INK
	mark.add_child(icon)
	var words := Label.new()
	words.name = "months"
	words.add_theme_font_override("font", Palette.text(600))
	words.add_theme_color_override("font_color", Palette.INK)
	Palette.set_type(words, "caption")
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_child(words)
	return mark


## `cells_of(name)` is the bridge's cells(); `latest` and `previous` read result rows.
func refresh(cells_of: Callable, latest: Callable, previous: Callable, months_done: int) -> void:
	if settings.is_empty():
		return
	var intention: Dictionary = cells_of.call(str(settings.get("intention", "")))
	var seats: Dictionary = cells_of.call(str(settings.get("seats", "")))
	var projected: Dictionary = cells_of.call(str(settings.get("projected", "")))
	var governing: Dictionary = cells_of.call(str(settings.get("governing", "")))
	var labels: PackedStringArray = intention.get("labels", PackedStringArray())
	var months: Variant = latest.call(str(settings.get("months_to_election", "")))
	if months != null:
		var when: int = months_done - 1 + int(months)  # the month the election falls in
		_election.text = "Next general election: %s, in %d month%s" % [fmt.month_name(when), int(months), "" if int(months) == 1 else "s"] if int(months) > 0 \
			else "A general election was held this month"
	if labels.is_empty():
		_show_figures([])
		return
	_ensure_rows(labels)
	var now: PackedFloat64Array = intention.get("values", PackedFloat64Array())
	var before: PackedFloat64Array = intention.get("previous", PackedFloat64Array())
	_seats = seats.get("values", PackedFloat64Array())
	_governing = governing.get("values", PackedFloat64Array())
	var held_now: PackedFloat64Array = projected.get("values", PackedFloat64Array())
	# The months each party's scandal has left (the model's `scandal_running`, or the row
	# [play.politics] `scandal` names); none in a model without scandals.
	var scandal: PackedFloat64Array = cells_of.call(str(settings.get("scandal", "scandal_running"))).get("values", PackedFloat64Array())
	scandals_shown = {}
	var total := 0.0
	for s in _seats:
		total += s
	var government := PackedStringArray()
	var government_at: Array = []
	var government_seats := 0.0
	var biggest := 0.0
	for i in mini(now.size(), before.size()):
		biggest = maxf(biggest, absf(now[i] - before[i]))
	var unit: Dictionary = fmt.column(_rate(), biggest)
	# The player's own party, whose share is the top bar's "Approval" ([play.politics]
	# `own`): its change is good or bad, as on the top bar; another party's is ink.
	var own_now: Variant = latest.call(str(settings.get("own", ""))) if str(settings.get("own", "")) != "" else null
	var own_at := -1
	if own_now != null:
		for i in now.size():
			if absf(now[i] - float(own_now)) < 1e-9:
				own_at = i
				break
	for i in labels.size():
		var line: Dictionary = _rows[i]
		var cells: Array = line["cells"]
		var in_government := i < _governing.size() and _governing[i] > 0.5
		var seat_count := _seats[i] if i < _seats.size() else 0.0
		var share := now[i] if i < now.size() else 0.0
		line["swatch"].visible = share >= 0.005 or seat_count > 0.0
		for c in cells.slice(1):
			c.visible = line["swatch"].visible
		# A governing party is set in weight, not in the blue that means a link.
		_in_government(cells[0], in_government)
		cells[1].text = fmt.percent(share)
		# The month after a change of government, the parties' shares are not set against
		# last month's either (the player's party's is the Approval above).
		if i < before.size() and not new_government:
			var d := share - before[i]
			# A party's change is neither good nor bad: ink, and grey when nought.
			# In points by format.gd's rule, as the top bar says a change in approval.
			cells[2].text = in_points(fmt, d, unit)
			var nought: bool = fmt.too_small(_rate(), d, unit)
			if i == own_at:
				Palette.verdict(cells[2], "nothing" if nought else Bar.verdict("high", d))  # as the top bar
			elif cells[2].has_meta("verdict"):
				Palette.verdict(cells[2], "nothing" if nought else "neither")
			else:
				cells[2].add_theme_color_override("font_color", Palette.MUTED if nought else Palette.INK)
		else:
			cells[2].text = "–"
			if cells[2].has_meta("verdict") or i == own_at:
				Palette.verdict(cells[2], "nothing")
			else:
				cells[2].add_theme_color_override("font_color", Palette.MUTED)
		var left := roundi(scandal[i]) if i < scandal.size() else 0
		var mark: HBoxContainer = line["scandal"]
		mark.visible = left > 0 and line["swatch"].visible
		if mark.visible:
			(mark.get_node("months") as Label).text = "Scandal · %d mo left" % left
			scandals_shown[labels[i]] = left
		cells[3].text = "%d" % int(seat_count)
		cells[4].text = "%d" % int(held_now[i]) if i < held_now.size() else "–"
		if in_government:
			government.append(labels[i])
			government_at.append(i)
			government_seats += seat_count
	_compare(_grid, 2, not before.is_empty())
	var majority := int(settings.get("majority", int(total / 2.0) + 1))
	var support: Variant = latest.call(str(settings.get("support", "")))
	var support_before: Variant = null if new_government else previous.call(str(settings.get("support", "")))
	# "Approval" is the player's own party's share, as on the top bar and at the board's
	# centre (political capital is earned on it); the governing parties' total, where the
	# government is more than one party, is "Coalition", as election night names a coalition's seats.
	coalition = government_at.size() > 1
	var own_before: Variant = previous.call(str(settings.get("own", ""))) if own_now != null and not new_government else null
	var turnout: Variant = latest.call(str(settings.get("turnout", "")))
	var figures := [
		["government", "Government", _listed(government) if not government.is_empty() else "None", "", "nothing", ""],
		["seats", "Seats", "%d of %d" % [int(government_seats), int(total)], "", "nothing", ""],
	]
	# The seats' margin over the line to win, in the good or bad colour.
	# "Majority 172" as election night and the end of the term say it, in their case
	# and at their size.
	if not government.is_empty():
		var said := verdict(int(government_seats), int(total), majority)
		figures[1][3] = str(said[0]) if bool(said[1]) else "%d short of %d" % [majority - int(government_seats), majority]
		figures[1][4] = "good" if bool(said[1]) else "bad"  # a verdict's word
		figures[1].append("verdict")
	var approval: Variant = own_now if own_now != null else support
	if approval != null:
		var moved := _moved(approval, own_before if own_now != null else support_before)
		figures.append(["polls", "Approval", fmt.percent(float(approval)), moved[0], moved[1], "Your party's share in the polls, and its change on last month"])
	# Rule 9: none for one party, nor where the total is the party's own figure (in an election's
	# month the rating is still the government's before it).
	if support != null and own_now != null and coalition and absf(float(support) - float(own_now)) > 1e-9:
		var moved := _moved(support, support_before)
		figures.append(["coalition", together_word(), fmt.percent(float(support)), moved[0], moved[1], "The governing parties' share in the polls, and its change on last month"])
	_name_government()
	if turnout != null:
		figures.append(["turnout", "Turnout", fmt.percent(float(turnout)), "", "nothing", "If an election were held now"])
	_show_figures(figures, labels, government_at)
	_show_bases()  # the parties in view may have changed
	_show_issues(cells_of)
	_show_groups(latest, previous)
	_bar.set_meta("majority", majority)
	_bar.queue_redraw()
	_bar.accessibility_name = house_said(labels, _seats, _governing, majority)


## Your party's block (its standing, `next` where it will be next month while changes
## wait, below 0 for none, and its base groups), each party's base groups under the parties, and
## your party's place on each stance's scale. {} for a game without the party's base.
func show_party(data: Dictionary, next := -1.0) -> void:
	party = data
	var player := int(data.get("player", 0))
	party_block.show_party(data, next, BLOC_COLOURS[player % BLOC_COLOURS.size()])
	_show_bases()
	for info in stance_rows:
		(info["control"] as Control).queue_redraw()


## Each party's base groups, under the parties' table: a row for each party in view.
func _show_bases() -> void:
	for child in _bases.get_children():
		_bases.remove_child(child)
		child.queue_free()
	var bases: Dictionary = party.get("bases", {})
	_bases.visible = not bases.is_empty() and not _rows.is_empty()
	if _bases.visible:
		_bases.add_child(Palette.caps("Core constituencies"))
		_bases.add_child(Control.new())
		for i in _rows.size():
			if not bases.has(i) or not (_rows[i]["swatch"] as Control).visible:
				continue
			var swatch := _party_name(i, str((_rows[i]["cells"][0] as Label).text))
			swatch.custom_minimum_size.x = 18.0 + Palette.em(190)
			_bases.add_child(swatch)
			var names := _cell(" · ".join(PackedStringArray(bases[i])), Palette.TEXT, false)
			names.name = "base_%d" % i
			names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_bases.add_child(names)


## A share's change on last month as the top bar says it: [the signed figure in points
## ("" when it does not move), its verdict's word].
func _moved(now: Variant, before: Variant) -> Array:
	if before == null:
		return ["", "nothing"]
	var d := float(now) - float(before)
	# No arrow, and in points, as the top bar says it.
	# By format.gd itself, so this figure reads as the top bar's does.
	var said: String = fmt.change(_rate(), d)
	if said == "no change":
		return ["", "nothing"]
	return [said, Bar.verdict("high", d)]  # a verdict's word


## Whose share the tables of groups and places hold: the government's, which is the
## player's party's "Approval" when it governs alone and the governing parties' "Coalition" when
## more than one governs (a noun: "together" stood where a noun must); the tabs, the columns'
## heads, the map's name, a group's card and tag, a household, the report's and the strip's lines
## and the key's say which. The one place the word is made.
func approval_word() -> String:
	return together_word() if coalition else "Approval"


## A group's share in running words, after its name ("The young: coalition approval",
## "High incomes: approval"). "Coalition" alone there was read as a party's name.
func approval_words() -> String:
	return backing_words(coalition)


## The same for a government of one party or of more: "approval", "coalition approval", or with a
## partner outside it "approval of the government" ("government side approval" read as a slip).
func backing_words(several: bool) -> String:
	if not several:
		return "approval"
	return "approval of the government" if settings.get("supply", false) else COALITION.to_lower() + " approval"


## The noun for the governing parties together: "Coalition", or where the partners
## back the government from outside it ([play.politics] `supply`), "Government side".
func together_word() -> String:
	return SUPPLY if settings.get("supply", false) else COALITION


## Election night's head over the governing parties: "Coalition", or with partners
## who back it from outside, "With the support of the DUP" (`partners`, their names).
func together_head(partners: PackedStringArray) -> String:
	if not settings.get("supply", false) or partners.is_empty():
		return COALITION
	var named := ", ".join(partners.slice(0, partners.size() - 1)) + " and " + partners[-1] if partners.size() > 1 else partners[0]
	return "Government, with the support of the " + named


## The one noun for the governing parties together, their share or their seats.
const COALITION := "Coalition"
const SUPPLY := "Government side"


func _name_government() -> void:
	var word := approval_word()
	for pair in [[_groups_fold, "by group"], [_places_fold, "by place"]]:
		var fold: Control = pair[0]
		if fold == null:
			continue
		var tab := _tabs.get_node_or_null("tab_" + fold.name.trim_prefix("fold_")) as Button
		if tab != null:
			tab.text = ("%s %s" % [word, pair[1]]).to_upper()
			tab.set_meta("title", "%s %s" % [word, pair[1]])
			tab.accessibility_name = str(tab.get_meta("title")) + (", chosen" if tab.button_pressed else "")
	for grid in [_groups, _places]:
		if grid != null and grid.get_child_count() > 3 and grid.get_child(3) is Label:
			(grid.get_child(3) as Label).text = word
	if place_map != null and place_map.measure != word:
		place_map.measure = word
		place_map.queue_redraw()


## "What voters weigh, against the last election: Health −8%, ...", from the
## measures named by `issues` and `issues_at_election` (1 where things stood).
func _show_issues(cells_of: Callable) -> void:
	var now: Dictionary = cells_of.call(str(settings.get("issues", "")))
	var then: Dictionary = cells_of.call(str(settings.get("issues_at_election", "")))
	var labels: PackedStringArray = now.get("labels", PackedStringArray())
	var values: PackedFloat64Array = now.get("values", PackedFloat64Array())
	var before: PackedFloat64Array = then.get("values", PackedFloat64Array())
	_issues.visible = not labels.is_empty() and values.size() == labels.size() and before.size() == labels.size()
	if not _issues.visible:
		return
	# Figures under their names, after the words they are measured from.
	for child in _issues.get_children():
		_issues.remove_child(child)
		child.queue_free()
	issues_shown.clear()
	# One head, "Since the election", over one row of the issues and their changes. The
	# measures' names ("Spending per person served") stood over them as second heads and were not
	# understood; a screen reader still says each one.
	_issues.add_child(Palette.caps("Since the election"))  # a section head, in small capitals
	var measures: Dictionary = settings.get("issue_measures", {}) if settings.get("issue_measures", {}) is Dictionary else {}
	# Eleven issues in 2017; the row folds onto a second line in a narrow window.
	var run := HFlowContainer.new()
	run.add_theme_constant_override("h_separation", 24)
	run.add_theme_constant_override("v_separation", 8)
	# The row stands in from the head by a mark's room, so the marks that hang before the
	# figures stay inside the head's left edge.
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 12)
	indent.add_child(run)
	_issues.add_child(indent)
	for i in labels.size():
		var words := "–"
		var tone := "neither"
		if before[i] > 0.0:
			var d := values[i] / before[i] - 1.0
			# No signed noughts ("Health −0.0%"). By format.gd's rule.
			words = Format.percent_change(d)
			# A nought is a muted nought (rule 8); it was ink.
			# An issue where less is better ([play.politics] `issue_lower`) is for the
			# worse when it rises.
			var better := d < 0.0 if labels[i] in settings.get("issue_lower", []) else d > 0.0
			tone = "nothing" if Format.is_nought(words) else ("good" if better else "bad")  # a verdict's word
		else:
			tone = "nothing"
		var measure := str(measures.get(labels[i], settings.get("issue_measure", "")))
		# An issue whose name alone does not say what its figure measures is shown by a longer
		# one ([play.politics] `issue_titles`): "Emissions over the net zero path", not "Emissions +1.7%".
		var titles: Dictionary = settings.get("issue_titles", {}) if settings.get("issue_titles", {}) is Dictionary else {}
		var tile := _tile(labels[i], str(titles.get(labels[i], labels[i])), words, "", "nothing", "", "issue", tone)
		if measure != "":
			tile.accessibility_description = measure
		run.add_child(tile)
		issues_shown[labels[i]] = words


## The National Taboos in one row: each its mark (hollow once crossed) over its
## name and its figure now. `rows` is [label, figure words, broken, issue] from main.gd.
func show_taboos(rows: Array) -> void:
	for child in _taboos.get_children():
		_taboos.remove_child(child)
		child.queue_free()
	taboos_shown.clear()
	_taboos.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_taboos.add_child(Palette.caps("National taboos"))
	var run := HFlowContainer.new()
	run.add_theme_constant_override("h_separation", 24)
	run.add_theme_constant_override("v_separation", 8)
	_taboos.add_child(run)
	for r in rows:
		var tile := HBoxContainer.new()
		tile.name = "taboo_" + str(r[0]).to_snake_case()
		tile.add_theme_constant_override("separation", 8)
		var mark := Taboo.Mark.new(16.0, bool(r[2]))
		mark.size_flags_vertical = Control.SIZE_SHRINK_END
		tile.add_child(mark)
		tile.add_child(_tile(str(r[0]), str(r[0]), str(r[1]), "", "", "", "issue"))
		run.add_child(tile)
		taboos_shown[str(r[0])] = str(r[1])


## The causes of your approval, the vote's own terms in points against `since` (a
## month's name): each [name, points, board key or ""], largest first, in two columns read down.
## A cause with a statistic on the board is a link to it.
const CAUSES_SHOWN := 8
## The causes election night shows, and those it showed last (for the checks).
const CAUSES_NIGHT := 10
var night_causes: Array = []


## `ahead`, where the game knows it: the same causes at the next election as things stand, held in `at`.
func show_causes(causes: Array, since: String, ahead := [], at := "", totals := []) -> void:
	for child in _causes.get_children():
		_causes.remove_child(child)
		child.queue_free()
	causes_shown.clear()
	var rows := summed(with_ahead(causes, ahead), CAUSES_SHOWN, totals)
	_causes.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_causes.add_child(Palette.caps("Approval since " + since))
	_causes.add_child(causes_grid(rows, at if not ahead.is_empty() else ""))
	# Read in the order shown, down the first column and then the second.
	for cause in rows:
		if cause[0] != ALL_CAUSES and cause[0] != OTHER_CAUSES:
			causes_shown.append([str(cause[0]), Format.signed(float(cause[1]), 1) + " pts"])


## The causes now, each with its points at the next election beside it, those that will count
## most by then first; as they are where nothing is known of it.
static func with_ahead(causes: Array, ahead: Array) -> Array:
	if ahead.is_empty():
		return causes
	var now := {}
	for cause in causes:
		now[str(cause[0])] = cause
	var out := []
	for cause in ahead:
		var name := str(cause[0])
		out.append([name, float(now[name][1]) if now.has(name) else 0.0, cause[2], float(cause[1])])
		now.erase(name)
	for name in now:
		out.append([name, now[name][1], now[name][2], 0.0])
	return out


## The causes as a grid of `across` columns of them, read down (`show_causes`, `election_night`). A
## cause with a board key is a link to it. With `at`, the month of the next election, each has a second
## figure: its points then as things stand.
func causes_grid(rows: Array, at := "", across := 2) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "causes"
	var each := 3 if at != "" else 2  # the cells of one cause
	grid.columns = each * across + across - 1
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	var gap := func() -> void:
		var space := Control.new()
		space.custom_minimum_size.x = 12.0
		grid.add_child(space)
	if at != "":
		for side in across:
			if side > 0:
				gap.call()
			grid.add_child(Control.new())
			for words in ["Now", at]:
				grid.add_child(_cell(words, Palette.MUTED, true, "caption"))
	var down := ceili(rows.size() / float(across))
	for i in down:
		for side in across:
			var j := i + down * side
			if side > 0:
				gap.call()
			if j >= rows.size():
				for k in each:
					grid.add_child(Control.new())
				continue
			var cause: Array = rows[j]
			var name: Control
			if str(cause[2]) != "":
				var link := Button.new()
				link.text = str(cause[0])
				link.theme_type_variation = "LinkRow"
				link.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var key := str(cause[2])
				link.pressed.connect(func() -> void: cause_pressed.emit(key, link.get_global_rect()))
				name = link
			else:
				name = _cell(str(cause[0]), Palette.TEXT, false)
				if str(cause[0]) == ALL_CAUSES:
					name.add_theme_font_override("font", Palette.text(700))
			name.name = "cause_all" if str(cause[0]) == ALL_CAUSES else "cause_%d" % j
			name.custom_minimum_size.x = Palette.em(196 if at != "" or across > 2 else 220)
			grid.add_child(name)
			for k in each - 1:
				var number := points_cell(float(cause[1 if k == 0 else 3]))
				number.name = "%s_%s" % [name.name, "then" if k == 1 else "now"]
				grid.add_child(number)
	return grid


## The first `most` causes, then the rest as one row and all of them together, so that the rows
## shown add up. `totals`: the change in approval now and at the next election, what they add up to.
const ALL_CAUSES := "All causes"
const OTHER_CAUSES := "Other causes"

static func summed(causes: Array, most: int, totals := []) -> Array:
	if causes.is_empty():
		return []
	var out := causes.slice(0, most)
	var rest := [OTHER_CAUSES, 0.0, "", 0.0]
	var whole := [ALL_CAUSES, 0.0, "", 0.0]
	for k in [1, 3]:
		var named := 0.0
		for cause in out:
			named += float(cause[k]) if cause.size() > k else 0.0
		for cause in causes:
			whole[k] += float(cause[k]) if cause.size() > k else 0.0
		var said: float = float(totals[0 if k == 1 else 1]) if totals.size() == 2 else NAN
		if not is_nan(said) and (k == 1 or (causes[0] as Array).size() > k):
			whole[k] = said
		rest[k] = float(whole[k]) - named
	if maxf(absf(rest[1]), absf(rest[3])) >= 0.05:
		out.append(rest)
	out.append(whole)
	return out


## Points of approval in their column: good or bad with the mark, or a muted nought.
func points_cell(points: float) -> Label:
	var none := absf(points) < 0.05
	return _cell(Format.signed(0.0 if none else points, 1) + " pts", "nothing" if none else ("good" if points > 0.0 else "bad"))


## The figures at the head of the sheet: each [key, name, figure, change, the
## change's colour, tooltip], the name in small capitals over the figure.
func _show_figures(list: Array, labels := PackedStringArray(), government_at: Array = []) -> void:
	for child in _figures.get_children():
		_figures.remove_child(child)
		child.queue_free()
	figures_shown.clear()
	for item in list:
		var tile := _tile(str(item[0]), str(item[1]), str(item[2]), str(item[3]), item[4], str(item[5]))
		# A verdict beside the figure is set as a verdict is everywhere.
		if item.size() > 6 and str(item[3]) != "":
			var line: HBoxContainer = (tile.get_meta("figure") as Label).get_parent()
			var small := line.get_child(line.get_child_count() - 1)
			line.remove_child(small)
			small.queue_free()
			var said := verdict_figure(str(item[3]), str(item[4]))
			said.size_flags_vertical = Control.SIZE_SHRINK_END
			# Its mark hangs before it (hang_mark), in the gap after the figure.
			if said.has_meta("mark_hangs"):
				line.add_theme_constant_override("separation", 8 + int(Palette.mark_room(Palette.type_size("verdict"))))
			line.add_child(said)
		if str(item[0]) == "government":
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Focus.tip(tile, str(item[2]))
			# A government of more than one bloc is its blocs' squares and seats (the
			# names under the pointer), not a list of names cut with an ellipsis; one bloc keeps
			# its name.
			if government_at.size() > 1:
				var figure: Label = tile.get_meta("figure")
				var line := figure.get_parent()
				line.remove_child(figure)
				figure.queue_free()
				line.add_child(blocs_row(labels, _seats, government_at))
		_figures.add_child(tile)
		figures_shown[str(item[0])] = str(item[2])


## An entry that reads as a share (a fraction shown as a percentage), for format.gd's
## changes in points. Made afresh each time, as format.gd may mark what it is given.
static func _rate() -> Dictionary:
	return {"type": "real", "unit": "1"}


## A change of a share in a column's unit (format.gd `column`): "−0.08 pts"; one the
## column cannot show is its nought in the column's own form ("0.00 pts"), never "no change"
## among figures.
static func in_points(format: RefCounted, d: float, unit: Dictionary) -> String:
	if format.too_small(_rate(), d, unit):
		return format.nought_in(_rate(), unit)
	return format.change_in(_rate(), d, unit)


## A governing party's name in the table: set in weight, with the words under the pointer.
static func _in_government(name: Label, governs: bool) -> void:
	name.add_theme_color_override("font_color", Palette.TEXT)
	name.add_theme_font_override("font", Palette.text(700 if governs else 400))
	Focus.tip(name, "In government" if governs else "")
	name.mouse_filter = Control.MOUSE_FILTER_STOP if governs else Control.MOUSE_FILTER_IGNORE


## A figure under its name in small capitals, with its change beside it where it has one.
## `moved_tone` and `tone` are verdicts' words, set by Palette.verdict with their marks;
## no `tone` is a figure that says none, in ink.
func _tile(key: String, heading: String, words: String, moved: String, moved_tone: String, tip: String, kind := "verdict", tone := "") -> VBoxContainer:
	var tile := VBoxContainer.new()
	tile.name = key
	tile.add_theme_constant_override("separation", 0)
	Focus.tip(tile, tip)
	tile.add_child(Palette.column_head(heading))  # a tile's head, in sentence case
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	tile.add_child(line)
	var figure := Label.new()
	figure.text = words
	figure.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(figure, kind)
	# A figure that says no verdict (the government, the seats, the approval) stays flush
	# under its heading. So does one that may (an issue's change): in a row of tiles every
	# figure stands flush under its heading, and a verdict's mark hangs into the gap before it
	# (`hang_mark`), as the top bar's change has its mark in the gap after the figure.
	if tone == "":
		figure.add_theme_color_override("font_color", Palette.INK)
	else:
		Palette.verdict(figure, tone)
		hang_mark(figure)
	line.add_child(figure)
	tile.set_meta("figure", figure)
	if moved != "":
		var change := Label.new()
		change.text = moved
		change.add_theme_font_override("font", Palette.text(600))
		Palette.set_type(change, "caption")
		Palette.verdict(change, moved_tone)
		change.size_flags_vertical = Control.SIZE_SHRINK_END
		line.add_child(change)
	return tile


## The rule for a row of tiles (a heading over a figure): the figure stands flush under
## its heading, and a verdict's mark, set by Palette.verdict, hangs into the gap before it rather
## than keeping its room inside the label. Call it after the label's first Palette.verdict; the
## gap before the tile (24 px or more in every row of tiles) holds the mark (12 px).
static func hang_mark(label: Label) -> void:
	var room: StyleBox = label.get_theme_stylebox("normal").duplicate()
	room.content_margin_left = 0.0
	label.add_theme_stylebox_override("normal", room)
	label.set_meta("mark_hangs", true)


## "A", "A and B", "A, B and C".
static func _listed(names: PackedStringArray) -> String:
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " and " + names[names.size() - 1]


## The House of Commons as rows of seats, one dot per seat, the governing blocs first,
## filled column by column so each bloc reads as a band; a rule marks the majority.
## As many rows to a column as fill the House's box best (house_rows), now that the
## gaps between blocs take room of their own.
func _draw_bar() -> void:
	draw_house(_bar, _seats, _governing, float(_bar.get_meta("majority", 0.0)), house_rows(_bar.size, _seats, _governing))


## The room, in seats' widths, between one bloc's seats and the next, and between the
## government's and the rest's. A reader who does not see red from green could not tell
## Liberal's seats from Green's, nor Centre-left's from Populist right's (the third reading's
## C, docs/S27-PLAN.md): each bloc now starts a column of its own and stands apart from its
## neighbour, so its band is a shape, matched to its row by the table's order and the count
## under it, whatever its colour is to the reader.
const BLOC_GAP := 0.6
const GOVERNMENT_GAP := 1.6


## Where each bloc's seats stand, in seats' widths from the left: [bloc, first
## column, columns, seats] in the House's order (the governing blocs first), and the width of
## the whole.
static func house_layout(seats: PackedFloat64Array, governing: PackedFloat64Array, rows: int) -> Dictionary:
	var order := []
	for ours in [true, false]:
		for i in seats.size():
			if (i < governing.size() and governing[i] > 0.5) == ours and int(seats[i]) > 0:
				order.append(i)
	var blocs := []
	var x := 0.0
	var was_ours := true
	for i in order:
		var ours: bool = i < governing.size() and governing[i] > 0.5
		if not blocs.is_empty():
			x += GOVERNMENT_GAP if was_ours and not ours else BLOC_GAP
		var columns := ceili(float(int(seats[i])) / rows)
		blocs.append([i, x, columns, int(seats[i])])
		x += columns
		was_ours = ours
	return {"blocs": blocs, "width": x}


## The House drawn on any control (Parliament's head and election night's), so the
## two are one drawing. `majority` is the seats it takes to win (0: half the House and one).
## `rows` of seats to a column (election night's House is a block beside its table).
## Whose seats are whose is not told by colour alone: the government's seats stand first and
## an empty column parts them from the rest, and a bloc whose band is wide enough has its seats
## under it, the figure the tables give beside its name.
## `under` is the room the House's words take, over the seats and under them. The
## rule's words stand over the House at the rule's head, where they never meet the blocs' seats
## under it (at election night's width some of those fell to a second line, "260  74  326 TO
## WIN" over "208  39"); the seats are on one line, and a bloc's left out where its band is too
## narrow for them or a neighbour's stand there first.
## Each bloc in columns of its own, parted from the next by a gap (house_layout), so a
## band is told from its neighbour by a shape, not by colour alone. A bloc's seats stand under
## its band or, where a neighbour's are there first, over it (beside the rule's words, never on
## them), centred on the band; only where neither line has room are they left to the table.
static func draw_house(c: Control, seats: PackedFloat64Array, governing: PackedFloat64Array, majority: float, rows := SEAT_ROWS, under := HOUSE_WORDS) -> void:
	var total := 0.0
	for i in seats.size():
		total += seats[i]
	if total <= 0.0:
		return
	# The House's counts are read with its sheet: they, and the room for them over and
	# under the seats, grow with the text.
	var em := Palette.text_scale
	var caps_px := Palette.type_size("caps")
	under = roundf(under * em)
	var layout := house_layout(seats, governing, rows)
	var cell := minf(c.size.x / maxf(float(layout["width"]), 1.0), (c.size.y - under) / rows)
	var r := cell * 0.38
	var top := roundf(HOUSE_OVER * em)  # the rule's words over the seats
	var bands := []  # [bloc, left, right]
	for b in layout["blocs"]:
		var i: int = b[0]
		for k in int(b[3]):
			var p := Vector2((float(b[1]) + k / rows + 0.5) * cell, top + (k % rows + 0.5) * cell)
			c.draw_circle(p, r, BLOC_COLOURS[i % BLOC_COLOURS.size()], true, -1.0, true)
		bands.append([i, float(b[1]) * cell, (float(b[1]) + float(b[2])) * cell])
	if majority <= 0.0:
		majority = floorf(total / 2.0) + 1.0
	# The rule stands after the column that holds the seat which wins.
	var winning := clampi(int(majority) - 1, 0, int(total) - 1)
	var x := 0.0
	for b in layout["blocs"]:
		if winning < int(b[3]):
			x = (float(b[1]) + winning / rows + 1) * cell
			break
		winning -= int(b[3])
	var bottom := top + rows * cell
	c.draw_line(Vector2(x, top - 4.0), Vector2(x, bottom + 4.0), Palette.INK, 2.0)
	var font := Palette.display(600, 1)
	# The rule is the seats it takes to win a vote, and says so ("MAJORITY: 326" read
	# as the government's own majority, which is its seats past this rule). Over its
	# head, centred on it, and kept inside the control at either end.
	var to_win := "%s TO WIN" % Format.count_text(majority)
	var to_win_w := font.get_string_size(to_win, HORIZONTAL_ALIGNMENT_LEFT, -1, caps_px).x
	var said_at := clampf(x - to_win_w / 2.0, 0.0, maxf(0.0, c.size.x - to_win_w))
	c.draw_string(font, Vector2(said_at, top - 8.0), to_win, HORIZONTAL_ALIGNMENT_LEFT, -1, caps_px, Palette.INK)
	# Every bloc's seats under its band, in the House's order, or none: where any two
	# would meet, none are drawn (the table and the government's figure give every count). Some
	# counts under the bands and some over them, in another order than the table's, were misread.
	var figures := Palette.text(500)
	var spans := []
	for band in bands:
		var words := Format.count_text(seats[band[0]])  # whole seats, a count
		var w := figures.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, caps_px).x
		var mid := (float(band[1]) + float(band[2])) / 2.0
		var left := clampf(mid - w / 2.0, 0.0, maxf(0.0, c.size.x - w))
		spans.append([words, left, left + w])
	for k in range(1, spans.size()):
		if float(spans[k][1]) < float(spans[k - 1][2]) + 16.0:  # a clear gap, so the counts never crowd
			return
	for s in spans:
		c.draw_string(figures, Vector2(float(s[1]), bottom + roundf(17.0 * em)), str(s[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, caps_px, Palette.MUTED)


## The House in one sentence, for a screen reader (it is a drawing): "Government 397
## of 650 seats, majority 144: Centre-left 294, Liberal 73; others: Right 150, ...", the
## government's blocs first, each part largest first.
static func house_said(labels: PackedStringArray, seats: PackedFloat64Array, governing: PackedFloat64Array, majority: int) -> String:
	var total := 0
	var held := 0
	var ours: Array = []
	var theirs: Array = []
	for i in mini(labels.size(), seats.size()):
		total += int(seats[i])
		if int(seats[i]) <= 0:
			continue
		if i < governing.size() and governing[i] > 0.5:
			held += int(seats[i])
			ours.append(i)
		else:
			theirs.append(i)
	if total <= 0:
		return "The House of Commons"
	var by_size := func(a: int, b: int) -> bool: return seats[a] > seats[b]
	ours.sort_custom(by_size)
	theirs.sort_custom(by_size)
	var said := verdict(held, total, majority)
	var named := func(list: Array) -> String: return ", ".join(list.map(func(i: int) -> String: return "%s %d" % [labels[i], int(seats[i])]))
	var words := "Government %d of %d seats, %s" % [held, total, str(said[0]).to_lower() if bool(said[1]) else "%d short of %d" % [majority - held, majority]]
	if not ours.is_empty():
		words += ": " + named.call(ours)
	if not theirs.is_empty():
		words += "; others: " + named.call(theirs)
	return words


## The rows of seats to a column that give the largest seats in a box of `area`.
static func house_rows(area: Vector2, seats: PackedFloat64Array, governing: PackedFloat64Array, under := HOUSE_WORDS) -> int:
	var best := SEAT_ROWS
	var best_cell := 0.0
	under = roundf(under * Palette.text_scale)  # as draw_house keeps it
	for rows in range(SEAT_ROWS, 61):
		# The House's width as house_layout sets it, gaps and all.
		var columns: float = house_layout(seats, governing, rows)["width"]
		var cell := minf(area.x / maxf(columns, 1.0), (area.y - under) / rows)
		if cell > best_cell:
			best_cell = cell
			best = rows
	return best


## A government as its blocs: each a square in its colour and its seats, the
## bloc's name under the pointer (a coalition's names, listed, were cut with an ellipsis).
static func blocs_row(labels: PackedStringArray, seats: PackedFloat64Array, which: Array, kind := "verdict", summed := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "blocs"
	row.add_theme_constant_override("separation", 16)
	# `summed` writes a coalition as its sum, "303 + 19 + 4 = 326 seats".
	var total := 0
	for i in which:
		if summed and i != which[0]:
			row.add_child(_sum_word("+", kind))
		total += int(seats[i]) if i < seats.size() else 0
		var bloc := HBoxContainer.new()
		bloc.add_theme_constant_override("separation", 8)
		bloc.mouse_filter = Control.MOUSE_FILTER_STOP
		Focus.tip(bloc, labels[i] if i < labels.size() else "")
		var side := roundf(Palette.type_size(kind) * 0.64)
		var square := Palette.square(BLOC_COLOURS[i % BLOC_COLOURS.size()], Vector2(side, side))
		square.mouse_filter = Control.MOUSE_FILTER_PASS
		bloc.add_child(square)
		var figure := Label.new()
		figure.text = "%d" % int(seats[i]) if i < seats.size() else "–"
		figure.add_theme_font_override("font", Palette.display(500))
		Palette.set_type(figure, kind)
		figure.mouse_filter = Control.MOUSE_FILTER_PASS
		bloc.add_child(figure)
		row.add_child(bloc)
	if summed:
		var said := _sum_word("= %d seats" % total, kind)
		said.name = "sum"
		said.add_theme_color_override("font_color", Palette.TEXT)
		row.add_child(said)
	return row


static func _sum_word(words: String, kind: String) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(label, kind)
	label.add_theme_color_override("font_color", Palette.MUTED)
	return label


## A government's standing in one figure: "Majority 22", or "307 seats · 19 short
## of 326", and whether it is a majority.
static func verdict(seats: int, total: int, majority: int) -> Array:
	if seats >= majority:
		return ["Majority %d" % (2 * seats - total), true]
	return ["%d seats · %d short of %d" % [seats, majority - seats, majority], false]


## A government's verdict ("Majority 4", "19 short of 326", "Out of office") as one
## figure, in one case and at one size wherever it stands, in its colour.
## `tone` is a verdict's word: the figure wears its mark (Palette.verdict) wherever it
## stands, Parliament's head, election night and the end of the term alike.
static func verdict_figure(words: String, tone: String) -> Label:
	var figure := Label.new()
	figure.name = "verdict"
	figure.text = words
	figure.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(figure, "verdict")
	if tone == "neither":
		figure.add_theme_color_override("font_color", Palette.INK)  # another's standing: flush under its heading
	else:
		Palette.verdict(figure, tone)
		hang_mark(figure)  # flush under its heading too, its mark in the gap before it
	return figure


## The governing bloc (`flags` above a half) with the most `seats`, or -1.
static func _largest(flags: PackedFloat64Array, seats: PackedFloat64Array) -> int:
	var out := -1
	for i in mini(flags.size(), seats.size()):
		if flags[i] > 0.5 and (out < 0 or seats[i] > seats[out]):
			out = i
	return out


## Election night (which drew it as a table of text): the verdict, one figure in the
## good or bad colour; the new House drawn as Parliament draws it; the government as its blocs;
## each bloc's votes, seats and change, the player's party's change in the good or bad colour.
## The verdict is the government's, which says whether the player governs ("Majority
## 4", or "Out of office"); the player's own party's seats and their change are a second figure
## beside it (its "307 seats · 19 short of 326" in red stood over a coalition's majority).
## `plate`, the sheet's plate, stands beside the verdicts; with none (a verdict
## rebuilt after a load) the place stays out of sight.
func election_night(cells_of: Callable, player_governs: bool, plate: Control = null, own_party := -1, causes := [],
		since := "", wide := false, pledged: Control = null, vote_moved := NAN) -> VBoxContainer:
	var seats: Dictionary = cells_of.call(str(settings.get("seats", "")))
	var governing: Dictionary = cells_of.call(str(settings.get("governing", "")))
	var intention: Dictionary = cells_of.call(str(settings.get("intention", "")))
	var labels: PackedStringArray = seats.get("labels", PackedStringArray())
	var now: PackedFloat64Array = seats.get("values", PackedFloat64Array())
	var before: PackedFloat64Array = seats.get("previous", PackedFloat64Array())
	var votes: PackedFloat64Array = intention.get("values", PackedFloat64Array())
	var gov: PackedFloat64Array = governing.get("values", PackedFloat64Array())
	var gov_before: PackedFloat64Array = governing.get("previous", PackedFloat64Array())
	var total := 0
	for n in now:
		total += int(n)
	var majority := int(settings.get("majority", total / 2 + 1))
	# The player's party: `own_party` where the scenario names it ([play.politics]
	# `own_bloc`, for a 2017 game may be played from opposition), else the largest of those that
	# governed before.
	var own := own_party if own_party >= 0 and own_party < labels.size() else _largest(gov_before, before)
	if own < 0:
		own = _largest(gov, now)
	var in_government := []
	var names := PackedStringArray()
	var government_seats := 0
	for i in labels.size():
		if i < gov.size() and gov[i] > 0.5:
			in_government.append(i)
			names.append(labels[i])
			government_seats += int(now[i]) if i < now.size() else 0
	night_causes.clear()
	var box := VBoxContainer.new()
	box.name = "election_night"
	box.add_theme_constant_override("separation", 16)
	var head := HFlowContainer.new()
	head.name = "verdicts"
	head.add_theme_constant_override("h_separation", 32)
	head.add_theme_constant_override("v_separation", 12)
	var said := verdict(government_seats, total, majority)
	var words := str(said[0]) if player_governs else "Out of office"
	var tone := ("good" if bool(said[1]) else "bad") if player_governs else "bad"  # a verdict's word
	last_verdict = [_listed(names), words, tone]
	var outcome := VBoxContainer.new()
	outcome.add_child(Palette.caps("Your government"))
	var verdict_said := verdict_figure(words, tone)
	verdict_said.accessibility_live = AccessibilityServer.LIVE_POLITE  # election night's verdict is read out
	outcome.add_child(verdict_said)
	head.add_child(outcome)
	if own >= 0:
		var mine := int(now[own]) if own < now.size() else 0
		var change := mine - (int(before[own]) if own < before.size() else mine)
		var party := VBoxContainer.new()
		party.name = "own_party"
		party.add_child(Palette.caps(labels[own]))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var figure := Label.new()
		figure.text = "%d seats" % mine
		figure.add_theme_font_override("font", Palette.display(500))
		Palette.set_type(figure, "verdict")
		figure.add_theme_color_override("font_color", Palette.INK)
		line.add_child(figure)
		if change != 0:
			var moved := Label.new()
			moved.text = Format.signed(change)
			Focus.tip(moved, "Seats won or lost")
			moved.add_theme_font_override("font", Palette.text(600))
			Palette.set_type(moved, "caption")
			Palette.verdict(moved, "good" if change > 0 else "bad")  # with its mark
			moved.size_flags_vertical = Control.SIZE_SHRINK_END
			line.add_child(moved)
		party.add_child(line)
		head.add_child(party)
	# The sheet in two bands, so it fits a window of 1366x768 without a scroll (at
	# 1440x900 the table scrolled under the plate): the plate beside the verdicts, as a square,
	# and the House beside the table.
	var top := HBoxContainer.new()
	top.name = "top"
	top.add_theme_constant_override("separation", 24)
	box.add_child(top)
	var plate_slot := MarginContainer.new()
	plate_slot.name = "plate_slot"
	plate_slot.visible = plate != null
	if plate != null:
		plate.custom_minimum_size = Vector2(PLATE_SIDE, PLATE_SIDE)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		plate.size_flags_vertical = Control.SIZE_FILL
		plate_slot.add_child(plate)
	top.add_child(plate_slot)
	var verdicts := VBoxContainer.new()
	verdicts.add_theme_constant_override("separation", 12)
	verdicts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	verdicts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(verdicts)
	verdicts.add_child(head)
	# The government beside the verdicts on a wide sheet, under them on a narrow one.
	var standing := head
	if not wide:
		standing = HFlowContainer.new()
		standing.name = "standing"
		standing.add_theme_constant_override("h_separation", 32)
		standing.add_theme_constant_override("v_separation", 12)
	var government := VBoxContainer.new()
	var shared := in_government.size() > 1
	var partners := PackedStringArray()
	for b in in_government:
		if b != own:
			partners.append(labels[b])
	# Another's government names its parties; a swatch and a figure alone did not say whose.
	var theirs := PackedStringArray()
	for b in in_government:
		theirs.append(labels[b])
	# Of three or more, the first and how many more: the table under it has them in bold, and
	# their seats stand without the sum, on one line with the verdicts.
	var many := not player_governs and theirs.size() > 2
	if many:
		theirs = PackedStringArray([theirs[0], "%d more" % (theirs.size() - 1)])
	var new_head := "The new government: " + " and ".join(theirs) if not theirs.is_empty() else "The new government"
	government.add_child(Palette.caps((together_head(partners) if shared else "Government") if player_governs else new_head))
	government.add_child(blocs_row(labels, now, in_government, "verdict", shared and not many))
	standing.add_child(government)
	# Another's government: its own standing, in ink (the player's is the verdict above).
	if not player_governs and in_government.size() > 1:
		var whole := VBoxContainer.new()
		whole.add_child(Palette.caps(together_word()))  # the one noun, as Parliament's head says the share
		whole.add_child(verdict_figure(str(said[0]), "neither"))
		standing.add_child(whole)
	if standing != head:
		verdicts.add_child(standing)
	# What moved your party's vote since the last election, as Parliament's sheet
	# shows it: the issues by name, beside incomes, time in office and pledges.
	var moved := summed(causes, CAUSES_NIGHT, [vote_moved, 0.0])
	if not moved.is_empty():
		var why := VBoxContainer.new()
		why.name = "night_causes"
		why.add_child(Palette.caps("Approval since " + since))
		why.add_child(causes_grid(moved, "", 3 if wide else 2))
		verdicts.add_child(why)
		for cause in moved:
			night_causes.append([str(cause[0]), Format.signed(float(cause[1]), 1) + " pts"])
	var bottom := HBoxContainer.new()
	bottom.name = "bottom"
	bottom.add_theme_constant_override("separation", 24)
	box.add_child(bottom)
	var house := Control.new()
	house.name = "house"
	house.custom_minimum_size = Vector2(Palette.em(160), Palette.em(200))
	house.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	house.draw.connect(func() -> void: draw_house(house, now, gov, float(majority), house_rows(house.size, now, gov, 44.0), 44.0))
	house.resized.connect(house.queue_redraw)
	house.accessibility_name = house_said(labels, now, gov, majority)  # the drawing in words
	bottom.add_child(house)
	var grid := GridContainer.new()
	grid.name = "results"
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	Palette.rule_rows(grid)
	for heading in ["", "Votes", "Seats", "Change"]:
		var said_over := _cell(heading, Palette.MUTED, heading != "", "caption")
		if heading != "":
			said_over.custom_minimum_size = Vector2(Palette.em(RESULT_COLUMN), 0)
		grid.add_child(said_over)
	for i in labels.size():
		var n := int(now[i]) if i < now.size() else 0
		var was := int(before[i]) if i < before.size() else n
		if n == 0 and was == 0:
			continue
		var swatch := _party_name(i, labels[i])
		_in_government(swatch.get_child(1), i in in_government)
		grid.add_child(swatch)
		grid.add_child(_cell(fmt.percent(votes[i]) if i < votes.size() else "–"))
		grid.add_child(_cell("%d" % n))
		var change := n - was
		# The player's own party's change is good or bad; another's is ink, and grey when nought.
		# As a verdict's word, set with its mark by `_cell`.
		var change_tone := "nothing" if change == 0 else ("neither" if i != own else ("good" if change > 0 else "bad"))
		grid.add_child(_cell(Format.signed(change), change_tone))
	# The table's columns of figures as narrow as their words, so the House beside it
	# keeps its seats large; the names as wide as the longest.
	for cell in grid.get_children():
		if cell is Label and (cell as Label).horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			(cell as Label).custom_minimum_size = Vector2(Palette.em(RESULT_COLUMN), 0)
	bottom.add_child(grid)
	# Which pledges were kept: beside the results where the sheet is wide, else under them.
	if pledged != null:
		(bottom if wide else box).add_child(pledged)
	return box
