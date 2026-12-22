extends VBoxContainer
## Stage S43.4: the whips' count of a vote on the Brexit deal, wing by wing and party by party, as
## the model counts it ([play.events] `whips`). A heading with the totals ("For 301 · Against 342"
## and the majority), then a row for each wing or party with seats: its party's colour, its name,
## a bar as long as its seats (the part for the deal filled, the part against in the other fill)
## and its figures, "158–0". The rows sum to the totals, and the totals to the majority the
## question's sheet states for putting the deal now.

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")

## The bar of the largest wing, in ems; the others in proportion to their seats.
const BAR_WIDTH := 120.0
const BAR_HEIGHT := 10.0

## For the checks: each row shown as [label, ayes, noes], and the totals.
var shown: Array = []
var ayes := 0
var noes := 0


func _init() -> void:
	name = "whip_count"
	add_theme_constant_override("separation", 8)


## `rows`: [{label, seats, ayes, noes, colour}], in the model's order; rows with no seats are left
## out. `columns`: how many columns of rows across (1 on a card, 2 on a question's sheet). Stage
## S43.5: on a sheet (2) the count is a line for each party in wings, its wings side by side, and
## the other parties together on the lines after (the sheet of the vote fits 1366x768 unscrolled).
func show_count(rows: Array, columns := 2) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	shown = []
	ayes = 0
	noes = 0
	var largest := 1.0
	for row in rows:
		if float(row["seats"]) > 0.0:
			ayes += roundi(float(row["ayes"]))
			noes += roundi(float(row["noes"]))
			largest = maxf(largest, float(row["seats"]))
	var head := HBoxContainer.new()
	head.name = "whip_head"
	head.add_theme_constant_override("separation", 12)
	var title := Palette.caps("Whips' count")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var totals := Label.new()
	totals.name = "whip_totals"
	totals.text = "For %d · Against %d" % [ayes, noes]
	head.add_child(totals)
	var majority := Label.new()
	majority.name = "whip_majority"
	majority.text = Format.signed(ayes - noes, 0)
	majority.add_theme_font_override("font", Palette.text(700))
	Palette.verdict(majority, "nothing" if ayes == noes else ("good" if ayes > noes else "bad"))
	head.add_child(majority)
	add_child(head)
	if columns >= 2:
		_by_party(rows, largest, columns == 2)
		return
	var grid := GridContainer.new()
	grid.name = "whip_rows"
	grid.columns = 5 * columns  # stage S51: with the part of the deal that costs its votes
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	add_child(grid)
	var bar_width := Palette.em(BAR_WIDTH)
	for row in rows:
		if float(row["seats"]) <= 0.0:
			continue
		var a := roundi(float(row["ayes"]))
		var n := roundi(float(row["noes"]))
		shown.append([str(row["label"]), a, n])
		var chip := ColorRect.new()
		chip.color = row["colour"]
		chip.custom_minimum_size = Vector2(4, 16)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(chip)
		var label := Label.new()
		label.text = str(row["label"])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var part := Label.new()
		part.text = str(row.get("part", ""))
		part.theme_type_variation = "Muted"
		grid.add_child(part)
		var bar := SeatBar.new()
		bar.part = float(row["seats"]) / largest
		bar.for_share = float(a) / maxf(float(a + n), 1.0)
		bar.custom_minimum_size = Vector2(bar_width, BAR_HEIGHT)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		var figure := Label.new()
		figure.text = Format.vote(a, n)
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		figure.custom_minimum_size = Vector2(Palette.em(56.0), 0)
		figure.add_theme_font_override("font", Palette.text(600))
		grid.add_child(figure)


