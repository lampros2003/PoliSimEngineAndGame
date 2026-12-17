extends HBoxContainer
## Stage S15.1: the Add policy sheet's content. The policy areas down the side, each with how
## many policies it has to add (greyed when it has none); for the area chosen, each policy not
## in force with its pictogram, a line on what it does, what the smallest step in would cost
## in political capital, whether the Commons would pass it, and who would cheer and who would
## boo (the groups the effects table has it move most). Choosing one sends `chosen`; the
## screen (main.gd) closes the sheet and opens that policy's popup at its first step.
## Stage S19: each row ends in the thing to press: a button of card stock with the capital's
## coin and the price on it (greyed when the capital there is cannot pay), and under it the
## Commons' vote as its count with a tick or a cross. They were three lines of words.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")

signal chosen(key: String)

## For the checks: the area shown and the policy keys it lists, in order.
var area := ""
var keys: PackedStringArray = []
## Rows by policy key, for the checks and to scroll to one.
var rows := {}
var _areas: VBoxContainer
var _list: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _area_buttons := {}
## Set by the screen: area name -> [{key, label, icon, line, price, affordable, cost (words
## for under the pointer), votes ([for, against]), passes, cheer, boo}].
var items := {}
var _order: Array = []  # [name, icon] of every area, in board order


func _ready() -> void:
	add_theme_constant_override("separation", 24)


## `areas` is [[name, icon texture]] in board order; `by_area` the items of each.
func build(areas: Array, by_area: Dictionary) -> void:
	_order = areas
	items = by_area
	_areas = VBoxContainer.new()
	_areas.name = "areas"
	_areas.add_theme_constant_override("separation", 4)
	_areas.custom_minimum_size.x = Palette.em(230)  # stage S29: columns in ems
	add_child(_areas)
	var group := ButtonGroup.new()
	for a in areas:
		var name := str(a[0])
		var count: int = by_area.get(name, []).size()
		var button := Button.new()
		button.name = "area_" + name.to_lower().replace(" ", "_")
		button.theme_type_variation = "ReportLine"
		button.toggle_mode = true
		button.button_group = group
		# Stage S22: the area chosen is drawn as every chosen item is (a menu's row, the search's
		# match, Parliament's tab): Palette.chosen_row, with its ink edge.
		for state in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, Palette.chosen_row(8, 4))
		button.icon = a[1]
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 22)
		button.add_theme_color_override("icon_normal_color", Palette.INK)
		button.add_theme_color_override("icon_disabled_color", Palette.LINE)
		button.text = "%s   %d" % [name, count] if count > 0 else name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = count == 0
		Focus.tip(button, "%d %s to add" % [count, "policy" if count == 1 else "policies"] if count > 0 else "Every policy of this area is in force")
		button.pressed.connect(func() -> void: show_area(name))
		_areas.add_child(button)
		_area_buttons[name] = button
	add_child(_rule())
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	_title = Label.new()
	_title.theme_type_variation = "Title"
	Palette.set_type(_title, "subtitle")  # stage S29: sizes by kind
	right.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	# Rows settle their height once their words have wrapped: the list fits itself again then.
	_list.minimum_size_changed.connect(func() -> void:
		if is_inside_tree():
			_fit_list.call_deferred())
	var first := ""
	for a in areas:
		if not by_area.get(str(a[0]), []).is_empty():
			first = str(a[0])
			break
	show_area(first if first != "" else (str(areas[0][0]) if not areas.is_empty() else ""))


## The list's height: as tall as the area's policies, at least the areas' column, at most
## what the sheet leaves for it (`room`); a longer list scrolls.
func fit(room: float) -> void:
	_room = clampf(room, 240.0, 900.0)
	_fit_list()


var _room := 600.0


func _fit_list() -> void:
	var tall := maxf(_list.get_combined_minimum_size().y, _areas.get_combined_minimum_size().y - 90.0)
	var want := Vector2(Palette.em(560), minf(tall + 4.0, _room))
	if want.is_equal_approx(_scroll.custom_minimum_size):
		return
	_scroll.custom_minimum_size = want
	get_tree().call_group("popups", "relayout")


func show_area(name: String) -> void:
	area = name
	keys.clear()
	rows.clear()
	if _area_buttons.has(name):
		(_area_buttons[name] as Button).button_pressed = true  # the group lets the others go
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_title.text = name
	var list: Array = items.get(name, [])
	if list.is_empty():
		var none := Label.new()
		none.text = "All in force."
		none.theme_type_variation = "Muted"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = Palette.em(520)
		_list.add_child(none)
	for item in list:
		keys.append(str(item["key"]))
		var row := _row(item)
		rows[str(item["key"])] = row
		_list.add_child(row)
	_scroll.scroll_vertical = 0
	if is_inside_tree():
		_fit_list.call_deferred()


## Shows a policy's area and scrolls its row into view.
func show_policy(key: String) -> void:
	for name in items:
		for item in items[name]:
			if str(item["key"]) == key:
				show_area(name)
				var row: Control = rows.get(key)
				if row != null:
					row.grab_focus.call_deferred()
					_scroll.ensure_control_visible.call_deferred(row)
				return


