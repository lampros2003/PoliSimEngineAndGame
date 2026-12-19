extends RefCounted
## Stage S46: a short game played through the bridge, with no screen, to check a build made for
## players (tools/build_desktop.py --check). An exported game runs no script but its own, so the
## game itself takes the option: `PoliSim --headless -- --release-run=PATH [--scenario=...]
## [--months=N]` plays the scenario (from the game's own files, WebFiles.root()) for N months,
## gives each question its first answer the engine takes, saves and loads the game, writes
## "step,hash" lines to PATH and quits. The development project does the same, and the hashes
## must be the same.

const WebFiles := preload("res://scripts/web_files.gd")


## Plays the game the arguments name; the exit code (0 when all went well).
static func play(args: PackedStringArray) -> int:
	var scenario := "models/uk2017/scenarios/2017_conservative.toml"
	var months := 12
	var out_path := ""
	for arg in args:
		if arg.begins_with("--scenario="):
			scenario = arg.substr(11)
		elif arg.begins_with("--months="):
			months = int(arg.substr(9))
		elif arg.begins_with("--release-run="):
			out_path = arg.substr(14)
	var root := WebFiles.root()
	var path := root.path_join(scenario)
	if not FileAccess.file_exists(path):
		path = root.path_join("..").path_join(scenario).simplify_path()
	var game := PoliSim.new()
	var error: String = game.open_game(path, PackedStringArray(), "")
	if error != "":
		return _fail("open %s: %s" % [path, error])
	error = _wait(game)
	for month in months:
		if error != "":
			break
		_answer(game)
		game.advance(1)
		error = _wait(game)
	if error != "":
		return _fail(error)
	var hashes: PackedStringArray = game.hashes()
	var steps: int = game.steps_done()
	var save := ProjectSettings.globalize_path("user://release_run.psave")
	game.save_game(save)
	error = _wait(game)
	# Stage S46.1: one more month after the save, so a load that did nothing would be seen.
	if error == "":
		_answer(game)
		game.advance(1)
		error = _wait(game)
	if error == "" and game.steps_done() == steps:
		error = "the month after the save did not run"
	if error == "":
		game.load_game(save)
		error = _wait(game)
	DirAccess.remove_absolute(save)
	if error != "":
		return _fail(error)
	if game.steps_done() != steps or ",".join(game.hashes()) != ",".join(hashes):
		return _fail("the loaded game is not the one saved (month %d of %d)" % [game.steps_done(), steps])
	var lines := PackedStringArray(["step,hash"])
	for i in hashes.size():
		lines.append("%d,%s" % [i, hashes[i]])
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		return _fail("cannot write " + out_path)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("release run: %s, %d months, files in %s, final hash %s" % [scenario.get_file(), months, root, hashes[hashes.size() - 1]])
	return 0


## Waits for the engine; what went wrong, or "".
static func _wait(game: PoliSim) -> String:
	while game.is_busy():
		OS.delay_msec(1)
	for event in game.poll():
		var kind := str(event["kind"])
		if kind in ["failed", "saved", "loaded"] and str(event.get("error", "")) != "":
			return "%s: %s" % [kind, event["error"]]
	return ""


## Every open question is given its first answer the engine takes.
static func _answer(game: PoliSim) -> void:
	var pending: Dictionary = game.pending()
	for d in game.catalogue().get("dilemmas", []):
		var name := str(d["name"])
		if game.latest(name + "_open") == true and not pending.has(name):
			for answer in [1, 0, 2]:
				if game.set_lever(name, answer) == "":
					break


static func _fail(message: String) -> int:
	printerr("release run failed: " + message)
	return 1