## Stage S43.5: the count in party lines: a party in wings ("Conservative: One Nation") on a line of
## its own, its name then each wing's name, bar and figures; every other party on the lines after,
## its name and figures, as many to a line as there is room for.
## Stage S51: no `bars` where the count stands beside the deal's parts.
func _by_party(rows: Array, largest: float, bars := true) -> void:
	var parties := []
	var at := {}
	for row in rows:
		if float(row["seats"]) <= 0.0:
			continue
		var label := str(row["label"])
		var party := label.get_slice(": ", 0)
		if not at.has(party):
			at[party] = parties.size()
			parties.append({"name": party, "colour": row["colour"], "rows": []})
		(parties[at[party]]["rows"] as Array).append(row)
	var others := HFlowContainer.new()
	others.name = "whip_others"
	others.add_theme_constant_override("h_separation", 24 if bars else 16)
	others.add_theme_constant_override("v_separation", 4)
	for party in parties:
		var wings: Array = party["rows"]
		if wings.size() > 1:
			var line := HBoxContainer.new()
			line.name = "whip_party"
			line.add_theme_constant_override("separation", 8 if bars else 12)
			line.add_child(_chip(party["colour"]))
			var name_label := Label.new()
			name_label.text = str(party["name"])
			name_label.add_theme_font_override("font", Palette.text(600))
			name_label.custom_minimum_size.x = Palette.em(104.0 if bars else 96.0)
			line.add_child(name_label)
			for row in wings:
				var a := roundi(float(row["ayes"]))
				var n := roundi(float(row["noes"]))
				shown.append([str(row["label"]), a, n])
				var cell := HBoxContainer.new()
				cell.add_theme_constant_override("separation", 8)
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var wing := Label.new()
				wing.text = str(row["label"]).get_slice(": ", 1)
				wing.custom_minimum_size.x = Palette.em(96.0 if bars else 88.0)  # Stage S43.5: name, bar and figure kept together, the room after them
				cell.add_child(wing)
				if bars:
					var bar := SeatBar.new()
					bar.part = float(row["seats"]) / largest
					bar.for_share = float(a) / maxf(float(a + n), 1.0)
					bar.custom_minimum_size = Vector2(Palette.em(72.0), BAR_HEIGHT)
					bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					cell.add_child(bar)
				cell.add_child(_figure(a, n))
				line.add_child(cell)
			add_child(line)
		else:
			var row: Dictionary = wings[0]
			var a := roundi(float(row["ayes"]))
			var n := roundi(float(row["noes"]))
			shown.append([str(row["label"]), a, n])
			var cell := HBoxContainer.new()
			cell.add_theme_constant_override("separation", 8)
			cell.add_child(_chip(party["colour"]))
			var name_label := Label.new()
			name_label.text = str(row["label"])
			cell.add_child(name_label)
			var figure := _figure(a, n)
			figure.custom_minimum_size.x = 0.0
			cell.add_child(figure)
			others.add_child(cell)
	if others.get_child_count() > 0:
		add_child(others)


func _chip(colour: Color) -> ColorRect:
	var chip := ColorRect.new()
	chip.color = colour
	chip.custom_minimum_size = Vector2(4, 16)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip


func _figure(a: int, n: int) -> Label:
	var figure := Label.new()
	figure.text = Format.vote(a, n)
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	figure.custom_minimum_size = Vector2(Palette.em(56.0), 0)
	figure.add_theme_font_override("font", Palette.text(600))
	return figure


## A wing's seats as a bar: its length its seats against the largest wing's, the part for the deal
## filled in the good fill from the left and the part against in the bad fill.
class SeatBar extends Control:
	var part := 1.0
	var for_share := 0.0

	func _draw() -> void:
		var length := size.x * clampf(part, 0.0, 1.0)
		var h := size.y
		var yes := length * clampf(for_share, 0.0, 1.0)
		if yes > 0.0:
			draw_rect(Rect2(0, 0, yes, h), Palette.VERDICT_FILL["good"])
		if length - yes > 0.0:
			draw_rect(Rect2(yes, 0, length - yes, h), Palette.VERDICT_FILL["bad"])
