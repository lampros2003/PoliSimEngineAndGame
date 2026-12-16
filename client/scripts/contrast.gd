extends RefCounted
## Stage S17.1: contrast, measured. The WCAG 2.1 contrast ratio between two colours, the
## colour one makes laid over another, the paper's tone at a place on the screen (the shader
## darkens it towards the corners), and, for a control on the screen, the colour its words are
## set in and the ground they stand on. The checks (tests/contrast_check.gd for the palette's
## pairs, tests/folds_check.gd for every popup and sheet as shown) hold text to TEXT, and text
## of LARGE_FROM pixels or more and marks that carry meaning to LARGE.

const Palette := preload("res://scripts/palette.gd")
const PoliticsPanel := preload("res://scripts/politics_panel.gd")
const Chart := preload("res://scripts/chart.gd")  # stage S27: its comparison line's ink

const TEXT := 4.5
const LARGE := 3.0
const LARGE_FROM := 18


static func _linear(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)


## Relative luminance (WCAG 2.1) of an opaque colour.
static func luminance(colour: Color) -> float:
	return 0.2126 * _linear(colour.r) + 0.7152 * _linear(colour.g) + 0.0722 * _linear(colour.b)


## The contrast ratio of two opaque colours, 1 to 21.
static func ratio(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## `top` laid over the opaque `under`.
static func over(top: Color, under: Color) -> Color:
	return Color(lerpf(under.r, top.r, top.a), lerpf(under.g, top.g, top.a), lerpf(under.b, top.b, top.a), 1.0)


## The ratio a piece of text must reach at `size_px`.
static func needed(size_px: int) -> float:
	return LARGE if size_px >= LARGE_FROM else TEXT


## The ground's tone at `uv` (0 to 1 across the screen). Stage S31: the ground is flat (no grain,
## no vignette), so it is PAPER everywhere.
static func paper_at(_uv: Vector2) -> Color:
	return Palette.PAPER


## The paper at its darkest, in a corner of the screen.
static func paper_darkest() -> Color:
	return paper_at(Vector2.ZERO)


## What a control paints behind its children, or a clear colour: a panel's or a button's
## flat box, a colour rectangle.
static func fill(control: Control) -> Color:
	var box: StyleBox = null
	if control is ColorRect:
		return (control as ColorRect).color
	if control is PanelContainer or control is Panel:
		box = control.get_theme_stylebox("panel")
	elif control is BaseButton:
		var button := control as BaseButton
		box = control.get_theme_stylebox("disabled" if button.disabled else ("pressed" if button.button_pressed else "normal"))
	elif control is LineEdit:
		box = control.get_theme_stylebox("normal")
	if box is StyleBoxFlat and (box as StyleBoxFlat).draw_center:
		return (box as StyleBoxFlat).bg_color
	return Color(0, 0, 0, 0)


## The opaque colour under a control's words: what it and the controls it sits in paint, down
## to the paper where it stands (at its darkest corner).
static func ground(control: Control) -> Color:
	var layers: Array[Color] = []
	var at: Node = control
	while at != null and at is Control:
		var colour := fill(at as Control)
		if colour.a > 0.0:
			layers.append(colour)
			if colour.a >= 0.999:
				break
		at = at.get_parent()
	var under := Color.BLACK
	if layers.is_empty() or layers[-1].a < 0.999:
		var view := control.get_viewport_rect().size
		var rect := control.get_global_rect()
		under = paper_at(rect.position / view)
		for corner in [Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
			var tone := paper_at((corner as Vector2) / view)
			if luminance(tone) < luminance(under):
				under = tone
	for i in range(layers.size() - 1, -1, -1):
		under = over(layers[i], under)
	return under


## How much of a control shows: its own and its parents' modulation.
static func shown(control: Control) -> Color:
	var m := Color.WHITE
	var at: Node = control
	while at != null and at is CanvasItem:
		m *= (at as CanvasItem).modulate
		if at == control:
			m *= (at as CanvasItem).self_modulate
		at = at.get_parent()
	return m


## The colours a control sets its words in, each with the pixel size: [[Color, int]]. A
## disabled button's are left out (a control that cannot be used is not held to a ratio).
static func inks(control: Control) -> Array:
	var out := []
	if control is Label:
		if (control as Label).text.strip_edges() != "":
			out.append([control.get_theme_color("font_color"), control.get_theme_font_size("font_size")])
	elif control is Button:
		var button := control as Button
		if button.text.strip_edges() != "" and not button.disabled:
			out.append([control.get_theme_color("font_pressed_color" if button.button_pressed else "font_color"), control.get_theme_font_size("font_size")])
	elif control is LineEdit:
		var edit := control as LineEdit
		if edit.text != "":
			out.append([control.get_theme_color("font_color"), control.get_theme_font_size("font_size")])
		elif edit.placeholder_text.strip_edges() != "":
			out.append([control.get_theme_color("font_placeholder_color"), control.get_theme_font_size("font_size")])
	elif control is RichTextLabel:
		var rich := control as RichTextLabel
		if rich.get_parsed_text().strip_edges() != "":
			var size_px := control.get_theme_font_size("normal_font_size")
			out.append([control.get_theme_color("default_color"), size_px])
			var tags := RegEx.create_from_string("\\[color=([^\\]]+)\\]")
			for found in tags.search_all(rich.text):
				out.append([Color.from_string(found.get_string(1), Color.MAGENTA), size_px])
	return out


## Every piece of text under `root` that is on screen and falls short: lines of
## "what: ink on ground, ratio against needed".
static func faults(root: Control) -> PackedStringArray:
	var out := PackedStringArray()
	var controls: Array = root.find_children("*", "Control", true, false)
	controls.append(root)
	for c in controls:
		var control := c as Control
		if not control.is_visible_in_tree() or control.size.x <= 0.0:
			continue
		var set_in := inks(control)
		if set_in.is_empty():
			continue
		var under := ground(control)
		var show := shown(control)
		for pair in set_in:
			var ink: Color = pair[0] * Color(show.r, show.g, show.b, 1.0)
			ink.a *= show.a
			var seen := over(ink, under)
			var got := ratio(seen, under)
			if got + 0.005 < needed(int(pair[1])):
				var words := ""
				if control is RichTextLabel:
					words = (control as RichTextLabel).get_parsed_text()
				else:
					words = str(control.get("text")) if str(control.get("text")) != "" else str(control.get("placeholder_text"))
				out.append("\"%s\" at %d px: #%s on #%s is %.2f to 1, under %.1f" % [
					words.left(36).replace("\n", " "), pair[1], seen.to_html(false), under.to_html(false), got, needed(int(pair[1]))])
	return out


## Every pair of ink and ground a walk of the screen cannot meet: the words the scripts draw
## themselves, the inks text is set in on every ground it may stand on, the theme's states
## under the pointer and pressed, and the marks that carry meaning. Each [what, ink, ground,
## the least ratio]; tests/contrast_check.gd holds them, so a change to the palette that
## breaks one fails.
static func pairs() -> Array:
	var dark := paper_darkest()
	var out := [
		# Words drawn by the scripts themselves.
		["a node's name, and an area's along the rim, on the board", Palette.INK, dark, TEXT],
		["a family's name by the ring of groups", Palette.MUTED, dark, TEXT],
		["the figure on the tag under the pointer", Palette.MUTED, Palette.CARD, TEXT],
		["the centre's caption", Palette.MUTED, Palette.CARD, TEXT],
		["a chart's scale", Palette.MUTED, Palette.CARD, TEXT],
		["a pennant's words, a good thing", Palette.CARD, Palette.BETTER, TEXT],
		["a pennant's words, a bad thing", Palette.CARD, Palette.WORSE, TEXT],
		["a pennant's words, neither", Palette.CARD, Palette.STEADY, TEXT],
		["a pennant's words, a question", Palette.INK, Palette.ASK, TEXT],
		# The theme's other states.
		["a button under the pointer", Palette.INK, Palette.HOVER, TEXT],
		["a button pressed", Palette.INK, Palette.PRESSED, TEXT],
		["Next month", Palette.PRIMARY_INK, Palette.PRIMARY, TEXT],
		["Next month under the pointer", Palette.PRIMARY_INK, Palette.PRIMARY_HOVER, TEXT],
		["Next month pressed", Palette.PRIMARY_INK, Palette.PRIMARY_PRESSED, TEXT],
		["Next month when it cannot be pressed", Palette.MUTED, Palette.PRESSED, TEXT],  # stage S31
		["a link under the pointer", Palette.LINK_HOVER, Palette.CARD, TEXT],
		["a tooltip, and a level chosen", Palette.CARD, Palette.INK, TEXT],
		["the row chosen in a menu or the search's matches", Palette.INK, over(Palette.CHOSEN, Palette.CARD), TEXT],
		# Marks that carry meaning.
		["an unmeasured link", over(Color(Palette.INK, 0.6), dark), dark, LARGE],
		["a group's approval gauge: the ink that keys what is filled", Palette.INK, dark, LARGE],
		["a policy's gauge", Palette.BLUE, dark, LARGE],
		["a change waiting, marked on a policy's gauge", Palette.PENDING, dark, LARGE],
		# Stage S26: a statistic's badge is the top bar's arrow on a disc of card stock: solid in
		# BETTER, the outline in WORSE, solid in ink (it was card on a disc of GOOD, and BAD on card).
		["a rise or a fall on a statistic's badge, good (the solid arrow on its disc)", Palette.mark_fill("good"), Palette.CARD, LARGE],
		["a rise or a fall on a statistic's badge, bad (the arrow's outline on its disc)", Palette.mark_fill("bad"), Palette.CARD, LARGE],
		["a rise or a fall on a statistic's badge, neither", Palette.mark_fill("neither"), Palette.CARD, LARGE],
		["a bar for a good change", Palette.BETTER, Palette.CARD, LARGE],
		["a bar for a bad change (its hollow edge)", Palette.WORSE, Palette.CARD, LARGE],
		# Stage S26: what is drawn hollow for the worse, its red edge on what is round it and in it.
		["a link's hollow arrowhead, bad: its red edge on its card", Palette.WORSE, Palette.CARD, LARGE],
		["a situation's flag, bad (hollow): its red edge on the paper", Palette.WORSE, dark, LARGE],
		["a situation's mark on its line, bad (hollow), on card stock", Palette.WORSE, Palette.CARD, LARGE],
		["spending in the Budget, a chart's second line", Palette.BRICK, Palette.CARD, LARGE],
		# Stage S24 (the audit's finding 14): a group's gauge. Green and red stand on the paper at
		# 3 to 1; mustard and grey cannot (2 to 1) and stay light, apart from the dark green and
		# red, so each is edged in ink (web.gd `_draw_group`) and held against that edge.
		["a group's gauge, good, on the paper", Palette.BETTER, dark, LARGE],
		# Stage S26: a bad gauge is hollow: its red edge on the paper and against the card inside.
		["a group's gauge, bad (hollow): its red edge on the paper", Palette.WORSE, dark, LARGE],
		["a group's gauge, bad (hollow): its red edge against the card inside", Palette.WORSE, Palette.CARD, LARGE],
		["a group's gauge, mixed, against the ink edge round it", Palette.MIXED, Palette.INK, LARGE],
		["a group's gauge, no figure, against the ink edge round it", Palette.NO_FIGURE, Palette.INK, LARGE],
		["the edge of the row chosen in a list", Palette.INK, Palette.CARD, LARGE],
	]
	# The inks text is set in, on every ground a control may stand on.
	var inks := {"ink": Palette.INK, "muted": Palette.MUTED, "a link's blue": Palette.BLUE, "good": Palette.GOOD, "bad": Palette.BAD,
		"a change waiting": Palette.PENDING}
	var grounds := {"card stock": Palette.CARD, "the top bar": Palette.BAR,
		"a field": Palette.FIELD, "card under the pointer": Palette.HOVER, "the paper at its darkest": dark}
	for ink in inks:
		for under in grounds:
			out.append(["text in %s on %s" % [ink, under], inks[ink], grounds[under], TEXT])
	# A state's colour on the board: a statistic's ring, a link.
	for state in [["good", Palette.BETTER], ["bad", Palette.WORSE], ["neither", Palette.STEADY]]:
		out.append(["a statistic's ring and a link, %s" % state[0], state[1], dark, LARGE])
	for i in Palette.SERIES.size():
		out.append(["a chart's line %d" % (i + 1), Palette.SERIES[i], Palette.CARD, LARGE])
	# Stage S27: a chart's comparison line, every line after the first (chart.gd COMPARE).
	out.append(["a chart's comparison line", Chart.COMPARE, Palette.CARD, LARGE])
	for i in PoliticsPanel.BLOC_COLOURS.size():
		out.append(["bloc %d's seats" % (i + 1), PoliticsPanel.BLOC_COLOURS[i], Palette.CARD, LARGE])
	for under in grounds:
		out.append(["the ring round what has the keyboard, on %s" % under, Palette.FOCUS, grounds[under], LARGE])
	return out


# Stage S23: the blocs' colours told apart, by everyone. Two blocs' seats stand side by side in
# the House, so every pair of the colours a scenario's blocs use must be apart for normal sight
# and for the two common kinds of colour blindness (about one man in twelve sees red and green
# poorly). Sight without red or green is simulated as Machado, Oliveira and Fernandes have it
# ("A physiologically-based model for simulation of color vision deficiency", IEEE TVCG 15(6),
# 2009), severity 1.0, applied to linear RGB; the difference is CIE 1976 ΔE in CIELAB (D65).
## Machado, Oliveira and Fernandes (2009), table at severity 1.0: protanopia, by row.
const PROTANOPIA := [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)]
## The same, deuteranopia.
const DEUTERANOPIA := [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)]
## Stage S24: the same, tritanopia (blue and yellow seen poorly; rare, about one in ten thousand).
const TRITANOPIA := [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)]
## The least ΔE76 between two blocs' colours for normal sight. About 2.3 is just noticeable
## between two large patches (Mahy, Van Eycken and Oosterlinck 1994); a seat is a dot of 6 to
## 8 px, and marks that small need several times that (Stone, Szafir and Setlur, "An
## engineering model for color difference as a function of size", 2014). The old Liberal and
## Scottish nationalist colours were 18.7 apart, and a reviewer could not tell their seats apart.
const APART := 25.0
## The least ΔE76 for a protanope or a deuteranope: over four times the just noticeable
## difference. Nine colours all 3 to 1 on card stock leave little room in lightness, which is
## what a reader without red and green tells colours by: the nine above keep 12, and the old
## Liberal and Scottish nationalist pair was 4.2.
## Stage S27: 20, from 10. A seat is a dot of 7 to 9 px, and at 10 (the third reading found three
## pairs at 12 to 15) a protanope could not tell Liberal from Green, Centre-left from Populist
## right, or Welsh nationalist from Others. With the colours chosen again the nine keep 21.
const APART_RED_GREEN := 20.0
## Every scenario is held to at least this many blocs' colours, whatever it uses.
const BLOCS_HELD := 8


