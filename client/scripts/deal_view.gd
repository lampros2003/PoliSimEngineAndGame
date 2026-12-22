extends VBoxContainer
## Stage S51: the Brexit deal in four parts (trade, money, borders, laws), as the model has it
## ([play.events] `deal`). A row a part: its name, what the text says, a track from close to the EU
## to apart from it with the text's place marked, and the votes that part costs in the whips'
## count. The filled stretch of a track is what the EU accepts in full; a text past it wears a ring
## and a short upright stands where the EU would sign it. Under the rows,
## two gauges: how far the EU accepts the text, with the line it signs at, and GDP fifteen years on
## against staying in, from nought to no deal, with a trade deal's figure as a tick. On a sheet the
## whips' count stands beside the parts and the gauges under them.

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")

const TRACK_WIDTH := 128.0
const TRACK_HEIGHT := 16.0
## The far end of every part's line, and how far a part must stand past the EU's terms to be marked.
const FAR := 4.0
const NEAR_ENOUGH := 0.05

## For the checks: a row a part, [name, words, place asked, place the EU signs, votes lost], and the
## two gauges' figures as they read.
var shown: Array = []
var accept_shown := ""
var gdp_shown := ""


func _init() -> void:
	name = "deal_view"
	add_theme_constant_override("separation", 8)


## `parts`: [{label, words, note, asked, text, most, against}], in the model's order. `deal`: {accept,
## signs, gdp, no_deal, ticks: [[name, gdp]]}. `count`: the whips' count, on a sheet.
func show_deal(parts: Array, deal: Dictionary, count: Control = null) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	shown = []
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", 32)
	add_child(holder)
	var grid := GridContainer.new()
	grid.name = "deal_parts"
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	holder.add_child(grid)
	grid.add_child(Palette.caps("The deal"))
	grid.add_child(Control.new())
	var ends := HBoxContainer.new()
	ends.custom_minimum_size.x = Palette.em(TRACK_WIDTH)
	var close := Palette.column_head("Close")
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ends.add_child(close)
	ends.add_child(Palette.column_head("Apart"))
	grid.add_child(ends)
	var lost := Palette.column_head("Votes lost")
	lost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(lost)
	for part in parts:
		_part_row(grid, part)
	if count != null:
		count.add_theme_constant_override("separation", 4)
		holder.add_child(count)
	var gauges := HBoxContainer.new()
	gauges.name = "deal_gauges"
	gauges.add_theme_constant_override("separation", 32)
	add_child(gauges)
	var accept := roundf(float(deal["accept"]))
	var signs := float(deal["signs"])
	accept_shown = "%d of 100" % int(accept)
	var eu := Gauge.new()
	eu.part = accept / 100.0
	eu.line_at = signs / 100.0
	eu.fill = Palette.VERDICT_FILL["good" if float(deal["accept"]) >= signs - 0.01 else "bad"]
	_gauge(gauges, "EU accepts", accept_shown, "good" if float(deal["accept"]) >= signs - 0.01 else "bad", eu,
		[["Signs at %d" % int(signs), signs / 100.0]], "eu_gauge")
	var gdp := float(deal["gdp"])
	var worst := float(deal["no_deal"])
	gdp_shown = Format.percent_change(gdp, 1)
	var economy := Gauge.new()
	economy.part = gdp / worst
	economy.fill = Palette.VERDICT_FILL["bad"]
	var words := [["No deal %s" % Format.percent_change(worst, 1), 1.0]]
	for tick in deal.get("ticks", []):
		economy.ticks.append(float(tick[1]) / worst)
		words.push_front(["%s %s" % [tick[0], Format.percent_change(float(tick[1]), 1)], float(tick[1]) / worst])
	_gauge(gauges, "GDP in the end", gdp_shown, "nothing" if Format.is_nought(gdp_shown) else "bad", economy, words, "gdp_gauge")


