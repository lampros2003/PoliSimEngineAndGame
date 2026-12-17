extends SceneTree
## Stage S7.1: the start screen, through the interface. Opens the client without
## --scenario, checks that it lists the United Kingdom and Valmora and offers the example
## mod (mods/dog_licence) for the UK only, ticks it, starts a new game, and checks that the
## mod's lever is on the board, its receipts in the budget once set, and its name in the
## title. Stage S17.1: the mod adds something the model lacks (a dog licence), and the
## wealth tax that was the example, which doubles the UK's own since stage S15, is not
## offered. Stage S32: the start screen lists the United Kingdom alone (Valmora has `listed =
## false`), by its name with no list of one, and has no language choice.

var main: Control
const Settings := preload("res://scripts/settings.gd")
const Sound := preload("res://scripts/sound.gd")
const Palette := preload("res://scripts/palette.gd")
## Stage S29: every key the game keeps in user://settings.cfg, and its default.
## (A number with the range the game reads it in.)
const KEPT := [["ui", "fullscreen", false], ["ui", "letter_keys", true], ["ui", "scale", 0.0, 0.0, 4.0], ["ui", "text_size", 1.0, 1.0, 2.0],
	["sound", "on", true], ["sound", "volume", 0.5, 0.0, 1.0], ["sound", "music", true]]


func _broken_settings() -> String:
	var path := "user://settings.cfg"
	var had := FileAccess.file_exists(path)
	var kept := FileAccess.get_file_as_string(path) if had else ""
	var out := ""
	for wrong in ["\"yes\"", "[1, \"x\"]", "1e308", "-7", "{\"a\": 1}", "nan_not_a_value"]:
		var text := ""
		var section := ""
		for k in KEPT:
			if k[0] != section:
				section = k[0]
				text += "[%s]\n" % section
			text += "%s=%s\n" % [k[1], wrong]
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		main = load("res://main.tscn").instantiate()
		main.keep_text = true  # the kept size of text is read as a game with a display reads it
		root.add_child(main)
		await _settle()
		var screen = main.start_screen
		if screen == null or not screen.visible:
			out = "with every setting %s the start screen is not shown" % wrong
		for k in KEPT:
			var got: Variant = Settings.read(k[0], k[1], k[2], k[3] if k.size() > 3 else -INF, k[4] if k.size() > 4 else INF)
			if out == "" and (typeof(got) != typeof(k[2]) or got != k[2]):
				out = "with %s.%s = %s the setting reads %s, not its default %s" % [k[0], k[1], wrong, got, k[2]]
		if out == "" and (main.letter_keys != true or Sound.enabled != true or not is_equal_approx(Sound.volume, 0.5) or Sound.music != true or not is_equal_approx(main.text_size(), 1.0)):
			out = "with every setting %s the game took %s, %s, %.2f, %.2f" % [wrong, main.letter_keys, Sound.enabled, Sound.volume, main.text_size()]
		main.queue_free()
		await process_frame
		await process_frame
		if out != "":
			break
	if had:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(kept)
		file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Sound.load_settings()
	return out


