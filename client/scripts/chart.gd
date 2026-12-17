extends Control
## A time-series chart drawn by hand: one or two figures sharing one unit, policy changes
## marked on the time axis, values shown under the pointer. Click a legend entry to
## remove that figure. Stage S13.2: drawn straight onto the popup's card stock.
##
## Stage S20: a second figure of another unit, or of a size so unlike the first's that one axis
## would flatten them both (a balance of −£145bn beside receipts of £1.1tn), has a scale of its
## own on the right. Each scale's figures are then in its line's colour, and the legend names
## the lines; two figures that can share one axis honestly still do.

const Palette := preload("res://scripts/palette.gd")

signal series_removed(row: String)

var fmt: RefCounted  # format.gd
var entry := {}  # catalogue entry that sets the unit of the axis
var series: Array = []  # {row, label, values: PackedFloat64Array (already scaled for display), color, entry (stage S20: its own unit, if not `entry`'s), stepped (stage S23: a policy's setting, drawn as steps)}
var steps := PackedInt64Array()
var markers: Array = []  # {step, text}
var hover := -1
## Stage S24: true while the month read out was chosen by the keys (it stays when the pointer
## leaves); the ring the chart wears then (Palette.focus_ring, as every control's).
var _keyed := false
var _ring := Palette.focus_ring()
var _legend_boxes: Array = []  # [Rect2, row]
## Stage S19: a history of one month is a dot in an empty frame. Until it has two points the
## chart is not shown, and nor is what stands over it: `heading`, when the popup names it, or
## else the small-capitals label just before the chart in its box (a policy's "History"). A
## chart under no heading of its own (in a section that opens and shuts) is left as it is.
var heading: Control

const PAD_LEFT := 96.0
## Stage S17.1: the room the value labels have, PAD_LEFT or what the widest of them needs
## ("54.00p a litre" was cut short).
var _pad_left := PAD_LEFT
const PAD_RIGHT := 18.0
## Stage S20: PAD_RIGHT, or the room a second scale's figures need.
var _pad_right := PAD_RIGHT
const PAD_TOP := 40.0
const PAD_BOTTOM := 34.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Stage S24: a chart takes the keyboard in its card's order: Left and Right step the month
	# read out, Home and End go to the first and the last, as the pointer reads them. Its ring
	# is the house ring, drawn by _draw while it holds the keyboard by the keys.
	focus_mode = Control.FOCUS_ALL
	set_meta("focus_drawn", true)
	focus_entered.connect(_focus_moved.bind(true))
	focus_exited.connect(_focus_moved.bind(false))
	# Stage S14.1: the size its popup gives it, or this.
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(Palette.em(320), Palette.em(220))
	_show_when_worth()


func set_data(new_steps: PackedInt64Array, new_markers: Array) -> void:
	steps = new_steps
	markers = new_markers
	if hover >= steps.size():
		hover = steps.size() - 1 if _keyed else -1
	_show_when_worth()
	queue_redraw()


## True when there is a line to draw: two months or more.
## Stage S27: three. A line between two months says no more than the card's figure and its
## change beside it, and all three readers of the third reading called one "barely worth
## showing" (rule 9, which kept a chart of one point out, now keeps out one of two).
const FEWEST := 3


func worth_showing() -> bool:
	return steps.size() >= FEWEST


func _show_when_worth() -> void:
	var over := heading
	if over == null and get_parent() != null and get_index() > 0:
		var before := get_parent().get_child(get_index() - 1) as Label
		if before != null and before.theme_type_variation == "Heading":
			over = before
	if over == null:
		return
	visible = worth_showing()
	over.visible = visible


func has_row(row: String) -> bool:
	for s in series:
		if s["row"] == row:
			return true
	return false


func _plot_rect() -> Rect2:
	# Stage S14.1: one line needs no legend (the popup's title names it), so no room for one.
	# Stage S29: the room over the plot (the legend) and under it (the months) grows with the text.
	var top := Palette.em(PAD_TOP if series.size() > 1 else 14.0)
	return Rect2(_pad_left, top, maxf(10.0, size.x - _pad_left - _pad_right), maxf(10.0, size.y - top - Palette.em(PAD_BOTTOM)))


