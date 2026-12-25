extends SceneTree
## What the checks and tours share: the game opened and waited for, keys pressed, questions
## answered, the report read, a card held to the window, a picture taken, and a failure told. A
## check extends this script and has its own `_initialize`.

const Format := preload("res://scripts/format.gd")
const Palette := preload("res://scripts/palette.gd")
const Contrast := preload("res://scripts/contrast.gd")

var main: Control
## The folder of --shots=DIR, "" without it.
var shots := ""


## The arguments after "--": "--name=value" under its name, "--name" as "". The folder of
## --shots is made.
func _args() -> Dictionary:
	var out := {}
	for arg in OS.get_cmdline_user_args():
		out[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1) if arg.contains("=") else ""
	shots = str(out.get("shots", ""))
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	return out


## Opens the game's own scene, laid out for `size` when one is given, and waits for it.
func _open_game(size := Vector2.ZERO) -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if size != Vector2.ZERO:
		main.set_anchors_preset(Control.PRESET_TOP_LEFT)
		main.size = size
	await _settle()


## The same in a window of `size`, set after the first frames: one made headless is 64 across
## until then.
func _open_game_at(size: Vector2) -> void:
	await _open_game(size)
	root.content_scale_factor = 1.0
	root.size = Vector2i(size)
	await _settle()


# ---------------------------------------------------------------------------- waiting

func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Until the engine has run every month asked for.
func _settle() -> void:
	await _frames(4)
	while main.game != null and (main.game.is_busy() or main.advance_queued()):
		await process_frame
	await _frames(4)


## Until `ready` holds or `seconds` have passed by the clock; whether it holds.
func _until(ready: Callable, seconds := 30.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if ready.call():
			return true
		await create_timer(0.01).timeout
	return ready.call()


## Until a sheet or popup just opened has faded in and has the keyboard.
func _opened() -> void:
	await _settle()
	await create_timer(0.4).timeout
	await _frames(2)


## Until a popup just opened has grown and laid itself out.
func _open() -> void:
	await _settle()
	await _until(func() -> bool:
		var card: Control = main.popup.card
		return not main.popup.is_open() or (card.scale.is_equal_approx(Vector2.ONE) and card.modulate.a >= 0.999), 3.0)
	await _frames(10)


# ---------------------------------------------------------------------------- playing

## A key pressed and let go, at once.
func _press(code: Key, unicode := 0, to: Viewport = root) -> void:
	for pressed in [true, false]:
		to.push_input(_key_event(code, pressed, unicode))


## A key pressed and let go, a frame after each.
func _key(code: Key, shift := false, ctrl := false) -> void:
	for pressed in [true, false]:
		var event := _key_event(code, pressed)
		event.shift_pressed = shift
		event.ctrl_pressed = ctrl
		root.push_input(event)
		await process_frame


## The left button pressed and let go at `at`, a frame after each; the second press of a double click with `double`.
func _click_at(at: Vector2, double := false) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.double_click = double and pressed
		event.position = at
		event.global_position = at
		root.push_input(event)
		await process_frame


## The same with the pointer moved there first.
func _point_and_click(at: Vector2, double := false) -> void:
	_point(at)
	await process_frame
	await _click_at(at, double)


func _point(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)


static func _key_event(code: Key, pressed := true, unicode := 0) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.unicode = unicode
	return event


## Answers every question waiting with its first answer but `keep`.
func _answer_all(keep := "") -> void:
	for d in main.unanswered_dilemmas():
		if str(d["name"]) != keep:
			main.answer_dilemma(str(d["name"]), 1)


## Answers the questions one after another, for an answer can bring the next.
func _answer_each() -> void:
	for i in 6:
		var waiting: Array = main.unanswered_dilemmas()
		if waiting.is_empty():
			break
		main.answer_dilemma(str(waiting[0]["name"]), 1)
		await _settle()


## Sets parameters as the game does, so next month is asked for again.
func _params(values: Dictionary) -> void:
	var error := str(main.game.set_params(values))
	if error != "":
		push_error(_check_name() + ": " + error)
	main._params_set += 1


var _settings: Variant = null  # the player's settings file, null where there was none


## Reads the player's settings, for a check that changes them; `_put_back_settings` sets them back.
func _keep_settings() -> void:
	_settings = FileAccess.get_file_as_bytes("user://settings.cfg") if FileAccess.file_exists("user://settings.cfg") else null


func _put_back_settings() -> void:
	if _settings != null:
		var file := FileAccess.open("user://settings.cfg", FileAccess.WRITE)
		file.store_buffer(_settings)
		file.close()
	elif FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))


## Loads the save and waits until the game stands at month `at`; whether it does.
func _load(at: int) -> bool:
	main.load_game()
	var ok := await _until(func() -> bool: return int(main.game.steps_done()) == at and not main.game.is_busy(), 60.0)
	await _settle()
	return ok


# ---------------------------------------------------------------------------- reading the screen

## Whether the column `label` of the question's sheet reads differently for its answers.
func _parted(label: String) -> bool:
	var said: Array = Array(main.answer_figures.shown.get(label, []))
	return said.any(func(text): return text != said[0])


