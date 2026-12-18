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
## Stage S24, round two: the board by the arrows (every node reached from every other at two
## sizes; a statistic, a voter group, the centre and a policy lit, ringed, named for a screen
## reader, opened by Enter with no month, back lit after Esc; Esc puts the light out and Space
## runs a month again); a statistic's chart takes the keyboard and Left, Home and End step its
## month read out; Parliament's map takes it and the arrows mark its places out with their rows.
## Stage S25: Enter never runs a month (Space does); the Tab order follows the screen (the top bar
## from the date, then the strip, then the board), and Tab onto the board lights a node with its
## ring at once; the arrows never leave an open sheet; Tab to the basic rate's field, "21" and
## Enter put 21%, not 100%; the Menu opens on Save, so Enter, Enter saves and never ends the game;
## New game with months not saved asks first, and Esc stays; a question's first answer is the
## second Tab (after Close), "3 months" and "Year" are disabled while it waits, and Esc on it
## leaves the keyboard somewhere.
## The player's settings file is put back as it was.

const Focus := preload("res://scripts/focus.gd")
const Contrast := preload("res://scripts/contrast.gd")
const Palette := preload("res://scripts/palette.gd")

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
	# Stage S41: Space is Next month, which runs on through quiet months: the months it ran, one or more.
	if main.game.steps_done() == months or main.game.steps_done() != months + main.months_run_on:
		return _fail("Space with nothing holding the keyboard ran %d months" % (main.game.steps_done() - months))
	await _answer()
	# Stage S25: Enter never runs a month: with nothing holding the keyboard it does nothing.
	main.report.dismiss()
	_release()
	months = main.game.steps_done()
	await _key(KEY_ENTER)
	await _settle()
	if main.game.steps_done() != months:
		return _fail("Enter with nothing holding the keyboard ran %d months" % (main.game.steps_done() - months))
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
	if main.game.steps_done() == months or main.game.steps_done() != months + main.months_run_on:  # stage S41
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
	if main.game.steps_done() == months or main.game.steps_done() != months + main.months_run_on or main.overlay_open() != "":  # stage S41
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
	# Stage S25: it opens on Save (it opened on New game, and Enter, Enter ended the game).
	if menu.get_focused_item() != menu.get_item_index(0):
		return _fail("the Menu opened by Enter is on '%s', not Save" % menu.get_item_text(menu.get_focused_item()))
	if menu.get_item_index(11) != menu.item_count - 1 or not menu.is_item_separator(menu.item_count - 2):
		return _fail("New game is not the Menu's last item after a rule")
	await _key(KEY_ENTER)
	await _settle()
	if not main.started or main.start_screen != null:
		return _fail("Enter, Enter on the Menu ended the game")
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
	# Stage S25: New game, with a month not saved, asks first; Esc is Stay.
	_release()
	await _key(KEY_SPACE)
	await _settle()
	await _answer()
	if not main.unsaved():
		return _fail("a month run since the save is not counted as not saved")
	if not await _tab_to(menu_button):
		return _fail("Tab never reaches the Menu (to leave the game)")
	await _key(KEY_ENTER)
	await _frames(4)
	if not await _arrow_to(menu, menu.get_item_index(11)):
		return _fail("the arrows never reach New game")
	months = main.game.steps_done()
	await _key(KEY_ENTER)
	await _frames(6)
	var asking: Control = main.leave_sheet
	if not main.started or main.start_screen != null or asking == null or not is_instance_valid(asking) or not asking.visible:
		return _fail("New game with a month not saved did not ask (started %s)" % main.started)
	var answers: Array = asking.find_children("*", "Button", true, false).filter(func(b): return b.get_parent() == asking.get("_buttons")).map(func(b): return b.text)
	if answers != ["Save and leave", "Leave", "Stay"]:
		return _fail("leaving the game offers %s" % [answers])
	await _key(KEY_ESCAPE)
	await _frames(6)
	if is_instance_valid(asking) and asking.visible or not main.started or main.start_screen != null or main.game.steps_done() != months:
		return _fail("Esc on leaving the game: sheet open %s, started %s" % [is_instance_valid(asking) and asking.visible, main.started])
	_said.append("the Menu opens on Save and New game is last, after a rule: Enter, Enter saves; New game with a month not saved asks (%s), Esc stays" % ", ".join(answers))
	var screen_problem: String = await _screen_by_tab()
	if screen_problem != "":
		return _fail(screen_problem)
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
	# Stage S25: the question's words take no Tab stop: Close, then the first answer.
	var sheet: Control = main.dilemma_dialog
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	var first_answer := root.gui_get_focus_owner()
	var first_label := str(main.unanswered_dilemmas()[0]["options"][0].get("label", main.unanswered_dilemmas()[0]["options"][0]["name"]))
	if not (first_answer is Button) or not sheet.is_ancestor_of(first_answer) or (first_answer as Button).text != first_label:
		return _fail("the second Tab on a question is on %s, not its first answer '%s'" % [_who(), first_label])
	# "3 months" and "Year" cannot run while it waits: drawn disabled, no Tab stop.
	for button in [main._advance[1], main._advance[2]]:
		if not button.disabled or button.focus_mode != Control.FOCUS_NONE:
			return _fail("with a question waiting, '%s' is disabled %s, takes the keyboard %s" % [button.text, button.disabled, button.focus_mode != Control.FOCUS_NONE])
	await _key(KEY_ESCAPE)  # the tooltip, if one shows
	await _frames(2)
	if main.dilemma_title() != "":
		await _key(KEY_ESCAPE)
	await _frames(6)
	if main.dilemma_title() != "":
		return _fail("Esc did not close the question")
	if root.gui_get_focus_owner() == null:
		return _fail("Esc on a question left the keyboard nowhere")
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
	if main._advance[1].disabled or main._advance[2].disabled:
		return _fail("answered, '3 months' or 'Year' stays disabled")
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
	# 8. The board by the keyboard (stage S24, round two).
	var problem: String = await _board_by_keys()
	if problem != "":
		return _fail(problem)
	# 9. A chart's read-out by the keyboard, in a statistic's popup.
	problem = await _chart_by_keys()
	if problem != "":
		return _fail(problem)
	# 10. The map in Parliament by the keyboard.
	problem = await _map_by_keys()
	if problem != "":
		return _fail(problem)
	_tidy()
	while main.effects_running:
		await process_frame
	print("keyboard: %s" % "; ".join(_said))
	quit(0)


