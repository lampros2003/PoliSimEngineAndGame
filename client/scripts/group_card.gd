extends VBoxContainer
## Stage S13.4: an interest group's popup. Its name and pictogram; its approval (the share
## of its likely voters who back the government) large, with the month's change; its
## history against the national rating; its share of the electorate as a hundred figures;
## what is moving it (the five drivers of its vote, as signed bars with plain names); the
## policies that move it most (each opens its popup); and eight of its households, drawn as
## figures, each opening to its account for the year.
##
## Stage S19: bars and figures in place of sentences. "What is moving them" lists only what is
## pulling, the strongest first; the policies that matter are bars for and against, as the
## drivers are; the share of the electorate is a figure beside its heading over the hundred
## figures; an estimated group says where its estimate comes from there, and has no Households
## section; a household's tile says its income's change as a mark and a figure, on rows that
## line up from tile to tile.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Chart := preload("res://scripts/chart.gd")
const Bar := preload("res://scripts/bar.gd")
const PoliticsPanel := preload("res://scripts/politics_panel.gd")  # stage S26: hang_mark, the rule for a row of tiles
## Stage S26: the period of a household's change in income, after its figure ("−0.5% in a year").
const IN_A_YEAR := " in a year"

## A board key to open ("policy:..."), or a household record to show.
signal follow(target: String)
signal household_opened(record: Dictionary)

var fmt: RefCounted
## True for two columns (set before build).
var wide := false
var key := ""  # the board's group key
var row := ""  # its approval row
var share_row := ""
var entry := {}  # the approval row's catalogue entry
var index := -1  # its place in the group dimension
var chart: Chart
## For tests: what is shown.
var approval_text := ""
var drivers_shown: Array = []  # every driver, [plain name, value], in the model's order
var drivers_listed: Array = []  # stage S19: those on the card (not nought), the strongest first
var movers_listed: Array = []  # stage S19: the policies on the card, [label, bar from -1 to 1]
var share_text := ""  # stage S19: the figure beside "Share of the electorate"
var records: Array = []  # the households shown
var estimate := ""  # stage S13.5: where an estimated group's membership comes from
var _note := ""
var _figure: Label
var _change: Label
## Stage S26: the word for the group's backing of the government: "Approval" where the player's
## party governs alone, "Coalition" where more than one governs (the governing parties' share, as Parliament's
## head names it); set by the screen (PoliticsPanel.approval_word) before refresh.
var word := "Approval"
var _word_label: Label
var _note_label: Label
var _share_figure: Label
var _people: Control
var _share := 0.0
var _drivers: VBoxContainer
var _driver_rows: Array = []  # a row to a driver, in the model's order
var _ends: Control
var _nothing: Label
var _homes: GridContainer  # null for an estimated group
var _homes_note: Label
var _stance_note: Label
var _moving_fold: Control  # stage S20: "What is moving them", shown while something is
## For the checks: what the stance line says ("" for a group no stance moves).
var stance_text := ""


## Stage S15.3: the stance a belief group answers to, and where the government stands on it.
func set_stance(words: String) -> void:
	var first := stance_text == "" and words != ""
	stance_text = words
	if _stance_note != null:
		_stance_note.text = words
		_stance_note.visible = words != ""
		# A group of belief opens on what moves it: where the government stands.
		var fold := find_child("fold_what_is_moving_them", false, false)
		if words != "" and fold != null:
			fold.visible = true  # stage S20: it has the stance to show
		if first and fold != null and fold.has_meta("fold"):
			for other in get_children():
				if other != fold and other.has_meta("fold"):
					(other.get_meta("fold") as Callable).call(false)
			(fold.get_meta("fold") as Callable).call(true)


