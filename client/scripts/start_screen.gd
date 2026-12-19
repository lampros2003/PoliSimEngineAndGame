extends PanelContainer
## Stage S7.1: the start screen. The player picks a scenario (every scenario file with a
## `[play] title` under the game's models folder) and any mods for its model (folders with
## a mod.toml, in the game's mods folder and the player's own), then starts a new game or
## continues the saved one. Shown when the client starts without `--scenario`. Stage S13.2: a
## card of the board's stock on the paper, with a row of the areas' pictograms over the title.
## Stage S32: the game is English, so the card has no language choice; a scenario with
## `listed = false` (Valmora) is not offered. With one country the card names it and its
## summary in plain words; a list stands there only when there is more than one to choose.
## Stage S43.5: scenarios of one title that each play a wing of a party (`[play] wing`) are one
## choice in the list; under its summary their wings stand as rows of a table, one of them chosen:
## each wing's MPs, the Brexit aim it starts with, the group it holds in the party's core vote,
## and how much each wing trusts the leader of the wing chosen. New game starts the chosen wing's
## scenario.

const Palette := preload("res://scripts/palette.gd")
const Plate := preload("res://scripts/plate.gd")
const Focus := preload("res://scripts/focus.gd")
const CountryMap := preload("res://scripts/country_map.gd")
const Format := preload("res://scripts/format.gd")
const WebSaves := preload("res://scripts/web_saves.gd")  # stage S46.1
## Stage S32: the least width the map's half needs to be shown at all.
const MAP_LEAST := 160.0
## Stage S18.3: the pictograms either side of the plate's roundel: the areas of government.
const ICONS := ["economy", "tax", "welfare", "health", "education", "law", "transport", "environment", "housing", "trade"]

## A new game (`resume` false) or the saved one (`resume` true), with the game's words in
## `language` ("" for the model's own; stage S7.4). Stage S32: the screen always sends ""; a
## check may send a language.
signal chosen(scenario_path: String, mods: PackedStringArray, resume: bool, language: String)

var scenarios: Array = []  # dictionaries from the bridge's scenarios()
## Stage S43.5: the list's choices: [{title, members}], `members` the indices into `scenarios` of a
## scenario alone, or of each wing of one title, in the order of their rows.
var _choices: Array = []
## Stage S43.5: the row chosen among the choice's wings.
var wing := 0
var _wing_box: VBoxContainer
var _wing_rows: Array = []  # a Button for each wing
var _gap: Control  # the space over the mods, left out under the wings
## The width of each column of the wings' table, in ems: the mark, the wing, its MPs, its Brexit aim,
## its core vote and how much it trusts you.
const WING_COLUMNS := [12.0, 96.0, 36.0, 148.0, 116.0, 40.0]
var mods: Array = []  # dictionaries from the bridge's mods()
var saves_folder := ""
var user_mods := ""
var _choice: OptionButton
## Stage S32: the country's name, where there is one to offer.
var _name: Label
var _summary: Label
var _mod_title: Label
var _mod_box: VBoxContainer
var _ticks := {}  # mod path -> CheckBox
## Stage S43.9: the tick a scenario offers with `[play.shift]`, hidden when it offers none.
var shift_tick: CheckBox
var _new: Button
var _continue: Button
## Stage S24: the card, which the keyboard does not leave while the screen is up.
var _card: PanelContainer
## Stage S29: the plate at the head, and its height where the window has room for it.
var _plate: Control
## Stage S32: the country as a picture beside the card (its scenario's map, drawn plain), and the
## half of the screen it stands in. Hidden for a scenario with no map.
var map: CountryMap
var _map_half: Control
var _map_file := ""
const PLATE := 148.0


## Stage S24: Tab and Shift+Tab stay on the card (they went to the game behind it).
func _input(event: InputEvent) -> void:
	if visible and _card != null:
		Focus.kept_inside(_card, event)


