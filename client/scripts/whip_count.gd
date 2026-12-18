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
## out. `columns`: how many columns of rows across (1 on a card, 2 on a question's sheet).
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
	var grid := GridContainer.new()
	grid.name = "whip_rows"
	grid.columns = 4 * columns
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