## `node` the board's group node; `drivers` [[plain name, value name]] in order; `movers`
## [[policy key, label, signed strength, measured]], strongest first.
func build(node: Dictionary, the_entry: Dictionary, drivers: Array, movers: Array) -> void:
	key = str(node["key"])
	row = str(node["row"])
	share_row = str(node.get("share", ""))
	entry = the_entry
	_note = str(node.get("note", ""))
	add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	add_child(head)
	var badge := TextureRect.new()
	badge.texture = Palette.sized(node.get("icon"), 56)
	badge.custom_minimum_size = Vector2(56, 56)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.self_modulate = Palette.INK
	head.add_child(badge)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Palette.caps("Group of voters"))
	var title := Label.new()
	title.text = str(node["label"])
	_title_text = title.text
	title.theme_type_variation = "Title"
	titles.add_child(title)
	var figures := HBoxContainer.new()
	figures.add_theme_constant_override("separation", 16)
	add_child(figures)
	# Stage S21: the name and the figure stay above the part of the popup that scrolls (opening
	# Households at 1366x768 scrolled them off the top).
	set_meta("head", [head, figures])
	_figure = Label.new()
	_figure.name = "approval"
	_figure.theme_type_variation = "Figure"
	Palette.set_type(_figure, "headline")  # stage S29: sizes by kind
	figures.add_child(_figure)
	var side := VBoxContainer.new()
	side.size_flags_vertical = Control.SIZE_SHRINK_END
	side.add_theme_constant_override("separation", 0)
	figures.add_child(side)
	# Stage S13.5: approval counts only those who would vote, as a poll does.
	# Stage S22: named by its one name, as Parliament's header and the top bar name it (it read
	# "back the government" here, "back you" on a household and "Approval" on the board).
	var backing := Palette.caps("Approval")
	backing.name = "approval_word"
	_word_label = backing  # stage S26: kept, as the popup moves the card's head out of the card
	Focus.tip(backing, "Of those who would vote")
	backing.mouse_filter = Control.MOUSE_FILTER_PASS
	side.add_child(backing)
	_change = Label.new()
	_change.add_theme_font_override("font", Palette.text(600))
	side.add_child(_change)
	_note_label = _muted("")
	_note_label.visible = false
	add_child(_note_label)
	# Stage S14.1: one column of sections, one open at a time, so the popup fits the screen.
	chart = Chart.new()
	chart.fmt = fmt
	chart.entry = entry
	chart.custom_minimum_size = Vector2(0, Palette.em(180))  # stage S29: taller with its words
	add_child(Palette.fold("History", chart, true))
	var moving := VBoxContainer.new()
	moving.add_theme_constant_override("separation", 8)
	# Stage S19: the two ends of the bars are named over them; a row to a driver, of which only
	# those pulling are shown, the strongest first (refresh); none pulling, two words say so.
	_ends = _ends_row()
	moving.add_child(_ends)
	_drivers = VBoxContainer.new()
	_drivers.add_theme_constant_override("separation", 8)
	moving.add_child(_drivers)
	for d in drivers:
		var name := Label.new()
		name.text = str(d[0])
		var line := _bar_row(name, 0.0)
		_driver_rows.append(line)
		_drivers.add_child(line)
	_nothing = _muted("Nothing yet")
	_nothing.name = "nothing_moving"
	moving.add_child(_nothing)
	# Stage S15.3: for a belief group, which stance its "Where the government stands" reads.
	_stance_note = _muted("")
	_stance_note.name = "stance_note"
	_stance_note.add_theme_color_override("font_color", Palette.INK)
	_stance_note.visible = false
	moving.add_child(_stance_note)
	_moving_fold = Palette.fold("What is moving them", moving)
	add_child(_moving_fold)
	var share := VBoxContainer.new()
	share.add_theme_constant_override("separation", 8)
	_people = Control.new()
	_people.custom_minimum_size = Vector2(0, 4 * 26)
	_people.draw.connect(_draw_people)
	share.add_child(_people)
	# Stage S13.5: a group estimated from published shares has no households of its own.
	# Stage S19: it says so here, under its share, and has no Households section to open on
	# that one line.
	estimate = str(node.get("estimate", ""))
	if estimate != "":
		var from := _muted("An estimate, from %s." % estimate)
		from.name = "estimate_note"
		from.set_meta("content", true)  # the model's own account of the estimate
		share.add_child(from)
	var share_fold := Palette.fold("Share of the electorate", share)
	add_child(share_fold)
	_share_figure = _beside_heading(share_fold, "Share of the electorate")
	if not movers.is_empty():
		# Stage S19: a bar for or against, as the drivers have, its length the policy's weight
		# with them (a sentence to a policy said only "wins them over" or "loses them").
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 8)
		var shown: Array = movers.slice(0, 5)
		var top := 0.0
		for m in shown:
			if m[3]:
				top = maxf(top, absf(float(m[2])))
		if top > 0.0:
			list.add_child(_ends_row())
		for m in shown:
			var button := Button.new()
			button.theme_type_variation = "LinkRow"
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.text = str(m[1])
			button.clip_text = true
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			Focus.tip(button, str(m[1]))
			var target := str(m[0])
			button.pressed.connect(func() -> void: follow.emit(target))
			var measured: bool = m[3] and top > 0.0
			var pull: float = float(m[2]) / top if measured else 0.0
			list.add_child(_bar_row(button, pull, measured))
			movers_listed.append([str(m[1]), pull])
		add_child(Palette.fold("Policies that matter most to them", list))
	if estimate != "":
		return
	var homes := VBoxContainer.new()
	homes.add_theme_constant_override("separation", 8)
	_homes_note = _muted("Finding some of their households…")
	homes.add_child(_homes_note)
	_homes = GridContainer.new()
	_homes.name = "households"
	_homes.columns = 4
	_homes.add_theme_constant_override("h_separation", 12)
	_homes.add_theme_constant_override("v_separation", 12)
	homes.add_child(_homes)
	add_child(Palette.fold("Households", homes))


