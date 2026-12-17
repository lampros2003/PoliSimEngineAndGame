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
##
## Stage S30: "What is moving them" names each law the player has moved from its 2024 setting
## that moves the group (a link to its card), and the answers to questions, where the lumps
## "The government's decisions" and "Where the government stands" stood; every row has its figure
## in points of approval. "Policies that matter most to them" is gone: it showed the size of steps
## not taken.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Chart := preload("res://scripts/chart.gd")
const Bar := preload("res://scripts/bar.gd")
const Format := preload("res://scripts/format.gd")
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
## Stage S30: every row on the card, folded or not, the strongest first: [label, points as a
## fraction, the figure as said]; the laws among them, [policy key, label, points as a fraction];
## the answers' row's points (null while it is not shown).
var rows_listed: Array = []
var laws_listed: Array = []
var answers_listed: Variant = null
## Stage S30: the row for the answers to questions, and how many laws show before the rest fold.
const ANSWERS := "Your answers"
const LAWS_SHOWN := 4
var share_text := ""  # stage S19: the figure beside "Share of voters"
## Stage S30: a group that changes size with policy (refresh's moves["drift"]; {} for one that
## does not), the share it is heading for as shown ("" for none), and its share's catalogue entry
## (set by the screen before build) for the chart of its share over time.
var drift := {}
var heading_text := ""
var share_entry := {}
var _mover_row: HBoxContainer
var _mover_link: Button
var _mover_words: Label
var _mover_target := ""
var _share_chart: Chart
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
var _lines := {}  # stage S30: a row by its id ("driver:0", "law:policy:fuel_duty", "answers")
var _more_laws: Button  # stage S30: "▶  3 more laws"
var _laws_open := false
var _ends: Control
var _nothing: Label
var _homes: GridContainer  # null for an estimated group
var _homes_note: Label
var _stance_note: Label
var _moving_fold: Control  # stage S20: "What is moving them", shown while something is
# Stage S30: "One step up in": the laws in force whose next step would move the group most, from
# `steps_of` (the screen's: [[policy key, label, step, points as a fraction, link]]), asked again
# every half second while the card is open, as the effects table is measured.
const STEPS_TITLE := "One step up in"
const STEPS_WHEN := "IN A YEAR"
var steps_of: Callable
var steps_listed: Array = []  # [label, step, points as a fraction, figure shown]
var _steps_had: Array = []
var _steps: VBoxContainer
var _steps_fold: Control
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


## `node` the board's group node; `drivers` [[plain name, value name]] in order (refresh makes
## their rows).
## Stage S36: the box of the card's name, for the tags of the parties whose base it is.
var _titles: VBoxContainer


## Stage S36: a tag under the group's name for each party whose base it is: the party's colour and
## "Centre-left base". `tags` is [{label, colour}].
func set_bases(tags: Array) -> void:
	if _titles == null:
		return
	var old := _titles.get_node_or_null("bases")
	if old != null:
		_titles.remove_child(old)
		old.queue_free()
	if tags.is_empty():
		return
	var row := HBoxContainer.new()
	row.name = "bases"
	row.add_theme_constant_override("separation", 16)
	for t in tags:
		var tag := HBoxContainer.new()
		tag.name = "base_tag"
		tag.add_theme_constant_override("separation", 8)
		var dot := ColorRect.new()
		dot.color = t["colour"]
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.add_child(dot)
		var words := Label.new()
		words.text = "%s base" % str(t["label"])
		Palette.set_type(words, "caption")
		words.add_theme_font_override("font", Palette.text(600))
		words.add_theme_color_override("font_color", Palette.INK)
		tag.add_child(words)
		row.add_child(tag)
	_titles.add_child(row)


