extends SceneTree
## Stage S29: the size of the text. The Menu offers "Size of the text" beside the size of the
## screen, each size of Palette.TEXT_SIZES, the largest the window holds enabled; choosing one
## applies it at once (a card's words, a sheet's, the strip's line and a tooltip grow; the top
## bar's and the board's do not); it is kept in user://settings.cfg and found again when the scene
## starts again. At the largest size on a 1366x768 window a chosen few states fit as folds_check
## measures them (the card inside the window and under the top bar, nothing poking out of its
## sides, no label narrower than its words, no button's words cut, a card taller than its room
## scrolling under its head with the sign that it does): a policy with a bill waiting, a
## statistic with a fold open, the Budget, Parliament's parties, a question's sheet with its
## figures, the month's report; and a tooltip, the keyboard's and the pointer's, no wider than
## the window. It composes with the size of the screen: a policy, the Budget, Parliament and Add
## policy fit a 1920x1080 window at 125% with the text at 130%, a 1260x720 window at 130% (the
## least that size is offered on) and the least window the screen leaves (1200x700) at 115%.
## And the rule that keeps it so: no script in client/scripts sets a size of type but
## palette.gd's one function (Palette.type_size, set on a control by Palette.set_type).
## The settings file is put back as it was.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const VIEW := Vector2i(1366, 768)

var main: Control
var _faults := PackedStringArray()
var _kept_settings := ""
var _had_settings := false
var _states := 0
var _names := PackedStringArray()


func _initialize() -> void:
	var lint := _lint()
	for line in lint:
		_faults.append(line)
	_had_settings = FileAccess.file_exists("user://settings.cfg")
	if _had_settings:
		_kept_settings = FileAccess.get_file_as_string("user://settings.cfg")
	await _run()
	_put_back_settings()
	if not _faults.is_empty():
		for line in _faults:
			push_error(line)
		print("text: %d faults" % _faults.size())
		quit(1)
		return
	print("text: sizes %s offered in the Menu, %d%% applied at once and kept across a restart; %d states fit (%s), at %d%% on %dx%d unless said; tooltips inside the window; no size of type set outside Palette.type_size in %d scripts" % [
		", ".join(Palette.TEXT_SIZES.map(func(f): return "%d%%" % roundi(f * 100.0))), roundi(_largest() * 100.0),
		_states, ", ".join(_names), roundi(_largest() * 100.0), VIEW.x, VIEW.y, _scripts_read])
	quit(0)