## Stage S24: the keyboard starts on New game, the choice a player opening the game makes
## (on the scenario's list when there is none to start).
func take_keyboard() -> void:
	if _new != null and not _new.disabled:
		_new.grab_focus()
	elif _choice != null:
		_choice.grab_focus()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(Palette.paper())
	# Stage S32: the screen in two halves: the country's map on the left, the card on the right. With
	# no map the card's half takes the whole screen, and the card stands in the middle as before.
	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 32)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 32)
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(halves)
	_map_half = Control.new()
	_map_half.name = "map_half"
	_map_half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_half.visible = false
	halves.add_child(_map_half)
	map = CountryMap.new()
	map.plain = true
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_half.add_child(map)
	_map_half.resized.connect(func() -> void: map.visible = _map_half.size.x >= MAP_LEAST)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(center)
	var card := PanelContainer.new()
	_card = card
	card.accessibility_name = "PoliSim: a new game"  # stage S24: where a screen reader is
	card.add_theme_stylebox_override("panel", Palette.card(32, 8, 0))  # stage S31: no edge, a soft shadow
	card.custom_minimum_size = Vector2(Palette.em(600), 0)  # stage S29: in ems; stage S32: narrower, with less on it
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	# Stage S18.3: a plate at the head: the seat of government in the roundel, the areas of
	# government either side of it, as on a public-information poster.
	var plate := Plate.from({"icon": "parliament", "tone": "blue", "beside": ICONS}, "parliament", "blue")
	plate.tone = Palette.MAIN  # stage S34: the main colour
	plate.custom_minimum_size = Vector2(0, PLATE)
	box.add_child(plate)
	_plate = plate
	get_viewport().size_changed.connect(_fit_plate)
	card.minimum_size_changed.connect(func() -> void: _fit_plate.call_deferred())
	var title := Label.new()
	title.text = "PoliSim"
	title.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(title, "display")  # stage S29: by its kind
	box.add_child(title)
	var rules := Control.new()
	rules.custom_minimum_size = Vector2(0, 8)
	rules.draw.connect(func() -> void:
		rules.draw_line(Vector2(0, 4), Vector2(rules.size.x, 4), Palette.RULE, 1.0))  # stage S31: one hairline
	box.add_child(rules)
	# Stage S32: the country by name in the display face, then its summary in plain ink. The list
	# shows only when there is more than one scenario to choose from.
	_choice = OptionButton.new()
	_choice.name = "scenario_choice"
	_choice.accessibility_name = "Country"  # stage S24: a list is named by what it chooses
	_choice.item_selected.connect(func(_i: int) -> void: _show_choice())
	box.add_child(_choice)
	_name = Label.new()
	_name.name = "scenario_name"
	_name.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(_name, "sheet_title")
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_name)
	_summary = Label.new()
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_summary)
	_wing_box = VBoxContainer.new()
	_wing_box.name = "wings"
	_wing_box.add_theme_constant_override("separation", 4)
	_wing_box.visible = false
	box.add_child(_wing_box)
	_gap = Control.new()
	_gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(_gap)
	# Stage S43.9: the scenario's tick, off at first (`[play.shift]`): the world's shocks move by chance.
	shift_tick = CheckBox.new()
	shift_tick.name = "shift_tick"
	shift_tick.visible = false
	box.add_child(shift_tick)
	_mod_title = _muted("Mods", true, true)
	box.add_child(_mod_title)
	_mod_box = VBoxContainer.new()
	_mod_box.add_theme_constant_override("separation", 4)
	box.add_child(_mod_box)
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, 12)
	box.add_child(space)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_new = Button.new()
	_new.name = "new_game"
	_new.text = "New game"
	_new.theme_type_variation = "Primary"
	_new.pressed.connect(func() -> void: chosen.emit(selected_path(), selected_mods(), false, ""))
	buttons.add_child(_new)
	_continue = Button.new()
	_continue.name = "continue_game"
	# Stage S26: "Load", the one name for loading the save, as the Menu, the end of the term and a
	# lost election's sheet say it (it was "Continue saved game" here and "Load your save" there).
	_continue.text = "Load"
	_continue.pressed.connect(func() -> void: chosen.emit(selected_path(), PackedStringArray(), true, ""))
	buttons.add_child(_continue)


## Stage S29: the card stays inside the window at every size of text: where its words leave too
## little height, the plate at its head gives way first (to half its height at the least). Stage S32:
## the screen keeps a margin of 32 above and below the card. Stage S43.5: with a table of wings, to
## three eighths of its height.
func _fit_plate() -> void:
	if _plate == null or not is_inside_tree():
		return
	var rest := _card.get_combined_minimum_size().y - _plate.custom_minimum_size.y  # the card but its plate
	var least := PLATE * (0.375 if _wing_box != null and _wing_box.visible else 0.5)
	var want := clampf(floorf(get_viewport_rect().size.y - 64.0 - rest), least, PLATE)
	if not is_equal_approx(want, _plate.custom_minimum_size.y):
		_plate.custom_minimum_size.y = want