const ARROWS := [[KEY_LEFT, Vector2.LEFT], [KEY_RIGHT, Vector2.RIGHT], [KEY_UP, Vector2.UP], [KEY_DOWN, Vector2.DOWN]]


## Stage S24: the board by the arrows. At 1366x768 and 1920x1080 every node is reached from the
## centre and the centre from every node (so each from every other). From the board at rest
## the arrows reach a policy, a statistic, a voter group and the centre, each lit as the
## pointer lights it, ringed, and named for a screen reader; Enter opens its popup (the centre:
## Parliament) and runs no month; Esc closes it with the keyboard back on the board and the
## same node lit. Esc puts the light out, and Space then runs a month. "" or what is wrong.
func _board_by_keys() -> String:
	main.report.dismiss()
	main.close_popup()
	main.close_overlay()
	var board: Control = main.board
	for at in [Vector2i(1366, 768), Vector2i(1920, 1080)]:
		root.size = at
		await _resized()
		var stranded := _stranded(board)
		if stranded != "":
			return "the board at %s by the arrows: %s" % [at, stranded]
	root.size = Vector2i(1366, 768)
	await _resized()
	_release()
	board.grab_focus()
	await _frames(2)
	# Stage S25: Tab now lights the board as it passes (the Tabs to the Menu above went through it):
	# Esc puts the light out, and the board is at rest as this part starts from.
	if board.by_key:
		await _key(KEY_ESCAPE)
	if board.by_key or board.key_ring_shown():
		return "the board at rest: lit by the keys %s, its ring drawn %s" % [board.by_key, board.key_ring_shown()]
	if Contrast.ratio(Palette.FOCUS, Contrast.paper_darkest()) < Contrast.LARGE:
		return "the board's keyboard ring is %.2f to 1 on the paper" % Contrast.ratio(Palette.FOCUS, Contrast.paper_darkest())
	var start: String = board._last_opened if board.nodes.has(board._last_opened) else "centre"
	await _key(KEY_RIGHT)
	if not board.by_key or board.key_lit != start or board.hover != start:
		return "the first arrow on the board lit '%s' (by the keys %s), not '%s'" % [board.key_lit, board.by_key, start]
	var reached := PackedStringArray()
	for target in ["indicator:unemployment_rate", "group:pensioner", "centre", "policy:income_tax"]:
		if not board.nodes.has(target):
			return "the board has no %s" % target
		var path := _path(board, board.key_lit, target)
		if path.is_empty() and board.key_lit != target:
			return "no way by the arrows from %s to %s" % [board.key_lit, target]
		for code in path:
			await _key(code)
		await _frames(2)
		if board.key_lit != target or board.hover != target:
			return "the arrows to %s lit '%s', the pointer's light on '%s'" % [target, board.key_lit, board.hover]
		if not board.has_focus(true) or not Focus.ringed(board) or not board.key_ring_shown():
			return "%s lit by the arrows: the board holds the keyboard %s, its ring drawn %s" % [target, board.has_focus(true), board.key_ring_shown()]
		var n: Dictionary = board.nodes[target]
		var name := "Government" if target == "centre" else str(n.get("long_label", n["label"]))
		if not str(board.accessibility_name).begins_with(name) or not str(board.accessibility_description).begins_with("The board: "):
			return "%s lit by the arrows: a screen reader is told '%s' / '%s'" % [target, board.accessibility_name, board.accessibility_description]
		var months: int = main.game.steps_done()
		await _key(KEY_ENTER)
		await _opened()
		var opened: bool = main.overlay_open() == "parliament" if target == "centre" else (main.popup.is_open() and board.selected == target)
		if not opened or main.game.steps_done() != months:
			return "Enter on %s lit by the arrows: opened %s (sheet '%s'), %d months ran" % [target, opened, main.overlay_open(), main.game.steps_done() - months]
		await _key(KEY_ESCAPE)
		await _frames(6)
		if main.popup.is_open() or main.overlay_open() != "":
			return "Esc on %s's card did not close it" % target
		if root.gui_get_focus_owner() != board or board.key_lit != target or board.hover != target or not board.key_ring_shown():
			return "%s's card closed: the keyboard is on %s, the board lights '%s' (pointer's '%s')" % [target, _who(), board.key_lit, board.hover]
		reached.append("%s (%d keys)" % [target, path.size()])
	await _key(KEY_ESCAPE)
	await _frames(2)
	if board.key_lit != "" or board.hover != "" or board.by_key or main.overlay_open() != "" or main.popup.is_open():
		return "Esc on the board: still lit '%s' (pointer's '%s'), sheet '%s'" % [board.key_lit, board.hover, main.overlay_open()]
	var before: int = main.game.steps_done()
	await _key(KEY_SPACE)
	await _settle()
	if main.game.steps_done() == before or main.game.steps_done() != before + main.months_run_on:  # stage S41
		return "Space on the board with nothing lit ran %d months" % (main.game.steps_done() - before)
	await _answer()
	if not str(board.accessibility_name).begins_with("The board: "):
		return "the board at rest is named '%s' for a screen reader" % board.accessibility_name
	_said.append("every node of the board is reached by the arrows from every other (1366x768, 1920x1080); from rest they light %s, each ringed and named, Enter opens it with no month, Esc brings the keyboard back to it lit; Esc puts it out and Space runs a month" % ", ".join(reached))
	return ""