func _largest() -> float:
	return float(Palette.TEXT_SIZES[-1])


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.size = VIEW
	root.content_scale_factor = 1.0
	await _settle()
	await _resized()
	# The setting is offered: beside the size of the screen, every size, the largest enabled here.
	var menu: PopupMenu = main._menu.get_popup()
	var at_screen := -1
	var at_text := -1
	for i in menu.item_count:
		if menu.get_item_text(i) == "Size of the screen":
			at_screen = i
		if menu.get_item_text(i) == "Size of the text":
			at_text = i
	if at_text < 0 or at_text != at_screen + 1:
		_faults.append("the Menu has no \"Size of the text\" beside \"Size of the screen\" (items %d and %d)" % [at_screen, at_text])
		return
	var texts: PopupMenu = menu.get_node("text_size")
	var offered := PackedStringArray()
	for i in texts.item_count:
		offered.append(texts.get_item_text(i))
		if texts.is_item_disabled(i):
			_faults.append("%s is not offered on a %dx%d window" % [texts.get_item_text(i), VIEW.x, VIEW.y])
	if offered != PackedStringArray(Palette.TEXT_SIZES.map(func(f): return "%d%%" % roundi(f * 100.0))):
		_faults.append("the sizes of text offered are %s" % [offered])
	if not texts.is_item_checked(0) or not is_equal_approx(main.text_size(), 1.0):
		_faults.append("the game does not start at 100%% (%.2f)" % main.text_size())
	# What does not grow, and what does, before and after.
	var date_px: int = main._date.get_theme_font_size("font_size")
	var bar_label_px: int = main._country.get_theme_font_size("font_size")
	main.open_node("policy:income_tax")
	await _open()
	var title_before := _title_px()
	var tip_before: int = main.get_theme_font_size("font_size", "TooltipLabel")
	# Chosen as the player chooses it: the Menu's item.
	texts.id_pressed.emit(texts.get_item_id(texts.item_count - 1))
	await _open()
	if not is_equal_approx(main.text_size(), _largest()):
		_faults.append("choosing %s left the text at %.2f" % [offered[-1], main.text_size()])
		return
	if not texts.is_item_checked(texts.item_count - 1):
		_faults.append("the Menu does not mark %s as chosen" % offered[-1])
	if not main.popup.is_open() or _title_px() != roundi(title_before * _largest()):
		_faults.append("the open card's title is %d px at %s, was %d" % [_title_px(), offered[-1], title_before])
	if main.get_theme_font_size("font_size", "TooltipLabel") != roundi(tip_before * _largest()):
		_faults.append("a tooltip's words did not grow (%d px)" % main.get_theme_font_size("font_size", "TooltipLabel"))
	if main._date.get_theme_font_size("font_size") != date_px or main._country.get_theme_font_size("font_size") != bar_label_px:
		_faults.append("the top bar's words grew with the text")
	if main.strip.get("_line").get_theme_font_size("font_size") != Palette.type_size("body"):
		_faults.append("the strip's line did not grow")
	main.close_popup()
	await _settle()
	# Kept: in the settings file, and found again when the scene starts again.
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") != OK or not is_equal_approx(float(config.get_value("ui", "text_size", 0.0)), _largest()):
		_faults.append("the size of text is not kept in user://settings.cfg")
	main.queue_free()
	await process_frame
	await process_frame
	main = load("res://main.tscn").instantiate()
	main.keep_text = true  # a run without a display starts at 100% unless it asks for the kept size
	root.add_child(main)
	await _settle()
	await _resized()
	if not is_equal_approx(main.text_size(), _largest()):
		_faults.append("the scene started again at %.2f, not the kept %.2f" % [main.text_size(), _largest()])
		return
	await _states_fit()
	await _tooltips()
	await _composed()


# ---------------------------------------------------------------------------- the states

func _states_fit() -> void:
	main.advance(1)
	await _settle()
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 1)
	await _settle()
	main.report.dismiss()
	main.board.input_enabled = false
	# A policy with a bill waiting.
	main.open_node("policy:income_tax")
	await _open()
	main.type_lever("basic_rate", 23.0)
	await _open()
	await _state("policy with a bill waiting", main.popup.card)
	main.game.cancel_lever("basic_rate")
	main.close_popup()
	await _settle()
	# A statistic with a fold open: "What moves it most" (once the effects table is in), and "Who
	# gains, who loses".
	var effects_by := Time.get_ticks_msec() + 60000
	while (main.effects_running or main.board.effects.is_empty()) and Time.get_ticks_msec() < effects_by:
		await process_frame
	for key in ["indicator:unemployment_rate", "indicator:poverty_rate"]:
		main.open_node(key)
		await _open()
		var opened := 0
		for box in main.popup.card.find_children("fold_*", "VBoxContainer", true, false):
			if not box.has_meta("fold") or not (box as Control).is_visible_in_tree():
				continue
			if str(box.name) in ["fold_what_moves_it_most", "fold_who_gains_who_loses"]:
				if not (box.get_child(1) as Control).visible:
					(box.get_child(0) as Button).pressed.emit()
					await _open()
				opened += 1
				await _state("%s, %s open" % [key.trim_prefix("indicator:"), str(box.name).trim_prefix("fold_")], main.popup.card)
		if opened == 0:
			_faults.append("%s has no fold to open" % key)
		main.close_popup()
		await _settle()
	# The Budget; Parliament with its parties.
	main.open_overlay("budget")
	await _open()
	await _state("the Budget", main._budget_sheet.card)
	main.close_overlay()
	await _settle()
	main.open_overlay("parliament")
	await _open()
	for box in main._parliament_sheet.card.find_children("fold_*", "VBoxContainer", true, false):
		if str(box.name).contains("part") and box.has_meta("fold") and not (box.get_child(1) as Control).visible:
			(box.get_child(0) as Button).pressed.emit()
			await _open()
	await _state("Parliament's parties", main._parliament_sheet.card)
	main.close_overlay()
	await _settle()
	# A question's sheet with its figures: the UK's first, a year on.
	main.advance(12)
	await _settle()
	if main.dilemma_dialog == null or not is_instance_valid(main.dilemma_dialog) or not main.dilemma_dialog.visible:
		for d in main.unanswered_dilemmas():
			main.ask_dilemma()
			break
		await _open()
	if main.answer_figures == null or not is_instance_valid(main.answer_figures):
		_faults.append("no question was put in a year (month %d)" % main.game.steps_done())
	else:
		var until := Time.get_ticks_msec() + 30000
		while main.answer_figures.measuring and Time.get_ticks_msec() < until:
			await process_frame
		await _open()
		if main.answer_figures.measuring:
			_faults.append("the question's figures never came")
		await _state("a question with its figures", main.dilemma_dialog.card)
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
		await _settle()
	# The month's report.
	main.report.reopen()
	await _open()
	if not main.report.visible:
		_faults.append("the month's report could not be opened again")
	else:
		await _state("the month's report", main.report)
	main.report.dismiss()
	await _settle()


