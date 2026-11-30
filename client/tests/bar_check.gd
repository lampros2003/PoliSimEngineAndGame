extends SceneTree
## Stage S17.1: the top bar as the window narrows (models/uk/scenarios/2025.toml, three months
## in, so every figure carries its change). At 2560 wide everything shows: every headline
## figure, the search field open, every button's words. Narrowed ten pixels at a time to the
## smallest window (1200), the bar never needs more room than the window has, and what gives
## way does so in the stated order and never out of it: the buttons' words first, then the
## search field to its button, then the figures one at a time in the order of `[play]
## give_way`, and last Add policy's words; approval and political capital never. At 1920
## wide every headline figure still shows. Widened again, everything comes back.
## Stage S26: with a mod on, the kicker's count of mods ("UNITED KINGDOM · 1 MOD") is the first
## to give way, before the buttons' words: at 1366x768 with the dog licence on, the name stands
## alone and whole and every figure the bar holds without the mod is still there; at 1920x1080
## every figure shows; at 2560 the count shows too.
## With the field shut to its button, "/" opens it to type in (a figure gives way to it if
## it must) and Esc shuts it again. With bills waiting that cost more than there is (the
## widest the capital gets) the bar still fits at every width.
## Stage S27: the bar is fitted at its fullest, so at 1366, 1440, 1600 and 1920 wide the set of
## headline figures is the same in month one, in month two (the approval's change showing), with
## a bill waiting, with the bills short, and with a question waiting ("Decide"): Unemployment
## stood on the bar in January and left it in February.