func _rule() -> Control:
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(2, 0)
	rule.draw.connect(func() -> void: rule.draw_line(Vector2(1, 0), Vector2(1, rule.size.y), Color(Palette.INK, 0.35), 1.0))
	return rule


func _row(item: Dictionary) -> Button:
	var button := Button.new()
	button.name = "add_" + str(item["key"]).trim_prefix("policy:")
	button.theme_type_variation = "ReportLine"
	button.focus_mode = Control.FOCUS_ALL
	var key := str(item["key"])
	button.pressed.connect(func() -> void: chosen.emit(key))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_right = -8
	box.offset_top = 8
	box.offset_bottom = -8
	button.add_child(box)
	var icon := TextureRect.new()
	icon.texture = Palette.sized(item["icon"], 44)
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.self_modulate = Palette.INK
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(words)
	var name := Label.new()
	name.text = str(item["label"])
	name.add_theme_font_override("font", Palette.display(500))
	Palette.set_type(name, "row_name")
	words.add_child(name)
	var line := Label.new()
	line.text = str(item["line"])
	line.theme_type_variation = "Muted"
	line.set_meta("content", true)  # the model's own line on the policy
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = Palette.em(240)
	words.add_child(line)
	var cheer: Array = item.get("cheer", [])
	var boo: Array = item.get("boo", [])
	if not cheer.is_empty() or not boo.is_empty():
		var who := RichTextLabel.new()
		who.bbcode_enabled = true
		who.fit_content = true
		who.scroll_active = false
		who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Palette.set_type(who, "caption")
		# Stage S15.3: each on a line of its own, never broken after its heading. Stage S20: each
		# group's own pictogram, small, before its name, in ink as the board's ring and
		# Parliament's table wear it: the board shows the groups only as pictograms, and here the
		# two teach each other.
		var icons: Dictionary = item.get("icons", {})
		for part in [["For:", cheer, Palette.GOOD], ["Against:", boo, Palette.BAD]]:  # said without colour: the words For and Against
			var names: Array = part[1]
			if names.is_empty():
				continue
			if who.get_parsed_text() != "":
				who.newline()
			who.push_color(part[2])
			who.push_bold()
			who.add_text(str(part[0]))
			who.pop()
			for i in names.size():
				who.add_text(" " if i == 0 else ", ")
				var picture: Variant = icons.get(names[i])
				if picture is Texture2D:
					who.add_image(Palette.sized(picture, 16), 16, 16, Palette.INK, INLINE_ALIGNMENT_CENTER)
					who.add_text("\u00a0")
				who.add_text(str(names[i]))
			who.pop()
		words.add_child(who)
	elif bool(item.get("pending", false)):
		# Stage S31: no word while the figures are worked out ("Measuring…" read as stuck); the
		# room of a line stays, so the row does not jump when they come.
		var wait := Control.new()
		wait.name = "waiting"
		wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wait.ready.connect(func() -> void:
			wait.custom_minimum_size.y = wait.get_theme_font("font", "Label").get_height(wait.get_theme_font_size("font_size", "Label")))
		words.add_child(wait)
	# Stage S19: the price on a button, the vote under it.
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(side)
	side.add_child(_price(item, button))
	var said := PackedStringArray([str(item.get("cost", ""))] if str(item.get("cost", "")) != "" else [])
	var votes: Array = item.get("votes", [])
	# Stage S26: a bill the capital cannot pay is refused before the vote: a cross and what it lacks
	# stand in the vote's place, as on its card ("✕ 35.0 short"; a tick and the count stood here).
	if item.has("short"):
		side.add_child(_vote(0, 0, false, Format.short(float(item["short"]))))
		said.append("%.1f political capital short" % float(item["short"]))
	elif votes.size() == 2:
		side.add_child(_vote(int(votes[0]), int(votes[1]), bool(item.get("passes", true))))
		said.append(("The Commons would pass it, %s" if item.get("passes", true) else "The Commons would vote it down, %s") % Format.vote(int(votes[0]), int(votes[1])))
		# Stage S27: a bill that falls costs nothing, as its struck price shows.
		if not bool(item.get("passes", true)) and float(item.get("price", -1.0)) >= 0.0 and not said.is_empty():
			said[0] = "The Commons would vote this down."
	Focus.tip(button, "\n".join(said))
	# Stage S24: the row is a button of pictures and labels: a screen reader is told its words.
	var spoken := PackedStringArray([str(item["label"]), str(item["line"])])
	# Stage S27: what its button says, the verb and the price.
	spoken.append("Add" + (", %.1f political capital" % float(item["price"]) if float(item.get("price", -1.0)) >= 0.0 else ""))
	for part in [["For", cheer], ["Against", boo]]:
		if not (part[1] as Array).is_empty():
			spoken.append("%s: %s" % [part[0], ", ".join(part[1])])
	button.accessibility_name = ". ".join(spoken)
	# A rule under every row but the last, as in the sheets' tables.
	button.draw.connect(func() -> void:
		if button.get_index() < button.get_parent().get_child_count() - 1:
			var y := floorf(button.size.y + 4.0) + 0.5
			button.draw_line(Vector2(0, y), Vector2(button.size.x, y), Palette.RULE, 1.0))
	# The row is as tall as its words.
	box.minimum_size_changed.connect(func() -> void: button.custom_minimum_size.y = box.get_combined_minimum_size().y + 16.0)
	button.custom_minimum_size.y = 76
	return button