func _muted(text: String, small := false, heading := false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Palette.MUTED)
	if small:
		Palette.set_type(label, "caption")
	if heading:
		label.text = text.to_upper()
		label.theme_type_variation = "Heading"
	return label


## Fills the screen: `found_scenarios` and `found_mods` from the bridge.
func fill(found_scenarios: Array, found_mods: Array) -> void:
	scenarios = found_scenarios
	mods = found_mods
	# Stage S43.5: the wings of one title are one choice, their rows in their order.
	_choices = []
	var of_title := {}
	for i in scenarios.size():
		var title := str(scenarios[i]["title"])
		if scenarios[i].get("wing", null) is Dictionary and of_title.has(title):
			(_choices[of_title[title]]["members"] as Array).append(i)
			continue
		if scenarios[i].get("wing", null) is Dictionary:
			of_title[title] = _choices.size()
		_choices.append({"title": title, "members": [i]})
	for c in _choices:
		(c["members"] as Array).sort_custom(func(a: int, b: int) -> bool: return _order(a) < _order(b))
	_choice.clear()
	for c in _choices:
		_choice.add_item(str(c["title"]))
	if not _choices.is_empty():
		_choice.select(0)
	_new.disabled = scenarios.is_empty()
	_choice.visible = _choices.size() > 1
	_name.visible = _choices.size() == 1
	_show_choice()


func _order(i: int) -> float:
	return float((scenarios[i].get("wing", {}) as Dictionary).get("order", 0))


## Stage S43.5: the scenarios of the choice in the list: one, or each wing's.
func members() -> Array:
	var i := _choice.selected
	return _choices[i]["members"] if i >= 0 and i < _choices.size() else []


## The scenario chosen: the list's choice, and among its wings the row chosen.
func selected() -> int:
	var those := members()
	return int(those[clampi(wing, 0, those.size() - 1)]) if not those.is_empty() else -1


func selected_path() -> String:
	var i := selected()
	return str(scenarios[i]["path"]) if i >= 0 and i < scenarios.size() else ""


## Stage S43.5: chooses the wing of this row (from 0), as a player's click does.
func choose_wing(row: int) -> void:
	wing = clampi(row, 0, maxi(members().size() - 1, 0))
	_show_wing()


func selected_mods() -> PackedStringArray:
	var out := PackedStringArray()
	for path in _ticks:
		if (_ticks[path] as CheckBox).button_pressed:
			out.append(path)
	return out


## Stage S43.9: the model's parameters the screen sets: the shift tick's, when it is shown and ticked,
## with the switch it `needs` (which the scenario sets already: the bridge offers the tick only then).
func selected_params() -> Dictionary:
	var i := selected()
	if shift_tick == null or not shift_tick.visible or not shift_tick.button_pressed or i < 0:
		return {}
	var shift: Dictionary = scenarios[i]["shift"]
	var out := {str(shift.get("param", "")): 1}
	if str(shift.get("needs", "")) != "":
		out[str(shift["needs"])] = 1
	return out


## Ticks a mod by id, as a test or a player would.
func tick(id: String, on := true) -> bool:
	for mod in mods:
		if str(mod["id"]) == id and _ticks.has(str(mod["path"])):
			(_ticks[str(mod["path"])] as CheckBox).button_pressed = on
			return true
	return false


## Stage S32: the scenario's map beside the card, or none (the card alone, in the middle).
func _show_map(scenario_path: String) -> void:
	var file := map_of(scenario_path)
	if file != _map_file:
		_map_file = file
		if file != "" and map.read(file) != "":
			_map_file = ""
	_map_half.visible = _map_file != ""


## Stage S32: the map file a scenario names (`[play.web] map`, from the scenario's folder), or ""
## for none. Read from the file's words: a scenario with `[play] from` and no map of its own takes
## the other scenario's.
static func map_of(scenario_path: String, depth := 0) -> String:
	if depth > 4 or not FileAccess.file_exists(scenario_path):
		return ""
	var table := ""
	var from := ""
	for line in FileAccess.get_file_as_string(scenario_path).split("\n"):
		var words := line.strip_edges()
		if words.begins_with("["):
			table = words
			continue
		var key := words.get_slice("=", 0).strip_edges()
		var value := words.get_slice("=", 1).strip_edges() if words.contains("=") else ""
		if not (value.begins_with("\"") and value.count("\"") >= 2):
			continue
		value = value.get_slice("\"", 1)
		if table == "[play.web]" and key == "map":
			return scenario_path.get_base_dir().path_join(value).simplify_path()
		if table == "[play]" and key == "from":
			from = value
	return map_of(scenario_path.get_base_dir().path_join(from), depth + 1) if from != "" else ""


