extends RefCounted
## Stage S49.7: the National Taboo's mark (docs/S49-DESIGN.md, part 3; docs/S49-PLAN.md, "S49.2,
## S49.6 and S49.7, as built"). A taboo is an issue the country weighs far beyond its size
## elsewhere, and a line on one policy. The model declares each one ([taboo.<name>], read through
## the bridge's `taboos()`): its label, its line (lever, `at`, `above`), what crossing it costs in
## capital (`capital`, a multiple) and the rows of its figure, its fading blow and its cost in
## points of approval.
##
## The mark is a small diamond in the despatch-box red with an ink edge, set at the top left of a
## node (the waiting mark is at the top right). A taboo whose line is crossed, or whose blow still
## fades, wears it hollow: hollow is for the worse on every mark (rule 17).

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")

const COLOUR := Palette.PRIMARY


## The diamond, centred at `c`, `half` from its centre to a point.
static func draw_mark(canvas: CanvasItem, c: Vector2, half: float, broken: bool, alpha := 1.0) -> void:
	var points := PackedVector2Array([c + Vector2(0, -half), c + Vector2(half, 0), c + Vector2(0, half), c + Vector2(-half, 0)])
	var edge := maxf(1.5, half * 0.22)
	if broken:
		canvas.draw_colored_polygon(points, Color(Palette.CARD, alpha))
		var inner := PackedVector2Array()
		for p in points:
			inner.append(c + (p - c) * 0.72)
		inner.append(inner[0])
		canvas.draw_polyline(inner, Color(COLOUR, alpha), maxf(2.0, half * 0.38), true)
	else:
		canvas.draw_colored_polygon(points, Color(COLOUR, alpha))
	var ring := points.duplicate()
	ring.append(points[0])
	canvas.draw_polyline(ring, Color(Palette.INK, alpha), edge, true)


## The mark as a control, for a card's row or a sheet's tile.
class Mark extends Control:
	const Outer := preload("res://scripts/taboo.gd")
	var broken := false

	func _init(px: float, hollow := false) -> void:
		broken = hollow
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Outer.draw_mark(self, size / 2.0, minf(size.x, size.y) / 2.0 - 1.0, broken)


## The taboos from the bridge, by name.
static func read(game: Object) -> Dictionary:
	var out := {}
	if game == null or not game.has_method("taboos"):
		return out
	for t in game.taboos():
		out[str(t["name"])] = t
	return out


## Whether `value` stands past the taboo's line (false for a taboo with no line).
static func past(taboo: Dictionary, value: Variant) -> bool:
	if not taboo.has("lever") or value == null:
		return false
	var at := float(taboo["at"])
	return float(value) > at if bool(taboo["above"]) else float(value) < at


## The words of a level policy's line: the first level past it ("Pension Credit only").
static func level_past(taboo: Dictionary, levels: Array, lowest: int) -> String:
	var at := int(round(float(taboo["at"])))
	var index := (at + 1 if bool(taboo["above"]) else at - 1) - lowest
	if index >= 0 and index < levels.size():
		return str(levels[index])
	return ""


## "×2" for a capital multiple.
static func times(capital: float) -> String:
	return "×" + (String.num(capital, 0) if is_equal_approx(capital, roundf(capital)) else String.num(capital, 1))


## A share of the vote as points with their sign ("−0.4 pts").
static func points(share: float) -> String:
	return Format.signed(share * 100.0, 1) + " pts"
