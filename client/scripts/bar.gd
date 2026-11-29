extends Control
## A bar that grows right from the centre for a positive share and left for a negative one.

const Palette := preload("res://scripts/palette.gd")

var fraction := 0.0:  # -1 to 1
	set(value):
		fraction = value
		_tint()  # stage S22: its figure follows it
		queue_redraw()
## Stage S13.2: the colours of a rise and a fall (good and bad unless set otherwise). Stage S24:
## the fills of good and bad (BETTER, WORSE), as on the board; GOOD and BAD are for text.
var up_colour := Palette.BETTER
var down_colour := Palette.WORSE
## Stage S19: false for a bar in a column with nothing to show (a table of changes in the
## first month, with no month to change from): no centre line is drawn and no room is kept.
var marked := true:
	set(value):
		marked = value
		custom_minimum_size = Vector2(160, 18) if marked else Vector2.ZERO
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(160, 18) if marked else Vector2.ZERO


## Stage S19: the one rule of colour in a statistic's popup. Which side of the centre line a
## bar is on says which way; its colour says whether that is good for the statistic the
## popup is of: green when it is, red when it is not, ink where neither can be said
## (`better` is "high", "low" or ""). A fall in poverty was brick, because it was a fall.
## Stage S24: the board's green and red (BETTER, WORSE), not sage and brick: those two were one
## olive for a reader who does not see red from green (14.8 apart for a protanope).
func set_better(better: String) -> void:
	up_colour = Palette.INK if better == "" else (Palette.BETTER if better == "high" else Palette.WORSE)
	down_colour = Palette.INK if better == "" else (Palette.WORSE if better == "high" else Palette.BETTER)
	_tint()
	queue_redraw()


## Stage S22: the colour of a change's figure by the same rule as its bar: GOOD when the move
## (`d`, signed) is for the better (`better` "high" or "low"), BAD when for the worse, INK where
## neither can be said. A figure in ink beside a red bar read as no verdict at all.
static func tone(better: String, d: float) -> Color:
	if better == "" or d == 0.0:
		return Palette.INK
	return Palette.GOOD if (d > 0.0) == (better == "high") else Palette.BAD


## Stage S22: the figure a bar stands beside, coloured as the bar is (set_better, `fraction`):
## the text shade of its fill (BETTER is read as GOOD, WORSE as BAD), ink where the bar is ink,
## and muted where there is no bar (a move too small to show, "no change").
var figure: Label:
	set(value):
		figure = value
		_tint()


func _tint() -> void:
	if figure == null:
		return
	var fill := up_colour if fraction > 0.0 else down_colour
	var colour := Palette.MUTED if fraction == 0.0 else (Palette.GOOD if fill == Palette.BETTER else (Palette.BAD if fill == Palette.WORSE else Palette.INK))
	figure.add_theme_color_override("font_color", colour)


func _draw() -> void:
	if not marked:
		return
	var mid := size.x * 0.5
	draw_line(Vector2(mid, 0), Vector2(mid, size.y), Palette.INK, 1.5)
	var width := clampf(absf(fraction), 0.0, 1.0) * (mid - 2.0)
	if width < 1.0:
		return
	var color := up_colour if fraction > 0.0 else down_colour
	var x := mid if fraction > 0.0 else mid - width
	draw_rect(Rect2(x, 3, width, size.y - 6), color)