func save_of(path: String) -> String:
	return saves_folder.path_join(path.get_file().get_basename() + ".psave")


## Stage S46.1: whether the game at `path` has a save: the player's own, or the one at a month's
## end (web build).
func has_save(path: String) -> bool:
	return FileAccess.file_exists(save_of(path)) or FileAccess.file_exists(WebSaves.month_save(save_of(path)))


func _show_choice() -> void:
	for child in _mod_box.get_children():
		_mod_box.remove_child(child)
		child.queue_free()
	_ticks.clear()
	# Stage S43.5: a choice of wings opens on its largest wing.
	var those := members()
	wing = 0
	for k in those.size():
		if float(scenarios[those[k]].get("wing", {}).get("mps", 0.0)) > float(scenarios[those[wing]].get("wing", {}).get("mps", 0.0)):
			wing = k
	var i := selected()
	if i < 0 or i >= scenarios.size():
		_summary.text = "No scenarios found."
		_continue.disabled = true
		_wing_box.visible = false
		_gap.visible = true
		shift_tick.visible = false
		shift_tick.button_pressed = false
		return
	var scenario: Dictionary = scenarios[i]
	_show_map(str(scenario["path"]))
	_name.text = str(scenario["title"])
	_summary.text = str(scenario.get("summary", ""))
	_fill_wings()
	var shift: Variant = scenario.get("shift", null)
	shift_tick.visible = shift is Dictionary and str((shift as Dictionary).get("param", "")) != ""
	shift_tick.text = str((shift as Dictionary).get("label", "")) if shift_tick.visible else ""
	if not shift_tick.visible:
		shift_tick.button_pressed = false
	var model := str(scenario["model"])
	for mod in mods:
		if str(mod.get("model", "")) not in ["", model]:
			continue
		if str(mod.get("error", "")) != "":
			var broken := _muted("%s cannot be used: %s" % [mod["name"], mod["error"]], true)
			broken.add_theme_color_override("font_color", Palette.BAD)  # not a verdict: an error, "cannot be used" in its words
			_mod_box.add_child(broken)
			continue
		var tick_box := CheckBox.new()
		var version := str(mod.get("version", ""))
		tick_box.text = str(mod["name"])  # stage S31: the version is not shown; a screen reader still says it
		if version != "":
			tick_box.accessibility_description = "Version " + version
		Focus.tip(tick_box, str(mod.get("description", "")))
		_mod_box.add_child(tick_box)
		_ticks[str(mod["path"])] = tick_box
		if str(mod.get("description", "")) != "":
			_mod_box.add_child(_muted(str(mod["description"]), true))
	# Stage S32: no heading over an empty list.
	_mod_title.visible = _mod_box.get_child_count() > 0