func build(node: Dictionary, the_entry: Dictionary, drivers: Array) -> void:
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
	_titles = titles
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
	Focus.tip(backing, "Of voters")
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
	for i in drivers.size():
		var name := Label.new()
		name.text = str(drivers[i][0])
		_add_line("driver:%d" % i, name)
	# Stage S30: the laws past the strongest few fold, as a policy's other settings do ("More").
	_more_laws = Button.new()
	_more_laws.name = "more_laws"
	_more_laws.theme_type_variation = "Link"
	_more_laws.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_more_laws.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_more_laws.visible = false
	_more_laws.pressed.connect(func() -> void:
		_laws_open = not _laws_open
		_place_laws()
		if is_inside_tree():
			get_tree().call_group("popups", "relayout"))
	moving.add_child(_more_laws)
	_nothing = _muted("Nothing yet")
	_nothing.name = "nothing_moving"
	moving.add_child(_nothing)
	# Stage S15.3: for a belief group, which stance its "Where the government stands" reads.
	_stance_note = _muted("")
	_stance_note.name = "stance_note"
	_stance_note.add_theme_color_override("font_color", Palette.INK)
	_stance_note.visible = false
	moving.add_child(_stance_note)
	_moving_fold = Palette.fold("What is moving them", moving, false, true)  # stage S31: built into the tree when opened
	add_child(_moving_fold)
	var stepping := VBoxContainer.new()
	stepping.add_theme_constant_override("separation", 8)
	stepping.add_child(_ends_row(STEPS_WHEN))
	_steps = VBoxContainer.new()
	_steps.name = "steps"
	_steps.add_theme_constant_override("separation", 8)
	stepping.add_child(_steps)
	_steps_fold = Palette.fold(STEPS_TITLE, stepping, false)
	_steps_fold.visible = false
	add_child(_steps_fold)
	var ask := Timer.new()
	ask.wait_time = 0.5
	ask.autostart = true
	ask.timeout.connect(_update_steps)
	add_child(ask)
	var share := VBoxContainer.new()
	share.add_theme_constant_override("separation", 8)
	_people = Control.new()
	_people.custom_minimum_size = Vector2(0, 4 * 26)
	_people.draw.connect(_draw_people)
	share.add_child(_people)
	# Stage S30: for a group that changes size with policy, what moves it (a link to the law's card,
	# or the stance's name) and its share over time.
	_mover_row = HBoxContainer.new()
	_mover_row.name = "drift_mover"
	_mover_row.add_theme_constant_override("separation", 12)
	_mover_row.visible = false
	var moved_by := Palette.caps("Moved by")
	moved_by.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mover_row.add_child(moved_by)
	_mover_link = Button.new()
	_mover_link.theme_type_variation = "LinkRow"
	_mover_link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mover_link.pressed.connect(func() -> void:
		if _mover_target != "":
			follow.emit(_mover_target))
	_mover_row.add_child(_mover_link)
	_mover_words = Label.new()
	_mover_row.add_child(_mover_words)
	share.add_child(_mover_row)
	_share_chart = Chart.new()
	_share_chart.name = "share_chart"
	_share_chart.fmt = fmt
	_share_chart.entry = share_entry
	_share_chart.custom_minimum_size = Vector2(0, Palette.em(140))
	_share_chart.visible = false
	share.add_child(_share_chart)
	# Stage S13.5: a group estimated from published shares has no households of its own.
	# Stage S19: it says so here, under its share, and has no Households section to open on
	# that one line.
	estimate = str(node.get("estimate", ""))
	if estimate != "":
		pass  # Stage S31: the note "An estimate, from ..." is no longer shown; the group still has no Households.
	var share_fold := Palette.fold("Share of voters", share)
	add_child(share_fold)
	_share_figure = _beside_heading(share_fold, "Share of voters")
	# Stage S30: no "Policies that matter most to them": it showed what a step of each law would do,
	# for laws never moved, and read as what the laws in force were doing.
	if estimate != "":
		return
	var homes := VBoxContainer.new()
	homes.add_theme_constant_override("separation", 8)
	_homes_note = _muted("Loading…")
	homes.add_child(_homes_note)
	_homes = GridContainer.new()
	_homes.name = "households"
	_homes.columns = 4
	_homes.add_theme_constant_override("h_separation", 12)
	_homes.add_theme_constant_override("v_separation", 12)
	homes.add_child(_homes)
	add_child(Palette.fold("Households", homes, false, true))


