extends SceneTree
## Stage S24: the game by the keyboard alone, on the real bridge (models/uk/scenarios/2025.toml),
## with real key events only. The start screen: the keyboard is on New game, Tab stays on its
## card, and Enter on New game starts the game. Space with nothing holding the keyboard runs a
## month, and so does Space on the board at rest; Enter and Space on a control that holds it do
## that control's job and run no month: a top-bar button (the Budget), a fold in a popup, a line
## of The Budget, the report's Close. R opens the month's report again; the date takes the
## keyboard and opens it too. The Menu is reached by Tab and opened by Enter; Save, chosen with
## the arrows and Enter, writes the save; the size of the screen opens as a submenu with the
## right arrow, and Esc shuts it all with the keyboard back on the Menu. A question closed with
## Esc comes back with Space and with Next month (which says "Decide" and can be pressed), and its
## pennant on the strip takes the keyboard, wears the ring and opens it with Enter. Esc in a
## typed field of a popup closes the popup at once. Ctrl and plus never applies a factor the
## window cannot hold (none at 1366x768; to 150% and no further at 1920x1080), a factor kept is
## brought down when the window narrows, Ctrl and nought is Automatic again. With the Menu's
## "Letter keys" turned off by the keyboard, B does nothing and Ctrl+F still searches.
## The player's settings file is put back as it was.

const Focus := preload("res://scripts/focus.gd")

var main: Control
var _settings: PackedByteArray
var _had_settings := false
var _said := PackedStringArray()


