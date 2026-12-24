extends LineEdit
## Search, on the top bar. Typing finds policies in force, statistics, groups,
## situations and policies not in force by their label, the model's own name and doc, and any
## other words the scenario gives (`also`), from an index built once per model, so a key costs
## no engine call. A small list under the field shows the matches by kind; the arrows move,
## Enter opens the one chosen, Esc clears and leaves. The screen (main.gd) dims the board to
## the matches and lights the chosen one's node.
## A policy's further settings are found each by its own name, among the policies.
## A match found by words other than its name shows them beside it, in grey ("tax"
## listed Inflation with no reason to be seen); every match can be reached (the list ended
## "and 1 more on the board", unnamed): a few more than a list's length are all shown, and
## beyond that the last row opens the rest; each heading names its rows.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")

## The query changed: the matches, best first, each {key, kind, label, icon, node}.
signal searched(found: Array)
## A match was chosen (Enter or a click), or pointed at / selected (to light its node).
signal picked(result: Dictionary)
signal pointed(result: Dictionary)

## The field's width with room to type in (on a wide bar, on a narrow one) and
## as its button, the magnifier alone.
const WIDE := 190.0
const NARROW := 150.0
const BUTTON := 40.0

const KINDS := {"policy": "Policies", "setting": "Policies", "statistic": "Statistics", "group": "Groups", "situation": "Situations", "add": "Policies not in force",
	"shelf": "Other statistics"}
## The matches listed at first; up to SPARE more are listed with them sooner than hidden
## behind a row that says only how many they are.
const SHOWN := 10
const SPARE := 2
## The longest the words a match was found by are shown at, in characters.
const WHY_MOST := 28

## Every thing to find: {key, kind, label, icon, node, words: [label, also, name, doc] lowercased;
## said: the same as they were given, to show}. The other words and the names are each a line.
var index: Array = []
var found: Array = []
var chosen := 0
## What each match was found by, where not by its label: its key -> [which of its
## `words`, the term found there]. `found_by` makes the words to show of it.
var why := {}
## How many of the matches the list shows, and true once the rest have been asked for.
var listed := 0
var _all := false
var _scroll: ScrollContainer
## The list under the field (added to the screen by main.gd, over the board).
var results: PanelContainer
var _rows: VBoxContainer
var _buttons: Array = []
var _said: Array = []  # what the rows say: each match's key and the words it was found by, and how many more
## `narrow` the bar is short of room; `compact` it has asked the field to be its
## button, which it is except while it holds the keyboard or any words.
var narrow := false
var compact := false
## The field opened or shut as a button: the bar fits itself again.
signal fitted


func _ready() -> void:
	name = "search"
	placeholder_text = "Search   /"
	custom_minimum_size = Vector2(WIDE, 0)
	clear_button_enabled = true
	right_icon = _magnifier()
	focus_entered.connect(_fit)
	focus_exited.connect(_fit)
	add_theme_color_override("font_placeholder_color", Color(Palette.INK, 0.7))  # 4.5 to 1 on the field
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Focus.tip(self, "Search (/)")
	accessibility_name = "Search"  # a reader is told what the field is for
	results = PanelContainer.new()
	results.name = "search_results"
	results.add_theme_stylebox_override("panel", Palette.card(8, 5, 2))
	results.visible = false
	results.mouse_filter = Control.MOUSE_FILTER_STOP
	# The whole list, when asked for, can be longer than the window: it scrolls.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	results.add_child(_scroll)
	_rows = Palette.vbox(0)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	text_changed.connect(_query)
	text_submitted.connect(func(_t: String) -> void: open_chosen())
	focus_exited.connect(func() -> void:
		# A click on a result moves the focus first: the list stays a moment for the click.
		get_tree().create_timer(0.15).timeout.connect(func() -> void:
			if not has_focus() and text == "":
				results.visible = false))


## The index: `items` as above, the words lowercased once here.
func set_index(items: Array) -> void:
	index = items
	_said = []  # the rows are of the old index
	for item in index:
		var words: Array = item["words"]
		item["said"] = words.map(func(w): return str(w))
		item["words"] = words.map(func(w): return str(w).to_lower())
		var run := " " + " ".join(item["words"])
		for mark in ["\n", "-", "("]:
			run = run.replace(mark, " ")
		item["run"] = run
	if text != "":
		_query(text)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match event.keycode:
		KEY_DOWN:
			_choose(chosen + 1)
			_show_chosen.call_deferred()
			accept_event()
		KEY_UP:
			_choose(chosen - 1)
			_show_chosen.call_deferred()
			accept_event()
		KEY_ESCAPE:
			clear_search()
			# The keyboard goes where a card closed by a key leaves it (Next month, with its
			# ring), not nowhere.
			if Focus.home.is_valid():
				Focus.home.call()
			if has_focus():
				release_focus()
			accept_event()


func clear_search() -> void:
	text = ""
	_query("")
	_fit()


## True while the field is its button only.
func is_button() -> bool:
	return compact and not has_focus() and text == ""