const WIDEST := 2560
const ALL_FIGURES := 1920  # every headline figure shows at this width and wider
const NARROWEST := 1200  # the smallest window the project allows (window/size/min_width)

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	root.size = Vector2i(WIDEST, 1440)
	await _frames(6)
	var steady := await _same_figures()
	if steady != "":
		return _fail(steady)
	for month in 3:
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
		await _settle()
		main.advance(1)
		await _settle()
	main.report.dismiss()
	await _settle()
	var order: Array = main.play.get("give_way", [])
	if order.is_empty():
		return _fail("the scenario states no order for the figures to give way in")
	var state: Dictionary = main.bar_state()
	if not state["words"] or not state["search"] or not state["hidden"].is_empty() or not state["add_words"]:
		return _fail("at %d wide the bar has given way: %s" % [WIDEST, state])
	if int(ProjectSettings.get_setting("display/window/size/min_width")) != NARROWEST:
		return _fail("the smallest window is %s wide, the check narrows to %d" % [ProjectSettings.get_setting("display/window/size/min_width"), NARROWEST])
	for key in main._chip:
		if not (main._chip[key]["button"] as Control).is_visible_in_tree():
			return _fail("at %d wide %s does not show" % [WIDEST, key])
	# Narrowing: the order of giving way, and the bar inside the window at every width.
	var steps := PackedStringArray()
	var last := {"words": true, "search": true, "hidden": 0}
	for pass_name in ["at rest", "with the capital short"]:
		if pass_name == "with the capital short":
			await _width(WIDEST)
			main.type_lever("basic_rate", 50.0)
			main.type_lever("vat_rate", 35.0)
			main.close_popup()
			await _settle()
			if not main._capital_short:
				return _fail("two large bills did not leave the capital short")
			last = {"words": true, "search": true, "hidden": 0}
		for width in range(WIDEST, NARROWEST - 1, -10):
			await _width(width)
			state = main.bar_state()
			var needs: float = (main._bar.get_child(0) as Control).get_combined_minimum_size().x + main._bar.get_theme_stylebox("panel").get_minimum_size().x
			if needs > width + 0.5 or main._bar.size.x > width + 0.5:
				return _fail("%s at %d wide the bar needs %.0f (it is %.0f wide): %s" % [pass_name, width, needs, main._bar.size.x, state])
			var hidden: PackedStringArray = state["hidden"]
			# The stated order, as far as it has gone; and nothing given back while narrowing.
			if Array(hidden) != order.slice(0, hidden.size()):
				return _fail("%s at %d wide the figures gone are %s, not the first of %s" % [pass_name, width, hidden, order])
			if not hidden.is_empty() and (state["words"] or state["search"]):
				return _fail("%s at %d wide a figure gave way before the words and the search field: %s" % [pass_name, width, state])
			if width >= ALL_FIGURES and not hidden.is_empty():
				return _fail("%s at %d wide a headline figure has given way: %s" % [pass_name, width, hidden])
			if not state["add_words"] and hidden.size() < main._chip.size() - 1:
				return _fail("%s at %d wide Add policy lost its words before the last figure gave way: %s" % [pass_name, width, state])
			if not state["search"] and state["words"]:
				return _fail("%s at %d wide the search field shut before the buttons lost their words" % [pass_name, width])
			if (state["words"] and not last["words"]) or (state["search"] and not last["search"]) or hidden.size() < int(last["hidden"]):
				return _fail("%s narrowing to %d wide something came back: %s after %s" % [pass_name, width, state, last])
			for vital in [main._capital, main._chip[main._approval_key()]["button"]]:
				var rect: Rect2 = (vital as Control).get_global_rect()
				if not (vital as Control).is_visible_in_tree() or rect.position.x < 0.0 or rect.end.x > width:
					return _fail("%s at %d wide approval or capital is not on the bar: %s" % [pass_name, width, rect])
			if pass_name == "at rest":
				if last["words"] and not state["words"]:
					steps.append("the words at %d" % width)
				if last["search"] and not state["search"]:
					steps.append("the search field at %d" % width)
				for i in range(int(last["hidden"]), hidden.size()):
					steps.append("%s at %d" % [main._key_label(hidden[i]), width])
			last = {"words": state["words"], "search": state["search"], "hidden": hidden.size()}
		if pass_name == "at rest" and (last["words"] or last["search"]):
			return _fail("at %d wide nothing had to give way: the check proves nothing (%s)" % [NARROWEST, last])
	main.game.cancel_lever("basic_rate")
	main.game.cancel_lever("vat_rate")
	await _settle()
	# The search field as its button: "/" opens it, Esc shuts it.
	await _width(1366)
	if main.bar_state()["search"] or not main.search.is_button() or main.search.size.x > main.search.BUTTON + 0.5:
		return _fail("at 1366 wide the search field is not its button: %s, %.0f wide" % [main.bar_state(), main.search.size.x])
	var shown_before: int = main.bar_state()["hidden"].size()
	await _key(KEY_SLASH)
	await _frames(6)
	if not main.search.has_focus() or main.search.is_button() or main.search.size.x < main.search.NARROW - 0.5:
		return _fail("\"/\" did not open the search field: focus %s, %.0f wide" % [main.search.has_focus(), main.search.size.x])
	var needs_open: float = (main._bar.get_child(0) as Control).get_combined_minimum_size().x + main._bar.get_theme_stylebox("panel").get_minimum_size().x
	if needs_open > 1366.5:
		return _fail("with the search field open at 1366 the bar needs %.0f" % needs_open)
	var gave: int = main.bar_state()["hidden"].size() - shown_before
	await _key(KEY_ESCAPE)
	await _frames(6)
	if main.search.has_focus() or not main.search.is_button() or main.bar_state()["hidden"].size() != shown_before:
		return _fail("Esc did not shut the search field to its button: %s" % [main.bar_state()])
	# Stage S18: a sheet opened and shut fits the bar afresh with nothing on it changed, and
	# every piece of the bar keeps its own place (the search's button was left as wide as its
	# field, lying over Add policy).
	for sheet in ["parliament", "budget"]:
		main.open_overlay(sheet)
		await _frames(8)
		var over := _overlapping()
		if over != "":
			return _fail("with the %s sheet open at 1366 wide %s" % [sheet, over])
		main.close_overlay()
		await _frames(8)
		over = _overlapping()
		if over != "":
			return _fail("with the %s sheet shut again at 1366 wide %s" % [sheet, over])
	# Widened again: everything back.
	await _width(WIDEST)
	state = main.bar_state()
	if not state["words"] or not state["search"] or not state["hidden"].is_empty():
		return _fail("widened to %d the bar has not come back: %s" % [WIDEST, state])
	while main.effects_running:
		await process_frame
	# Stage S26: the count of mods gives way first. The same game with the dog licence on.
	await _width(1366)
	var without_mod: PackedStringArray = main.bar_state()["hidden"]
	main.start(main.scenario_path, PackedStringArray([main.find_folder("mods/dog_licence")]))
	await _settle()
	for month in 3:
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
		await _settle()
		main.advance(1)
		await _settle()
	main.report.dismiss()
	await _width(WIDEST)
	await _frames(4)
	state = main.bar_state()
	if not state["mods"] or not main._country.text.ends_with(" · 1 MOD") or not state["hidden"].is_empty():
		return _fail("with the mod on at %d wide the bar reads '%s': %s" % [WIDEST, main._country.text, state])
	await _width(1920)
	await _frames(4)
	if not main.bar_state()["hidden"].is_empty():
		return _fail("with the mod on at 1920 wide a headline figure gave way: %s" % [main.bar_state()])
	await _width(1366)
	await _frames(4)
	state = main.bar_state()
	if state["mods"] or main._country.text != "UNITED KINGDOM" or Array(state["hidden"]) != Array(without_mod) \
			or main._country.size.x + 0.5 < main._country.custom_minimum_size.x or not main.title_text().begins_with("UNITED KINGDOM · 1 MOD") \
			or main._country.accessibility_name != "UNITED KINGDOM · 1 MOD":
		return _fail("with the mod on at 1366 wide the kicker reads '%s' and the bar %s (without the mod: %s)" % [main._country.text, state, without_mod])
	var mods_went := 0
	for width in range(WIDEST, NARROWEST - 1, -10):
		await _width(width)
		state = main.bar_state()
		if state["mods"] and (not state["words"] or mods_went > 0):
			return _fail("with the mod on at %d wide the count of mods came after the buttons' words, or came back: %s" % [width, state])
		if not state["mods"] and mods_went == 0:
			mods_went = width
	print("top bar: at %d wide every headline figure, the search field and every button's words; narrowed to %d in the stated order and never out of it (%s), every headline figure still there at %d, the bar inside the window at every width, also with the capital short; approval and capital on it throughout; \"/\" opens the search's button (%d figure%s giving way to it at 1366) and Esc shuts it; no piece over another with a sheet opened and shut; all back at %d; with a mod on, its count the first to give way (at %d; the name alone at 1366, every figure kept); the same figures in month one, month two, with a bill waiting, the bills short and a question waiting (%s)" % [
		WIDEST, NARROWEST, ", ".join(steps), ALL_FIGURES, gave, "" if gave == 1 else "s", WIDEST, mods_went, "; ".join(_steady)])
	quit(0)