func _initialize() -> void:
	_had_settings = FileAccess.file_exists("user://settings.cfg")
	if _had_settings:
		_settings = FileAccess.get_file_as_bytes("user://settings.cfg")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	root.size = Vector2i(1366, 768)  # after the first frames, as focus_check (a window made headless is 64 across until then)
	await _frames(6)
	# 1. The start screen (Menu, New game, as a player gets back to it).
	main.new_game()
	await _frames(6)
	var screen: Control = main.start_screen
	if screen == null:
		return _fail("New game did not show the start screen")
	var card: Control = screen.get("_card")
	var new_button: Button = screen.get("_new")
	if root.gui_get_focus_owner() != new_button:
		return _fail("the start screen: the keyboard is on %s, not New game" % _who())
	var stops: int = Focus.order(card).size()
	for i in stops + 2:
		await _key(KEY_TAB)
		var at := root.gui_get_focus_owner()
		if at == null or not card.is_ancestor_of(at):
			return _fail("the start screen: Tab %d is on %s, off the card" % [i + 1, _who()])
	while root.gui_get_focus_owner() != new_button:
		await _key(KEY_TAB)
		stops -= 1
		if stops < -2:
			return _fail("the start screen: Tab never comes back to New game")
	await _key(KEY_ENTER)
	await _settle()
	if not main.started or main.start_screen != null or main.game.steps_done() != 1:
		return _fail("Enter on New game: started %s, %d months" % [main.started, main.game.steps_done()])
	_said.append("the start screen opens on New game, Tab keeps to its card, Enter starts")
	await _frames(6)
	main.report.dismiss()
	main.save_path = ProjectSettings.globalize_path("user://keyboard_check.psave")
	if FileAccess.file_exists(main.save_path):
		DirAccess.remove_absolute(main.save_path)
	# 2. Space with nothing holding the keyboard runs a month.
	_release()
	var months: int = main.game.steps_done()
	await _key(KEY_SPACE)
	await _settle()
	if main.game.steps_done() != months + 1:
		return _fail("Space with nothing holding the keyboard ran %d months" % (main.game.steps_done() - months))
	await _answer()
	# R opens the report again (shut first if the month opened it); the date by the keyboard too.
	if main.report.visible:
		await _key(KEY_ESCAPE)
	if main.report.visible:
		return _fail("Esc did not shut the report")
	await _key(KEY_R)
	await _frames(4)
	if not main.report.visible:
		return _fail("R did not open the month's report")
	var close: Button = main.report.find_child("close", true, false)
	close.grab_focus()
	months = main.game.steps_done()
	await _key(KEY_ENTER)
	await _settle()
	if main.report.visible or main.game.steps_done() != months:
		return _fail("Enter on the report's Close: report open %s, %d months ran" % [main.report.visible, main.game.steps_done() - months])
	var date: Button = main.get("_date")
	if not await _tab_to(date):
		return _fail("Tab never reaches the date")
	if not Focus.ringed(date):
		return _fail("the date holds the keyboard and shows no ring")
	await _key(KEY_ENTER)
	await _frames(4)
	if not main.report.visible or main.game.steps_done() != months:
		return _fail("Enter on the date: report open %s, %d months ran" % [main.report.visible, main.game.steps_done() - months])
	await _key(KEY_SPACE)
	await _frames(4)
	if main.report.visible or main.game.steps_done() != months:
		return _fail("Space on the date: report open %s, %d months ran" % [main.report.visible, main.game.steps_done() - months])
	_said.append("Space runs a month from nothing; R and the date open the report, its Close shuts it, no month")
	# 3. Enter and Space on a top-bar button: its sheet, no month.
	var budget_button: Button = main.find_child("open_budget", true, false)
	for code in [KEY_ENTER, KEY_SPACE]:
		budget_button.grab_focus()
		months = main.game.steps_done()
		await _key(code)
		await _settle()
		if main.overlay_open() != "budget" or main.game.steps_done() != months:
			return _fail("%s on the Budget button: sheet '%s', %d months ran" % [_name(code), main.overlay_open(), main.game.steps_done() - months])
		await _key(KEY_ESCAPE)
		await _frames(4)
		if root.gui_get_focus_owner() != budget_button:
			return _fail("Esc on The Budget: the keyboard is on %s, not its button" % _who())
	# A line of The Budget: its popup, no month (the second Tab is a line, as focus_check finds).
	main.open_overlay("budget")
	await _opened()
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	var line := root.gui_get_focus_owner()
	if line == null or not main._budget_sheet.card.is_ancestor_of(line):
		return _fail("The Budget: the second Tab is on %s" % _who())
	for code in [KEY_ENTER, KEY_SPACE]:
		months = main.game.steps_done()
		await _key(code)
		await _opened()
		if not main.popup.is_open() or main.game.steps_done() != months:
			return _fail("%s on a line of The Budget: popup %s, %d months ran" % [_name(code), main.popup.is_open(), main.game.steps_done() - months])
		await _key(KEY_ESCAPE)
		await _frames(6)
	await _key(KEY_ESCAPE)
	await _frames(6)
	# A fold in a popup: it opens, no month.
	main.open_node("policy:income_tax")
	await _opened()
	var more: Button = main.popup.card.find_child("more", true, false)
	if more == null:
		return _fail("Income tax's popup has no fold")
	more.grab_focus()
	months = main.game.steps_done()
	await _key(KEY_ENTER)
	await _opened()
	if not main.popup.is_open() or main.game.steps_done() != months:
		return _fail("Enter on a fold: popup %s, %d months ran" % [main.popup.is_open(), main.game.steps_done() - months])
	# Esc in a typed field closes the popup at once, and puts nothing to the Commons.
	var field: Control = main.popup.card.find_child("lever_basic_rate", true, false)
	if field == null or not field.is_visible_in_tree():
		return _fail("the fold did not show the basic rate's field")
	var waiting: int = main.game.pending().size()
	field.grab_focus()
	await _key(KEY_ESCAPE)
	await _frames(6)
	if main.popup.is_open() or main.game.pending().size() != waiting:
		return _fail("Esc in a typed field: popup open %s, %d changes waiting (was %d)" % [main.popup.is_open(), main.game.pending().size(), waiting])
	# The board at rest: Space runs the month.
	main.board.grab_focus()
	months = main.game.steps_done()
	await _key(KEY_SPACE)
	await _settle()
	if main.game.steps_done() != months + 1:
		return _fail("Space with the board holding the keyboard ran %d months" % (main.game.steps_done() - months))
	await _answer()
	main.report.dismiss()
	# A button clicked with the pointer, its sheet shut with Esc: Space is still the month.
	_release()
	await _click(budget_button)
	await _opened()
	if main.overlay_open() != "budget":
		return _fail("a click on the Budget button did not open it")
	await _key(KEY_ESCAPE)
	await _frames(4)
	months = main.game.steps_done()
	await _key(KEY_SPACE)
	await _settle()
	if main.game.steps_done() != months + 1 or main.overlay_open() != "":
		return _fail("Space after the Budget was clicked open and shut: %d months, sheet '%s'" % [main.game.steps_done() - months, main.overlay_open()])
	await _answer()
	main.report.dismiss()
	_said.append("Enter and Space on the Budget button, a line of The Budget and a fold do their own job and run no month; Esc in a field closes its popup; Space on the board, or after a click on a button, runs one")
	# 4. The Menu: Tab reaches it, Enter opens it, Save by the arrows and Enter writes the save.
	var menu_button: MenuButton = main.get("_menu")
	var menu := menu_button.get_popup()
	if not await _tab_to(menu_button):
		return _fail("Tab never reaches the Menu")
	if not Focus.ringed(menu_button):
		return _fail("the Menu holds the keyboard and shows no ring")
	await _key(KEY_ENTER)
	await _frames(4)
	if not menu.visible:
		return _fail("Enter on the Menu did not open it")
	if not await _arrow_to(menu, menu.get_item_index(0)):
		return _fail("the arrows never reach Save in the Menu (on %d)" % menu.get_focused_item())
	await _key(KEY_ENTER)
	await _settle()
	var until := Time.get_ticks_msec() + 20000
	while not FileAccess.file_exists(main.save_path) and Time.get_ticks_msec() < until:
		await process_frame
	if not FileAccess.file_exists(main.save_path):
		return _fail("Save chosen by the keys wrote no save")
	if menu.visible or root.gui_get_focus_owner() != menu_button:
		return _fail("after Save: menu open %s, the keyboard on %s" % [menu.visible, _who()])
	# The size of the screen: a submenu, by the right arrow; Esc shuts both, back on the Menu.
	await _key(KEY_SPACE)
	await _frames(4)
	if not menu.visible:
		return _fail("Space on the Menu did not open it")
	if not await _arrow_to(menu, menu.get_item_index(5)):
		return _fail("the arrows never reach the size of the screen")
	await _key(KEY_RIGHT)
	await _frames(4)
	var scales: PopupMenu = menu.get_node("scale")
	if not scales.visible:
		return _fail("the right arrow did not open the size of the screen")
	await _key(KEY_ESCAPE)
	await _frames(4)
	if scales.visible:
		return _fail("Esc did not shut the size of the screen")
	await _key(KEY_ESCAPE)
	await _frames(4)
	if menu.visible or root.gui_get_focus_owner() != menu_button:
		return _fail("Esc in the Menu: open %s, the keyboard on %s" % [menu.visible, _who()])
	_said.append("the Menu is reached by Tab, opened by Enter and Space, Save by the arrows writes the save, its submenus open by the right arrow and Esc comes back to it")
	# 5. A question: closed with Esc, back with Space, with Next month, and from its pennant.
	var asked := false
	for run in 4:
		await _answer()
		main.advance(12)
		await _settle()
		await _frames(4)
		if not main.unanswered_dilemmas().is_empty():
			asked = true
			break
	if not asked:
		return _fail("no question came in four years")
	await _frames(4)
	if main.dilemma_title() == "":
		main.ask_dilemma()
		await _frames(4)
	await _key(KEY_ESCAPE)
	await _frames(6)
	if main.dilemma_title() != "":
		return _fail("Esc did not close the question")
	var next: Button = main._advance[0]
	if next.disabled or next.text != "Decide":
		return _fail("with a question waiting, Next month is disabled %s and says '%s'" % [next.disabled, next.text])
	_release()
	months = main.game.steps_done()
	await _key(KEY_SPACE)
	await _frames(6)
	if main.dilemma_title() == "" or main.game.steps_done() != months:
		return _fail("Space with a question waiting: question shown %s, %d months ran" % [main.dilemma_title() != "", main.game.steps_done() - months])
	await _key(KEY_ESCAPE)
	await _frames(6)
	next.grab_focus()
	await _key(KEY_ENTER)
	await _frames(6)
	if main.dilemma_title() == "" or main.game.steps_done() != months:
		return _fail("Enter on Next month with a question waiting: question shown %s, %d months ran" % [main.dilemma_title() != "", main.game.steps_done() - months])
	await _key(KEY_ESCAPE)
	await _frames(6)
	_release()
	var pennant: Control = null
	for i in 40:
		await _key(KEY_TAB)
		var at := root.gui_get_focus_owner()
		if at != null and str(at.name).begins_with("flag_dilemma_"):
			pennant = at
			break
	if pennant == null:
		return _fail("Tab never reaches the question's pennant (the strip: %s)" % [main.strip.get("_row").get_children().map(func(c): return "%s shown %s" % [c.name, c.visible])])
	if not Focus.ringed(pennant):
		return _fail("the question's pennant holds the keyboard and shows no ring")
	await _key(KEY_ENTER)
	await _frames(6)
	if main.dilemma_title() == "":
		return _fail("Enter on the question's pennant did not put the question")
	await _answer()
	if main.dilemma_title() != "" or next.text != "Next month":
		return _fail("answered, the question stays (%s) or Next month says '%s'" % [main.dilemma_title(), next.text])
	_said.append("a question closed with Esc comes back with Space, with Next month (\"Decide\") and from its pennant, which takes the keyboard")
	# 6. The size of the screen by Ctrl and plus: only what the window can hold.
	await _ctrl(KEY_EQUAL)
	await _frames(4)
	if not is_equal_approx(root.content_scale_factor, 1.0) or not is_equal_approx(main.get("_scale_applied"), 1.0):
		return _fail("Ctrl+plus at 1366x768 applied %s" % root.content_scale_factor)
	root.size = Vector2i(1920, 1080)
	await _resized()
	var applied := PackedStringArray()
	for i in 4:
		await _ctrl(KEY_PLUS if i % 2 == 0 else KEY_EQUAL)
		await _frames(4)
		applied.append("%d%%" % roundi(root.content_scale_factor * 100.0))
		var logical: Vector2 = root.get_visible_rect().size
		if logical.x < 1199.0 or logical.y < 699.0:
			return _fail("Ctrl+plus at 1920x1080 applied %s: the window is %s across" % [root.content_scale_factor, logical])
	if not is_equal_approx(root.content_scale_factor, 1.5):
		return _fail("Ctrl+plus four times at 1920x1080 went %s" % [applied])
	var scales_menu: PopupMenu = menu.get_node("scale")
	for i in scales_menu.item_count:
		var id := scales_menu.get_item_id(i)
		var too_big := id >= 1000 and (id - 1000) / 100.0 > 1.55
		if scales_menu.is_item_disabled(i) != too_big:
			return _fail("the size of the screen at 1920x1080: %s disabled %s" % [scales_menu.get_item_text(i), scales_menu.is_item_disabled(i)])
	root.size = Vector2i(1366, 768)
	await _resized()
	if not is_equal_approx(root.content_scale_factor, 1.0):
		return _fail("150%% kept as the window narrowed to 1366x768: %s" % root.content_scale_factor)
	await _ctrl(KEY_MINUS)
	await _ctrl(KEY_0)
	await _frames(4)
	if main.get("_scale_choice") != 0.0 or not is_equal_approx(root.content_scale_factor, 1.0):
		return _fail("Ctrl+0: choice %s, factor %s" % [main.get("_scale_choice"), root.content_scale_factor])
	_said.append("Ctrl+plus holds to the window (none at 1366x768; %s at 1920x1080), a kept 150%% comes down as it narrows, Ctrl+0 is Automatic" % ", ".join(applied))
	# 7. "Letter keys" off, by the keyboard: B does nothing, Ctrl+F still searches.
	main.report.dismiss()
	if not await _tab_to(menu_button):
		return _fail("Tab never reaches the Menu again")
	await _key(KEY_ENTER)
	await _frames(4)
	if not await _arrow_to(menu, menu.get_item_index(12)):
		return _fail("the arrows never reach Letter keys")
	await _key(KEY_ENTER)
	await _frames(4)
	if main.letter_keys or menu.is_item_checked(menu.get_item_index(12)):
		return _fail("Letter keys chosen by the keys: still on")
	_release()
	await _key(KEY_B)
	await _key(KEY_R)
	await _frames(4)
	if main.overlay_open() != "" or main.report.visible:
		return _fail("with Letter keys off, B opened '%s', R the report %s" % [main.overlay_open(), main.report.visible])
	await _ctrl(KEY_F)
	await _frames(2)
	if not main.search.has_focus():
		return _fail("with Letter keys off, Ctrl+F did not search")
	await _key(KEY_ESCAPE)
	main.menu_action("letter_keys")
	await _key(KEY_B)
	await _frames(4)
	if main.overlay_open() != "budget":
		return _fail("Letter keys on again: B did not open The Budget")
	await _key(KEY_ESCAPE)
	_said.append("with Letter keys off B and R do nothing and Ctrl+F searches")
	_tidy()
	while main.effects_running:
		await process_frame
	print("keyboard: %s" % "; ".join(_said))
	quit(0)