## The size of text with the size of the screen: a 1920x1080 window at 125% and the text at 130%;
## the least windows 130% and 115% are offered on (main.gd TEXT_ROOM).
func _composed() -> void:
	for spec in [[Vector2i(1920, 1080), 1.25, 1.3], [Vector2i(1260, 720), 1.0, 1.3], [Vector2i(1200, 700), 1.0, 1.15]]:
		root.size = spec[0]
		await _frames(2)
		main.set_ui_scale(spec[1])
		main.set_text_size(spec[2])
		await create_timer(0.4).timeout
		await _frames(4)
		var logical: Vector2 = main.get_viewport_rect().size
		_where = "text %d%%, %dx%d, screen %d%% (%.0fx%.0f)" % [roundi(spec[2] * 100.0), spec[0].x, spec[0].y, roundi(spec[1] * 100.0), logical.x, logical.y]
		if not is_equal_approx(main.text_size(), spec[2]):
			_faults.append("%s: the text is at %.2f, not %.2f" % [_where, main.text_size(), spec[2]])
			continue
		main.open_node("policy:income_tax")
		await _open()
		await _state("a policy", main.popup.card)
		main.close_popup()
		await _settle()
		for which in ["budget", "parliament"]:
			main.open_overlay(which)
			await _open()
			await _state("the " + which, main._budget_sheet.card if which == "budget" else main._parliament_sheet.card)
			main.close_overlay()
			await _settle()
		main.open_add_policy()
		await _open()
		await _state("Add policy", main._add_sheet.card)
		main.close_overlay()
		await _settle()
	main.set_ui_scale(1.0)
	_where = ""


## One state, measured as folds_check measures it, and the sign that it scrolls where it does.
var _where := ""