func _part_row(grid: GridContainer, part: Dictionary) -> void:
	var title := Label.new()
	title.text = str(part["label"])
	title.add_theme_font_override("font", Palette.text(600))
	grid.add_child(title)
	var said := HBoxContainer.new()
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.add_theme_constant_override("separation", 8)
	var words := Label.new()
	words.text = str(part["words"])
	said.add_child(words)
	if str(part.get("note", "")) != "":
		var note := Label.new()
		note.text = "· " + str(part["note"])
		note.theme_type_variation = "Muted"
		said.add_child(note)
	grid.add_child(said)
	var track := Track.new()
	track.asked = float(part["asked"])
	track.signed = float(part["text"])
	track.most = float(part["most"])
	track.custom_minimum_size = Vector2(Palette.em(TRACK_WIDTH), TRACK_HEIGHT)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(track)
	var against := Label.new()
	against.text = Format.grouped(roundf(float(part["against"])))
	against.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	against.add_theme_font_override("font", Palette.text(600))
	if Format.is_nought(against.text):
		against.theme_type_variation = "Muted"
	grid.add_child(against)
	shown.append([title.text, words.text, track.asked, track.signed, int(roundf(float(part["against"])))])


## A gauge: its name and figure on one line, its bar, and a word at each of its marks.
func _gauge(into: Control, what: String, figure: String, tone: String, bar: Gauge, words: Array, node: String) -> void:
	var box := VBoxContainer.new()
	box.name = node
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var title := Label.new()
	title.text = what
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var value := Label.new()
	value.text = figure
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_override("font", Palette.text(700))
	Palette.verdict(value, tone)
	head.add_child(value)
	box.add_child(head)
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(bar)
	var marks := Marks.new()
	marks.words = words
	marks.custom_minimum_size = Vector2(0, 16)
	marks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(marks)
	into.add_child(box)


## One part's line: what the EU accepts in full is the thick stretch from the left; the text's place
## is a dot in ink, a ring in the worse fill past that stretch, with an upright where the EU signs.
class Track extends Control:
	var asked := 0.0
	var signed := 0.0
	var most := 4.0

	func _draw() -> void:
		var r := 6.0
		var room := size.x - 2.0 * r
		var y := size.y / 2.0
		var at := func(place: float) -> float: return r + room * clampf(place / FAR, 0.0, 1.0)
		draw_line(Vector2(r, y), Vector2(r + room, y), Palette.LINE, 1.0)
		draw_rect(Rect2(r, y - 3.0, at.call(most) - r, 6.0), Palette.MIXED)
		if asked > most + NEAR_ENOUGH:
			if asked - signed > NEAR_ENOUGH:
				draw_rect(Rect2(at.call(signed) - 1.0, y - 8.0, 2.0, 16.0), Palette.INK)
			draw_circle(Vector2(at.call(asked), y), r, Palette.CARD)
			draw_arc(Vector2(at.call(asked), y), r - 1.0, 0.0, TAU, 24, Palette.WORSE, 2.0, true)
		else:
			draw_circle(Vector2(at.call(asked), y), r, Palette.INK)


## A gauge's bar: filled from the left, an ink upright at the line that matters, thin ticks.
class Gauge extends Control:
	var part := 0.0
	var line_at := -1.0
	var ticks: Array = []
	var fill := Palette.INK

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.NO_FIGURE)
		draw_rect(Rect2(0, 0, size.x * clampf(part, 0.0, 1.0), size.y), fill)
		for tick in ticks:
			draw_rect(Rect2(size.x * float(tick) - 0.5, 0, 1.0, size.y), Palette.INK)
		if line_at >= 0.0:
			draw_rect(Rect2(size.x * line_at - 1.0, -3.0, 2.0, size.y + 6.0), Palette.INK)


## The words under a gauge, each centred on its mark and kept inside the bar's ends.
class Marks extends Control:
	var words: Array = []

	func _draw() -> void:
		var font := Palette.text(400)
		var px := Palette.type_size("tick")
		var to := size.x
		for i in range(words.size() - 1, -1, -1):  # from the right, so each keeps clear of the next
			var said := str(words[i][0])
			var wide := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var x := maxf(minf(size.x * float(words[i][1]) - wide / 2.0, to - wide), 0.0)
			draw_string(font, Vector2(x, font.get_ascent(px)), said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED)
			to = x - 8.0