## The nodes the arrows leave stranded: not reached from the centre, or never back to it.
func _stranded(board: Control) -> String:
	var ahead := {}
	var behind := {}
	for key in board.order:
		for arrow in ARROWS:
			var next: String = board.step_from(key, arrow[1])
			if next == "":
				continue
			ahead.get_or_add(key, []).append(next)
			behind.get_or_add(next, []).append(key)
	var from_centre := _reached(ahead, "centre")
	var to_centre := _reached(behind, "centre")
	var out := PackedStringArray()
	for key in board.order:
		if not from_centre.has(key):
			out.append("%s not reached from the centre" % key)
		if not to_centre.has(key):
			out.append("no way back to the centre from %s" % key)
	return "; ".join(out)


static func _reached(graph: Dictionary, start: String) -> Dictionary:
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var key: String = queue.pop_front()
		for next in graph.get(key, []):
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen


## The arrow keys, fewest first, from node `from` to node `to` by the board's own rule.
func _path(board: Control, from: String, to: String) -> Array:
	var came := {from: []}
	var queue: Array = [from]
	while not queue.is_empty():
		var key: String = queue.pop_front()
		if key == to:
			return came[key]
		for arrow in ARROWS:
			var next: String = board.step_from(key, arrow[1])
			if next != "" and not came.has(next):
				came[next] = (came[key] as Array) + [arrow[0]]
				queue.append(next)
	return []