func _state(name: String, card: Control) -> void:
	_states += 1
	_names.append(name + (" (%s)" % _where if _where != "" else ""))
	var tag := "%s at %d%%, %s" % [name, roundi(main.text_size() * 100.0), _where if _where != "" else "%dx%d" % [VIEW.x, VIEW.y]]
	var until := Time.get_ticks_msec() + 2000
	while not card.scale.is_equal_approx(Vector2.ONE) and Time.get_ticks_msec() < until:
		await process_frame
	var rect := card.get_global_rect()
	var view := Rect2(Vector2.ZERO, main.get_viewport_rect().size)
	if rect.position.x < 0.0 or rect.end.x > view.end.x + 0.5 or rect.end.y > view.end.y + 0.5 or rect.position.y < main.BAR_HEIGHT - 0.5:
		_faults.append("%s: the card %s is outside the window or over the top bar" % [tag, rect])
	for c in card.find_children("*", "Control", true, false):
		var control := c as Control
		if not control.is_visible_in_tree() or control.size.x <= 0.0 or _scrolled_away(control):
			continue
		var r := control.get_global_rect()
		if r.position.x < rect.position.x - 1.0 or r.end.x > rect.end.x + 1.0:
			_faults.append("%s: %s pokes out of the card's sides (%.0f to %.0f, the card %.0f to %.0f)" % [tag, control.name, r.position.x, r.end.x, rect.position.x, rect.end.x])
		if control is Label:
			var label := control as Label
			if label.text.strip_edges() != "" and label.autowrap_mode == TextServer.AUTOWRAP_OFF and not label.clip_text \
					and label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and label.size.x + 0.5 < label.get_minimum_size().x:
				_faults.append("%s: \"%s\" has %.0f px, its words need %.0f" % [tag, label.text.left(40), label.size.x, label.get_minimum_size().x])
		elif control is Button:
			var button := control as Button
			if button.text.strip_edges() != "" and not button.clip_text and button.size.x + 0.5 < button.get_minimum_size().x:
				_faults.append("%s: the button \"%s\" has %.0f px, its words need %.0f" % [tag, button.text.left(40), button.size.x, button.get_minimum_size().x])
	# A card taller than its room scrolls under its head, and says so.
	for s in card.find_children("*", "ScrollContainer", true, false):
		var scroll := s as ScrollContainer
		if not scroll.is_visible_in_tree():
			continue
		var bar := scroll.get_v_scroll_bar()
		var more := card.find_child("more_below", true, false)
		if bar.max_value - bar.page > 1.0 and more != null and scroll.scroll_vertical == 0 and not bool(more.call("showing")):
			_faults.append("%s: it scrolls and shows no sign of it" % tag)


func _scrolled_away(control: Control) -> bool:
	var r := control.get_global_rect()
	var up := control.get_parent()
	while up != null and up is Control:
		if (up is ScrollContainer or (up as Control).clip_contents) and not (up as Control).get_global_rect().grow(1.0).intersects(r):
			return true
		up = up.get_parent()
	return false


func _title_px() -> int:
	var card: Control = main.popup.card
	for c in card.find_children("*", "Label", true, false):
		if (c as Label).theme_type_variation == "Title":
			return (c as Label).get_theme_font_size("font_size")
	return 0


# ---------------------------------------------------------------------------- tooltips

## The keyboard's tooltip and the pointer's, on words longer than any tooltip of the game's.
func _tooltips() -> void:
	var words := "A tooltip as long as a long description of a policy, its history and its effects " .repeat(4)
	var holder := Button.new()
	holder.text = "Tip"
	main.add_child(holder)
	holder.position = Vector2(VIEW.x - 80, 200)
	Focus.tip(holder, words)
	Focus._show_tip(holder)
	await process_frame
	var tip := Focus.tip_rect()
	if tip.size.x <= 0.0 or tip.position.x < 0.0 or tip.end.x > VIEW.x + 0.5:
		_faults.append("the keyboard's tooltip stands at %s on a window %d across" % [tip, VIEW.x])
	Focus.hide_tip()
	# The pointer's: the engine's own panel and label, as it makes them.
	var panel := PopupPanel.new()
	panel.theme_type_variation = "TooltipPanel"
	var label := Label.new()
	label.theme_type_variation = "TooltipLabel"
	label.text = words
	panel.add_child(label)
	holder.add_child(panel)
	await process_frame
	if label.get_combined_minimum_size().x > VIEW.x - 32.0 + 0.5 or label.get_theme_font_size("font_size") != Palette.type_size("tooltip"):
		_faults.append("the pointer's tooltip needs %.0f px at %d px on a window %d across" % [label.get_combined_minimum_size().x, label.get_theme_font_size("font_size"), VIEW.x])
	panel.queue_free()
	holder.queue_free()


