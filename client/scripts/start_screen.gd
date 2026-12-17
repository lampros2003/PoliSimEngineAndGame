extends PanelContainer
## Stage S7.1: the start screen. The player picks a scenario (every scenario file with a
## `[play] title` under the game's models folder) and any mods for its model (folders with
## a mod.toml, in the game's mods folder and the player's own), then starts a new game or
## continues the saved one. Shown when the client starts without `--scenario`. Stage S13.2: a
## card of the board's stock on the paper, with a row of the areas' pictograms over the title.
## Stage S32: the game is English, so the card has no language choice; a scenario with
## `listed = false` (Valmora) is not offered. With one country the card names it and its
## summary in plain words; a list stands there only when there is more than one to choose.

const Palette := preload("res://scripts/palette.gd")
const Plate := preload("res://scripts/plate.gd")
const Focus := preload("res://scripts/focus.gd")
const CountryMap := preload("res://scripts/country_map.gd")
## Stage S32: the least width the map's half needs to be shown at all.
const MAP_LEAST := 160.0
## Stage S18.3: the pictograms either side of the plate's roundel: the areas of government.
const ICONS := ["economy", "tax", "welfare", "health", "education", "law", "transport", "environment", "housing", "trade"]

## A new game (`resume` false) or the saved one (`resume` true), with the game's words in
## `language` ("" for the model's own; stage S7.4). Stage S32: the screen always sends ""; a
## check may send a language.
signal chosen(scenario_path: String, mods: PackedStringArray, resume: bool, language: String)

var scenarios: Array = []  # dictionaries from the bridge's scenarios()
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
	plate.tone = Palette.PRIMARY  # stage S31: the main blue, as the game's own button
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
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap)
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
## the screen keeps a margin of 32 above and below the card.
func _fit_plate() -> void:
	if _plate == null or not is_inside_tree():
		return
	var rest := _card.get_combined_minimum_size().y - _plate.custom_minimum_size.y  # the card but its plate
	var want := clampf(floorf(get_viewport_rect().size.y - 64.0 - rest), PLATE / 2.0, PLATE)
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
	_choice.clear()
	for scenario in scenarios:
		_choice.add_item(str(scenario["title"]))
	if not scenarios.is_empty():
		_choice.select(0)
	_new.disabled = scenarios.is_empty()
	_choice.visible = scenarios.size() > 1
	_name.visible = scenarios.size() == 1
	_show_choice()


func selected_path() -> String:
	var i := _choice.selected
	return str(scenarios[i]["path"]) if i >= 0 and i < scenarios.size() else ""


func selected_mods() -> PackedStringArray:
	var out := PackedStringArray()
	for path in _ticks:
		if (_ticks[path] as CheckBox).button_pressed:
			out.append(path)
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


func _show_choice() -> void:
	for child in _mod_box.get_children():
		_mod_box.remove_child(child)
		child.queue_free()
	_ticks.clear()
	var i := _choice.selected
	if i < 0 or i >= scenarios.size():
		_summary.text = "No scenarios found."
		_continue.disabled = true
		return
	var scenario: Dictionary = scenarios[i]
	_show_map(str(scenario["path"]))
	_name.text = str(scenario["title"])
	_summary.text = str(scenario.get("summary", ""))
	_continue.disabled = not FileAccess.file_exists(save_of(str(scenario["path"])))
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