## Stage S20: the entry that sets a series' unit: its own, or the chart's.
func _entry_of(s: Dictionary) -> Dictionary:
	var own: Dictionary = s.get("entry", {})
	return own if not own.is_empty() else entry


## Stage S20: the lowest and highest of a series' values, or [INF, -INF] for none.
static func _extent(s: Dictionary) -> Vector2:
	var out := Vector2(INF, -INF)
	for v in s["values"]:
		if is_finite(v):
			out = Vector2(minf(out.x, v), maxf(out.y, v))
	return out


## Stage S20: true when the second series takes a scale of its own: it is in another unit, or
## the two are of such different sizes (one at least three times the other) that on one axis
## either line would take under a quarter of its height. Two that overlap, or are near enough
## in size for the gap between them to mean something (a group's approval and the country's),
## share one.
func split() -> bool:
	if series.size() < 2:
		return false
	var a := _entry_of(series[0])
	var b := _entry_of(series[1])
	if fmt != null and [a.get("shown_unit", a.get("unit", "")), fmt.is_money(a), fmt.is_rate(a), a.get("show_as", ""), a.has("levels")] \
			!= [b.get("shown_unit", b.get("unit", "")), fmt.is_money(b), fmt.is_rate(b), b.get("show_as", ""), b.has("levels")]:
		return true
	var one := _extent(series[0])
	var two := _extent(series[1])
	if one.x == INF or two.x == INF:
		return false
	var both := maxf(one.y, two.y) - minf(one.x, two.x)
	var size_one := maxf(absf(one.x), absf(one.y))
	var size_two := maxf(absf(two.x), absf(two.y))
	var unlike := maxf(size_one, size_two) >= 3.0 * minf(size_one, size_two)
	var flattened := both > 0.0 and minf(one.y - one.x, two.y - two.x) < both * 0.25
	return unlike and flattened


## Stage S27: the least span of a level's scale, as a share of its size.
const LEVEL_ROOM := 0.1


func _range(among: Array) -> Vector2:
	var lo := INF
	var hi := -INF
	for s in among:
		var e := _extent(s)
		lo = minf(lo, e.x)
		hi = maxf(hi, e.y)
	if lo == INF:
		return Vector2(0, 1)
	var per := _per_of(_entry_of(among[0]), maxf(absf(lo), absf(hi))) if not among.is_empty() else 0.0
	if lo == hi:
		var pad := absf(lo) * 0.05 if lo != 0.0 else 1.0  # a flat line, a little room round it
		# Stage S20: out to the gridlines either side of it, as a line that moves has (a flat line
		# stood in a frame whose top and foot were bare, between marks that were not its ends).
		var around := _nice_ticks(lo - pad, hi + pad, 5, per)
		if around.size() < 2:
			return Vector2(lo - pad, hi + pad)
		var step := around[1] - around[0]
		if not among.is_empty() and not _marked_at(_entry_of(among[0]), 0.5):
			step = maxf(step, 1.0)  # a whole number (an age) has a mark either side of it
		var ends := Vector2(floorf(lo / step + 1e-9) * step, ceilf(hi / step - 1e-9) * step)
		return ends if ends.y - ends.x > step * 0.5 else Vector2(ends.x - step, ends.y + step)
	# Stage S27: a level's scale spans at least a tenth of its size (LEVEL_ROOM), centred on the
	# line, so that a fall of 5% stands half the height and not the whole of it (all three readers
	# of the third reading read the scale as exaggerating the fall). Not from nought, which would
	# flatten every line; and not a rate's, whose points are its own measure (4.3% to 4.7% is the
	# move that matters), nor a scale that crosses nought.
	if not among.is_empty() and fmt != null and not fmt.is_rate(_entry_of(among[0])) and lo * hi > 0.0:
		var need := maxf(absf(lo), absf(hi)) * LEVEL_ROOM
		if hi - lo < need:
			var mid := (lo + hi) / 2.0
			var wide := Vector2(mid - need / 2.0, mid + need / 2.0)
			if lo > 0.0 and wide.x < 0.0:
				wide = Vector2(0.0, need)
			elif hi < 0.0 and wide.y > 0.0:
				wide = Vector2(-need, 0.0)
			lo = wide.x
			hi = wide.y
	var span := hi - lo
	var r := Vector2(lo - span * 0.08, hi + span * 0.08)
	# Stage S16.1: out to the gridlines either side of the data, so every line sits between two
	# labelled values.
	# Stage S19: and again if the wider range takes wider steps (poverty's line ran from over its
	# top gridline: the range ended at 19.85% and the marks, a tenth apart, at 19.8%).
	for again in 3:
		# Stage S30: the step itself, not two ticks' gap: a range finer than a step of two places
		# (0.01%) has under two ticks inside it, and is widened out to one step.
		var raw := (r.y - r.x) / 5.0
		if raw <= 0.0:
			break
		var step := _step_from(pow(10.0, floorf(log(raw) / log(10.0))), raw, per)
		var out := Vector2(floorf(lo / step + 1e-9) * step, ceilf(hi / step - 1e-9) * step)
		if out.is_equal_approx(r):
			break
		r = out
	return r