## Moves the keyboard with Tab, from nothing, until `target` has it; false if it never does.
func _tab_to(target: Control) -> bool:
	_release()
	for i in 60:
		await _key(KEY_TAB)
		if root.gui_get_focus_owner() == target:
			return true
	return false


## Moves the highlight in an open menu with the down arrow until it is on item `index`.
func _arrow_to(menu: PopupMenu, index: int) -> bool:
	for i in menu.item_count * 2 + 2:
		if menu.get_focused_item() == index:
			return true
		await _key(KEY_DOWN)
	return menu.get_focused_item() == index


func _release() -> void:
	var at := root.gui_get_focus_owner()
	if at != null:
		at.release_focus()


## Every question waiting answered (with its first answer), so a run of months goes on.
func _answer() -> void:
	for i in 4:
		var waiting: Array = main.unanswered_dilemmas()
		if waiting.is_empty():
			break
		main.answer_dilemma(str(waiting[0]["name"]), 1)
		await _settle()
	main.report.dismiss()


func _resized() -> void:
	var until := Time.get_ticks_msec() + 600
	while Time.get_ticks_msec() < until:
		await process_frame


func _name(code: Key) -> String:
	return "Enter" if code == KEY_ENTER else "Space"


func _who() -> String:
	var f := root.gui_get_focus_owner()
	return "nothing" if f == null else "%s %s" % [f.get_class(), f.name]


## A key pressed and let go, as from the keyboard.
func _key(code: Key, shift := false, ctrl := false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		event.shift_pressed = shift
		event.ctrl_pressed = ctrl
		root.push_input(event)
		await process_frame


## A left click in the middle of `control`, as from the mouse.
func _click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		root.push_input(event)
		await process_frame


func _ctrl(code: Key) -> void:
	await _key(code, code == KEY_PLUS, true)


func _opened() -> void:
	await _settle()
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## The save and the player's settings put back as they were.
func _tidy() -> void:
	if main != null and main.save_path != "" and main.save_path.ends_with("keyboard_check.psave") and FileAccess.file_exists(main.save_path):
		DirAccess.remove_absolute(main.save_path)
	if _had_settings:
		var file := FileAccess.open("user://settings.cfg", FileAccess.WRITE)
		file.store_buffer(_settings)
		file.close()
	elif FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))


func _fail(message: String) -> void:
	_tidy()
	push_error(message)
	quit(1)


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