## `on` asks the field to be its button (the top bar, short of room); `tight` for
## the narrower of its two widths when open.
func set_compact(on: bool, tight: bool) -> void:
	compact = on
	narrow = tight
	_fit(false)


func _fit(tell := true) -> void:
	var button := is_button()
	var wide := BUTTON if button else (NARROW if narrow else WIDE)
	placeholder_text = "" if button else "Search   /"
	clear_button_enabled = not button
	# A field keeps room for four characters; its button needs none.
	if button:
		add_theme_constant_override("minimum_character_width", 0)
		remove_theme_stylebox_override("normal")
	else:
		remove_theme_constant_override("minimum_character_width")
		# The typed words stand clear of the field's edge and the keyboard's ring.
		var box := get_theme_stylebox("normal").duplicate() as StyleBox
		box.content_margin_left = 12
		add_theme_stylebox_override("normal", box)
	if custom_minimum_size.x != wide:
		custom_minimum_size.x = wide
		if tell:
			fitted.emit()


## A magnifying glass, drawn in ink: the search's own mark, all that shows of it as a button.
static func _magnifier() -> Texture2D:
	var size := 18
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var centre := Vector2(7.5, 7.5)
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(centre)
			var along := (p - Vector2(11.5, 11.5)).dot(Vector2(1, 1).normalized())
			var across := absf((p - Vector2(11.5, 11.5)).dot(Vector2(1, -1).normalized()))
			if (d >= 4.0 and d <= 6.0) or (along >= 0.0 and along <= 7.5 and across <= 1.2):
				image.set_pixel(x, y, Palette.INK)
	return ImageTexture.create_from_image(image)


## For the checks and the keys: as if typed.
func type_query(words: String) -> void:
	text = words
	_query(words)


func open_chosen() -> void:
	if chosen >= 0 and chosen < found.size():
		var result: Dictionary = found[chosen]
		picked.emit(result)


## Matches for a query: every word of it found in a thing's label, other words, name or doc;
## ranked by where the words were found (the start of a word first, then the label first), then by kind.
func find(query: String) -> Array:
	var terms := query.to_lower().strip_edges().split(" ", false)
	if terms.is_empty():
		return []
	var scored := []
	why.clear()
	for item in index:
		var words: Array = item["words"]
		var worst := 0
		var ok := true
		var by := []
		for t in terms:
			var best := -1
			for i in words.size():
				if str(words[i]).contains(t):
					best = i
					break
			if best < 0:
				ok = false
				break
			if best > 0 and by.is_empty():
				by = [best, t]
			worst = maxi(worst, best)
		if ok and not by.is_empty():
			why[item["key"]] = by
		if ok:
			var starts := 0 if str(words[0]).begins_with(terms[0]) else 1
			# A thing found only by the middle of a word comes last ("ema" in "remain").
			var inside := 0 if Array(terms).all(func(t): return str(item["run"]).contains(" " + t)) else 100
			scored.append([worst * 2 + starts + inside, KINDS.keys().find(item["kind"]), item])
	scored.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return scored.map(func(s): return s[2])


## The words a match was found by, to show beside it ("" when by its label): of
## its other words and its names (each a line), the one the term is in; of its description
## (the last of `words`), the word the term is in with the word before and the word after,
## cut where a clause ends ("…what taxes on…", "…corporation tax…").
## A policy's further setting always says the policy whose card it is on.
func found_by(item: Dictionary) -> String:
	if item.has("on"):
		return str(item["on"])
	var by: Array = why.get(item["key"], [])
	if by.is_empty():
		return ""
	var said := str(item["said"][by[0]])
	var term := str(by[1])
	if int(by[0]) < (item["words"] as Array).size() - 1:
		for line in said.split("\n", false):
			if line.to_lower().contains(term):
				return line.strip_edges().left(WHY_MOST)
		return ""
	var tokens := said.split(" ", false)
	for k in tokens.size():
		if not tokens[k].to_lower().contains(term):
			continue
		var from := k
		var to := k
		if k > 0 and not _ends_clause(tokens[k - 1]) and not tokens[k].begins_with("("):
			from = k - 1
		if k < tokens.size() - 1 and not _ends_clause(tokens[k]) and not tokens[k + 1].begins_with("("):
			to = k + 1
		var cut := " ".join(tokens.slice(from, to + 1)).lstrip("(").rstrip(".,:;)")
		return ("…" if from > 0 else "") + cut.left(WHY_MOST) + ("…" if to < tokens.size() - 1 else "")
	return ""


static func _ends_clause(word: String) -> bool:
	return word != "" and word[word.length() - 1] in ".,:;)"


func _query(words: String) -> void:
	_fit()
	_all = false
	found = find(words)
	chosen = 0
	_fill()
	searched.emit(found)
	if not found.is_empty():
		pointed.emit(found[0])