static func _nice_ticks(lo: float, hi: float, wanted := 5, per := 0.0) -> PackedFloat64Array:
	var span := hi - lo
	var raw := span / float(wanted)
	var power := pow(10.0, floorf(log(raw) / log(10.0)))
	var step := _step_from(power, raw, per)
	var ticks := PackedFloat64Array()
	var t := ceilf(lo / step) * step
	while t <= hi + step * 1e-9:
		ticks.append(t)
		t += step
	return ticks


func _x(i: int, rect: Rect2) -> float:
	if steps.size() <= 1:
		return rect.position.x + rect.size.x * 0.5
	return rect.position.x + rect.size.x * float(i) / float(steps.size() - 1)


func _y(v: float, rect: Rect2, r: Vector2) -> float:
	return rect.end.y - rect.size.y * (v - r.x) / (r.y - r.x)


## Stage S27: the one rule for a chart's lines: the first is the thing the card is about, in its
## own colour; every line after it is a comparison (the country beside a group, a statistic
## chosen in "Compare with…"), in an ink that carries no verdict, thinner, whatever colour its
## caller gave it. The country's line was brick, which since S26 is the red of the worse, and two
## readers of three read it as bad (the third reading); its scale was in the red text shade.
## Stage S27: the grey of an ink rule thinned (Palette.LINE, 3.5 to 1 on card stock), which reads
## as the background the line of the card stands out from; its scale's figures in the muted ink.
const COMPARE := Palette.LINE
const LINE_WIDTH := 2.5
const COMPARE_WIDTH := 1.5


## Stage S27: the colour series `n` is drawn in.
func colour_of(n: int) -> Color:
	return series[n]["color"] if n == 0 else COMPARE


## Stage S20: a series' colour for words and figures: the shade of it that reads on card stock
## (brick and sage are for fills; their text is the deeper red and green of the palette).
## Stage S24: so are the fills of good and bad, BETTER and WORSE.
static func _ink_of(colour: Color) -> Color:
	# Stage S25: a scale's figures in its line's ink say which line they measure, not good or bad.
	if colour == Palette.BRICK or colour == Palette.WORSE:
		return Palette.BAD  # not a verdict: the text shade of the second line's brick
	if colour == COMPARE:
		return Palette.MUTED  # stage S27: a comparison's scale, in the ink of a caption
	if colour == Palette.SAGE or colour == Palette.BETTER:
		return Palette.GOOD  # not a verdict: the text shade of a sage line
	return colour