func _initialize() -> void:
	# Stage S29: no settings file, however wrong, stops the game: each key given a word, a list and
	# an absurd number in turn, the scene started on it, the start screen shows and every setting
	# is its default. The file is put back as it was.
	var problem: String = await _broken_settings()
	if problem != "":
		return _fail(problem)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	var screen = main.start_screen
	if screen == null or not screen.visible or main.started:
		return _fail("the start screen is not shown")
	var titles := PackedStringArray()
	for scenario in screen.scenarios:
		titles.append(str(scenario["title"]))
	if titles != PackedStringArray(["The United Kingdom, 2025"]):
		return _fail("the start screen lists %s" % [titles])
	# Stage S32: one country, named plainly (no list of one), and no language to choose.
	var named: Label = screen.find_child("scenario_name", true, false)
	if screen._choice.visible or named == null or not named.is_visible_in_tree() or named.text != "The United Kingdom, 2025":
		return _fail("the one country is not named plainly: list shown %s, name %s" % [screen._choice.visible, named.text if named != null else "none"])
	if screen.find_child("language_choice", true, false) != null:
		return _fail("the start screen offers a language")
	# Stage S32: the country as a picture beside the card: the UK's map, plain (no key, nothing under
	# the pointer), clear of the card; a scenario with no map (Valmora's) shows the card alone.
	root.size = Vector2i(1366, 768)
	await _settle()
	var map: Control = screen.map
	var half: Control = screen.get("_map_half")
	if not half.visible or not map.visible or not map.plain or map.mouse_filter != Control.MOUSE_FILTER_IGNORE or map.focus_mode != Control.FOCUS_NONE:
		return _fail("the UK's map is not shown plain beside the card: shown %s, plain %s" % [half.visible and map.visible, map.plain])
	if map.get_global_rect().intersects(screen.get("_card").get_global_rect()):
		return _fail("the map %s runs under the card %s" % [map.get_global_rect(), screen.get("_card").get_global_rect()])
	if screen.map_of(main.find_file("models/valmora/scenarios/term.toml")) != "":
		return _fail("Valmora, which has no map, is given one")
	# Stage S32: no seed of its own in a run without a display: the scenario's.
	if main.new_seed() != main.NO_SEED:
		return _fail("a run without a display gives a new game the seed %d, not the scenario's" % main.new_seed())
	if screen.tick("wealth_tax"):
		return _fail("the start screen offers a wealth tax as a mod, which the UK model already has")
	if not screen.tick("dog_licence"):
		return _fail("the dog licence mod is not offered for the UK")
	screen._new.pressed.emit()
	await _settle()
	if not main.started or main.start_screen != null:
		return _fail("the game did not start: %s" % main.notice_text())
	# What the mod adds is not in the model without it.
	if not main.board_levers().has("dog_licence_fee"):
		return _fail("the mod's lever is not on the board")
	# Stage S21: drawn with the pictogram the mod names for its lever (`icon = "id-card"`).
	var dog_key: String = main.board.holds("dog_licence_fee")
	var dog_icon: Texture2D = main.board.nodes.get(dog_key, {}).get("icon")
	if dog_icon == null or dog_icon.resource_path != "res://icons/id-card.svg":
		return _fail("the dog licence's node %s is drawn with %s" % [dog_key, dog_icon.resource_path if dog_icon != null else "nothing"])
	# Stage S21: the country's name is whole on the bar with the count of mods ("UNITED KINGDOM
	# +1"); the mods' names are under the pointer (with them on the bar the name was cut).
	# Stage S26: the count in words, "UNITED KINGDOM · 1 MOD" ("+1" read as a change), and whole.
	if not main.title_text().begins_with("UNITED KINGDOM · 1 MOD ·") or not main._country.tooltip_text.to_upper().contains("WITH A DOG LICENCE") \
			or main._country.size.x + 0.5 < main._country.custom_minimum_size.x:
		return _fail("the title does not name the mod: %s / %s" % [main.title_text(), main._country.tooltip_text])
	var refused: String = main.game.set_lever("dog_licence_fee", 50.0)
	if refused != "":
		return _fail(refused)
	await _settle()
	main.advance(1)
	await _settle()
	var paid := float(main.game.latest("dog_licence_paid"))
	if paid <= 0.0:
		return _fail("no dog licence was paid for")
	var lines := PackedStringArray()
	for line in main.budget._lines:
		lines.append(str(line["entry"].get("label", line["name"])))
	if not lines.has("Dog licences"):
		return _fail("the budget has no dog licences line: %s" % [lines])
	print("start screen: shown, every setting its default, on settings files of every key a word, a list, a map, an absurd or a negative number and one that does not parse; the UK alone listed, by name, with its map beside the card and no language, the dog licence mod offered for the UK (and no wealth tax, which the model has), chosen, and in play (£%.0fm a year)" % (paid * 12.0 / 100.0 / 1e6))
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
