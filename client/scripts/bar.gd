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
		custom_minimum_size = Vector2(least, 18) if marked else Vector2.ZERO
		queue_redraw()
## Stage S30: the least width of a marked bar; a caller in a narrow card gives less (a statistic's
## "Behind last month's change" gives 88 ems, so the card keeps clear of the board's centre).
var least := 160.0:
	set(value):
		least = value
		if marked:
			custom_minimum_size = Vector2(least, 18)


func _ready() -> void:
	custom_minimum_size = Vector2(least, 18) if marked else Vector2.ZERO


## Stage S19: the one rule of colour in a statistic's popup. Which side of the centre line a
## bar is on says which way; its colour says whether that is good for the statistic the
## popup is of: green when it is, red when it is not, ink where neither can be said
## (`better` is "high", "low" or ""). A fall in poverty was brick, because it was a fall.
## Stage S24: the board's green and red (BETTER, WORSE), not sage and brick: those two were one
## olive for a reader who does not see red from green (14.8 apart for a protanope).
func set_better(better: String) -> void:
	_better = better
	up_colour = Palette.INK if better == "" else (Palette.BETTER if better == "high" else Palette.WORSE)
	down_colour = Palette.INK if better == "" else (Palette.WORSE if better == "high" else Palette.BETTER)
	_tint()
	queue_redraw()


## Stage S22: the colour of a change's figure by the same rule as its bar: GOOD when the move
## (`d`, signed) is for the better (`better` "high" or "low"), BAD when for the worse, INK where
## neither can be said. A figure in ink beside a red bar read as no verdict at all.
## Stage S25: given as the verdict's word, which Palette.verdict sets with its mark (the colour
## alone, `tone`, is gone: a figure in red read as ink to one man in twelve): "good", "bad" or
## "neither".
static func verdict(better: String, d: float) -> String:
	if better == "" or d == 0.0:
		return "neither"
	return "good" if (d > 0.0) == (better == "high") else "bad"


## Stage S22: the figure a bar stands beside, coloured as the bar is (set_better, `fraction`):
## the text shade of its fill (BETTER is read as GOOD, WORSE as BAD), ink where the bar is ink,
## and muted where there is no bar (a move too small to show, "no change").
## Stage S24: the `better` set_better was given, for what a screen reader is told.
var _better := ""
var figure: Label:
	set(value):
		figure = value
		_tint()


func _tint() -> void:
	if figure == null:
		return
	var fill := up_colour if fraction > 0.0 else down_colour
	# Stage S25: with the sign that is not colour (Palette.verdict), as the bar is hollow or solid.
	Palette.verdict(figure, "nothing" if fraction == 0.0 else ("good" if fill == Palette.BETTER else ("bad" if fill == Palette.WORSE else "neither")))


func _draw() -> void:
	_speak()
	if not marked:
		return
	var mid := size.x * 0.5
	draw_line(Vector2(mid, 0), Vector2(mid, size.y), Palette.INK, 1.5)
	var width := clampf(absf(fraction), 0.0, 1.0) * (mid - 2.0)
	if width < 1.0:
		return
	var color := up_colour if fraction > 0.0 else down_colour
	var x := mid if fraction > 0.0 else mid - width
	if hollow():
		# Stage S25: a bar for the worse is hollow (rule 17), an edge of its red on the card; for
		# the better and for neither it is solid. A deep red bar was the neutral ink bar to a
		# reader who does not see red from green (L* 15 against 16).
		draw_rect(Rect2(x + EDGE / 2.0, 3.0 + EDGE / 2.0, maxf(width - EDGE, 0.5), size.y - 6.0 - EDGE), color, false, EDGE)
	else:
		draw_rect(Rect2(x, 3, width, size.y - 6), color)


## Stage S25: the edge of a hollow bar.
const EDGE := 2.0


## Stage S25: whether the bar as it stands is drawn hollow: it is for the worse (its fill is
## WORSE). For the checks as for the drawing.
func hollow() -> bool:
	return fraction != 0.0 and (up_colour if fraction > 0.0 else down_colour) == Palette.WORSE


## Stage S24: what a screen reader is given for a bar: its figure, which way it went and
## whether that is for the better ("+0.3 pts, up, for the better"), and as its description
## which way is good. Set as it is drawn, so only when it changes.
func _speak() -> void:
	var words := PackedStringArray()
	if figure != null and figure.text != "":
		words.append(figure.text)
	if marked:
		if fraction == 0.0:
			words.append("no change")
		else:
			words.append("up" if fraction > 0.0 else "down")
			if _better != "":
				words.append("for the better" if (fraction > 0.0) == (_better == "high") else "for the worse")
	var said := ", ".join(words)
	if accessibility_name != said:
		accessibility_name = said
	var about: String = {"high": "more is better", "low": "less is better"}.get(_better, "")  # Stage S31: a description for a reader only, never a tooltip
	if accessibility_description != about:
		accessibility_description = about