## Stage S20: the right-hand scale's range, so that its marks fall on the left one's `steps`
## gridlines: the smallest round step (1, 2, 2.5 or 5 of a power of ten) that spans the
## series' values (`extent`) in that many steps, from a whole step below its lowest.
static func _aligned(extent: Vector2, steps: int, per := 0.0) -> Vector2:
	if extent.x == INF:
		return Vector2(0, 1)
	var lo := extent.x
	var hi := extent.y
	if hi - lo <= 0.0:
		var pad := absf(lo) * 0.05 if lo != 0.0 else 1.0
		lo -= pad
		hi += pad
	var raw := (hi - lo) / float(steps)
	var power := pow(10.0, floorf(log(raw) / log(10.0)))
	for k in 12:
		var step: float = power * [1.0, 2.0, 2.5, 5.0][k % 4] * pow(10.0, floorf(k / 4.0))
		if step < raw or (per > 0.0 and _places(PackedFloat64Array([step]), per) > MOST_PLACES):
			continue  # stage S30: and a mark of at most two places
		var start := floorf(lo / step + 1e-9) * step
		if start + step * steps >= hi - step * 1e-9:
			# Centred on the line, as far as whole steps allow.
			var spare := floori((start + step * steps - hi) / step / 2.0 + 1e-9)
			start -= spare * step
			return Vector2(start, start + step * steps)
	return Vector2(lo, hi)


## Stage S30: the first round step (1, 2, 2.5 or 5 of a power of ten) of at least `raw` whose
## mark needs at most MOST_PLACES places in the scale's unit `per` (0: any): 0.05% and not
## 0.025%, which marked every gridline to three places ("23.500%" over "23.475%").
const MOST_PLACES := 2


static func _step_from(power: float, raw: float, per := 0.0) -> float:
	for k in 40:
		var step: float = power * [1.0, 2.0, 2.5, 5.0][k % 4] * pow(10.0, floorf(k / 4.0))
		if step < raw * (1.0 - 1e-9):
			continue
		if per <= 0.0 or _places(PackedFloat64Array([step]), per) <= MOST_PLACES:
			return step
	return power * 10.0


## Stage S30: the unit a scale's marks are counted in (as _marks has it: a percentage point, a
## penny, a pound, a million, a billion...), for _step_from; 0 for marks in words or levels.
func _per_of(e: Dictionary, top: float) -> float:
	var pence := str(e.get("show_as", "")) == "pence"
	if fmt == null or e.has("levels") or (e.has("show_as") and not pence):
		return 0.0
	if pence:
		return 1.0
	if fmt.is_rate(e):
		return 0.01
	var money: bool = fmt.is_money(e)
	var per := float(fmt.minor) if money else 1.0
	var whole_to: float = fmt.COUNT_WHOLE_TO if (fmt.counted(e) or fmt.is_plain(e) or e.get("type", "") == "int") and not money else 1e6
	for unit in [1e12, 1e9, 1e6]:
		if top / per >= maxf(unit, whole_to):
			return per * unit
	return per


## Stage S20: a scale's gridline values, out to both ends of its range (see _range).
static func _ticks_for(r: Vector2, per := 0.0) -> PackedFloat64Array:
	var ticks := _nice_ticks(r.x, r.y, 5, per)
	# Stage S17.1: the gridlines at both ends of the range are drawn and marked, so no line runs
	# outside the marked values (the ends are whole steps: see _range).
	if ticks.size() > 1:
		var step: float = ticks[1] - ticks[0]
		if ticks[0] - r.x > step * 0.5 and is_equal_approx(roundf(r.x / step), r.x / step):
			ticks.insert(0, r.x)
		if r.y - ticks[-1] > step * 0.5 and is_equal_approx(roundf(r.y / step), r.y / step):
			ticks.append(r.y)
	return ticks


## Stage S20: true when the value `t` of a scale of entry `e` has a mark: a whole-number value
## (an age, a year, a level) is marked at whole numbers only.
static func _marked_at(e: Dictionary, t: float) -> bool:
	return not (((e.get("type", "") == "int" and not e.get("money", false)) or e.has("levels")) and not is_equal_approx(t, roundf(t)))