## Stage S43.5: the table of the choice's wings, or nothing for a scenario alone: a heading row, then
## a row for each wing, which is a button. The row chosen is marked; the last column is how much each
## wing trusts the leader of the wing chosen.
func _fill_wings() -> void:
	for child in _wing_box.get_children():
		_wing_box.remove_child(child)
		child.queue_free()
	_wing_rows = []
	var those := members()
	_wing_box.visible = those.size() > 1
	_gap.visible = not _wing_box.visible
	_fit_plate.call_deferred()
	if those.size() <= 1:
		_continue.disabled = not has_save(selected_path())
		return
	var head := _wing_line()
	for k in WING_COLUMNS.size():
		var words: String = ["", "Wing", "MPs", "Brexit aim", "Core vote", "Trusts you"][k]
		var cell := Palette.caps(words) if words != "" else Control.new()
		_column(cell, k)
		head.add_child(cell)
	var top := MarginContainer.new()
	top.add_theme_constant_override("margin_left", 8)
	top.add_theme_constant_override("margin_right", 8)
	top.add_child(head)
	_wing_box.add_child(top)
	var group := ButtonGroup.new()
	for k in those.size():
		var w: Dictionary = scenarios[those[k]]["wing"]
		var row := Button.new()
		row.name = "wing_%d" % k
		row.toggle_mode = true
		row.button_group = group
		row.accessibility_name = "%s: %s of MPs, %s, %s" % [w.get("name", ""), Format.percent(float(w.get("mps", 0.0)), 0), w.get("aim", ""), w.get("core", "")]
		row.add_theme_stylebox_override("normal", _row_box(false))
		row.add_theme_stylebox_override("hover", _row_box(false, true))
		row.add_theme_stylebox_override("pressed", _row_box(true))
		row.add_theme_stylebox_override("hover_pressed", _row_box(true))
		row.add_theme_stylebox_override("focus", _row_box(true, true, true))
		var line := _wing_line()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 8
		line.offset_right = -8
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot := Dot.new()
		_column(dot, 0)
		line.add_child(dot)
		var name_label := Label.new()
		name_label.text = str(w.get("name", ""))
		name_label.add_theme_font_override("font", Palette.text(600))
		_column(name_label, 1)
		line.add_child(name_label)
		var mps := Label.new()
		mps.text = Format.percent(float(w.get("mps", 0.0)), 0)
		mps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_column(mps, 2)
		line.add_child(mps)
		var aim := Label.new()
		aim.text = str(w.get("aim", ""))
		aim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_column(aim, 3)
		line.add_child(aim)
		var core := HBoxContainer.new()
		core.add_theme_constant_override("separation", 4)
		core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.texture = Palette.icon(str(w.get("core_icon", "")), 16)
		icon.custom_minimum_size = Vector2(16, 16)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.modulate = Palette.INK
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		core.add_child(icon)
		var group_label := Label.new()
		group_label.text = str(w.get("core", ""))
		group_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		core.add_child(group_label)
		_column(core, 4)
		line.add_child(core)
		var trust := Label.new()
		trust.name = "trust"
		trust.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		trust.add_theme_font_override("font", Palette.text(600))
		_column(trust, 5)
		line.add_child(trust)
		row.add_child(line)
		row.custom_minimum_size.y = 30
		line.minimum_size_changed.connect(func() -> void: row.custom_minimum_size.y = maxf(30.0, line.get_combined_minimum_size().y + 6.0))
		var chosen := k
		row.pressed.connect(func() -> void: choose_wing(chosen))
		_wing_box.add_child(row)
		_wing_rows.append(row)
	_show_wing()


func _wing_line() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _column(cell: Control, k: int) -> void:
	cell.custom_minimum_size.x = Palette.em(WING_COLUMNS[k])
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if k == 3:
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## A row's ground: the card's, a pale fill under the pointer, the main colour's edge when chosen.
func _row_box(chosen: bool, hover := false, focus := false) -> StyleBox:
	if focus:
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Palette.INK
		ring.set_border_width_all(2)
		ring.set_corner_radius_all(4)
		return ring
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.HOVER if hover else Palette.CARD
	box.border_color = Palette.MAIN if chosen else Palette.RULE
	box.set_border_width_all(2 if chosen else 1)
	box.set_corner_radius_all(4)
	return box


## Stage S43.5: the wing chosen: its row marked, each wing's trust in its leader, the save it has.
func _show_wing() -> void:
	var those := members()
	if _wing_rows.size() != those.size():
		return
	var trust: Array = scenarios[those[wing]]["wing"].get("trust", [])
	# Against the middle figure: the party as a whole (your own wing more, the furthest less).
	var sorted_trust := trust.duplicate()
	sorted_trust.sort()
	var level := float(sorted_trust[sorted_trust.size() / 2]) if not sorted_trust.is_empty() else 0.0
	for k in _wing_rows.size():
		var row: Button = _wing_rows[k]
		row.set_pressed_no_signal(k == wing)
		for child in row.get_child(0).get_children():
			if child is Dot:
				(child as Dot).on = k == wing
				child.queue_redraw()
		var figure: Label = row.find_child("trust", true, false)
		var value := float(trust[k]) if k < trust.size() else 0.0
		figure.text = "%d" % roundi(value)
		Palette.verdict(figure, "good" if value > level + 1.0 else ("bad" if value < level - 1.0 else "nothing"))
	_continue.disabled = not has_save(selected_path())


## A round mark: a ring, filled for the row chosen.
class Dot extends Control:
	var on := false

	func _draw() -> void:
		var centre := size / 2.0
		draw_circle(centre, 5.0, Palette.MAIN if on else Palette.MUTED, false, 1.5, true)
		if on:
			draw_circle(centre, 3.0, Palette.MAIN, true, -1.0, true)
