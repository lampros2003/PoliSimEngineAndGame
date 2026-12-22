extends RefCounted
## Stage S35: the cabinet. One minister for each post, each with an ability (one to five), a side
## they lean to and a loyalty (0 to 100). The model measures all of it (models/uk/cabinet, a mod
## the scenario's [play.cabinet] adds): what a bill in each post's areas costs with its minister
## (`cabinet_factor`), each minister's loyalty and whether they are restless, the months left
## before a restless one resigns, and what a reshuffle costs (`cabinet_price`). The game sets
## `cabinet_pick_<post>` to reshuffle. This file reads it all and draws the Cabinet sheet.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")


## The cabinet as the model has it after the last month, or {} when the game has none:
## {posts: [{key, label, holder, factor, price, knock, areas}], ministers: [{number, key, name,
## ability, side, side_label, group, loyalty, restless, months_left, out, factor, post}], line,
## resign_cost}. `areas` are the board's area pictograms of each post; `sides` the scenario's
## [play.cabinet] sides (side -> group key).
static func read(game: Object, catalogue: Dictionary, play: Dictionary, capital_factor: Callable) -> Dictionary:
	var holder: Dictionary = game.cells("cabinet_holder")
	if holder.is_empty() or (holder["values"] as PackedFloat64Array).is_empty():
		return {}
	var members := {}
	for d in catalogue.get("dims", []):
		members[str(d["name"])] = d
	if not members.has("cabinet_post") or not members.has("cabinet_minister"):
		return {}
	var post_keys: Array = members["cabinet_post"].get("members", [])
	var side_keys: Array = members.get("cabinet_side", {}).get("members", [])
	var side_labels: Array = members.get("cabinet_side", {}).get("labels", [])
	var sides: Dictionary = play.get("cabinet", {}).get("sides", {})
	# Each post's areas: those whose policies' bills its factor scales.
	var areas := {}
	for area in play.get("web", {}).get("areas", []):
		for policy in area.get("policies", []):
			var levers: Array = policy.get("levers", [])
			var factor := str(capital_factor.call(str(levers[0]))) if not levers.is_empty() else ""
			if factor.begins_with("cabinet_factor_"):
				var key := factor.trim_prefix("cabinet_factor_")
				if not areas.has(key):
					areas[key] = []
				if not (areas[key] as Array).any(func(a): return a["name"] == str(area["name"])):
					(areas[key] as Array).append({"name": str(area["name"]), "icon": str(area.get("icon", ""))})
				break
	var cell := func(name: String) -> PackedFloat64Array:
		var c: Dictionary = game.cells(name)
		return c.get("values", PackedFloat64Array())
	var factor: PackedFloat64Array = cell.call("cabinet_factor")
	var price: PackedFloat64Array = cell.call("cabinet_price")
	var knock: PackedFloat64Array = cell.call("cabinet_knock_if")
	var posts := []
	var post_of := {}
	for i in post_keys.size():
		var number := int(holder["values"][i])
		posts.append({"key": str(post_keys[i]), "label": str(holder["labels"][i]), "holder": number,
			"factor": factor[i] if i < factor.size() else 1.0, "price": price[i] if i < price.size() else 0.0,
			"knock": knock[i] if i < knock.size() else 0.0, "areas": areas.get(str(post_keys[i]), [])})
		if number > 0:
			post_of[number] = i
	var loyalty: Dictionary = game.cells("cabinet_loyalty")
	var ability: PackedFloat64Array = cell.call("cabinet_ability")
	var side: PackedFloat64Array = cell.call("cabinet_side_of")
	var restless: PackedFloat64Array = cell.call("cabinet_restless")
	var left: PackedFloat64Array = cell.call("cabinet_months_left")
	var out: PackedFloat64Array = cell.call("cabinet_out")
	var able: PackedFloat64Array = cell.call("cabinet_able_factor")
	var policy: PackedFloat64Array = cell.call("cabinet_policy")
	# Stage S43.5: the party's wing each minister belongs to, where the scenario names its wings.
	var wing_of: PackedFloat64Array = cell.call("cabinet_wing_of")
	var wings: Array = play.get("cabinet", {}).get("wings", [])
	var keys: Array = members["cabinet_minister"].get("members", [])
	var ministers := []
	for i in keys.size():
		var s := int(side[i]) if i < side.size() else -1
		var side_key := str(side_keys[s]) if s >= 0 and s < side_keys.size() else ""
		ministers.append({"number": i + 1, "key": str(keys[i]), "name": str(loyalty["labels"][i]),
			"ability": int(ability[i]) if i < ability.size() else 3, "side": side_key,
			"side_label": str(side_labels[s]) if s >= 0 and s < side_labels.size() else "",
			"group": str(sides.get(side_key, "")), "loyalty": float(loyalty["values"][i]),
			"was": float(loyalty["previous"][i]) if i < (loyalty["previous"] as PackedFloat64Array).size() else float(loyalty["values"][i]),
			"policy": float(policy[i]) if i < policy.size() else 0.0,
			"restless": i < restless.size() and restless[i] >= 0.5,
			"months_left": int(left[i]) if i < left.size() else 0, "out": i < out.size() and out[i] >= 0.5,
			"factor": able[i] if i < able.size() else 1.0, "post": int(post_of.get(i + 1, -1)),
			"wing": str(wings[int(wing_of[i])]) if i < wing_of.size() and int(wing_of[i]) >= 0 and int(wing_of[i]) < wings.size() else ""})
	var line: Variant = game.latest("cabinet_restless_line")
	var resign: Variant = game.latest("cabinet_resign_cost")
	return {"posts": posts, "ministers": ministers, "line": float(line) if line != null else 35.0,
		"resign_cost": float(resign) if resign != null else 0.0}