## Stage S20: each tick's mark, "" where it reads as the one below it (stage S17.1: £2.91tn twice).
func _said_marks(ticks: PackedFloat64Array, e: Dictionary) -> Dictionary:
	var out := {}
	var last := ""
	var said := _marks(ticks, e)
	for i in ticks.size():
		out[ticks[i]] = "" if said[i] == last else said[i]
		last = said[i]
	return out


## Stage S19: the marks of the value axis, one for each gridline. All of them in one unit, the
## largest's ("£0.5tn" under "£1.0tn", not "£500.00bn"), and to the fewest places that tell
## them all apart and are true ("−£145bn", "54p", "19.6%", "20.25%", "£2,905bn": no row of
## noughts, and no two gridlines with one mark between them). What the amount is of ("a
## litre") is in the popup's title, not on every mark.
func _marks(ticks: PackedFloat64Array, e: Dictionary) -> PackedStringArray:
	# Stage S20: `e` is the scale's own entry (the right-hand one's, for a second scale).
	var out := PackedStringArray()
	var pence := str(e.get("show_as", "")) == "pence"
	if fmt == null or e.has("levels") or (e.has("show_as") and not pence):
		for t in ticks:
			out.append(_label(t, e))
		return out
	var top := 0.0
	for t in ticks:
		top = maxf(top, absf(t))
	var per := 1.0
	var suffix := ""
	var money: bool = fmt.is_money(e) and not pence
	if pence:
		suffix = "p"
	elif fmt.is_rate(e):
		per = 0.01
		suffix = "%"
	else:
		if money:
			per = float(fmt.minor)
		# A number of people or of things is whole, as value() has it (stage S22: to a billion,
		# Format.COUNT_WHOLE_TO, and a plain number with it).
		var whole_to: float = fmt.COUNT_WHOLE_TO if (fmt.counted(e) or fmt.is_plain(e) or e.get("type", "") == "int") and not money else 1e6
		var units := [[1e12, "tn"], [1e9, "bn"], [1e6, "m"]]
		for i in units.size():
			if top / per >= maxf(float(units[i][0]), whole_to):
				# Stage S20: the next unit down where the largest's would take more than two places
				# ("£1,122.5bn", not "£1.1225tn" over "£1.1300tn").
				var at := i
				while at + 1 < units.size() and _places(ticks, per * float(units[at][0])) > 2 \
						and top / per >= maxf(float(units[at + 1][0]), whole_to):
					at += 1
				per *= float(units[at][0])
				suffix = str(units[at][1])
				break
	var places := _places(ticks, per)
	# Stage S22: a measure's short form carries its unit ("450m tonnes"): "m" alone stands only
	# after money.
	var noun: String = fmt.measure_noun(e)
	if noun != "" and suffix in ["m", "bn", "tn"]:
		suffix += " " + noun
	for t in ticks:
		var body: String = fmt.grouped(absf(t) / per, places)
		if fmt.is_nought(body):
			out.append(fmt.with_symbol("0") if money else "0" + (suffix if suffix in ["%", "p"] else ""))
			continue
		body += suffix
		out.append((fmt.MINUS if t < 0.0 else "") + (fmt.with_symbol(body) if money else body))
	return out


## The fewest places (up to 4) that say every tick exactly, in units of `per`.
static func _places(ticks: PackedFloat64Array, per: float) -> int:
	var places := 0
	while places < 4:
		var exact := true
		for t in ticks:
			var scaled: float = t / per * pow(10.0, places)
			exact = exact and absf(scaled - roundf(scaled)) < 1e-6 * maxf(1.0, absf(scaled))
		if exact:
			break
		places += 1
	return places


func _label(v: float, e: Dictionary) -> String:
	if fmt == null:
		return str(v)
	return fmt.value(e, int(v) if e.get("type", "") == "int" else v, true, false, true)


