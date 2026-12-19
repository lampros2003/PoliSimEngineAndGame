extends SceneTree
## Stage S47: a new 2017 game played from the start screen by the mouse and the keys alone, as a
## player starts one: the scenario picked from the list, a wing's row clicked, New game clicked,
## three pledges clicked in the sheet that opens over the first month, "Make these pledges"
## clicked, then a policy, a statistic and a group on the board clicked. Each must open its card.
## Every step is an input event given to the window (no handler is called). The owner found the
## board dead after the pledges were made: the sheet was freed while still shown, and the board
## was told it was covered.
## Also: a click outside the pledges sheet and Esc leave it open (three pledges are needed) and
## make it nudge, and the board under it takes no click.
## --scenario-title=TITLE (default the 2017 Conservatives) and --wing=N (default 1).

var main: Control
const TITLE := "The United Kingdom, 2017: Conservatives"


func _initialize() -> void:
	var title := TITLE
	var wing := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scenario-title="):
			title = arg.substr(17).replace("+", " ")
		elif arg.begins_with("--wing="):
			wing = int(arg.substr(7))
	main = load("res://main.tscn").instantiate()
	main.pledges_in_scripts = true  # a scripted run is offered pledges only when it asks
	root.add_child(main)
	root.size = Vector2i(1366, 768)
	# The window has the pointer in it, as a display says when the pointer comes in.
	root.notification(Node.NOTIFICATION_WM_MOUSE_ENTER)
	await _settle()
	root.size = Vector2i(1366, 768)
	await _settle()
	var screen = main.start_screen
	if screen == null or not screen.visible:
		return _fail("the start screen is not shown")
	# The scenario: the list, a menu in a window of its own, takes no pointer in a run without a
	# display, so the title is chosen in it as the menu would choose it. All else is by events.
	var choice: OptionButton = screen._choice
	var want := -1
	for k in choice.item_count:
		if choice.get_item_text(k) == title:
			want = k
	if want < 0:
		return _fail("%s is not listed" % title)
	choice.select(want)
	choice.item_selected.emit(want)
	await _settle()
	if choice.selected != want:
		return _fail("the keys chose %s in the list, not %s" % [choice.get_item_text(choice.selected), title])
	var rows: Array = screen.get("_wing_rows")
	if wing >= rows.size():
		return _fail("%s shows %d wings" % [title, rows.size()])
	await _click(_centre(rows[wing]))
	if int(screen.wing) != wing:
		return _fail("a click on the wing's row %d chose the wing %d" % [wing, screen.wing])
	await _click(_centre(screen._new))
	await _settle()
	if not main.started or main.start_screen != null:
		return _fail("New game, clicked, did not start the game: %s" % main.notice_text())
	# The pledges' sheet over the first month.
	var sheet: Control = main.pledge_sheet
	if sheet == null or not is_instance_valid(sheet) or not sheet.visible:
		return _fail("no pledges' sheet over the first month")
	var board: Control = main.board
	if board.input_enabled:
		return _fail("the board takes the mouse under the pledges' sheet")
	# A click outside the sheet, and Esc: the sheet stays, and nudges.
	var card: Control = sheet.card
	var outside := Vector2(card.get_global_rect().position.x / 2.0, card.get_global_rect().get_center().y)
	var moves_before := int(sheet.get("nudges"))
	await _click(outside)
	_key(KEY_ESCAPE)
	await _settle()
	if not sheet.visible or main.pledge_sheet != sheet:
		return _fail("a click outside the pledges' sheet or Esc shut it, and no pledges were made")
	if int(sheet.get("nudges")) < moves_before + 2:
		return _fail("a click outside the pledges' sheet and Esc gave no answer (%d nudges)" % (int(sheet.get("nudges")) - moves_before))
	if main.popup.is_open():
		return _fail("a click outside the pledges' sheet opened a card under it")
	# Three pledges clicked, then the button.
	var choice_rows: Array = main.pledge_choice.rows
	for k in 3:
		await _click(_centre(choice_rows[k]))
	var make: Button = sheet.find_child("make_pledges", true, false)
	if make == null or make.disabled:
		return _fail("three pledges clicked, and Make these pledges cannot be pressed: %s" % [main.pledge_choice.chosen()])
	await _click(_centre(make))
	await _settle()
	await _settle()
	if main.pledges_made().size() != 3:
		return _fail("the pledges made are %s" % [main.pledges_made()])
	for s in main._sheets.get_children():
		if (s as Control).visible:
			return _fail("after the pledges the sheet %s is still shown" % s.name)
	if not board.input_enabled:
		return _fail("after the pledges the board does not take the mouse (the owner's fault)")
	# A policy, a statistic and a group: each clicked on the board opens its card.
	var opened := PackedStringArray()
	for kind in ["policy", "indicator", "group"]:
		var key := ""
		for k in board.nodes:
			var n: Dictionary = board.nodes[k]
			if str(n.get("kind", "")) == kind and n.has("pos") and board.node_at(n["pos"]) == k:
				key = k
				break
		if key == "":
			return _fail("no %s node to click on the board" % kind)
		var at: Vector2 = board.get_global_transform() * (board.nodes[key]["pos"] as Vector2)
		await _move(at)
		await _click(at)
		await _settle()
		if not main.popup.is_open() or main.popup_kind() == "":
			return _fail("a click on the %s %s on the board opened no card" % [kind, key])
		opened.append("%s %s (%s card)" % [kind, key, main.popup_kind()])
		# Esc shuts the card and the board takes the next click.
		_key(KEY_ESCAPE)
		await _settle()
		if main.popup.is_open():
			return _fail("Esc did not shut the card of %s" % key)
	print("start by clicks: %s picked, wing %d, New game; the pledges' sheet stays on a click outside and on Esc, and nudges; three pledges clicked and made; then %s" % [
		title, wing, ", ".join(opened)])
	quit(0)


func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _move(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await process_frame


func _click(at: Vector2) -> void:
	await _move(at)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(event, true)
		await process_frame
	await process_frame


func _key(code: Key, to: Viewport = null) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		(to if to != null else root).push_input(event)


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