## Stage S19: a row of "What is moving them": a name 240 px wide and a bar from the middle, green
## to the right (for), red to the left (against). Stage S30: and its figure in points after it.
## Kept by `id`, hidden until refresh shows it.
func _add_line(id: String, name: Control) -> HBoxContainer:
	var line := _bar_line(name, _drivers)
	_lines[id] = line
	return line["line"]


## Stage S30: a row of a name, a bar and its figure, added to `into`: {line, bar, figure}.
func _bar_line(name: Control, into: VBoxContainer) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.visible = false
	name.custom_minimum_size = Vector2(Palette.em(NAME_WIDTH), 0)  # stage S29: a column in ems
	if name is Label:
		(name as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # stage S30: a long name takes two lines
	row.add_child(name)
	var bar := Bar.new()
	bar.custom_minimum_size = Vector2(Palette.em(150), 18)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.set_better("high")  # stage S24: the fills of good and bad, told apart by every sight
	row.add_child(bar)
	var figure := Label.new()
	figure.name = "figure"
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	figure.custom_minimum_size = Vector2(Palette.em(FIGURE_WIDTH), 0)
	row.add_child(figure)
	bar.figure = figure  # stage S22: the figure in its bar's verdict
	into.add_child(row)
	return {"line": row, "bar": bar, "figure": figure}


## Stage S30: the width of a row's figure ("−0.25 pts"), and of its name: the narrowest that
## holds them, so a card beside the board's centre (popup.gd NARROWEST) keeps its rows.
const FIGURE_WIDTH := 88.0
const NAME_WIDTH := 224.0


## Stage S30: a law's row: its name a link to its card (`target`, a board key), or plain words
## where it has no card on the board.
func _law_line(id: String, label: String, target: String) -> void:
	if _lines.has(id):
		return
	var name: Control
	if target != "":
		var button := Button.new()
		button.theme_type_variation = "LinkRow"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = label
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		Focus.tip(button, label)
		button.pressed.connect(func() -> void: follow.emit(target))
		name = button
	else:
		var words := Label.new()
		words.text = label
		name = words
	_add_line(id, name)


## Stage S19: the names of the bars' two ends, over them: "◀ AGAINST" and "FOR ▶".
func _ends_row(over_figures := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(Palette.em(NAME_WIDTH), 0)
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
	var figures := Control.new()  # stage S30: over the figures' column
	figures.custom_minimum_size = Vector2(Palette.em(FIGURE_WIDTH), 0)
	if over_figures != "":
		figures.draw.connect(func() -> void:
			figures.draw_string(Palette.display(600, 1), Vector2(0, Palette.em(12)), over_figures, HORIZONTAL_ALIGNMENT_RIGHT,
				figures.size.x, Palette.type_size("caps"), Palette.MUTED))
	row.add_child(figures)
	return row


## Stage S30: a step's name as wide as its words, short of the column less its step ("+3p").
static func _fit_name(name: HBoxContainer) -> void:
	var link := name.get_child(0) as Control
	if not link is Button or name.size.x <= 0.0:
		return
	var words: float = link.get_theme_font("font").get_string_size((link as Button).text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		link.get_theme_font_size("font_size")).x + link.get_theme_stylebox("normal").get_minimum_size().x
	var room: float = name.size.x - name.get_child(1).get_combined_minimum_size().x - 8.0
	var width := ceilf(minf(words, room))
	if absf(link.custom_minimum_size.x - width) > 0.5:
		link.custom_minimum_size.x = width


## Stage S30: "One step up in", filled from `steps_of` when what it gives has changed; shown only
## with a row (nothing before the effects are measured, and no word that they are being).
func _update_steps() -> void:
	if not steps_of.is_valid() or _steps == null:
		return
	var found: Array = steps_of.call()
	if found == _steps_had:
		return
	var top := 0.0
	for step in found:
		top = maxf(top, absf(float(step[3])))
	var unit: Dictionary = fmt.column(entry, top)
	var full := maxf(top, Format.POINTS_FULL)
	var shown := []
	for step in found:
		if unit.is_empty() or not fmt.too_small(entry, float(step[3]), unit):
			shown.append(step)
	# Stage S30: while the player walks the card by the keyboard, no row or section comes or goes
	# (the order Tab follows stays as it was); the rows there are filled again, the rest waits.
	var rows_now := _step_rows.filter(func(r): return (r["line"] as Control).visible).size()
	if (shown.size() != rows_now or _steps_fold.visible == shown.is_empty()) and _keys_inside():
		if shown.size() < rows_now or rows_now == 0:
			return
		shown = shown.slice(0, rows_now)
	else:
		_steps_had = found
	steps_listed.clear()
	# Stage S30: the rows are kept and filled again in place (they were built anew each time the
	# effects table moved, and a row's link that held the keyboard went with them).
	while _step_rows.size() < shown.size():
		_step_rows.append(_step_row())
	for i in _step_rows.size():
		var row: Dictionary = _step_rows[i]
		var keep := i < shown.size()
		(row["line"] as Control).visible = keep
		if not keep:
			continue
		var step: Array = shown[i]
		var d := float(step[3])
		var said: String = fmt.change_in(entry, d, unit) if not unit.is_empty() else fmt.change(entry, d)
		var label := str(step[1])
		var link: Button = row["link"]
		link.text = label
		link.set_meta("target", str(step[0]) if step.size() < 5 or step[4] else "")
		link.disabled = str(link.get_meta("target")) == ""
		Focus.tip(link, label)
		var amount: Label = row["amount"]
		amount.text = str(step[2])
		Focus.tip(amount, "To " + str(step[5]) if step.size() > 5 and str(step[5]) != "" else "")  # "+1 step" says no setting: its tip does
		var bar: Bar = row["bar"]
		bar.fraction = d / full
		bar.queue_redraw()
		(row["figure"] as Label).text = said
		Focus.tip(bar, said)
		_fit_name(row["name"])
		steps_listed.append([label, str(step[2]), d, said])
	# A row hidden while it held the keyboard hands it to the fold's heading.
	var owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if owner != null and _steps.is_ancestor_of(owner) and not owner.is_visible_in_tree():
		(_steps_fold.get_child(0) as Control).grab_focus()
	_show_fold(_steps_fold, not steps_listed.is_empty())
	if is_inside_tree():
		get_tree().call_group("popups", "relayout")


## Stage S30: true while the keyboard, moved by keys, is in the popup that holds this card.
func _keys_inside() -> bool:
	if not is_inside_tree() or not Focus.keys_last:
		return false
	var owner := get_viewport().gui_get_focus_owner()
	var up: Node = self
	while up != null and not up.is_in_group("popups"):
		up = up.get_parent()
	return owner != null and up != null and (up == owner or up.is_ancestor_of(owner))


## Stage S30: one row of "One step up in", hidden until filled: a link to the law's card, its
## step, a bar and the figure.
var _step_rows: Array = []


func _step_row() -> Dictionary:
	var name := HBoxContainer.new()
	name.add_theme_constant_override("separation", 8)
	name.clip_contents = true  # a long name is cut at the column's edge, the bars kept in line
	var link := Button.new()
	link.theme_type_variation = "LinkRow"
	link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	link.clip_text = true
	link.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	link.pressed.connect(func() -> void:
		if str(link.get_meta("target", "")) != "":
			follow.emit(str(link.get_meta("target"))))
	name.add_child(link)
	var amount := _muted("")
	amount.name = "step"
	amount.mouse_filter = Control.MOUSE_FILTER_PASS
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	amount.custom_minimum_size = Vector2.ZERO
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name.add_child(amount)
	var line := _bar_line(name, _steps)
	name.resized.connect(_fit_name.bind(name))
	line["name"] = name
	line["link"] = link
	line["amount"] = amount
	return line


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
## the bridge's cells(). Stage S30: `moves` the laws moved and the answers (see below).
func refresh(value_of: Callable, before_of: Callable, cells_of: Callable, drivers: Array, moves := {}) -> void:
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
	# Stage S30: a group that changes size with policy: where its share is heading under the laws
	# as they stand (the share now times its target over its size now), after "heading for" (an arrow
	# was read as "was, is"), when the two differ in a printed digit; and what moves it.
	drift = moves.get("drift", {})
	heading_text = ""
	if share != null and not drift.is_empty() and float(drift.get("drift", 0.0)) > 0.0:
		var heading := _share * float(drift["target"]) / float(drift["drift"])
		if fmt.percent(heading) != share_text:
			heading_text = fmt.percent(heading)
			share_text += ", heading for " + heading_text
	var mover: Array = drift.get("mover", ["", ""])
	_mover_row.visible = str(mover[0]) != ""
	_mover_target = str(mover[1])
	_mover_link.visible = _mover_target != ""
	_mover_link.text = str(mover[0])
	_mover_words.visible = _mover_target == ""
	_mover_words.text = str(mover[0])
	_share_figure.text = share_text
	_people.queue_redraw()
	drivers_shown.clear()
	# Stage S30: every row in points of approval: the model's term times the group's slope (its
	# approval for one unit of the term, now). `moves` (from the screen): "slope" and "answers"
	# name rows over the groups; "laws" is [[policy key, label, points as a fraction, link]], the
	# laws moved from 2024 that move this group. A model with no slope shows bars with no figures.
	var slope_cells: Dictionary = cells_of.call(str(moves.get("slope", ""))) if str(moves.get("slope", "")) != "" else {}
	var points := slope_cells.has("values") and index >= 0 and index < (slope_cells["values"] as PackedFloat64Array).size()
	var slope: float = (slope_cells["values"] as PackedFloat64Array)[index] if points else 1.0
	var rows := []  # {id, label, d}
	for i in drivers.size():
		var term := _term(cells_of, str(drivers[i][1]))
		drivers_shown.append([str(drivers[i][0]), term])
		rows.append({"id": "driver:%d" % i, "label": str(drivers[i][0]), "d": term * slope})
	for law in moves.get("laws", []):
		var id := "law:" + str(law[0])
		_law_line(id, str(law[1]), str(law[0]) if law.size() < 4 or law[3] else "")
		rows.append({"id": id, "label": str(law[1]), "d": float(law[2]), "law": str(law[0])})
	if str(moves.get("answers", "")) != "":
		if not _lines.has("answers"):
			var name := Label.new()
			name.text = ANSWERS
			_add_line("answers", name)
		rows.append({"id": "answers", "label": ANSWERS, "d": _term(cells_of, str(moves["answers"])) * slope})
	var top := 0.0
	for r in rows:
		top = maxf(top, absf(float(r["d"])))
	var unit: Dictionary = fmt.column(entry, top) if points else {}
	# Only what is pulling (a figure that would read nought is none), the strongest first.
	var pulling := []
	for r in rows:
		var d := float(r["d"])
		var shows: bool = not fmt.too_small(entry, d, unit) if not unit.is_empty() else absf(d) >= 0.005
		if shows:
			r["said"] = fmt.change_in(entry, d, unit) if not unit.is_empty() else ""
			pulling.append(r)
	pulling.sort_custom(func(a, b): return absf(float(a["d"])) > absf(float(b["d"])))
	var full := maxf(top, Format.POINTS_FULL if points else 0.05)
	var shown := {}
	drivers_listed.clear()
	rows_listed.clear()
	laws_listed.clear()
	answers_listed = null
	for place in pulling.size():
		var r: Dictionary = pulling[place]
		shown[r["id"]] = true
		var line: Dictionary = _lines[r["id"]]
		_drivers.move_child(line["line"], place)
		var bar: Bar = line["bar"]
		bar.fraction = float(r["d"]) / full
		(line["figure"] as Label).text = str(r["said"])
		(line["figure"] as Label).visible = points
		Focus.tip(bar, str(r["said"]) if points else fmt.signed(float(r["d"]), 2))
		bar.queue_redraw()
		rows_listed.append([str(r["label"]), float(r["d"]), str(r["said"])])
		if r.has("law"):
			laws_listed.append([str(r["law"]), str(r["label"]), float(r["d"])])
		elif r["id"] == "answers":
			answers_listed = float(r["d"])
		else:
			drivers_listed.append([str(r["label"]), float(r["d"])])
	var gone := []
	for id in _lines:
		if not shown.has(id):
			(_lines[id]["line"] as Control).visible = false
		if str(id).begins_with("law:") and not shown.has(id) and not moves.get("laws", []).any(func(l): return "law:" + str(l[0]) == id):
			gone.append(id)
	for id in gone:
		# A law moved back to 2024: its row goes.
		(_lines[id]["line"] as Control).queue_free()
		_lines.erase(id)
	_shown_ids = pulling.map(func(r): return str(r["id"]))
	_place_laws()
	_ends.visible = not pulling.is_empty()
	_nothing.visible = pulling.is_empty()
	# Stage S20: no "What is moving them" while nothing is (it stood open on "Nothing yet" in the
	# first month); a group of belief always has where the government stands to show.
	_show_fold(_moving_fold, not pulling.is_empty() or _stance_note.visible)
	_update_steps()


## Stage S30: the rows shown, by id, the strongest first.
var _shown_ids: Array = []


## Stage S30: the rows shown, the laws past the strongest LAWS_SHOWN folded under "N more laws"
## while that fold is shut (only where more than one would fold).
func _place_laws() -> void:
	var laws := _shown_ids.filter(func(id): return str(id).begins_with("law:"))
	var folding := laws.size() > LAWS_SHOWN + 1
	var rest: Array = laws.slice(LAWS_SHOWN) if folding else []
	for id in _shown_ids:
		if _lines.has(id):
			(_lines[id]["line"] as Control).visible = _laws_open or not rest.has(id)
	_more_laws.visible = folding
	if folding:
		var words := "%d more laws" % rest.size()
		_more_laws.text = ("▼  " if _laws_open else "▶  ") + words  # the folds' own triangles
		_more_laws.accessibility_name = words + (", expanded" if _laws_open else ", collapsed")


## Stage S30: a row over the groups, this group's cell; nought where there is none.
func _term(cells_of: Callable, name: String) -> float:
	var cells: Dictionary = cells_of.call(name)
	var all: PackedFloat64Array = cells.get("values", PackedFloat64Array())
	return all[index] if index >= 0 and index < all.size() else 0.0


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
	# Stage S30: a group that changes size with policy: its share over time, under its hundred figures.
	if not drift.is_empty() and share_row != "":
		_share_chart.series = [{"row": share_row, "label": _title_text, "values": series_of.call(share_row), "color": Palette.BLUE}]
		_share_chart.set_data(steps, [])
		_share_chart.visible = _share_chart.worth_showing()
	else:
		_share_chart.visible = false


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
	# Stage S30: across the card as the popup made it (narrower beside the board's centre).
	var across := custom_minimum_size.x if custom_minimum_size.x > 0.0 else Palette.em(popup_width()) - 48.0
	# Stage S30: four across where four tiles fit, else three (a card beside the board's centre).
	_homes.columns = 4 if across >= 4.0 * Palette.em(HouseholdTile.TILE_WIDTH) + 3.0 * 12.0 else 3
	var room := (across - (_homes.columns - 1) * 12.0) / float(_homes.columns) - HouseholdTile.EDGES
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
	const TILE_WIDTH := 120.0  # stage S30: the least a tile takes ("+0.6% in a year" whole)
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

	func _init() -> void:
		custom_minimum_size = Vector2(Palette.em(TILE_WIDTH), 208)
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
		note.text = "%s a month before rent or mortgage" % GroupCardWords.whole(fmt, monthly)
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