## The areas' names on the rim, or their counts, of which a letter stands under a box over the board (the
## pledges') or under a policy's disc.
static func _covered_areas(board) -> Array:
	var discs: Array = Array(board.keys_of("policy")).map(func(k): return board.nodes[k])
	var out := []
	for a in board.areas:
		var letters: Array = board._rim.slice(int(a["rim_from"]), int(a["rim_to"])) + a.get("count_glyphs", [])
		if letters.any(func(g): return board.keep_clear.any(func(box): return box.has_point(g[1])) \
				or discs.any(func(n): return (g[1] as Vector2).distance_to(n["pos"]) < float(n["r"]))):
			out.append(a["name"])
	return out


## Whether a sheet or dialog is made and shown (`dialog` may have been freed).
static func _is_up(dialog) -> bool:
	return is_instance_valid(dialog) and dialog.visible


## The lines of one section of the month's report.
func _report_lines(section: String) -> Array:
	for s in main._report_args[1] if main._report_args.size() > 1 else []:
		if str(s[0]) == section:
			return s[1]
	return []


## The words of every label in `row`, in order.
static func _words(row: Control) -> Array:
	return row.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)


## What is wrong with an open card: outside the window or over the top bar; something to scroll, unless it `scrolls`; anything out of its sides; a label or button narrower
## than its words; text under 12 px; a muted note over 72 characters that is not the model's own;
## a word too close to its ground; a pictogram not made at its size. The start screen has no top bar
## over it, and shows its scenario's description whole.
func _fits(card: Control, tag: String, scrolls := false, start_screen := false) -> PackedStringArray:
	await _until(func() -> bool: return Contrast.shown(card).a >= 0.999, 3.0)
	await _frames(4)
	var out := PackedStringArray()
	var rect := card.get_global_rect()
	if rect.position.x < 0.0 or rect.end.x > main.size.x + 0.5 or rect.end.y > main.size.y + 0.5 or rect.position.y < (0.0 if start_screen else main.BAR_HEIGHT) - 0.5:
		out.append("the card %s is outside the window" % rect)
	if not scrolls:
		for scroll: ScrollContainer in card.find_children("*", "ScrollContainer", true, false):
			var long := scroll.get_v_scroll_bar().max_value
			if scroll.is_visible_in_tree() and long > scroll.size.y + 0.5:
				out.append("it scrolls: its body is %.0f px, %.0f px in view" % [long, scroll.size.y])
	for control: Control in card.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree() or control.size.x <= 0.0 or _scrolled_away(control):
			continue
		var r := control.get_global_rect()
		if r.position.x < rect.position.x - 1.0 or r.end.x > rect.end.x + 1.0:
			out.append("%s pokes out of the card" % control.name)
		if control is Label:
			var label := control as Label
			if label.text.strip_edges() == "":
				continue
			if label.get_theme_font_size("font_size") < 12:
				out.append("\"%s\" is under 12 px" % label.text)
			if not start_screen and label.get_theme_color("font_color").is_equal_approx(Palette.MUTED) and label.text.length() > 72 and not label.has_meta("content"):
				out.append("a note of %d characters" % label.text.length())
			if label.size.x + 0.5 < label.get_minimum_size().x:
				out.append("\"%s\" has %.0f px, its words need %.0f" % [label.text, label.size.x, label.get_minimum_size().x])
		elif control is Button:
			var button := control as Button
			if button.text != "" and button.size.x + 0.5 < button.get_minimum_size().x:
				out.append("the button \"%s\" is narrower than its words" % button.text)
	out.append_array(Contrast.faults(card))
	out.append_array(Palette.unsharp(card))
	for i in out.size():
		out[i] = "%s: %s" % [tag, out[i]]
	return out


## Whether a scroll holds `control` wholly out of view.
static func _scrolled_away(control: Control) -> bool:
	var r := control.get_global_rect()
	var up := control.get_parent()
	while up is Control:
		if up is ScrollContainer and not (up as Control).get_global_rect().grow(1.0).intersects(r):
			return true
		up = up.get_parent()
	return false


# ---------------------------------------------------------------------------- telling

## With --shots and a screen, the whole window as it stands.
func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(12)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(shots.path_join("%s.png" % name))


func _check_name() -> String:
	return (get_script() as Script).resource_path.get_file().get_basename()


func _fail(message: String) -> void:
	push_error("%s: %s" % [_check_name(), message])
	print("%s FAILED: %s" % [_check_name(), message])
	quit(1)


## Where each node of the board but `but` stands.
func _places(but := []) -> Dictionary:
	var out := {}
	for key in main.board.nodes:
		if not but.has(key):
			out[key] = (main.board.nodes[key]["pos"] as Vector2).round()
	return out


## The nodes that no longer stand where `places` (from _places) had them, once a move has glided:
## "" when the board stayed still.
func _moved_from(places: Dictionary) -> String:
	await _settle()
	await _frames(30)
	var after := _places()
	var moved := places.keys().filter(func(k): return after.has(k) and after[k] != places[k])
	return "" if moved.is_empty() else "%d of %d nodes moved, %s among them" % [moved.size(), places.size(), moved[0]]