func _fill() -> void:
	results.visible = text.strip_edges() != ""
	if not results.visible:
		return
	# The matches shown, grouped by kind in the order they rank: all of them when the rest
	# were asked for, or when they are only a few more than the list's length.
	listed = found.size() if _all or found.size() <= SHOWN + SPARE else SHOWN
	var shown: Array = found.slice(0, listed)
	var heads: Array = []
	for item in shown:
		if not heads.has(KINDS[item["kind"]]):
			heads.append(KINDS[item["kind"]])
	var order: Array = []
	for head in heads:
		order.append_array(shown.filter(func(item: Dictionary) -> bool: return KINDS[item["kind"]] == head))
	# The list's order is the arrows' order.
	var rest: Array = found.slice(listed)
	found = order + rest
	# The rows are made again only when they would say something else: most keys of a word leave
	# the same few matches.
	var said := [order.map(func(item: Dictionary) -> Array: return [item["key"], found_by(item)]), rest.size()]
	if said == _said:
		_mark()
		_size_list()
		return
	_said = said
	Palette.clear(_rows)
	_buttons.clear()
	if found.is_empty():
		_rows.add_child(Palette.label("No match.", "Muted"))
	for head in heads:
		_rows.add_child(Palette.caps(head))
		for item in order:
			if KINDS[item["kind"]] == head:
				_rows.add_child(_row(item))
	if not rest.is_empty():
		# The rest are a press away (or the down arrow past the last row).
		var more := Palette.button("%d more" % rest.size(), "ReportLine")
		more.name = "more"
		more.alignment = HORIZONTAL_ALIGNMENT_LEFT
		more.focus_mode = Control.FOCUS_NONE
		for state in ["font_color", "font_focus_color"]:
			more.add_theme_color_override(state, Palette.BLUE)
		for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			more.add_theme_color_override(state, Palette.LINK_HOVER)
		more.pressed.connect(show_all.call_deferred)  # not while the row pressed is the one replaced
		_rows.add_child(more)
	_mark()
	_size_list()


## Lists every match (the last row's press, or the down arrow past the last one
## listed), keeping the choice on the match it was on.
func show_all() -> void:
	if _all or found.is_empty():
		return
	_all = true
	var kept: Dictionary = found[clampi(chosen, 0, found.size() - 1)]
	_fill()
	chosen = maxi(found.find(kept), 0)
	_mark()
	searched.emit(found)  # the list has grown: the screen places it again
	# Typing goes on in the field, whichever was pressed.
	grab_focus()


## The list as tall as its rows, up to what the window has under the top bar; taller, it scrolls.
func _size_list() -> void:
	var want := _rows.get_combined_minimum_size()
	var room := maxf(get_viewport_rect().size.y - 100.0, 200.0) if is_inside_tree() else 600.0
	_scroll.custom_minimum_size = Vector2(0, minf(want.y, room))
	_scroll.scroll_vertical = 0
	results.reset_size()


func _row(item: Dictionary) -> Button:
	var button := Palette.button(str(item["label"]), "ReportLine")
	button.icon = Palette.sized(item["icon"], 20)
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", 20)
	button.add_theme_color_override("icon_normal_color", Palette.INK)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = 280
	button.focus_mode = Control.FOCUS_NONE
	# What it was found by, where not by its name: in grey at the row's right.
	var by := found_by(item)
	if by != "":
		var said := Palette.label(by, "Muted")
		said.name = "why"
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		said.mouse_filter = Control.MOUSE_FILTER_IGNORE
		said.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		said.offset_right = -8.0
		button.add_child(said)
		# Once it is in the list (and so has the theme's type to measure by), the row is as wide
		# as its pictogram, its name and these words, with room between.
		button.ready.connect(func() -> void:
			button.custom_minimum_size.x = maxf(280.0, button.get_minimum_size().x + 16.0 + said.get_minimum_size().x))
	# Chosen by the pointer only when it moves over a row (a list drawn under a resting pointer
	# must not move the choice away from the best match).
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and found.find(item) != chosen:
			_choose(found.find(item)))
	button.pressed.connect(func() -> void: picked.emit(item))
	_buttons.append([button, item])
	return button


func _choose(i: int) -> void:
	if found.is_empty():
		return
	# The down arrow past the last row listed opens the rest, and goes on to the next.
	if i >= listed and listed < found.size():
		var last: Dictionary = found[chosen]
		show_all()
		i = found.find(last) + 1
	chosen = clampi(i, 0, maxi(listed - 1, 0))
	_mark()
	pointed.emit(found[chosen])


## The row the arrows chose, scrolled into view (the whole list can be taller than its
## window). Not for the pointer's choice: a row scrolled to under it would bring the next.
func _show_chosen() -> void:
	for pair in _buttons:
		if is_instance_valid(pair[0]) and found.find(pair[1]) == chosen and _scroll.is_ancestor_of(pair[0]):
			_scroll.ensure_control_visible(pair[0])


func _mark() -> void:
	for pair in _buttons:
		var on: bool = found.find(pair[1]) == chosen
		(pair[0] as Button).add_theme_stylebox_override("normal", Palette.chosen_row(8, 4) if on else Palette._empty(8, 4))