## Stage S19: a row of the two bar tables (what is moving them, the policies that matter): a
## name 240 px wide and a bar from the middle, green to the right (for), red to the left
## (against); `with_bar` false leaves the name alone (a policy whose pull is not measured).
func _bar_row(name: Control, fraction: float, with_bar := true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	name.custom_minimum_size = Vector2(Palette.em(240), 0)  # stage S29: a column in ems
	row.add_child(name)
	if with_bar:
		var bar := Bar.new()
		bar.custom_minimum_size = Vector2(Palette.em(150), 18)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.up_colour = Palette.BETTER  # stage S24: the fills of good and bad, told apart by every sight
		bar.down_colour = Palette.WORSE
		bar.fraction = fraction
		row.add_child(bar)
	return row


## Stage S19: the names of the bars' two ends, over them: "◀ AGAINST" and "FOR ▶".
func _ends_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(Palette.em(240), 0)
	row.add_child(gap)
	var ends := Control.new()
	ends.name = "ends"
	ends.custom_minimum_size = Vector2(Palette.em(150), Palette.em(16))
	ends.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ends.draw.connect(func() -> void:
		var caps := Palette.display(600, 1)
		var px := Palette.type_size("caps")
		ends.draw_string(caps, Vector2(0, Palette.em(12)), "◀  AGAINST", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)
		ends.draw_string(caps, Vector2(0, Palette.em(12)), "FOR  ▶", HORIZONTAL_ALIGNMENT_RIGHT, ends.size.x, px, Palette.MUTED))
	row.add_child(ends)
	return row


## Stage S19: a figure beside a fold's heading, where it is read with the section open or
## shut (the heading is the fold's own button: the figure stands on it, after its words).
func _beside_heading(fold: Control, title: String) -> Label:
	var head: Button = fold.get_child(0)
	var figure := Label.new()
	figure.add_theme_font_override("font", Palette.display(600, 1))
	Palette.set_type(figure, "body")
	figure.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := Palette.display(600, 1).get_string_size("▼   " + title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("caps")).x
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		figure.set_anchor_and_offset(side, 0.0, ceilf(words) + 16.0)
	figure.set_anchor_and_offset(SIDE_TOP, 0.0, 0.0)
	figure.set_anchor_and_offset(SIDE_BOTTOM, 1.0, 0.0)
	head.add_child(figure)
	return figure


## The popup's width for this content.
func popup_width() -> float:
	return 640.0  # stage S14.1: one column, as every popup


func _muted(words: String) -> Label:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = "Muted"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(Palette.em(300), 0)
	return label


## The approval, its change, the share and the drivers as they stand. `cells_of(name)` is
## the bridge's cells().
func refresh(value_of: Callable, before_of: Callable, cells_of: Callable, drivers: Array) -> void:
	var now: Variant = value_of.call(row)
	var was: Variant = before_of.call(row)
	var silent := now != null and absf(float(now)) < 0.0005 and _note != ""
	approval_text = "–" if silent or now == null else fmt.value(entry, now, true, false)
	_figure.text = approval_text
	_note_label.text = _note
	_note_label.visible = silent
	# Stage S13.6: before the first month has run there is no figure yet, and it says so.
	# Stage S20: in the first month there is no month to change from, and nothing is said; a
	# change is in the headline's own unit and places, as the tables have it ("+0.20 pts").
	# Stage S22: the sign and the figure in the good or bad colour, no arrow beside the sign; a
	# month it did not move is a muted nought in the figure's own form ("0.00 pts on last month").
	_change.text = "awaiting the first month's figures" if now == null else ("" if was == null else fmt.nought(entry, now) + " on last month")
	Palette.verdict(_change, "nothing")
	if not _change.has_meta("mark_hangs"):
		PoliticsPanel.hang_mark(_change)  # stage S26: flush under its heading, the mark in the gap before it
	if _word_label != null and _word_label.text != word.to_upper():
		_word_label.text = word.to_upper()
	var said: String = fmt.figure_change(entry, now, float(now) - float(was)) if now != null and was != null else "no change"
	if not silent and said != "no change":
		var d := float(now) - float(was)
		_change.text = said + " on last month"
		Palette.verdict(_change, Bar.verdict("high", d))  # stage S25: with its mark
	elif silent:
		_change.text = ""
	var share: Variant = value_of.call(share_row) if share_row != "" else null
	_share = float(share) if share != null else 0.0
	# Stage S19: the share as a figure beside the heading; the hundred figures under it show it.
	share_text = fmt.percent(_share) if share != null else "–"
	_share_figure.text = share_text
	_people.queue_redraw()
	drivers_shown.clear()
	var values := []
	for d in drivers:
		var cells: Dictionary = cells_of.call(str(d[1]))
		var all: PackedFloat64Array = cells.get("values", PackedFloat64Array())
		values.append(all[index] if index >= 0 and index < all.size() else 0.0)
		drivers_shown.append([str(d[0]), float(values[-1])])
	var top := 0.05  # a pull smaller than this never fills a bar
	for v in values:
		top = maxf(top, absf(v))
	# Stage S19: only the drivers that are pulling (a pull that would read "0.00" is none), the
	# strongest first; the pull itself is told under the pointer (it has no unit to say it in).
	var pulling := []
	for i in mini(values.size(), _driver_rows.size()):
		_driver_rows[i].visible = absf(values[i]) >= 0.005
		if _driver_rows[i].visible:
			pulling.append(i)
	pulling.sort_custom(func(a, b): return absf(values[a]) > absf(values[b]))
	drivers_listed.clear()
	for place in pulling.size():
		var i: int = pulling[place]
		var line: HBoxContainer = _driver_rows[i]
		_drivers.move_child(line, place)
		var bar: Bar = line.get_child(1)
		bar.fraction = values[i] / top
		Focus.tip(bar, fmt.signed(values[i], 2))  # stage S23: a pull on a vote has no unit
		bar.queue_redraw()
		drivers_listed.append([str(drivers[i][0]), float(values[i])])
	_ends.visible = not pulling.is_empty()
	_nothing.visible = pulling.is_empty()
	# Stage S20: no "What is moving them" while nothing is (it stood open on "Nothing yet" in the
	# first month); a group of belief always has where the government stands to show.
	_show_fold(_moving_fold, not pulling.is_empty() or _stance_note.visible)


## The approval's history, with the national rating (`national`, [row, label]) to compare.
## Stage S22: the two lines are named for whose approval each is: the group's ("Pensioners")
## and the nation's ("United Kingdom", the scenario's country, as the top bar names it), where
## they were "Approval" and "The country".
func show_history(steps: PackedInt64Array, series_of: Callable, national: Array) -> void:
	chart.series = [{"row": row, "label": _title_text, "values": series_of.call(row), "color": Palette.BLUE}]
	if not national.is_empty():
		var nation := _country()
		chart.series.append({"row": national[0], "label": nation if nation != "" else str(national[1]), "values": series_of.call(str(national[0])), "color": Palette.MUTED, "removable": false})  # stage S27: a comparison, in no verdict's ink (chart.gd COMPARE)
	chart.set_data(steps, [])
	# Stage S20: no History section until there are two months to join (it opened on a lone dot
	# in an empty frame); the section that stands open in its place is the next one.
	_show_fold(chart.get_parent() as Control, chart.worth_showing())


## Stage S22: the nation's name, the scenario's `country` (found with the screen's `play` among
## the card's ancestors); "" when the card is not on the screen.
func _country() -> String:
	var up := get_parent()
	while up != null:
		var play: Variant = up.get("play")
		if play is Dictionary and str((play as Dictionary).get("country", "")) != "":
			return str(play["country"])
		up = up.get_parent()
	return ""


var _title_text := ""  # stage S22: the group's name, as its title has it


## Stage S20: a section in the popup only while it has something to show; when the one that
## stood open goes, the first other section there is opens in its place.
func _show_fold(fold: Control, worth: bool) -> void:
	if fold == null or fold.visible == worth:
		return
	fold.visible = worth
	if worth:
		return
	(fold.get_meta("fold") as Callable).call(false)
	var open := false
	for child in get_children():
		if child.has_meta("fold") and (child as Control).visible and (child.get_child(1) as Control).visible:
			open = true
	if not open:
		for child in get_children():
			if child != fold and child.has_meta("fold") and (child as Control).visible:
				(child.get_meta("fold") as Callable).call(true)
				break
	if is_inside_tree():
		get_tree().call_group("popups", "relayout")


## A hundred figures in four rows, the group's share of them in ink.
func _draw_people() -> void:
	var filled := int(roundf(_share * 100.0))
	var per_row := 25
	var cell := minf(_people.size.x / per_row, 24.0)
	for i in 100:
		var at := Vector2((i % per_row) * cell + cell / 2.0, (i / per_row) * 26.0 + 4.0)
		GroupCardWords.person(_people, at, cell * 0.3, Palette.INK if i < filled else Palette.RULE)


## The sample households, each as a tile; `house` is [play.web] household, `words` the
## labels of the region and household-type dimensions: {column: PackedStringArray}.
## What the fold says when no household comes back. Stage S17: after a game is loaded the
## engine has no household figures until a month has run, and the screen says so.
var none_found := "No households found."


func show_households(found: Array, house: Dictionary, words: Dictionary) -> void:
	records = found
	if _homes == null:
		return  # stage S19: an estimated group has no Households section
	for child in _homes.get_children():
		child.queue_free()
	_homes_note.text = none_found
	_homes_note.visible = found.is_empty()
	var tiles: Array[HouseholdTile] = []
	for record in found:
		var tile := HouseholdTile.new()
		tile.fmt = fmt
		tile.word = word
		tile.set_record(record, house, words)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # stage S19: four across the card, no wider gap at its right
		tile.pressed.connect(func() -> void: household_opened.emit(record))
		_homes.add_child(tile)
		tiles.append(tile)
	# Stage S19: every tile keeps the same rows, so they read across: two lines for the region
	# or the kind only if one of these tiles needs two, a row for the change only if one has a
	# change to say.
	var room := (maxf(size.x, Palette.em(popup_width()) - 48.0) - 3.0 * 12.0) / 4.0 - HouseholdTile.EDGES
	var place_lines := 1
	var kind_lines := 1
	var any_change := false
	for tile in tiles:
		place_lines = maxi(place_lines, HouseholdTile.split(tile.place, Palette.text(600), room).size())
		kind_lines = maxi(kind_lines, HouseholdTile.split(tile.kind, Palette.text(400), room).size())
		any_change = any_change or tile.change_said != ""  # stage S26: a nought is said too, muted
	for tile in tiles:
		tile.set_rows(place_lines, kind_lines, any_change)


## A household as a tile: a figure per adult and a smaller one per child, its region and
## kind in words, its net income a year with the change on a year before, and how likely
## its adults are to back the government.
## Stage S19: each fact has its own row at the same height on every tile (the region and the
## kind two lines each, used or not), so the tiles read across as a table; the change in income
## is a signed figure in the colour of a rise or a fall ("−0.5%"), nothing when there is
## none; the last row is the headline's own word and figure ("Approval 11%").
class HouseholdTile extends Button:
	const LINE := 17.0  # from one line of words to the next
	const GAP := 3.0  # more between one fact and the next
	const EDGES := 17.0  # the tile's width that is not for words: its margins and its shadow
	## The rows this tile keeps, as its neighbours do (set_rows).
	var place_lines := 2
	var kind_lines := 2
	var change_row := true
	var fmt: RefCounted
	var adults := 1
	var children := 0
	var place := ""
	var kind := ""
	var income := ""
	var change := 0.0  # the income's change on a year before, as a fraction
	var change_said := ""  # its size and period ("−0.5% in a year"; stage S26: "0.0% in a year", muted), or "" for none
	var backing := ""
	var word := "Approval"  # stage S26: the card's word for the backing (GroupCard.word)
	var vote_note := ""

	func _init() -> void:
		custom_minimum_size = Vector2(Palette.em(120), 208)
		flat = true
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func set_record(record: Dictionary, house: Dictionary, words: Dictionary) -> void:
		adults = int(record.get(str(house.get("adults", "adults")), 1))
		children = int(record.get(str(house.get("children", "children")), 0))
		place = GroupCardWords.word(record, str(house.get("region", "")), words)
		kind = GroupCardWords.word(record, str(house.get("type", "")), words)
		var net: float = float(record.get(str(house.get("net_income", "")), 0.0)) * fmt.steps_per_year
		income = GroupCardWords.whole(fmt, net) + " a year"
		var told := PackedStringArray(["%s, %s" % [kind, place]])
		var moved: Variant = record.get(str(house.get("change", "")))
		if moved != null:
			change = float(moved)
			var by: String = fmt.percent(absf(change))
			# Stage S26: with its period, in a few words: the card's head says "on last month", and
			# this is on a year ago. A change that rounds to nought is a muted nought, so every
			# tile's line stands at the same height (the line was dropped).
			change_said = fmt.percent_change(change) + IN_A_YEAR  # stage S23: format's rule
			if fmt.is_nought(by):
				change = 0.0
			else:
				told.append("Income %s %s on a year ago" % ["up" if change > 0.0 else "down", by])
		var support: Variant = record.get(str(house.get("support", "")))
		if support != null:
			# Stage S13.5: the chance an adult here votes for the government, counting those who
			# would not vote, so it reads lower than the group's approval (of those who would).
			# Stage S22: by the one name for backing the government, the headline's ("9% back you"
			# was a fourth name for it).
			backing = "%s %s" % [word, fmt.percent(float(support), 0)]  # stage S26: the card's word
			vote_note = "Counting those who would not vote"
			told.append(vote_note)
		Focus.tip(self, "\n".join(told))
		# Stage S24: a tile of drawn words: a screen reader is told them, as the eye reads them.
		var spoken := PackedStringArray([kind, place, income])
		if change_said != "":
			spoken.append("income " + (fmt.spoken_change(change_said.trim_suffix(IN_A_YEAR)) + IN_A_YEAR if change != 0.0 else "unchanged" + IN_A_YEAR))
		if backing != "":
			spoken.append(backing)
		accessibility_name = ", ".join(spoken)

	## How many lines the region and the kind have, and whether the change has a row: the same
	## on every tile shown together. The tile is as tall as its rows.
	func set_rows(for_place: int, for_kind: int, with_change: bool) -> void:
		place_lines = for_place
		kind_lines = for_kind
		change_row = with_change
		var facts := 4 + (1 if change_row else 0)
		var lines := place_lines + kind_lines + facts - 2
		custom_minimum_size.y = _first() + (lines - 1) * _line() + (facts - 1) * _gap() + roundf(18.0 * Palette.text_scale)
		queue_redraw()

	## Stage S29: the rows of words grow with the text; the people over them keep their size.
	func _line() -> float:
		return roundf(LINE * Palette.text_scale)

	func _gap() -> float:
		return roundf(GAP * Palette.text_scale)

	## The first line of words' baseline, under the people's rule at 56.
	func _first() -> float:
		return 56.0 + roundf(20.0 * Palette.text_scale)

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(box.position + Vector2(3, 3), box.size - Vector2(3, 3)), Palette.SHADOW)
		draw_rect(Rect2(box.position, box.size - Vector2(3, 3)), Palette.PAPER if not is_hovered() else Palette.CARD)
		draw_rect(Rect2(box.position, box.size - Vector2(3, 3)), Palette.INK, false, 2.0 if is_hovered() or has_focus() else 1.0)
		# The people: adults full height, children two thirds, standing on one line.
		var count := adults + children
		var step := minf(26.0, (size.x - 20.0) / maxf(count, 1))
		var x := (size.x - 3.0 - step * count) / 2.0 + step / 2.0
		for i in count:
			var s := 9.0 if i < adults else 6.0
			GroupCardWords.person(self, Vector2(x, 54.0 - s * 3.45), s, Palette.INK)
			x += step
		draw_line(Vector2(10, 56), Vector2(size.x - 13, 56), Palette.RULE, 1.0)
		var y := _first()
		_words(place, Palette.text(600), Palette.INK, y, place_lines)
		y += place_lines * _line() + _gap()
		_words(kind, Palette.text(400), Palette.MUTED, y, kind_lines)
		y += kind_lines * _line() + _gap()
		_words(income, Palette.text(600), Palette.INK, y, 1)
		y += _line() + _gap()
		if change_said != "":
			# Stage S22: the change's sign and size in the colour of a rise or a fall, as every change
			# is said ("+3.6%"; a drawn triangle stood where the sign should be).
			# Stage S25: with its mark before it (Palette.draw_verdict), the words moved past its room.
			# Stage S26: inside a box the mark keeps its room (the tile's edge is too near to hang it);
			# a nought is muted and has no mark, at the same place as a change's words.
			var px := Palette.type_size("tile")
			var room := Palette.mark_room(px)
			Palette.draw_verdict(self, Palette.text(600), Vector2(8 + room, y), change_said, HORIZONTAL_ALIGNMENT_LEFT, size.x - EDGES - room, px,
				"nothing" if change == 0.0 else ("good" if change > 0.0 else "bad"))
		if change_row:
			y += _line() + _gap()
		_words(backing, Palette.text(400), Palette.MUTED, y, 1)

	## Words too long for `room` on one line, cut in two between words; else as they are.
	static func split(words: String, font: Font, room: float) -> PackedStringArray:
		var px := Palette.type_size("tile")
		if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room or not words.contains(" "):
			return PackedStringArray([words])
		var each: PackedStringArray = words.split(" ")
		var cut: int = each.size() - 1
		while cut > 1 and font.get_string_size(" ".join(each.slice(0, cut)), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			cut -= 1
		return PackedStringArray([" ".join(each.slice(0, cut)), " ".join(each.slice(cut))])

	## Words from `y` down, on at most `most` lines; a line still too long for the tile is set
	## a size smaller, down to 12 px.
	func _words(words: String, font: Font, colour: Color, y: float, most: int) -> void:
		var room := size.x - EDGES
		var parts := split(words, font, room) if most > 1 else PackedStringArray([words])
		for part in parts:
			var px := Palette.type_size("tile")
			while font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room and px > Palette.type_size("tile_least"):
				px -= 1
			draw_string(font, Vector2(8, y), part, HORIZONTAL_ALIGNMENT_LEFT, room, px, colour)
			y += _line()


## Words for a household's data columns, and its pictogram.
class GroupCardWords:
	## A data column read in words through a dimension's labels: `spec` is "column:dim".
	static func word(record: Dictionary, spec: String, words: Dictionary) -> String:
		var column := spec.get_slice(":", 0)
		var labels: PackedStringArray = words.get(column, PackedStringArray())
		var code := int(record.get(column, -1))
		return labels[code] if code >= 0 and code < labels.size() else ""

	## An amount in minor units as whole pounds (or whatever the currency is): £9,894.
	static func whole(fmt: RefCounted, minor_units: float) -> String:
		var amount := minor_units / float(fmt.minor)
		return ("−" if amount < -0.5 else "") + fmt.with_symbol(fmt.grouped(roundf(absf(amount))))

	## A pictogram of a person about 3.5 times `s` tall, its head's top at `top`.
	static func person(canvas: CanvasItem, top: Vector2, s: float, colour: Color) -> void:
		canvas.draw_circle(top + Vector2(0, s * 0.75), s * 0.62, colour, true, -1.0, true)
		var body := Rect2(top + Vector2(-s * 0.85, s * 1.55), Vector2(s * 1.7, s * 1.9))
		canvas.draw_rect(body, colour)
		canvas.draw_circle(body.position + Vector2(s * 0.85, 0), s * 0.85, colour, true, -1.0, true)


## A household's account for the year: each line of `house.account` (a "-" in front is
## taken away), then its net income. `lines` and `net` are kept for tests.
class HouseholdAccount extends VBoxContainer:
	var lines: Array = []  # [label, signed amount in minor units a year]
	var net := 0.0
	var change_said := ""  # stage S21: the income's change as shown beside it ("+3.6%"), or ""

	func build(record: Dictionary, house: Dictionary, entries: Dictionary, fmt: RefCounted, words: Dictionary) -> void:
		add_theme_constant_override("separation", 12)
		var kind := Palette.caps("A household's year")
		add_child(kind)
		var title := Label.new()
		title.theme_type_variation = "Title"
		title.text = GroupCardWords.word(record, str(house.get("type", "")), words)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(title)
		set_meta("head", [kind, title])  # stage S21: above the part of the popup that scrolls
		var place := Label.new()
		place.theme_type_variation = "Muted"
		var adults := int(record.get(str(house.get("adults", "adults")), 1))
		var children := int(record.get(str(house.get("children", "children")), 0))
		place.text = "%s · %d %s%s" % [GroupCardWords.word(record, str(house.get("region", "")), words), adults,
			"adult" if adults == 1 else "adults", "" if children == 0 else ", %d %s" % [children, "child" if children == 1 else "children"]]
		add_child(place)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 24)
		grid.add_theme_constant_override("v_separation", 8)
		Palette.rule_rows(grid)
		add_child(grid)
		var total := 0.0
		for spec in house.get("account", []):
			var name := str(spec).trim_prefix("-")
			var sign := -1.0 if str(spec).begins_with("-") else 1.0
			var amount := float(record.get(name, 0.0)) * sign
			total += amount
			var label := str(entries.get(name, {}).get("label", name))
			lines.append([label, amount])
			_line(grid, label, amount, fmt, false)
		var monthly := float(record.get(str(house.get("net_income", "")), 0.0))
		net = monthly * fmt.steps_per_year
		_line(grid, "Net income", net, fmt, true)
		# Stage S21: under the net income, its change on a year before as the tile says it ("+3.6%",
		# in the colour of a rise or a fall), and the month's in whole pounds, as every other
		# figure here ("£2,431 a month", where it was "£2,431.54").
		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 12)
		add_child(foot)
		var moved: Variant = record.get(str(house.get("change", "")))
		change_said = ""
		if moved != null:
			var by: String = fmt.percent(absf(float(moved)))
			# Stage S26: with its period, as the tile says it ("−0.5% in a year"); a nought is muted.
			change_said = fmt.percent_change(float(moved)) + IN_A_YEAR  # stage S22: the sign, no arrow; stage S23: format's rule
			var change := Label.new()
			change.name = "income_change"
			change.text = change_said
			change.add_theme_font_override("font", Palette.text(600))
			if fmt.is_nought(by):
				Palette.verdict(change, "nothing")
			else:
				Focus.tip(change, "Income %s %s on a year ago" % ["up" if float(moved) > 0.0 else "down", by])
				change.mouse_filter = Control.MOUSE_FILTER_PASS
				Palette.verdict(change, "good" if float(moved) > 0.0 else "bad")  # stage S25: with its mark
			foot.add_child(change)
		var note := Label.new()
		note.theme_type_variation = "Muted"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(Palette.em(300), 0)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.text = "%s a month, before housing costs" % GroupCardWords.whole(fmt, monthly)
		foot.add_child(note)

	func _line(grid: GridContainer, label: String, amount: float, fmt: RefCounted, strong: bool) -> void:
		var name := Label.new()
		name.text = label
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := Label.new()
		value.text = GroupCardWords.whole(fmt, amount)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size = Vector2(Palette.em(160), 0)
		if strong:
			for l in [name, value]:
				l.add_theme_font_override("font", Palette.display(500))
				Palette.set_type(l, "verdict")
		grid.add_child(name)
		grid.add_child(value)
