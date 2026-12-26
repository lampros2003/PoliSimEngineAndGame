extends Control
## The game screen: a slim top bar over the board, the cause-and-effect graph
## that is the main way to play. Every node, every figure on the top bar and every budget
## line opens one popup that grows from it; the Budget and Parliament are sheets laid over
## the board. Everything is generated from the model's catalogue and the scenario's [play]
## settings, so another model gives another working screen without changes here.
##
## For tests and tests/look.gd, a small stable set of methods drives the screen as a player
## would: open_node(key), open_indicator(name), open_overlay(name), close_overlay(),
## close_popup(), type_lever(lever, value), hover(key), menu_action(name), advance(months),
## answer_dilemma(name, answer); and reads it: popup_kind(), policy_card(),
## indicator_card(), current_trace(), notice_text(), capital_text(), title_text(),
## flag_text(key), dilemma_title(), can_advance(), board_levers(). A growing
## board: available_policies(area), open_introduce(area), introduce_policy(key, value),
## repeal_policy(key). open_add_policy(key), add_sheet(), search_for(words),
## open_situation(name), situation_node(name).

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")
const Web := preload("res://scripts/web.gd")
const PopupCard := preload("res://scripts/popup.gd")
const Sheet := preload("res://scripts/sheet.gd")
const LeverPanel := preload("res://scripts/lever_panel.gd")
const IndicatorCard := preload("res://scripts/indicator_card.gd")
const GroupCard := preload("res://scripts/group_card.gd")
const BudgetPanel := preload("res://scripts/budget_panel.gd")
const PoliticsPanel := preload("res://scripts/politics_panel.gd")
const WebSaves := preload("res://scripts/web_saves.gd")
const WebProbe := preload("res://scripts/web_probe.gd")
const ReleaseRun := preload("res://scripts/release_run.gd")
const StartScreen := preload("res://scripts/start_screen.gd")
const MonthReport := preload("res://scripts/month_report.gd")
const Sound := preload("res://scripts/sound.gd")
const AddPolicy := preload("res://scripts/add_policy.gd")
const Search := preload("res://scripts/search.gd")
const Strip := preload("res://scripts/strip.gd")
const KeyPage := preload("res://scripts/key_page.gd")
const Plate := preload("res://scripts/plate.gd")
const Focus := preload("res://scripts/focus.gd")
const Bar := preload("res://scripts/bar.gd")  # a change's verdict, by the bar's rule
const AnswerFigures := preload("res://scripts/answer_figures.gd")
const WhipCount := preload("res://scripts/whip_count.gd")
const DealView := preload("res://scripts/deal_view.gd")
const Settings := preload("res://scripts/settings.gd")  # every setting read one way
const Pledges := preload("res://scripts/pledges.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Party := preload("res://scripts/party.gd")
const Taboo := preload("res://scripts/taboo.gd")  # the National Taboos
const WebFiles := preload("res://scripts/web_files.gd")
const Licences := preload("res://scripts/licences.gd")

const SETTINGS := "user://settings.cfg"
const BAR_HEIGHT := 64.0
## The strip under the top bar (situations, the one-line notices).
const STRIP_HEIGHT := Strip.HEIGHT
## The keys, and the credits the open material asks for.
## R for the month's report, the size of the screen by Ctrl and plus, minus and
## nought, and Enter or Space on a control that has the keyboard (it does that, not a month).
## Space runs a month; Enter never does (it presses what has the keyboard).
## The keys as they are now: the arrows and Home (on the board, a chart, the map and in
## menus) were missing, and the credits stood under the keys (they are a sheet of their own,
## CREDITS, from the Menu). The spaces that part the columns are on the widest key;
## F5 is listed, as it is not in the Menu.
const HELP := """[table=2][cell][b]Space[/b]      [/cell][cell]Next month[/cell]
[cell][b]Enter[/b][/cell][cell]Press[/cell]
[cell][b]Arrows[/b][/cell][cell]Move[/cell]
[cell][b]Home[/b][/cell][cell]First[/cell]
[cell][b]End[/b][/cell][cell]Last[/cell]
[cell][b]Esc[/b][/cell][cell]Close[/cell]
[cell][b]R[/b][/cell][cell]Report[/cell]
[cell][b]B[/b][/cell][cell]Budget[/cell]
[cell][b]P[/b][/cell][cell]Parliament[/cell]
[cell][b]C[/b][/cell][cell]Cabinet[/cell]
[cell][b]A[/b][/cell][cell]Add policy[/cell]
[cell][b]K[/b][/cell][cell]Key[/cell]
[cell][b]/[/b][/cell][cell]Search[/cell]
[cell][b]Ctrl+Plus, Ctrl+Minus[/b]      [/cell][cell]Larger, smaller[/cell]
[cell][b]Ctrl+0[/b][/cell][cell]Automatic size[/cell]
[cell][b]F5[/b][/cell][cell]Reload files[/cell]
[cell][b]F11[/b][/cell][cell]Full screen[/cell][/table]"""

## What the game is made with, on a sheet of its own.
## Every pictogram author, the licence's address and that the pictograms were changed;
## the data statements and the map's at all times; the engine; and who in the game is real. The
## full texts are on the Licences sheet (licences.gd), from this one.
const CREDITS := """[table=2][cell][b]Pictograms[/b]      [/cell][cell]game-icons.net, by Lorc, Delapouite, sbed, Andy Meneely, Caro Asercion and Guard13007, CC BY 3.0, https://creativecommons.org/licenses/by/3.0/. Changed: background removed, recoloured.[/cell]
[cell][b]Type[/b][/cell][cell]Jost and IBM Plex Sans, SIL Open Font License. Marks from DejaVu Sans.[/cell]
[cell][b]Sounds[/b][/cell][cell]Kenney, rubberduck, StarNinjas, PWL and Fupi on OpenGameArt, CC0[/cell]
[cell][b]Music[/b][/cell][cell]"Waiting II" by Kistol, CC0[/cell]
[cell][b]Data[/b][/cell][cell]Contains public sector information licensed under the Open Government Licence v3.0. Source: Office for National Statistics. Contains Bank of England data. Contains Parliamentary information licensed under the Open Parliament Licence v3.0. Source: NISRA : Website: www.nisra.gov.uk. No public body made or endorses this game.[/cell]%s
[cell][b]Engine[/b][/cell][cell]Godot Engine, MIT licence. godot-rust, MPL-2.0.[/cell]
[cell][b]People[/b][/cell][cell]The parties are real. The ministers are invented. Any likeness to a real person is a coincidence.[/cell][/table]"""
## The map's row when no map is on show (the map's own words, as its file gives them).
const MAP_CREDIT := "\n[cell][b]The map[/b][/cell][cell]Source: Office for National Statistics licensed under the Open Government Licence v.3.0. Contains OS data © Crown copyright and database right 2025.[/cell]"

var game: PoliSim
var fmt := Format.new()
var catalogue := {}
var taboos := {}  # the model's National Taboos, by name (Taboo.read)
var entries := {}  # name -> catalogue entry
var rows := {}  # row name -> catalogue entry
var play := {}
var term := 60
const OPENING_YEAR := 12
const LAST_YEAR := 12
## Months from one election to the next: the term, unless the scenario's `parliament` says.
var parliament := 60
var scenario_path := ""
var save_path := ""
var term_announced := false
var _term_waits := false  # the end of the term waits for election night to close
var _pledges_due := false  # a new term's pledges are to be asked for once those sheets are put away
## The month whose election night has been shown (-1 for none).
var _election_held_at := -1
var failed := false
## The player's bloc lost office at an election; the game is over (a save can
## still be loaded).
var lost := false
## The model's situations (catalogue entries), and which were on when last seen.
var situations: Array = []
var _situations_on := {}
## The model's dilemmas, and the sheet that asks for an answer to one of them.
var dilemmas: Array = []
var dilemma_dialog: Control
var _dilemma_asked := ""
## Each waiting change's cost in political capital.
var _costs := {}
var _capital_text := ""
## True while the bills waiting cost more political capital than there is.
var _capital_short := false
## Shown until a game starts, when the client starts without `--scenario`.
var start_screen: StartScreen
## True once a game has started.
var started := false
## True while a new game's opening month runs.
var _opening := false
## True from a game's start until its first month, or the save it goes on from, is in: the board
## is shown once, with those figures.
var _board_waits := false
## Whether a game started from the start screen (or opened again with its pledges) or loaded is
## built over several frames, so that the page goes on being drawn: a game on a screen. A run
## without a display or by a script has it built at once, unless it asks.
var in_steps := false
var _starting := false  # a game being built so: nothing is pressed, and no month runs, until it stands
var _frame_from := 0
## The month's report and what the screen stood at before the months it covers.
var report: MonthReport
var _report_from := {}

var board: Web
var popup: PopupCard
var budget: BudgetPanel
var politics: PoliticsPanel
var _budget_sheet: Sheet
var _parliament_sheet: Sheet
## The Cabinet sheet, its body, the cabinet as the model last had it ({} for a game
## with none) and the changes waiting this month (post key -> the minister's number).
var _cabinet_sheet: Sheet
var cabinet_panel: Cabinet.Sheet
var _cabinet := {}
var _cabinet_picks := {}
var _cabinet_button: Button
## Next month as the game stands, with the changes waiting (the bridge's
## request_next_month): each short value's cells, by name ({} until it is in). `_next_asked` is
## what it was asked for (the month, the model, the bills waiting and the cabinet's changes) and
## `_next_tag` the newest request.
var _next_cells := {}
var _next_rows := {}  # next month's result rows, with the cells
## The party's base as the model has it after the last month ({} for a game with none),
## and what the Parliament sheet last showed of it.
var _party := {}
var _party_shown: Array = []
var _next_asked: Array = []
var _next_tag := 0
var _params_set := 0
var _dialog: Sheet
var _sheets: Control
var _bar: PanelContainer
## The date is a button (it takes the keyboard and opens the month's report).
var _date: Button
var _country: Label
var _chips: HBoxContainer
var _chip := {}  # key -> {button, value, change, entry, shown}
var _capital: Button
var _vital: HBoxContainer  # approval and capital, kept on the bar always
var _advance: Array[Button] = []
var _menu: MenuButton
var _parliament_button: Button
## Top-bar buttons that drop their words on a narrow window, keeping their pictograms.
var _wide: Array[Button] = []
var _status: Label
var strip: Strip
var _key_sheet: Sheet
## The Add policy sheet (built each time it opens) and its content; search.
var _add_sheet: Sheet
var add_list: AddPolicy
var search: Search
## Each situation's node on the board: situation name -> board key.
var _situation_nodes := {}
## Whether the search index was built with the world's shocks on.
var _index_world := false
var _forecast_timer: Timer
var _hover_timer: Timer
var _effects_timer: Timer
var _scale_choice := 0.0  # 0 for automatic
## The keys of one letter (B, P, A, K, R, /) are on (the Menu's "Letter keys").
var letter_keys := true
## A month's events arrived and the screen is not yet refreshed for them (while
## a run of months goes on only the date follows them).
var _stepped_waiting := false
var _queued := 0  # months asked for while the engine was busy
var _month_out := false  # a month was asked for and its result is not yet shown
## The pledges. The tracker under the top bar; the sheet that offers them when a new
## game starts, and its rows; whether the next opening month offers them; the game's opening
## arguments (to open it again with the pledges made); each pledge's course as last seen.
var pledge_tracker: Pledges.Tracker
var pledge_sheet: Sheet
var pledge_choice: Pledges.Choice
var _offer_pledges := false
## A scripted run (the checks, the tour) is offered pledges only when it sets this.
var pledges_in_scripts := false
var _opened_with := []
## The model's parameters the start screen set (the tick that shifts the dates of world
## events); the game opens again with them when the pledges are made.
var _start_params := {}
## Whether this game makes pledges (a new term after each election won asks again),
## and the pledges of a new term made while the engine has not yet run a month with them.
var _pledges_wanted := false
var _pledges_next: Array = []


## True while months asked for wait for the engine.
func advance_queued() -> bool:
	return _queued > 0 or (_running_on and not failed and not lost)  # a run of quiet months


func _ready() -> void:
	in_steps = in_steps or not _scripted()
	# A short game with no screen, to check a build made for players (release_run.gd).
	if _argument("release-run", "") != "":
		var code := ReleaseRun.play(OS.get_cmdline_user_args())
		get_tree().quit(code)
		return
	_load_text_size()  # before the theme, whose sizes it sets
	theme = Palette.make_theme()
	Sound.load_settings()
	Sound.update_music()  # the music, where it would be heard
	_apply_scale(_saved_scale())
	_apply_text_size()  # the size kept, as far as the window holds it
	if Settings.read("ui", "fullscreen", false) and DisplayServer.get_name() != "headless":
		fullscreen = true
		get_window().mode = Window.MODE_FULLSCREEN
		# The automatic scale is worked out again for the whole screen.
		if _scale_choice <= 0.0:
			get_tree().create_timer(0.25).timeout.connect(func() -> void: _apply_scale(0.0))
	# And again when the player resizes or maximises the window. A scripted run (a
	# check or the tour, whose SceneTree has a script) sets the window and its scale itself.
	# A factor chosen is held to what the window can hold, in every run.
	get_window().size_changed.connect(_timer(0.25, _window_resized).start)
	letter_keys = Settings.read("ui", "letter_keys", true)
	# A control a key gives the keyboard shows its tooltip (focus.gd), from the first made.
	Focus.watch(get_tree())
	Focus.home = _keyboard_home  # never nowhere after a card closed by a key
	# The next stop a tooltip keeps clear of, in the screen's Tab order; the board, a
	# surface the size of the window whose ring is on the node the arrows light, is not one.
	Focus.screen_order = _tip_stops
	_build_layout()
	game = PoliSim.new()
	WebProbe.install(self)  # for the browser's test only
	# In a web browser a frame is drawn only when something on it has changed. Drawn all the time,
	# a page without a graphics card had no processor left for the engine's threads.
	OS.low_processor_usage_mode = OS.low_processor_usage_mode or OS.has_feature("web")
	var given := _argument("scenario", "")
	if given == "":
		_show_start_screen()
		return
	var mods := PackedStringArray()
	for name in _argument("mods", "").split(",", false):
		mods.append(find_folder(name))
	start(find_file(given), mods, _argument("language", ""), int(_argument("seed", str(NO_SEED))))


## A run without a display, or one a script drives (a check, the tour).
func _scripted() -> bool:
	return DisplayServer.get_name() == "headless" or get_tree().get_script() != null


## Lists the scenarios and mods, and waits for the player's choice.
func _show_start_screen() -> void:
	start_screen = StartScreen.new()
	start_screen.saves_folder = ProjectSettings.globalize_path("user://saves")
	start_screen.user_mods = ProjectSettings.globalize_path("user://mods")
	DirAccess.make_dir_recursive_absolute(start_screen.user_mods)
	add_child(start_screen)
	var base := find_folder("models").get_base_dir()
	start_screen.fill(game.scenarios(base), game.mods(PackedStringArray([find_folder("mods"), start_screen.user_mods])))
	start_screen.open_on(scenario_path)  # the game just played, if any
	start_screen.chosen.connect(func(path: String, mods: PackedStringArray, resume: bool, language: String) -> void:
		var params := start_screen.selected_params()  # the shift tick
		start_screen.queue_free()
		start_screen = null
		_behind_start_screen(false)
		start_from_screen(path, mods, resume, language, NO_SEED, params))
	_set_controls(false)
	_behind_start_screen(true)
	start_screen.take_keyboard()


## While the start screen is up, the game behind it takes no keyboard (Tab first
## visited nine hidden controls of the bar and the board, with no ring to be seen).
func _behind_start_screen(on: bool) -> void:
	var how := Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED
	for part in [board, strip, _bar, search.results]:
		(part as Control).focus_behavior_recursive = how
	if on:
		var owner := get_viewport().gui_get_focus_owner()
		if owner != null and not start_screen.is_ancestor_of(owner):
			owner.release_focus()


## No seed of the game's own: the scenario's.
const NO_SEED := -1


## The seed of a new game from the start screen or the Menu: a fresh one, so that
## each game meets its chance events in other months. A run without a display, or a scripted
## run (the checks and the tour), keeps the scenario's, unless `--seed=N` gives one.
func new_seed() -> int:
	var given := _argument("seed", "")
	if given.is_valid_int():
		return given.to_int()
	if _scripted():
		return NO_SEED
	return (randi() << 31) ^ randi()  # 63 bits, never negative


## Starts a game whose board is shown with its first figures, over several frames where it is played
## on a screen (`in_steps`).
func _start_in_steps(path: String, mods: PackedStringArray, language: String, seed: int, params: Dictionary) -> void:
	_board_waits = true
	if in_steps:
		_begin_steps()
		started = false  # the game before it, if any
		await get_tree().process_frame  # what was pressed is seen to be
		game.prepare(path, mods, null if seed == NO_SEED else seed, params)
		while not game.is_prepared():
			await get_tree().process_frame
		_frame_from = Time.get_ticks_msec()
	await start(path, mods, language, seed, params)
	_board_waits = started
	_end_steps()


## From here a game is built, started or loaded, a part a frame (_breathe): nothing is pressed, and
## no month runs, until it stands.
func _begin_steps() -> void:
	_starting = true
	get_viewport().gui_disable_input = true
	_frame_from = Time.get_ticks_msec()


func _end_steps() -> void:
	if _starting:
		_starting = false
		get_viewport().gui_disable_input = false


## Between two parts of a game's start or load: where it is done in steps, and this one has taken as
## long as the board's may, the next frame is drawn first. Else it goes straight on.
func _breathe() -> void:
	if _starting and Time.get_ticks_msec() - _frame_from >= Web.STEP_MS:
		await get_tree().process_frame
		_frame_from = Time.get_ticks_msec()


## Opens a scenario with the mods chosen beyond its own, in a language from the model's
## text ("" for its own words), and shows its board. With `seed` (not NO_SEED) the
## game's chances are its own; the save keeps the seed.
func start(path: String, mods := PackedStringArray(), language := "", seed := NO_SEED, params := {}) -> void:
	scenario_path = path
	_opened_with = [path, mods, language, seed]
	_pledges_next = []
	_forget_outlook()
	_drop_pledge_sheet()
	close_popup()
	# A game started after another (Menu, New game) starts with none of its state.
	lost = false
	term_announced = false
	_election_held_at = -1
	_forget_game()
	_saved_at = 0  # no month run
	_month_ran = false
	politics.last_verdict = []
	_dilemma_asked = ""
	_forget_answer_looks()
	report.title = ""
	report.visible = false
	await _breathe()
	# With the parameters set (the pledges made, say), which the save keeps.
	var error := game.open_with_params(scenario_path, mods, language, null if seed == NO_SEED else seed, params)
	await _breathe()
	started = error == ""
	if error != "":
		_show_message("[b]Could not start the game[/b]\n%s\n\nScenario: %s" % [error, scenario_path], true)
		_set_controls(false)
		return
	# Parameters given on the command line ("--params=name=0.5,other=1"), for the
	# checks. A model without one of them is left as it is.
	var given := _argument("params", "").split(",", false)
	var known := {}
	if not given.is_empty():
		for e in game.catalogue().get("entries", []):
			known[str(e["name"])] = true
	for pair in given:
		var parts := pair.split("=")
		if parts.size() == 2 and known.has(parts[0]) and str(game.set_params({parts[0]: float(parts[1])})) == "":
			_params_set += 1
	save_path = ProjectSettings.globalize_path("user://saves").path_join(game.scenario_name() + ".psave")
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	play = game.play_settings()
	term = int(play.get("term", 60))
	parliament = int(play.get("parliament", term))
	fmt.per_year = str(play.get("amounts", "step")) == "year"
	await _model_changed()
	await _breathe()
	await _refresh()
	var country := str(play.get("country", game.scenario_name()))
	if DisplayServer.get_name() != "headless":
		get_window().title = "PoliSim — " + country
	_say_notes()
	_want_effects()
	_want_outlook()


func _say_notes() -> void:
	# The bridge's notes are of two kinds: a mod's (two mods patching one thing) and the
	# scenario's own [play] table (a key left out: "2025.toml: [play] ...; it is left out"). Each is
	# said under its own heading; each note names the mod or the file it is about.
	var mod_notes := PackedStringArray()
	var scenario_notes := PackedStringArray()
	# The mods the scenario adds (the cabinet and the party's base) are part of the game:
	# one patching what another patched is how they were made to go together, and no news.
	var play_ids := {}
	for m in game.active_mods():
		if m.get("play", false):
			play_ids[str(m["id"])] = true
	for note in game.mod_notes():
		if note.contains(": [play] "):
			scenario_notes.append(note)
		elif _between(note, play_ids):
			continue
		else:
			mod_notes.append(note)
	var said := PackedStringArray()
	if not mod_notes.is_empty():
		said.append("[b]Mods[/b]: " + " ".join(mod_notes))
	if not scenario_notes.is_empty():
		said.append("[b]The scenario[/b]: " + " ".join(scenario_notes))
	if not said.is_empty():
		_show_message("\n".join(said))


## What a game started or loaded keeps nothing of from the one before it.
func _forget_game() -> void:
	failed = false
	_term_waits = false
	_pledges_due = false
	_report_from = {}
	_saved_at = game.steps_done()  # nothing to save yet
	# Answers to the last game's saves are dropped, and one still waiting on the browser says
	# nothing about this one.
	_game_serial += 1
	_save_kept = {}


## Whether a mod note ("var capital_earned is patched by both cabinet and party; party
## comes later") is about two of the mods in `ids`.
static func _between(note: String, ids: Dictionary) -> bool:
	var at := note.find(" is patched by both ")
	if at < 0:
		return false
	var pair := note.substr(at + 20).get_slice(";", 0).split(" and ")
	return pair.size() == 2 and ids.has(pair[0]) and ids.has(pair[1])


## Back to the start screen for a new game: Menu, New game, or election night's
## New game once the government has lost office. Whatever is open is shut first.
func new_game() -> void:
	close_popup()
	close_overlay()
	if _key_sheet != null:
		_key_sheet.close()
	if is_instance_valid(_dialog):
		_dialog.close()
	if is_instance_valid(dilemma_dialog):
		dilemma_dialog.queue_free()
	report.dismiss()
	report.visible = false
	strip.hide_line()
	started = false
	_show_start_screen()


## The start screen's choice: a saved game continued, or a new game with its opening month.
## A new game has a fresh seed (new_seed), or the one given.
func start_from_screen(path: String, mods: PackedStringArray, resume: bool, language := "", seed := NO_SEED, params := {}) -> void:
	_start_params = {} if resume else params
	# A game makes pledges once its first month is in, and again after each election won
	# (a run without a display or a scripted one only when it asks: it plays with none). Known before the
	# board is laid out, which leaves the pledges' box its place.
	_pledges_wanted = pledges_in_scripts or not _scripted()
	await _start_in_steps(path, mods, language, NO_SEED if resume else (seed if seed != NO_SEED else new_seed()), _start_params)
	_pledges_wanted = _pledges_wanted and started and not offered_pledges().is_empty()
	if resume and started:
		# Continue takes the newest save (Load gives the choice).
		var held := saves_held()
		load_save(held[0] if not held.is_empty() else save_path)
	elif started:
		_offer_pledges = _pledges_wanted
		open_first_month()


## A new game from the start screen opens with the scenario's base month
## played (the player takes office with January's figures in; their first changes take
## effect the month after), so no figure on the board is ever blank. A game started with
## --scenario stays at step 0, where the scripted checks count from, and shows the awaiting
## state instead.
func open_first_month() -> void:
	_opening = true
	game.advance(1)
	_set_controls(true)


## True while a game has run no month yet: its figures are awaited.
func awaiting() -> bool:
	return started and game.steps_done() == 0


static func _argument(key: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % key):
			return arg.substr(key.length() + 3)
	return fallback


## A folder of the game, next to the client project (packaged build) or one level up (repository).
static func find_folder(relative: String) -> String:
	return _find(relative, DirAccess.dir_exists_absolute)


## A file of the game, found as a folder is.
static func find_file(relative: String) -> String:
	return _find(relative, FileAccess.file_exists)


static func _find(relative: String, there: Callable) -> String:
	if relative.is_absolute_path():
		return relative
	var base := WebFiles.root()  # in a web browser, where the game's files were written
	for candidate in [base.path_join(relative), base.path_join("..").path_join(relative)]:
		if there.call(candidate):
			return candidate.simplify_path()
	return base.path_join(relative)


# ---------------------------------------------------------------------------- scale

## The UI scale: the player's choice from the menu, or automatic from the window's height
## (a 1440-pixel-high screen gets 1.5), kept in user://settings.cfg.
## A run without a display (the checks) starts at 1.0 whatever was kept, as it
## always has; only the keys and the menu change it there.
func _saved_scale() -> float:
	if DisplayServer.get_name() != "headless":
		_scale_choice = Settings.read("ui", "scale", 0.0, 0.0, 4.0)
	return _scale_choice


## The factors the size of the screen offers, and the least window the screen is
## made for (the project's own least window: the top bar fits from 1,200 wide, and the sheets
## and the board are laid out for 700 high). At 150% on 1366x768 the Menu fell off the right
## of the window, where it could not be reached to undo it.
const SCALES := [1.0, 1.25, 1.5, 1.75, 2.0]
const LEAST_WINDOW := Vector2(1200.0, 700.0)
## The factor applied now (the choice, or less where the window cannot hold it).
var _scale_applied := 1.0


## The largest factor the window can hold (at least 1).
func scale_room() -> float:
	var pixels := Vector2(get_window().size) if is_inside_tree() else LEAST_WINDOW
	return maxf(minf(pixels.x / LEAST_WINDOW.x, pixels.y / LEAST_WINDOW.y), 1.0)


## The factor applied for `choice` (0 for automatic): the largest offered that is
## no more than the choice and that the window can hold.
func _fitting_scale(choice: float) -> float:
	var want := choice
	if want <= 0.0:
		want = clampf(snappedf(float(get_window().size.y) / 960.0, 0.25), 1.0, 2.0)
	var room := scale_room()
	var best := 1.0
	for factor in SCALES:
		if factor <= want + 0.001 and factor <= room + 0.001:
			best = factor
	return best


## `live`: asked for by the player (the menu, Ctrl and plus), so applied without a display too.
func _apply_scale(choice: float, live := false) -> void:
	_scale_choice = choice
	if DisplayServer.get_name() == "headless" and not live:
		return
	_scale_applied = _fitting_scale(choice)
	get_window().content_scale_factor = _scale_applied
	_scale_menus()
	_update_menu()


## The Menu, its submenus and the strip's "+N" list grow with the screen. A PopupMenu
## is a window of its own, which does not take the game window's content scale: its words stayed
## 15 px at every size. Each is given the same factor.
func _scale_menus() -> void:
	if _menu == null:
		return
	var menu := _menu.get_popup()
	for each in [menu, menu.get_node("scale"), menu.get_node("text_size"), menu.get_node("volume"), strip.get("_list")]:
		if each is Window:
			(each as Window).content_scale_factor = _scale_applied


func set_ui_scale(choice: float) -> void:
	_apply_scale(choice, true)
	_save_setting("ui", "scale", choice)
	_apply_text_size()  # a larger screen leaves less room for the text; this updates the menu


## Ctrl and plus (`by` 1) or minus (-1): the next factor on offer the window can
## hold, from the one applied; nothing past the last.
func step_scale(by: int) -> void:
	var room := scale_room()
	var next := -1.0
	for factor in SCALES:
		if by > 0 and factor > _scale_applied + 0.001 and factor <= room + 0.001 and next < 0.0:
			next = factor
		elif by < 0 and factor < _scale_applied - 0.001:
			next = factor
	if next > 0.0:
		set_ui_scale(next)


## The size of the text the player chose (Palette.TEXT_SIZES), kept in user://settings.cfg
## with the size of the screen. A run without a display (the checks) starts at 100% whatever was
## kept, as the size of the screen does, unless it asks for the kept one (`keep_text`, set before
## the scene enters the tree: tests/text_check.gd, which starts the scene again to see it kept).
var _text_choice := 1.0
var keep_text := false


func _load_text_size() -> void:
	_text_choice = 1.0
	if DisplayServer.get_name() != "headless" or keep_text:
		_text_choice = Settings.read("ui", "text_size", 1.0, 1.0, 2.0)
	# A static of the palette's, kept from a scene before this one: set here whatever it was.
	Palette.text_scale = 1.0
	_text_choice = _text_choice if Palette.TEXT_SIZES.any(func(f: float) -> bool: return is_equal_approx(f, _text_choice)) else 1.0


## The largest size of text the window holds. Every card and sheet is laid out in ems
## (Palette.em) to the window's width less its margins, but Parliament's row of tabs and its map
## beside them do not wrap: the least window, as the size of the screen leaves it, each size is
## offered from, measured (tests/text_check.gd holds 130% at 1260 across and 150% at 1366x768):
## 115% on the least window the screen allows (1200 across), 130% from 1260, 150% from 1366.
const TEXT_ROOM := {1.0: 0.0, 1.15: 1200.0, 1.3: 1260.0, 1.5: 1366.0}


func text_size_room() -> float:
	var across := get_viewport_rect().size.x if is_inside_tree() else LEAST_WINDOW.x
	var best := 1.0
	for f in Palette.TEXT_SIZES:
		if float(TEXT_ROOM.get(f, INF)) <= across + 0.5:
			best = f
	return best


## The size of the text applied now (its factor, 1 for 100%).
func text_size() -> float:
	return Palette.text_scale


## The Menu's "Size of the text": kept (unless `keep` is false: a check that sets it for
## its own walk), and applied at once.
func set_text_size(choice: float, keep := true) -> void:
	_text_choice = choice
	if keep:
		_save_setting("ui", "text_size", choice)
	_apply_text_size()


## The size chosen, or the largest the window holds below it, applied at once: the
## theme's sizes changed in place (everything under it lays itself out again), every size set by
## kind set again, and what was built at the old size built again (_text_changed).
func _apply_text_size() -> void:
	var room := text_size_room()
	var want := 1.0
	for f in Palette.TEXT_SIZES:
		if f <= _text_choice + 0.001 and f <= room + 0.001:
			want = f
	if not is_equal_approx(want, Palette.text_scale):
		Palette.text_scale = want
		Palette.size_theme(theme)
		if _bar != null:
			Palette.size_theme(_bar.theme, false)  # its tooltips grow; its words do not
		Palette.retype(self)
		_text_changed()
	_update_menu()


## What is laid out once in pixels worked out from the size of text (a sheet's columns, a
## card's content, the key, the report's lines) is built again at the new size; what is open stays
## open, at the same place.
func _text_changed() -> void:
	if started:
		budget.build(catalogue, entries, str(play.get("government", "government")))
		politics.build(play)
		politics.build_groups(board, play.get("web", {}), scenario_path.get_base_dir())
		_model_version += 1  # so the refresh fills them
		_refresh()
	if is_instance_valid(_key_sheet):
		var was_open := _key_sheet.visible
		_key_sheet.queue_free()
		_key_sheet = null
		if was_open:
			show_key()
	if add_sheet_open():
		open_add_policy(add_list.area if add_list != null else "")
	if popup != null:
		popup.rebuild()
	if report != null and report.visible:
		report.call("_build")
	if strip != null:
		strip.call("_arrange")
	get_tree().call_group("popups", "relayout")


## The window resized, or out of full screen: the factor kept is brought down if the
## window cannot hold it, and back up to the choice if it can again. A scripted run on Automatic
## keeps the scale it set itself.
func _window_resized() -> void:
	if _scale_choice <= 0.0 and _scripted():
		_apply_text_size()  # the size of text, held to the window too
		return
	_apply_scale(_scale_choice, true)
	_apply_text_size()


# ---------------------------------------------------------------------------- layout

func _build_layout() -> void:
	add_child(Palette.paper())
	board = Web.new()
	board.fmt = fmt
	board.name = "board"
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.offset_top = BAR_HEIGHT + STRIP_HEIGHT
	board.node_pressed.connect(func(key: String) -> void: open_node(key))
	add_child(board)
	# The strip under the top bar: the situations and the one-line notices.
	strip = Strip.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	strip.offset_top = BAR_HEIGHT
	strip.offset_bottom = BAR_HEIGHT + STRIP_HEIGHT
	strip.flag_pressed.connect(_open_flag)
	strip.line_pressed.connect(func(full: String) -> void: _show_dialog("Notice", full))
	add_child(strip)
	# The pledges' tracker, at the board's upper left under the strip, where the ring of
	# areas leaves the corner clear.
	pledge_tracker = Pledges.Tracker.new()
	pledge_tracker.position = Vector2(8, BAR_HEIGHT + STRIP_HEIGHT + 8)
	pledge_tracker.row_pressed.connect(func(key: String) -> void: open_node(key))
	# Its rows know their size only once they are laid out, and it grows with its verdicts.
	pledge_tracker.resized.connect(_clear_tracker)
	add_child(pledge_tracker)
	_build_bar()
	# A keyboard tooltip on the bar or the strip goes under the strip (Focus._place_tip).
	strip.add_to_group("tip_band")
	_bar.add_to_group("tip_band")
	add_child(search.results)
	_sheets = Control.new()
	_sheets.name = "sheets"
	_sheets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheets.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sheets)
	_build_sheets()
	popup = PopupCard.new()
	popup.name = "popup"
	# A card starts below the strip, as the report and the sheets do.
	popup.top_margin = BAR_HEIGHT + STRIP_HEIGHT
	add_child(popup)
	popup.closed.connect(func() -> void:
		if search.text.strip_edges() == "":
			board.light("")
		board.select("")
		_update_input())
	# A newer forecast cancels an older one in the bridge, so a short pause will do.
	_forecast_timer = _timer(0.05, _request_forecast)
	# The effects table is asked for a moment after a month is shown.
	_effects_timer = _timer(0.3, _request_effects)
	_build_report_card()
	# The top bar and the search matches stand over popups and sheets (their veils
	# start under it), so the capital and approval on it stay readable whatever is open.
	move_child(_bar, get_child_count() - 1)
	move_child(search.results, get_child_count() - 1)
	_hover_timer = _timer(0.25, _hover_first)
	# Pointing makes no sound; only what the player does is heard.
	board.hover_changed.connect(func(key: String) -> void:
		if key.begins_with("policy:"):
			_hover_timer.start())
	_watch_controls()


## The sheets of the Budget, Parliament and the Cabinet.
func _build_sheets() -> void:
	budget = BudgetPanel.new()
	budget.fmt = fmt
	budget.line_pressed.connect(func(name: String, origin: Rect2) -> void:
		var entry: Dictionary = entries.get(name, {})
		open_indicator(name, str(entry.get("row", name)), origin))
	_budget_sheet = _new_sheet("The Budget", 900.0)
	_budget_sheet.body.add_child(budget)
	politics = PoliticsPanel.new()
	politics.fmt = fmt
	politics.group_pressed.connect(open_node)
	politics.cause_pressed.connect(open_node)  # a cause of approval, to its statistic
	_parliament_sheet = _new_sheet("Parliament", 1000.0)
	_parliament_sheet.body.add_child(politics)
	cabinet_panel = Cabinet.Sheet.new()
	cabinet_panel.appoint.connect(_cabinet_appoint)
	cabinet_panel.undo.connect(_cabinet_undo)
	_cabinet_sheet = _new_sheet("The Cabinet", 1000.0)
	_cabinet_sheet.body.add_child(cabinet_panel)


## The month's report, and the date on the bar that opens it.
func _build_report_card() -> void:
	report = MonthReport.new()
	report.top_margin = BAR_HEIGHT + STRIP_HEIGHT
	report.line_pressed.connect(_open_report_line)
	add_child(report)
	report.visibility_changed.connect(_report_shut)
	# Under the popups and the sheets. It stood above the sheets (they are added
	# before the popup), so the report of a month with an election or a question lay over the
	# left of election night's sheet or the question's (tests/plates_check.gd).
	move_child(report, _sheets.get_index())
	# The date is a button, so it takes the keyboard (Tab, then Enter or Space); a
	# click is taken as it is pressed, as before, and R does the same from anywhere.
	_date.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Focus.tip(_date, "Report (R)")
	_date.pressed.connect(toggle_report)
	# The second press of a double click is taken and does nothing.
	_date.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_date.accept_event()
			if not event.double_click:
				toggle_report())


## Opens what a line of the report is about, by its key.
func _open_report_line(key: String) -> void:
	if key.begins_with("entry:"):
		open_indicator(key.trim_prefix("entry:"))
	elif key.begins_with("situation:"):
		open_situation(key.trim_prefix("situation:"))
	elif key.begins_with("add:"):
		open_add_policy(key.trim_prefix("add:"))
	elif key == "election":
		open_overlay("parliament")
	elif key == "question":
		ask_dilemma()  # the question that stopped a run of months
	elif key.begins_with("answer:"):
		# An answer given opens its question's sheet in its answered state.
		var parts := key.split(":")
		_show_answer(parts[1], int(parts[2]), "")
	elif key == "capital":
		open_capital()  # the capital's own account
	elif key == "cabinet":
		open_overlay("cabinet")
	elif key == "party":
		open_overlay("parliament")
	else:
		open_node(key)


## What every control made is given, wherever it is made: a tooltip that fits, the pointing hand.
func _watch_controls() -> void:
	# Every button and slider shows the pointing hand, wherever it is made.
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is Label:
			Focus.fit_tooltip(node)  # the pointer's tooltip wraps, never wider than the window
		if (node is BaseButton and not (node as BaseButton).disabled) or node is Slider:
			(node as Control).mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# A row of Add policy under the pointer shows what it would leave of the capital.
		if node is Button and is_instance_valid(add_list) and add_list.is_ancestor_of(node):
			(node as Control).mouse_entered.connect(_preview_add.bind(node))
			(node as Control).mouse_exited.connect(_preview_add.bind(null)))
	# And one under the keyboard.
	get_viewport().gui_focus_changed.connect(func(control: Control) -> void:
		if add_sheet_open() or _add_preview > 0.0:
			_preview_add(control))


## A timer that calls `done` once, `wait` seconds after each start.
func _timer(wait: float, done: Callable) -> Timer:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = wait
	timer.timeout.connect(done)
	add_child(timer)
	return timer


func _new_sheet(title: String, width: float) -> Sheet:
	var sheet := Sheet.new(title, width)
	sheet.top_margin = BAR_HEIGHT + STRIP_HEIGHT  # clear of the strip, whose words it cut in half
	sheet.visible = false
	_sheets.add_child(sheet)
	sheet.closed.connect(_update_input)
	return sheet


## The top bar: country and month; the headline figures as chips; the one primary action,
## Next month, with a quarter and a year; the Budget, Parliament and the menu.
func _build_bar() -> void:
	_bar = PanelContainer.new()
	_bar.name = "top_bar"
	_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	var band := StyleBoxFlat.new()
	band.bg_color = Palette.BAR
	band.border_color = Palette.BAR_EDGE
	band.border_width_bottom = 4
	band.content_margin_left = 16
	band.content_margin_right = 8
	band.content_margin_top = 4
	band.content_margin_bottom = 8
	_bar.add_theme_stylebox_override("panel", band)
	# The top bar's words keep their size whatever the size of text (it keeps room for
	# every figure at its widest, rule 26): a theme of its own, the game's at 100%.
	_bar.theme = Palette.make_theme(false)
	add_child(_bar)
	var row := Palette.hbox(4)
	_bar.add_child(row)
	_build_place(row)
	row.add_child(_rule())
	_build_vital(row)
	_chips_rule = _rule()
	row.add_child(_chips_rule)
	_chips = Palette.hbox(0)
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chips.clip_contents = true
	row.add_child(_chips)
	row.add_child(_rule())
	_build_finders(row)
	row.add_child(_rule())
	_status = Label.new()
	_status.theme_type_variation = "Muted"
	# No room of its own: what is spare (a figure gave way for it while the engine worked).
	_status.clip_text = true
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_status)
	# Next month, 3 mo and 1 yr side by side as one control.
	var runs := Palette.hbox(0, "runs")
	runs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(runs)
	_build_runs(runs)
	row.add_child(_rule())
	_build_openers(row)
	_build_menu(row)
	_bar.resized.connect(_fit_bar)
	resized.connect(_fit_bar)
	get_viewport().size_changed.connect(_fit_bar)
	_fill_menu(_menu.get_popup())
	_update_menu()


## The country, and the month under it.
func _build_place(row: HBoxContainer) -> void:
	var where := VBoxContainer.new()
	where.add_theme_constant_override("separation", -4)  # off the scale: closes up the leading between the country and the date
	where.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(where)
	_country = Label.new()
	_country.theme_type_variation = "Heading"
	_country.add_theme_color_override("font_color", Palette.INK)
	_country.mouse_filter = Control.MOUSE_FILTER_PASS
	# No wider than the month under it: a long name (a country with its mods) is
	# cut short with an ellipsis, and whole in its tooltip.
	_country.clip_text = true
	_country.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	where.add_child(_country)
	_date = _date_button()
	where.add_child(_date)


## Approval and political capital first on the bar and the last to give way:
## the centre of the board is covered whenever a popup is open, and capital is what every
## decision is paid in.
func _build_vital(row: HBoxContainer) -> void:
	_vital = Palette.hbox(0, "vital")
	row.add_child(_vital)
	_capital = _chip_button("Political capital")
	_capital.name = "capital"
	_capital.visible = false
	# Pressed, the capital opens its own card, as every other figure on the bar does: its history and
	# why it moved, built as a statistic's card is.
	_capital.pressed.connect(func() -> void: open_capital(_capital.get_global_rect()))
	var line: HBoxContainer = _capital.get_meta("value").get_parent()
	var coin := Palette.coin(22)
	line.add_child(coin)
	line.move_child(coin, 0)
	_vital.add_child(_capital)


## Search and Add policy, kept with words on a narrow window too.
func _build_finders(row: HBoxContainer) -> void:
	search = Search.new()
	search.fitted.connect(func() -> void: _fit_bar.call_deferred())
	search.searched.connect(_searched)
	search.pointed.connect(func(result: Dictionary) -> void: board.light(str(result.get("node", ""))))
	search.picked.connect(_open_result)
	row.add_child(search)
	var add := Button.new()
	_add_button = add
	add.name = "open_add_policy"
	add.text = "Add policy"
	add.icon = Palette.sized(_plus(), 20)  # a plus
	add.theme_type_variation = "Quiet"
	add.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Focus.tip(add, "Add policy (A)")
	add.accessibility_name = "Add policy"  # its words go on a narrow window, its name stays
	add.pressed.connect(func() -> void: open_add_policy())
	row.add_child(add)


## The Budget, Parliament, the Cabinet where the game has one, and the key to the board.
func _build_openers(row: HBoxContainer) -> void:
	for spec in [["Budget", "balance", "budget", "B"], ["Parliament", "parliament", "parliament", "P"], ["Cabinet", "people", "cabinet", "C"]]:
		var button := Palette.button(spec[0], "Quiet")
		button.name = "open_" + spec[2]
		button.icon = Palette.icon(spec[1], 20)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var which: String = spec[2]
		button.pressed.connect(func() -> void: open_overlay(which))
		Focus.tip(button, "%s (%s)" % [spec[0], spec[3]])
		button.set_meta("words", spec[0])
		button.accessibility_name = "The " + spec[0] if spec[2] != "parliament" else spec[0]  # its pictogram alone on a narrow window
		row.add_child(button)
		_wide.append(button)
	_parliament_button = row.get_node("open_parliament")
	_cabinet_button = row.get_node("open_cabinet")
	# The key to the board.
	var key := Palette.button("?", "Quiet")
	key.name = "open_key"
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key.custom_minimum_size.x = 34
	Focus.tip(key, "Key (K)")
	key.accessibility_name = "The key"  # "?" is not its name
	key.pressed.connect(show_key)
	row.add_child(key)


## The Menu takes the keyboard, last in the bar's Tab order: Enter or Space opens it, the arrows move in it
## and its submenus, Esc shuts it and leaves the keyboard on it.
func _build_menu(row: HBoxContainer) -> void:
	_menu = MenuButton.new()
	_menu.name = "menu"
	_menu.text = "Menu"
	Focus.tip(_menu, "Menu")
	_menu.flat = false
	_menu.theme_type_variation = "Quiet"
	_menu.focus_mode = Control.FOCUS_ALL
	_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_menu)


## The month, a button drawn as the words alone.
func _date_button() -> Button:
	# A button drawn as the words alone (no box: the bar is fitted to the words), with
	# the ring when it has the keyboard and the links' blue under the pointer, as the label had.
	var date := Button.new()
	date.name = "date"
	date.focus_mode = Control.FOCUS_ALL
	date.alignment = HORIZONTAL_ALIGNMENT_LEFT
	date.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(date, "bar_figure")  # the top bar keeps its size
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		date.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	# The house ring, its top edge drawn inside the line's own leading: the country's name stands
	# close above (the two lines are closed up), and the ring ran through its letters.
	var ring := Palette.focus_ring()
	ring.expand_margin_top = -2.0
	ring.expand_margin_left = 6.0  # clear of the first letter, which stands on the button's edge
	date.add_theme_stylebox_override("focus", ring)
	for state in ["font_color", "font_focus_color", "font_pressed_color", "font_disabled_color"]:
		date.add_theme_color_override(state, Palette.INK)
	for state in ["font_hover_color", "font_hover_pressed_color"]:
		date.add_theme_color_override(state, Palette.BLUE)  # a link: the date opens the month's report again
	return date


## Next month, 3 months and a year, side by side.
func _build_runs(runs: HBoxContainer) -> void:
	for spec in [["Next month", 1, "Next month (Space)"], ["3 months", 3, "3 months"], ["Year", 12, "1 year"]]:
		var button := Palette.button(spec[0], "Primary" if spec[1] == 1 else "Segment")
		button.name = "advance_%d" % spec[1]
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Focus.tip(button, spec[2])
		button.accessibility_name = spec[0]  # "3 mo" is not said
		var count: int = spec[1]
		# Once the game is over the main button reads "New game", and only a press of it
		# starts one (advance() never does; Space on it does nothing then).
		button.pressed.connect(func() -> void:
			if count == 1 and game_over():
				new_game()
			elif count == 1:
				run_on()
			else:
				advance(count))
		# A press while the engine is busy runs once it is free. The button is drawn
		# disabled then, and a disabled button gives no "pressed".
		button.gui_input.connect(func(event: InputEvent) -> void: _press_while_busy(button, count, event))
		runs.add_child(button)
		_advance.append(button)


func _fill_menu(menu: PopupMenu) -> void:
	# The Menu opens on Save, its first item (the keyboard goes to the first: it opened
	# on New game, and Enter, Enter left the game).
	# "Reload model" is not in the Menu; its key stays for people who write mods.
	for item in [["Save", 0], ["Load", 1]]:
		menu.add_item(item[0], item[1])
	menu.add_separator()
	menu.add_check_item("Amounts a year", 3)
	var scales := PopupMenu.new()
	scales.name = "scale"
	scales.add_radio_check_item("Automatic", 100)
	for s in SCALES:
		scales.add_radio_check_item(Format.whole_percent(s), roundi(s * 100.0) + 1000)
	scales.id_pressed.connect(func(id: int) -> void: set_ui_scale(0.0 if id == 100 else (id - 1000) / 100.0))

	menu.add_submenu_node_item("Size of the screen", scales, 5)
	# The size of the words on cards, sheets, the report, the strip's line and tooltips,
	# apart from the board's (which the window holds no more of), kept with the screen's size.
	var texts := PopupMenu.new()
	texts.name = "text_size"
	for f in Palette.TEXT_SIZES:
		texts.add_radio_check_item(Format.whole_percent(f), roundi(f * 100.0))
	texts.id_pressed.connect(func(id: int) -> void: set_text_size(id / 100.0))
	menu.add_submenu_node_item("Size of the text", texts, 14)
	menu.add_check_item("Full screen", 10)
	# Sound on or off and its volume, kept with the screen size.
	menu.add_check_item("Sound", 7)
	var volumes := PopupMenu.new()
	volumes.name = "volume"
	for v in [25, 50, 75, 100]:
		volumes.add_radio_check_item("%d%%" % v, v)
	volumes.id_pressed.connect(func(id: int) -> void: set_volume(id / 100.0))
	menu.add_submenu_node_item("Volume", volumes, 8)
	menu.add_check_item("Music", 15)  # the music on or off; it follows the volume
	menu.add_separator()
	menu.add_item("The key", 4)
	menu.add_item("Keyboard", 6)  # "Keys" beside "The key" read as the same thing
	menu.add_item("Credits", 13)  # what the game is made with, a sheet of its own
	# The keys of one letter (B, P, A, K, R, /) can be turned off, for a player who
	# speaks to the computer or presses keys by chance; Ctrl, Tab, Esc, Space and Enter stay.
	menu.add_check_item("Letter keys", 12)
	# A new game, back to the start screen (the way on after a lost election).
	# Last, after a rule, and it asks first while the game has months not saved.
	menu.add_separator()
	menu.add_item("New game", 11)
	menu.id_pressed.connect(func(id: int) -> void:
		menu_action(["save", "load", "reload", "per_year", "key", "", "help", "sound", "", "", "fullscreen", "new", "letter_keys", "credits", "", "music"][id]))
	# Every item that has a key shows it the same way, at its right in the muted ink
	# (the menu's accelerator column): The key, K; Full screen, F11; Automatic, Ctrl+0. Only "Full
	# screen    F11" showed its key, in its words. The Menu acts on none of them itself while it is
	# shut: the keys are the screen's (_unhandled_input), and Letter keys can turn K off.
	_menu.set_disable_shortcuts(true)
	for list in [menu, scales, texts, volumes]:
		list.add_theme_color_override("font_accelerator_color", Palette.MUTED)
	menu.set_item_accelerator(menu.get_item_index(10), KEY_F11)
	scales.set_item_accelerator(scales.get_item_index(100), KEY_MASK_CTRL | KEY_0)


## The top bar never overflows the window, and what gives way as the window
## narrows does so in a stated order, each step only when the one before was not enough:
## first the words on the Budget and Parliament buttons (their pictograms stay) and on "3
## months" and "Year" ("3 mo", "1 yr"); then the search field, to the narrower of its widths and
## then to its button (it opens to type in, and the figures give way to it while it is
## open); then the headline figures, one at a
## time, least important first: in the order of `[play] give_way`, then any it does not name
## from the right; last, on a window too narrow even then, Add policy's words (its pictogram
## stays). Approval and political capital never give way. `bar_state()` says how far it went.
func _fit_bar() -> void:
	if _fitting:
		return
	_fitting = true
	# Judged by the screen's own width, not the bar's (which grows to what it holds, so a bar
	# laid out wide could never find itself narrow again).
	var room := size.x
	var row: Control = _bar.get_child(0)
	var band := _bar.get_theme_stylebox("panel")
	room -= band.get_margin(SIDE_LEFT) + band.get_margin(SIDE_RIGHT)
	var fits := func() -> bool: return row.get_combined_minimum_size().x <= room
	_reserve_room()
	_words(true)
	_add_button.text = "Add policy"
	_chips_rule.visible = true  # counted in every fit, so hiding it at the end changes no decision
	search.set_compact(false, false)
	for chip in _chips.get_children():
		(chip as Control).visible = true
	_kicker(true)
	_bar_state = {"mods": true, "words": true, "search": true, "hidden": PackedStringArray(), "add_words": true}
	# First, the kicker's count of mods (a headline figure matters more).
	if not fits.call() and _kicker_words[1] != "":
		_kicker(false)
		_bar_state["mods"] = false
	if not fits.call():
		_words(false)
		_bar_state["words"] = false
	if not fits.call():
		search.set_compact(false, true)  # the narrower of its two widths first
	if not fits.call():
		search.set_compact(true, true)
		_bar_state["search"] = not search.is_button()
	if not fits.call():
		var hidden := PackedStringArray()
		for key in _give_way():
			(_chip[key]["button"] as Control).visible = false
			hidden.append(key)
			if fits.call():
				break
		_bar_state["hidden"] = hidden
	if not fits.call():
		_add_button.text = ""
		_bar_state["add_words"] = false
	# No rule before the figures when every one of them has given way.
	_chips_rule.visible = _chips.get_children().any(func(c): return (c as Control).visible)
	# The row is laid out afresh after every fit. The search field grows at once
	# when it is tried at its wider sizes, and a fit that ends where it began changes no
	# least size, so nothing else would bring the field back to its button.
	(row as Container).queue_sort()
	_fitting = false
	_place_results.call_deferred()


## The bar is fitted as it will be at its fullest, so the headline figures it shows
## are chosen once for a width and nothing comes or goes as the game runs (Unemployment stood on
## the bar in January and left it in February, when the approval's change first took room): each
## figure keeps the room of its widest form (its digits all 8s, never less than it has kept
## before), the approval's change the room of "−10.0 pts" or "−0.88 pts", the capital the room of
## "100.0" and of its widest note ("→ 88.8", "88.8 short", "full"), and
## the status line none: "working…" takes only the room the bar has spare, and is cut rather than
## push a figure off. (The date keeps the longest month's room, Next month the
## room of its own words when it says "Decide".)
func _reserve_room() -> void:
	for key in _chip:
		var button: Control = _chip[key]["button"]
		var value: Label = button.get_meta("value")
		_keep_room(value, _widest_form(value.text))
		if key == _approval_key():
			var entry: Dictionary = _chip[key]["entry"]
			var change: Label = button.get_meta("change")
			var px := change.get_theme_font_size("font_size")
			var widest := 0.0
			for d in [-10.88, -0.888, -88.8]:
				widest = maxf(widest, Palette.words_width(change, fmt.change(entry, d)))
			change.custom_minimum_size.x = maxf(change.custom_minimum_size.x, widest + Palette.mark_room(px))
	if _capital != null:
		_keep_room(_capital.get_meta("value"), "100.0")


## A figure's widest form: its digits all 8s (the widest in the bar's face).
static func _widest_form(text: String) -> String:
	return RegEx.create_from_string("[0-9]").sub(text, "8", true)


func _keep_room(label: Label, text: String) -> void:
	label.custom_minimum_size.x = maxf(label.custom_minimum_size.x, Palette.words_width(label, text))


## A plus, for Add policy: a heavy cross of the pictograms' weight, drawn here as
## they are (white, from vectors 512 units across, so `Palette.sized` makes it sharp at any
## size and the button's own ink tints it); client/icons has none.
static var _plus_drawing: Texture2D


static func _plus() -> Texture2D:
	if _plus_drawing == null:
		_plus_drawing = DPITexture.create_from_string("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 512 512\"><path fill=\"#fff\" d=\"M204 60h104v144h144v104H308v144H204V308H60V204h144z\"/></svg>")
	return _plus_drawing


var _fitting := false
## The kicker: [the country's name, the mods' part (" · 1 MOD") or ""].
var _kicker_words := ["", ""]
var _add_button: Button
var _chips_rule: Control
var _bar_state := {"mods": true, "words": true, "search": true, "hidden": PackedStringArray(), "add_words": true}


## The kicker with its count of mods or without, as wide as its words (never cut).
func _kicker(with_mods: bool) -> void:
	_country.text = str(_kicker_words[0]) + (str(_kicker_words[1]) if with_mods else "")
	_country.custom_minimum_size.x = Palette.words_width(_country, _country.text) + 4.0


## How the top bar stands: `mods` (the kicker has its count of mods),
## `words` (its buttons have theirs), `search` (the field
## is open, not its button), `hidden` (the headline figures that gave way, in order),
## `add_words` (Add policy has its words).
func bar_state() -> Dictionary:
	return _bar_state


func _words(on: bool) -> void:
	for button in _wide:
		button.text = str(button.get_meta("words")) if on else ""
	# Short, still a length of time ("+3" and "+12" read as scores).
	_advance[1].text = "3 months" if on else "3 mo"
	_advance[2].text = "Year" if on else "1 yr"


## The headline figures that may give way (every one but approval), least important first.
func _give_way() -> Array:
	var order := []
	for key in play.get("give_way", []):
		if _chip.has(str(key)) and str(key) != _approval_key() and not order.has(str(key)):
			order.append(str(key))
	var rest: Array = _chip.keys().filter(func(k): return k != _approval_key() and not order.has(k))
	rest.reverse()
	return order + rest


## A gap between the top bar's groups.
func _rule() -> Control:
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(12, 0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _chip_button(caption: String) -> Button:
	var button := Button.new()
	button.theme_type_variation = "Chip"
	button.size_flags_vertical = Control.SIZE_FILL
	button.custom_minimum_size = Vector2(0, BAR_HEIGHT - 14)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -3)  # off the scale: closes up the leading between a caption and its figure
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_right = -8
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(box)
	var label := Label.new()
	label.text = caption  # a tile's head, in sentence case
	label.theme_type_variation = "Muted"
	label.add_theme_font_override("font", Palette.text(500))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	var line := Palette.hbox(8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	var value := Label.new()
	value.name = "value"
	value.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(value, "bar_figure")
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(value)
	var change := Label.new()
	change.name = "change"
	change.add_theme_font_override("font", Palette.text(600))
	Palette.set_type(change, "bar_caption")
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(change)
	button.set_meta("value", value)
	button.set_meta("change", change)
	button.set_meta("label", label)
	# The chip is as wide as its widest line.
	box.minimum_size_changed.connect(func() -> void:
		button.custom_minimum_size.x = box.get_combined_minimum_size().x + 16.0)
	return button


func _update_menu() -> void:
	if _menu == null:
		return
	var menu := _menu.get_popup()
	var busy := game != null and game.is_busy()
	menu.set_item_disabled(menu.get_item_index(0), not started or busy or failed or lost)
	menu.set_item_disabled(menu.get_item_index(1), busy or game == null or saves_held().is_empty())
	menu.set_item_disabled(menu.get_item_index(2), busy or not started)
	menu.set_item_checked(menu.get_item_index(3), fmt.per_year)
	# The size chosen is the one applied (a factor the window cannot hold is brought
	# down), and a factor the window cannot hold is shown and cannot be chosen.
	var scales: PopupMenu = menu.get_node("scale")
	var room := scale_room()
	for i in scales.item_count:
		var id := scales.get_item_id(i)
		var factor := (id - 1000) / 100.0
		scales.set_item_checked(i, (id == 100 and _scale_choice <= 0.0) or (id >= 1000 and _scale_choice > 0.0 and is_equal_approx(factor, _scale_applied)))
		scales.set_item_disabled(i, id >= 1000 and factor > room + 0.001)
		# Automatic says what it picked ("Automatic, 125%"), so the one mark is on the
		# size in force and no second item disagrees with it (125% stood unchecked beside it).
		if id == 100:
			scales.set_item_text(i, "Automatic" + (", " + Format.whole_percent(_scale_applied) if _scale_choice <= 0.0 else ""))
	var texts: PopupMenu = menu.get_node("text_size")
	# One kind of mark for every item: a size the window cannot hold is greyed with the
	# same box as the rest (the theme gave a greyed radio item a round dot of its own). Taken from
	# the game's theme once the list stands under it.
	for list: PopupMenu in [scales, texts]:
		if list.is_inside_tree() and not list.has_theme_icon_override("radio_unchecked_disabled"):
			for state in ["radio_checked", "radio_unchecked"]:
				list.add_theme_icon_override(state + "_disabled", list.get_theme_icon(state))
	var text_room := text_size_room()
	for i in texts.item_count:
		var f := texts.get_item_id(i) / 100.0
		texts.set_item_checked(i, is_equal_approx(f, Palette.text_scale))
		texts.set_item_disabled(i, f > text_room + 0.001)
	menu.set_item_checked(menu.get_item_index(12), letter_keys)
	menu.set_item_accelerator(menu.get_item_index(4), KEY_K if letter_keys else KEY_NONE)  # its key while it works
	menu.set_item_checked(menu.get_item_index(7), Sound.enabled)
	menu.set_item_checked(menu.get_item_index(15), Sound.music)
	menu.set_item_checked(menu.get_item_index(10), fullscreen)
	var volumes: PopupMenu = menu.get_node("volume")
	for i in volumes.item_count:
		volumes.set_item_checked(i, is_equal_approx(volumes.get_item_id(i) / 100.0, Sound.volume))
	menu.set_item_disabled(menu.get_item_index(9), not started)
	menu.set_item_disabled(menu.get_item_index(11), not started or busy)


## The months run since the game was last saved or loaded (or began: its opening
## month is not the player's).
var _saved_at := 0
## The saves asked of the engine and not yet written, oldest first (the engine
## answers in order): {"path", "steps": the months it holds, counted when it was asked for,
## "auto": made at a month's end, "leave": Save and leave, "game": _game_serial then}.
var _saves_asked: Array[Dictionary] = []
## Counts the games started and loaded. A save made for an earlier one is not
## counted for the game now on screen.
var _game_serial := 0
## In a web browser, a save written and not yet found in the browser's storage (one
## of _saves_asked). Empty when none waits.
var _save_kept := {}
## A month has run since the screen was last brought up to date (a load or a reload
## also brings it up to date, and is no month's end).
var _month_ran := false
## A problem with saving in this browser has been shown once; a month's own save
## does not show it again.
var _save_problem_shown := false
## The small sheet that asks before a game with months not saved is left.
var leave_sheet: Sheet


## True while the game has months not saved: run since it was last saved or loaded
## (a game over, lost or stopped, has nothing left to save for).
func unsaved() -> bool:
	return started and not lost and not failed and game.steps_done() > _saved_at


## The Menu's New game. Leaving a game is never one stray key: with months not saved
## it asks first, on a small sheet with three plain buttons (Save and leave, Leave, Stay; Esc and
## Close are Stay); with none, it goes to the start screen at once.
func leave_game() -> void:
	if not unsaved():
		new_game()
		return
	if is_instance_valid(leave_sheet):
		leave_sheet.queue_free()
	close_popup()
	var sheet := _new_sheet("New game", 560.0)
	sheet.name = "leave_sheet"
	leave_sheet = sheet
	var months := game.steps_done() - _saved_at
	var state := Palette.label("%d %s not saved" % [months, "month" if months == 1 else "months"], "Muted")
	sheet.body.add_child(state)
	sheet.add_action("Save and leave", func() -> void:
		sheet.close()
		save_game(true), true).name = "save_and_leave"
	sheet.add_action("Leave", func() -> void:
		sheet.close()
		new_game()).name = "leave"
	sheet.add_action("Stay", sheet.close).name = "stay"
	sheet.closed.connect(func() -> void: sheet.queue_free.call_deferred())
	sheet.open()
	_update_input()


## The menu's actions, by name: "new", "save", "load", "reload", "per_year", "key", "help".
func menu_action(action: String) -> void:
	match action:
		"new":
			leave_game()
		"save":
			save_game()
		"load":
			load_game()
		"reload":
			reload_model()
		"per_year":
			show_per_year(not fmt.per_year)
		"key":
			show_key()
		"help":
			_show_dialog("Keyboard", HELP)
		"credits":
			# The map's row whether or not the map is on show, and the Licences sheet.
			var map_row := map_credit()
			_show_dialog("Credits", CREDITS % (map_row if map_row != "" else MAP_CREDIT))  # a sheet of its own
			_dialog.add_action("Licences", show_licences)
		"sound":
			Sound.enabled = not Sound.enabled
			Sound.save_settings()
			_update_menu()
		"music":
			Sound.music = not Sound.music
			Sound.save_settings()
			_update_menu()
		"fullscreen":
			set_fullscreen(not fullscreen)
		"letter_keys":
			letter_keys = not letter_keys
			_save_setting("ui", "letter_keys", letter_keys)
			_update_menu()


## The whole screen, or a window (F11, or the menu), kept with the
## other settings. With the size of the screen on Automatic, the size follows the new height.
var fullscreen := false


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
		# A chosen factor too, held to the window it leaves full screen for.
		get_tree().create_timer(0.25).timeout.connect(func() -> void: _apply_scale(_scale_choice))
	_save_setting("ui", "fullscreen", on)
	_update_menu()


func set_volume(volume: float) -> void:
	Sound.volume = clampf(volume, 0.0, 1.0)
	Sound.enabled = true
	Sound.save_settings()
	_update_menu()
	Sound.play("open")


func _save_setting(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value(section, key, value)
	config.save(SETTINGS)


## Rebuilds everything that depends on the model: after opening, loading or reloading.
func _model_changed() -> void:
	_model_version += 1  # the panels are built again: the next refresh fills them
	catalogue = game.catalogue()
	await _breathe()
	fmt.configure(catalogue, play)
	entries.clear()
	rows.clear()
	_rate_rows.clear()
	var lever_entries := []
	for entry in catalogue.get("entries", []):
		entries[entry["name"]] = entry
		if str(entry["row"]) != "":
			rows[entry["row"]] = entry
		if entry["kind"] == "lever" and entry.get("player", true):
			lever_entries.append(entry)
	# A figure as it would stand without a question's answer has a name the loader made from the
	# question's ("Business investment before events transition"): it takes the figure's own.
	for name in entries:
		var figure: Dictionary = entries.get(_figure_of(str(name)), {})
		if str(name).contains("_before_") and figure.has("label"):
			entries[name]["label"] = str(figure["label"]) + ", your decisions apart"
	await _breathe()
	close_popup()
	budget.build(catalogue, entries, str(play.get("government", "government")))
	politics.build(play)
	await _breathe()
	board.held = true  # it is laid out by the refresh that follows, with its figures
	board.build(entries, play, lever_entries, _key_label, game.latest, game.pending())
	await _breathe()
	politics.build_groups(board, play.get("web", {}), scenario_path.get_base_dir())
	await _breathe()
	_build_headline()
	# The situations, as they stand now (nothing is announced for a game just
	# opened, loaded or reloaded).
	situations.clear()
	_situations_on.clear()
	for entry in catalogue.get("entries", []):
		if str(entry.get("situation", "")) != "":
			situations.append(entry)
			_situations_on[entry["name"]] = game.latest(str(entry["row"])) == true
	dilemmas = catalogue.get("dilemmas", [])
	taboos = Taboo.read(game)
	_map_situations()
	_build_index()
	_kicker_words = [str(play.get("country", game.scenario_name())).to_upper(), ""]
	_kicker(true)
	_parliament_button.visible = not politics.settings.is_empty()
	# The cabinet, where a mod the scenario adds gives the game one.
	_cabinet = _read_cabinet()
	_cabinet_picks.clear()
	_next_cells.clear()
	_next_asked = []
	_cabinet_button.visible = not _cabinet.is_empty()
	cabinet_panel.choosing = ""
	_party = _read_party()
	_next_rows.clear()
	_party_shown = []


func _headline_keys() -> Array:
	var keys: Array = play.get("headline", [])
	if keys.is_empty():
		keys = play.get("watch", [])
	# The top bar's approval is the player's own bloc's rating when there is one.
	var support := str(play.get("politics", {}).get("support", ""))
	var approval := _approval_key()
	return keys.slice(0, 6).map(func(k: Variant) -> Variant: return approval if support != "" and str(k) == support else k)


## The approval the centre and the top bar show: the player's own bloc's rating
## when the scenario names one ([play.politics] `own`), else the governing blocs' (`support`).
func _approval_key() -> String:
	var settings: Dictionary = play.get("politics", {})
	var own := str(settings.get("own", ""))
	return own if own != "" and not _key_entry(own).is_empty() else str(settings.get("support", ""))


## Whether the figures at `from_step` and now were taken under different governments: an
## election in those months changed who governs. A figure of backing for the government is taken
## a month after who governs is set, so the election's own month still counts as the old one.
func government_changed_since(from_step: int, partners_too := false) -> bool:
	if game == null:
		return false
	var held: Dictionary = game.last_election()
	if held.is_empty():
		return false
	var at := int(held["steps_done"])
	if at < from_step or at > game.steps_done() - 1:
		return false
	var who: Dictionary = held.get("cells", {}).get(str(play.get("politics", {}).get("governing", "")), {})
	if who.is_empty():
		return false
	# Partners that back it from outside (`supply`) may come and go: the government is your own party's still.
	# Its approval fell 2.3 points the month after it won a majority without them, and nothing said so.
	var own := _own_bloc()
	if not partners_too and play.get("politics", {}).get("supply") == true and own >= 0:
		return float(who["values"][own]) != float(who["previous"][own])
	return Array(who["values"]) != Array(who["previous"])


## A group's share as the month's report names it (PoliticsPanel.approval_words). In the
## month of an election that changed who governs, the figures are still the old government's, so
## the words are too.
func _backing_words() -> String:
	var held: Dictionary = game.last_election()
	if not held.is_empty() and int(held["steps_done"]) == game.steps_done():
		var who: Dictionary = held.get("cells", {}).get(str(play.get("politics", {}).get("governing", "")), {})
		if not who.is_empty() and Array(who["values"]) != Array(who["previous"]):
			var parties := Array(who["previous"]).filter(func(v): return float(v) >= 0.5).size()
			return politics.backing_words(parties > 1)
	return politics.approval_words()


## A row that measures backing for the government: the approval, the governing
## parties' total, and each group's share.
func backs_government(row: String) -> bool:
	var settings: Dictionary = play.get("politics", {})
	if row != "" and (row == str(settings.get("own", "")) or row == str(settings.get("support", ""))):
		return true
	for key in board.keys_of("group"):
		if str(board.nodes[key]["row"]) == row:
			return true
	return false


## A headline key is a row name, optionally with "-" in front to show it negated.
func _key_entry(key: String) -> Dictionary:
	return rows.get(key.trim_prefix("-"), {})


func _key_label(key: String) -> String:
	var labels: Dictionary = play.get("labels", {})
	if labels.has(key):
		return str(labels[key])
	var support := str(play.get("politics", {}).get("support", ""))
	if key == _approval_key() and labels.has(support):
		return str(labels[support])  # the own bloc's rating keeps the name "Approval"
	# The government's own figure is "Approval" wherever it is named (the top bar and
	# the centre call it that), not the model's "Government's poll rating" on the board and in
	# the month's report of a scenario that gives it no label of its own.
	if key != "" and key == _approval_key():
		return "Approval"
	# The governing parties' rating, where it is not the approval: by the word
	# Parliament's head gives it in a coalition ("Coalition"); "Approval" when one party governs,
	# whose figure it then is.
	if key != "" and key == support:
		return politics.approval_word() if politics != null else "Approval"
	return str(_key_entry(key).get("label", key))


func _build_headline() -> void:
	for child in _chips.get_children():
		child.queue_free()
	for child in _vital.get_children():
		if child != _capital:
			child.queue_free()
	_chip.clear()
	for key in _headline_keys():
		var entry := _key_entry(key)
		if entry.is_empty():
			continue
		var chip := _chip_button("Approval" if key == _approval_key() else _key_label(key))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.name = "chip_" + key
		# A figure on the bar has its name; no description stands over it.
		var row_key: String = key
		chip.pressed.connect(func() -> void: open_indicator(str(entry["name"]), row_key, chip.get_global_rect()))
		# The approval stands with the capital, first on the bar.
		if key == _approval_key():
			_vital.add_child(chip)
			_vital.move_child(chip, 0)
		else:
			_chips.add_child(chip)
		_chip[key] = {"button": chip, "entry": entry, "shown": null}
	_fit_bar.call_deferred()


# ---------------------------------------------------------------------------- reading

func latest_value(key: String) -> Variant:
	var v: Variant = game.latest(key.trim_prefix("-"))
	return _negated(key, v)


func previous_value(key: String) -> Variant:
	var v: Variant = game.previous(key.trim_prefix("-"))
	return _negated(key, v)


static func _negated(key: String, v: Variant) -> Variant:
	if v == null or not key.begins_with("-"):
		return v
	return -v


func _start_of(lever: String) -> Variant:
	var values: PackedFloat64Array = game.series(lever)
	return values[0] if not values.is_empty() else game.latest(lever)


## What an engine event changed, redrawn: the sheets only while open (they are
## refreshed when they open), the board's state without laying it out again.
##
## `first`: the board's first figures are in, and it is laid out: in steps, in a game started or
## loaded so.
func _refresh(stepped := false, first := false) -> void:
	_show_date()
	var modded := PackedStringArray()
	for mod in game.active_mods():
		if not mod.get("play", false):  # a part of the game the scenario adds is not a mod the player chose
			modded.append(str(mod["name"]))
	# The country's name is never cut: the mods' names are under the pointer, and the
	# name carries only how many there are ("UNITED KINGDOM +1"); the label is as wide as its
	# whole text measured in its own face, capitals and spacing.
	Focus.tip(_country, "" if modded.is_empty() else "With " + ", ".join(modded))
	# The count in words ("UNITED KINGDOM · 1 MOD"): "+1" read as a change. The mods'
	# part is the first thing on the bar to give way (_fit_bar): the name alone, whole, where the
	# bar is short of room; the mods stay in its tooltip and its spoken name.
	var kicker := [str(play.get("country", game.scenario_name())).to_upper(),
		(" · %d MOD%s" % [modded.size(), "" if modded.size() == 1 else "S"]) if not modded.is_empty() else ""]
	if kicker != _kicker_words:
		_kicker_words = kicker
		_country.accessibility_name = "".join(kicker)
		_kicker(true)
		_fit_bar.call_deferred()
	# The chips and the sheets show the game's figures, which change only with a month,
	# a load or a new model. A refresh for anything else (a lever moved, a card opened) leaves them.
	var figures := Vector2i(game.steps_done(), _model_version)
	var fresh := figures != _shown_figures
	if fresh and figures.y != _shown_figures.y:
		_governing_seen = null  # the sheet was built again
	_shown_figures = figures
	if fresh or stepped:
		for key in _chip:
			_show_chip(key, stepped)
	await _breathe()
	_refresh_sheets(fresh)
	await _breathe()
	Web.group_word = politics.approval_word()  # the board's groups and the key say it too
	var pending: Dictionary = game.pending()
	for name in _costs.keys():
		if not pending.has(name):
			_costs.erase(name)
	_note_falls()
	var capital := _show_capital()
	_show_centre()
	var lays := first and in_steps and board.held
	if board.held and not _board_waits and not lays:
		board.held = false
	board.refresh(latest_value, previous_value, game.latest, _start_of, pending, stepped)
	await _breathe()
	if lays:
		board.lay_in_steps()
	# The lines from laws moved to the groups, in points; handed over only when the table
	# changes (handed on every refresh, it redrew the links while the effects table arrived).
	var standing := [_law_table(), _model_version]
	if standing != _standing_sent:
		_standing_sent = standing
		board.set_standing(standing[0])
	if fresh:
		_cabinet = _read_cabinet()  # before the strip, whose flags name the restless
		_cabinet_picks.clear()  # a month run has made the changes waiting
		_next_cells.clear()
		_cabinet_button.visible = not _cabinet.is_empty()  # none before the first month is in
		_party = _read_party()  # before the strip, whose flags warn of a challenge
		_next_rows.clear()
		politics.show_taboos(taboo_rows())  # each month, after the board's figures
	_ask_next_month()
	strip.set_flags(_flags())
	# Each situation in force flags its node.
	var flags := {}
	for entry in situations:
		var name := str(entry["name"])
		if _situations_on.get(name, false) and _situation_nodes.has(name):
			var k: String = _situation_nodes[name]
			flags[k] = Array(flags.get(k, [])) + ["good" if _situation_good(entry) else "bad"]
	board.node_flags = flags
	_show_taboos()
	_show_pledges()
	_show_cabinet(capital)
	_show_party()
	_refresh_popup(pending, capital)
	_set_controls(not failed and not lost)
	_fit_bar()  # the figures' widths move with their values


## The date on the top bar: the month shown. No "1/60" after it: the 60 is the
## length of play, not of the parliament, and read against the centre's "Election in 54
## months" it said the wrong thing; the months to the election are the centre's.
func _show_date() -> void:
	var done := game.steps_done()
	_date.text = fmt.month_name(maxi(done - 1, 0)) + ("  ·  start" if done == 0 else "")
	# The date keeps the room of the year's longest month, so the bar is fitted the
	# same in May as in September and no headline figure comes and goes with the month's name.
	# Measured once a game, over every month of the term and the year after it.
	var stamp := "%d-%d-%d" % [fmt.start_year, fmt.start_month, term]
	if _date.get_meta("room_for", "") != stamp:
		var face := _date.get_theme_font("font")
		var px := _date.get_theme_font_size("font_size")
		var widest := 0.0
		for k in term + 12:
			widest = maxf(widest, face.get_string_size(fmt.month_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		_date.custom_minimum_size.x = ceilf(widest)
		_date.set_meta("room_for", stamp)


## What moved each stance last: the newest bill passed among the levers its
## formula reads (from the catalogue, so no engine call).
func _stance_moves() -> void:
	var words := {}
	var changes := game.changes()
	for item in play.get("web", {}).get("stances", []):
		var row := str(item.get("row", ""))
		var entry: Dictionary = rows.get(row, {})
		var reads: PackedStringArray = entry.get("inputs", PackedStringArray())
		for i in range(changes.size() - 1, -1, -1):
			var c: Dictionary = changes[i]
			if c.get("passed", true) and reads.has(str(c["lever"])):
				var key := board.holds(str(c["lever"]))
				var label := str(board.policy_node(key).get("long_label", board.policy_node(key).get("label", c["lever"]))) if key != "" else str(c["lever"])
				words[row] = "last moved by %s, %s" % [label, fmt.month_name(int(c["step"]))]
				break
	politics.last_moved = words


## The sheets' figures. Only when the game's figures have changed (`fresh`). The
## Budget is kept up to date while shut (its lines are read elsewhere). Parliament is filled
## when it opens; while shut, only when the governing parties change, as the word "Coalition"
## is read from it.
func _refresh_sheets(fresh := true) -> void:
	if fresh:
		_stance_moves()
		budget.refresh(game.latest, game.previous,
			func(row: String) -> Variant:
				var values: PackedFloat64Array = game.series(row)
				return null if values.is_empty() or is_nan(values[0]) else values[0], game.steps_done())
		_politics_due = true
	if not _politics_due:
		return
	var governing: Variant = _governing_now()
	if not _parliament_sheet.visible and governing == _governing_seen:
		return
	_politics_due = false
	_governing_seen = governing
	# The month after an election that changed who governs, backing for the government
	# shows no change on the sheet, as on the top bar.
	politics.new_government = government_changed_since(game.steps_done() - 1)
	politics.refresh(game.cells,
		game.latest, game.previous,
		game.steps_done())
	_show_causes()


## Parliament's causes of approval since the first month, while one government has held since; in a
## game with an outlook, since the last election, and what each is heading for at the next (`_outlook`).
func _show_causes() -> void:
	var outlook: bool = play.get("politics", {}).get("outlook") == true
	var since := _vote_since() if outlook else 0
	if government_changed_since(since + 1 if since > 0 else 0):
		politics.show_causes([], "")
		return
	var ahead := _causes_ahead(since)
	politics.show_causes(approval_causes(since), fmt.month_name(maxi(since - 1, 0)), ahead,
		fmt.month_name(int(_outlook["election"])) if not ahead.is_empty() else "",
		[approval_moved(since), approval_moved(since, _outlook["rows"]) if not ahead.is_empty() else 0.0])


## What holds your party's approval where it stands, by the vote's own terms
## ([play.politics] `approval_causes`, each a row in shares of likely voters against the first
## month, and the statistic it follows): [[name, points, board key or ""]], largest first. Each
## at its level now, or (`since` 1 or more) its move over the months run from the month `since`;
## none under a twentieth of a point. `ahead`: the figures in place of the last month's, by row.
func approval_causes(since := 0, ahead := {}) -> Array:
	var out := []
	for cause in play.get("politics", {}).get("approval_causes", []):
		var row := str(cause.get("row", ""))
		var now: Variant = ahead.get(row) if not ahead.is_empty() else (game.latest(row) if row != "" else null)
		if now == null or typeof(now) == TYPE_BOOL:
			continue
		var points := float(now) * 100.0
		if since >= 1:
			var values: PackedFloat64Array = game.series(row)
			if values.size() < since or is_nan(values[since - 1]):
				continue
			points -= values[since - 1] * 100.0
		if absf(points) < 0.05:
			continue
		var see := "indicator:" + str(cause.get("see", ""))
		out.append([str(entries.get(row, {}).get("label", row)), points, see if board.nodes.has(see) else ""])
	out.sort_custom(func(a, b): return absf(float(a[1])) > absf(float(b[1])))
	return out


## Your party's approval against the month `since` (as `approval_causes`), in points: what the causes
## come to together. The causes read one at a time leave a little out where several move at once.
func approval_moved(since := 0, ahead := {}) -> float:
	var row := str(play.get("politics", {}).get("own", ""))
	var values: PackedFloat64Array = game.series(row) if row != "" else PackedFloat64Array()
	var now: Variant = ahead.get(row) if not ahead.is_empty() else game.latest(row) if row != "" else null
	if now == null or values.size() < maxi(since, 1):
		return NAN
	return (float(now) - values[maxi(since - 1, 0)]) * 100.0


## The game's figures as the chips and sheets last showed them: [months run, model
## version]. The version goes up when the panels are built again.
var _shown_figures := Vector2i(-1, -1)
var _model_version := 0
var _politics_due := true
var _governing_seen: Variant = null


## Which parties govern now, as Parliament reads it (null for a model without them).
func _governing_now() -> Variant:
	var name := str(politics.settings.get("governing", ""))
	if name == "":
		return null
	return game.cells(name).get("values", PackedFloat64Array())


## A figure on the top bar; after a month it counts to its new value.
func _show_chip(key: String, count: bool) -> void:
	var chip: Dictionary = _chip[key]
	var entry: Dictionary = chip["entry"]
	var now: Variant = latest_value(key)
	var before: Variant = previous_value(key)
	var value: Label = chip["button"].get_meta("value")
	var change: Label = chip["button"].get_meta("change")
	var shown: Variant = chip["shown"]
	chip["shown"] = now
	if count and now != null and shown != null and typeof(now) != TYPE_BOOL and float(shown) != float(now):
		var integer := typeof(now) == TYPE_INT
		count_to(value, float(shown), float(now), func(v: float) -> String:
			return fmt.value(entry, int(roundf(v)) if integer else v, true, false))
	else:
		_stop_count(value)
		value.text = fmt.value(entry, now, true, false)
	change.text = ""
	if key != _approval_key():
		Palette.verdict_arrow(change, "neither", 0)  # the arrow's room kept, nothing drawn
	Focus.tip(chip["button"], "" if now != null else "Awaiting the first month's figures")
	# The month after a new government takes office, its approval is not set against the
	# last one's: no change is shown.
	if backs_government(key.trim_prefix("-")) and government_changed_since(game.steps_done() - 1):
		before = null
	if now != null and before != null and typeof(now) != TYPE_BOOL and float(now) != float(before):
		var d := float(now) - float(before)
		var better := _better(key)
		# The approval says by how much, as a signed figure in the good or bad colour as
		# the month's report and the popups say a change (an arrow beside it said the sign again);
		# the others leave the figure out, so an arrow is all there is to say which way.
		if key == _approval_key():  # the approval says by how much
			change.text = fmt.change(entry, d)
			# With the verdict's mark before it (Palette.verdict), as every good or bad figure.
			Palette.verdict(change, Bar.verdict(better, d))
		else:
			# The arrow itself carries the verdict, as the board's badge does: solid for
			# the better, hollow for the worse, ink for neither (Palette.verdict_arrow; it was a ▲ ▼
			# glyph from a fallback font with a dot or ring beside it).
			Palette.verdict_arrow(change, Bar.verdict(better, d), 1 if d > 0.0 else -1)
		Focus.tip(chip["button"], "%s on last month" % fmt.change(entry, d))
	# A screen reader is told the chip as the eye reads it, with the change the arrow
	# stands for: "Approval 33.6%, down 0.07 points on last month" (the figure as it ends, not as
	# it counts up to it).
	var spoken := "%s %s" % ["Approval" if key == _approval_key() else _key_label(key), fmt.value(entry, now, true, false)]
	if now == null:
		spoken += ", awaiting the first month's figures"
	elif before != null and typeof(now) != TYPE_BOOL and float(now) != float(before):
		spoken += ", %s on last month" % Format.spoken_change(fmt.change(entry, float(now) - float(before)))
	chip["button"].accessibility_name = spoken


## How long a figure on the top bar takes to count to its new value when a month turns.
const COUNT_TIME := 0.35


## `label` counts from `from` to `to` in COUNT_TIME, easing out, its words at each
## point given by `words`; it ends on exactly the words of `to`. Without a display the words of
## `to` are set at once, so a check reads the bar's final figure straight after a month.
func count_to(label: Label, from: float, to: float, words: Callable) -> void:
	_stop_count(label)
	if DisplayServer.get_name() == "headless" or from == to:
		label.text = words.call(to)
		return
	var tween := label.create_tween()
	label.set_meta("count", tween)
	tween.tween_method(func(v: float) -> void: label.text = words.call(v), from, to, COUNT_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: label.text = words.call(to))


## True while `label` counts to a new figure.
static func counting(label: Label) -> bool:
	if not label.has_meta("count"):
		return false
	var tween: Variant = label.get_meta("count")
	return tween is Tween and (tween as Tween).is_valid() and (tween as Tween).is_running()


static func _stop_count(label: Label) -> void:
	if not label.has_meta("count"):
		return
	var tween: Variant = label.get_meta("count")
	if tween is Tween and (tween as Tween).is_valid():
		(tween as Tween).kill()
	label.remove_meta("count")


## "high" or "low" when the board says which way a row is better, "" otherwise.
func _better(key: String) -> String:
	if key == _approval_key():
		return "high"  # the approval's change in the colour the centre gives it
	var node: Dictionary = board.nodes.get("indicator:" + key, {})
	return str(node.get("better", ""))


## The political capital on the top bar (with what the bills waiting will
## cost); returns it, or -1 for a model without it.
func _show_capital() -> float:
	var name := str(catalogue.get("capital", ""))
	var entry: Dictionary = entries.get(name, {})
	var now: Variant = game.latest(str(entry.get("row", name))) if name != "" else null
	if now == null:
		_capital_text = ""
		_capital.visible = false
		return -1.0
	var before: Variant = game.previous(str(entry.get("row", name)))
	var text := "Political capital %.1f" % float(now)
	if before != null and absf(float(now) - float(before)) >= 0.05:
		var moved := float(now) - float(before)
		text += " (%s%.1f)" % ["+" if moved > 0.0 else Format.MINUS, absf(moved)]  # a true minus
	# What the bills waiting will spend: a bill the Commons would vote down costs nothing
	# (the engine spends capital only on a bill that passes), so it leaves the capital as it is.
	var waiting := _spending()
	var reshuffle := _reshuffle_waiting()
	if reshuffle > 0.0:
		text += " · %.1f for changes waiting" % (waiting + reshuffle)
	elif waiting > 0.0:
		text += " · %.1f for bills waiting" % waiting
	waiting += reshuffle  # the arrow and the spoken words count a reshuffle too
	if waiting <= 0.0 and _capital_full():
		text += " · full"
	_capital_text = text
	var value: Label = _capital.get_meta("value")
	var change: Label = _capital.get_meta("change")
	_capital.visible = true
	# When a month turns the capital counts to its new figure, as the others do; a call
	# for anything else while it counts leaves it counting.
	var step := game.steps_done()
	if step == _capital_step + 1 and _capital_step >= 0 and not is_nan(_capital_shown) and _capital_shown != float(now):
		count_to(value, _capital_shown, float(now), func(v: float) -> String: return "%.1f" % v)
	elif not counting(value):
		value.text = "%.1f" % float(now)
	_capital_step = step
	_capital_shown = float(now)
	# What the bills waiting will cost beside it; red when they cannot all be paid for.
	var short := waiting > float(now) + 1e-9
	# With a row of Add policy under the keyboard or the pointer, what its price would
	# leave too, in the same form ("50.7 → 39.7"): it was said only in the row's tooltip.
	var shown_short := waiting + _add_preview > float(now) + 1e-9
	# What the bills waiting leave, as part of the capital's own figure ("47.0 → 38.4";
	# below nought, red, when they cannot all be paid for). "bills waiting 8.6" beside it read as a
	# count of bills, and its width pushed a headline figure off the bar; the arrow's room is kept
	# at rest (`_capital_room`), so nothing temporary takes a figure away.
	# A shortfall is said as the policy's popup says it, "9.5 short".
	change.text = _leaves(float(now) - waiting - _add_preview) if waiting + _add_preview > 0.0 else ("full" if _capital_full() else "")
	# The shortfall wears the verdict's ring (Palette.verdict); the capital's own figure
	# stays ink, so one chip has one ring, on the words that say what is wrong ("9.5 short").
	# "full" is a state, in ink as at the centre; the waiting colour is only for what bills
	# waiting leave.
	Palette.verdict(change, "bad" if shown_short else ("waiting" if waiting + _add_preview > 0.0 else "neither"))
	value.add_theme_color_override("font_color", Palette.INK)
	var why := "\nShort by %.1f" % (waiting - float(now)) if short else ""
	_capital_room(change)
	Focus.tip(_capital, "%s%s" % [text, why])
	# Its name for a screen reader, the figure and what the bills waiting leave.
	var spoken := "Political capital %.1f" % float(now)
	if before != null and absf(float(now) - float(before)) >= 0.05:
		spoken += ", %s on last month" % Format.spoken_change(Format.signed(float(now) - float(before), 1))
	if waiting > 0.0:
		spoken += (", %.1f for changes waiting, " if reshuffle > 0.0 else ", %.1f for bills waiting, ") % waiting + (Format.short(waiting - float(now)) if short else "%.1f left" % (float(now) - waiting))
	elif _capital_full():
		spoken += ", full"
	_capital.accessibility_name = spoken
	_capital_short = short
	return float(now)


## The result row of the political capital ("" for a model without it).
func _capital_row() -> String:
	var name := str(catalogue.get("capital", ""))
	return str(entries.get(name, {}).get("row", name))


## The capital as the bar last showed it, and the month it was shown for.
var _capital_shown := NAN
var _capital_step := -1


## True when the capital is at its most and what the month earned went to waste:
## it stood still at the highest it has been, with nothing spent on bills (the model clamps it,
## and does not name the ceiling to the client). Shown as "full" beside the figure, in the
## room the bills' arrow keeps.
func _capital_full() -> bool:
	var name := str(catalogue.get("capital", ""))
	if name == "" or game.steps_done() < 2:
		return false
	var row := _capital_row()
	var now: Variant = game.latest(row)
	var before: Variant = game.previous(row)
	if now == null or before == null or float(now) <= 0.0 or absf(float(now) - float(before)) > 1e-6:
		return false
	var spent: Variant = game.latest(str(catalogue.get("capital_spent", "")))
	if spent != null and float(spent) > 0.0:
		return false
	var most := 0.0
	for v in game.series(row):
		if not is_nan(v):
			most = maxf(most, v)
	return float(now) >= most - 1e-6


## What the bills waiting leave of the capital, after an arrow: "→ 38.4".
## What they lack, where they cannot all be paid for, as the popup says it: "9.5 short".
static func _leaves(left: float) -> String:
	if left < -0.05:
		return Format.short(-left)
	return "→ %.1f" % maxf(left, 0.0)


## The capital's arrow and what is left keep their room on the bar at rest, so the
## bar is laid out the same with bills waiting as without: none of the headline figures gives
## way for them (only a shortfall with a minus, the widest, may need more).
func _capital_room(change: Label) -> void:
	var font := change.get_theme_font("font")
	var px := change.get_theme_font_size("font_size")
	# With the room of the verdict's mark before it (Palette.verdict keeps it at its left).
	# The widest it is ever said: a shortfall ("88.8 short") is wider than what is left.
	var widest := 0.0
	for said in [_leaves(88.8), Format.short(88.8), "full"]:
		widest = maxf(widest, font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	change.custom_minimum_size.x = ceilf(widest) + Palette.mark_room(px)


## The centre of the board: the government's approval (the own bloc's or the poll rating named in
## [play.politics]; for a model without politics, the first headline figure), the months to
## the election. No political capital (the top bar has it).
func _show_centre() -> void:
	var settings: Dictionary = play.get("politics", {})
	var key := _approval_key()
	var title := "APPROVAL"
	if key == "" or _key_entry(key).is_empty():
		var keys := _headline_keys()
		key = str(keys[0]) if not keys.is_empty() else ""
		title = _key_label(key).to_upper()
	var entry := _key_entry(key)
	var centre := {"title": title, "figure": fmt.value(entry, latest_value(key), true, false) if not entry.is_empty() else "–"}
	var now: Variant = latest_value(key)
	var before: Variant = previous_value(key)
	# As on the top bar, no change the month after a new government takes office.
	if backs_government(key) and government_changed_since(game.steps_done() - 1):
		before = null
	if now != null and before != null and typeof(now) != TYPE_BOOL and float(now) != float(before):
		var d := float(now) - float(before)
		var moved: String = fmt.change(entry, d)
		# A signed figure in the good or bad colour, as on the top bar (no arrow).
		centre["change"] = moved if moved != "no change" else "no change on last month"
		# As a verdict's word, which the board draws with its mark (Palette.draw_verdict).
		centre["change_tone"] = Bar.verdict(_better(key), d) if moved != "no change" else "nothing"
	elif now == null:
		centre["change"] = "Awaiting the first month's figures"
		centre["change_tone"] = "nothing"
	var months: Variant = _months_left()
	if months != null:
		var to_next := int(months)
		var heading := _seats_ahead()  # where the seats are heading at the election, -1 not known
		# Once this month's election has been held and shown, the count is to the next
		# one, a parliament away; it read "Election this month" after it.
		if to_next <= 0 and (_election_held_at == game.steps_done() or game.latest(str(settings.get("election", ""))) == true):
			to_next = _parliament_ahead()
		# The run ahead may be to a later election than the next (May 2017's, to 2022).
		if to_next != int(_outlook.get("election", -1)) - (game.steps_done() - 1):
			heading = -1
		centre["election"] = "Election " + Format.months_ahead(to_next)
		centre["months"] = maxi(to_next, 0)  # for the centre's rim, the term gone
		centre["election_soon"] = to_next <= 1  # the next month holds it; the board marks it
		# The goal: the seats the governing parties would win if the election were held
		# now, against the seats it takes to win, as Parliament reads them ("If held now").
		var projected: PackedFloat64Array = game.cells(str(settings.get("projected", ""))).get("values", PackedFloat64Array()) if str(settings.get("projected", "")) != "" else PackedFloat64Array()
		var governing: PackedFloat64Array = game.cells(str(settings.get("governing", ""))).get("values", PackedFloat64Array()) if str(settings.get("governing", "")) != "" else PackedFloat64Array()
		if not projected.is_empty() and governing.size() == projected.size():
			var total := 0.0
			var ours := 0.0
			for i in projected.size():
				total += projected[i]
				if governing[i] > 0.5:
					ours += projected[i]
			var majority := int(settings.get("majority", int(total / 2.0) + 1))
			# The seats the vote is counted by, where a model says them: your party's and its partners'.
			var side: Variant = game.latest(str(settings.get("side_seats", ""))) if settings.has("side_seats") else null
			if side != null and not government_changed_since(game.steps_done() - 1):
				ours = float(side)
			centre["seats"] = "%d seats now · %d to win" % [roundi(ours), majority]
			if heading >= 0:
				# Now, and at the election as things stand: the mark is that of the second.
				centre["seats"] = "%d seats → %d · %d to win" % [roundi(ours), heading, majority]
				ours = heading
			centre["seats_tone"] = "good" if roundi(ours) >= majority else "bad"
	# Once the election is lost, the centre says so.
	if lost:
		centre["election"] = "Out of office"
		centre.erase("months")
		centre.erase("seats")
		centre.erase("election_soon")
	# The centre shows approval and the election only; the top bar keeps the capital.
	board.centre = centre


## The month buttons' state as `_set_controls` last set it, the engine aside.
var _controls_on := false


func _set_controls(enabled: bool) -> void:
	var busy := game != null and game.is_busy()
	_controls_on = enabled
	# No month runs while a dilemma waits for an answer. And the month
	# buttons bring the question back: Next month says "Decide" in the room of its own words, so
	# nothing on the bar moves, and stays the main button.
	var waiting := not unanswered_dilemmas().is_empty()
	if not _advance[0].has_meta("room"):
		_advance[0].set_meta("room", true)
		_advance[0].custom_minimum_size.x = _advance[0].get_combined_minimum_size().x
	var over := game_over()
	_advance[0].text = "New game" if over else ("Decide" if waiting else "Next month")
	_advance[0].accessibility_name = "New game" if over else ("Decide the question" if waiting else "Next month")
	for button in _advance:
		# While a question waits only Next month ("Decide") can be pressed; "3 months" and
		# "Year" are drawn disabled and take no keyboard (they acted as Decide under their own words).
		var asking := waiting and button != _advance[0]
		button.disabled = (not enabled or busy or asking) and not (over and button == _advance[0])
		button.focus_mode = Control.FOCUS_NONE if asking else Control.FOCUS_ALL
		# Its own tooltip comes back once the question is answered.
		if not button.has_meta("tip"):
			button.set_meta("tip", button.tooltip_text)
		Focus.tip(button, "New game" if over and button == _advance[0] else ("Decide (Space)" if waiting and button == _advance[0] else str(button.get_meta("tip"))))
	_add_button.disabled = over
	var said := "working…" if busy else ""
	if _status.text != said:
		_status.text = said
		# Fitted again when "working…" comes and goes: a figure it pushed off the bar
		# while the engine worked (on a forecast, say) stayed off once it had gone.
		_fit_bar.call_deferred()
	_update_menu()


# ---------------------------------------------------------------------------- popups

## Opens the popup of a board node: "policy:<key>", "indicator:<row>", "group:<key>",
## "flag:<key>" or "centre" (Parliament).
func open_node(key: String, from := Rect2()) -> void:
	board.finish_laying()
	if board.available.has(key):
		_open_to_introduce(key)  # its popup, to be introduced (the sheet's own choice presets it)
		return
	if not board.nodes.has(key):
		return
	var node: Dictionary = board.nodes[key]
	var origin := _node_rect(key) if from == Rect2() else from
	match str(node["kind"]):
		"centre":
			open_overlay("parliament")
			return
	board.select(key)
	popup.open(func() -> Control: return _node_content(key), origin)
	_after_open()


## Opens the popup of any catalogue entry: a board indicator's if it is on the board, or
## the same kind of popup for one off it (a budget line, a top-bar figure, a cause followed).
func open_indicator(name: String, row_key := "", origin := Rect2()) -> void:
	var entry: Dictionary = entries.get(name, {})
	if entry.is_empty():
		return
	if row_key == "":
		row_key = str(entry.get("row", ""))
	if board.nodes.has("indicator:" + row_key):
		if origin == Rect2():
			origin = _node_rect("indicator:" + row_key)
		board.select("indicator:" + row_key)
		popup.open(func() -> Control: return _node_content("indicator:" + row_key), origin)
	else:
		if origin == Rect2():
			origin = Rect2(get_viewport_rect().size / 2.0, Vector2.ONE)
		popup.open(func() -> Control: return _entry_content(name, row_key), origin)
	_after_open()


## The political capital's card: a statistic's card for the capital (its figure and
## change, its history, and "why it moved": what the month earned and what its bills spent, the
## model's own account), opened under the top bar's chip.
func open_capital(origin := Rect2()) -> void:
	var name := str(catalogue.get("capital", ""))
	if name == "" or not entries.has(name):
		return
	open_indicator(name, str(entries[name].get("row", name)), origin)


func _after_open() -> void:
	_update_input()
	_refresh_popup(game.pending(), _show_capital())
	_request_forecast()
	report.dismiss()


func _node_rect(key: String) -> Rect2:
	var node: Dictionary = board.nodes.get(key, {})
	if node.is_empty():
		return Rect2(get_viewport_rect().size / 2.0, Vector2.ONE)
	var p: Vector2 = node["pos"] + board.position
	var r: float = node["r"]
	if str(node["kind"]) == "group":
		r = board._group_band * 0.5 + 8.0  # the arc and its approval
	var rect := Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)
	# With its label (and the tag it shows when selected), so a popup opens
	# beside both, not over them.
	var label: Rect2 = node.get("label_rect", Rect2())
	if label.size != Vector2.ZERO:
		rect = rect.merge(Rect2(label.position + board.position, label.size).grow(10.0))
	return rect


## A pennant on the strip: a question waiting is asked; a situation opens its
## popup, under its pennant.
func _open_flag(flag: Dictionary) -> void:
	if flag.get("cabinet", false):
		open_overlay("cabinet")  # a restless minister
		if str(flag.get("post", "")) != "" and cabinet_panel != null:
			cabinet_panel.choose(str(flag["post"]))  # an empty post, at its back benches
	elif flag.get("party", false):
		open_overlay("parliament")  # a challenge coming
	elif str(flag.get("tone", "")) == "ask":
		ask_dilemma()
	elif str(flag.get("name", "")) != "":
		open_situation(str(flag["name"]))
	elif str(flag.get("dilemma", "")) != "":
		_show_answer(str(flag["dilemma"]), int(flag.get("answer", 0)), str(flag.get("when", "")))


## An answer's pennant (on the strip, or in the "+N" list) opens the question and the
## answer given, in the model's words: it opened nothing, by the pointer or the keys.
## Built as the question was asked (ask_dilemma): its kind, its title, the question's
## words; then, where the answers stood, the answer given as its state ("Your decision", the answer,
## and "from December 2025" or "until March 2026"), and its words.
func _show_answer(name: String, answer: int, when: String) -> void:
	for d in dilemmas:
		if str(d["name"]) != name:
			continue
		var options: Array = d.get("options", [])
		_show_dialog(str(d.get("label", name)), "", _question_plate(name, "blue"), question_width(name))
		# No caption over the question; its title says what it is.
		if str(d.get("doc", "")) != "":
			_dialog.add_text(str(d["doc"]) + ".")
		if answer >= 1 and answer <= options.size():
			var option: Dictionary = options[answer - 1]
			var state := Palette.vbox(0, "answer")
			state.add_child(Palette.caps("Your decision"))
			var line := Palette.hbox(12)
			state.add_child(line)
			var given := Palette.label(str(option.get("label", option.get("name", ""))))
			given.add_theme_font_override("font", Palette.display(500))
			Palette.set_type(given, "verdict")
			given.add_theme_color_override("font_color", Palette.INK)
			line.add_child(given)
			# The pennant's words after the answer: "from December 2025", "until March 2026".
			if when != "":
				var held := Palette.label(when, "Muted")
				held.size_flags_vertical = Control.SIZE_SHRINK_END
				line.add_child(held)
			_dialog.body.add_child(state)
			if str(option.get("doc", "")) != "":
				_dialog.add_text(str(option["doc"]) + ".")
		return


## A situation: its node lit, and its explanation beside the node, with what set
## it off (a link to the node's own popup). Without a node, under the strip as before.
func open_situation(name: String) -> void:
	var entry: Dictionary = entries.get(name, {})
	if entry.is_empty():
		return
	var key: String = _situation_nodes.get(name, "")
	var origin := Rect2(Vector2(get_viewport_rect().size.x - 200.0, BAR_HEIGHT + STRIP_HEIGHT), Vector2(1, 1))
	if key != "":
		origin = _node_rect(key)
		board.light(key)
	popup.open(func() -> Control: return _entry_content(name, str(entry.get("row", ""))), origin)
	_after_open()
	var card := indicator_card()
	if card != null:
		var onset := situation_onset(str(entry.get("row", "")))
		card.since = "since " + fmt.month_name(onset) if game.latest(str(entry.get("row", ""))) == true and onset >= 0 else ""
		_situation_date(card)
		card.refresh(latest_value, previous_value, "")
	if card != null and key != "" and card.headline == "":
		var n: Dictionary = board.nodes[key]
		card.moves_it = play.get("web", {}).get("situation_moves", []).has(name)
		card.set_off_by("%s %s" % [n["label"], n["value"]], key)
	if card != null:
		_show_trigger(card)


## A situation that waits for a date heads its card with the date and the months to it ("March 2019",
## "in 21 months"), from [play.web] `situation_dates` ({situation: [month row, months left row]}).
func _situation_date(card: IndicatorCard) -> void:
	var spec: Array = play.get("web", {}).get("situation_dates", {}).get(card.name_shown, [])
	if spec.size() != 2 or game.latest(str(spec[0])) == null or game.latest(str(spec[1])) == null:
		return
	var left := int(game.latest(str(spec[1])))
	card.headline = fmt.month_name(int(game.latest(str(spec[0]))))
	card.since = Format.months_ahead(left)


## A situation that is a threshold on one value shows how near the value is to
## setting it off or ending it; any other shows nothing more.
func _show_trigger(card: IndicatorCard) -> void:
	_situation_figures(card)
	var side := str(entries.get(card.name_shown, {}).get("trigger", ""))
	if side == "":
		return
	var levels: Dictionary = game.trigger(card.name_shown)
	if not levels.is_empty():
		card.set_trigger(levels, side == "above")


## The figures a situation's card shows under its explanation, from [play.web]
## `situation_figures`, as the capital's account sets its rows: "Rise since the election  +1.6% of
## GDP", "Approval it costs  −4.8 pts", "Lenders refuse at  +2.0% of GDP", "Chance of refusal, a
## month  5%". Built again after each month.
func _situation_figures(card: IndicatorCard) -> void:
	_take_off(card, "situation_figures")
	situation_figures_shown = []
	var grid := _figures_grid("situation_figures", card.name_shown, situation_figures_shown)
	if grid == null:
		return
	card.add_child(grid)
	# Under the trigger's line where it has one, else under what set it off.
	var after := card.find_child("trigger_line", false, false)
	if after == null:
		after = card.find_child("set_off_by", false, false)
	card.move_child(grid, after.get_index() + 1 if after != null else mini(2, card.get_child_count() - 1))
	# The exit clock's card has the whips' count under its figures.
	_take_off(card, "whip_count")
	if str(_whips().get("situation", "")) == card.name_shown:
		var whips := _whip_count(1)
		if whips != null:
			card.add_child(whips)
			card.move_child(whips, grid.get_index() + 1)
	# And the deal's four parts and two gauges between them.
	_take_off(card, "deal_view")
	if str(_deal().get("situation", "")) == card.name_shown:
		var deal := _deal_view(null)
		if deal != null:
			card.add_child(deal)
			card.move_child(deal, grid.get_index() + 1)


## The figures [play.web] `part` gives `named`, in two columns, or null where it gives none:
## {name: [[words, row, how]]}, `how` "share", "approval", "chance", "month", "count", "seats",
## "score" or "of_gdp". Each goes into `said` as it reads.
func _figures_grid(part: String, named: String, said: Array) -> GridContainer:
	var wanted: Array = play.get("web", {}).get(part, {}).get(named, [])
	if wanted.is_empty():
		return null
	var grid := Palette.grid(2, 16, 4, part)
	for spec in wanted:
		var v: Variant = game.latest(str(spec[1]))
		if v == null or typeof(v) == TYPE_BOOL:
			continue
		# A figure with a fourth entry shows only while that row is true.
		if (spec as Array).size() > 3 and game.latest(str(spec[3])) != true:
			continue
		var x := float(v)
		var shown := ""
		var tone := "neither"
		match str(spec[2]):
			"share":
				shown = Format.percent_change(x) + " of GDP"
			"approval":
				shown = Format.signed(x * 100.0, 1) + " pts"
				tone = "nothing" if Format.is_nought(Format.signed(x * 100.0, 1)) else ("bad" if x < 0.0 else "good")
			"month":  # A month of the game ("March 2019")
				shown = fmt.month_name(int(x))
			"count":  # A number of months, or of seats
				shown = Format.grouped(x)
			"seats":  # A majority, signed ("−12" short of one)
				shown = Format.signed(roundf(x), 0)
				tone = "nothing" if roundi(x) == 0 else ("bad" if x < 0.0 else "good")
			"score":  # A score out of 100 (the partners' support)
				shown = "%d of 100" % roundi(x)
			"of_gdp":
				shown = Format.percent(x, 1) + " of GDP"
			_:
				shown = Format.percent(x, 0)
		_figure_row(grid, str(spec[0]), shown, tone)
		said.append("%s %s" % [spec[0], shown])
	return grid


## A row of a card's two columns: what, and its figure in `tone`.
static func _figure_row(grid: GridContainer, words: String, shown: String, tone: String) -> void:
	var what := Palette.label(words)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(what)
	var figure := Palette.label(shown)
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	figure.add_theme_font_override("font", Palette.text(600))
	Palette.verdict(figure, tone)
	grid.add_child(figure)


## Takes the part called `part` off a card, to be built again.
static func _take_off(card: Control, part: String) -> void:
	var old := card.find_child(part, false, false)
	if old != null:
		card.remove_child(old)
		old.queue_free()


## For the checks: the situation's figures as its card shows them, ["Approval it costs −4.8 pts", ...].
var situation_figures_shown: Array = []
## And a question's, as its sheet shows them.
var question_figures_shown: Array = []


## A second referendum held in the last `months` months, as a line of the month's
## report: "Second referendum: Leave 54.1%", the winner's share ([play.events] `referendum`).
func _referendum_lines(months: int) -> Array:
	var spec: Dictionary = play.get("events", {}).get("referendum", {})
	if spec.is_empty() or game == null:
		return []
	var held: PackedFloat64Array = game.series(str(spec.get("held", "")))
	var remain: PackedFloat64Array = game.series(str(spec.get("remain", "")))
	var out := []
	for i in range(maxi(0, held.size() - months), mini(held.size(), remain.size())):
		if held[i] < 0.5 or is_nan(remain[i]):
			continue
		var won := remain[i] > 0.5
		var share := remain[i] if won else 1.0 - remain[i]
		out.append(_report_line("Second referendum", "%s %s" % ["Remain" if won else "Leave", Format.percent(share, 1)], "plain", "", ": "))
	return out


## The causes the scenario knows ([play.events] `causes`) that began in these months: {the statistic's
## row: [its line for the report]}. Payments to the EU stop in one month, and the budget balance jumped by
## £9bn a year with nothing said. A statistic so moved joins the month's `top`, if it is not there and the cause is not `quiet`.
func _known_causes(moves: Array, top: Array, months: int) -> Dictionary:
	var out := {}
	for cause in play.get("events", {}).get("causes", []):
		var values: PackedFloat64Array = game.series(str(cause["row"]))
		var end := values.size() - int(cause.get("after", 0))
		for i in range(maxi(1, end - months), end):
			if not _cause_begins(cause, values, i):
				continue
			var row := str(cause["moves"])
			var line: Array = moves.filter(func(m): return str(m[1]["row"]) == row)
			if line.is_empty() or (cause.get("quiet", false) and not top.has(line[0][1])):
				continue
			var said: String = Format.signed(100.0 * (values[i] / values[i - 1] - 1.0), 1) + "%" if cause.get("grows", false) \
				else fmt.change(entries.get(str(line[0][1]["entry"]), {}), _cause_size(cause, values, i) * float(cause.get("sign", 1.0)))
			out[row] = out.get(row, []) + [_under_line(str(cause["label"]), said, "plain", str(line[0][1]["key"]), "  ")]
			if not top.has(line[0][1]):
				top.append(line[0][1])
	return out


## Whether the cause begins at step `i`: its row turns from nought; or goes up (`grows`); or, for the age of an
## answer, comes to `ends`, with the answer the one the player gave (`given`: its row and its number).
func _cause_begins(cause: Dictionary, values: PackedFloat64Array, i: int) -> bool:
	if is_nan(values[i]) or is_nan(values[i - 1]):
		return false
	if cause.get("grows", false):
		return values[i] > values[i - 1] and values[i - 1] > 0.0
	if not cause.has("ends"):
		return values[i] != 0.0 and values[i - 1] == 0.0
	var given: PackedFloat64Array = game.series(str(cause["given"][0]))
	return values[i] == float(cause["ends"]) and values[i - 1] != values[i] and i < given.size() and given[i] == float(cause["given"][1])


## How much the cause moves the statistic by: its row, or how far the rows it frees (`by`) moved in the step, beyond
## their move of the step before, which goes on.
func _cause_size(cause: Dictionary, values: PackedFloat64Array, i: int) -> float:
	if not cause.has("by"):
		return values[i]
	var sum := 0.0
	for row in cause["by"]:
		var moved: PackedFloat64Array = game.series(str(row))
		sum += moved[i] - moved[i - 1] - (moved[i - 1] - moved[i - 2] if i > 1 else 0.0)
	return sum


## The figures that moved most, each with what is known to have moved it under it.
func _with_causes(top: Array, known: Dictionary) -> Array:
	var out := []
	for line in top:
		out.append(line)
		out.append_array(known.get(str(line["row"]), []))
	return out


## The scenario's whips' count of a vote on the Brexit deal ([play.events] `whips`), or {}.
func _whips() -> Dictionary:
	return play.get("events", {}).get("whips", {})


## The whips' count as the model has it now, wing by wing and party by party, in
## `columns` columns of rows (3: beside the deal); null while there is no count (before the talks, after the deal).
func _whip_count(columns: int) -> Control:
	var spec := _whips()
	if spec.is_empty() or game == null or game.latest(str(spec.get("counted", ""))) != true:
		return null
	var seats: Dictionary = game.cells(str(spec["seats"]))
	var ayes: Dictionary = game.cells(str(spec["ayes"]))
	var noes: Dictionary = game.cells(str(spec["noes"]))
	var blocs: Dictionary = game.cells(str(spec["bloc"]))
	# The part of the deal each wing that votes against holds against it, on a card.
	var part: Dictionary = game.cells(str(_deal()["part"])) if columns == 1 and _deal().has("part") else {}
	var part_names: PackedStringArray = game.cells(str(_deal()["asked"])).get("labels", PackedStringArray()) if not part.is_empty() else PackedStringArray()
	if seats.is_empty() or ayes.is_empty() or noes.is_empty() or blocs.is_empty():
		return null
	var labels: PackedStringArray = seats.get("labels", PackedStringArray())
	var rows := []
	for i in (seats["values"] as PackedFloat64Array).size():
		var bloc := int(blocs["values"][i])
		rows.append({"label": labels[i] if i < labels.size() else str(i), "seats": seats["values"][i], "ayes": ayes["values"][i],
			"noes": noes["values"][i], "part": part_names[int(part["values"][i]) - 1] if not part.is_empty() and int(part["values"][i]) > 0 else "",
			"colour": PoliticsPanel.BLOC_COLOURS[bloc % PoliticsPanel.BLOC_COLOURS.size()]})
	var count := WhipCount.new()
	count.show_count(rows, columns)
	whip_count_shown = count
	return count


## The scenario's Brexit deal in its four parts ([play.events] `deal`), or {}.
func _deal() -> Dictionary:
	return play.get("events", {}).get("deal", {})


## The deal as the model has it now: its four parts, how far the EU accepts it and GDP in
## the end; null while the whips count no deal. On a question's sheet, with the whips' `count` in it.
func _deal_view(count: Control) -> Control:
	var spec := _deal()
	if spec.is_empty() or game == null or game.latest(str(_whips().get("counted", ""))) != true:
		return null
	var rows := {}
	for key in ["asked", "text", "most", "against"]:
		rows[key] = game.cells(str(spec[key]))
		if (rows[key] as Dictionary).is_empty():
			return null
	var labels: PackedStringArray = rows["asked"].get("labels", PackedStringArray())
	var parts := []
	for i in labels.size():
		var asked := float(rows["asked"]["values"][i])
		var words := ""
		var levels: Array = spec["levels"][i]
		if levels.is_empty():  # the money: an amount
			words = Format.billions(float(game.latest(str(spec["bill"]))))
		else:
			words = str(levels[clampi(roundi(asked), 0, levels.size() - 1)])
		parts.append({"label": labels[i], "words": words, "asked": asked, "text": rows["text"]["values"][i], "most": rows["most"]["values"][i],
			"against": rows["against"]["values"][i]})
	var irish: Dictionary = spec.get("irish", {})
	if not irish.is_empty() and game.latest(str(irish["row"])) == true:
		parts[int(irish["part"])]["note"] = str(irish["words"])
	var view := DealView.new()
	view.show_deal(parts, {"accept": game.latest(str(spec["accept"])), "signs": spec["signs"], "gdp": game.latest(str(spec["gdp"])),
		"no_deal": spec["no_deal"], "ticks": spec.get("ticks", [])}, count)
	deal_view_shown = view
	return view


## For the checks: the deal's view last built (on a sheet or a card).
var deal_view_shown: Control
## For the checks: the whips' count last built (on a sheet or a card).
var whip_count_shown: Control


## The board key of the node a situation belongs to, or "".
func situation_node(name: String) -> String:
	return _situation_nodes.get(name, "")


## Which node each situation belongs to: the catalogue's own field when it has
## one, else [play.web] `situations`, else the first value its condition reads that is on the
## board.
func _map_situations() -> void:
	_situation_nodes.clear()
	var given: Dictionary = play.get("web", {}).get("situations", {})
	var by_name := {}
	for k in board.keys_of("indicator"):
		by_name[str(board.nodes[k]["name"])] = k
	for entry in situations:
		var name := str(entry["name"])
		var key := ""
		for field in ["statistic", "set_off_by", "row_of"]:
			if key == "" and str(entry.get(field, "")) != "":
				key = _board_key_of(str(entry[field]), by_name)
		if key == "" and given.has(name):
			key = _board_key_of(str(given[name]), by_name)
		if key == "":
			for used in entry.get("inputs", PackedStringArray()):
				if by_name.has(str(used)):
					key = by_name[str(used)]
					break
		if key != "":
			_situation_nodes[name] = key


## A row or catalogue name as the key of its indicator on the board, or "".
func _board_key_of(value: String, by_name: Dictionary) -> String:
	if board.nodes.has("indicator:" + value):
		return "indicator:" + value
	return by_name.get(value, "")


## The search index: everything on the board, the policies not in force and the
## situations; each with the words it is found by. Its other words and its names
## each on a line of their own, so the search can show the one a match was found by.
func _build_index() -> void:
	var items := []
	var also := _also_words()
	for key in board.order:
		var n: Dictionary = board.nodes[key]
		var kind: String = {"policy": "policy", "indicator": "statistic", "group": "group"}.get(str(n["kind"]), "")
		if kind == "":
			continue
		items.append(_index_item(key, kind, n, also, key))
		for lever in (n["levers"] as PackedStringArray).slice(1) if kind == "policy" else PackedStringArray():
			var entry: Dictionary = entries.get(lever, {})
			items.append({"key": "setting:" + lever, "kind": "setting", "label": str(entry.get("label", lever)), "icon": n["icon"], "node": key, "on": str(n["label"]),
				"words": [str(entry.get("label", lever)), "\n".join(also.get(lever, [])), lever.replace("_", " "), str(entry.get("doc", ""))]})
	for key in board.available:
		items.append(_index_item(key, "add", board.available[key], also, ""))
	# The statistics kept off the board ([play.web] `shelf`), opened as any value's.
	for item in play.get("web", {}).get("shelf", []):
		var row := str(item.get("row", ""))
		var entry: Dictionary = rows.get(row, {})
		if entry.is_empty():
			continue
		var see: String = "indicator:" + str(item.get("see", ""))
		var label := _key_label(row)
		items.append({"key": "entry:" + str(entry["name"]), "kind": "shelf", "label": label, "row": row,
			"icon": board.nodes[see]["icon"] if board.nodes.has(see) else Palette.icon(""), "node": see if board.nodes.has(see) else "",
			"words": [label, "\n".join(also.get(row, [])), str(entry.get("label", "")) + "\n" + str(entry["name"]).replace("_", " "), str(entry.get("doc", ""))]})
	# The world's situations are left out while the world's shocks are off ([play.world]).
	var world: Dictionary = play.get("world", {})
	_index_world = _world_on()
	var world_off: bool = world.has("row") and not _index_world
	for entry in situations:
		var name := str(entry["name"])
		if world_off and name in world.get("situations", []):
			continue
		var on_node: String = _situation_nodes.get(name, "")
		items.append({"key": "situation:" + name, "kind": "situation", "label": str(entry.get("label", name)),
			"icon": board.nodes[on_node]["icon"] if on_node != "" else Palette.icon("indicator"),
			"node": _situation_nodes.get(name, ""), "words": [str(entry.get("label", name)), "\n".join(also.get(name, [])), name.replace("_", " "), str(entry.get("doc", ""))]})
	search.set_index(items)


func _index_item(key: String, kind: String, n: Dictionary, also: Dictionary, node: String) -> Dictionary:
	# The labels a player reads before the model's own names, so the search shows a
	# match was found by "Basic rate of income tax" sooner than by "basic rate".
	var words := PackedStringArray([str(n.get("long_label", ""))])
	# On the board its further settings are found by themselves.
	var own: PackedStringArray = n.get("levers", PackedStringArray())
	if kind == "policy":
		own = own.slice(0, 1)
	for lever in own:
		words.append(str(entries.get(lever, {}).get("label", "")))
	for lever in own:
		words.append(str(lever).replace("_", " "))
	var name := str(n.get("name", ""))
	words.append(name.replace("_", " "))
	var other := PackedStringArray()
	for k in [key, key.get_slice(":", 1), name, str(n.get("row", ""))]:
		for w in also.get(k, []):
			other.append(str(w))
	return {"key": key, "kind": kind, "label": str(n["label"]), "icon": n["icon"], "node": node,
		"words": [str(n["label"]), "\n".join(other), "\n".join(words), str(n.get("doc", ""))]}


## `also = [...]` wherever a [play.web] entry gives it (an area's policies and
## indicators, the groups), by its key, row and first lever; a further lever's own from `pers`; and
## [play.web] `also` = { name = [...] } for anything else (a situation, say).
func _also_words() -> Dictionary:
	var out := {}
	var web: Dictionary = play.get("web", {})
	var take := func(item: Dictionary) -> void:
		var pers: Dictionary = item.get("pers", {})
		for lever in pers:
			if pers[lever] is Dictionary and pers[lever].has("also"):
				out[str(lever)] = Array(pers[lever]["also"])
		if not item.has("also"):
			return
		for k in [item.get("key", ""), item.get("row", "")] + Array(item.get("levers", [])).slice(0, 1):
			if str(k) != "":
				out[str(k)] = Array(out.get(str(k), [])) + Array(item["also"])
	for area in web.get("areas", []):
		for list in [area.get("policies", []), area.get("indicators", [])]:
			for item in list:
				take.call(item)
	for g in web.get("groups", []):
		take.call(g)
	var extra: Dictionary = web.get("also", {}) if web.get("also", {}) is Dictionary else {}
	for k in extra:
		out[str(k)] = Array(out.get(str(k), [])) + Array(extra[k])
	return out


## The search's matches: the board dims to their nodes (a situation's, its node).
func _searched(found: Array) -> void:
	var keys := []
	for r in found:
		if str(r.get("node", "")) != "":
			keys.append(str(r["node"]))
	board.set_search(keys, search.text.strip_edges() != "")
	_place_results()
	_place_results.call_deferred()  # again once the bar has made room for the field
	if found.is_empty():
		board.light("")


## The search's list hangs under the top bar (not under the field, where the bar
## cut off its top), its left edge on the field's, and inside the window. The field moves
## when it opens from its button, so the list is placed again whenever the bar fits itself.
func _place_results() -> void:
	if search == null or search.results == null:
		return
	var wide: float = search.results.get_combined_minimum_size().x
	var x := minf(search.get_global_rect().position.x, size.x - wide - 8.0)
	search.results.position = Vector2(maxf(x, 8.0), BAR_HEIGHT + 4.0)


## A result chosen: its popup, a situation's explanation, or the Add policy sheet at it.
func _open_result(result: Dictionary) -> void:
	var key := str(result["key"])
	search.results.visible = false
	# The field keeps the keyboard until the card takes it, so the card gives it back
	# there as it closes.
	match str(result["kind"]):
		"situation":
			open_situation(key.trim_prefix("situation:"))
		"add":
			open_add_policy(key)
		"setting":
			board.light(str(result["node"]))
			open_setting(key.trim_prefix("setting:"))
		"shelf":
			open_indicator(key.trim_prefix("entry:"), str(result.get("row", "")))
		_:
			board.light(key)
			open_node(key)


## Opens the card that holds a lever, at its setting.
func open_setting(lever: String) -> void:
	open_node(board.policy_of(lever))
	var card := policy_card()
	if card != null:
		card.show_setting(lever)


## For the checks: types into the search field, as a player would after "/".
func search_for(words: String) -> Array:
	search.grab_focus()
	search.type_query(words)
	return search.found


## The key, on a sheet of its own.
func show_key() -> void:
	close_popup()
	if _key_sheet == null:
		_key_sheet = _new_sheet("The key", KeyPage.PAGE + 64.0)  # its entries three across
		_key_sheet.name = "key_sheet"
		var page := KeyPage.new()
		page.name = "key_page"
		_key_sheet.body.add_child(page)
		page.build(board)
	for sheet in [_budget_sheet, _parliament_sheet, _cabinet_sheet]:
		sheet.close()
	_key_sheet.open()
	_update_input()


func _node_content(key: String) -> Control:
	var node: Dictionary = board.policy_node(key) if board.policy_node(key).size() > 0 else board.nodes[key]
	if node["kind"] == "policy":
		var card := LeverPanel.new()
		card.fmt = fmt
		card.name = "policy_card"
		# A policy not in force opens to be introduced; one that can be ended
		# offers its repeal.
		card.introducing = board.available.has(key)
		var settings: Dictionary = node.get("settings_off", {})
		for lever in settings:
			card.offs[lever] = settings[lever]["off"]
		card.off_stored = node.get("off_stored") if not node.get("ghost", false) else null
		# The groups' pictograms from the board, told rather than searched for.
		card.icon_of = func(k: String) -> Texture2D: return board.nodes[k].get("icon") as Texture2D if board.nodes.has(k) else null
		var lever_entries := []
		for lever in node["levers"]:
			lever_entries.append(entries[lever])
		card.fixed = game_over()
		card.minister = minister_for(str(node["levers"][0]) if node["levers"].size() > 0 else "")
		card.build(node, lever_entries, bool(catalogue.get("legislature", false)), _start_of)
		card.lever_changed.connect(func(name: String, raw: String) -> void:
			_lever_typed(name, raw)
			if card.introducing and game.pending().has(name):
				close_popup())
		card.draft_changed.connect(func(_name: String, _raw: String) -> void:
			_refresh_popup(game.pending(), _show_capital())
			_forecast_timer.start())
		card.repeal_pressed.connect(func(name: String) -> void: _lever_typed(name, _typed_off(key)))
		card.lever_cancelled.connect(func(name: String) -> void:
			game.cancel_lever(name)
			_effects_stale(name)
			Sound.play("withdraw")
			_refresh()
			_forecast_timer.start())  # "In a year" kept the figures of the change withdrawn
		card.follow.connect(func(name: String) -> void: _follow(name))
		card.more_toggled.connect(popup.relayout)
		_taboo_on_card(card, key)
		return card
	if node["kind"] == "group":
		return _group_content(key)
	return _entry_content(str(node["name"]), str(node["row"]), key)


func _entry_content(name: String, row_key: String, key := "") -> Control:
	var entry: Dictionary = entries.get(name, {})
	var node: Dictionary = board.nodes.get(key, {})
	var card := IndicatorCard.new()
	card.fmt = fmt
	card.name = "indicator_card"
	var label := _key_label(row_key) if row_key != "" and not _key_entry(row_key).is_empty() else str(entry.get("label", name))
	var compare := []
	for k in board.keys_of("indicator"):
		var other: Dictionary = board.nodes[k]
		var o: Dictionary = entries.get(other["name"], {})
		if other["row"] != row_key and [o.get("shown_unit", ""), fmt.is_money(o), fmt.is_rate(o)] == [entry.get("shown_unit", ""), fmt.is_money(entry), fmt.is_rate(entry)]:
			compare.append([other["row"], other["label"]])
	var movers := []
	var found: Array = board.movers(key) if key != "" else board.movers_for(row_key, name)
	for m in found:
		movers.append([m[0], board.nodes[m[0]]["label"], m[1], m[2]])
	# One pictogram, one kind of thing: a situation off the board wears the crossed
	# arrows, a line of the Budget the Budget's own pictogram, anything
	# else with no node the neutral mark.
	var icon: Texture2D = node.get("icon", Palette.icon("indicator" if str(entry.get("situation", "")) != "" else ("balance" if fmt.money_side(entry) != "" else "")))
	# A statistic off the board takes the pictogram of the one that stands for it.
	for item in play.get("web", {}).get("shelf", []):
		if node.is_empty() and str(item.get("row", "")) == row_key.trim_prefix("-") and board.nodes.has("indicator:" + str(item.get("see", ""))):
			icon = board.nodes["indicator:" + str(item["see"])]["icon"]
	# The political capital wears the coin, its mark wherever it is named (rule 17).
	var capital := name == str(catalogue.get("capital", "")) and name != ""
	if capital:
		icon = Palette.icon("capital")
	card.build(name, row_key, entry, label, str(node.get("area", "")), icon, entries, play, _breakdowns_of(name), compare, movers)
	if capital:
		_capital_card(card)
		return card
	_pledge_on_card(card, key)
	_taboo_on_card(card, key)
	card.follow.connect(func(target: String) -> void: _follow(target))
	# The statistics off the board that this one stands for.
	var see_also := []
	for item in play.get("web", {}).get("shelf", []):
		if str(item.get("see", "")) == row_key.trim_prefix("-") and rows.has(str(item.get("row", ""))):
			see_also.append([_key_label(str(item["row"])), str(rows[str(item["row"])]["name"])])
	card.set_see_also(see_also)
	if card.trace == null:
		return card  # a situation's popup has no trace
	card.trace.trail = PackedStringArray([name])
	card.trace.show_waiting(name)
	if str(entry.get("kind", "")) in ["var", "flow", "state", "account"]:
		game.request_explanation(name)
	return card


## The capital's card has its own account under its history, in place of "why it
## moved" (whose month-on-month parts, "Carried over", did not say what was earned and spent):
## the last month's, line by line as a statement ("January 2025 47.0", "Earned +6.7", "Bills
## −31.6", "February 2025 22.1"), and the game's so far ("Since January 2025": earned, bills).
func _capital_card(card: IndicatorCard) -> void:
	var at := card.chart.get_index() + 1 if card.chart != null else card.get_child_count()
	var last := game.steps_done() - 1
	var blocks := []
	var month := _capital_ledger(last)
	if not month.is_empty():
		blocks.append([fmt.month_name(last), [[fmt.month_name(last - 1), "%.1f" % float(month[0]), "neither"],
			_ledger_row("Earned", float(month[1])), _ledger_row("Bills", -float(month[2])), [fmt.month_name(last), "%.1f" % float(month[3]), "neither"]]])
	var game_so_far := _capital_ledger(1)
	if not game_so_far.is_empty() and last > 1:
		blocks.append(["Since " + fmt.month_name(0), [_ledger_row("Earned", float(game_so_far[1])), _ledger_row("Bills", -float(game_so_far[2]))]])
	for block in blocks:
		var box := Palette.vbox(4, "capital_account")
		box.add_child(Palette.caps(str(block[0])))
		var grid := Palette.grid(2, 16, 4)
		box.add_child(grid)
		for row in block[1]:
			_figure_row(grid, str(row[0]), str(row[1]), str(row[2]))
		card.add_child(box)
		card.move_child(box, at)
		at += 1
	capital_account_shown = blocks.map(func(b): return [str(b[0]), (b[1] as Array).map(func(r): return "%s %s" % [r[0], r[1]])])


## For the checks: the capital card's account as shown, [[heading, ["Earned +6.7", ...]]].
var capital_account_shown: Array = []


static func _ledger_row(what: String, v: float) -> Array:
	if what == "Earned" and v <= -0.05:
		return ["Lost", "%.1f" % -v, "neither"]  # as the report says it, "Lost 5.6"
	var said := Format.signed(v if absf(v) >= 0.05 else 0.0, 1)
	return [what, said, "nothing" if Format.is_nought(said) else "neither"]


## The breakdowns shown in an entry's popup: those whose national line it is
## (`breakdown_totals`), or, for `breakdown_all`, every other.
func _breakdowns_of(name: String) -> Array:
	var out := []
	var totals: Dictionary = play.get("breakdown_totals", {}) if play.get("breakdown_totals", {}) is Dictionary else {}
	for b in play.get("breakdowns", []):
		var total := str(totals.get(str(b), ""))
		if total == name or (total == "" and str(play.get("breakdown_all", "")) == name):
			out.append(str(b))
	return out


## The Add policy sheet: every area with what it has to add, each policy with
## its line, the smallest step's cost and vote, and who would cheer and boo; opened at `key`'s
## area (a policy not in force) or the first area with something to add.
func open_add_policy(key := "") -> void:
	if game_over():
		return
	close_popup()
	report.dismiss()
	for sheet in [_budget_sheet, _parliament_sheet, _key_sheet]:
		if sheet != null:
			sheet.close()
	if is_instance_valid(_add_sheet):
		_add_sheet.queue_free()
	_add_sheet = _new_sheet("Add policy", 900.0)
	_add_sheet.name = "add_policy_sheet"
	_add_sheet.closed.connect(_preview_add.bind(null))
	add_list = AddPolicy.new()
	add_list.name = "add_policy"
	_add_sheet.body.add_child(add_list)
	var areas := []
	var by_area := {}
	for a in board.areas:
		areas.append([str(a["name"]), Palette.icon(str(a.get("icon", "policy")), 22)])
		var list := []
		for k in board.available_in(str(a["name"])):
			list.append(_add_item(k))
		for found in board.settings_available(str(a["name"]), game.latest, game.pending()):
			list.append(_add_setting(found[0], found[1]))
		by_area[str(a["name"])] = list
	_add_prices.clear()
	for list in by_area.values():
		for item in list:
			_add_prices[str(item["key"])] = float(item.get("price", -1.0))
	add_list.build(areas, by_area)
	add_list.fit(get_viewport_rect().size.y - BAR_HEIGHT - 260.0)
	add_list.chosen.connect(func(k: String) -> void:
		_add_sheet.close()
		if k.begins_with("setting:"):
			_open_to_set(k.trim_prefix("setting:"))
		else:
			_open_to_introduce(k, true))
	_add_sheet.open()
	if key != "":
		add_list.show_policy(key)
	_update_input()


## Whether a sheet is made, not yet freed, and shown.
static func _is_up(sheet: Variant) -> bool:
	return is_instance_valid(sheet) and sheet.visible


## Which sheet is open: true while the Add policy sheet is.
func add_sheet_open() -> bool:
	return _is_up(_add_sheet)


## One policy not in force, as the sheet lists it.
func _add_item(key: String) -> Dictionary:
	return _add_row(key, board.available[key], board.available[key]["levers"][0], _first_step(key))


## A further setting at none of it, on the card of the policy `key`, as the sheet lists it.
func _add_setting(key: String, lever: String) -> Dictionary:
	var node: Dictionary = board.policy_node(key)
	var off: Dictionary = node["settings_off"][lever]
	return _add_row("setting:" + lever, {"label": str(entries[lever].get("label", lever)), "icon": node["icon"], "line": off["line"],
		"off_stored": off["off"]}, lever, _first_setting(lever))


func _add_row(key: String, node: Dictionary, lever: String, raw: String) -> Dictionary:
	var cost: float = game.bill_cost(lever, raw)
	var line := str(node.get("line", ""))
	if line == "":
		line = str(entries.get(lever, {}).get("doc", "")).get_slice(".", 0) + "."
	# The price and the vote as figures (the sheet sets them on a button and beside
	# a tick or a cross); the words, with what the capital would be left at, under the pointer.
	var capital := _show_capital()
	var waiting := _spending()  # a bill that would fall costs nothing
	var item := {"key": key, "label": node["label"], "icon": node["icon"], "line": line,
		"price": cost, "affordable": cost < 0.0 or capital < 0.0 or capital - waiting - cost >= -1e-9,
		"cost": _cost_words(cost).replace("\n", ", ")}
	# What the capital lacks to pay for it, as the policy's card says it in the vote's
	# place ("✕ 35.0 short"; Add policy showed the vote's tick under a greyed price).
	if cost >= 0.0 and capital >= 0.0 and not bool(item["affordable"]):
		item["short"] = cost - clampf(capital - waiting, 0.0, cost - 0.05)
	var preview: Dictionary = game.vote_preview(lever, _raw_value(raw))
	if preview.get("bill", false):
		var votes := int(preview.get("votes_for", 0))
		item["passes"] = bool(preview.get("passes", true))
		item["votes"] = [votes, int(preview.get("seats", 0)) - votes]
		item["affordable"] = bool(item["affordable"]) and bool(preview.get("affordable", true))
		if cost >= 0.0 and capital >= 0.0 and not bool(item["affordable"]) and not item.has("short"):
			item["short"] = cost - clampf(capital - waiting, 0.0, cost - 0.05)  # as above
	# Who would cheer and who would boo: the groups the effects table has it move most, read
	# for the first step in (the table nudges up; a policy whose first step is down reads the
	# other way).
	var table: Dictionary = board.effects.get(lever, {})
	if table.is_empty():
		item["pending"] = effects_running
	else:
		var off := float(node.get("off_stored", 0.0))
		var stored := float(raw) * (fmt.minor if entries.get(lever, {}).get("money", false) else 1)
		var way := 1.0 if stored >= off else -1.0
		var moves := []
		for g in board.keys_of("group"):
			var row := str(board.nodes[g]["row"])
			if table.has(row) and absf(float(table[row])) >= 0.0005:
				moves.append([float(table[row]) * way, str(board.nodes[g]["label"]), board.nodes[g].get("icon")])
		moves.sort_custom(func(x, y): return x[0] > y[0])
		var up := moves.filter(func(m): return m[0] > 0.0).slice(0, 3)
		item["cheer"] = up.map(func(m): return m[1])
		var down := moves.filter(func(m): return m[0] < 0.0)
		down.reverse()
		down = down.slice(0, 3)
		item["boo"] = down.map(func(m): return m[1])
		# Each group's own pictogram, as the board's ring wears it, to stand before its name.
		var icons := {}
		for m in up + down:
			if m[2] is Texture2D:
				icons[m[1]] = m[2]
		item["icons"] = icons
	return item


## The price of the Add policy row under the keyboard or the pointer (0 for none), shown
## on the top bar's capital as what it would leave; and each row's price, by its policy.
var _add_preview := 0.0
var _add_prices := {}


func _preview_add(row: Control) -> void:
	var price := 0.0
	if is_instance_valid(row) and add_sheet_open() and add_list != null:
		var key: Variant = add_list.rows.find_key(row)
		if key != null:
			price = maxf(float(_add_prices.get(str(key), 0.0)), 0.0)
	if not is_equal_approx(price, _add_preview):
		_add_preview = price
		if started:
			_show_capital()


## A bill's cost on the Add policy sheet, with the capital it would leave:
## "Costs 11.0 capital" over "56.7 of 67.7 left" (after the bills already waiting).
## Said under the pointer; the row itself shows the price on its button.
func _cost_words(cost: float) -> String:
	if cost < 0.0:
		return ""
	var capital := _show_capital()
	if capital < 0.0:
		return "Costs " + Format.capital(cost)
	var waiting := _spending()  # a bill that would fall costs nothing
	var left := capital - waiting - cost
	return "Costs %.1f capital\n%.1f of %.1f left" % [cost, left, capital] if left >= 0.0 else "Costs %.1f capital\n%.1f more than there is" % [cost, -left]


## A raw setting as typed (a string) as the bridge's previews take it.
static func _raw_value(raw: String) -> Variant:
	return int(raw) if raw.is_valid_int() else float(raw)


## Opens a policy not in force in its popup, ready to be introduced; from the Add policy sheet
## (`preset`), at the smallest step in, its cost, vote and year ahead shown.
func _open_to_introduce(key: String, preset := false) -> void:
	if not board.available.has(key):
		return
	var origin := Rect2(get_viewport_rect().size / 2.0, Vector2.ONE)
	board.open_area_of(key)  # the board shows the area it joins
	if popup.is_open():
		popup.push(func() -> Control: return _node_content(key))
	else:
		popup.open(func() -> Control: return _node_content(key), origin)
	var card := policy_card()
	if preset and card != null and not card.levers.is_empty():
		card.preset(card.levers[0], _first_step(key))
	_after_open()


## Puts a further setting at none of it to the Commons at its first step, and opens its card there: the
## bill waits in view, with its Undo.
func _open_to_set(lever: String) -> void:
	_lever_typed(lever, _first_setting(lever))
	open_setting(lever)


## The first step of a further setting at none of it: the scenario's (`first`), else a small one.
func _first_setting(lever: String) -> String:
	var off: Dictionary = board.policy_node(board.policy_of(lever))["settings_off"][lever]
	return _step_from(lever, float(off["off"])) if off["first"] == null else _raw(lever, float(off["first"]))


## A policy's `off` setting as a person types it (the raw a bill takes).
func _typed_off(key: String) -> String:
	var node: Dictionary = board.policy_node(key)
	return _raw(str(node["levers"][0]), float(node.get("off", 0.0)))


## A typed value as a bill takes it: a whole number for a whole-number lever.
func _raw(lever: String, typed: float) -> String:
	var entry: Dictionary = entries.get(lever, {})
	if str(entry.get("type", "")) == "int" and not entry.get("money", false):
		return "%d" % int(roundf(typed))
	return String.num(typed, 6)


## The smallest step into force from a policy's `off` setting, as typed: a level policy's
## next level; otherwise a tenth of its range.
func _first_step(key: String) -> String:
	var node: Dictionary = board.policy_node(key)
	return _step_from(str(node["levers"][0]), float(node.get("off_stored", 0.0)))


func _step_from(lever: String, off: float) -> String:
	var entry: Dictionary = entries.get(lever, {})
	var lo := float(entry.get("min", 0.0))
	var hi := float(entry.get("max", 1.0))
	var step := 1.0 if entry.has("levels") else (hi - lo) / 10.0
	var to := off + step if off + step <= hi else off - step
	var money: bool = entry.get("money", false)
	return _raw(lever, to / fmt.minor if money else to)


## The value of a stored lever setting as a bill or a look-ahead takes it.
func _typed_value(lever: String, stored: Variant) -> Variant:
	return _typed_form(entries.get(lever, {}), stored)


## A value as the model stores it, as a person types it: money in whole units, a count as a whole number.
func _typed_form(entry: Dictionary, stored: Variant) -> Variant:
	if entry.get("money", false):
		return float(stored) / fmt.minor
	return int(roundf(float(stored))) if str(entry.get("type", "")) == "int" else stored


## For the checks and keyboard play: the policies of an area not in force.
func available_policies(area: String) -> PackedStringArray:
	return board.available_in(area)


## Opens the Add policy sheet at an area (the area's list was a popup before).
func open_introduce(area: String) -> void:
	open_add_policy()
	add_list.show_area(area)


## Introduces a policy not in force at `value` (in its lever's own terms, as type_lever
## takes it), as a player would: its popup, the setting picked, "Put to the Commons".
## Returns the setting's draft as a bill would take it, or "" if nothing was put forward.
func introduce_policy(key: String, value: float) -> String:
	if not board.available.has(key):
		push_error("%s is not available to introduce" % key)
		return ""
	_open_to_introduce(key)
	var card := policy_card()
	var lever: String = card.levers[0]
	card.type_value(lever, value)
	if not card.draft.has(lever):
		return ""
	var raw := str(card.draft[lever][0])
	card.put_button.pressed.emit()
	return raw


## Repeals a policy in force, as a player would, through its popup's Repeal button.
func repeal_policy(key: String) -> void:
	open_node(key)
	var card := policy_card()
	if card == null or card.repeal_button == null:
		push_error("%s cannot be repealed" % key)
		return
	card.repeal_button.pressed.emit()


## An interest group's popup, and a request for eight of its households.
func _group_content(key: String) -> Control:
	var node: Dictionary = board.nodes[key]
	var card := GroupCard.new()
	card.fmt = fmt
	card.name = "group_card"
	card.index = _group_index(node)
	card.word = politics.approval_word()  # "Coalition" when more than one party governs
	card.share_entry = rows.get(str(node.get("share", "")), {})  # for the chart of its share
	# No list of the policies that matter most: the laws moved are rows of what moves them.
	card.build(node, entries.get(node["name"], {}), _group_drivers())
	card.steps_of = func() -> Array: return _group_steps(key)  # asked again as the effects arrive
	card.set_stance(_stance_words(key))
	card.set_bases(_group_bases(key))
	card.follow.connect(func(target: String) -> void: _follow(target))
	card.household_opened.connect(func(record: Dictionary) -> void:
		popup.push(func() -> Control: return _household_content(record)))
	var house: Dictionary = play.get("web", {}).get("household", {})
	var flag := str(node.get("households", ""))
	if flag != "" and not house.is_empty():
		var columns := PackedStringArray([flag])
		for field in ["support", "net_income", "change", "adults", "children", "region", "type"]:
			if str(house.get(field, "")) != "":
				columns.append(str(house[field]).get_slice(":", 0))
		for spec in house.get("account", []):
			columns.append(str(spec).trim_prefix("-"))
		game.request_records(str(house.get("entity", "household")), flag, 8, columns, key)
	return card


## The group's place in its dimension: the member whose share of the electorate is the
## group's own (the [play.web] row), so no member names are needed.
func _group_index(node: Dictionary) -> int:
	var share: Variant = game.latest(str(node.get("share", "")))
	var cells: Dictionary = game.cells(str(play.get("web", {}).get("group_share", "group_share")))
	var values: PackedFloat64Array = cells.get("values", PackedFloat64Array())
	var best := -1
	for i in values.size():
		if share != null and (best < 0 or absf(values[i] - float(share)) < absf(values[best] - float(share))):
			best = i
	return best


## For a belief group (an end of one of [play.web] `stances`), the stance its
## "Where the government stands" reads and where the government stands on it ("State or market:
## 0.2 to the market, not their way"); else "".
func _stance_words(key: String) -> String:
	var group := key.trim_prefix("group:")
	for item in play.get("web", {}).get("stances", []):
		var end := "high" if str(item.get("high_group", "")) == group else ("low" if str(item.get("low_group", "")) == group else "")
		if end == "":
			continue
		var v: Variant = game.latest(str(item.get("row", "")))
		var value := float(v) if v != null else 0.0
		var toward := str(item.get("high" if value > 0.0 else "low", "")).to_lower()
		# The scale, where the government stands on it, and whether that is the
		# group's way: under 72 characters and no aside.
		if absf(value) < 0.05:
			return "%s: as in 2024; they want %s" % [str(item.get("label", "")), str(item.get(end, "")).to_lower()]
		return "%s: %.1f to %s, %s" % [str(item.get("label", "")), absf(value), toward, "their way" if (value > 0.0) == (end == "high") else "not their way"]
	return ""


## The drivers of a group's vote: [[plain name, value name]], from [play.web].
## Where the model splits the government's standing into its laws (`group_laws`) and
## the rest (`group_answers`), the two drivers it splits ("The government's decisions", "Where
## the government stands") are left out: the card shows each law moved, and the answers, instead.
func _group_drivers() -> Array:
	var web: Dictionary = play.get("web", {})
	var drivers: Dictionary = web.get("group_drivers", {})
	var labels: Dictionary = web.get("group_driver_labels", {})
	var split := not (web.get("group_laws", {}) as Dictionary).is_empty() and str(web.get("group_answers", "")) != ""
	var out := []
	for k in drivers:
		if split and str(k) in ["standing", "stances"]:
			continue
		out.append([str(labels.get(k, entries.get(str(drivers[k]), {}).get("label", k))), str(drivers[k])])
	return out


## What a group's card shows of the government's own doing: the rows of its slope and
## of the answers, and each law moved from 2024 that moves the group now, strongest first:
## [policy key, label, points as a fraction, whether it has a card on the board].
func _group_moves(group_key: String) -> Dictionary:
	var web: Dictionary = play.get("web", {})
	var table := _law_table()
	var laws := []
	for p in table:
		if (table[p] as Dictionary).has(group_key):
			var node: Dictionary = board.policy_node(p)
			laws.append([p, str(node.get("label", p)), float(table[p][group_key]) / 100.0, board.nodes.has(p)])
	laws.sort_custom(func(a, b): return absf(float(a[2])) > absf(float(b[2])))
	# A driver's part that is a law's own doing stands with the law, not with the driver too.
	var parts := {}
	var law_parts: Dictionary = web.get("group_law_parts", {})
	for k in law_parts:
		if table.has("policy:" + str(k)):
			parts[str(law_parts[k][0])] = str(law_parts[k][1])
	return {"slope": str(web.get("group_slope", "")), "answers": str(web.get("group_answers", "")), "laws": laws, "parts": parts,
		"drift": _group_drift(group_key)}


## The laws in force whose next step up would move this group most, from the board's
## effects table (each policy's first lever one step up, a year on, measured from where it stands):
## [[policy key, label, the step ("+3p"), points as a fraction, true, the setting it goes to]], the
## strongest first, at most
## STEPS_SHOWN. A lever with no step up (at its top, or yes or no) has none. [] until measured.
const STEPS_SHOWN := 5


func _group_steps(group_key: String) -> Array:
	if board == null or game == null or not board.nodes.has(group_key):
		return []
	var row := str(board.nodes[group_key].get("row", ""))
	var flip := -1.0 if row.begins_with("-") else 1.0
	row = row.trim_prefix("-")
	var pending: Dictionary = game.pending()
	var out := []
	for p in board.keys_of("policy"):
		var levers: PackedStringArray = board.nodes[p]["levers"]
		if levers.is_empty() or not board.effects.has(levers[0]) or not (board.effects[levers[0]] as Dictionary).has(row):
			continue
		var lever := levers[0]
		var entry: Dictionary = entries.get(lever, {})
		var now: Variant = pending.get(lever, game.latest(lever))
		var step: Variant = _step_up(entry, now)
		if step == null:
			continue
		var said := fmt.change(entry, step)
		if str(entry.get("show_as", "")) == "multiple":
			said = said.trim_suffix(" of 2024's rates")
		out.append([p, str(board.nodes[p].get("label", p)), said, float(board.effects[lever][row]) * flip / 10.0, true,
			fmt.value(entry, float(now) + float(step), false)])
	out.sort_custom(func(a, b): return absf(float(a[3])) > absf(float(b[3])))
	return out.slice(0, STEPS_SHOWN)


## One step up in a lever from `now`, in stored units, as the engine's effects table takes
## it (session.rs nudge): 5% of the range (of the value, without one; 1 at nought); 1 for a whole
## number; for money in whole units, 5% of the range rounded. null for yes or no, or past the top.
func _step_up(entry: Dictionary, now: Variant) -> Variant:
	if now == null or typeof(now) == TYPE_BOOL or str(entry.get("type", "real")) == "bool":
		return null
	var x := float(now)
	var ranged: bool = entry.get("has_range", false) and float(entry.get("max", 0.0)) > float(entry.get("min", 0.0))
	var span := float(entry.get("max", 0.0)) - float(entry.get("min", 0.0)) if ranged else 0.0
	var step := 0.0
	if str(entry.get("type", "")) == "int":
		if not entry.get("money", false):
			step = 1.0
		else:
			step = maxf(roundf((span if ranged else absf(x)) * 0.05), 1.0)
	else:
		step = span * 0.05 if ranged else (absf(x) * 0.05 if x != 0.0 else 1.0)
	if entry.get("has_range", false) and x + step > float(entry.get("max", INF)) + 1e-9:
		return null
	return int(step) if str(entry.get("type", "")) == "int" else step


## How a group that changes size with policy stands: {drift, target, least, most} for
## its place in the groups (its size against the first month, where it is heading, its limits),
## and `mover`, [name, board key or ""], the law (a link to its card) or the stance that moves it.
## {} for a group whose limits are 1 and 1, or a model without [play.web] group_drift.
func _group_drift(group_key: String) -> Dictionary:
	var web: Dictionary = play.get("web", {})
	var rows: Dictionary = web.get("group_drift", {})
	if rows.is_empty() or not board.nodes.has(group_key):
		return {}
	var i := _group_index(board.nodes[group_key])
	var out := {}
	for k in ["drift", "target", "least", "most"]:
		var values: PackedFloat64Array = game.cells(str(rows.get(k, ""))).get("values", PackedFloat64Array())
		if i >= 0 and i < values.size():
			out[k] = values[i]
	if not out.has("drift") or not out.has("target"):
		return {}
	# The limits are parameters, which the bridge's cells() does not give: where they are missing,
	# a group drifts when [play.web] group_drift_movers has it (an empty mover: no one law moves it).
	var movers: Dictionary = web.get("group_drift_movers", {})
	var mover := str(movers.get(group_key.trim_prefix("group:"), ""))
	if out.has("least") and out.has("most") and absf(float(out["most"]) - float(out["least"])) < 1e-9:
		return {}
	if not movers.has(group_key.trim_prefix("group:")) and not (out.has("least") and out.has("most")):
		return {}
	out["mover"] = ["", ""]
	if mover != "" and board.policy_node("policy:" + mover).size() > 0:
		var p := "policy:" + mover
		out["mover"] = [str(board.policy_node(p).get("label", mover)), p if board.nodes.has(p) else ""]
	else:
		for item in web.get("stances", []):
			if str(item.get("row", "")) == mover:
				out["mover"] = [str(item.get("label", "")), "parliament:" + PoliticsPanel.STANCES_TITLE]  # its scale in Parliament
	return out


## What each law moved from its 2024 setting does to each group on the board now, as
## the board, a group's card and a policy's card show it: {policy key: {group key: signed points
## of approval}}, in the board's own keys. From [play.web] `group_laws` (a row over the groups for
## each law, in units of utility) times `group_slope` (approval for one unit), times 100. A law at
## its 2024 setting has no entry. Worked out again only when a month, a load or a law moved
## changes it.
var _law_table_was: Array = []
var _law_table_held := {}
var _standing_sent: Array = []  # the table last handed to the board, with the model's version


func _law_table() -> Dictionary:
	var web: Dictionary = play.get("web", {})
	var laws: Dictionary = web.get("group_laws", {})
	var slope_row := str(web.get("group_slope", ""))
	if laws.is_empty() or slope_row == "" or game == null or board == null:
		return {}
	var moved := []
	for k in laws:
		var p := "policy:" + str(k)
		for lever in board.policy_node(p).get("levers", []):
			if Web.lever_way(_start_of(str(lever)), game.latest(str(lever))) != 0.0:
				moved.append(p)
				break
	var slope: PackedFloat64Array = game.cells(slope_row).get("values", PackedFloat64Array())
	var held := [game.steps_done(), _model_version, moved, slope]
	if held == _law_table_was:
		return _law_table_held
	var places := {}
	for g in board.keys_of("group"):
		var i := _group_index(board.nodes[g])
		if i >= 0 and i < slope.size():
			places[g] = i
	var table := {}
	for p in moved:
		var values: PackedFloat64Array = game.cells(str(laws[p.trim_prefix("policy:")])).get("values", PackedFloat64Array())
		# And the part of a driver that is the law's own doing (the NHS's money, as voters see it).
		var part: Array = (web.get("group_law_parts", {}) as Dictionary).get(p.trim_prefix("policy:"), [])
		if not part.is_empty():
			var more: PackedFloat64Array = game.cells(str(part[1])).get("values", PackedFloat64Array())
			for i in mini(values.size(), more.size()):
				values[i] += more[i]
		var row := {}
		for g in places:
			var i: int = places[g]
			if i < values.size() and absf(slope[i] * values[i] * 100.0) >= 0.005:
				row[g] = slope[i] * values[i] * 100.0
		if not row.is_empty():
			table[p] = row
	_law_table_was = held
	_law_table_held = table
	return table


## The words for a household's data columns: column -> the labels of its dimension.
func _household_words() -> Dictionary:
	var house: Dictionary = play.get("web", {}).get("household", {})
	var words := {}
	for field in ["region", "type"]:
		var spec := str(house.get(field, ""))
		for d in catalogue.get("dims", []):
			if str(d["name"]) == spec.get_slice(":", 1):
				words[spec.get_slice(":", 0)] = d["labels"]
	return words


func _household_content(record: Dictionary) -> Control:
	var account := GroupCard.HouseholdAccount.new()
	account.name = "household_card"
	account.build(record, play.get("web", {}).get("household", {}), entries, fmt, _household_words())
	return account


## Following a cause inside the popup: an entry's name or a board key.
func _follow(target: String) -> void:
	# "parliament:<section>" opens Parliament at that section (a group's card links its
	# stance to the scales of where the government stands).
	if target.begins_with("parliament:"):
		open_overlay("parliament")
		politics.open_section(target.trim_prefix("parliament:"))
		return
	if target.begins_with("policy:") or target.begins_with("indicator:") or target.begins_with("group:"):
		if board.nodes.has(target):
			board.select(target)
			popup.push(func() -> Control: return _node_content(target))
			_refresh_popup(game.pending(), _show_capital())
			_request_forecast()
			return
	else:
		var entry: Dictionary = entries.get(target, {})
		if entry.is_empty():
			return
		var row_key := str(entry.get("row", ""))
		if board.nodes.has("indicator:" + row_key):
			popup.push(func() -> Control: return _node_content("indicator:" + row_key))
		elif str(entry.get("kind", "")) == "lever" and board.policy_of(target) != "":
			var key := board.policy_of(target)
			popup.push(func() -> Control: return _node_content(key))
		else:
			popup.push(func() -> Control: return _entry_content(target, row_key))
	_refresh_popup(game.pending(), _show_capital())
	_request_forecast()


func _refresh_popup(pending: Dictionary, capital: float) -> void:
	if popup == null or not popup.is_open():
		return
	var card := policy_card()
	if card != null and not card.levers.is_empty():
		# The setting picked for a policy being introduced, or its repeal: what
		# the bill would cost and the vote it would get.
		var lever: String = card.levers[0]
		var waiting_else := capital - _spending(lever)
		if card.introducing:
			card.draft_cost = game.bill_cost(lever, str(card.draft[lever][0])) if card.draft.has(lever) else -1.0
			if card.draft.has(lever):
				card.show_vote(lever, game.vote_preview(lever, _typed_value(lever, card.draft[lever][1])), waiting_else)
			elif card._rows.has(lever):
				card._rows[lever]["vote"].visible = false
		elif card.off_stored != null:
			card.show_repeal(game.bill_cost(lever, _typed_off(card.key)), game.vote_preview(lever, _typed_value(lever, card.off_stored)), waiting_else)
	if card != null:
		card.refresh(game.latest, pending, _costs, capital)
		card.show_loyalty(_loyalty_moves() if Array(card.levers).any(func(l): return pending.has(l)) else [])
		# While the law stands away from 2024, the groups it moves now, from the board's table.
		var now_rows := []
		var moves: Dictionary = {} if card.introducing else _law_table().get(card.key, {})
		for g in moves:
			now_rows.append([g, str(board.nodes[g]["label"]), float(moves[g]) / 100.0])
		now_rows.sort_custom(func(a, b): return absf(float(a[2])) > absf(float(b[2])))
		var approval: Dictionary = entries.get(str(board.nodes[now_rows[0][0]]["name"]), {}) if not now_rows.is_empty() else {}
		card.show_groups_now(now_rows, approval)
		card.show_history(game.history_steps(), game.series(card.chart_lever()), _change_markers(card.levers))
		for lever in card.levers:
			if pending.has(lever):
				card.show_vote(lever, game.vote_preview(lever, _typed_value(lever, pending[lever])), capital - _spending(lever))
	var group := group_card()
	if group != null:
		group.word = politics.approval_word()  # "Coalition" when more than one party governs
		group.refresh(game.latest, game.previous,
			game.cells, _group_drivers(), _group_moves(group.key))
		group.set_stance(_stance_words(group.key))
		var support := str(play.get("politics", {}).get("support", ""))
		group.show_history(game.history_steps(), game.series,
			[support, "The country"] if support != "" else [])
	var ind := indicator_card()
	if ind != null:
		var node: Dictionary = board.nodes.get("indicator:" + ind.row, {})
		if ind.situation:
			_situation_date(ind)  # before the card is drawn: a date wears no verdict
		ind.refresh(latest_value, previous_value, str(node.get("better", "")))
		if not board.is_known(node, latest_value):  # as the board shows it
			ind.unknown()
		var felt := str(node.get("felt", ""))  # the row voters judge it by
		if rows.has(felt) and game.latest(felt) != null:
			ind.set_felt(str(rows[felt].get("label", felt)), str(rows[felt]["name"]), fmt.value(rows[felt], game.latest(felt), true, false))
		if ind.situation:
			_show_trigger(ind)
		ind.show_history(game.history_steps(), _change_markers(_levers_moving("indicator:" + ind.row)), game.series)
		if ind.breakdown != null:
			ind.breakdown.refresh(game.cells,
				game.latest, game.previous)
	popup.relayout()


## The levers changed whose policy the board links to the node `key`, from either end. A statistic's chart
## marked every bill and every answer to a question, some forty lines in two terms.
func _levers_moving(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	var movers := board.linked(key)
	for c in game.changes():
		var lever := str(c["lever"])
		var policy := board.holds(lever)
		if policy != "" and not out.has(lever) and (movers.has(policy) or board.linked(policy).has(key)):
			out.append(lever)
	return out


## The changes of `levers` passed so far, as a chart marks them.
func _change_markers(levers: PackedStringArray) -> Array:
	var markers := []
	for c in game.changes():
		if c.get("passed", true) and levers.has(str(c["lever"])):
			var entry: Dictionary = entries.get(c["lever"], {})
			markers.append({"step": c["step"], "text": "%s → %s" % [entry.get("label", c["lever"]), fmt.value(entry, c["value"], false, false)]})
	return markers


## The bills waiting that the Commons would vote down, by lever. They cost nothing:
## the engine spends capital only on a bill that passes (crates/core/src/sim.rs, `passes`: "if
## !passed { self.defeated += 1 } else if let Some(price) = ballot.cost { self.spent += price }"),
## so the top bar did not owe "50.7 → 44.5" for a bill beside "✕ 324–326".
var _falls := {}


func _note_falls() -> void:
	_falls.clear()
	if game == null:
		return
	var pending: Dictionary = game.pending()
	for name in _costs:
		if pending.has(name):
			var preview: Dictionary = game.vote_preview(name, _typed_value(name, pending[name]))
			if preview.get("bill", true) and not preview.get("passes", true):
				_falls[name] = true


## What the bills waiting would spend of the capital (leaving out `except`'s): the
## cost of each the Commons would pass; one it would vote down costs nothing.
func _spending(except := "") -> float:
	var total := 0.0
	for name in _costs:
		if name != except and not _falls.has(name):
			total += maxf(float(_costs[name]), 0.0)
	return total


func close_popup() -> void:
	if popup != null:
		popup.close()


## "policy", "indicator", "group", "household" or "" for the popup open now.
func popup_kind() -> String:
	if popup == null or not popup.is_open():
		return ""
	if popup.content is LeverPanel:
		return "policy"
	if popup.content is GroupCard:
		return "group"
	if popup.content is GroupCard.HouseholdAccount:
		return "household"
	return "indicator"


func group_card() -> GroupCard:
	return popup.content as GroupCard if popup != null and popup.is_open() else null


func policy_card() -> LeverPanel:
	return popup.content as LeverPanel if popup != null and popup.is_open() else null


func indicator_card() -> IndicatorCard:
	return popup.content as IndicatorCard if popup != null and popup.is_open() else null


## The figure whose value without some question's answers `name` is (the loader makes one for each
## question that can change it); another name as it is.
static func _figure_of(name: String) -> String:
	return name.get_slice("_before_", 0)


## After a month has run with a statistic's popup open, why it moved is asked for
## again, for the new month. What shows stays until the answer replaces it.
func _explain_again() -> void:
	var card := indicator_card()
	if card == null or card.trace == null or card.name_shown == "":
		return
	if str(entries.get(card.name_shown, {}).get("kind", "")) in ["var", "flow", "state", "account"]:
		game.request_explanation(card.name_shown)


## The "why it moved" panel of the popup open now, or null.
func current_trace() -> Control:
	var card := indicator_card()
	return card.trace if card != null else null


## Types a value into a lever's control, in the policy's popup (opened if need be), as a
## player would: money in major units a step, rates in percent.
func type_lever(lever: String, value: float) -> void:
	var key := board.policy_of(lever)
	if key == "":
		push_error("no policy on the board holds %s" % lever)
		return
	var card := policy_card()
	if card == null or card.key != key:
		open_node(key)
		card = policy_card()
	card.type_value(lever, value)


## Points at a board node, as the pointer does.
func hover(key: String) -> void:
	board.set_hover(key)


## Every lever on the board (the player's policies).
func board_levers() -> PackedStringArray:
	var out := PackedStringArray()
	for key in board.keys_of("policy"):
		out.append_array(board.nodes[key]["levers"])
	return out


# ---------------------------------------------------------------------------- sheets

## Opens a sheet over the board: "budget" or "parliament".
func open_overlay(which: String) -> void:
	close_popup()
	var sheet: Sheet = _budget_sheet if which == "budget" else (_cabinet_sheet if which == "cabinet" else _parliament_sheet)
	if which == "parliament" and politics.settings.is_empty():
		return
	if which == "cabinet":
		if _cabinet.is_empty():
			return
		if not sheet.visible:
			cabinet_panel.choosing = ""  # it opens on the posts
	for other in [_budget_sheet, _parliament_sheet, _cabinet_sheet, _key_sheet, _add_sheet if is_instance_valid(_add_sheet) else null]:
		if other != null and other != sheet:
			other.close()
	report.dismiss()
	if which == "parliament" and not sheet.visible:
		politics.opening(_months_left())
	sheet.open()
	_refresh()
	_update_input()


func _toggle_overlay(which: String) -> void:
	if overlay_open() == which:
		close_overlay()
	else:
		open_overlay(which)


## The month's report opened again, or shut (the date, or R). A sheet it would lie
## under is closed first.
func toggle_report() -> void:
	if report.visible:
		report.dismiss()
		return
	if not report.has_report():
		return
	close_popup()
	close_overlay()
	report.reopen()


func close_overlay() -> void:
	for sheet in [_budget_sheet, _parliament_sheet, _cabinet_sheet]:
		sheet.close()
	if add_sheet_open():
		_add_sheet.close()
	_update_input()


## Which sheet is open: "budget", "parliament" or "".
func overlay_open() -> String:
	if _budget_sheet.visible:
		return "budget"
	if _parliament_sheet.visible:
		return "parliament"
	if _cabinet_sheet.visible:
		return "cabinet"
	if add_sheet_open():
		return "add_policy"
	return ""


func _update_input() -> void:
	var covered: bool = popup.is_open()
	for sheet in _sheets.get_children():
		# A sheet on its way out covers nothing.
		covered = covered or ((sheet as Control).visible and not sheet.is_queued_for_deletion())
	board.input_enabled = not covered
	if covered:
		board.set_hover("")


## Space (Space alone) runs a month only when no control has the keyboard, the board
## has it at rest, or a popup is open with nothing in it chosen; on a control that has it they
## do that control's job and nothing more (a button acts as the key is let go, so the press
## came here too and every action cost a month). Next month, holding the keyboard, runs it
## itself. A control that took the keyboard from a click only (Godot hides its ring) does not
## keep the key from the month: a player who clicked a button and then pressed Space wants the
## month, as before. No month runs from the keys while a sheet is open.
func _month_key_runs() -> bool:
	if _sheet_shown():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	return owner == null or owner == board or owner == popup.card or not owner.has_focus(true)


## Space runs a month; Enter never does. Enter presses what holds the keyboard (Next
## month too, when it holds it) and does nothing when nothing does, so no month is spent by accident.
func _is_month_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and started \
		and event.keycode == KEY_SPACE \
		and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed)


func _typing() -> bool:
	var owner := get_viewport().gui_get_focus_owner()
	return owner is LineEdit or owner is TextEdit


func _input(event: InputEvent) -> void:
	if _starting:
		return
	Focus.note_key(event)  # a key that moves the keyboard brings the tooltip with it
	# Esc while a tooltip shows puts the tooltip away and nothing else (it closed
	# the card under it too).
	if Focus.tooltip_away(get_viewport(), event):
		return
	if _screen_tab(event):
		return
	# Space or Enter on a control that took the keyboard from a click: the month, and
	# the control (whose ring is hidden) does not act as well. Taken here, before the control.
	if _is_month_key(event) and not _typing():
		var owner := get_viewport().gui_get_focus_owner()
		# Space never starts a new game, even on the main button when it reads so.
		if owner == _advance[0] and game_over():
			get_viewport().set_input_as_handled()
			return
		if owner != null and owner != board and owner != popup.card and not owner.has_focus(true) and _month_key_runs():
			owner.release_focus()
			_month_key()
			get_viewport().set_input_as_handled()


## Where the keyboard goes when a card closed by a key cannot give it back to what
## opened it: Next month, with its ring (while a question
## waits it reads "Decide" and puts the question again). Space and Enter on it do what it says,
## as the player sees. Where it cannot take it (the engine at work), the board, lit by the keys.
func _keyboard_home() -> void:
	if not started or start_screen != null:
		return
	var next: Button = _advance[0]
	if next.is_visible_in_tree() and not next.disabled:
		next.grab_focus()
	elif board.is_visible_in_tree():
		board.take_keyboard()


## The Tab order follows the screen, as it is read: the top bar in its order (the
## date where it stands, at its left), then the strip (its line, its pennants), then the month's
## report where it is open, then the board. Godot's own order is the tree's, in which the board
## comes first and the bar last (the bar is added after the popups so that it is drawn over
## them), so with no card open Tab and Shift+Tab are taken here and stepped through this list;
## a card that is open keeps them (Focus.kept_inside).
func screen_order() -> Array:
	var list := Focus.order(_bar) + Focus.order(strip)
	if pledge_tracker.visible:
		list += Focus.order(pledge_tracker)  # under the strip, as it stands
	if report.visible:
		list += Focus.order(report)
	if Focus.reachable(board):
		list.append(board)
	return list


## The screen's Tab order without the board, for Focus's next stop (a bound method,
## not a lambda: a static Callable to a lambda outlived its script at exit).
func _tip_stops() -> Array:
	return screen_order().filter(func(c: Control) -> bool: return c != board)


func _screen_tab(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed) or not started or start_screen != null or popup.is_open():
		return false
	if _sheet_shown():
		return false
	var by := 0
	if event.is_action_pressed("ui_focus_prev", true):  # Shift+Tab also matches "next": asked first
		by = -1
	elif event.is_action_pressed("ui_focus_next", true):
		by = 1
	if by == 0:
		return false
	var list := screen_order()
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and not list.has(owner):
		return false  # somewhere this order does not know: Godot's own
	Focus.step_in(list, get_viewport(), by)
	get_viewport().set_input_as_handled()
	return true


## The government is out of office: no month runs, and the main button reads "New game".
func game_over() -> bool:
	return started and lost and not failed


## True when a sheet is open, or the end of the term is about to be shown: months
## pressed for while the engine was busy do not run past it.
func _month_opened_sheet() -> bool:
	if term_over(_elections(), game.steps_done(), term) and not term_announced and not lost:
		return true
	return _sheet_shown()


## Whether the first term is over after `steps` months: at its election, `held` being each month's, or where
## none was held, at its planned end. An election called early ended the term, and the sheet still came at the
## planned end, in a month with no election. One in the first year is the one the game opens with, and one in
## the last year is the planned one: the 2025 game's is in July and its term runs to December.
static func term_over(held: PackedFloat64Array, steps: int, planned: int) -> bool:
	var ended := held.find(1.0, OPENING_YEAR)
	return steps > ended if ended >= 0 and ended < planned - LAST_YEAR else steps >= planned


func _sheet_shown() -> bool:
	return _sheets.get_children().any(func(sheet: Control) -> bool: return sheet.visible)


## Next month from the keys: or the question waiting, put again.
func _month_key() -> void:
	if _running_on or not _advance[0].disabled or _busy_only(_advance[0]):
		run_on()


## True when a month button is disabled only because the engine is at work. A press
## of it then waits for the engine. It was lost before.
func _busy_only(button: Button) -> bool:
	return button.disabled and _controls_on and (button == _advance[0] or unanswered_dilemmas().is_empty())


## A click, or Enter or Space on it, on a month button disabled while the engine works.
func _press_while_busy(button: Button, count: int, event: InputEvent) -> void:
	if not _busy_only(button):
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if click or (event.is_action_pressed("ui_accept") and not event.is_echo()):
		button.accept_event()
		if button == _advance[0]:
			run_on()  # or the run ends, if one is going
		else:
			advance(count)


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	var handled := false
	if event is InputEventKey and event.pressed:
		if not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
			handled = not event.echo and started and not _typing() and _key_alone(event.keycode)
		elif event.ctrl_pressed and not (event.alt_pressed or event.meta_pressed):
			handled = _key_with_ctrl(event.keycode)
	if not handled and event.is_action_pressed("ui_cancel"):
		_shut_top()
		handled = true
	if handled:
		get_viewport().set_input_as_handled()


## A key pressed with Ctrl; whether it was one of the game's.
func _key_with_ctrl(key: Key) -> bool:
	match key:
		KEY_F:
			if started:
				search.grab_focus()
				search.select_all()
		# The size of the screen, as in every program: Ctrl and plus, minus, nought.
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			step_scale(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			step_scale(-1)
		KEY_0, KEY_KP_0:
			set_ui_scale(0.0)
		_:
			return false
	return true


## A key pressed alone; whether it was one of the game's. Space for next month (a focused field
## keeps its keys; Enter no longer); B the Budget, P Parliament, K the key. R the month's report;
## the letters only while the Menu's "Letter keys" is on.
func _key_alone(key: Key) -> bool:
	if not letter_keys and key in [KEY_B, KEY_P, KEY_C, KEY_A, KEY_SLASH, KEY_K, KEY_R]:
		return false
	match key:
		KEY_SPACE:
			if not _month_key_runs():
				return false  # the control with the keyboard has it
			_month_key()
		KEY_ENTER, KEY_KP_ENTER:
			return false  # never the month (nothing took it: nothing happens)
		KEY_B:
			_toggle_overlay("budget")
		KEY_P:
			_toggle_overlay("parliament")
		KEY_C:
			# The Cabinet (where the game has none, nothing).
			if _cabinet.is_empty():
				return false
			_toggle_overlay("cabinet")
		KEY_A:
			if add_sheet_open():
				_add_sheet.close()
			else:
				open_add_policy()
		KEY_SLASH:
			search.grab_focus()
			search.select_all()
		KEY_K:
			if _key_sheet != null and _key_sheet.visible:
				_key_sheet.close()
			else:
				show_key()
		KEY_R:
			toggle_report()
		KEY_F11:
			set_fullscreen(not fullscreen)
		KEY_F5:
			# F5 is for people who write mods.
			reload_model()
		_:
			return false
	return true


## Esc shuts what is on top: a popup, then a sheet, then the report under them (it
## shut the report first, unseen under a question put after a run of months).
func _shut_top() -> void:
	if popup.is_open():
		close_popup()
		return
	if cabinet_panel.choosing != "" and _top_sheet() == _cabinet_sheet:
		cabinet_panel.choose("")  # from the back benches to the posts
		return
	for i in range(_sheets.get_child_count() - 1, -1, -1):
		var sheet: Sheet = _sheets.get_child(i)
		if sheet.visible and not sheet.is_queued_for_deletion():
			# The sheet on top shuts, or shakes when it must be answered (Esc
			# passed over the pledges' sheet and shut what was under it).
			if sheet.closable:
				sheet.close()
			else:
				sheet.nudge()
			return
	if report.visible:
		report.dismiss()
	elif board.open_area != "":
		board.close_area()  # an area opened on the board


## The acknowledgement the scenario's map of the country asks for (the file's
## own `attribution`), for the Credits sheet; "" where there is no map.
## A row of the Credits sheet ("The map", and its words).
func map_credit() -> String:
	if politics == null or politics.place_map == null or not politics.place_map.visible or politics.place_map.source == "":
		return ""
	return "\n[cell][b]The map[/b][/cell][cell]%s[/cell]" % politics.place_map.source


## The Licences sheet: the third-party notices and Godot's own, one part a label.
func show_licences() -> void:
	_show_dialog("Licences", "")
	for part in Licences.parts(find_file(Licences.NOTICES)):
		_dialog.add_text(part)


## The plate at the head of a sheet: the scenario's own for `name` (`[play.plates]`:
## a pictogram's name, or {icon, tone, beside}), else one of `icon` in `tone`.
func plate_for(name: String, icon: String, tone: String) -> Control:
	var plates: Dictionary = play.get("plates", {})
	return Plate.from(plates.get(name), icon, tone)


func _show_dialog(title: String, bbcode: String, plate: Control = null, width := 720.0) -> void:
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = _new_sheet(title, width)
	if plate != null:
		_dialog.body.add_child(plate)
	if bbcode != "":
		_dialog.add_text(bbcode)
	_dialog.closed.connect(func() -> void: _dialog.queue_free.call_deferred())
	_dialog.open()
	_update_input()


# ---------------------------------------------------------------------------- actions

## Shows flows at an annual rate, or per step.
func show_per_year(on: bool) -> void:
	fmt.per_year = on
	if game != null and catalogue.size() > 0:
		_model_changed()
		_refresh()


func advance(months: int) -> void:
	if failed or lost:
		return
	if game.is_busy() or _month_out:
		# The engine is finishing something, or it has finished a month that is not yet shown:
		# the months run once that month is shown, never dropped and never past what it opens.
		# Each press counts.
		_queued += months
		return
	if not unanswered_dilemmas().is_empty():
		ask_dilemma()
		return
	# The engine is asked at once; the popup and the report close while it works.
	_snapshot_for_report(months)
	game.advance(months)
	_month_out = true
	_month_news = ""  # the next month's news is its own
	close_popup()
	report.dismiss()
	strip.hide_line()
	_set_controls(true)


## Next month, and Space. A month runs; while it brings nothing to decide or to read
## (no bill, question, situation begun or ended, pledge, election, answer taking effect, news of
## the cabinet or the party, new warning), the next one runs at once, and the report covers them
## all, up to the scenario's [play] `run_on` months (1, one month a press, when it gives none). A
## third of a term's months were a line of two small figures and another press. A press while it
## runs ends the run after the month running.
func run_on() -> void:
	if _running_on:
		_running_on = false
		return
	if failed or lost:
		return
	_running_on = int(play.get("run_on", 1)) > 1 and not game.is_busy() and unanswered_dilemmas().is_empty()
	advance(1)


## A run of quiet months goes on into another month: not past `run_on` months, nor into the
## election's month, nor once the player has opened something or put something forward, nor
## while a question or a new warning waits.
func _may_run_on(from: Dictionary, months: int) -> bool:
	if months >= int(play.get("run_on", 1)) or failed or lost or not unanswered_dilemmas().is_empty():
		return false
	if not game.pending().is_empty() or popup.is_open() or _month_opened_sheet():
		return false
	if _is_up(_dialog):
		return false
	var left: Variant = _months_left()
	if left != null and float(left) <= 1.0:
		return false
	var before: Array = from.get("urgent", [])
	for f in _flags():
		if bool(f.get("urgent", false)) and not before.has(str(f["key"])):
			return false
	return true


var _running_on := false
var _run_going := false
## For the checks: the months the last press of Next month ran.
var months_run_on := 0


## True when a month would run from the month buttons (they can be pressed while a
## question waits, and then put it again).
func can_advance() -> bool:
	return not _advance[0].disabled and unanswered_dilemmas().is_empty() and not game_over()


func _lever_typed(name: String, raw: String) -> void:
	var cost: float = game.bill_cost(name, raw)
	var refused := game.set_lever(name, raw)
	if refused == "":
		_effects_stale(name)
	if refused == "" and cost >= 0.0:
		_costs[name] = cost
	else:
		_costs.erase(name)
	if refused != "":
		_show_message("[b]%s was not changed[/b]: %s" % [entries.get(name, {}).get("label", name), refused], true)
	Sound.play("bill" if refused == "" else "notice")
	_refresh()
	_forecast_timer.start()


## What the changes waiting in the open policy would do in a year,
## against the same year without them.
func _request_forecast() -> void:
	var card := policy_card()
	var changes := {}
	if card != null:
		var pending: Dictionary = game.pending()
		if card.introducing:
			# The setting picked, against the year as it stands.
			for lever in card.draft:
				changes[lever] = _typed_value(lever, card.draft[lever][1])
		else:
			for lever in card.levers:
				if pending.has(lever):
					# Without this policy's waiting change: its setting now, as a person types it.
					changes[lever] = _typed_value(lever, game.latest(lever))
	if not changes.is_empty() and game.request_forecast(changes, 12, card.key):
		if not _outlook_in:
			_outlook_asked = []  # one forecast runs at a time: this one takes the place of the election's
		card.show_year({}, [], true)
		return
	if card != null and changes.is_empty():
		card.hide_year()
	_want_outlook()


## "In a year"'s heading in the policy's own words: "at £2,500 a car",
## "repealed"; "" for a policy of several levers (the general heading).
func _year_heading(card: LeverPanel) -> String:
	if card.levers.size() != 1:
		return ""
	var lever: String = card.levers[0]
	var entry: Dictionary = entries.get(lever, {})
	if card.introducing:
		return "at " + fmt.value(entry, card.draft[lever][1], false, false) if card.draft.has(lever) else ""
	var pending: Dictionary = game.pending()
	if not pending.has(lever):
		return ""
	if Web.is_off(board.policy_node(card.key), pending[lever]):
		return "repealed"
	return "at " + fmt.value(entry, pending[lever], false, false)


## The rows the year-ahead table may list: the budget balance first, then every indicator
## and group on the board, what the open policy moves off it, and every line of the budget.
func _year_rows() -> Array:
	var out := []
	var seen := {}
	var balance := "indicator:budget_balance"
	var keys := ([balance] if board.nodes.has(balance) else []) + Array(board.keys_of("indicator")) + Array(board.keys_of("group"))
	for key in keys:
		var node: Dictionary = board.nodes[key]
		if not seen.has(node["row"]):
			seen[node["row"]] = true
			out.append([node["row"], node["label"], entries.get(node["name"], {}), node["kind"], node["tier"], node["better"], key])
	# A statistic kept off the board (`shelf`), where the open policy is said to move it.
	var card := policy_card()
	var moved: PackedStringArray = board.policy_node(card.key).get("moves", PackedStringArray()) if card != null else PackedStringArray()
	for item in play.get("web", {}).get("shelf", []):
		var row := str(item.get("row", ""))
		if moved.has(row) and rows.has(row) and not seen.has(row):
			seen[row] = true
			out.append([row, _key_label(row), rows[row], "indicator", 2, ""])
	for line in budget._lines:
		if not seen.has(line["row"]):
			seen[line["row"]] = true
			out.append([line["row"], str(line["entry"].get("label", line["name"])), line["entry"], "budget", 2])
	return out

## The effects table (each lever nudged a step, a year on), asked
## for after a game opens and after each month. The board keeps showing the last
## table's links while the new one comes in, lever by lever.
func _want_effects() -> void:
	_effects_timer.start()


## Where the election stands as things are: every national figure in the month of the next general
## election, run on by the engine with nothing more decided ([play.politics] `outlook` asks for it).
## {at: the months run when it was asked, election: the step of the election, rows: {row: value}};
## empty until the first is in. Asked for after each month, and again when the changes waiting are others.
## It runs on a thread of its own, and a month pressed for stops it.
var _outlook := {}
## Each month's forecast of the pledges: months run -> {row: whether it is met at the election}.
var _pledges_ahead := {}
## What the last run to the election was asked for (_next_month_inputs), and whether it is in.
var _outlook_asked: Array = []
var _outlook_in := false


func _want_outlook() -> void:
	if not started or lost or play.get("politics", {}).get("outlook") != true:
		return
	# The election the pledges are judged at, where they are made just before another.
	var months: Variant = _pledge_months() if game.latest("pledge_opening") == true \
		else _months_left()
	if months == null or int(months) < 1 or not _pledges_next.is_empty() or (is_instance_valid(pledge_sheet)):
		return
	var now := _next_month_inputs()
	if now == _outlook_asked:
		return
	_outlook_asked = now
	_outlook_in = false
	game.request_forecast({}, int(months), "outlook")


func _forget_outlook() -> void:
	_outlook = {}
	_pledges_ahead = {}
	_outlook_asked = []


func _take_outlook(event: Dictionary) -> void:
	if _outlook_asked != _next_month_inputs():
		_want_outlook()  # the changes waiting are others by now
		return
	if str(event.get("error", "")) != "":
		return
	_outlook_in = true
	var ahead := {}
	var got: Dictionary = event.get("rows", {})
	for row in got:
		ahead[row] = (got[row] as Array)[0] if got[row] is Array and not (got[row] as Array).is_empty() else null
	_outlook = {"at": game.steps_done(), "election": game.steps_done() - 1 + int(event.get("months", 0)), "rows": ahead}
	var kept := {}
	for p in pledges_made():
		var progress: Variant = ahead.get("pledge_%s_progress" % p["row"])
		if progress != null:
			kept[str(p["row"])] = float(progress) >= 1.0
	_pledges_ahead[game.steps_done()] = kept
	_show_pledges()
	_show_centre()
	if _parliament_sheet.visible:
		_show_causes()
	else:
		_politics_due = true


## The seats your side is heading for at the election, or -1 while that is not known.
func _seats_ahead() -> int:
	var seats: Variant = _outlook.get("rows", {}).get(str(play.get("politics", {}).get("side_seats", "")))
	return int(seats) if seats != null and not lost else -1


## The causes of approval at the next election as things stand, against the last: [] while not known.
func _causes_ahead(since: int) -> Array:
	return approval_causes(since, _outlook["rows"]) if not _outlook.is_empty() and not lost else []


## True from asking for the effects table until its last lever is in (or it went stale).
var effects_running := false
## The levers measured since this month began (or the game was loaded), and how
## many times the table was asked for (for the checks: a loaded table is never asked again).
var _measured := {}
var _table_asked := false  # the engine was asked for it since then, and makes it again when a lever changes
var effects_requests := 0


func _request_effects() -> void:
	if not started or game.is_busy() or failed:
		_effects_timer.start()
		return
	_ask_effects(_focus_levers())


## A lever's change is put or withdrawn: what the table said of it was from its old setting. The engine
## measures every lever again, this one first, so none counts as measured; a loaded game's table, which the
## engine did not make, is asked for.
func _effects_stale(lever: String) -> void:
	_measured.clear()
	board.forget_effects(lever)
	if not _table_asked:
		_want_effects()


## Asks for the levers not yet measured this month, those of `first` first
## (request_effects_first).
func _ask_effects(first: PackedStringArray) -> void:
	var levers := PackedStringArray()
	# The policies not in force too, for who would cheer and boo at them.
	var all := board_levers()
	for key in board.available:
		all.append(board.available[key]["levers"][0])
	for lever in all:
		if not _measured.has(lever):
			levers.append(lever)
	if levers.is_empty():
		return  # all in (a loaded game's saved table, say): nothing to ask
	effects_requests += 1
	_table_asked = true
	effects_running = game.request_effects_first(first, levers, 12)
	board.measuring = effects_running


## The levers of the policy under the pointer or open in a popup, to be measured first.
func _focus_levers() -> PackedStringArray:
	var key := board.focus_key()
	var card := policy_card()
	if card != null:
		return card.levers
	if key.begins_with("policy:") and board.nodes.has(key):
		return board.nodes[key]["levers"]
	return PackedStringArray()


## The pointer rests on a policy not yet measured while the table runs: it is
## measured next (the rest of the table follows).
func _hover_first() -> void:
	var first := _focus_levers()
	if effects_running and not first.is_empty() and not _measured.has(first[0]):
		_ask_effects(first)


var _rate_rows := {}  # row -> whether it is a rate: a saved table brings every setting's rows at once


## An effects event: each row's change, as a share of where it would be otherwise (for a
## rate, ten times the change in points), signed.
func _take_effects(event: Dictionary) -> void:
	var lever := str(event.get("lever", ""))
	if lever != "":
		_measured[lever] = true
		effects_running = true  # a table the bridge restarted itself (a lever set)
		board.measuring = true
	if str(event.get("error", "")) != "" or lever == "":
		return
	# The table nudges a lever down when up would pass its top: signs are put as for a rise.
	var up := -1.0 if float(event.get("step", 1.0)) < 0.0 else 1.0
	var strengths := {}
	var table: Dictionary = event.get("rows", {})
	for row in table:
		var pair: Variant = table[row]
		var d := 0.0
		var base := 1.0
		if pair is Array and pair.size() == 2:
			d = float(pair[1]) - float(pair[0])
			base = maxf(absf(float(pair[0])), 1e-9)
		else:
			d = float(pair)
		if not _rate_rows.has(row):
			_rate_rows[row] = fmt.is_rate(rows.get(row, {}))
		strengths[row] = up * (d * 10.0 if _rate_rows[row] else d / base)
	board.effects[lever] = strengths
	board.effects_changed()


## `leave` is Save and leave: the game goes to the start screen once this save is
## kept, and not on any other save's answer.
func save_game(leave := false) -> void:
	_ask_save(save_path, false, leave)
	_set_controls(true)


## In a web browser, the game is saved at each month's end, so a closed tab or an
## error that stops the page loses at most the months in hand. It says nothing unless it fails.
## To a file of its own (WebSaves.month_save), so the player's own save is kept.
func _autosave() -> void:
	if not WebSaves.wanted() or lost or failed or game.steps_done() <= _saved_at:
		return
	_ask_save(WebSaves.month_save(save_path), true, false)


## A save asked of the engine, with the months it holds counted now: nothing runs a
## month before the engine writes it (the engine takes requests in order).
func _ask_save(path: String, auto: bool, leave: bool) -> void:
	var asked := {"path": path, "steps": game.steps_done(), "auto": auto, "leave": leave, "game": _game_serial}
	if game.save_game(path):
		_saves_asked.append(asked)


## A save the engine has written. In a web browser it is done once the browser's
## storage holds it (WebSaves); where the browser keeps no files, it lasts until the page closes.
func _saved(asked: Dictionary) -> void:
	var steps: int = asked["steps"]
	if not WebSaves.wanted():
		_save_done(asked)
		return
	var label := fmt.month_name(maxi(steps - 1, 0))
	WebSaves.set_label(str(asked["path"]), label)  # for Load's choice
	if not WebSaves.persistent():
		_saved_at = maxi(_saved_at, steps)
		_save_problem("Saved until this page closes", asked["auto"])
		if asked["leave"]:
			new_game()  # Save and leave, once the save is written
		return
	# The browser copies the whole folder, so once this save is kept, a save still
	# waiting is kept too: this one takes over its message and its Save and leave.
	var waiting := _save_kept
	_save_kept = asked.duplicate()
	if not waiting.is_empty():
		_save_kept["auto"] = asked["auto"] and waiting["auto"]
		_save_kept["leave"] = asked["leave"] or waiting["leave"]
		_save_kept["steps"] = maxi(steps, int(waiting["steps"]))
	WebSaves.watch(str(asked["path"]), label)


## The answer for a save that waits on the browser's storage.
func _check_kept() -> void:
	var state := WebSaves.state()
	if state == "waiting":
		return
	var kept := _save_kept
	_save_kept = {}
	if state == "kept":
		_save_done(kept)
	else:
		_save_problem("[b]Could not save[/b]: the browser did not keep it", kept["auto"])


func _save_done(asked: Dictionary) -> void:
	_saved_at = maxi(_saved_at, int(asked["steps"]))
	if not asked["auto"]:
		_show_message("Game saved", false, 10.0)  # a strip's message is a label: no full stop
	if asked["leave"]:
		new_game()  # Save and leave, once the save is written


## A month's own save shows a problem once; a save the player asked for always does.
func _save_problem(words: String, auto: bool) -> void:
	if auto and _save_problem_shown:
		return
	_save_problem_shown = true
	_show_message(words, true)


## The saves of this game on disk, the newest first: the player's own and, in a web
## browser, the one at the last month's end.
func saves_held() -> PackedStringArray:
	var held := PackedStringArray()
	for path in [save_path, WebSaves.month_save(save_path)]:
		if save_path != "" and FileAccess.file_exists(path):
			held.append(path)
	if held.size() == 2 and FileAccess.get_modified_time(held[1]) > FileAccess.get_modified_time(held[0]):
		held.reverse()
	return held


## Loads this game's save. With two (in a web browser), the player picks one.
func load_game() -> void:
	var held := saves_held()
	if held.size() < 2:
		load_save(save_path)
		return
	close_popup()
	var sheet := _new_sheet("Load", 560.0)
	sheet.name = "load_sheet"
	for path in held:
		var label := WebSaves.label_of(path)
		var kind := "Autosave" if path != save_path else "Your save"
		var chosen := str(path)
		sheet.add_action(kind + (": " + label if label != "" else ""), func() -> void:
			sheet.close()
			load_save(chosen), path == held[0]).name = "load_auto" if path != save_path else "load_own"
	sheet.closed.connect(func() -> void: sheet.queue_free.call_deferred())
	sheet.open()
	_update_input()


func load_save(path: String) -> void:
	game.load_game(path)
	_set_controls(true)


func reload_model() -> void:
	_forget_answer_looks()  # the figures were the old model's
	game.reload_model()
	_set_controls(true)


## A save loaded: what was shown of the game before it goes. A question put in that
## game stayed open over the loaded one (its answer went to a question not asked), election
## night or the end of the term stayed up, and R opened that game's last report. The loaded
## game's own question is put again (ask_dilemma, after the load).
func _drop_shown_game() -> void:
	if _is_up(dilemma_dialog):
		dilemma_dialog.close()
	_dilemma_asked = ""
	_forget_answer_looks()
	if _is_up(_dialog):
		_dialog.close()
	if _is_up(leave_sheet):
		leave_sheet.close()
	report.dismiss()
	report.title = ""
	_report_args = []
	_month_news = ""
	_doing = {}
	_update_input()


## What loading a save made with other model files did, in the player's words.
func _migration_note(event: Dictionary) -> String:
	var label := func(name: String) -> String:
		var entry: Dictionary = entries.get(name, {})
		return str(entry.get("label", name)) if str(entry.get("label", "")) != "" else name.replace("_", " ")
	var lines := PackedStringArray(["[b]This save is from an older version.[/b] %d values carried over." % int(event["carried"])])
	var reset := PackedStringArray()
	for name in event["reset"]:
		reset.append(label.call(name))
	if not reset.is_empty():
		lines.append("New or changed: " + ", ".join(reset) + ".")
	var clamped := PackedStringArray()
	for name in event["clamped"]:
		clamped.append(label.call(name))
	if not clamped.is_empty():
		lines.append("Moved to fit new limits: " + ", ".join(clamped) + ".")
	var renamed := PackedStringArray()
	for pair in event["renamed"]:
		var parts := str(pair).split("\t")
		renamed.append("%s (was %s)" % [label.call(parts[1]), parts[0].replace("_", " ")])
	if not renamed.is_empty():
		lines.append("Renamed: " + ", ".join(renamed) + ".")
	var dropped: PackedStringArray = event["dropped"]
	if not dropped.is_empty():
		lines.append("Removed: " + ", ".join(Array(dropped).map(func(n): return str(n).replace("_", " "))) + ".")
	return "\n".join(lines)


## A notice, on the line under the date: gone after a few seconds, or, for a
## problem, when clicked (a longer one opens whole).
## A notice stays until it is clicked or the next month runs, unless `stay` (in
## seconds) says it may go: only a short word that a thing the player did was done ("Game
## saved"), given time to be read.
func _show_message(bbcode: String, problem := false, stay := 0.0) -> void:
	strip.show_line(bbcode, problem, 0.0 if problem else stay)


func notice_visible() -> bool:
	return strip.line_visible()


func notice_text() -> String:
	return strip.line_text


func capital_text() -> String:
	return _capital_text


func title_text() -> String:
	return "".join(_kicker_words) + " · " + _date.text  # with the mods, shown or given way


func flag_text(key: String) -> String:
	return strip.flag_text(key)


## The end of the term closes the game as election night does: the election's
## verdict, the headline figures first and last with their change in the good or bad colour,
## the bills passed, and the ways on (carry on, a new game, the save where there is one). It
## was a table of text and a sentence, with Close alone.
func _announce_term() -> void:
	term_announced = true
	# A run of months that held the election and reached the end of the term put the end
	# of the term in election night's place, which was freed unseen. It waits for election night to
	# close, and comes only if the game is still the one at its end (not left, loaded or over).
	if _is_up(_dialog):
		var at := game.steps_done()
		_term_waits = true
		_dialog.closed.connect(func() -> void:
			(func() -> void:
				var waited := _term_waits
				_term_waits = false
				if waited and started and game.steps_done() == at and term_announced:
					_announce_term()).call_deferred(), CONNECT_ONE_SHOT)
		return
	var last: int = game.steps_done() - 1
	_show_dialog("End of term", "", plate_for("term", "laurels", "sage"))
	_dialog.closed.connect(func() -> void: _ask_new_pledges.call_deferred())
	var tiles := Palette.hbox(32, "term_figures")
	if politics.last_verdict.size() == 3 and _election_held_at >= 0:
		# The government's verdict, as election night gave it ("Majority 4"), not the
		# player's own party's seats in red while the player carries on governing.
		tiles.add_child(_term_tile("The election, " + fmt.month_name(_election_held_at - 1), str(politics.last_verdict[1]),
			politics.last_verdict[2], str(politics.last_verdict[0])))
	var bills := 0
	var down := 0
	for c in game.changes():
		if dilemmas.any(func(d): return str(d["name"]) == str(c["lever"])):
			continue  # a question's answer is not a bill
		if c.get("passed", true) and not c.get("refused", false):
			bills += 1
		elif not c.get("refused", false):
			down += 1
	# A save keeps every change, so a loaded game counts the whole term too.
	tiles.add_child(_term_tile("Bills passed", "%d" % bills, Palette.INK))
	if down > 0:
		tiles.add_child(_term_tile("Voted down", "%d" % down, Palette.INK))
	_dialog.body.add_child(tiles)
	var grid := Palette.grid(4, 24, 4, "term_table")
	Palette.rule_rows(grid)
	for heading in ["", fmt.month_name(0), fmt.month_name(last), "Change"]:
		grid.add_child(_term_cell(heading, Palette.MUTED, heading != "", "caption"))
	for key in _headline_keys():
		var entry := _key_entry(key)
		var values := game.series(key.trim_prefix("-"))
		if entry.is_empty() or values.is_empty():
			continue
		var sign := -1.0 if key.begins_with("-") else 1.0
		var first: Variant = values[0] * sign
		var now: Variant = values[values.size() - 1] * sign
		if entry.get("type", "") == "int":
			first = int(first)
			now = int(now)
		var d := float(now) - float(first)
		# With the figure it stands beside, so a plain number's change has its places.
		var moved: String = fmt.change(entry, d, now)
		var better := _better(key)
		# As a verdict's word, set with its mark (Palette.verdict in `_term_cell`).
		var tone := "nothing" if moved == "no change" else Bar.verdict(better, d)
		# Nothing, in a column of figures, is a muted nought in the figure's own form.
		if moved == "no change":
			var unit: Dictionary = fmt.figure_unit(entry, now)
			moved = fmt.nought_in(entry, unit) if not unit.is_empty() else "0"
		grid.add_child(_term_cell(_key_label(key), Palette.INK, false))
		grid.add_child(_term_cell(fmt.value(entry, first, true, false), Palette.INK))
		grid.add_child(_term_cell(fmt.value(entry, now, true, false), Palette.INK))
		grid.add_child(_term_cell(moved, Palette.INK, true, "body", tone))
	_dialog.body.add_child(grid)
	_dialog.add_action("Carry on", _dialog.close, true).name = "carry_on"
	# Through leave_game, as the Menu's New game: the game goes on after its term, so
	# months not saved are asked about first (this button left them unasked).
	_dialog.add_action("New game", leave_game).name = "new_game"
	_add_load()


## Load on the dialog open, by the Menu's name for it, where there is a save.
func _add_load() -> void:
	if saves_held().is_empty():
		return
	_dialog.add_action("Load", func() -> void:
		_pledges_due = false  # another game's
		_dialog.close()
		load_game()).name = "load_save"


## Asks for a new term's pledges after an election won, once election night and the end of the term,
## where both come in one month, are put away.
func _ask_new_pledges() -> void:
	if _pledges_due and not _term_waits and started:
		_pledges_due = false
		offer_pledges(true)


## What a bill refused for want of political capital lacked: its cost less what the
## month's bills that passed left of the capital at the end of the month before (the shortfall
## the top bar and the popup gave before the month, "9.5 short"); 0 where that cannot be told.
## The bridge does not give the order the bills were paid in, so every bill of its month that
## passed counts.
func _shortfall(refused: Dictionary) -> float:
	var step := int(refused["step"])
	var values: PackedFloat64Array = game.series(_capital_row())
	if step < 1 or step - 1 >= values.size() or is_nan(values[step - 1]) or float(refused.get("cost", -1.0)) <= 0.0:
		return 0.0
	var left := values[step - 1]
	for c in game.changes():
		if int(c["step"]) == step and c.get("passed", true) and not c.get("refused", false) and float(c.get("cost", -1.0)) > 0.0:
			left -= float(c["cost"])
	return float(refused["cost"]) - left


## A figure under its name in small capitals, for the end of the term.
## `tone` is a colour, or a verdict's word (the election's), set with its mark.
func _term_tile(heading: String, figure: String, tone: Variant, tip := "") -> VBoxContainer:
	var tile := Palette.vbox(0)
	Focus.tip(tile, tip)
	tile.add_child(Palette.column_head(heading))  # a tile's head, in sentence case
	var label := Palette.label(figure)
	label.add_theme_font_override("font", Palette.display(500))
	# At the size a verdict is set everywhere (the kind "verdict"), so the
	# election's "Majority 4" reads here as on election night and at the head of Parliament.
	Palette.set_type(label, "verdict")
	if tone is String:
		Palette.verdict(label, tone)
	else:
		label.add_theme_color_override("font_color", tone)
	tile.add_child(label)
	return tile


## `verdict`, when given, is a verdict's word: the cell is set by Palette.verdict, its
## colour with its mark, after its alignment (the mark hangs in the column's gap).
func _term_cell(text: String, tone: Color, right := true, kind := "body", verdict := "") -> Label:
	var label := Palette.cell(text, tone, right, kind, 120)
	if verdict != "":
		Palette.verdict(label, verdict)
	return label


# ---------------------------------------------------------------------------- events

## True once the player's bloc is out of government.
func _player_lost() -> bool:
	var name := str(play.get("politics", {}).get("player", ""))
	# A vote on your leadership lost ends the game as an election lost does.
	return (name != "" and game.latest(name) == false) or game.latest("party_out") == true


## The player's party by its place in the list of blocs, from the scenario's
## [play.politics] `own_bloc` row; -1 where it names none (election night then takes the largest
## party that governed before).
func _own_bloc() -> int:
	var row := str(play.get("politics", {}).get("own_bloc", ""))
	var value: Variant = game.latest(row) if row != "" else null
	return int(value) if value is float or value is int else -1


## Election night. The results, and the end of the game if the player lost.
## A run of months ("3 months", "Year") arrives as one event, so an election in any
## of its months counts, not only one in its last.
func _announce_election() -> void:
	var settings: Dictionary = play.get("politics", {})
	if settings.is_empty():
		return
	var row := str(settings.get("election", ""))
	var held: bool = game.latest(row) == true
	if not held and row != "":
		var run: int = game.steps_done() - int(_report_from.get("step", game.steps_done() - 1))
		var series: PackedFloat64Array = game.series(row)
		for i in range(maxi(0, series.size() - run), series.size()):
			held = held or series[i] >= 0.5
	if not held:
		return
	lost = _player_lost()
	_election_held_at = game.steps_done()
	if lost:
		# No word of a save that may not exist ("Load a save from the menu" on a game
		# never saved, with Load disabled); the sheet carries the ways on.
		# "Out of office", as the centre and election night's verdict say it.
		strip.show_line("Out of office", true, 0.0)
		close_popup()  # opened again, a policy's card only shows its settings
	Sound.play("election")
	# The result drawn as Parliament draws the House, under one figure that is the
	# verdict.
	# "Election night" either way; the verdict on the sheet carries the outcome.
	# The plate is handed to election night, which sets it beside the verdicts (it
	# stood at the head of the sheet, and the panel reached for it there).
	# Wide where the window has the room, so that the whole night is seen without a scroll.
	var wide := size.x - 32.0 >= Palette.em(NIGHT_WIDTH)
	_show_dialog("Election night", "", null, NIGHT_WIDTH if wide else 720.0)
	var plate := plate_for("election_lost" if lost else "election", "vote", "brick" if lost else "blue")
	var since := _election_before(_election_held_at)
	_dialog.body.add_child(politics.election_night(game.cells, not lost, plate, _own_bloc(),
		_night_causes(since), fmt.month_name(maxi(since - 1, 0)), wide, _pledge_verdicts(), approval_moved(since)))
	# The election the pledges were made for (the 2017 game's, in its first months) is
	# not where they are judged, and asks for none anew.
	if not lost and _pledges_wanted and not _election_opens_pledges():
		# A new term, new pledges, once election night is put away.
		_pledges_due = true
		_dialog.closed.connect(func() -> void: _ask_new_pledges.call_deferred())
	# A lost election is not a dead end: a new game, and the save only where there is one.
	if lost:
		_dialog.add_action("New game", new_game, true).name = "new_game"
		_add_load()


## After a load, the last election as election night gave it, from the save (the
## bridge's `last_election`: the House after it and before it), for the end of the term: its
## month, and the verdict computed as that night computed it. An old save has none
## until its next election.
func _restore_election() -> void:
	_election_held_at = -1
	_forget_outlook()
	politics.last_verdict = []
	var held: Dictionary = game.last_election()
	if held.is_empty() or play.get("politics", {}).is_empty():
		return
	var kept: Dictionary = held.get("cells", {})
	var night: Control = politics.election_night(func(name: String) -> Dictionary: return kept.get(name, game.cells(name)), not lost, null, _own_bloc())
	night.free()
	_election_held_at = int(held["steps_done"])


## The flags under the centre: each situation in force with the month
## it began, each question waiting (press to answer), each answer given and in force.
func _flags() -> Array:
	var out := []
	for entry in situations:
		var row := str(entry["row"])
		if game.latest(row) != true:
			continue
		var text := str(entry.get("label", entry["name"]))
		var since := situation_onset(row)
		# One a year old is no news: its pennant says since when, and stands behind the rest. A
		# countdown to a date is never old.
		var standing: bool = since >= 0 and game.steps_done() - since > SITUATION_NEW and not play.get("web", {}).get("situation_dates", {}).has(str(entry["name"]))
		if standing:
			text += " since " + fmt.month_name(since).get_slice(" ", 1)
		out.append({"key": "situation_" + str(entry["name"]), "text": text, "standing": standing, "since": (" · since " + fmt.month_name(since)) if since >= 0 and not standing else "", "tone": "good" if _situation_good(entry) else "bad",
			"doc": str(entry.get("doc", "")), "name": str(entry["name"]), "row": row})
	var pending: Dictionary = game.pending()
	var waiting := unanswered_dilemmas()
	# The strip's order is situations, then questions waiting, then answers; an
	# answer with no end is shown in its first month only (the month's report keeps it).
	# The questions waiting first, the answers given last: a crowded strip kept the
	# situations and put the question that stops the months behind "+N"; the answers are the
	# player's own, not news, and stand apart at the end, the first to go behind "N more".
	var answers := []
	var asks := []
	for d in dilemmas:
		var name := str(d["name"])
		var label := str(d.get("label", name))
		var options: Array = d.get("options", [])
		if waiting.has(d):
			asks.append({"key": "dilemma_" + name, "text": "Decide: " + label, "tone": "ask", "doc": str(d.get("doc", ""))})
			continue
		var text := ""
		var chosen := 0
		var when := ""
		if pending.has(name):
			var k := int(pending[name])
			if k >= 1 and k <= options.size():
				chosen = k
				# The month it takes effect, by its name ("from next month" read as a warning).
				when = "from " + fmt.month_name(game.steps_done())
				text = answer_words(label, str(options[k - 1].get("label", "")), when)
		else:
			var choice: Variant = game.latest(name + "_choice")
			var age: Variant = game.latest(name + "_age")
			if choice != null and int(choice) >= 1 and int(choice) <= options.size() and age != null:
				var option: Dictionary = options[int(choice) - 1]
				chosen = int(choice)
				var months := int(option.get("months", 0))
				# The answer's month is the step `age` months before the last one run.
				var last := game.steps_done() - 1 - int(age) + months - 1
				if months == 0:
					if int(age) == 0:
						text = answer_words(label, str(option.get("label", "")))
				elif last >= game.steps_done() and int(age) < ANSWER_SHOWN:
					# In its first months only (an answer of two years kept its pennant for two
					# years, and six such pennants pushed good news under "8 more"). The report of its
					# month and its question's sheet keep it.
					when = "until " + fmt.month_name(last)
					text = answer_words(label, str(option.get("label", "")), when)
		if text != "":
			answers.append({"key": "dilemma_" + name, "text": text, "tone": "answer", "doc": str(d.get("doc", "")), "dilemma": name, "answer": chosen, "when": when})
	# What asks the player to act or warns of a deadline comes first and is never folded
	# (the strip keeps every pennant marked "urgent"): questions, the cabinet, the party. Then the
	# situations, bad before good, so good news folds first; the answers given last.
	var warnings := asks + _cabinet_flags() + _party_flags()
	for f in warnings:
		f["urgent"] = true
	var old := out.filter(func(f): return bool(f["standing"]))
	out = out.filter(func(f): return not bool(f["standing"]))
	var bad := out.filter(func(f): return str(f["tone"]) == "bad")
	var good := out.filter(func(f): return str(f["tone"]) != "bad")
	return warnings + bad + good + answers + old


## The months a situation is news: after them its pennant says the year it began and stands last.
const SITUATION_NEW := 12


## The months an answer given keeps its pennant on the strip, from the month it takes effect.
const ANSWER_SHOWN := 3


## An answer the player gave, in one form wherever it is named (the strip's pennant
## and its list, the month's report, the answered question's sheet): whose it is first, then the
## question, the answer and when it takes effect or ends: "Your decision on Steelworks to close:
## Subsidise it · from December 2025". ("Steelworks to close: Subsidise it · from next month"
## was read by three readers as the game deciding for them, or a default about to be applied.)
static func answer_words(question: String, answer: String, when := "") -> String:
	return "Your decision on %s: %s%s" % [question, answer, (" · " + when) if when != "" else ""]


## The dilemmas open now with no answer given for next month, in model order.
func unanswered_dilemmas() -> Array:
	var out := []
	if game == null or not started:
		return out
	var pending: Dictionary = game.pending()
	for d in dilemmas:
		var name := str(d["name"])
		if game.latest(name + "_open") == true and not pending.has(name):
			out.append(d)
	return out


## After a month, the question waiting is put at once only when the month's report did
## not open. When it did, the question waits behind Decide, its yellow pennant and the report's
## last line, so the player reads what the month did before deciding. (The sheet opened over the
## report in most months of a term, and hid it.)
## Nor over election night or another sheet the month opened. The 2017 game's supply
## question came in the month of the election and hid its result.
func _ask_after_month() -> void:
	if report.visible or (_is_up(_dialog)):
		return
	ask_dilemma()


## Puts the first dilemma waiting for an answer to the player, on a sheet with
## a button for each answer. Closing it leaves the question flagged on the board.
func ask_dilemma() -> void:
	var waiting := unanswered_dilemmas()
	if waiting.is_empty() or lost:  # no question is put to a government out of office
		return
	var d: Dictionary = waiting[0]
	var name := str(d["name"])
	if is_instance_valid(dilemma_dialog):
		if dilemma_dialog.visible and _dilemma_asked == name:
			return
		dilemma_dialog.queue_free()
	close_popup()
	_dilemma_asked = name
	var sheet := _new_sheet(str(d.get("label", name)), question_width(name))
	sheet.name = "dilemma_dialog"
	sheet.announce()  # a question put is read out
	dilemma_dialog = sheet
	sheet.body.add_child(_question_plate(name, "ochre"))
	# A scandal in the government names the minister it concerns, as the model drew them.
	var minister := scandal_minister(name)
	if minister == "":
		minister = event_ministers(name)
	if minister != "":
		sheet.add_text(minister).name = "minister"
	var options: Array = d.get("options", [])
	var labels := PackedStringArray()
	var docs := PackedStringArray()
	for option in options:
		labels.append(str(option.get("label", option["name"])))
		docs.append(str(option.get("doc", "")))
	# What each answer would do, in figures, worked out by the engine from the game as
	# it stands, beside the answer's own words; the buttons work before the figures come.
	# The deal in its four parts, its two gauges and the whips' count stand first on the
	# sheet of the final text and of the vote, in place of the question's words: they show it all.
	var deal: Control = _deal_view(_whip_count(3)) if _deal().get("questions", []).has(name) else null
	if deal != null:
		sheet.body.add_child(deal)
	elif str(d.get("doc", "")) != "":
		sheet.add_text(str(d["doc"]) + ".")
	question_figures_shown = []
	var figures := _figures_grid("question_figures", name, question_figures_shown)
	if figures != null:
		figures.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sheet.body.add_child(figures)
	# A vote on the Brexit deal: the whips' count, wing by wing, before the answers.
	if deal == null and _whips().get("questions", []).has(name):
		var whips := _whip_count(2)
		if whips != null:
			sheet.body.add_child(whips)
	answer_figures = AnswerFigures.new()
	answer_figures.setup(labels, docs, fmt, sheet.card_width() - 64.0, str(catalogue.get("capital", "")) != "")
	sheet.body.add_child(answer_figures)
	answer_figures.set_stated(_party_answers(name) + _event_answers(name, options.size()))
	answer_figures.awaiting(_answer_rows()[0].slice(0, 1))  # approval alone stands whatever
	answer_buttons = []
	for i in options.size():
		var answer := i + 1
		answer_buttons.append(sheet.add_action(labels[i], func() -> void: answer_dilemma(name, answer), false))
	# The answers as one even row of buttons across the sheet, each as wide as the others
	# (small at the left, they were missed under the figures).
	var widest := 0.0
	for button in answer_buttons:
		widest = maxf(widest, (button as Control).get_combined_minimum_size().x)
	for button in answer_buttons:
		(button as Control).custom_minimum_size.x = widest
		(button as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag := _answers_tag(name)
	if _answers_kept.get("tag", "") == tag:
		_show_answer_figures(_answers_kept)
	else:
		_ask_answers(name, tag)
	sheet.open()
	Sound.play("question")
	_update_input()


## Asks the engine for a look at a question's answers, once a tag. It runs a year, whatever other questions
## come in it (they wait unanswered, the same for every answer), and reads each figure in the month the
## answers have done their work on it (the engine's `Answers::month_of`): a year on for what lasts, the month
## it ends in for what does not. What voters think is read no later than the election, one that an
## answer calls too, for past it the approval is the new parliament's (it starts again from the vote), and what an answer costs in capital after its first month.
func _ask_answers(name: String, tag: String) -> void:
	if _look_asked == tag:
		return
	_look_asked = tag
	var until := {_capital_earned(): 1}
	var election := str(play.get("politics", {}).get("election", ""))
	if election != "":
		until[_approval_key().trim_prefix("-")] = election
		for key in board.keys_of("group"):
			until[str(board.nodes[key]["row"]).trim_prefix("-")] = election
	game.request_answers(name, AnswerFigures.MONTHS, until, tag)


## The row of the political capital a month earns, less what its answers cost.
func _capital_earned() -> String:
	return str(play.get("politics", {}).get("capital_earned", "capital_earned"))


## A question's sheet is wider than the other dialogs (its answers' words stand beside
## their figures), as wide on the screen as it may be up to 1040 px; asked and answered, it is one
## sheet in two states, the same width (docs/DESIGN.md, rule 18).
## A question with more than five columns of figures (the approval, the budget, the
## capital and the model's stated ones) is a column wider for each more, up to 24 px from the
## window's edges, so its answers' words keep their room.
func question_width(name := "") -> float:
	var screen := get_viewport_rect().size.x
	var width := clampf(screen - 2.0 * 160.0, 720.0, 1040.0)
	var more := maxi(FIXED_COLUMNS + _event_kinds(name).size() - 5, 0)
	if more == 0:
		return width
	return maxf(width, minf(width + more * _column_width(), screen - 2.0 * 24.0))


## The columns a question's sheet shows whatever it is (the approval, the budget and the
## capital), and the least room its answers' words keep.
const FIXED_COLUMNS := 3
const WORDS_LEAST := 200.0


## One column of figures on a question's sheet, with its gap.
func _column_width() -> float:
	return Palette.em(AnswerFigures.FIGURE_WIDTH) + AnswerFigures.GAP


## The kinds of figure the model states for a question of models/uk/events. Where the
## widest sheet has no room for them all, the economy's (ECONOMY_KINDS) give way, prices first.
func _event_kinds(name: String) -> Array:
	if game == null:
		return []
	var kinds := EVENT_KINDS.filter(func(kind): return game.latest("%s_%s_1" % [name, kind]) != null)
	# While the whips have no count, the board gives no majority for the deal and the sheet gives none.
	if game.latest(str(_whips().get("counted", ""))) == false:
		kinds.erase("majority")
	# A column that reads the same for every answer tells nothing of the choice (the partners' on a side whose
	# partners no answer moves, GDP in the end after no deal); how the vote would go and the odds stay as asked,
	# but odds of nought for every answer (a vote of confidence with a majority) give their room to a figure.
	kinds = kinds.filter(func(kind): return kind == "majority" or _event_kind_differs(name, kind) \
		or kind == "chance" and not is_zero_approx(float(game.latest("%s_chance_1" % name))))
	var room := get_viewport_rect().size.x - 2.0 * 24.0 - 64.0 - WORDS_LEAST
	var most := floori(room / _column_width()) - FIXED_COLUMNS
	# The deal's sheet has GDP in the end on its gauge, so prices leave the answers' words room.
	if _deal().get("questions", []).has(name):
		kinds.erase("prices")
	while kinds.size() > most and kinds.size() > 0 and ECONOMY_KINDS.has(kinds[-1]):
		kinds.pop_back()
	return kinds


## Whether two answers to the question have figures of this kind that read differently.
func _event_kind_differs(name: String, kind: String) -> bool:
	var first := ""
	for k in range(1, 10):
		var v: Variant = game.latest("%s_%s_%d" % [name, kind, k])
		if v == null:
			return false
		var said := _event_figure(kind, float(v))
		if k > 1 and said != first:
			return true
		first = said
	return false


## The kinds that say what an answer does to the economy in the end.
const ECONOMY_KINDS := ["gdp", "prices"]


## The question's plate, as high as Plate.height_for gives for the window (thinner in a
## short one, where its full height put the answers' figures under the fold); asked and answered alike.
func _question_plate(name: String, tone: String) -> Control:
	var plate := plate_for(name, "podium", tone)
	plate.custom_minimum_size.y = Plate.height_for(get_viewport_rect().size.y)
	return plate


## The figures on the question's sheet (null without one), its answers' buttons, and
## the last figures that came, kept for the sheet put again in the same month with the same
## changes waiting.
var answer_figures: Control
var answer_buttons: Array = []
var _answers_kept := {}
## The tag of the newest look asked for: it is asked once a tag, and a second reply is let go.
var _look_asked := ""


## The looks at a question's answers kept for the sheet put again are dropped when a
## game starts, loads or its model reloads: their tag (question, month, changes waiting) could
## match the new game's, and each game has its own seed, so the figures would be another game's.
func _forget_answer_looks() -> void:
	_answers_kept = {}
	_look_asked = ""
	_answer_parts = []
	_answer_parts_before = []
	_answer_costs = {}


## What a look at a question's answers is asked and known by: the question, the month
## and the changes waiting (a bill put while the question waits is in the figures).
## And the parameters set since the game began (`_params_set`, as the next month's
## look counts them): a look begun before a parameter changed measured another game. (The Brexit
## check forces a question by a parameter and sets it back; on a slow machine the sheet the month
## put was measured with the force still on, and the report then disagreed with its sheet.)
func _answers_tag(name: String) -> String:
	return "%s@%d:%s:%d" % [name, game.steps_done(), str(game.pending()), _params_set]


## The rows the figures may show ([row, label, entry, kind, tier, better]) and how many
## of the first are shown whatever (approval, the Budget balance and what the question is about); the rest are "In a year"'s,
## the board's statistics, groups and Budget lines (named as the money they are), of which the
## figures show the two the answers differ on most. The political capital is not among
## them; an answer that costs capital has a column of its own (`_answer_capital`).
func _answer_rows() -> Array:
	var first := []
	var seen := {}
	var approval := _approval_key()
	if approval != "" and not _key_entry(approval).is_empty():
		first.append([approval, _key_label(approval), _key_entry(approval), "indicator", 3, "high"])
		seen[approval] = true
	var year := _year_rows()
	if not year.is_empty() and str(year[0][6] if year[0].size() > 6 else "") == "indicator:budget_balance":
		first.append(year[0])
		seen[str(year[0][0])] = true
	# The statistic the question is about ([play.events] `about`): the winter crisis in the NHS showed growth.
	var about := str(play.get("events", {}).get("about", {}).get(_dilemma_asked, ""))
	for r in year:
		if about != "" and str(r[0]).trim_prefix("-") == about:
			first.append(r)
			seen[str(r[0])] = true
	var rest := []
	for r in year:
		if seen.has(str(r[0])) or seen.has(str(r[0]).trim_prefix("-")):
			continue
		# The deck's own figures on the board (the months to exit day, the whips' count)
		# are stated by its questions as they stand after the answer; a year's change beside them
		# would say the same thing twice, in other figures.
		if str(r[0]).begins_with(EVENTS):
			continue
		# A rate set in steps of a quarter ([play.events] `stepped`) moves a whole step for a hair's breadth: a ban on
		# cladding was said to raise Bank Rate by 0.25 pts.
		if play.get("events", {}).get("stepped", []).has(str(r[0])):
			continue
		var item: Array = r.duplicate()
		if str(item[3]) == "budget":
			item[1] = fmt.money_name(item[2], str(item[1]))
		rest.append(item)
	return [first, first.size(), rest]


## The figures of an "answers" event on the question's sheet, when they are its own.
func _show_answer_figures(event: Dictionary) -> void:
	var came := str(event.get("tag", ""))
	var newest := came == _look_asked
	if newest:
		_look_asked = ""  # it is here: the same look may be asked for again
	var tag := _answers_tag(_dilemma_asked)
	if came == tag:
		_answers_kept = event  # for the sheet put again too, when it was shut as this came
	if not is_instance_valid(answer_figures) or not answer_figures.measuring:
		return
	# The newest look came, but a parameter or a change waiting moved on while it ran and
	# the sheet still waits: it measured another game, so it is asked for again. (The sheet waited for good.)
	if came != tag:
		if newest and unanswered_dilemmas().any(func(d: Dictionary) -> bool: return str(d["name"]) == _dilemma_asked):
			_ask_answers(_dilemma_asked, tag)
		return
	if str(event.get("error", "")) != "" or int(event.get("months", 0)) <= 0:
		answer_figures.visible = false  # nothing to show: it failed
	else:
		var parts := _answer_rows()
		_answer_capital()
		answer_figures.fill(event["rows"], event["none"], event["at"], parts[0] + parts[2], int(parts[1]), latest_value)
		for i in answer_buttons.size():
			var button: Button = answer_buttons[i]
			if is_instance_valid(button):
				button.accessibility_description = Focus.plain(answer_figures.said_of(i))
				# An answer that costs more political capital than there is cannot be given.
				# (The engine would take it and stop the capital at nought, the rest unpaid.)
				var short: Array = answer_figures.short
				button.disabled = i < short.size() and bool(short[i])
	if is_instance_valid(dilemma_dialog):
		dilemma_dialog.relayout()


## Each answer's change in the political capital the first month earns (the model's
## `capital_earned`, or the row [play.politics] `capital_earned` names), handed to the figures with the capital there is to spend (the bills waiting paid). The
## capital itself is not used: it stops at its most, which would hide a cost.
func _answer_capital() -> void:
	var row := _capital_earned()
	var capital := str(catalogue.get("capital", ""))
	var have: Variant = game.latest(_capital_row()) if capital != "" else null
	# A leadership challenge's answers cost what the model states, the price of
	# buying off the rebels alone: the month's own move in what is earned, the same whatever the
	# answer, read as part of the answer's cost ("−17" against the 15 the report then named).
	if _dilemma_asked == Party.QUESTION and not _party.is_empty() and have != null:
		answer_figures.set_capital([0.0, 0.0, -float(_party["buy_capital"])], float(have) - _spending())
		return
	var values: Variant = _answers_kept.get("rows", {}).get(row)
	if have == null or not values is Array:
		answer_figures.set_capital([], 0.0)
		return
	# Each answer's own part, against the first month with no answer.
	var path := float(_answers_kept["none"][row])
	answer_figures.set_capital(values.map(func(v): return float(v) - path), float(have) - _spending())


## The title of the question on screen, or "" when none is.
func dilemma_title() -> String:
	if _is_up(dilemma_dialog):
		return str(dilemma_dialog.title)
	return ""


## Answers dilemma `name` with its answer number `answer` (from 1), for next
## month, then asks the next dilemma waiting, if any.
func answer_dilemma(name: String, answer: int) -> void:
	_keep_answer_part(name, answer)  # before the answer joins the changes waiting
	var refused := game.set_lever(name, answer)
	if refused != "":
		_answer_parts = _answer_parts_before
		_answer_costs.erase([name, game.steps_done()])
		_show_message("[b]The answer was not taken[/b]: " + refused, true)
	else:
		_report_answered(name, answer)
	if is_instance_valid(dilemma_dialog):
		dilemma_dialog.close()
	_refresh()
	ask_dilemma()


## Whether a situation is good for the player: the model's word for it, or, where [play.web]
## `situation_pledges` names a pledge for it, that the player made that pledge ("Net migration
## falling" with the pledge to bring it down).
func _situation_good(entry: Dictionary) -> bool:
	if str(entry["situation"]) == "good":
		return true
	var row := str(play.get("web", {}).get("situation_pledges", {}).get(str(entry["name"]), ""))
	return row != "" and game.latest("pledge_%s_taken" % row) == true


## The step a situation that is on now last came on, from the history; -1 if unknown.
func situation_onset(row: String) -> int:
	var values: PackedFloat64Array = game.series(row)
	var steps: PackedInt64Array = game.history_steps()
	if values.is_empty() or values.size() != steps.size():
		return -1
	var i := values.size() - 1
	while i > 0 and values[i - 1] >= 0.5:
		i -= 1
	return int(steps[i])


## Which situations are on now. What began or ended is told once,
## in the month's report.
func _note_situations() -> void:
	for entry in situations:
		_situations_on[str(entry["name"])] = game.latest(str(entry["row"])) == true
	# A new game's switch is known once its first month is in: the search follows it.
	if _world_on() != _index_world:
		_build_index()


## Whether the world's shocks are on in this game ([play.world] `row`; false before
## the first month is in).
func _world_on() -> bool:
	var world: Dictionary = play.get("world", {})
	return world.has("row") and game.latest(str(world["row"])) == true


## Where the board stood before the months a report will cover. And
## how many months were asked for (`asked`), so a run cut short says so.
func _snapshot_for_report(asked := 1) -> void:
	var values := {}
	for key in Array(board.keys_of("indicator")) + Array(board.keys_of("group")):
		values[key] = latest_value(str(board.nodes[key]["row"]))
	# Where each lever stood, so a bill that passed can be told as an
	# introduction or a repeal.
	var levers := {}
	for lever in board_levers():
		levers[lever] = game.latest(lever)
	for key in board.available:
		for lever in board.available[key]["levers"]:
			levers[lever] = game.latest(lever)
	_report_from = {"step": game.steps_done(), "changes": game.changes().size(), "values": values,
		"situations": _situations_on.duplicate(), "levers": levers, "asked": asked, "pledges": _pledges_now(), "cabinet": _cabinet.duplicate(true),
		"party": _party.duplicate(true), "support": game.latest(str(play.get("politics", {}).get("support", ""))) if str(play.get("politics", {}).get("support", "")) != "" else null, "urgent": _flags().filter(func(f): return bool(f.get("urgent", false))).map(func(f): return str(f["key"]))}


## The month's report: the bills put to the Commons, the figures that moved
## most against their own usual movement, the situations that began or ended.
func _build_report() -> void:
	var from: Dictionary = _report_from
	_report_from = {}
	var months := game.steps_done() - int(from["step"])
	if months <= 0:
		return
	var put := _bills_and_answers(from)
	var bills: Array = put[0]
	# With what the answers of earlier months did, in the month their sheets gave it for: that month's report did
	# not open when it had nothing else to tell, and no other told it.
	var decisions := _with_answer_parts(put[1], int(from["step"]))
	var due: bool = decisions.size() > put[1].size()
	if int(from["step"]) == 0 and bills.is_empty() and decisions.is_empty():
		return  # the base month: nothing before it to compare with, and nothing put forward
	var moves := _figures_moved(from, months)
	var sits := _situation_turns(from["situations"])
	sits.append_array(_referendum_lines(months))
	var elections := _election_line(months)
	var last := game.steps_done() - 1
	# A title names its months in full ("July 2025 to November 2025").
	var heading := fmt.month_name(last) if months == 1 else "%s to %s" % [fmt.month_name(int(from["step"])), fmt.month_name(last)]
	var stopped := _stopped_by(months)
	# A run cut short says so in its kicker ("5 of 12 months") and puts what stopped it
	# first ("Awaiting your decision"); only a question stops a run (the bridge runs every month
	# asked for unless a question waits or the simulation fails, which says so on the strip).
	var asked := int(from.get("asked", months))
	var cut := "%d of %d months" % [months, asked] if months < asked else ""
	var pledged := _pledge_turns(from.get("pledges", {}))
	var cabinet_news := _cabinet_turns(from.get("cabinet", {}), int(from["changes"]))
	var party_news := _party_turns(from.get("party", {}), int(from["changes"]), int(from["step"]))
	var top := most_affected(moves)
	var known := _known_causes(moves, top, months)
	var others := not (known.is_empty() and bills.is_empty() and sits.is_empty() and pledged.is_empty() and elections.is_empty() and stopped.is_empty()
			and not cabinet_news.any(func(line): return line.get("news", false))
			and not party_news.any(func(line): return line.get("news", false)))
	var told := others or not decisions.is_empty()
	# Next month runs on through quiet months (run_on); the report waits for the last. An
	# answer taking effect does not stop it, as its sheet stated what it does, unless chance decided
	# how it went ("Seat lost: 40% chance"); the report of the run names it.
	if _run_going and not (others or due or decisions.any(func(line): return line.get("chance", false))) and _may_run_on(from, months):
		from["asked"] = months + 1
		from["ran_on"] = true
		_report_from = from
		_running_on = true
		game.advance(1)
		_set_controls(true)
		return
	_run_going = false
	months_run_on = months
	# By importance, top down: the election and approval (the goal), then what the player
	# did and what came of it, then the rest. Political capital stood second and pushed approval
	# under the fold at 1366x768.
	var sections := [["Election", elections], ["Approval", _approval_turns(int(from["step"]))], ["Bills", bills],
		["Your decisions", decisions], ["Your pledges", pledged], ["Party", party_news], ["Cabinet", cabinet_news],
		["Situations", sits], ["Political capital", _capital_account(from)], ["Most affected", _with_causes(top, known)], ["Awaiting your decision", stopped]]
	if cut != "" and not stopped.is_empty():
		sections.pop_back()
		sections.push_front(["Awaiting your decision", stopped])
	# A month whose vote on your leadership was lost leads with it.
	if bool(_party.get("out", false)) and not party_news.is_empty():
		sections.erase(sections.filter(func(x): return str(x[0]) == "Party")[0])
		sections.push_front(["Leadership lost", party_news])
	report.set_report(heading, sections, months > 1, cut)
	_report_args = [heading, sections, months > 1, cut]  # for an answer given while it shows
	# A month in which a bill took effect: what the bills did to each figure that
	# moved most comes from the bridge (the month run again without them, on a thread), and is
	# set beside its figure when it arrives, perhaps already.
	_doing = {}
	bills_doing = {}
	# A run of several months too: the bridge runs the months again without the bills
	# that took effect in them, from the game as it stood before the run.
	if _took_effect(int(from["changes"])):
		_doing = {"steps_done": game.steps_done(), "heading": heading, "sections": sections, "moved": top, "span": months > 1, "cut": cut}
		_show_bills_doing(_without_bills)
	# The report opens only when the months have something to tell; an ordinary
	# month is one line under the date.
	var said := top.slice(0, 2).map(func(m): return str(m["text"]).replace("  ", " "))
	var news := "%s: %s" % [heading, ", ".join(said) if not said.is_empty() else "a quiet month"]
	# A run of quiet months stopped short of news (a year, the election's month, the player's
	# own move) is told in one report too.
	if told or from.get("ran_on", false):
		# The month's news goes on the line once the report is closed (the line was
		# empty after a month whose report opened): `_month_news` waits for it.
		_month_news = news
		# A month that ends on election night, or with your leadership lost: its report opens once
		# that sheet is put away.
		if _is_up(_dialog) and (_election_held_at == game.steps_done() or bool(_party.get("out", false))):
			_dialog.closed.connect(func() -> void: report.reopen(), CONNECT_ONE_SHOT)
		else:
			report.reopen()
		# A bill voted down or refused sounds a notice (the report's own lines say which).
		var setback: bool = bills.any(func(b): return str(b["text"]).contains(": voted down") or str(b["text"]).contains(": refused"))
		Sound.play("notice" if setback else "month")
	else:
		_month_news = ""
		Sound.play("month")
		# Until the next month or a click.
		strip.show_line(news, false, 0.0, true)


## The report's lines for the bills and the answers of the months since `from`: [bills, answers].
func _bills_and_answers(from: Dictionary) -> Array:
	var bills := []
	var decisions := []
	var changes := game.changes()
	for i in range(int(from["changes"]), changes.size()):
		var c: Dictionary = changes[i]
		var lever := str(c["lever"])
		var key := board.holds(lever)
		var passed: bool = c.get("passed", true)
		if key == "" and passed:
			# An answer to a question, told among the decisions: the question and the answer in two
			# columns, as the pennant and the answered question's sheet name them; the line opens that sheet.
			var said := _answer_names(lever, int(c["value"]))
			if not said.is_empty():
				decisions.append(_report_line(said[0], said[1], "plain", "answer:%s:%d" % [lever, int(c["value"])], ": "))
				# Under it, what the answer did to the figures its sheet stated, as the model has them.
				decisions.append_array(_event_outcomes(lever, int(c["value"]), int(c["step"])))
			continue
		var was: Variant = from.get("levers", {}).get(lever, game.latest(lever)) if passed else game.latest(lever)
		var what := _bill_words(lever, c["value"], was, passed and not c.get("refused", false))
		# A line opens the policy's popup while it is on the board, else its area's list.
		if not board.nodes.has(key):
			key = "add:" + key if key != "" and board.available.has(key) else ""
		# Each line also as the report sets it, in two columns: its name, and what
		# became of it (`text` is the same words in one piece, as the checks read them).
		if c.get("refused", false):
			# What it lacked, as the popup and the top bar said it before the month.
			var lack := _shortfall(c)
			bills.append(_report_line(what, ("refused, " + Format.short(lack)) if lack > 0.0 else "refused, it needed " + Format.capital(float(c["cost"])), "notice", key, ": "))
		elif not passed:
			bills.append(_report_line(what, "voted down, " + Format.vote(int(c["votes_for"]), int(c["seats"]) - int(c["votes_for"])), "notice", key, ": "))
		elif what.contains(" introduced"):
			bills.append(_report_line(what.get_slice(" introduced", 0), "introduced" + what.get_slice(" introduced", 1), "good", key))
		# One outcome, one colour: a bill that passed is good news however it is worded
		# ("introduced at £600 a car" was green, "passed" beside it in ink).
		elif what.ends_with(" repealed"):
			bills.append(_report_line(what.trim_suffix(" repealed"), "repealed", "good", key))
		else:
			bills.append(_report_line(what, "passed", "good", key, ": "))
		# What the bill cost, under what became of it: its price if it passed, nought if it
		# was voted down or refused (the engine spends capital only on a bill that passes:
		# crates/core/src/sim.rs, `passes`).
		if c.get("cost") != null and float(c["cost"]) >= 0.0:
			bills[-1]["price"] = _spent_on(c)
		# Your own MPs who voted against it, a figure after what became of it.
		if int(c.get("rebels", 0)) > 0 and not c.get("refused", false):
			var against := " · " + Format.number_of(int(c["rebels"]), "rebel")
			bills[-1]["figure"] = str(bills[-1]["figure"]) + against
			bills[-1]["text"] = str(bills[-1]["text"]) + against
	return [bills, decisions]


## A question's name and its answer `k` in words, or nothing where it has no such answer.
func _answer_names(name: String, k: int) -> PackedStringArray:
	for d in dilemmas:
		var options: Array = d.get("options", [])
		if str(d["name"]) == name and k >= 1 and k <= options.size():
			return PackedStringArray([str(d.get("label", name)), str(options[k - 1].get("label", ""))])
	return PackedStringArray()


## The figures that moved since `from`, `months` ago, the most unusual move first: [how unusual,
## the report's line].
func _figures_moved(from: Dictionary, months: int) -> Array:
	var moves := []
	var values: Dictionary = from["values"]
	# Backing for the government before and after a change of government are not one
	# figure moving: those rows are left out of "Most affected".
	# A group's row counts the partners' voters too: when Labour won a majority of its own, every group's
	# approval fell some 12 points in the report, where the party's fell 1.5.
	var new_government := government_changed_since(int(from["step"]))
	var new_parties := government_changed_since(int(from["step"]), true)
	var own_row := str(play.get("politics", {}).get("own", ""))
	var support_row := str(play.get("politics", {}).get("support", ""))
	for key in values:
		var node: Dictionary = board.nodes.get(key, {})
		var before: Variant = values[key]
		var now: Variant = latest_value(str(node.get("row", ""))) if not node.is_empty() else null
		if before == null or now == null or typeof(now) == TYPE_BOOL:
			continue
		if (new_government if str(node["row"]) == own_row else new_parties) and backs_government(str(node["row"])):
			continue
		# The deck's own figures (the months to exit day, the whips' count) are told by
		# its questions' lines and the exit clock; a month's count down is not news.
		if str(node["row"]).begins_with(EVENTS):
			continue
		var entry: Dictionary = entries.get(node["name"], {})
		# A count that runs on "since May 2017" grows every month; its growing is not news.
		if str(entry.get("per", "")).begins_with("since"):
			continue
		var d := float(now) - float(before)
		var shown: String = fmt.change(entry, d)
		if shown == "no change":
			continue
		# How unusual the move is: against the row's own mean monthly move before these months
		# (over as many months as there are), and never less than a small floor.
		var usual := _usual_move(str(node["row"]), months)
		var course := _course(str(node["row"]), months)
		var least := 0.0005 if fmt.is_rate(entry) else absf(float(before)) * 0.001
		# A group's approval is weighed by how far it moved apart from the whole country's,
		# against how far it usually does: four groups at −0.65 pts beside approval's −0.66 filled
		# "Most affected" and the quiet month's line, and said nothing the centre did not.
		var apart := d
		if node["kind"] == "group" and support_row != "" and game.latest(support_row) != null and from.get("support") != null:
			apart = d - (float(game.latest(support_row)) - float(from["support"]))
			usual = _usual_move(str(node["row"]), months, support_row)
			course = _course(str(node["row"]), months, support_row)
		var score := absf(apart) / maxf(maxf(usual * sqrt(float(months)), course), maxf(least, 1e-12))
		var better := str(node.get("better", ""))
		var tone := "plain" if better == "" else ("good" if (d > 0.0) == (better == "high") else "bad")
		# A group's backing of the government: "approval", or in a coalition "coalition
		# approval" (PoliticsPanel.approval_words).
		var label := str(node["label"]) + (": " + _backing_words() if node["kind"] == "group" else "")
		# The figure's own sign says which way (an arrow before it said it twice).
		var line := _report_line(label, shown, tone, key, "  ")
		line["row"] = str(node["row"])  # for what the month's bills did to it
		line["entry"] = str(node["name"])
		moves.append([score, line])
	moves.sort_custom(func(a, b): return a[0] > b[0])
	return moves


## The situations that began or ended since those of `was_on` were on.
func _situation_turns(was_on: Dictionary) -> Array:
	var sits := []
	for entry in situations:
		var name := str(entry["name"])
		var now: bool = _situations_on.get(name, false)
		if now == bool(was_on.get(name, false)):
			continue
		# A bad situation ending is good news, in the good colour, and a good one ending
		# the bad ("Recession is over" was in ink while "Recession began" was red).
		# One that waited for a date is neither: exit day comes with a deal or with none.
		var good := _situation_good(entry)
		var dated: bool = not now and play.get("web", {}).get("situation_dates", {}).has(name)
		sits.append(_report_line(str(entry.get("label", name)), "began" if now else "is over",
			"plain" if dated else ("good" if good == now else "bad"), "situation:" + name))
	return sits


## The report's line for an election in the last `months`, which opens Parliament.
func _election_line(months: int) -> Array:
	var settings: Dictionary = play.get("politics", {})
	var held: PackedFloat64Array = game.series(str(settings.get("election", ""))) if str(settings.get("election", "")) != "" else PackedFloat64Array()
	for i in range(maxi(0, held.size() - months), held.size()):
		if held[i] >= 0.5:
			return [{"text": "The general election: the results", "tone": "plain", "key": "election"}]
	return []


## The questions that wait, each a line that opens it. A run of months stopped short by one ends
## with it, in the waiting colour: the report of five months asked for as a year said nothing of why.
func _stopped_by(months: int) -> Array:
	if lost:
		return []
	var stopped := []
	var waiting := unanswered_dilemmas()
	# A scandal that struck the player's government in a single month is named too, as a
	# question waiting (the model's scandals are the questions named "scandal_..."); an opposition
	# party's is a situation, and "began" under Situations.
	if months == 1:
		waiting = waiting.filter(func(d): return str(d["name"]).begins_with("scandal_"))
	# Each of them (a leadership challenge put beside another question was left out).
	for d in waiting:
		stopped.append({"text": "Decide: " + str(d.get("label", d["name"])), "tone": "ask", "key": "question", "dilemma": str(d["name"])})
	return stopped


## The last report's heading, sections, span and cut, as set_report was given them.
var _report_args := []


## A question answered while the report of the run it stopped still names it: the
## report agrees with the strip at once. The line "Decide: Steelworks to close" under "Awaiting your
## decision" becomes the answer given, in place and in answer_words' form ("Your decision on
## Steelworks to close: Subsidise it · from December 2025"), and opens the answered sheet; the
## heading still says why the run was short. (Two cold readers read the stale "Decide:" beside
## the strip's answer as the game choosing for them.)
func _report_answered(name: String, answer: int) -> void:
	if _report_args.is_empty() or not report.has_report():
		return
	var changed := false
	for section in _report_args[1]:
		for line in section[1]:
			if line is Dictionary and str(line.get("dilemma", "")) == name and str(line.get("tone", "")) == "ask":
				var said := _answer_names(name, answer)
				if not said.is_empty():
					line["text"] = answer_words(said[0], said[1], "from " + fmt.month_name(game.steps_done()))
					line["tone"] = "plain"
					line["key"] = "answer:%s:%d" % [name, answer]
					changed = true
	if changed:
		report.set_report(_report_args[0], _report_args[1], _report_args[2], _report_args[3])
		if report.visible:
			report.reset_size()
		if not _doing.is_empty():
			_show_bills_doing(_without_bills)


## The answers given and what each one's sheet said of its own part, each figure to be shown by the report
## of the month the sheet read it in: {name, answer, at (steps done at the last of them), rows (each with its
## own `at`)}. Several may wait for one month.
## And the political capital each answer cost by its sheet, by [question, step], where the model has no row of it.
var _answer_costs := {}
var _answer_parts := []
var _answer_parts_before := []


func _keep_answer_part(name: String, answer: int) -> void:
	_answer_parts_before = _answer_parts
	_answer_parts = _answer_parts.filter(func(part): return game.steps_done() < int(part["at"]) and str(part["name"]) != name)
	if not is_instance_valid(answer_figures) or answer_figures.measuring \
			or str(_answers_kept.get("tag", "")) != _answers_tag(name) or answer_figures.paths.is_empty():
		return
	if not name.begins_with(EVENTS) and name != Party.QUESTION:
		_answer_costs[[name, game.steps_done()]] = answer_figures.capital_of(answer)
	_answer_parts.append({"name": name, "answer": answer, "at": game.steps_done() + answer_figures.reach(),
		"rows": answer_figures.paths.duplicate(true), "step": game.steps_done(), "changes": game.changes().size()})


## The answers' lines with, under each answer whose sheet read a figure in this month, its own
## part (the answer's line is added when it was given in an earlier report).
func _with_answer_parts(decisions: Array, since: int) -> Array:
	for part in _answer_parts:
		decisions = _with_answer_part(decisions, part, since)
	return decisions


func _with_answer_part(decisions: Array, given: Dictionary, since: int) -> Array:
	var part := answer_part_lines(given, since)
	if part.is_empty():
		return decisions
	var key := str(part[0]["key"])
	# A chance gone wrong is told once, over what it did, when the answer's own
	# month is the sheet's.
	var told := part.filter(func(l): return str(l["text"]).contains(": ")).map(func(l): return str(l["text"]))
	decisions = decisions.filter(func(l): return not (str(l.get("key", "")) == key and told.has(str(l.get("text", "")))))
	var at := -1
	for i in decisions.size():
		if str(decisions[i].get("key", "")) == key:
			at = i
	if at < 0:
		var said := _answer_names(str(given["name"]), int(given["answer"]))
		if not said.is_empty():
			decisions.append(_report_line(said[0], said[1], "plain", key, ": "))
		at = decisions.size() - 1
	var out := decisions.slice(0, at + 1)
	out.append_array(part)
	out.append_array(decisions.slice(at + 1))
	return out


## The report's lines for an answer's own part, each figure once the month its sheet read it in
## has run: the sheet's own figures, in its unit ("Budget balance  −£2.24bn"); none for a
## part too small to show. The game's figures less where they would be with no answer are the same
## when nothing else was done; with a bill or another answer since, those would be counted in.
## A look ahead never lets a chance go wrong, so the sheet showed the answer when it works.
## When it went wrong in play, under a line of its own ("It backfired  33% chance") stands what going
## wrong did, the rest of the move, unless something else was done since; the line is told with the first of the
## figures, and again only with that rest. A run of several months tells them too
## when their months are among it (`since`: the months run before it), without that rest, which only
## the month itself shows.
func answer_part_lines(given: Dictionary, since: int) -> Array:
	var out := []
	var done := game.steps_done()
	var step := int(given["step"])
	var rows: Dictionary = given["rows"]
	var due := rows.keys().filter(func(row): return step + int(rows[row]["at"]) > since and step + int(rows[row]["at"]) <= done)
	if due.is_empty():
		return out
	var name := str(given["name"])
	var answer := int(given["answer"])
	var key := "answer:%s:%d" % [name, answer]
	var went := _went_wrong(name, step)
	var others := _others_since(name, int(given["changes"]))
	var first: bool = due.any(func(row): return rows.values().all(func(r): return int(r["at"]) >= int(rows[row]["at"])))
	var wrong := []
	for row in due:
		var r: Dictionary = rows[row]
		var v: Variant = latest_value(str(row))
		if v == null:
			continue
		var d: Array = r["d"]
		var x := float(d[answer - 1])
		if not went.is_empty() and not others and step + int(r["at"]) == done:
			var rest := float(v) - float(r["path"]) - x
			var lost_said: String = AnswerFigures.say(fmt, r["entry"], [rest], r["base"], float(r["top"]))[0]
			if lost_said != "":
				var lost_tone := Bar.verdict(str(r["better"]), rest)
				wrong.append(_under_line(str(r["label"]), lost_said, lost_tone if lost_tone in ["good", "bad"] else "plain", key, "  "))
		var said: String = AnswerFigures.say(fmt, r["entry"], [x], r["base"], float(r["top"]))[0]
		if said == "":
			continue
		var tone := Bar.verdict(str(r["better"]), x)
		out.append(_under_line(str(r["label"]), said, tone if tone in ["good", "bad"] else "plain", key, "  "))
	if not went.is_empty() and (first or not wrong.is_empty()):
		out.append(_under_line(str(went["words"]), str(went["chance"]), "bad", key, ": "))
		out.append_array(wrong)
	return out


## Whether the chance an answer given for step `step` ran went wrong, as the
## model has it (`<question>_lost`): {words ("It backfired"), chance ("33% chance")}, else {}.
func _went_wrong(name: String, step: int) -> Dictionary:
	var words: Array = play.get("events", {}).get("outcomes", {}).get(name, [])
	if step < 0 or words.size() != 2:
		return {}
	var lost: PackedFloat64Array = game.series(name + "_lost")
	var chance: PackedFloat64Array = game.series(name + "_chance_done")
	if step >= lost.size() or step >= chance.size() or is_nan(lost[step]) or lost[step] < 0.5:
		return {}
	return {"words": str(words[1]), "chance": Format.whole_percent(chance[step]) + " chance"}


## The month's news for the line, kept while the month's report is open ("" for none).
var _month_news := ""


## The report closed: the month's news on the line, unless the line has something else.
func _report_shut() -> void:
	if report.visible or _month_news == "":
		return
	var news := _month_news
	_month_news = ""
	if not strip.line_visible():
		strip.show_line(news, false, 0.0, true)


## The report waiting for what its month's bills did (steps done, heading, sections,
## the moved lines; and whether it is of several months), and the bridge's last
## "without_bills" event, whichever comes first.
var _doing := {}
var _without_bills := {}
## For the checks: each moved line's label and the words for its bills' part.
var bills_doing := {}


## Whether anything but the answer to question `name` took effect since the `from`-th change.
func _others_since(name: String, from: int) -> bool:
	return game.changes().slice(from).any(func(c): return str(c["lever"]) != name and c.get("passed", true) and not c.get("refused", false))


## Whether a bill put since the `from`-th change took effect (a question's answer
## is not a bill).
func _took_effect(from: int) -> bool:
	var changes := game.changes()
	for i in range(from, changes.size()):
		var c: Dictionary = changes[i]
		if c.get("passed", true) and not c.get("refused", false) and not dilemmas.any(func(d): return str(d["name"]) == str(c["lever"])):
			return true
	return false


## Beside each figure that moved most, the part of its move that is the bills'
## doing (of the month, or of the months of a longer run): the figure now less the
## figure the months give without them ("from your bills +2.10
## pts"); nothing for a line whose part rounds to nothing.
func _show_bills_doing(event: Dictionary) -> void:
	if event.is_empty() or _doing.is_empty():
		return
	var at := int(_doing["steps_done"])
	if int(event.get("steps_done", -1)) != at or game.steps_done() != at or report.title != str(_doing["heading"]):
		return
	var rows: Dictionary = event.get("rows", {})
	for item in _doing["moved"]:
		var row := str(item["row"])
		var without: Variant = _negated(row, rows.get(row.trim_prefix("-")))
		var now: Variant = latest_value(row)
		if without == null or now == null or typeof(now) == TYPE_BOOL:
			continue
		var said: String = fmt.change(entries.get(str(item["entry"]), {}), float(now) - float(without))
		if said != "no change" and _bills_moved(float(now), float(without)):
			item["aside"] = "from your bills " + said  # "your bills" alone read as bills to pay
			bills_doing[str(item["name"])] = item["aside"]
	report.set_report(str(_doing["heading"]), _doing["sections"], bool(_doing.get("span", false)), str(_doing.get("cut", "")))
	if report.visible:
		report.reset_size()
	_doing = {}


## Whether the bills moved a figure: the months are run twice, so one that no bill touches may
## differ by its last digits ("Emissions, from your bills +0.469", in tonnes).
static func _bills_moved(now: float, without: float) -> bool:
	return absf(now - without) > 1e-6 * absf(now)


## What a bill put to the Commons spent of the political capital: its cost if it
## passed, nothing if it was voted down or refused, to the tenth shown.
static func _spent_on(c: Dictionary) -> float:
	if not c.get("passed", true) or c.get("refused", false) or c.get("cost") == null:
		return 0.0
	return snappedf(maxf(float(c["cost"]), 0.0), 0.1)


## The political capital's account for the months from step `first` to the last run:
## [what it stood at before them, as the top bar showed it (null before the first month), what was
## earned, what the bills spent, what it stands at now], each to the tenth the top bar shows, so
## they add up as shown. What was earned is the figure now less the figure before plus what the
## bills spent (the model clamps the capital at its most, so it is what was kept); a bill spends
## only if it passes (crates/core/src/sim.rs, `passes`). [] for a model without capital.
func _capital_ledger(first: int) -> Array:
	var name := str(catalogue.get("capital", ""))
	if name == "" or game == null:
		return []
	var values: PackedFloat64Array = game.series(_capital_row())
	var last := game.steps_done() - 1
	if values.size() <= last or last < first or first < 1 or is_nan(values[first - 1]) or is_nan(values[last]):
		return []
	var spent := 0.0
	for c in game.changes():
		if int(c["step"]) >= first and int(c["step"]) <= last:
			spent += _spent_on(c)
	var was := snappedf(values[first - 1], 0.1)
	var now := snappedf(values[last], 0.1)
	return [was, snappedf(now - was + spent, 0.1), snappedf(spent, 0.1), now]


## The ledger's middle in words, as the report and the capital's card say it: "Earned
## +6.7, bills −31.6" (either part alone when the other is nought).
static func _earned_words(earned: float, spent: float, base := 0.0, answer := 0.0, slowed := 0.0) -> String:
	var parts := PackedStringArray()
	# A month that took more than it gave "lost 5.6" ("earned −5.6" read as a slip).
	if not Format.is_nought(Format.signed(earned, 1)):
		parts.append("lost %.1f" % -earned if earned < 0.0 else "earned " + Format.signed(earned, 1))
	# The part of it your base added or took, beside it: "earned +4.9 (your core constituency −0.5)";
	# pass 2: and what an answer to a question cost, as its sheet said it ("your decision −15.0").
	var of_it := PackedStringArray()
	if not Format.is_nought(Format.signed(answer, 1)):
		of_it.append("your decision " + Format.signed(answer, 1))
	if not Format.is_nought(Format.signed(base, 1)):
		of_it.append("your core constituency " + Format.signed(base, 1))
	# And what holding near the top cost ("near the top −2.4").
	if not Format.is_nought(Format.signed(-slowed, 1)):
		of_it.append("near the top " + Format.signed(-slowed, 1))
	if not of_it.is_empty():
		if parts.is_empty():
			parts.append(", ".join(of_it))
		else:
			parts[0] += " (%s)" % ", ".join(of_it)
	if spent > 0.0:
		parts.append("bills " + Format.signed(-spent, 1))
	var words := ", ".join(parts)
	return words.left(1).to_upper() + words.substr(1)


## The capital's own line in the month's report, wherever it moved or a bill spent it:
## where it came from and where it went, beside the move itself, "Earned +6.7, bills −31.6" and
## "47.0 → 22.1" (the top bar's arrow). The readers saw 47.0 less bills of 31.6 become 22.1 and
## could not tell where 6.7 came from: how it is earned was only under the pointer. The line
## opens the capital's card, which has the same account month by month and over the game.
func _capital_account(from: Dictionary) -> Array:
	var ledger := _capital_ledger(int(from["step"]))
	if ledger.is_empty() or (float(ledger[2]) <= 0.0 and absf(float(ledger[3]) - float(ledger[0])) < 0.05):
		return []
	# And the part of what was earned that your base added or took ("your core constituency −0.4").
	var base := _party_funds(int(from["step"]))
	# An answer to any question that cost capital is named (the pact's 10 read "Lost 10.2").
	var answer := _party_bought(int(from["changes"])) + _summed("events_capital_now", int(from["step"]))
	for given in _answer_costs:
		if int(given[1]) >= int(from["step"]):
			answer += roundf(float(_answer_costs[given]))
	var slowed := _summed("party_capital_slowed", int(from["step"]))
	return [_report_line(_earned_words(float(ledger[1]), float(ledger[2]), base, answer, slowed), "%.1f → %.1f" % [float(ledger[0]), float(ledger[3])], "plain", "capital", "  ")]


## A row of the model added up from month `first` to the last one run; 0 for a game
## without it.
func _summed(row: String, first: int) -> float:
	var values: PackedFloat64Array = game.series(row)
	var total := 0.0
	for i in range(maxi(first, 0), mini(game.steps_done(), values.size())):
		if not is_nan(values[i]):
			total += values[i]
	return snappedf(total, 0.1)


## What buying off the rebels took from the political capital earned in the
## changes from `first_change` on (below 0; 0 without), the price the question's sheet stated.
func _party_bought(first_change: int) -> float:
	if _party.is_empty():
		return 0.0
	var out := 0.0
	var changes := game.changes()
	for i in range(first_change, changes.size()):
		if str(changes[i]["lever"]) == Party.QUESTION and int(changes[i]["value"]) == 3:
			out -= float(_party["buy_capital"])
	return out


## What the party's base added to the political capital earned from month `first` to the
## last one run (below 0: took away); 0 for a game without the party's base.
func _party_funds(first: int) -> float:
	if _party.is_empty():
		return 0.0
	return _summed("party_funds", first)


## A line of the month's report in two columns: `name` on the left, what became of
## it (`figure`) on the right in `tone`'s colour; `text` is both in one piece, for the checks.
static func _report_line(name: String, figure: String, tone: String, key: String, joined := " ") -> Dictionary:
	return {"text": name + joined + figure, "name": name, "figure": figure, "tone": tone, "key": key}


## A line that belongs to the one above it (what an answer did, a cause of a move), set in under it.
static func _under_line(name: String, figure: String, tone: String, key: String, joined := " ") -> Dictionary:
	return _report_line(name, figure, tone, key, joined).merged({"under": true})


## A bill in words: "Fuel duty to 62.95p a litre"; for a policy with an `off`
## setting, "Electric car grant introduced at £2,500 a car" or "Electric car grant repealed"
## once passed (`done`), "Electric car grant, to be introduced at £2,500 a car" before. `was`
## is the lever's setting before the bill.
func _bill_words(lever: String, value: Variant, was: Variant, done: bool) -> String:
	var entry: Dictionary = entries.get(lever, {})
	var label := str(entry.get("label", lever))
	var node: Dictionary = board.policy_node(board.holds(lever))
	if not node.is_empty():
		if (node["levers"] as PackedStringArray).size() == 1:
			label = str(node["label"])
		if Web.is_off(node, value):
			return label + (" repealed" if done else ", to be repealed")
		if Web.is_off(node, was):
			# A level by its name ("introduced: Every primary school"), an amount as an amount.
			return "%s%s%s %s" % [label, " introduced" if done else ", to be introduced", ":" if entry.has("levels") else " at", fmt.value(entry, value, false, false)]
	return "%s to %s" % [label, fmt.value(entry, value, false, false)]


## A row's mean monthly move over up to two years before the last `months` months, or 0
## when there is too little history.
## Or of its distance from `against` (a group's approval from the whole country's).
func _usual_move(row: String, months: int, against := "") -> float:
	var values: PackedFloat64Array = game.series(row.trim_prefix("-"))
	var base: PackedFloat64Array = game.series(against) if against != "" else PackedFloat64Array()
	if base.size() != values.size():
		base = PackedFloat64Array()
	var end := values.size() - months
	var total := 0.0
	var count := 0
	for i in range(maxi(1, end - 24), end):
		var step := values[i] - values[i - 1]
		if not base.is_empty():
			step -= base[i] - base[i - 1]
		total += absf(step)
		count += 1
	return total / count if count >= 2 else 0.0


## How far a row goes in `months` on the course of the three months before them. A figure that keeps to its course is
## not news: electric cars rise faster every year, so each month's rise was above their own average, and they stood
## under "Most affected" in a third of the months.
func _course(row: String, months: int, against := "") -> float:
	var values: PackedFloat64Array = game.series(row.trim_prefix("-"))
	var end := values.size() - months - 1
	if end < 3:
		return 0.0
	var run := values[end] - values[end - 3]
	if against != "":
		var base: PackedFloat64Array = game.series(against)
		if base.size() == values.size():
			run -= base[end] - base[end - 3]
	return absf(run) / 3.0 * months


# ---------------------------------------------------------------------------- pledges

## The pledges the scenario offers ([play.pledges] `offered`) that the model measures
## and the board shows: each {row, key (its node), label, icon, entry}. Empty when it offers none.
func offered_pledges() -> Array:
	var out := []
	for row in _pledge_settings().get("offered", []):
		var key := "indicator:" + str(row)
		if not board.nodes.has(key) or not rows.has("pledge_%s_progress" % row) or not rows.has(str(row)):
			continue
		var node: Dictionary = board.nodes[key]
		out.append({"row": str(row), "key": key, "label": str(node["label"]), "icon": node.get("icon"),
			"entry": rows[str(row)]})
	return out


## The pledges this game has made (the model's `pledge_<row>_taken`), as offered.
func pledges_made() -> Array:
	return offered_pledges().filter(func(p: Dictionary) -> bool: return game.latest("pledge_%s_taken" % p["row"]) == true)


## Whether the term the pledges were made for is still running (they are judged at its
## election, and count for nothing after it).
func pledges_running() -> bool:
	return game.latest("pledge_line") != null and game.latest("pledge_term") != false


## A statistic's figure on the pledges' rows, as the board's cards give it.
func _pledge_figure(entry: Dictionary, v: Variant) -> String:
	return fmt.value(entry, v, true, true)


## A pledge's target, `goal` as stored. One that lets the statistic get worse up to a limit says
## which side of it to stay on ("Below 4.90m people"): bare, it read as a figure to reach.
func _pledge_target(p: Dictionary, goal: Variant) -> String:
	var said := _pledge_figure(p["entry"], goal)
	var better := str(board.nodes.get(str(p["key"]), {}).get("better", ""))
	var stride := float(game.latest("pledge_%s_change" % p["row"]))
	if better == "low" and stride > 0.0:
		return "Below " + said
	return "Above " + said if better == "high" and stride < 0.0 else said


## The scenario's [play.pledges] ({} without them).
func _pledge_settings() -> Dictionary:
	var settings: Variant = play.get("pledges", {})
	return settings if settings is Dictionary else {}


## What a pledge kept adds at the election and a broken one takes away, in points.
func pledge_stake() -> float:
	return float(_pledge_settings().get("stake", 0.0))


## What a broken pledge costs beside its stake, in trust ([play.pledges] `trust`).
func pledge_trust() -> float:
	return float(_pledge_settings().get("trust", 0.0))


## The issue a pledge makes count more, and by how much ("NHS ×1.5"), from
## [play.pledges] `issues` (statistic = issue's name) and `salience`; "" where none is given.
func _pledge_issue(row: String) -> String:
	var settings := _pledge_settings()
	if not (settings.get("issues", {}) as Dictionary).has(row):
		return ""
	return "%s ×%s" % [str(settings["issues"][row]), String.num(float(settings.get("salience", 1.0)), 2)]


## The sheet that offers the pledges, over the board of the first month, or after an
## election won for the new term (`renew`): each from where its statistic stands then, with the
## change the first term asked for. It cannot be closed: three are made, then the game goes on.
func offer_pledges(renew := false) -> void:
	var offered := offered_pledges()
	if renew:  # one whose statistic has all but reached its goal is not asked for again
		offered = offered.filter(func(p: Dictionary) -> bool: return game.latest("pledge_%s_open" % p["row"]) != false)
	if offered.is_empty() or failed or lost:
		return
	close_popup()
	if renew:
		report.dismiss()  # the old term's last report: the choice stands on its own
	var choose := int(play.get("pledges", {}).get("choose", 3))
	var approval := _key_entry(_approval_key())
	var stake := pledge_stake()
	var lines := []
	for p in offered:
		var entry: Dictionary = p["entry"]
		lines.append({"row": p["row"], "label": p["label"], "icon": p["icon"],
			"now": _pledge_figure(entry, game.latest(str(p["row"]))),
			"target": _pledge_target(p, _renewed_goal(str(p["row"])) if renew else game.latest("pledge_%s_target" % p["row"])),
			"kept": fmt.change(approval, stake) if not approval.is_empty() else "",
			"broken": fmt.change(approval, -stake - pledge_trust()) if not approval.is_empty() else "",
			"issue": _pledge_issue(str(p["row"]))})
	var sheet := _new_sheet("Make %d pledges" % choose, 1000.0)
	sheet.name = "pledge_sheet"
	sheet.set_closable(false)
	pledge_sheet = sheet
	var months: Variant = _pledge_months()
	var when := Label.new()
	when.name = "when"
	when.theme_type_variation = "Muted"
	Palette.set_type(when, "body")
	if months != null:
		when.text = "%sJudged at the election, %s" % ["A new term. " if renew else "", fmt.month_name(game.steps_done() - 1 + int(months))]
	sheet.body.add_child(when)
	pledge_choice = Pledges.Choice.new()
	pledge_choice.setup(lines, choose, sheet.card_width() - 64.0)
	sheet.body.add_child(pledge_choice)
	var count := Label.new()
	count.name = "count"
	count.theme_type_variation = "Muted"
	Palette.set_type(count, "body")
	var make := sheet.add_action("Make these pledges", func() -> void: make_pledges(pledge_choice.chosen(), renew), true)
	make.name = "make_pledges"
	make.get_parent().add_child(count)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var counted := func() -> void:
		var n := pledge_choice.chosen().size()
		count.text = "%d of %d" % [n, choose]
		make.disabled = n != choose
	pledge_choice.changed.connect(counted)
	counted.call()
	sheet.open()
	pledge_choice.rows[0].grab_focus.call_deferred()
	_update_input()
	# Where each is heading by the election as things stand: the engine runs the game on to it.
	if months != null and int(months) > 0:
		_outlook_asked = []  # as for a card's forecast (_request_forecast)
		game.request_forecast({}, int(months), "pledges")


## The forecast to the election, set in the sheet's "Heading for" column.
func _pledge_heading(event: Dictionary) -> void:
	if not is_instance_valid(pledge_choice) or str(event.get("error", "")) != "":
		return
	var ahead: Dictionary = event.get("rows", {})
	var figures := {}
	for p in pledge_choice.offered:
		var pair: Variant = ahead.get(str(p["row"]))
		if pair is Array and not (pair as Array).is_empty():
			figures[str(p["row"])] = _pledge_figure(rows[str(p["row"])], (pair as Array)[0])
	pledge_choice.show_heading(figures)


## Makes the pledges `chosen` (their statistics' rows): the game opens again with them
## set (the model's parameters, which the save keeps) and its first month run again, which they
## do not change.
func make_pledges(chosen: PackedStringArray, renew := false) -> void:
	if _opened_with.is_empty() and not renew:
		return
	_drop_pledge_sheet()
	pledge_choice = null
	if renew:
		# A new term: the model's parameters set from the next month on, during the run. They
		# count from the month of the election, from where each statistic stands now.
		var params := {"pledge_since": _election_month_elapsed()}
		for p in offered_pledges():
			var row := str(p["row"])
			var made := chosen.has(row)
			params["pledge_" + row] = made
			if made:
				params["pledge_%s_start" % row] = _typed_form(p["entry"], game.latest(row))
				params["pledge_%s_goal" % row] = _typed_form(p["entry"], _renewed_goal(row))
		var error := str(game.set_params(params))
		if error != "":
			_show_message("[b]Could not make the pledges[/b]\n%s" % error, true)
			return
		_pledges_next = Array(chosen)
		_refresh()
		_update_input()
		Sound.play("month")
		return
	var opening := _start_params.duplicate()
	for row in chosen:
		opening["pledge_" + row] = true
	await _start_in_steps(_opened_with[0], _opened_with[1], _opened_with[2], _opened_with[3], opening)
	if started:
		open_first_month()
	Sound.play("month")


## The pledges' sheet shut, then freed, and the board told it is uncovered. It was only
## freed: it stayed shown until the frame ended, nothing told the board, and the board took no
## click until some card was opened and shut (the owner's report from the browser build).
func _drop_pledge_sheet() -> void:
	if is_instance_valid(pledge_sheet):
		pledge_sheet.close()
		pledge_sheet.queue_free()
	pledge_sheet = null
	_update_input()


## The months to the election the pledges are judged at; in the month of an election,
## to the next one, a parliament away. Null when the model has no elections.
## A model that says it (`pledge_months_ahead`, the 2017 game's pledges made before the
## election of its first month) gives the months itself.
func _pledge_months() -> Variant:
	return months_to_judged(_election_now() and game.latest("pledge_opening") != true, game.latest("pledge_months_ahead"), _months_left(), _parliament_ahead())


## The same, from whether an election that ends a term is held this month (`held`), the model's own count (`ahead`), the months left to
## the next election and the length of a parliament. In the month of an election called early the months left
## still ran to the one it came before: the pledges of March 2019 were "judged at the election, May 2022".
static func months_to_judged(held: bool, ahead: Variant, left: Variant, next: int) -> Variant:
	if held:
		return next
	if ahead != null and int(ahead) > 0:
		return int(ahead)
	return next if left != null and int(left) <= 0 else left


## Months from an election held this month to the next, as the model gives it (`parliament_next`: the
## Parliament of June 2017 ran a month short of five years), else the scenario's.
func _parliament_ahead() -> int:
	var next: Variant = game.latest("parliament_next")
	return int(next) if next != null else parliament


## A new term's target for `row`: where it stands now, moved by the change the first
## term asked for (as the model stores it).
func _renewed_goal(row: String) -> float:
	return float(game.latest(row)) + float(game.latest("pledge_%s_change" % row))


## `months_elapsed` in the month of the last election (a new term's pledges count
## from it), or now when there was none in the months the game holds.
func _election_month_elapsed() -> int:
	var elapsed: PackedFloat64Array = game.series("months_elapsed")
	var at := _last_vote(elapsed.size())
	return int(elapsed[at]) if at >= 0 else int(game.latest("months_elapsed"))


## A pledge's course in month `at` as the game tells it: -1 before it is judged (the
## first months of a term), else 1 on course, 0 off. A turn is told only when two months running
## say it, so a statistic on the line does not flip the verdict back and forth.
## `reported`: as the month's report tells it. The report opens before that month's run to the election
## is in, so it goes by the run before, and tells a turn once.
func _pledge_course(row: String, at: int, reported := false) -> int:
	var judged: PackedFloat64Array = game.series("pledge_judged")
	var course: PackedFloat64Array = game.series("pledge_%s_on_course" % row)
	if at < 0 or at >= judged.size() or at >= course.size() or judged[at] < 0.5:
		return -1
	# Where the engine has run the game on to the election, whether the pledge is met there: a statistic
	# that rose early and then levelled off stood on course for years and was broken at the end.
	var latest := -1
	for month: int in _pledges_ahead:
		if month > latest and month <= (at if reported else at + 1) and (_pledges_ahead[month] as Dictionary).has(row):
			latest = month
	if latest >= 0:
		return 1 if _pledges_ahead[latest][row] else 0
	var first := at
	while first > 0 and judged[first - 1] >= 0.5:
		first -= 1
	var state := course[first] >= 0.5
	for i in range(first + 2, at + 1):
		var now := course[i] >= 0.5
		if now != state and (course[i - 1] >= 0.5) == now:
			state = now
	return 1 if state else 0


## The pledges as the tracker shows them, and their marks on the board.
func _pledge_rows() -> Array:
	var out := []
	if not _pledges_next.is_empty():
		# A new term's pledges, made since the last month: nothing to judge yet.
		for p in offered_pledges():
			if _pledges_next.has(str(p["row"])):
				var target := _pledge_target(p, _renewed_goal(str(p["row"])))
				out.append({"key": p["key"], "row": str(p["row"]), "label": p["label"], "icon": p["icon"], "progress": 0.0,
					"line": 0.0, "on_course": true, "judged": false, "verdict": "", "target": target,
					"tip": "Now %s · target %s" % [_pledge_figure(p["entry"], game.latest(str(p["row"]))), target]})
		return out
	if not pledges_running():
		return out
	var line := float(game.latest("pledge_line"))
	# Not the election the pledges were made for (the 2017 game's, in June 2017).
	var held: bool = _election_now() and game.latest("pledge_opening") != true
	var at := game.steps_done() - 1
	for p in pledges_made():
		var row := str(p["row"])
		var entry: Dictionary = p["entry"]
		var target := _pledge_target(p, game.latest("pledge_%s_target" % row))
		var course := _pledge_course(row, at)
		var verdict := ""
		var on := course != 0
		if held:
			# Election night: the model's own verdict in the month itself.
			on = game.latest("pledge_%s_on_course" % row) == true
			verdict = "Kept" if on else "Broken"
		elif course >= 0:
			verdict = "On course" if on else "Off course"
		out.append({"key": p["key"], "row": row, "label": p["label"], "icon": p["icon"],
			"progress": float(game.latest("pledge_%s_progress" % row)), "line": line, "on_course": on,
			"judged": held or course >= 0, "verdict": verdict, "target": target,
			"tip": "Now %s · target %s" % [_pledge_figure(entry, game.latest(row)), target]})
	return out


## A pledged statistic's card says its target and by when, with the pledge's verdict
## beside it as the tracker gives it ("Pledge 6.50m people by July 2029 · On course").
func _pledge_on_card(card: Control, key: String) -> void:
	for p in _pledge_rows():
		if str(p["key"]) != key:
			continue
		var line := Palette.hbox(8, "pledge_row")
		var caps := Palette.caps("Pledge")
		caps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(caps)
		# The pledges judged this month were for this month's election; a new term's, for the next.
		# A model that says the months itself (pledges made before the election of its first month).
		var months: Variant = _pledge_months() if not _pledges_next.is_empty() or game.latest("pledge_months_ahead") != null \
			else _months_left()
		var what := Palette.label(str(p["target"]) + (" by " + fmt.month_name(game.steps_done() - 1 + int(months)) if months != null else ""))
		what.name = "target"
		Palette.set_type(what, "body")
		what.add_theme_font_override("font", Palette.text(600))
		line.add_child(what)
		if str(p["verdict"]) != "":
			var verdict := Palette.label(str(p["verdict"]))
			verdict.name = "verdict"
			Palette.set_type(verdict, "body")
			Palette.verdict(verdict, "good" if bool(p["on_course"]) else "bad")
			line.add_child(verdict)
		card.add_child(line)
		card.move_child(line, card.call("_after_head"))
		return


## The National Taboos. The board node each one marks: the policy its line is on, or
## for a taboo with no line its figure's statistic.
func taboo_node(t: Dictionary) -> String:
	if t.has("lever"):
		return board.policy_of(str(t["lever"]))
	var key := "indicator:" + str(t.get("figure", ""))
	return key if board.nodes.has(key) else ""


## Whether a taboo's line is crossed now, or its blow still fades.
func taboo_broken(t: Dictionary) -> bool:
	var fading: Variant = game.latest(str(t.get("fading", ""))) if str(t.get("fading", "")) != "" else null
	var crossed := Taboo.past(t, game.latest(str(t["lever"]))) if t.has("lever") else false
	return crossed or (fading != null and float(fading) > 0.0)


func _show_taboos() -> void:
	var marks := {}
	for name in taboos:
		var t: Dictionary = taboos[name]
		var key := taboo_node(t)
		if key == "":
			continue
		var line := -1.0
		if t.has("lever"):
			line = board.gauge_at(key, t["at"], _start_of(str(t["lever"])))
		marks[key] = {"broken": taboo_broken(t), "line": line}
	board.taboo = marks


## The words for a taboo's line, as the policy's own setting reads: the first level past
## it for a policy of levels ("Pension Credit only"), else "Above 57.95p" or "Below £157bn a year".
func taboo_line_words(t: Dictionary) -> String:
	if not t.has("lever"):
		return ""
	var lever := str(t["lever"])
	var entry: Dictionary = entries.get(lever, {})
	var key := board.policy_of(lever)
	var levels: Array = board.nodes.get(key, {}).get("levels", []) if key != "" else []
	if not levels.is_empty():
		return Taboo.level_past(t, levels, int(entry.get("min", 0)))
	return ("Above " if bool(t["above"]) else "Below ") + fmt.value(entry, t["at"], false, false)


## A taboo's row on a card: its mark and "National taboo", then the line, what a bill
## across it costs in capital, and what the blow costs in points of approval. Figures, no sentence.
func _taboo_on_card(card: Control, key: String) -> void:
	for name in taboos:
		var t: Dictionary = taboos[name]
		if taboo_node(t) != key:
			continue
		_take_off(card, "taboo_row")
		var box := Palette.vbox(4, "taboo_row")
		var head := Palette.hbox(8)
		var broken := taboo_broken(t)
		head.add_child(Taboo.Mark.new(16.0, broken))
		var caps := Palette.caps("National taboo · " + str(t["label"]))
		caps.add_theme_color_override("font_color", Palette.INK)
		head.add_child(caps)
		box.add_child(head)
		var grid := GridContainer.new()
		grid.name = "taboo_figures"
		grid.add_theme_constant_override("h_separation", 24)
		grid.add_theme_constant_override("v_separation", 0)
		var cells := []
		if t.has("lever"):
			var crossed := Taboo.past(t, game.latest(str(t["lever"])))
			var points: Variant = game.latest(str(t.get("points", "")))
			var fading: Variant = game.latest(str(t.get("fading", "")))
			cells.append(["Line", "Crossed" if crossed else taboo_line_words(t), "bad" if crossed else ""])
			cells.append(["Capital to cross", Taboo.times(float(t["capital"])), ""])
			if crossed or (fading != null and float(fading) > 0.0):
				cells.append(["Approval now", Taboo.points(float(points) * float(fading)) if points != null and fading != null else "–", "bad"])
			else:
				cells.append(["Approval if crossed", Taboo.points(float(points)) if points != null else "–", ""])
		var weight: Dictionary = t.get("weight", {}) if t.get("weight", {}) is Dictionary else {}
		var most := 0.0
		for g in weight:
			most = maxf(most, float(weight[g]))
		cells.append(["Counts with voters", "×" + String.num(1.0 + most, 2).trim_suffix("0").trim_suffix(".") if most > 0.0 else "×1", ""])
		grid.columns = cells.size()
		for c in cells:
			grid.add_child(Palette.column_head(str(c[0])))
		for c in cells:
			var figure := Palette.label(str(c[1]))
			figure.add_theme_font_override("font", Palette.text(600))
			Palette.set_type(figure, "body")
			if str(c[2]) != "":
				Palette.verdict(figure, str(c[2]))
			else:
				figure.add_theme_color_override("font_color", Palette.INK)
			grid.add_child(figure)
		box.add_child(grid)
		card.add_child(box)
		var at: int = card.call("_after_head") if card.has_method("_after_head") else 1
		if card is LeverPanel and (card as LeverPanel)._controls != null:
			at = (card as LeverPanel)._controls.get_index()
		card.move_child(box, at)
		return


## The five taboos for Parliament's sheet: [label, figure now, broken, points words].
func taboo_rows() -> Array:
	var out := []
	for name in taboos:
		var t: Dictionary = taboos[name]
		var row := str(t.get("figure", ""))
		var entry: Dictionary = rows.get(row, entries.get(row, {}))
		var value: Variant = game.latest(row)
		var words := "–"
		if value != null and not entry.is_empty():
			words = fmt.value(entry, value, false, false)
			var key := "indicator:" + row
			var shown := str(board.nodes.get(key, {}).get("value", ""))
			if shown != "" and shown != "–":
				words = shown  # as the board says it ("4.0m", "100% of May 2017's level")
			# A bare share or count says nothing under a taboo's name: name the figure
			# ("Pensioners in poverty 26.2%", "NHS waiting list 4.00m").
			if (words.ends_with("%") or not words.contains(" ") and not fmt.is_money(entry)) and str(entry.get("label", "")) != "":
				words = "%s %s" % [str(entry["label"]), words]
		out.append([str(t["label"]), words, taboo_broken(t), str(t.get("issue", ""))])
	return out


func _show_pledges() -> void:
	var shown := _pledge_rows()
	pledge_tracker.show_pledges(shown)
	var marks := {}
	for p in shown:
		marks[p["key"]] = true
	board.pledged = marks
	if play.get("politics", {}).get("outlook") == true and not shown.is_empty():
		_show_vote()
	_clear_tracker()


## The causes named under the pledges.
const VOTE_CAUSES := 3


## The election the vote's causes count from: the last one. In the month of an election the one before
## it, for the vote as cast, until the run to the next is in.
func _vote_since() -> int:
	return game.steps_done() if _election_now() and not _outlook.is_empty() else _election_before(game.steps_done())


## Each month run: 1 in one that held an election.
func _elections() -> PackedFloat64Array:
	return game.series(str(play.get("politics", {}).get("election", "")))


## The last month with an election, of the first `among` months run; -1 for none.
func _last_vote(among := 1 << 30) -> int:
	var held := _elections()
	for i in range(mini(among, held.size()) - 1, -1, -1):
		if held[i] >= 0.5:
			return i
	return -1


func _election_now() -> bool:
	return game.latest(str(play.get("politics", {}).get("election", ""))) == true


## Months to the next election as the model counts them; null for a model without elections.
func _months_left() -> Variant:
	return game.latest(str(play.get("politics", {}).get("months_to_election", "")))


## Under the pledges, the vote's move since the last election and its largest causes: at the next
## one as things stand, and in the month of an election as it was cast.
func _show_vote() -> void:
	var since := _vote_since()
	var ahead: Dictionary = _outlook.get("rows", {})
	var month := int(_outlook.get("election", game.steps_done() - 1 if _election_now() else -1))
	var known := month >= 0
	pledge_tracker.show_vote("Vote, " + fmt.month_name(month) if known else "Vote", approval_moved(since, ahead) if known else NAN,
		approval_causes(since, ahead).slice(0, VOTE_CAUSES) if known else [], VOTE_CAUSES)


## The report opens under the pledges' tracker and the board's names keep clear of it.
func _clear_tracker() -> void:
	if board == null or report == null:
		return
	# The month's report opens under the tracker, so the pledges stay in view beside the results.
	var top := BAR_HEIGHT + STRIP_HEIGHT
	if pledge_tracker.visible:
		top = pledge_tracker.position.y + pledge_tracker.get_combined_minimum_size().y - 2.0
	# The board's names keep clear of the tracker. A game that asks for pledges keeps its place from the
	# first month and between two terms, so the board does not move when they are made.
	var box := Vector2.ZERO
	var offered := offered_pledges() if _pledges_wanted else []
	if not offered.is_empty():
		var causes := VOTE_CAUSES if play.get("politics", {}).get("outlook") == true else -1
		box = pledge_tracker.room(offered.map(func(p: Dictionary) -> String: return str(p["label"])), causes)
	if pledge_tracker.visible:
		box = pledge_tracker.get_combined_minimum_size().max(box)
	board.keep_clear = [Rect2(pledge_tracker.position - board.position, box).grow(4.0)] if box != Vector2.ZERO else []
	if not is_equal_approx(report.top_margin, top):
		report.top_margin = top
		report.call("_place_soon")


## The report's lines for the pledges whose course, as the game tells it, changed since
## `seen` (row -> -1 not judged yet, 0 off course, 1 on): the first verdict of a term ("on
## course", "off course"), and each turn after it ("off course", "back on course").
func _pledge_turns(seen: Dictionary) -> Array:
	var out := []
	if _election_now():
		return out  # election night says which were kept
	var now := _pledges_now()
	for p in _pledge_rows():
		var row := str(p["row"])
		if not seen.has(row) or not now.has(row) or int(now[row]) < 0 or int(seen[row]) == int(now[row]):
			continue
		var on := int(now[row]) == 1
		var words := "off course"
		if on:
			words = "back on course" if int(seen[row]) == 0 else "on course"
		out.append(_report_line(str(p["label"]), words, "good" if on else "bad", str(p["key"]), ": "))
	return out


func _pledges_now() -> Dictionary:
	var seen := {}
	if not _pledges_next.is_empty() or not pledges_running():
		return seen
	for p in pledges_made():
		seen[str(p["row"])] = _pledge_course(str(p["row"]), game.steps_done() - 1, true)
	return seen


## Whether the last election held is the one the pledges were made for (the model's
## `pledge_opening` in that month: the 2017 game's election of June 2017). False for a model without it.
func _election_opens_pledges() -> bool:
	var opening: PackedFloat64Array = game.series("pledge_opening")
	var at := _last_vote(opening.size())
	return at >= 0 and opening[at] >= 0.5


## Election night's word on the pledges: each kept or broken, and what that did.
## A run of months that went past the election is judged as it stood that month (`series`).
func _pledge_verdicts() -> Control:
	var at := _last_vote()
	if _election_opens_pledges():
		return null  # The pledges were made for this election; they are judged at the next
	var term_at: PackedFloat64Array = game.series("pledge_term")
	if at < 0 or at >= term_at.size() or term_at[at] < 0.5:
		return null  # an election after the one the pledges were made for
	var shown := []
	for p in pledges_made():
		var course: PackedFloat64Array = game.series("pledge_%s_on_course" % p["row"])
		if at < course.size():
			var on := course[at] >= 0.5
			shown.append({"label": p["label"], "verdict": "Kept" if on else "Broken", "on_course": on})
	if shown.is_empty():
		return null
	var box := Palette.vbox(4, "pledge_verdicts")
	box.add_child(Palette.caps("Your pledges"))
	var grid := Palette.grid(3, 24, 4)
	var approval := _key_entry(_approval_key())
	for heading in ["", "", "Your vote"]:
		var said := Palette.column_head(heading)
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(said)
	for p in shown:
		grid.add_child(_term_cell(str(p["label"]), Palette.INK, false))
		grid.add_child(_term_cell(str(p["verdict"]), Palette.INK, false, "body", "good" if p["on_course"] else "bad"))
		var moved := fmt.change(approval, pledge_stake() if p["on_course"] else -pledge_stake() - pledge_trust()) if not approval.is_empty() else ""
		grid.add_child(_term_cell(moved, Palette.INK, true, "body", "good" if p["on_course"] else "bad"))
	box.add_child(grid)
	return box


## An engine event redraws only what it changed: a month refreshes the screen
## (while a run of months goes on, only the date follows it, and the rest once it ends); the
## effects table, a forecast, an explanation or households touch only their own panel.
func _process(_delta: float) -> void:
	if game == null or not started or _starting or board.laying:  # what comes in waits for the board
		return
	var events := game.poll()
	var whole := false
	var loaded := false
	if not _save_kept.is_empty():
		_check_kept()
	for event in events:
		match str(event.get("kind", event.get("type", ""))):
			"stepped":
				_take_stepped()
			"failed":
				failed = true
				whole = true
				_show_message("[b]The game stopped.[/b]\n%s\n\nLoad your save or start a new game." % event["error"], true)
			"explained":
				_take_explained(event)
			"forecast":
				_take_forecast(event)
			"next_month":
				_take_next_month(event)
			"answers":
				_show_answer_figures(event)
			"effects":
				_take_effects(event)
			"without_bills":
				_without_bills = event
				_show_bills_doing(event)
			"records":
				_take_records(event)
			"effects_done":
				_take_effects_done()
			"saved":
				_take_saved(event)
			"loaded":
				whole = true
				_table_asked = false
				_measured.clear()  # a saved table's effects follow at once
				if event["error"] != "":
					_show_message("[b]Could not load[/b]: " + event["error"], true)
				else:
					await _take_loaded(event)
					loaded = true
					_stepped_waiting = true
			"reloaded":
				whole = true
				_table_asked = false
				_measured.clear()
				if event["error"] != "":
					_show_message("[b]The game files have a problem.[/b] The game goes on with the old files.\n%s" % event["error"], true)
				else:
					failed = false
					_model_changed()
					_say_reloaded(event["reset"])
					_stepped_waiting = true
	if _stepped_waiting and game.is_busy() and not whole:
		_show_date()  # the months still running: the date counts
		return
	if _stepped_waiting or whole:
		var stepped := _stepped_waiting
		_stepped_waiting = false
		var first := _board_waits
		_board_waits = false
		_month_out = false
		_note_situations()
		await _refresh(stepped, first or _starting)
		_end_steps()
		if loaded:
			ask_dilemma.call_deferred()  # the loaded game's own question, once its screen stands
		if stepped:
			_after_months()
	elif _status.text == "working…" and not game.is_busy():
		_set_controls(not failed and not lost)
	# Months pressed for while the engine was busy, once the month before them is
	# shown.
	if _queued > 0 and not game.is_busy():
		var months := _queued
		_queued = 0
		# Not past what the month just opened (election night, the end of the term), as
		# Space does not run a month while a sheet is open. A question stops them in advance().
		if not _month_opened_sheet():
			advance(months)


## A month run.
func _take_stepped() -> void:
	_stepped_waiting = true
	_month_ran = true
	_pledges_next = []  # a new term's pledges are the model's own from this month
	if _election_now():
		_forget_outlook()  # it told of an election to come
	_table_asked = false
	_measured.clear()  # the new month's table is to come; the last one's links stay shown
	effects_running = false
	_announce_election()
	_announce_leadership()
	_ask_after_month.call_deferred()
	if term_over(_elections(), game.steps_done(), term) and not term_announced and not lost:
		_announce_term.call_deferred()


## What moved a figure, for the card that asked.
func _take_explained(event: Dictionary) -> void:
	var trace := current_trace()
	var card := indicator_card()
	var asked := str(event.get("name", event.get("explanation", {}).get("name", "")))
	if trace != null and card.name_shown == asked:
		if event.has("explanation"):
			trace.show_explanation(event["explanation"])
		else:
			trace.show_error(event["name"], event["error"])
		popup.relayout()


## The households of a group, for its card.
func _take_records(event: Dictionary) -> void:
	var group := group_card()
	if group != null and str(event.get("tag", "")) == group.key:
		# A loaded game has its households at once (the save runs its last month
		# again), so there is no apology for their absence.
		group.show_households(event.get("records", []), play.get("web", {}).get("household", {}), _household_words())
		popup.relayout()


## The whole table of effects in.
func _take_effects_done() -> void:
	effects_running = false
	board.measuring = false
	board.effects_done()
	if indicator_card() != null:
		_refresh_popup(game.pending(), float(game.latest(_capital_row()))) # its chart marks the bills that move it


## The answer to the oldest save asked; one made for a game since left or loaded over is not this game's.
func _take_saved(event: Dictionary) -> void:
	var asked: Dictionary = _saves_asked.pop_front() if not _saves_asked.is_empty() else {}
	if asked.is_empty() or int(asked["game"]) != _game_serial:
		return
	if event["error"] != "":
		_save_problem("[b]Could not save[/b]: " + event["error"], asked["auto"])
	else:
		_saved(asked)


## Once the months asked for are shown: what is asked of the engine next, the save, and the report.
func _after_months() -> void:
	# A run of quiet months goes on only from _build_report.
	_run_going = _running_on
	_running_on = false
	_want_effects()
	_want_outlook()
	_explain_again()
	# The month's own save, web build only. Asked for before a
	# run of quiet months goes on (_build_report runs the next month), so it holds the
	# month it names.
	if _month_ran and not _opening:
		_autosave()
	_month_ran = false
	# Once the months asked for have all run, the report.
	if _opening:
		_opening = false
		_saved_at = game.steps_done()  # the opening month is not the player's to save
		_report_from = {}
		if _offer_pledges:
			_offer_pledges = false
			offer_pledges()
	elif not _report_from.is_empty():
		_build_report()


## A forecast in: the pledges' or the election's, or the open card's year ahead.
func _take_forecast(event: Dictionary) -> void:
	var card := policy_card()
	if str(event.get("tag", "")) == "pledges":
		_pledge_heading(event)
	elif str(event.get("tag", "")) == "outlook":
		_take_outlook(event)
	elif card != null and str(event.get("tag", "")) == card.key:
		if str(event.get("error", "")) != "":
			card.hide_year()
		else:
			var rows_ahead: Dictionary = event.get("rows", {})
			if card.introducing:
				# The forecast's "changed" side is the policy introduced here.
				var swapped := {}
				for row in rows_ahead:
					var pair: Variant = rows_ahead[row]
					swapped[row] = [pair[1], pair[0]] if pair is Array and pair.size() == 2 else pair
				rows_ahead = swapped
			card.show_year(rows_ahead, _year_rows(), false, _year_heading(card))
		popup.relayout()
		_want_outlook()


## A save loaded: its game takes the place of the one before it.
func _take_loaded(event: Dictionary) -> void:
	_drop_shown_game()
	_forget_game()
	term_announced = term_over(_elections(), game.steps_done(), term)
	lost = _player_lost()
	if in_steps:
		_begin_steps()
		for timer: Timer in [_forecast_timer, _hover_timer, _effects_timer]:
			timer.stop()  # they were the game's that is left
	await _model_changed()
	_restore_election()
	var note := ""
	var missing: PackedStringArray = event.get("missing_mods", PackedStringArray())
	if not missing.is_empty():
		note = "[b]Missing mods, left out: %s.[/b]\n" % ", ".join(missing)
	if event.get("migrated", false):
		note += _migration_note(event)
	# Loading answers, with the month it took the game to ("Game saved."
	# stayed on the strip after a load).
	var said := "Game loaded: %s" % fmt.month_name(maxi(game.steps_done() - 1, 0))
	_show_message(said + ("\n" + note if note != "" else ""), false, 10.0 if note == "" else 0.0)


func _say_reloaded(reset: PackedStringArray) -> void:
	var note := "Files reloaded. Changes show from next month"
	if not reset.is_empty():
		note += "; new or changed: " + ", ".join(reset)
	_show_message(note)


# ---------------------------------------------------------------------------- the cabinet

## The sheet on top: the last one open in the sheets' layer, or null.
func _top_sheet() -> Sheet:
	for i in range(_sheets.get_child_count() - 1, -1, -1):
		var sheet: Sheet = _sheets.get_child(i)
		if sheet.visible:
			return sheet
	return null


## The cabinet as the model has it after the last month ({} for a game with none).
func _read_cabinet() -> Dictionary:
	if game == null:
		return {}
	return Cabinet.read(game, catalogue, play, func(lever: String) -> String: return str(game.capital_factor(lever)))


## What the changes waiting this month will cost in political capital.
func _reshuffle_waiting() -> float:
	var total := 0.0
	for post in _cabinet.get("posts", []):
		if _cabinet_picks.has(str(post["key"])):
			total += float(post["price"])
	return total


## The Cabinet sheet, while open, with what the political capital leaves for a change.
func _show_cabinet(capital: float) -> void:
	if not _cabinet_sheet.visible or _cabinet.is_empty():
		return
	var left := capital - _spending() - _reshuffle_waiting() if capital >= 0.0 else -1.0
	cabinet_panel.fixed = game_over()
	cabinet_panel.show_cabinet(_cabinet, _cabinet_picks, fmt.month_name(game.steps_done()).get_slice(" ", 0), left, _loyalty_next())


## Asks for next month as the game stands when the month, the model, the bills waiting
## or the cabinet's changes are not what it was last asked for.
func _ask_next_month() -> void:
	if (_cabinet.is_empty() and _party.is_empty()):
		return
	var now := _next_month_inputs()
	if now == _next_asked:
		return
	_next_asked = now
	_next_tag += 1
	game.request_next_month(str(_next_tag))


## What next month is asked for: the month, the model, the bills waiting and the
## cabinet's changes.
func _next_month_inputs() -> Array:
	return [game.steps_done(), _model_version, str(game.pending()), _params_set]


## Next month in: what each minister's loyalty will be, and the cabinet's changes waiting
## as the model will make them (a saved game's come back with it). A result for anything but the
## game as it stands now is dropped: one asked before a bill was cancelled, say, which came in after
## (it is asked for again). Only what shows next month is drawn again (the Cabinet sheet and the
## open card), and the whole screen only when the changes waiting are not what they were (after a
## load): a result coming in at its own time does not redraw the board.
func _take_next_month(event: Dictionary) -> void:
	if str(event.get("tag", "")) != str(_next_tag) or str(event.get("error", "")) != "":
		return
	if _next_month_inputs() != _next_asked:
		_ask_next_month()
		return
	_next_cells = event.get("cells", {})
	_next_rows = event.get("rows", {})
	var fresh: PackedFloat64Array = _next_cells.get("cabinet_fresh", PackedFloat64Array())
	var pick: PackedFloat64Array = _next_cells.get("cabinet_pick", PackedFloat64Array())
	var posts: Array = _cabinet.get("posts", [])
	var picks := _cabinet_picks.duplicate()
	if fresh.size() == posts.size() and pick.size() == posts.size():
		_cabinet_picks.clear()
		for i in posts.size():
			if fresh[i] >= 0.5 and int(pick[i]) != int(posts[i]["holder"]):
				_cabinet_picks[str(posts[i]["key"])] = int(pick[i])
	if _cabinet_picks != picks:
		_refresh()
		return
	var capital := _show_capital()
	_show_cabinet(capital)
	_show_party()
	_refresh_popup(game.pending(), capital)


## Each minister's loyalty next month (number -> loyalty) while changes wait ({} when
## none does, or next month is not in yet).
func _loyalty_next() -> Dictionary:
	if _cabinet_picks.is_empty() and game.pending().is_empty():
		return {}
	var loyalty: PackedFloat64Array = _next_cells.get("cabinet_loyalty", PackedFloat64Array())
	var out := {}
	for i in loyalty.size():
		out[i + 1] = loyalty[i]
	return out


## How the changes waiting move the loyalty of the ministers in post or coming in, next
## month, after the monthly cap: [{name (the surname), full, move, worse}], the largest first.
func _loyalty_moves() -> Array:
	var policy: PackedFloat64Array = _next_cells.get("cabinet_policy", PackedFloat64Array())
	var coming := _loyalty_next()
	if policy.is_empty() or coming.is_empty():
		return _party_moves()
	var sitting := {}
	for p in _cabinet.get("posts", []):
		sitting[int(p["holder"])] = true
	for number in _cabinet_picks.values():
		sitting[int(number)] = true
	var line := float(_cabinet.get("line", 35.0))
	var out := []
	for m in _cabinet.get("ministers", []):
		var i := int(m["number"]) - 1
		var move := roundf(policy[i]) if i < policy.size() else 0.0
		if not sitting.has(int(m["number"])) or move == 0.0:
			continue
		var next := float(coming.get(int(m["number"]), m["loyalty"]))
		var words: PackedStringArray = str(m["name"]).split(" ", false)
		out.append({"name": words[words.size() - 1] if not words.is_empty() else str(m["name"]), "full": str(m["name"]),
			"move": move, "worse": next < line and float(m["loyalty"]) >= line})
	out.sort_custom(func(a, b): return absf(float(a["move"])) > absf(float(b["move"])))
	return out + _party_moves()


## A minister from the back benches for `post` (0 leaves it empty), from next month.
func _cabinet_appoint(post: String, number: int) -> void:
	var error := str(game.set_params({"cabinet_pick_" + post: number}))
	if error != "":
		strip.show_line(error, true)
		return
	_cabinet_picks[post] = number
	_params_set += 1
	cabinet_panel.choosing = ""
	cabinet_panel.focus_post = post
	Sound.play("change")
	_refresh()


## A change waiting taken back: the post stays with its minister.
func _cabinet_undo(post: String) -> void:
	for p in _cabinet.get("posts", []):
		if str(p["key"]) == post:
			game.set_params({"cabinet_pick_" + post: int(p["holder"])})
	_cabinet_picks.erase(post)
	_params_set += 1
	cabinet_panel.focus_post = post
	Sound.play("withdraw")
	_refresh()


## The most empty posts named each on its own pennant.
const EMPTY_NAMED := 2


## A pennant for each restless minister in post: "Chancellor may resign in 3 months".
func _cabinet_flags() -> Array:
	var out := []
	if lost:
		return out  # out of office, no post waits for the player
	# An empty post waits for the player until it is filled (a pick waiting fills it).
	for p in _cabinet.get("posts", []):
		if int(p["holder"]) == 0 and not bool(p.get("closed", false)) and not _cabinet_picks.has(str(p["key"])):
			out.append({"key": "cabinet_empty_" + str(p["key"]), "text": "%s empty" % str(p["label"]), "tone": "ask",
				"cabinet": true, "post": str(p["key"])})
	# Many at once are one pennant, which opens the first: five ran off the strip's left edge and pushed every other word off it.
	if out.size() > EMPTY_NAMED:
		out[0]["text"] = "%d cabinet posts empty" % out.size()
		out.resize(1)
	for m in _cabinet.get("ministers", []):
		if not bool(m["restless"]) or int(m["post"]) < 0:
			continue
		var post: Dictionary = _cabinet["posts"][int(m["post"])]
		var months := int(m["months_left"])
		out.append({"key": "cabinet_" + str(m["key"]), "text": "%s may resign %s" % [str(post["label"]), Format.months_ahead(maxi(months, 1))],
			"since": " · %s, loyalty %d" % [str(m["name"]), floori(float(m["loyalty"]))], "tone": "bad", "cabinet": true})
	return out


## The cabinet's news in the month's report, against where it stood before (`was`):
## who resigned, who was appointed, who went over a scandal, and who turned restless. A
## restless minister still in post is named again, with the months left; only news opens the
## report (`news`).
func _cabinet_turns(was: Dictionary, first_change := 0) -> Array:
	var out := []
	if _cabinet.is_empty() or was.is_empty():
		return out
	# A scandal answered "let them go" in these months: its post's minister went over it.
	var let_go := false
	var changes := game.changes()
	for i in range(first_change, changes.size()):
		if str(changes[i]["lever"]).begins_with("scandal_") and int(changes[i]["value"]) == 1:
			let_go = true
	var scandal_post: Variant = game.latest("cabinet_scandal_post")
	var before := {}
	for m in was.get("ministers", []):
		before[int(m["number"])] = m
	for i in _cabinet["posts"].size():
		var post: Dictionary = _cabinet["posts"][i]
		var then: Dictionary = was["posts"][i] if i < was.get("posts", []).size() else {}
		var holder := int(post["holder"])
		var had := int(then.get("holder", holder))
		if had == holder:
			continue
		var label := str(post["label"])
		if bool(post.get("closed", false)):  # the department went, and the minister with it
			out.append(_cabinet_news(label, "post closed", "plain"))
			continue
		if had > 0:
			var gone: Dictionary = _cabinet["ministers"][had - 1]
			var name := str(gone["name"])
			if bool(gone["out"]) and not bool(before.get(had, {}).get("out", false)):
				if let_go and scandal_post != null and int(scandal_post) == i + 1:
					out.append(_cabinet_news(label, name + " let go", "bad"))
				else:
					out.append(_cabinet_news(label, name + " resigned", "bad", _cabinet["resign_cost"]))
			elif not bool(gone["out"]) and int(gone["post"]) < 0:
				out.append(_cabinet_news(label, name + " replaced", "plain"))
		if holder > 0:
			out.append(_cabinet_news(label, str(_cabinet["ministers"][holder - 1]["name"]) + " appointed", "good", then.get("price", 0.0)))
		else:
			out.append(_cabinet_news(label, "empty · bills %s" % Cabinet.Words.cost(float(post["factor"])), "bad"))
	for m in _cabinet["ministers"]:
		if not bool(m["restless"]) or int(m["post"]) < 0:
			continue
		var post: Dictionary = _cabinet["posts"][int(m["post"])]
		var line := _report_line("%s, %s" % [str(m["name"]), str(post["label"])], "may resign " + Format.months_ahead(maxi(int(m["months_left"]), 1)), "bad", "cabinet", ": ")
		line["news"] = not bool(before.get(int(m["number"]), {}).get("restless", false))
		out.append(line)
	return out


## A line of the cabinet's news, the post left and what became of it right; `price` is what it took
## from the political capital, a signed loss ("−10.0"), null for nothing.
func _cabinet_news(post: String, said: String, tone: String, price: Variant = null) -> Dictionary:
	var line := _report_line(post, said, tone, "cabinet", ": ")
	line["news"] = true
	if price != null:
		line["price"] = float(price)
		line["loss"] = true
	return line


## The minister whose post holds `lever`'s bills: {name, post, factor} ({} for none).
## An empty post is "No Chancellor", at the empty post's factor.
func minister_for(lever: String) -> Dictionary:
	if _cabinet.is_empty() or lever == "":
		return {}
	var factor := str(game.capital_factor(lever))
	if not factor.begins_with("cabinet_factor_"):
		return {}
	for p in _cabinet["posts"]:
		if "cabinet_factor_" + str(p["key"]) == factor:
			if bool(p.get("closed", false)):
				return {}
			var holder := int(p["holder"])
			var who := str(_cabinet["ministers"][holder - 1]["name"]) if holder > 0 else "No " + str(p["label"])
			return {"name": who, "post": str(p["label"]), "factor": float(p["factor"])}
	return {}


## The minister a scandal question concerns ("[b]Helen Marsh[/b], Chancellor"), or "" for
## a game with no cabinet, a question that is no scandal or a post that stands empty.
func scandal_minister(question: String) -> String:
	if _cabinet.is_empty() or not question.begins_with("scandal_"):
		return ""
	var at: Variant = game.latest("cabinet_scandal_post")
	if at == null or int(at) < 1 or int(at) > _cabinet["posts"].size():
		return ""
	var post: Dictionary = _cabinet["posts"][int(at) - 1]
	if int(post["holder"]) <= 0:
		return ""
	return "[b]%s[/b], %s" % [str(_cabinet["ministers"][int(post["holder"]) - 1]["name"]), str(post["label"])]


# ---------------------------------------------------------------------------- the party's base

## The party's base as the model has it after the last month ({} for a game with none).
func _read_party() -> Dictionary:
	if game == null:
		return {}
	return Party.read(game, catalogue)


## Where the party's standing will be next month with the changes waiting (below 0
## while none waits, or next month is not in yet).
func _party_next() -> float:
	if _party.is_empty() or (_cabinet_picks.is_empty() and game.pending().is_empty()):
		return -1.0
	var v: Variant = _next_rows.get("party_standing_new")
	return float(v) if v != null else -1.0


## The Parliament sheet's party block, each party's base groups and its places, drawn
## again only when they or next month's figure change (drawn on every refresh, the block's group
## links lost the keys' focus), and only while it is open.
func _show_party() -> void:
	if politics == null or politics.party_block == null or not _parliament_sheet.visible:
		return
	var now := [_party, _party_next()]
	if now == _party_shown:
		return
	_party_shown = now
	politics.show_party(_party, float(now[1]))


## What the changes waiting do to the party's standing next month, on the loyalty line
## under a policy's change: [{name "Party", full, move, worse, party}] ([] when it rounds to nought).
func _party_moves() -> Array:
	if _party.is_empty() or (game.pending().is_empty() and _cabinet_picks.is_empty()):
		return []
	var policy: Variant = _next_rows.get("party_policy")
	if policy == null or roundf(float(policy)) == 0.0:
		return []
	var line := float(_party.get("line", 30.0))
	var next := _party_next()
	var colours: Array = PoliticsPanel.BLOC_COLOURS
	return [{"name": "Party", "full": "Your party", "move": roundf(float(policy)), "party": true,
		"worse": next >= 0.0 and next < line and float(_party["standing"]) >= line,
		"colour": colours[int(_party["player"]) % colours.size()]}]


## A pennant while the party's standing is below the line: "Leadership challenge in 3
## months". It opens the Parliament sheet.
func _party_flags() -> Array:
	var words := Party.warning(_party)
	if words == "" or lost:
		return []
	return [{"key": "party_challenge_coming", "text": words, "since": " · Party %d" % floori(float(_party["standing"])), "tone": "bad", "party": true}]


## The party's news in the month's report, against where it stood before (`was`): its
## standing where it moved clearly ("Party 62 → 55"), a challenge coming, and a vote on your
## leadership won or lost. Only news opens the report (`news`); a warning still running is named again.
## Under a clear move, what moved it, each cause with its figure as the model
## added it up over the months from `first_step` ("Your laws: State or market  −4", "Leadership
## challenge  +30"), the answer to a challenge first and then the largest (`_party_causes`), so a
## fall is never unexplained and an answer's figure is the one its question's sheet gave.
func _party_turns(was: Dictionary, first_change := 0, first_step := -1) -> Array:
	var out := []
	if _party.is_empty() or was.is_empty():
		return out
	var now := floori(float(_party["standing"]))
	var then := floori(float(was["standing"]))
	var line := float(_party["line"])
	var crossed := (float(_party["standing"]) < line) != (float(was["standing"]) < line)
	var changes := game.changes()
	for i in range(first_change, changes.size()):
		var c: Dictionary = changes[i]
		if str(c["lever"]) == Party.QUESTION and int(c["value"]) == 2:
			# The vote's outcome beside the odds it was offered at ("lost · 27% chance of losing").
			var gone := bool(_party.get("out", false))
			var vote := _report_line("Vote on your leadership", "%s · %s chance of losing" % ["lost" if gone else "won", Party.odds({"odds": _party["faced"]})],
				"bad" if gone else "good", "party", ": ")
			vote["news"] = true
			out.append(vote)
	if bool(_party.get("out", false)):
		return out  # the party has a new leader: its standing with you is no longer news
	if absi(now - then) >= PARTY_CLEAR or crossed:
		# "Standing" under the heading "Party" (a row "Party" under "Party" said it twice).
		var moved := _report_line("Standing", "%d → %d" % [then, now], "good" if now > then else "bad", "party", "  ")
		moved["news"] = true
		out.append(moved)
		if first_step >= 0:
			for cause in _party_causes(first_step):
				out.append(_under_line(str(cause[0]), Format.signed(float(cause[1])), "good" if float(cause[1]) > 0.0 else "bad", "party", "  "))
	var words := Party.warning(_party)
	if words != "" and not lost:  # out of office, a challenge to come is no longer news
		var warn := _report_line(words, "Party %d" % now, "bad", "party", " · ")
		warn["news"] = Party.warning(was) == ""
		out.append(warn)
	return out


## A clear move in your approval over the months run from the month `first`: the
## move ("Your party  25.9% → 25.1%", under the heading Approval), then the APPROVAL_CAUSES vote terms that moved most in those
## months, each with its move in points, a link to its statistic where the board has one (else
## to Parliament, where every cause stands). Not news: the report opens for other things.
func _approval_turns(first: int) -> Array:
	var key := _approval_key()
	if lost or key == "" or first < 1 or play.get("politics", {}).get("approval_causes", []).is_empty():
		return []
	if backs_government(key) and government_changed_since(first):
		return []
	var values: PackedFloat64Array = game.series(key)
	if values.size() <= first or is_nan(values[first - 1]):
		return []
	var before := values[first - 1]
	var now := values[values.size() - 1]
	if absf(now - before) * 100.0 < APPROVAL_CLEAR:
		return []
	var out := [_report_line("Your party", "%s → %s" % [fmt.percent(before), fmt.percent(now)], "good" if now > before else "bad", "election", "  ")]
	for cause in approval_causes(first).slice(0, APPROVAL_CAUSES):
		var points := float(cause[1])
		out.append(_under_line(str(cause[0]), Format.signed(points, 1) + " pts", "good" if points > 0.0 else "bad",
			str(cause[2]) if str(cause[2]) != "" else "election", "  "))
	return out


## The months run at the election before the one held after `step` months (0 for
## none): the causes on election night count from it.
func _election_before(step: int) -> int:
	return _last_vote(mini(step, _elections().size()) - 1) + 1


## The causes of approval since the month `since`, for election night, as the vote
## was cast: no links, since the night's sheet stands over the board.
func _night_causes(since: int) -> Array:
	return approval_causes(since).map(func(c: Array) -> Array: return [c[0], c[1], ""])


## The width of election night's sheet with three columns of causes, at 100%.
const NIGHT_WIDTH := 1130.0

## The move in approval, in points, the month's report explains, and the most causes it names.
const APPROVAL_CLEAR := 0.5
const APPROVAL_CAUSES := 3

## How far past its usual and its course a figure has to go to stand under "Most affected" (1 is on them).
const ON_COURSE := 1.05


## The four figures under "Most affected", from the moves in order ([how far past its usual and its course, its line]).
## A figure that only keeps to its course gives way: rail journeys rose by the same 3.2 million every month, and a quiet
## month's report closed with them, month after month. The first stays, so that the section is never empty.
static func most_affected(moves: Array) -> Array:
	var news := moves.filter(func(m): return m[0] > ON_COURSE)
	return (moves.slice(0, 1) if news.is_empty() else news.slice(0, 4)).map(func(m): return m[1])


## What moved the party's standing over the months from `first` to the last one
## run, cause by cause, each the sum of the model's monthly figure for it, rounded to whole points:
## [[name, total]], the answer to a challenge first, then the `most` largest of the rest;
## none that rounds to nought.
func _party_causes(first: int, most := PARTY_CAUSES) -> Array:
	var answer := []
	var rest := []
	var last := game.steps_done()
	for cause in _party.get("causes", []):
		var values: PackedFloat64Array = game.series(str(cause[0]))
		var total := 0.0
		for i in range(maxi(first, 0), mini(last, values.size())):
			if not is_nan(values[i]):
				total += values[i]
		total = roundf(total)
		if total == 0.0:
			continue
		if str(cause[0]) == "party_part_relief" or str(cause[0]) == "events_party_now":  # an answer too
			answer.append([cause[1], total])
		else:
			rest.append([cause[1], total])
	rest.sort_custom(func(a, b): return absf(float(a[1])) > absf(float(b[1])))
	return answer + rest.slice(0, most)


## The most causes of a move the report names besides an answer.
const PARTY_CAUSES := 3
## And the most the sheet of a leadership lost names.
const LOST_CAUSES := 6


## The move in the party's standing the month's report names (a smaller one is the
## gauge's alone).
const PARTY_CLEAR := 3


const LOST_WIDTH := 900.0


## A vote on your leadership lost: the game ends as an election lost ends it, on a sheet
## with the verdict, the vote's outcome, the chance it was offered at, what moved the party, and the ways on.
func _announce_leadership() -> void:
	if lost or game.latest("party_out") != true:
		return
	_party = _read_party()  # the month's own (the screen reads it after the events)
	lost = true
	strip.show_line("Out of office", true, 0.0)
	Sound.play("election")
	_show_dialog("Leadership lost", "", null, LOST_WIDTH)
	var top := Palette.hbox(24, "leadership")
	var plate := plate_for("election_lost", "vote", "brick")
	if plate != null:
		plate.custom_minimum_size = Vector2(PoliticsPanel.PLATE_SIDE, PoliticsPanel.PLATE_SIDE)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		top.add_child(plate)
	var figures := Palette.hbox(32)
	figures.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The vote as it fell and the chance as the question gave it ("27%"), in its own words; then
	# the party's standing with you, from the game's start.
	var standing: PackedFloat64Array = game.series("party_standing_new")
	var said := [["Your government", PoliticsPanel.verdict_figure("Out of office", "bad")],
		["Vote on your leadership", PoliticsPanel.verdict_figure("Lost", "bad")],
		["Chance of losing", PoliticsPanel.verdict_figure(Party.odds({"odds": _party["faced"]}), "neither")]]
	if not standing.is_empty():
		said.append(["Your party", PoliticsPanel.verdict_figure("%d → %d" % [floori(standing[0]), floori(float(_party["standing"]))], "neither")])
	for pair in said:
		var column := VBoxContainer.new()
		column.add_child(Palette.caps(str(pair[0])))
		column.add_child(pair[1])
		figures.add_child(column)
	var words := Palette.vbox(12)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(figures)
	# What moved it, as election night says what moved the vote.
	var causes := _party_causes(0, LOST_CAUSES)
	if not causes.is_empty():
		words.add_child(Palette.caps("Your party since " + fmt.month_name(0)))
		var grid := Palette.grid(4, 24, 4, "party_causes")
		for cause in causes:
			grid.add_child(_term_cell(str(cause[0]), Palette.TEXT, false))
			grid.add_child(_term_cell(Format.signed(float(cause[1])), Palette.TEXT, true, "body", "good" if float(cause[1]) > 0.0 else "bad"))
		words.add_child(grid)
	top.add_child(words)
	_dialog.body.add_child(top)
	_dialog.add_action("New game", new_game, true).name = "new_game"
	_add_load()


## A leadership challenge's figures that the model states, for its question's sheet:
## what each answer gives the party's standing ("+30"; facing the vote "+20 if won")
## and the chance of losing your leadership ("35%" facing the vote; the sheet leaves the others empty). [] for any
## other question. (A look ahead would give the vote's own draw away.)
func _party_answers(name: String) -> Array:
	if name != Party.QUESTION or _party.is_empty():
		return []
	var relief: Array = _party["relief"]
	var party := PackedStringArray()
	var gains := []
	for v in relief:
		party.append(Format.signed(roundf(float(v))))
		gains.append(float(v))
	# Facing the vote gives it only if you win: "+20 if won".
	party[1] += " if won"
	var chance := float(_party["odds"])
	return [{"label": "Party", "texts": party, "d": gains, "better": "high"},
		{"label": "Chance of losing", "texts": PackedStringArray(["0%", Party.odds(_party), "0%"]), "d": [0.0, chance, 0.0], "better": "low", "chance": true}]


# ---------------------------------------------------------------------------- more questions

## The figures the model states for a question of models/uk/events, one an answer, for its
## sheet: [{label, texts, d, better}]: the party's standing, a minister's loyalty (and a second
## minister's), what a bill in the minister's areas costs, and the chance it goes wrong. The model
## writes each as `<question>_<kind>_<answer>`; [] for a question with none.
func _event_answers(name: String, count: int) -> Array:
	var out := []
	if game == null:
		return out
	for kind in _event_kinds(name):  # as many as the sheet has room for
		var texts := PackedStringArray()
		var d := []
		for k in range(1, count + 1):
			var v: Variant = game.latest("%s_%s_%d" % [name, kind, k])
			var x := float(v) if v != null else 0.0
			# How far the EU accepts a text is good or bad by the line it signs at.
			d.append(x - float(_deal().get("signs", 0.0)) if kind == "accept" else x)
			texts.append(_event_figure(kind, x))
		out.append({"label": _event_label(name, kind), "texts": texts, "d": d, "better": EVENT_BETTER.get(kind, "high"),
			"chance": kind in ["chance", "remain"], "level": kind == "accept", "yields": ECONOMY_KINDS.has(kind)})
	return out


## The questions of models/uk/events, and the kinds of figure the model states for them.
const EVENTS := "events_"
## "gdp" and "prices", what a Brexit answer leads to in the end against staying in.
## "partner", how far an answer moves the partners' support for the government.
## "deaths", the deaths above the usual a wave brings as an answer meets it.
## "accept", how far the EU accepts the deal's text an answer leaves, out of 100.
## "budget", what an answer costs a year once in full, in billions, where the money starts later.
## "defence", defence spending as a share of GDP with the answer, in the end.
## "emissions", how far an answer has cut emissions ten years on.
## "services" and "rate", what an answer does to public services in a year and to the interest on new government debt.
const EVENT_KINDS := ["party", "loyalty", "loyalty2", "bills", "rebels", "chance", "election", "majority", "accept", "exit", "remain", "barrier",
	"partner", "deaths", "budget", "defence", "emissions", "services", "rate", "gdp", "prices"]
## Which way is better for each kind of figure; "" for neither (exit day moving later
## and the chance Brexit is stopped are good to some and bad to others).
const EVENT_BETTER := {"bills": "low", "rebels": "low", "chance": "low", "exit": "", "remain": "", "barrier": "low", "prices": "low", "deaths": "low", "emissions": "low", "rate": "low"}


## One figure in its column's form: "+12" (party, loyalty, capital), "−25%" (what a bill
## costs, or the rebels on a bill), "30%" (a chance), "−1.5 pts" (the vote a pledge missed at the election costs).
func _event_figure(kind: String, v: float) -> String:
	match kind:
		"budget":
			return fmt.change({"money": true}, v * 1e9 * fmt.minor) if v != 0.0 else "0"
		"election":
			var said := Format.signed(v, 1)
			return said if Format.is_nought(said) else said + " pts"  # "pts", as every point of approval reads
		"bills", "rebels":
			return Format.signed(roundf(v * 100.0), 0) + "%"
		"chance", "remain":
			return Format.whole_percent(v)
		"barrier", "defence":  # A level of barriers to trade, or of defence against GDP, "7.5%"
			return Format.percent(v, 1)
		"gdp", "prices", "emissions", "services", "rate":  # A change against staying in, or against no answer, "−3.3%"
			return Format.percent_change(v, 1)
		"deaths":  # A count, "52,000"
			return Format.count_text(v)
		"accept":  # A score out of 100
			return "%d of 100" % roundi(v)
		"exit":  # How far an answer moves exit day
			var months := roundi(v)
			return Format.signed(months, 0) + (" month" if absi(months) == 1 else " months") if months != 0 else "0"
	return Format.signed(roundf(v), 0)


## A column's heading: "Party", "Loyalty" ("Marsh loyalty" where two ministers are named),
## "Bills cost", or the model's own label for a chance ("Chance of losing the seat").
func _event_label(name: String, kind: String) -> String:
	match kind:
		"party":
			return "Party"
		"bills":
			return "Bills cost"
		"chance", "election", "rebels", "majority", "accept", "exit", "remain", "barrier", "partner", "budget", "gdp", "prices", "deaths", "defence", "emissions", "services", "rate":
			return str(entries.get("%s_%s_1" % [name, kind], {}).get("label", "Chance"))
	if game.latest(name + "_loyalty2_1") == null:
		return "Loyalty"
	var who := _event_minister(name, kind == "loyalty2")
	return (who.get_slice(" ", who.get_slice_count(" ") - 1) + " loyalty") if who != "" else "Loyalty"


## The name of the minister a question names (`second`: its second minister), or "".
func _event_minister(name: String, second := false) -> String:
	var at: Variant = game.latest(name + ("_minister_2" if second else "_minister"))
	if _cabinet.is_empty() or at == null or int(at) < 1 or int(at) > _cabinet["ministers"].size():
		return ""
	return str(_cabinet["ministers"][int(at) - 1]["name"])


## The ministers a question names, as a scandal's are named: "[b]Sam Whitlock[/b], Health
## Secretary", and a second after " · "; one not in post is "on the back benches". "" for none.
func event_ministers(name: String) -> String:
	if not name.begins_with(EVENTS) or _cabinet.is_empty():
		return ""
	var said := PackedStringArray()
	for second in [false, true]:
		var at: Variant = game.latest(name + ("_minister_2" if second else "_minister"))
		if at == null or int(at) < 1 or int(at) > _cabinet["ministers"].size():
			continue
		var post := "on the back benches"
		for p in _cabinet["posts"]:
			if int(p["holder"]) == int(at):
				post = str(p["label"])
		said.append("[b]%s[/b], %s" % [str(_cabinet["ministers"][int(at) - 1]["name"]), post])
	return " · ".join(said)


## What an answer to a question of models/uk/events did in the month it was given (`step`),
## as the model has it, for the report under the answer: the party's standing ("Party  +12"), each
## minister's loyalty ("Sam Whitlock loyalty  +12"), the political capital ("−15"), and how a chance
## fell ("Seat held  30% chance"). The same figures the question's sheet stated.
func _event_outcomes(name: String, answer: int, step: int) -> Array:
	var out := []
	if not name.begins_with(EVENTS):
		# A question the model gives no such rows (a scandal): the cost its sheet stated.
		var cost := float(_answer_costs.get([name, step], 0.0))
		if roundf(cost) != 0.0:
			out.append(_under_line("Political capital", Format.signed(roundf(cost), 0), "good" if cost > 0.0 else "bad", "answer:%s:%d" % [name, answer], "  "))
		return out
	var at := func(row: String) -> Variant:
		var values: PackedFloat64Array = game.series(row)
		return values[step] if step >= 0 and step < values.size() and not is_nan(values[step]) else null
	var key := "answer:%s:%d" % [name, answer]
	# [what moved, the row that holds by how much]
	var parts := [["Party", "_party_done"], ["Partners", "_partner_done"]]
	for second in [false, true]:
		var who := _event_minister(name, second)
		if who != "":
			parts.append([who + " loyalty", "_loyalty2_done" if second else "_loyalty_done"])
	parts.append(["Political capital", "_capital_done"])
	for part in parts:
		var by: Variant = at.call(name + part[1])
		if by != null and roundf(float(by)) != 0.0:
			out.append(_under_line(part[0], Format.signed(roundf(float(by)), 0), "good" if float(by) > 0.0 else "bad", key, "  "))
	# A vote on the deal this answer put ("Deal passed  +4"), and exit day where it moved.
	var vote_words: Array = play.get("events", {}).get("vote", [])
	var passed: Variant = at.call("events_passed_now")
	var lost_vote: Variant = at.call("events_lost_now")
	if game.latest(name + "_majority_1") != null and vote_words.size() == 2 and passed != null and lost_vote != null \
			and (float(passed) >= 0.5 or float(lost_vote) >= 0.5):
		var won := float(passed) >= 0.5
		out.append(_under_line(str(vote_words[0] if won else vote_words[1]), Format.signed(roundf(float(at.call("events_vote_majority"))), 0), "good" if won else "bad", key, "  "))
	# A state's row holds its value after the month: exit day before the answer is the month before's.
	var exits: PackedFloat64Array = game.series("events_exit_month")
	var exit_was: Variant = exits[step - 1] if step >= 1 and step - 1 < exits.size() and not is_nan(exits[step - 1]) else null
	var exit_now: Variant = at.call("events_exit_month")
	if game.latest(name + "_exit_1") != null and exit_was != null and exit_now != null and int(exit_now) != int(exit_was):
		out.append(_under_line("Exit day", fmt.month_name(int(exit_now)), "plain", key, "  "))
	# A second referendum called, and its month.
	var vote_at: Variant = at.call("events_referendum_month")
	var called: Variant = at.call(name + "_remain_done")
	if called != null and float(called) > 0.0 and vote_at != null and int(vote_at) > 0:
		out.append(_under_line("Second referendum", fmt.month_name(int(vote_at)), "plain", key, "  "))
	var chance: Variant = at.call(name + "_chance_done")
	var words: Array = play.get("events", {}).get("outcomes", {}).get(name, [])
	if chance != null and float(chance) > 0.0 and words.size() == 2:
		var lost: Variant = at.call(name + "_lost")
		var bad := lost != null and float(lost) >= 0.5
		out.append(_under_line(str(words[1] if bad else words[0]), Format.whole_percent(float(chance)) + " chance", "bad" if bad else "good", key, ": "))
		out[-1]["chance"] = true  # news, where the rest of an answer was stated before it was given
	return out


## The parties whose base a group is, for its card's tags: [{label, colour}], the
## player's party first ([] for a game without the party's base).
func _group_bases(key: String) -> Array:
	if _party.is_empty():
		return []
	var group := key.trim_prefix("group:")
	var labels: PackedStringArray = game.cells(str(politics.settings.get("intention", ""))).get("labels", PackedStringArray())
	var keys: Dictionary = _party.get("base_keys", {})
	var player := int(_party["player"])
	var order: Array = [player]
	for b in keys:
		if int(b) != player:
			order.append(int(b))
	var out := []
	for b in order:
		if keys.has(b) and b < labels.size() and (keys[b] as Array).has(group):
			out.append({"label": labels[b], "colour": PoliticsPanel.BLOC_COLOURS[b % PoliticsPanel.BLOC_COLOURS.size()]})
	return out
