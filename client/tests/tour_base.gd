extends "res://tests/check.gd"
## What the two tours (tour.gd, tour_term.gd) share: the window, numbered pictures, the United
## Kingdom chosen on the start screen, and what they wait for.

var _n := 0
var _missed := PackedStringArray()


## Opens the game in a window of `size`; pictures go to --shots=DIR, or to a folder of the user's.
func _open_view(size: Vector2i) -> void:
	if shots == "":
		shots = ProjectSettings.globalize_path("user://" + _check_name())
		DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(size)
	root.size = size
	root.content_scale_factor = 1.0
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)


## The list's row of the United Kingdom chosen.
func _choose_uk(screen) -> void:
	for i in screen.scenarios.size():
		if str(screen.scenarios[i].get("title", "")).contains("United Kingdom"):
			screen._choice.select(i)
			screen._choice.item_selected.emit(i)
	await _frames(4)


## The whole screen as it stands, `wait` frames on, saved as `number`-`name`; "MISSED" in the name
## when the step was not reached.
func _picture(number: String, name: String, reached: bool, wait := 8) -> void:
	var file := "%s-%s%s.png" % [number, "" if reached else "MISSED-", name]
	if not reached:
		_missed.append(name)
	if DisplayServer.get_name() == "headless":
		return
	if wait > 0:
		await _frames(wait)
		await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null:
		image.save_png(shots.path_join(file))
	print("%s: %s" % [_check_name(), file])


func _election_open() -> bool:
	return _is_up(main._dialog) and str(main._dialog.title).begins_with("Election night")


## A node of the board clicked, or opened by its key where the click did not reach it.
func _click_node(key: String) -> void:
	var rect: Rect2 = main._node_rect(key)
	if rect.size.x > 0.0:
		_pointer(rect.get_center())
		await _click_at(rect.get_center())
		await _frames(2)
	var card = main.policy_card()
	if card == null or card.key != key:
		main.open_node(key)


## The pointer moved, the system's own too where there is a window.
func _pointer(at: Vector2) -> void:
	if DisplayServer.get_name() != "headless":
		Input.warp_mouse(at)
	_point(at)


## Until the open policy popup's year ahead is in (or 30 seconds).
func _year() -> void:
	var card = main.policy_card()
	if card == null:
		return
	card.year_shown = []
	await _until(func() -> bool: return main.policy_card() != card or not card.year_shown.is_empty())
	await _frames(10)


## The effects table may still be running: it ends before the tour quits. Then the pictures the
## tour missed, for its last line.
func _finish() -> String:
	await _until(func() -> bool: return not main.effects_running, 60.0)
	return "" if _missed.is_empty() else "; missed: " + ", ".join(_missed)


static func _slug(text: String) -> String:
	var out := ""
	for c in text.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "-"
	while out.contains("--"):
		out = out.replace("--", "-")
	return out.trim_prefix("-").trim_suffix("-").left(40)
