extends Control
## Stage S18.3: a plate: the picture at the head of a question put to the player, of election
## night, of the end of a term and of the start screen: a field of one flat colour, a white
## roundel in its middle with one large pictogram, and smaller ones either side of it.
## Nothing here is drawn for one event: a plate is made from a pictogram's name (the open
## set in client/icons) and a tone, so a scenario gives each of its questions a plate with
## one line (`[play.plates]`), and a mod's question has one without a line.

const Palette := preload("res://scripts/palette.gd")

const HEIGHT := 132.0
## Stage S28: in a window less than SHORT_WINDOW high, a plate at the head of a question's sheet
## (asked and answered alike) is SHORT_HEIGHT high: at its full height it put the answers' figures
## under the fold at 1366x768. Election night and the end of a term keep the full height.
const SHORT_HEIGHT := 72.0
const SHORT_WINDOW := 900.0
## The tones a plate may be printed in, by name. Stage S31: every plate is the main colour (stage S34: Commons green). The
## names stay so the models' plates still load. A plate carries no verdict: election night
## won or lost is told by the words and the mark beside the plate.
const TONES := {"ochre": Palette.MAIN, "blue": Palette.MAIN, "brick": Palette.MAIN, "sage": Palette.MAIN, "ink": Palette.MAIN}

## The pictogram in the roundel, and the smaller ones either side of it (none, or any number).
var icon := "government"
var beside: PackedStringArray = []
var tone: Color = Palette.MAIN
## Stage S31: kept for callers; a plate has no rays now.
var rays := 28


## A plate from what a scenario says of it: a pictogram's name, or {icon, tone, beside}.
## Stage S31: with no tone named, the main colour.
static func from(spec: Variant, fallback_icon := "government", fallback_tone := "blue") -> Control:
	var plate: Control = load("res://scripts/plate.gd").new()
	var said: Dictionary = spec if spec is Dictionary else ({"icon": str(spec)} if spec != null and str(spec) != "" else {})
	plate.icon = str(said.get("icon", fallback_icon))
	plate.tone = TONES.get(str(said.get("tone", fallback_tone)), Palette.MAIN)
	plate.beside = PackedStringArray(said.get("beside", []))
	return plate


## Stage S28: a sheet's plate's height in a window `window_height` high (see SHORT_WINDOW).
static func height_for(window_height: float) -> float:
	return SHORT_HEIGHT if window_height < SHORT_WINDOW else HEIGHT


func _init() -> void:
	name = "plate"
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Stage S24: a picture that says nothing the sheet's title and words do not: decoration, with no
	# name, so a screen reader passes over it (Godot gives an unnamed plain control no role to say).
	set_meta("decoration", true)
	resized.connect(queue_redraw)


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), icon, tone, beside, rays)


## Paints a plate on `canvas` in `rect`: used by the control above, and to make the game's own
## icon and opening picture (tests/make_art.gd). Stage S31: a flat field, no rays, no hard
## shadow, no frame; `_ray_count` is kept for callers.
static func paint(canvas: CanvasItem, rect: Rect2, picture: String, ink: Color, others: PackedStringArray = [], _ray_count := 28) -> void:
	if rect.size.x < 8.0 or rect.size.y < 8.0:
		return
	canvas.draw_rect(rect, ink)
	var centre := rect.get_center()
	# The smaller pictograms, in white on the field, either side of the roundel.
	var r := minf(rect.size.y * 0.41, rect.size.x * 0.3)
	var small := int(roundf(r * 0.8))
	var places := others.size()
	for i in places:
		var side := -1.0 if i % 2 == 0 else 1.0
		var step := float(i / 2 + 1)
		var x := centre.x + side * (r + 16.0 + (small + 24.0) * (step - 0.5))
		if x - small * 0.5 < rect.position.x + 8.0 or x + small * 0.5 > rect.end.x - 8.0:
			continue
		var at := (Vector2(x, centre.y) - Vector2(small, small) * 0.5).round()
		canvas.draw_texture_rect(Palette.icon(others[i], small), Rect2(at, Vector2(small, small)), false, Color(Palette.CARD, 0.92))
	# The roundel: white with an ink edge.
	canvas.draw_circle(centre, r, Palette.CARD, true, -1.0, true)
	canvas.draw_arc(centre, r, 0, TAU, 96, Palette.INK, 2.0, true)
	var px := int(roundf(r * 1.18))
	canvas.draw_texture_rect(Palette.icon(picture, px), Rect2((centre - Vector2(px, px) * 0.5).round(), Vector2(px, px)), false, Palette.INK)