## Words for a minister and a cost. (In a class of their own so the classes below can use them.)
class Words:
	## A minister's initials, for their roundel: "HM" for Helen Marsh.
	static func initials(name: String) -> String:
		var out := ""
		for word in name.split(" ", false):
			out += word.substr(0, 1).to_upper()
		return out.substr(0, 2)

	## What a bill costs with a minister, against its usual cost: "−20%", "+5%", "0%".
	static func cost(factor: float) -> String:
		return Format.percent_change(factor - 1.0, 0)

	## Cheaper is good, dearer bad.
	static func tone(factor: float) -> String:
		if factor < 0.995:
			return "good"
		if factor > 1.005:
			return "bad"
		return "nothing"

	## Stage S36: a gauge from 0 to 100 and its figures, in one row: the figure, last month's move
	## ("−8", "+3"; nothing when none) and, while changes wait, where it will be next month ("→ 42",
	## as the top bar says what bills waiting leave of the capital) with a ghost tick on the gauge.
	## `next` below 0 is none. The Cabinet sheet's loyalty and the Parliament sheet's party standing
	## (`what` names it in the tips: "Loyalty", "Party").
	static func meter(value: float, was: float, line: float, next: float, what: String) -> HBoxContainer:
		var top := HBoxContainer.new()
		top.name = "meter"
		top.add_theme_constant_override("separation", 8)
		var gauge := Gauge.new(Palette.em(96))
		gauge.name = "gauge"
		gauge.set_loyalty(value, line)
		top.add_child(gauge)
		var figure := Label.new()
		figure.name = "figure"
		figure.text = "%d" % floori(value)  # 34.6 is below a line at 35: "34", not "35"
		Palette.set_type(figure, "caption")
		figure.add_theme_font_override("font", Palette.text(600))
		figure.custom_minimum_size.x = slots()[0]  # stage S37: in a column, under its heading
		top.add_child(figure)
		var moved := floori(value) - floori(was)
		if moved != 0:
			var move := Label.new()
			move.name = "moved"
			move.text = Format.signed(moved)
			Palette.set_type(move, "caption")
			Palette.verdict(move, "good" if moved > 0 else "bad")
			Focus.tip(move, "%s %s on last month" % [what, move.text])
			move.custom_minimum_size.x = slots()[1]
			top.add_child(move)
		else:
			top.add_child(_room(slots()[1]))
		if next >= 0.0 and floori(next) != floori(value):
			gauge.next = next
			var coming := Label.new()
			coming.name = "next"
			coming.text = "→ %d" % floori(next)
			Palette.set_type(coming, "caption")
			Palette.verdict(coming, "bad" if next < line and value >= line else "waiting")
			Focus.tip(coming, "%s next month with the changes waiting" % what)
			coming.custom_minimum_size.x = slots()[2]
			top.add_child(coming)
		return top

	## Stage S37: the widths of the meter's figure, last month's move and next month's value, so a
	## column of meters lines up under `meter_head`.
	static func slots() -> Array:
		return [Palette.em(28), Palette.em(80), Palette.em(40)]

	static func _room(width: float) -> Control:
		var room := Control.new()
		room.custom_minimum_size = Vector2(width, 0)
		room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return room

	## Stage S37: the headings over a column of meters: `first` over the gauge and its figure, then
	## "Last month" and "Next" over those figures where any meter shows one.
	static func meter_head(first: String, moves: bool, coming: bool) -> HBoxContainer:
		var head := HBoxContainer.new()
		head.name = "meter_head"
		head.add_theme_constant_override("separation", 8)
		var titles := [[first, Palette.em(96) + 8.0 + float(slots()[0])], ["Last month" if moves else "", slots()[1]], ["Next" if coming else "", slots()[2]]]
		for t in titles:
			var label := Palette.column_head(str(t[0]))
			label.custom_minimum_size = Vector2(float(t[1]), 0)
			head.add_child(label)
		return head