## Stage S24: a chart in a statistic's popup takes the keyboard in the card's Tab order, wears
## the ring, reads out the last month; Left, Home and End change the month read out (and what a
## screen reader is told); no month runs. "" or what is wrong.
func _chart_by_keys() -> String:
	main.open_node("indicator:unemployment_rate")
	await _opened()
	var card: Control = main.indicator_card()
	var chart: Control = card.chart if card != null else null
	if chart == null or not chart.is_visible_in_tree():
		return "Unemployment's popup shows no chart"
	var stops: Array = Focus.order(main.popup.card)
	var at := stops.find(chart)
	if at < 0:
		return "Unemployment's chart is not in its card's Tab order"
	for i in at + 1:
		await _key(KEY_TAB)
	if root.gui_get_focus_owner() != chart or not Focus.ringed(chart) or not chart.has_focus(true):
		return "Tab %d in Unemployment's popup is on %s, not its chart (ringed %s)" % [at + 1, _who(), Focus.ringed(chart)]
	var last: int = chart.steps.size() - 1
	var months: int = main.game.steps_done()
	if chart.hover != last or str(chart.accessibility_description) == "" or not str(chart.accessibility_name).contains(" to "):
		return "the chart took the keyboard: month %d read out of %d, told '%s' / '%s'" % [chart.hover, last, chart.accessibility_name, chart.accessibility_description]
	var told := str(chart.accessibility_description)
	await _key(KEY_LEFT)
	await _frames(2)
	if chart.hover != last - 1 or str(chart.accessibility_description) == told:
		return "Left on the chart: month %d read out (of %d), told '%s'" % [chart.hover, last, chart.accessibility_description]
	await _key(KEY_HOME)
	var first: int = chart.hover
	await _key(KEY_END)
	await _key(KEY_ENTER)
	await _frames(4)
	if first != 0 or chart.hover != last or main.game.steps_done() != months or not main.popup.is_open():
		return "Home and End on the chart read %d and %d (of %d); Enter ran %d months" % [first, chart.hover, last, main.game.steps_done() - months]
	await _key(KEY_ESCAPE)
	await _frames(6)
	_said.append("a statistic's chart is Tab %d of its popup, ringed, reads the last month out, Left, Home and End step it (\"%s\")" % [at + 1, told])
	return ""


## Stage S24: the map in Parliament takes the keyboard in the sheet's order; the arrows mark its
## places out in the table's order, with their row in the table and their figure; Esc puts the
## mark out, and the next Esc closes the sheet. "" or what is wrong.
func _map_by_keys() -> String:
	main.open_overlay("parliament")
	await _opened()
	var map: Control = main.politics.place_map
	if map == null or not map.is_visible_in_tree():
		return "Parliament shows no map"
	var stops: Array = Focus.order(main._parliament_sheet.card)
	var at := stops.find(map)
	if at < 0:
		return "the map is not in Parliament's Tab order"
	for i in at + 1:
		await _key(KEY_TAB)
	if root.gui_get_focus_owner() != map or not Focus.ringed(map) or not map.has_focus(true):
		return "Tab %d in Parliament is on %s, not the map" % [at + 1, _who()]
	if not str(map.accessibility_name).begins_with("Approval by place: "):
		return "the map is named '%s' for a screen reader" % map.accessibility_name
	var months: int = main.game.steps_done()
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _frames(2)
	var place: Dictionary = map.places[1] if map.places.size() > 1 else {}
	if map.chosen != 1 or main.politics.place_chosen != 1 or not str(map.accessibility_description).begins_with(str(place.get("label", "?"))):
		return "Down twice on the map: place %d marked, the table's row %d, told '%s'" % [map.chosen, main.politics.place_chosen, map.accessibility_description]
	await _key(KEY_END)
	var end: int = map.chosen
	await _key(KEY_ENTER)
	await _frames(4)
	if end != map.places.size() - 1 or map.chosen != end or main.game.steps_done() != months or main.overlay_open() != "parliament":
		return "End and Enter on the map: place %d of %d, %d months ran, sheet '%s'" % [map.chosen, map.places.size(), main.game.steps_done() - months, main.overlay_open()]
	await _key(KEY_ESCAPE)
	await _frames(4)
	if map.chosen != -1 or main.overlay_open() != "parliament":
		return "Esc on the map: place %d still marked, sheet '%s'" % [map.chosen, main.overlay_open()]
	await _key(KEY_ESCAPE)
	await _frames(6)
	if main.overlay_open() != "":
		return "the second Esc on the map did not close Parliament"
	_said.append("the map is Tab %d of Parliament, ringed; the arrows mark its %d places out with their rows; Esc puts the mark out" % [at + 1, map.places.size()])
	return ""