## Stage S27: the headline figures on the bar at each of four widths, in five states of the game,
## the same in all; "" when they are, else what differed.
func _same_figures() -> String:
	var seen := {}
	var states := ["month one", "month two", "a bill waiting", "the bills short", "a question waiting"]
	for state in states:
		match state:
			"month one":
				main.advance(1)
			"month two":
				main.advance(1)
			"a bill waiting":
				main.type_lever("basic_rate", 22.0)
				main.close_popup()
			"the bills short":
				main.type_lever("basic_rate", 50.0)
				main.type_lever("vat_rate", 35.0)
				main.close_popup()
			"a question waiting":
				main.game.cancel_lever("basic_rate")
				main.game.cancel_lever("vat_rate")
				await _settle()
				for i in 40:
					if not main.unanswered_dilemmas().is_empty():
						break
					main.advance(1)
					await _settle()
				if main.unanswered_dilemmas().is_empty():
					return "no question came in forty months"
				if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog):
					main.dilemma_dialog.close()
		await _settle()
		main.report.dismiss()
		if state == "the bills short" and not main._capital_short:
			return "two large bills did not leave the capital short: costs %s, falls %s, capital %s, pending %s" % [main._costs, main._falls, main.game.latest("political_capital"), main.game.pending()]
		if state == "a question waiting" and main._advance[0].text != "Decide":
			return "Next month does not say Decide with a question waiting"
		for width in [1366, 1440, 1600, 1920]:
			await _width(width)
			var shown := PackedStringArray()
			for key in main._chip:
				if (main._chip[key]["button"] as Control).is_visible_in_tree():
					shown.append(str(key))
			if not seen.has(width):
				seen[width] = [state, shown]
			elif seen[width][1] != shown:
				return "at %d wide the headline figures are %s in %s and %s with %s" % [width, seen[width][1], seen[width][0], shown, state]
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 1)
	await _settle()
	_steady = seen.keys().map(func(w): return "%d: %s" % [w, ", ".join(seen[w][1])])
	# The rest of the check plays from a new game, as before (its bills must still be short).
	main.start(main.scenario_path)
	await _settle()
	await _width(WIDEST)
	return ""


var _steady: Array = []


## Two pieces of the bar that lie over one another, in words, or "": each piece that shows
## must end where the next begins, and the search's button be no wider than a button.
func _overlapping() -> String:
	var row: Control = main._bar.get_child(0)
	var before: Control = null
	for child in row.get_children():
		var piece := child as Control
		if piece == null or not piece.is_visible_in_tree():
			continue
		if before != null and before.get_global_rect().end.x > piece.get_global_rect().position.x + 0.5:
			return "%s (to %.0f) lies over %s (from %.0f)" % [before.name, before.get_global_rect().end.x, piece.name, piece.get_global_rect().position.x]
		before = piece
	if main.search.is_button() and main.search.size.x > main.search.BUTTON + 0.5:
		return "the search's button is %.0f wide" % main.search.size.x
	return ""


func _width(width: int) -> void:
	root.size = Vector2i(width, 1440 if width > 1920 else (1080 if width >= 1600 else 768))
	await _frames(4)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = 47 if code == KEY_SLASH and pressed else 0
		event.pressed = pressed
		root.push_input(event)
	await process_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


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