# ---------------------------------------------------------------------------- the rule

var _scripts_read := 0


## No script sets a size of type of its own: none but palette.gd sets a theme's or a control's font
## size, names the old size constants, or draws or measures words at a size written as a number.
func _lint() -> PackedStringArray:
	var out := PackedStringArray()
	var setting := RegEx.create_from_string("add_theme_font_size_override|set_font_size\\(|default_font_size|VERDICT_SIZE")
	var constant := RegEx.create_from_string("Palette\\.(FONT_SIZE|SMALL|CAPS|TITLE|FIGURE)\\b")
	# The call and the place of its size among its arguments.
	var calls := {"draw_string(": 5, "draw_string_outline(": 5, "draw_multiline_string(": 6, "get_string_size(": 3,
		"get_multiline_string_size(": 3, "draw_verdict(": 6, "get_height(": 0, "get_ascent(": 0}
	var number := RegEx.create_from_string("^-?[0-9]+(\\.[0-9]*)?$")
	# A kind asked for by name is one the palette knows.
	var kind := RegEx.create_from_string("(?:set_type\\([^,]+,|type_size\\()\\s*\"([a-z_]+)\"")
	var dir := DirAccess.open("res://scripts")
	for file in dir.get_files():
		if not file.ends_with(".gd"):
			continue
		_scripts_read += 1
		var lines := FileAccess.get_file_as_string("res://scripts/" + file).split("\n")
		for i in lines.size():
			var line := lines[i]
			var code := line.get_slice("#", 0) if not line.contains("\"") else line
			if code.strip_edges().begins_with("#"):
				continue
			for found in kind.search_all(code):
				if not Palette.TYPE.has(found.get_string(1)):
					out.append("%s:%d asks for a kind of type the palette does not have: %s" % [file, i + 1, found.get_string(1)])
			if file == "palette.gd":
				continue
			if setting.search(code) != null:
				out.append("%s:%d sets a size of type of its own: %s" % [file, i + 1, line.strip_edges().left(100)])
			if constant.search(code) != null:
				out.append("%s:%d names a size in pixels: %s" % [file, i + 1, line.strip_edges().left(100)])
			for call in calls:
				var at := code.find(call)
				while at >= 0:
					var args := _arguments(code, at + call.length())
					var index: int = calls[call]
					if index < args.size() and number.search(args[index].strip_edges()) != null:
						out.append("%s:%d draws or measures words at %s px: %s" % [file, i + 1, args[index].strip_edges(), line.strip_edges().left(100)])
					at = code.find(call, at + 1)
	return out


## The arguments of a call whose "(" is just before `from`, split at its own commas.
static func _arguments(code: String, from: int) -> PackedStringArray:
	var out := PackedStringArray()
	var depth := 0
	var word := ""
	var quoted := false
	for i in range(from, code.length()):
		var ch := code[i]
		if ch == "\"":
			quoted = not quoted
		if not quoted:
			if ch in ["(", "[", "{"]:
				depth += 1
			elif ch in [")", "]", "}"]:
				if depth == 0:
					out.append(word)
					return out
				depth -= 1
			elif ch == "," and depth == 0:
				out.append(word)
				word = ""
				continue
		word += ch
	out.append(word)  # the call goes on to the next line
	return out


# ---------------------------------------------------------------------------- waiting

func _put_back_settings() -> void:
	if _had_settings:
		var file := FileAccess.open("user://settings.cfg", FileAccess.WRITE)
		file.store_string(_kept_settings)
		file.close()
	elif FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))


## The game's own wait after a resize, in which it holds the size of text to the window.
func _resized() -> void:
	root.size = VIEW - Vector2i(1, 0)
	await process_frame
	root.size = VIEW
	await create_timer(0.4).timeout
	await _frames(2)


func _open() -> void:
	await _settle()
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until:
		var card: Control = main.popup.card
		if not main.popup.is_open() or (card.scale.is_equal_approx(Vector2.ONE) and card.modulate.a >= 0.999):
			break
		await process_frame
	await _frames(8)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