func _draw() -> void:
	var font := get_theme_default_font()
	# Stage S29: the axis, the legend and the read-out are read with the card: they grow with the text.
	var small := Palette.type_size("caption")
	var k := Palette.text_scale
	_speak()
	if has_focus(true):
		draw_style_box(_ring, Rect2(Vector2.ZERO, size))
	_pad_left = Palette.em(PAD_LEFT)
	_pad_right = PAD_RIGHT
	var rect := _plot_rect()
	_legend_boxes.clear()
	if series.is_empty():
		draw_string(font, Vector2(_pad_left, size.y * 0.5), "No history yet",
			HORIZONTAL_ALIGNMENT_LEFT, -1, Palette.type_size("body"), Palette.MUTED)
		return
	# Stage S20: the first series' scale on the left, and a second's on the right when it takes
	# one of its own (split); each scale's figures then in its line's colour.
	var two := split()
	var r := _range(series.slice(0, 1) if two else series)
	var r2 := _range(series.slice(1, 2)) if two else r
	var second: Dictionary = _entry_of(series[1]) if two else entry
	# Grid and value labels.
	var ticks := _ticks_for(r, _per_of(entry, maxf(absf(r.x), absf(r.y))))
	var marks := _said_marks(ticks, entry)
	for t in ticks:
		_pad_left = maxf(_pad_left, font.get_string_size(str(marks[t]), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + 16.0)
	if two and ticks.size() > 1:
		var e2 := _extent(series[1])
		r2 = _aligned(e2, ticks.size() - 1, _per_of(second, maxf(absf(e2.x), absf(e2.y))))
	var ticks2 := PackedFloat64Array()
	for i in (ticks.size() if two else 0):
		ticks2.append(r2.x + (r2.y - r2.x) * float(i) / float(maxi(ticks.size() - 1, 1)))
	var marks2 := _said_marks(ticks2, second) if two else {}
	for t in ticks2:
		_pad_right = maxf(_pad_right, font.get_string_size(str(marks2[t]), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + 16.0)
	rect = _plot_rect()
	var left_ink: Color = _ink_of(colour_of(0)) if two else Palette.MUTED
	for t in ticks:
		if not _marked_at(entry, t):
			continue
		var y := _y(t, rect, r)
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Palette.RULE, 1.0)
		if str(marks[t]) != "":
			draw_string(font, Vector2(4, y + roundf(5.0 * k)), str(marks[t]), HORIZONTAL_ALIGNMENT_RIGHT, _pad_left - 12, small, left_ink)
	var right_ink: Color = _ink_of(colour_of(1)) if two else Palette.MUTED
	for t in ticks2:
		if not _marked_at(second, t):
			continue
		var y := _y(t, rect, r2)
		draw_line(Vector2(rect.end.x, y), Vector2(rect.end.x + 4, y), right_ink, 1.0)
		if str(marks2[t]) != "":
			draw_string(font, Vector2(rect.end.x + 8, y + roundf(5.0 * k)), str(marks2[t]), HORIZONTAL_ALIGNMENT_LEFT, -1, small, right_ink)
	if r.x < 0.0 and r.y > 0.0:
		var zero := _y(0.0, rect, r)
		draw_line(Vector2(rect.position.x, zero), Vector2(rect.end.x, zero), Palette.MUTED, 1.0)
	# Time axis. Stage S19: the first month and the last are named under the two ends of the
	# plot, each inside it (the one name there was sat under the value marks and read as one of
	# them, and the line's end had no date); between them the start of each year, or of each
	# quarter when short, where there is room.
	if fmt != null and steps.size() > 0:
		var base := rect.end.y + roundf(20.0 * k)
		var free := Vector2(rect.position.x, rect.end.x)  # the room left between the two ends' names
		for i in ([0, steps.size() - 1] if steps.size() > 1 else [0]):
			var words: String = fmt.month_name(int(steps[i]), true)
			var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			var x := _x(i, rect)
			draw_line(Vector2(x, rect.end.y), Vector2(x, rect.end.y + 4), Palette.MUTED, 1.0)
			if steps.size() == 1:
				draw_string(font, Vector2(x - width * 0.5, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.MUTED)
			elif i == 0:
				draw_string(font, Vector2(x, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.MUTED)
				free.x = x + width + 16.0
			else:
				draw_string(font, Vector2(x - width, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.MUTED)
				free.y = x - width - 16.0
		var every := 12 if steps.size() > 30 else 3
		for i in range(1, steps.size() - 1):
			var step := int(steps[i])
			if (fmt.start_month + step) % every != 0:
				continue
			var words: String = fmt.month_name(step, true)
			var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			var x := _x(i, rect)
			if x - width * 0.5 < free.x or x + width * 0.5 > free.y:
				continue
			draw_line(Vector2(x, rect.end.y), Vector2(x, rect.end.y + 4), Palette.MUTED, 1.0)
			draw_string(font, Vector2(x - width * 0.5, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.MUTED)
			free.x = x + width * 0.5 + 16.0
	# Policy changes.
	for m in markers:
		var index := steps.find(int(m["step"]))
		if index < 0:
			continue
		var x := _x(index, rect)
		draw_dashed_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Palette.PENDING.darkened(0.2), 1.0, 4.0)
	# Lines.
	for n in series.size():
		var s: Dictionary = series[n]
		var on := r2 if two and n == 1 else r
		var points := PackedVector2Array()
		var values: PackedFloat64Array = s["values"]
		# Stage S23: a policy's setting is a step: it holds until the month it changes, then stands
		# at the new one (a rate that went from 20% to 21% in a day was a slope across a month).
		var stepped: bool = s.get("stepped", false)
		for i in mini(values.size(), steps.size()):
			if is_finite(values[i]):
				var p := Vector2(_x(i, rect), _y(values[i], rect, on))
				if stepped and points.size() > 0 and not is_equal_approx(points[-1].y, p.y):
					points.append(Vector2(p.x, points[-1].y))
				points.append(p)
			elif points.size() > 0:
				_polyline(points, colour_of(n), n)
				points = PackedVector2Array()
		_polyline(points, colour_of(n), n)
	# Legend, for two lines.
	var x := _pad_left
	for n in (series.size() if series.size() > 1 else 0):
		var s: Dictionary = series[n]
		var text: String = s["label"] + ("  ×" if series.size() > 1 and s != series[0] and s.get("removable", true) else "")
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		# Stage S27: a stretch of the line itself, its colour and its weight, where a square stood.
		var mid := roundf(20.0 * k)
		draw_line(Vector2(x, mid), Vector2(x + 12, mid), colour_of(n), LINE_WIDTH if n == 0 else COMPARE_WIDTH + 0.5)
		draw_string(font, Vector2(x + 18, mid + roundf(5.0 * k)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.TEXT)
		_legend_boxes.append([Rect2(x, mid - 12.0, width + 22, roundf(24.0 * k)), s["row"]])
		x += width + 40
	# Hover read-out.
	if hover >= 0 and hover < steps.size():
		var hx := _x(hover, rect)
		draw_line(Vector2(hx, rect.position.y), Vector2(hx, rect.end.y), Palette.MUTED, 1.0)
		var lines := PackedStringArray([fmt.month_name(int(steps[hover])) if fmt else str(steps[hover])])
		for n in series.size():
			var s: Dictionary = series[n]
			var values: PackedFloat64Array = s["values"]
			if hover < values.size() and is_finite(values[hover]):
				lines.append("%s: %s" % [s["label"], _label(values[hover], _entry_of(s))])
				draw_circle(Vector2(hx, _y(values[hover], rect, r2 if two and n == 1 else r)), 3.5, colour_of(n), true, -1.0, true)
		for m in markers:
			if int(m["step"]) == int(steps[hover]):
				lines.append(m["text"])
		var box_w := 0.0
		for line in lines:
			box_w = maxf(box_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x)
		var step := roundf(20.0 * k)
		var box := Rect2(hx + 10, rect.position.y + 6, box_w + 16, step * lines.size() + 8)
		if box.end.x > size.x - 4:
			box.position.x = hx - box.size.x - 10
		draw_style_box(Palette.card(0, 3, 1), box)
		for i in lines.size():
			draw_string(font, box.position + Vector2(8, step + step * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.TEXT)


func _polyline(points: PackedVector2Array, color: Color, n := 0) -> void:
	if points.size() >= 2:
		draw_polyline(points, color, LINE_WIDTH if n == 0 else COMPARE_WIDTH, true)
	elif points.size() == 1:
		draw_circle(points[0], 4.0 if n == 0 else 3.0, color, true, -1.0, true)  # a first month's one point: a mark that can be seen


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var rect := _plot_rect()
		var previous := hover
		hover = -1
		_keyed = false
		if steps.size() > 0 and rect.grow(8).has_point(event.position):
			var t := clampf((event.position.x - rect.position.x) / rect.size.x, 0.0, 1.0)
			hover = int(roundf(t * float(steps.size() - 1)))
		if hover != previous:
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for box in _legend_boxes:
			if box[0].has_point(event.position):
				series_removed.emit(box[1])
				return
	elif event is InputEventKey and (event as InputEventKey).pressed and steps.size() > 0:
		var key := event as InputEventKey
		if key.ctrl_pressed or key.alt_pressed or key.meta_pressed or key.shift_pressed:
			return
		var at := hover if hover >= 0 else steps.size() - 1
		if key.is_action_pressed("ui_left", true):
			at = at - 1 if hover >= 0 else at
		elif key.is_action_pressed("ui_right", true):
			at = at + 1 if hover >= 0 else at
		elif key.keycode == KEY_HOME:
			at = 0
		elif key.keycode == KEY_END:
			at = steps.size() - 1
		else:
			return
		read_month(clampi(at, 0, steps.size() - 1))
		accept_event()


## Stage S24: the month `index` read out (the line down it, each figure, the policy changes
## that month), as under the pointer; for the keys, and for the checks.
func read_month(index: int) -> void:
	_keyed = true
	if index != hover:
		hover = index
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover != -1 and not _keyed:
		hover = -1
		queue_redraw()


## Stage S24: the keyboard came (by the keys: the ring shows, the last month is read out) or
## went (the read-out goes with it).
func _focus_moved(entered: bool) -> void:
	if entered and has_focus(true) and hover < 0 and steps.size() > 0:
		read_month(steps.size() - 1)
	elif not entered and _keyed:
		_keyed = false
		hover = -1
	queue_redraw()


## Stage S24: what a screen reader is given: the chart's name says what it shows and how far
## ("Unemployment, January 2025 to May 2028: 4.3% to 4.7%", a line each), and its description
## the month read out, with each figure. Set as it is drawn, so only when it changes.
func _speak() -> void:
	var said := ""
	if fmt != null and steps.size() > 0 and not series.is_empty():
		var lines := PackedStringArray()
		for s in series:
			var values: PackedFloat64Array = s["values"]
			var first := -1
			var last := -1
			for i in mini(values.size(), steps.size()):
				if is_finite(values[i]):
					first = i if first < 0 else first
					last = i
			if first >= 0:
				lines.append("%s: %s to %s" % [s["label"], _label(values[first], _entry_of(s)), _label(values[last], _entry_of(s))])
		said = "%s to %s. %s" % [fmt.month_name(int(steps[0])), fmt.month_name(int(steps[-1])), "; ".join(lines)]
		if series.size() == 1 and not lines.is_empty():
			said = "%s, %s to %s: %s" % [series[0]["label"], fmt.month_name(int(steps[0])), fmt.month_name(int(steps[-1])), lines[0].substr(str(series[0]["label"]).length() + 2)]
	if accessibility_name != said:
		accessibility_name = said
	var month := ""
	if hover >= 0 and hover < steps.size() and fmt != null:
		var parts := PackedStringArray([fmt.month_name(int(steps[hover]))])
		for s in series:
			var values: PackedFloat64Array = s["values"]
			if hover < values.size() and is_finite(values[hover]):
				parts.append("%s %s" % [s["label"], _label(values[hover], _entry_of(s))])
		for m in markers:
			if int(m["step"]) == int(steps[hover]):
				parts.append(str(m["text"]))
		month = ", ".join(parts)
	if accessibility_description != month:
		accessibility_description = month
