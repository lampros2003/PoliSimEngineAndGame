extends Control
## A bar that grows right from the centre for a positive share and left for a negative one.

const Palette := preload("res://scripts/palette.gd")

var fraction := 0.0  # -1 to 1
## Stage S13.2: the colours of a rise and a fall (good and bad unless set otherwise).
var up_colour := Palette.GOOD
var down_colour := Palette.BAD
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
## popup is of: sage when it is, brick when it is not, ink where neither can be said
## (`better` is "high", "low" or ""). A fall in poverty was brick, because it was a fall.
func set_better(better: String) -> void:
	up_colour = Palette.INK if better == "" else (Palette.SAGE if better == "high" else Palette.BRICK)
	down_colour = Palette.INK if better == "" else (Palette.BRICK if better == "high" else Palette.SAGE)
	queue_redraw()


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