## A minister's face: a roundel with their initials. An empty post's is a ring with nothing in it.
class Roundel extends Control:
	var words := ""

	func _init(name_words: String, px := 40.0) -> void:
		words = Words.initials(name_words) if name_words != "" else ""
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := minf(size.x, size.y) / 2.0 - 1.0
		var c := size / 2.0
		if words == "":
			draw_arc(c, r - 1.0, 0.0, TAU, 32, Palette.LINE, 1.5, true)
			return
		draw_circle(c, r, Palette.PAPER, true, -1.0, true)
		draw_arc(c, r - 0.75, 0.0, TAU, 32, Palette.INK, 1.5, true)
		var font := Palette.display(600, 1)
		var px := int(roundf(r * 0.8))
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(c.x - wide / 2.0, c.y + px * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)


## Ability as five pips: as many filled as the minister's ability, the rest faint.
class Pips extends Control:
	var count := 3

	func _init(ability: int) -> void:
		count = ability
		custom_minimum_size = Vector2(5 * 12, 16)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS
		Focus.tip(self, "Ability %d of 5" % ability)

	func _draw() -> void:
		for i in 5:
			var c := Vector2(6.0 + 12.0 * i, size.y / 2.0)
			draw_circle(c, 4.5, Palette.INK if i < count else Color(Palette.INK, 0.15), true, -1.0, true)


## Loyalty as a gauge from 0 to 100, with an ink tick at the restless line. Above it the fill is
## plain ink; below it, restless, the fill is hollow with a red edge (for the worse, rule 17).
## Stage S35: the stretch below the line is tinted for the worse on every gauge, so the tick reads
## as the edge of it; where loyalty will be next month, while changes wait, is a ghost tick.
class Gauge extends Control:
	var loyalty := 50.0
	var line := 35.0
	var next := -1.0

	func _init(width: float) -> void:
		custom_minimum_size = Vector2(width, 16)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_loyalty(value: float, restless_line: float) -> void:
		loyalty = value
		line = restless_line
		queue_redraw()

	func restless() -> bool:
		return loyalty < line

	func _draw() -> void:
		var h := 8.0
		var top := (size.y - h) / 2.0
		draw_rect(Rect2(0, top, size.x, h), Color(Palette.INK, 0.08))
		var fill := Rect2(0, top, maxf(size.x * clampf(loyalty / 100.0, 0.0, 1.0), 2.0), h)
		if restless():
			draw_rect(fill, Palette.CARD)
			draw_rect(fill.grow(-0.75), Palette.WORSE, false, 1.5)
		else:
			draw_rect(fill, Color(Palette.INK, 0.55))
		# Stage S35: over the fill too, so it shows whatever the loyalty.
		draw_rect(Rect2(0, top, size.x * clampf(line / 100.0, 0.0, 1.0), h), Color(Palette.WORSE, 0.3))
		var x := clampf(size.x * line / 100.0, 1.0, size.x - 1.0)
		draw_line(Vector2(x, top - 4.0), Vector2(x, top + h + 4.0), Palette.INK, 2.0)
		if next >= 0.0:
			var at := clampf(size.x * next / 100.0, 2.0, size.x - 2.0)
			draw_rect(Rect2(at - 2.0, top - 3.0, 4.0, h + 6.0), Palette.PENDING, false, 1.5)