## Stage S19: the row's button, as a button looks everywhere (card stock, an ink edge, a hard
## shadow; lighter under the pointer, sunk when pressed): the coin and the price of the
## smallest step in. Greyed, flat and without its shadow when the capital cannot pay for it.
## The row itself takes the press, so a click anywhere on it does the same.
## Stage S27: the button says what it does, its verb before the coin and the price ("Add  🪙 23.0"):
## two readers guessed that the boxed price was the thing to press, and what it did. A bill the
## Commons would vote down costs nothing, so its price is struck through, muted, as on its card.
func _price(item: Dictionary, row: Button) -> PanelContainer:
	var affordable: bool = item.get("affordable", true)
	var price := float(item.get("price", -1.0))
	var chip := PanelContainer.new()
	chip.name = "price"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	chip.custom_minimum_size.x = Palette.em(96)
	var states := {
		"rest": Palette._flat(Palette.CARD, Palette.INK, 2, 12, 8, 3),
		"hover": Palette._flat(Palette.HOVER, Palette.INK, 2, 12, 8, 3),
		"pressed": Palette._flat(Palette.PRESSED, Palette.INK, 2, 12, 8, 0),
		"off": Palette._flat(Palette.PAPER, Palette.LINE, 2, 12, 8, 0),
	}
	var show := func(state: String) -> void:
		chip.add_theme_stylebox_override("panel", states[state if affordable else "off"])
	show.call("rest")
	row.mouse_entered.connect(func() -> void: show.call("hover"))
	row.mouse_exited.connect(func() -> void: show.call("rest"))
	row.button_down.connect(func() -> void: show.call("pressed"))
	row.button_up.connect(func() -> void: show.call("hover" if row.is_hovered() else "rest"))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(line)
	var ink := Palette.INK if affordable else Palette.MUTED
	var verb := Label.new()
	verb.name = "verb"
	verb.text = "Add"
	verb.add_theme_font_override("font", Palette.display(600))
	Palette.set_type(verb, "price")
	verb.add_theme_color_override("font_color", ink)
	line.add_child(verb)
	if price >= 0.0:
		var coin := TextureRect.new()
		coin.texture = Palette.icon("capital", 20)
		coin.custom_minimum_size = Vector2(20, 20)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coin.self_modulate = ink
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(coin)
	var figure := Label.new()
	figure.name = "figure"
	figure.text = "%.1f" % price if price >= 0.0 else ""  # a model without political capital has no price
	figure.visible = price >= 0.0
	figure.add_theme_font_override("font", Palette.display(600))
	Palette.set_type(figure, "price")
	var falls := affordable and item.has("votes") and not bool(item.get("passes", true))
	figure.add_theme_color_override("font_color", Palette.MUTED if falls else ink)
	if falls:
		figure.draw.connect(func() -> void:
			var y := roundf(figure.size.y * 0.55) + 0.5
			figure.draw_line(Vector2(-1.0, y), Vector2(figure.size.x + 1.0, y), Palette.MUTED, 1.5))
	line.add_child(figure)
	return chip


## Stage S19: the Commons' vote on the smallest step in: a tick or a cross, and the count
## ("633–17", Format.vote), in the colour of each. Stage S26: or, given `words`, a cross and
## those words (a shortfall, "35.0 short").
func _vote(ayes: int, noes: int, passes: bool, words := "") -> HBoxContainer:
	var tone := Palette.GOOD if passes else Palette.BAD  # said without colour: the tick or the cross before the count
	var vote := HBoxContainer.new()
	vote.name = "vote"
	vote.add_theme_constant_override("separation", 4)
	vote.alignment = BoxContainer.ALIGNMENT_END
	vote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Stage S31: "Commons" before the mark and the count, so the count reads as a vote.
	if words == "":
		var house := Label.new()
		house.text = "Commons"
		house.theme_type_variation = "Muted"
		Palette.set_type(house, "body")
		vote.add_child(house)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(14, 14)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func() -> void:
		if passes:
			mark.draw_polyline(PackedVector2Array([Vector2(1.5, 7.5), Vector2(5.5, 11.5), Vector2(12.5, 2.5)]), tone, 2.2, true)
		else:
			mark.draw_line(Vector2(2.5, 2.5), Vector2(11.5, 11.5), tone, 2.2, true)
			mark.draw_line(Vector2(11.5, 2.5), Vector2(2.5, 11.5), tone, 2.2, true))
	vote.add_child(mark)
	var count := Label.new()
	count.text = words if words != "" else Format.vote(ayes, noes)
	count.add_theme_font_override("font", Palette.text(600))
	Palette.set_type(count, "caption")
	count.add_theme_color_override("font_color", tone)
	vote.add_child(count)
	return vote