## A colour as linear RGB, as one with the sight given ("normal", "protanopia",
## "deuteranopia", "tritanopia") sees it.
static func seen(colour: Color, sight := "normal") -> Vector3:
	var rgb := Vector3(_linear(colour.r), _linear(colour.g), _linear(colour.b))
	if sight == "normal":
		return rgb
	var m: Array = {"protanopia": PROTANOPIA, "tritanopia": TRITANOPIA}.get(sight, DEUTERANOPIA)
	return Vector3((m[0] as Vector3).dot(rgb), (m[1] as Vector3).dot(rgb), (m[2] as Vector3).dot(rgb)).clamp(Vector3.ZERO, Vector3.ONE)


## Linear sRGB to CIELAB (D65 white).
static func lab(rgb: Vector3) -> Vector3:
	var x := (0.4124564 * rgb.x + 0.3575761 * rgb.y + 0.1804375 * rgb.z) / 0.95047
	var y := 0.2126729 * rgb.x + 0.7151522 * rgb.y + 0.0721750 * rgb.z
	var z := (0.0193339 * rgb.x + 0.1191920 * rgb.y + 0.9503041 * rgb.z) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 216.0 / 24389.0 else (24389.0 / 27.0 * t + 16.0) / 116.0
	var fx: float = f.call(x)
	var fy: float = f.call(y)
	var fz: float = f.call(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


## ΔE76 between two colours as one with `sight` sees them.
static func difference(a: Color, b: Color, sight := "normal") -> float:
	return lab(seen(a, sight)).distance_to(lab(seen(b, sight)))


## Every pair of the first `count` of `colours` (at least BLOCS_HELD): [i, j, normal, protanopia,
## deuteranopia].
static func bloc_distances(count: int, colours: Array = PoliticsPanel.BLOC_COLOURS) -> Array:
	var out := []
	var n := mini(maxi(count, BLOCS_HELD), colours.size())
	for i in n:
		for j in range(i + 1, n):
			out.append([i, j, difference(colours[i], colours[j]), difference(colours[i], colours[j], "protanopia"),
				difference(colours[i], colours[j], "deuteranopia")])
	return out


## The pairs of blocs' colours too near to be told apart, by name where `labels` gives them.
static func bloc_faults(count: int, labels := PackedStringArray(), colours: Array = PoliticsPanel.BLOC_COLOURS) -> PackedStringArray:
	var out := PackedStringArray()
	if count > colours.size():
		out.append("%d blocs and %d colours: two blocs would share one" % [count, colours.size()])
	var name := func(i: int) -> String: return labels[i] if i < labels.size() else "bloc %d" % (i + 1)
	for d in bloc_distances(count, colours):
		if d[2] < APART or d[3] < APART_RED_GREEN or d[4] < APART_RED_GREEN:
			out.append("%s (#%s) and %s (#%s) are %.1f apart for normal sight (at least %.0f), %.1f for a protanope and %.1f for a deuteranope (at least %.0f)" % [
				name.call(d[0]), (colours[d[0]] as Color).to_html(false), name.call(d[1]), (colours[d[1]] as Color).to_html(false), d[2], APART, d[3], d[4], APART_RED_GREEN])
	return out


# Stage S24: good told from bad by everyone (the audit's finding 5). The green and red a change's
# figure and the badge are set in (GOOD, BAD), and the green and red that fill a statistic's ring,
# a group's gauge, a pennant, a link and a bar (BETTER, WORSE), were one olive for a protanope:
# 7.9 and 10.2 apart (CIELAB dE76), 20.3 and 17.9 for a deuteranope. They are held as far apart
# as the colours the stage found by search reach, for normal sight and the three kinds of colour
# blindness: VERDICT_APART is the least the blocs' colours keep for normal sight, which a reviewer
# found the least that small marks are told apart by (APART), now asked of every sight. The
# colour of a change waiting is held clear of the red (the two met at 7.4 for a deuteranope), and
# all four clear of ink, so that red never reads as the ink the words around it are set in.
# Stage S25: the text pair is held no more at VERDICT_APART. A verdict now wears a sign that is
# not colour (sign_faults), and S24's deep red, which held the text pair 25 apart, made bad read
# as the ink around it for a protanope (the second reading's B5). With the pair the owner
# approved back (palette.gd), what the text colours must still do is held instead: bad lighter
# than ink by BAD_LIGHTER (so bad never reads as ink again), good apart from muted by CLEAR (so a
# good figure never reads as a caption), for ordinary sight and the two common kinds of colour
# blindness (TEXT_SIGHTS); and every ink at 4.5 to 1 on its grounds (`pairs`). The fills stay
# VERDICT_APART apart for every sight, and all four clear of ink. "A change waiting at least
# CLEAR from bad" held only with S24's red (the approved pair meet at 7.4 for a deuteranope): a
# bad figure has its ring and a waiting one none, which sign_faults holds from the helper.
# Stage S26: the fills are held 25 apart no more. With every verdict a fill carries also told by
# a sign that is not colour (sign_faults: a bar, an arrow, the badge that is now the same arrow, a
# ring broken or whole, a link's dashes, a gauge, a flag), the fills go back to the pair the owner
# approved (docs/S26-PLAN.md, "One green and one red"): S24's deeper pair, kept so that colour
# alone told good from bad, beside the text pair read as two greens and two reds (the audit's
# finding 4). What is held instead: each sign from the drawing code, and the kept floors (3 to 1
# for marks and fills on their grounds, 4.5 to 1 for words on a fill: `pairs`), and every
# colour clear of ink by CLEAR. How far apart the fills are is still measured (`fill_distances`),
# for the summary, not held.
## The least dE76 between ink and the greens and reds, and between good and muted: over six times
## the just noticeable difference, the floor the S24 search kept every colour of text from ink,
## muted and blue.
const CLEAR := 15.0
## Stage S25: the least L* by which bad text stands lighter than ink: lightness is what a reader
## without red and green tells small text by. S24's red at L* 15 against ink at 16 read as ink in
## the second reading; the approved red keeps 16 or more for all three sights (32 against 16 for
## a protanope), and twelve leaves a palette change some room without letting bad sink to ink.
const BAD_LIGHTER := 12.0
const SIGHTS := ["normal", "protanopia", "deuteranopia", "tritanopia"]
const READERS := ["normal sight", "a protanope", "a deuteranope", "a tritanope"]
## Stage S25: the sights the text pair is held for (a tritanope, one in ten thousand, sees the
## green and the muted grey alike, 6.3 apart; the dot tells them).
const TEXT_SIGHTS := ["normal", "protanopia", "deuteranopia"]


## Every pair the verdict rests on: [what, a, b, least dE76, the sights it is held for].
static func verdict_pairs() -> Array:
	return [
		["good text (GOOD) and muted", Palette.GOOD, Palette.MUTED, CLEAR, TEXT_SIGHTS],
		["good (GOOD) and ink", Palette.GOOD, Palette.INK, CLEAR, SIGHTS],
		["bad (BAD) and ink", Palette.BAD, Palette.INK, CLEAR, SIGHTS],
		["a good fill (BETTER) and ink", Palette.BETTER, Palette.INK, CLEAR, SIGHTS],
		["a bad fill (WORSE) and ink", Palette.WORSE, Palette.INK, CLEAR, SIGHTS],
		# Stage S31: a group's middling approval is told from good, bad, a change waiting and no figure.
		["mixed approval (MIXED) and a good fill", Palette.MIXED, Palette.BETTER, CLEAR, SIGHTS],
		["mixed approval (MIXED) and a bad fill", Palette.MIXED, Palette.WORSE, CLEAR, SIGHTS],
		["mixed approval (MIXED) and a change waiting", Palette.MIXED, Palette.WAITING, CLEAR, SIGHTS],
		["mixed approval (MIXED) and no figure", Palette.MIXED, Palette.NO_FIGURE, CLEAR, SIGHTS],
	]


## Stage S26: how far apart the fills of good and bad are for each of SIGHTS, measured, not held.
static func fill_distances() -> Array:
	return SIGHTS.map(func(sight): return difference(Palette.BETTER, Palette.WORSE, sight))


## [what, normal, protanopia, deuteranopia, tritanopia, least, sights held] for each verdict pair.
static func verdict_distances() -> Array:
	var out := []
	for pair in verdict_pairs():
		var row: Array = [pair[0]]
		for sight in SIGHTS:
			row.append(difference(pair[1], pair[2], sight))
		row.append(pair[3])
		row.append(pair[4])
		out.append(row)
	return out


## Stage S25: CIELAB lightness L* of a colour as `sight` sees it.
static func lightness(colour: Color, sight := "normal") -> float:
	return lab(seen(colour, sight)).x


## Stage S25: [sight, L* of BAD, L* of INK] for each of TEXT_SIGHTS.
static func bad_lightness() -> Array:
	var out := []
	for sight in TEXT_SIGHTS:
		out.append([sight, lightness(Palette.BAD, sight), lightness(Palette.INK, sight)])
	return out


## The verdict pairs too near for some sight, and bad text too near ink in lightness, as lines.
static func verdict_faults() -> PackedStringArray:
	var out := PackedStringArray()
	for row in verdict_distances():
		for k in SIGHTS.size():
			if SIGHTS[k] in row[6] and float(row[1 + k]) < float(row[5]):
				out.append("%s: %.1f apart for %s, under %.0f" % [row[0], row[1 + k], READERS[k], row[5]])
	for row in bad_lightness():
		if float(row[1]) - float(row[2]) < BAD_LIGHTER:
			out.append("bad text (#%s) at L* %.1f against ink at %.1f for %s: under %.0f lighter" % [Palette.BAD.to_html(false), row[1], row[2],
				READERS[SIGHTS.find(row[0])], BAD_LIGHTER])
	return out


# Stage S25: good, bad and neither told apart without colour (the second reading's B5). For a
# protanope BAD is the ink around it (L* 15 against 16) and GOOD the muted grey (38 against 38):
# colour cannot carry three verdicts in small text. So a verdict wears a sign that is not
# colour, set with its colour in one place (Palette.verdict, Palette.draw_verdict), and a bar
# for the worse is hollow (bar.gd). What a script can hold of that is held here.
const Bar := preload("res://scripts/bar.gd")
const Web := preload("res://scripts/web.gd")  # stage S26: the board's signs, read from its drawing code


## Every way the sign could be lost, as lines of words: a verdict whose mark is wrong or not
## told from another's, a label the helper does not mark or colour as its verdict says, a
## left-set label without the mark's room, a bar for the worse not drawn as one for neither.
static func sign_faults() -> PackedStringArray:
	var out := PackedStringArray()
	var want := {"good": "dot", "bad": "ring", "neither": "", "nothing": "", "waiting": ""}
	for tone in want:
		if Palette.mark_kind(tone) != want[tone]:
			out.append("a verdict \"%s\" wears the mark \"%s\", not \"%s\"" % [tone, Palette.mark_kind(tone), want[tone]])
		var label := Label.new()
		label.text = "+0.40 pts"
		Palette.verdict(label, tone)
		if Palette.verdict_of(label) != tone:
			out.append("Palette.verdict did not record \"%s\" on its label" % tone)
		if label.get_theme_color("font_color") != Palette.VERDICT_INK[tone]:
			out.append("Palette.verdict set \"%s\" in #%s" % [tone, label.get_theme_color("font_color").to_html(false)])
		if label.get_theme_stylebox("normal").content_margin_left < Palette.mark_room(Palette.type_size("body")):
			out.append("a label set to the left as \"%s\" keeps no room for the mark" % tone)
		# The same label, given another verdict, changes its mark and colour with it.
		Palette.verdict(label, "bad" if tone != "bad" else "good")
		if Palette.verdict_of(label) == tone:
			out.append("a label's verdict did not change from \"%s\"" % tone)
		label.free()
	# Three verdicts, three signs: every pair differs in mark or, where both have none, in
	# lightness as every sight sees it (ink against muted).
	var tones := ["good", "bad", "neither"]
	for i in tones.size():
		for j in range(i + 1, tones.size()):
			if Palette.mark_kind(tones[i]) == Palette.mark_kind(tones[j]):
				out.append("\"%s\" and \"%s\" wear one mark" % [tones[i], tones[j]])
	# Stage S25: a change waiting is told from bad by the ring the bad wears and the waiting has
	# not (with the approved red the two inks meet at 7.4 for a deuteranope; S24's red kept 15).
	if Palette.mark_kind("bad") == Palette.mark_kind("waiting"):
		out.append("a change waiting and a bad one wear one mark")
	var bad := Palette.verdict(Label.new(), "bad")
	var waiting := Palette.verdict(Label.new(), "waiting")
	if Palette.mark_kind(Palette.verdict_of(bad)) != "ring" or Palette.mark_kind(Palette.verdict_of(waiting)) != "":
		out.append("Palette.verdict marks a bad label \"%s\" and a waiting one \"%s\"" % [Palette.mark_kind(Palette.verdict_of(bad)), Palette.mark_kind(Palette.verdict_of(waiting))])
	bad.free()
	waiting.free()
	# The mark carries meaning: 3 to 1 on card stock and the paper.
	# Stage S26: in the fill of its kind (a drawn mark is a fill, rule 13), not the text shade.
	for tone in ["good", "bad"]:
		if Palette.mark_fill(tone) != {"good": Palette.BETTER, "bad": Palette.WORSE}[tone]:
			out.append("the mark of \"%s\" is drawn in #%s, not its fill" % [tone, Palette.mark_fill(tone).to_html(false)])
		for under in [Palette.CARD, paper_darkest()]:
			if ratio(Palette.mark_fill(tone), under) + 0.005 < LARGE:
				out.append("the mark of \"%s\" is %.2f to 1 on #%s" % [tone, ratio(Palette.mark_fill(tone), under), under.to_html(false)])
	# Stage S25: an arrow alone (a headline chip) carries the verdict as the board's badge does:
	# solid for the better, hollow for the worse, solid in ink for neither; it points the way the
	# figure moved, keeps one width in every state, and stands on the top bar at 3 to 1.
	# Stage S26: in the fill of its kind (BETTER, WORSE; ink for neither), as the badge is.
	# Stage S27: neither is a plain arrow (a stem and an open head) in ink, kind "line": the solid
	# ink triangle it was told from the better one by colour alone.
	var arrows := {"good": ["solid", Palette.BETTER], "bad": ["hollow", Palette.WORSE], "neither": ["line", Palette.INK]}
	var widths := {}
	for tone in arrows:
		for way in [1, -1, 0]:
			var arrow := Label.new()
			Palette.set_type(arrow, "caption")  # stage S29
			Palette.verdict_arrow(arrow, tone, way)
			if Palette.verdict_of(arrow) != tone or Palette.arrow_of(arrow) != way:
				out.append("Palette.verdict_arrow recorded \"%s\" %d for \"%s\" %d" % [Palette.verdict_of(arrow), Palette.arrow_of(arrow), tone, way])
			if Palette.arrow_kind(tone) != arrows[tone][0]:
				out.append("an arrow \"%s\" is drawn %s, not %s" % [tone, Palette.arrow_kind(tone), arrows[tone][0]])
			if Palette.mark_fill(Palette.verdict_of(arrow)) != arrows[tone][1]:
				out.append("an arrow \"%s\" is drawn in #%s" % [tone, Palette.mark_fill(Palette.verdict_of(arrow)).to_html(false)])
			if arrow.text != "":
				out.append("an arrow \"%s\" is a glyph \"%s\", not drawn" % [tone, arrow.text])
			widths[arrow.get_combined_minimum_size().x] = true
			var points := Palette.arrow_points(Vector2.ZERO, Palette.type_size("caption"), way)
			if way != 0 and signf(points[1].y - points[0].y) != signf(way):
				out.append("an arrow for %s points the other way" % ("a rise" if way > 0 else "a fall"))
			arrow.free()
		if ratio(arrows[tone][1], Palette.BAR) + 0.005 < LARGE:
			out.append("the arrow \"%s\" is %.2f to 1 on the top bar" % [tone, ratio(arrows[tone][1], Palette.BAR)])
	if widths.size() != 1:
		out.append("an arrow's label takes %d widths across its states" % widths.size())
	if Palette.arrow_kind("good") == Palette.arrow_kind("bad"):
		out.append("arrows for the better and the worse are drawn alike")
	# Stage S27: the three kinds all different, and the hollow arrow's hole open at the smallest
	# badge (it was 1.3 px across there, and a colour-blind reader could not tell it from solid).
	if Palette.arrow_kind("neither") in [Palette.arrow_kind("good"), Palette.arrow_kind("bad")]:
		out.append("an arrow for neither is drawn as one for the better or the worse (%s)" % Palette.arrow_kind("neither"))
	var smallest := Palette.arrow_hole(Web.badge_radius(0.0) * Web.BADGE_ARROW)
	if smallest < 0.4:
		out.append("the hollow arrow at the smallest badge has a hole %.2f of its inside, under 0.4" % smallest)
	# Bars: for the worse hollow, for the better and for neither solid, both ways round.
	for spec in [["high", 0.5, false], ["high", -0.5, true], ["low", 0.5, true], ["low", -0.5, false], ["", 0.5, false], ["", -0.5, false]]:
		var bar := Bar.new()
		bar.set_better(spec[0])
		bar.fraction = spec[1]
		var figure := Label.new()
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		figure.text = "0.5"
		bar.figure = figure
		var said := "for the better" if not spec[2] and spec[0] != "" else ("for the worse" if spec[2] else "neither")
		if bar.hollow() != spec[2]:
			out.append("a bar %s (better \"%s\", %+.1f) is drawn %s" % [said, spec[0], spec[1], "hollow" if bar.hollow() else "solid"])
		var tone := Palette.verdict_of(figure)
		var expected := "bad" if spec[2] else ("good" if spec[0] != "" else "neither")
		if tone != expected:
			out.append("the figure of a bar %s is \"%s\", not \"%s\"" % [said, tone, expected])
		figure.free()
		bar.free()
	# Stage S26: every other verdict a fill carries on the board, with its sign, read from the
	# drawing code (web.gd), by rule 17's one idea: hollow or broken for the worse, solid for the
	# better.
	# The badge is the top bar's arrow: its verdict by `better` and the move, drawn by
	# Palette.draw_arrow, so solid for the better, hollow for the worse, ink for neither, in either
	# kind of rings.
	for spec in [["high", 1, "good"], ["high", -1, "bad"], ["low", 1, "bad"], ["low", -1, "good"], ["", 1, "neither"], ["", -1, "neither"]]:
		var tone := Web.badge_tone(spec[0], spec[1])
		if tone != spec[2]:
			out.append("a badge for a move %+d where better is \"%s\" says \"%s\", not \"%s\"" % [spec[1], spec[0], tone, spec[2]])
		if Palette.arrow_kind(tone) != arrows[spec[2]][0]:
			out.append("a badge \"%s\" is drawn %s" % [tone, Palette.arrow_kind(tone)])
	# The arrow's outline at the board's smallest badge (a disc of 7 px) is at least 1.5 px.
	if Palette.arrow_edge(Web.badge_radius(0.0) * Web.BADGE_ARROW) < 1.5:
		out.append("the hollow arrow on the smallest badge has an edge of %.1f px" % Palette.arrow_edge(Web.badge_radius(0.0) * Web.BADGE_ARROW))
	# The arrow stands inside its disc of card at every size of node, so it never lies on the ring.
	for r in [8.0, 14.0, 22.0, 40.0]:
		var disc := Web.badge_radius(r)
		for way in [1, -1]:
			for point in Palette.arrow_points(Vector2(0, -disc * 0.08 * way), disc * Web.BADGE_ARROW, way):
				if (point as Vector2).length() > disc - 0.5:
					out.append("a badge's arrow on a node of %.0f px reaches past its disc" % r)
	# A statistic's ring: whole where more is better, broken where less is better, whole for
	# neither; with plain rings all whole (the badge alone says better or worse there).
	for spec in [["better", false, false], ["worse", false, true], ["steady", false, false], ["worse", true, false]]:
		if Web.ring_broken(spec[0], spec[1]) != spec[2]:
			out.append("a ring \"%s\"%s is drawn %s" % [spec[0], " (plain)" if spec[1] else "", "broken" if spec[2] == false else "whole"])
	# A link: a hollow head for the worse alone.
	# Stage S28: and three forms that differ without colour: an unbroken line for the better,
	# round dots well apart for the worse, dashes for neither and a link not yet measured. In S26
	# the better was long dashes and the worse short ones over a faint line, and this held that
	# pattern; a reader who does not see red from green could not tell the two apart (S28.1,
	# finding 3), so it holds the forms now.
	var forms := {}
	for tone in ["better", "worse", "steady", "plain"]:
		forms[Web.link_form(tone)] = true
		if Web.link_head_hollow(tone) != (tone == "worse"):
			out.append("a link \"%s\" has a %s head" % [tone, "hollow" if Web.link_head_hollow(tone) else "solid"])
	if Web.link_form("better") != "line":
		out.append("a link for the better is drawn as %s, not an unbroken line" % Web.link_form("better"))
	if Web.link_form("worse") != "dots":
		out.append("a link for the worse is drawn as %s, not dots" % Web.link_form("worse"))
	if forms.size() < 3:
		out.append("better, worse and neither links share a form")
	var dash := Web.link_dash("steady")
	if absf(dash.x + dash.y - Web.LINK_PERIOD) > 0.01 or dash.y <= 0.0:
		out.append("a link for neither has dashes %s, not broken within a period of %.1f" % [dash, Web.LINK_PERIOD])
	# At every link's width and every size of screen (the board's unit runs 0.72 to 2.2): each dot
	# as wide as the link and at least 3.5 px, its gap at least two of its widths (else the dots
	# run into a line), and never closer than the dashes' period (no more to draw); a hollow head's
	# hole at least 2 px from its centre to its edge (a badge's hole under 2 px closed, S27).
	for unit in [0.72, 1.0, 1.4, 2.2]:
		for strength in [0.0, 0.5, 1.0]:
			var width: float = (1.5 + 4.0 * strength) * unit
			var dot := Web.link_dots(width, unit)
			if dot.x * 2.0 < maxf(width, 3.5):
				out.append("a dot of a link %.1f px wide is %.1f px across" % [width, dot.x * 2.0])
			if dot.y - dot.x * 2.0 < dot.x * 4.0 - 0.01 or dot.y < Web.LINK_PERIOD * unit - 0.01:
				out.append("the dots of a link %.1f px wide are %.1f px apart (%.1f across)" % [width, dot.y, dot.x * 2.0])
			if Web.link_head_hole(width, unit) < 2.0:
				out.append("a hollow head on a link %.1f px wide has a hole %.1f px from its centre" % [width, Web.link_head_hole(width, unit)])
	# A group's gauge: hollow under the floor, solid for good, mixed and no figure.
	for state in ["good", "mixed", "bad", "none"]:
		if Web.gauge_hollow(state) != (state == "bad"):
			out.append("a gauge \"%s\" is drawn %s" % [state, "hollow" if Web.gauge_hollow(state) else "solid"])
	# A situation's flag on the board: hollow for a bad one.
	for tone in ["good", "bad", "plain"]:
		if Web.flag_hollow(tone) != (tone == "bad"):
			out.append("a situation's flag \"%s\" is drawn %s" % [tone, "hollow" if Web.flag_hollow(tone) else "solid"])
	return out