## The Cabinet sheet's body: a row for each post; pressing a post's button shows the back
## benches to choose its new minister from, each with the same figures and the price.
class Sheet extends VBoxContainer:
	## A post given a new minister: its key and the minister's number (0 to leave it empty).
	signal appoint(post: String, number: int)
	## A change waiting this month taken back.
	signal undo(post: String)

	var data := {}
	## Each post's change waiting this month: post key -> the minister's number.
	var waiting := {}
	## The month the changes waiting take effect, in words ("February 2025").
	var from_month := ""
	## What the political capital leaves for a reshuffle, after the bills waiting (below nought:
	## not known).
	var capital_left := -1.0
	## The group key -> its pictogram, as the board has it.
	var icon_of: Callable
	## The post whose back benches are shown ("" for the list of posts).
	var choosing := ""
	## The post whose button takes the keyboard when the posts are shown again.
	var focus_post := ""
	## Stage S35: each minister's loyalty next month with the changes waiting (minister number ->
	## loyalty); empty when nothing waits.
	var next := {}
	var _widths := {}
	var _shown: Array = []

	func _ready() -> void:
		name = "cabinet"
		add_theme_constant_override("separation", 0)

	## Shows the cabinet as `cabinet` (Cabinet.read) has it.
	## Built again only when something in it changed (a refresh for a lever moved leaves it).
	func show_cabinet(cabinet: Dictionary, changes: Dictionary, month: String, left: float, coming := {}) -> void:
		var now := [cabinet, changes.duplicate(), month, snappedf(left, 0.01), choosing, coming.duplicate()]
		if now == _shown:
			return
		next = coming
		data = cabinet
		waiting = changes
		from_month = month
		capital_left = left
		_rebuild()

	## Opens the back benches for `post`, or the list of posts with "" (the keyboard goes back to
	## the post it came from).
	func choose(post: String) -> void:
		if post == "" and choosing != "":
			focus_post = choosing
		choosing = post
		_rebuild()
		_take_focus()

	func _take_focus() -> void:
		var target: Button = null
		if choosing == "" and focus_post != "":
			var row := find_child("post_" + focus_post, true, false)
			if row != null:
				target = row.find_child("change", true, false) as Button
		if target == null:
			target = _first_button()
		if target != null:
			target.grab_focus.call_deferred()

	func _first_button() -> Button:
		var found: Array = find_children("*", "Button", true, false)
		for b in found:
			if (b as Button).visible and not (b as Button).disabled and str(b.name) != "back":
				return b
		return null

	func _rebuild() -> void:
		_shown = [data, waiting.duplicate(), from_month, snappedf(capital_left, 0.01), choosing, next.duplicate()]
		var owner_now := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		var had_focus := owner_now != null and is_ancestor_of(owner_now)
		for child in get_children():
			remove_child(child)
			child.queue_free()
		if data.is_empty():
			return
		# Stage S37: the loyalty column holds its figures under headings of their own.
		_widths = {"name": Palette.em(216), "ability": 60.0, "loyalty": Palette.em(96) + 32.0 + float(Words.slots().reduce(func(a, b): return a + b, 0.0)), "side": Palette.em(112),
			"cost": Palette.em(72)}
		if choosing == "":
			_posts()
		else:
			_bench(choosing)
		if had_focus:
			_take_focus()

	func _post(key: String) -> Dictionary:
		for p in data["posts"]:
			if str(p["key"]) == key:
				return p
		return {}

	func _minister(number: int) -> Dictionary:
		if number <= 0 or number > data["ministers"].size():
			return {}
		return data["ministers"][number - 1]

	func _head(first: String) -> void:
		var head := HBoxContainer.new()
		head.name = "head"
		head.add_theme_constant_override("separation", 12)
		var room := Control.new()
		room.custom_minimum_size = Vector2(40, 0)
		head.add_child(room)
		var titles := [[first, "name"], ["Ability", "ability"], ["Loyalty", "loyalty"], ["Leans to", "side"]]
		# Stage S37: over the loyalty figures, "Last month" and "Next" where a row shows one.
		var moves := false
		var coming := false
		for m in data["ministers"]:
			moves = moves or floori(float(m["loyalty"])) != floori(float(m["was"]))
			var n := float(next.get(int(m["number"]), -1.0))
			coming = coming or (n >= 0.0 and floori(n) != floori(float(m["loyalty"])))
		for t in titles:
			if t[1] == "loyalty":
				var over := Words.meter_head("Loyalty", moves, coming)
				over.custom_minimum_size = Vector2(_widths["loyalty"], 0)
				head.add_child(over)
				continue
			var label := Palette.column_head(t[0])
			label.custom_minimum_size = Vector2(_widths[t[1]], 0)
			head.add_child(label)
		# Stage S35: what bills cost, headed with the political capital's coin, as the top bar has it.
		var bills := HBoxContainer.new()
		bills.name = "bills"
		bills.alignment = BoxContainer.ALIGNMENT_END
		bills.add_theme_constant_override("separation", 4)
		bills.custom_minimum_size = Vector2(_widths["cost"], 0)
		bills.add_child(Palette.column_head("Bills"))
		var coin := TextureRect.new()
		coin.texture = Palette.icon("capital", 16)
		coin.custom_minimum_size = Vector2(16, 16)
		coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coin.modulate = Palette.MUTED
		bills.add_child(coin)
		Focus.tip(bills, "What bills cost in political capital")
		head.add_child(bills)
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_bottom", 4)
		margin.add_child(head)
		add_child(margin)

	func _posts() -> void:
		_head("Minister")
		for p in data["posts"]:
			add_child(_post_row(p))

	## One post: its minister (or none) with the figures, and what can be done.
	func _post_row(p: Dictionary) -> Control:
		var key := str(p["key"])
		var row := PanelContainer.new()
		row.name = "post_" + key
		var pending := waiting.has(key)
		var shown := _minister(int(waiting[key]) if pending else int(p["holder"]))
		row.add_theme_stylebox_override("panel", Palette._empty(8, 8))
		# A change waiting shows the minister coming in, and what bills will cost with them.
		var factor := float(p["factor"])
		if pending:
			factor = float(shown.get("factor", 1.25)) if not shown.is_empty() else 1.25
		var line := _figures(shown, str(p["label"]), p.get("areas", []), factor, pending)
		row.add_child(line)
		var action: Button
		if pending:
			action = Button.new()
			action.text = "Undo"
			action.pressed.connect(func() -> void: undo.emit(key))
		else:
			action = Button.new()
			action.text = "Replace" if int(p["holder"]) > 0 else "Appoint"
			action.pressed.connect(func() -> void: choose(key))
		action.name = "change"
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		action.custom_minimum_size = Vector2(Palette.em(96), 0)
		Focus.tip(action, "%s: %s" % [str(p["label"]), action.text])
		var end := Control.new()
		end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(end)
		line.add_child(action)
		return row

	## A minister's figures in a row: roundel, name over what they are, ability, loyalty, side
	## and what bills cost with them. `what` is their post (or "Back benches").
	func _figures(m: Dictionary, what: String, areas: Array, factor: float, pending := false) -> HBoxContainer:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.add_child(Roundel.new(str(m.get("name", ""))))
		var who := VBoxContainer.new()
		who.add_theme_constant_override("separation", 0)
		who.custom_minimum_size = Vector2(_widths["name"], 0)
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var name_label := Label.new()
		name_label.name = "name"
		name_label.text = str(m.get("name", "No " + what))  # stage S52: "No Health Secretary"
		Palette.set_type(name_label, "body")
		name_label.add_theme_font_override("font", Palette.text(600))
		if m.is_empty():
			name_label.add_theme_color_override("font_color", Palette.MUTED)
		who.add_child(name_label)
		var sub := HBoxContainer.new()
		sub.add_theme_constant_override("separation", 4)
		var post_label := Label.new()
		post_label.name = "post"
		post_label.text = what + (" · from " + from_month if pending and from_month != "" else "")
		post_label.theme_type_variation = "Muted"
		if pending:
			post_label.add_theme_color_override("font_color", Palette.PENDING)
		sub.add_child(post_label)
		for a in areas if not pending else []:
			var icon := TextureRect.new()
			icon.texture = Palette.icon(str(a["icon"]), 16)
			icon.custom_minimum_size = Vector2(16, 16)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon.modulate = Palette.MUTED
			Focus.tip(icon, str(a["name"]))
			sub.add_child(icon)
		who.add_child(sub)
		line.add_child(who)
		if m.is_empty():
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(_widths["ability"] + _widths["loyalty"] + _widths["side"] + 24.0, 0)
			line.add_child(gap)
		else:
			var pips := Pips.new(int(m["ability"]))
			pips.custom_minimum_size.x = _widths["ability"]
			line.add_child(pips)
			line.add_child(_loyalty(m))
			line.add_child(_side(m))
		var cost := Label.new()
		cost.name = "cost"
		cost.text = Words.cost(factor)
		Palette.set_type(cost, "body")
		cost.add_theme_font_override("font", Palette.text(600))
		cost.custom_minimum_size = Vector2(_widths["cost"], 0)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Palette.verdict(cost, "waiting" if pending else Words.tone(factor))
		Focus.tip(cost, "Bills in these areas cost %s" % cost.text)
		line.add_child(cost)
		return line

	func _loyalty(m: Dictionary) -> Control:
		var box := VBoxContainer.new()
		box.name = "loyalty"
		box.add_theme_constant_override("separation", 0)
		box.custom_minimum_size = Vector2(_widths["loyalty"], 0)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var number := int(m["number"])
		var top := Words.meter(float(m["loyalty"]), float(m["was"]), float(data["line"]), float(next.get(number, -1.0)), "Loyalty")
		box.add_child(top)
		if bool(m["restless"]) and int(m["post"]) >= 0:
			var warn := Label.new()
			warn.name = "restless"
			var months := int(m["months_left"])
			warn.text = "May resign next month" if months <= 1 else "May resign in %d months" % months
			Palette.set_type(warn, "caption")
			Palette.verdict(warn, "bad")
			box.add_child(warn)
		Focus.tip(box, "Loyalty %d · restless below %d" % [floori(float(m["loyalty"])), roundi(float(data["line"]))])
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		return box

	func _side(m: Dictionary) -> Control:
		var box := HBoxContainer.new()
		box.name = "side"
		box.add_theme_constant_override("separation", 4)
		box.custom_minimum_size = Vector2(_widths["side"], 0)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var icon := TextureRect.new()
		var picture: Variant = icon_of.call(str(m["group"])) if icon_of.is_valid() else null
		icon.texture = Palette.sized(picture, 20) if picture is Texture2D else Palette.icon("group-" + str(m["group"]), 20)
		icon.custom_minimum_size = Vector2(20, 20)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.modulate = Palette.INK
		box.add_child(icon)
		var words := Label.new()
		words.text = str(m["side_label"])
		Palette.set_type(words, "caption")
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if str(m.get("wing", "")) == "":
			box.add_child(words)
			return box
		# Stage S43.5: under the side, the wing of the party the minister belongs to.
		var both := VBoxContainer.new()
		both.add_theme_constant_override("separation", 0)
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		both.add_child(words)
		var wing := Label.new()
		wing.name = "wing"
		wing.text = "%s wing" % str(m["wing"])
		Palette.set_type(wing, "caption")
		wing.theme_type_variation = "Muted"
		both.add_child(wing)
		box.add_child(both)
		return box

	## The back benches for `key`: who could take the post, with what bills would cost with each,
	## and the price of the change.
	func _bench(key: String) -> void:
		var p := _post(key)
		if p.is_empty():
			choosing = ""
			_posts()
			return
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 12)
		var back := Button.new()
		back.name = "back"
		back.text = "All posts"
		back.theme_type_variation = "Quiet"
		back.pressed.connect(func() -> void: choose(""))
		Focus.tip(back, "All posts (Esc)")
		top.add_child(back)
		var title := Label.new()
		title.name = "choosing"
		title.text = str(p["label"])
		Palette.set_type(title, "subtitle")
		title.add_theme_font_override("font", Palette.display(500))
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(title)
		add_child(top)
		var sitting := _minister(int(p["holder"]))
		if not sitting.is_empty():
			var now := PanelContainer.new()
			now.name = "sitting"
			now.add_theme_stylebox_override("panel", Palette._empty(8, 4))  # Stage S43.5: seven on the back benches fit at 1366x768
			now.add_child(_figures(sitting, "Now in post", p.get("areas", []), float(p["factor"])))
			add_child(now)
			var going := Label.new()
			going.name = "going"
			var knock := float(p["knock"])
			going.text = "%s goes to the back benches" % str(sitting["name"]) + (" · the others' loyalty %s" % Format.signed(-knock) if knock > 0.0 else "")
			going.theme_type_variation = "Muted"
			var going_margin := MarginContainer.new()
			going_margin.add_theme_constant_override("margin_left", 60)  # off the scale: under the name, past the row's margin (8), the roundel (40) and its gap (12)
			going_margin.add_theme_constant_override("margin_bottom", 8)
			going_margin.add_child(going)
			add_child(going_margin)
		_head("Back benches")
		var price := float(p["price"])
		var any := false
		for m in data["ministers"]:
			if int(m["post"]) >= 0 or bool(m["out"]) or waiting.values().has(int(m["number"])):
				continue
			any = true
			var row := PanelContainer.new()
			row.name = "bench_" + str(m["key"])
			row.add_theme_stylebox_override("panel", Palette._empty(8, 4))  # Stage S35: all six fit at 1366x768
			var line := _figures(m, "Back benches", [], float(m["factor"]))
			var end := Control.new()
			end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(end)
			# The price before the button, with the coin, as a bill's is.
			var cost := HBoxContainer.new()
			cost.name = "price"
			cost.add_theme_constant_override("separation", 4)
			cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var coin := TextureRect.new()
			coin.texture = Palette.icon("capital", 16)
			coin.custom_minimum_size = Vector2(16, 16)
			coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin.modulate = Palette.INK
			cost.add_child(coin)
			var figure := Label.new()
			figure.name = "figure"
			figure.text = "%.1f" % price
			Palette.set_type(figure, "body")
			figure.add_theme_font_override("font", Palette.text(600))
			cost.add_child(figure)
			line.add_child(cost)
			var button := Button.new()
			button.name = "appoint"
			button.text = "Appoint"
			button.custom_minimum_size = Vector2(Palette.em(96), 0)
			button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			button.disabled = capital_left >= 0.0 and price > capital_left + 1e-9
			var number := int(m["number"])
			button.pressed.connect(func() -> void: appoint.emit(key, number))
			Focus.tip(button, "Appoint %s as %s: %.1f political capital" % [str(m["name"]), str(p["label"]), price])
			button.accessibility_name = "Appoint %s, %.1f political capital" % [str(m["name"]), price]
			line.add_child(button)
			row.add_child(line)
			add_child(row)
		if not any:
			var none := Label.new()
			none.text = "No one on the back benches"
			none.theme_type_variation = "Muted"
			add_child(none)