## Stage S25: the Tab order follows the screen: from nothing the first Tab is the date, then the
## rest of the top bar, the strip, and the board last (each stop's place on the screen: bar,
## strip, board, never back); Tab onto the board lights a node with its ring at once, and the
## first arrow moves from it. The arrows never leave an open sheet (The Budget's Close, each of
## the four). Tab to the basic rate's field in Income tax's popup, "21" and Enter: 21%. "" or
## what is wrong.
func _screen_by_tab() -> String:
	main.report.dismiss()
	main.close_popup()
	main.close_overlay()
	_release()
	var zones := PackedStringArray()
	var last := 0
	var board: Control = main.board
	for i in 60:
		await _key(KEY_TAB)
		var at := root.gui_get_focus_owner()
		if at == null:
			return "Tab %d from nothing is on nothing" % (i + 1)
		if i == 0 and at != main.get("_date"):
			return "the first Tab from nothing is on %s, not the date" % _who()
		var zone := 2 if at == board else (0 if at.get_global_rect().position.y < main.BAR_HEIGHT else 1)
		if zone < last:
			return "the Tab order goes back up the screen at stop %d (%s), after %s" % [i + 1, _who(), zones]
		if zones.is_empty() or zones[-1] != ["bar", "strip", "board"][zone]:
			zones.append(["bar", "strip", "board"][zone])
		last = zone
		if at == board:
			break
	if root.gui_get_focus_owner() != board:
		return "Tab never reaches the board"
	await _frames(2)
	if not board.key_ring_shown() or not board.nodes.has(board.key_lit):
		return "Tab onto the board: nothing lit (lit '%s', its ring drawn %s)" % [board.key_lit, board.key_ring_shown()]
	var lit: String = board.key_lit
	await _key(KEY_LEFT)
	await _key(KEY_DOWN)
	if board.key_lit == lit:
		return "the first arrows after Tab onto the board did not move from %s" % lit
	await _key(KEY_ESCAPE)
	# The arrows on a sheet's Close stay on the sheet.
	await _key(KEY_B)
	await _opened()
	var card: Control = main._budget_sheet.card
	await _key(KEY_TAB)
	var close := root.gui_get_focus_owner()
	for arrow in ARROWS:
		await _key(arrow[0])
		var at := root.gui_get_focus_owner()
		if at == null or not card.is_ancestor_of(at):
			return "%s on The Budget's Close left the sheet for %s" % [OS.get_keycode_string(arrow[0]), _who()]
		if close != null:
			close.grab_focus()
	await _key(KEY_ESCAPE)
	await _frames(4)
	# A setting typed: the field's text is chosen whole as Tab gives it the keyboard.
	main.open_node("policy:income_tax")
	await _opened()
	var field: Control = main.popup.card.find_child("lever_basic_rate", true, false)
	var tabs := 0
	while root.gui_get_focus_owner() != field and tabs < 20:
		await _key(KEY_TAB)
		tabs += 1
	if root.gui_get_focus_owner() != field:
		return "Tab never reaches the basic rate's field"
	for ch in "21":
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(ch)
		event.physical_keycode = event.keycode
		event.unicode = ch.unicode_at(0)
		event.pressed = true
		root.push_input(event)
		await process_frame
	await _key(KEY_ENTER)
	await _settle()
	var typed: String = main.policy_card().field_text("basic_rate")
	var waiting: Variant = main.game.pending().get("basic_rate")
	if typed != "21.0%" or waiting == null or not (is_equal_approx(float(waiting), 0.21) or is_equal_approx(float(waiting), 21.0)):
		return "Tab to the basic rate's field, 21 and Enter: the field reads '%s', the bill waiting %s" % [typed, waiting]
	main.game.cancel_lever("basic_rate")
	await _settle()
	main.close_popup()
	await _frames(6)
	# The board left at rest, as the next part starts from it: Esc on it puts its light out.
	if board.by_key:
		board.grab_focus()
		await _key(KEY_ESCAPE)
	_said.append("Tab from nothing goes %s, from the date; Tab onto the board lights '%s' with its ring and the arrows move from it; the arrows stay on The Budget; Tab to the basic rate's field, 21, Enter: 21.0%%" % [" then ".join(zones), lit])
	return ""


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


## The wait after the window is given a size: 600 ms of the scene tree's own time, then two
## frames. The game holds its scale to the window a quarter second after the last change of
## size, on that same clock. A wait by the wall clock ended early when one slow frame took
## all of it, before the game's timer had run once (CI, stage S32).
func _resized() -> void:
	await create_timer(0.6).timeout
	await _frames(2)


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


## 400 ms of the scene tree's own time, the clock a card's fade runs on, then two frames. By
## the wall clock one slow frame could end the wait before the fade had moved (stage S32).
func _opened() -> void:
	await _settle()
	await create_timer(0.4).timeout
	await _frames(2)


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
