extends Control
## Stage S18.4: the country as a map, in the manner of a printed statistical map: the land in
## flat tints of one ink, darker where the figure is higher, an ink coast, a hard shadow under
## the land, and a key of the bands beneath. Each place the scenario names ([play.web] places)
## is one or more of the map's regions, printed as one piece: the lines between two regions of
## one place are not drawn.
##
## The map is read from a GeoJSON file the scenario names ([play.web] map, a path from the
## scenario's own folder): polygons, each with a `code`, and the lines between and around
## them, each with the codes either side (`a` and `b`, `b` empty on the coast). The open tool
## mapshaper writes both from any boundary file (docs/MODDING.md, "A map of the country");
## the United Kingdom's is the Office for National Statistics' regions (models/uk/map).
## Coordinates are a flat grid with north up, in any unit.

const Palette := preload("res://scripts/palette.gd")
const Format := preload("res://scripts/format.gd")

## The lower edge of each band of the figure, and the top of the scale. Five bands of one hue.
const BANDS := [0.0, 0.1, 0.2, 0.3, 0.4]
const TOP := 0.5
## The height the key takes beneath the land, and the least size the map is drawn at (the
## United Kingdom at 202 px across is 374 tall).
const KEY_HEIGHT := 56.0
const LEAST := Vector2(210, 438)

## The pointer came onto a place (its index in `places`), or left the land (-1); a place was
## pressed.
signal place_entered(index: int)
signal place_pressed(index: int)

## Why the file could not be read, or "". What the file says of its source.
var error := ""
var source := ""
## Rings that could not be cut into triangles, so are left unfilled: for the check.
var faults := PackedStringArray()
## The places: {label, regions: [codes], value (a share, or null), silent, note}.
var places: Array = []
## The place marked out (under the pointer, or its row in the table beside): -1 for none.
var chosen := -1:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
## What the figure is, for the key and the words under the pointer.
var measure := "Approval"  # stage S19: the one word for it, as on the top bar and in the tables beside

var _regions := {}  # code -> {name, rings: [PackedVector2Array]}: in the file's units, north at the top; only rings that can be filled
var _lines: Array = []  # {a, b, points}
var _bounds := Rect2()
var _laid_for := Vector2(-1, -1)
var _rings := {}  # code -> [PackedVector2Array] on the control
var _paths: Array = []  # {a, b, points} on the control
var _land := Rect2()
## Stage S24: true while the place marked out was chosen by the keys; the ring the map wears
## while it holds the keyboard by them (Palette.focus_ring, as every control's).
var by_key := false
var _ring := Palette.focus_ring()
## Stage S32: the map as a picture (the start screen's): the land in the main colour, the lines between
## regions in a paler one, no key, no figures, and nothing under the pointer or the keys. Set it
## before the map is in the tree. Parliament's map leaves it false.
var plain := false:
	set(on):
		plain = on
		if on:
			custom_minimum_size = Vector2.ZERO
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			focus_mode = Control.FOCUS_NONE
		_laid_for = Vector2(-1, -1)
		queue_redraw()


func _init() -> void:
	name = "map"
	custom_minimum_size = LEAST
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func() -> void:
		if chosen != -1 and not by_key:
			chosen = -1
			place_entered.emit(-1))
	# Stage S24: the map takes the keyboard. The arrows step its places in the order of the table
	# beside it (Down and Right the next, Up and Left the one before; Home and End the first and
	# the last), each marked out as under the pointer, its row in the table with it and its
	# figure in the line beneath the key; Enter or Space does what a click does. A place too small
	# for the pointer (London) is reached as easily as any.
	focus_mode = Control.FOCUS_ALL
	set_meta("focus_drawn", true)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(func() -> void:
		if by_key:
			by_key = false
			if chosen != -1:
				chosen = -1
				place_entered.emit(-1)
		queue_redraw())


## The tint of band `i`: card stock with more and more of the blue ink, the last the ink itself.
static func band_colour(i: int) -> Color:
	return Palette.CARD.lerp(Palette.BLUE, lerpf(0.16, 1.0, float(clampi(i, 0, BANDS.size() - 1)) / float(BANDS.size() - 1)))


## Stage S31: the bands when a place is above the top (a coalition's share passes 50%): 0 to 100
## in steps of 20, so the places do not all take the darkest tint.
const WIDE_BANDS := [0.0, 0.2, 0.4, 0.6, 0.8]
const WIDE_TOP := 1.0


## The band a figure falls in, among `bands` (BANDS unless given).
static func band_of(value: float, bands: Array = BANDS) -> int:
	var band := 0
	for i in bands.size():
		if value >= float(bands[i]):
			band = i
	return band


## Stage S31: the bands the map uses now: BANDS, or WIDE_BANDS when any place is above TOP.
func bands() -> Array:
	return WIDE_BANDS if wide() else BANDS


## Stage S31: the top of the key now.
func top_mark() -> float:
	return WIDE_TOP if wide() else TOP


## Stage S31: the words at the edges of the key's bands: "0 10 20 30 40 50%", or "0 20 40 60 80 100%".
func key_marks() -> PackedStringArray:
	var marks := bands().duplicate()
	marks.append(top_mark())
	var words := PackedStringArray()
	for i in marks.size():
		words.append("%d" % int(roundf(float(marks[i]) * 100.0)) + ("%" if i == marks.size() - 1 else ""))
	return words


## Stage S31: true when a place with a figure is above TOP.
func wide() -> bool:
	for place in places:
		if not bool(place.get("silent", false)) and place.get("value") != null and float(place["value"]) > TOP + 1e-9:
			return true
	return false


## Reads the map at `path`. Returns "" or why it could not be read (also kept in `error`).
func read(path: String) -> String:
	_regions.clear()
	_lines.clear()
	faults.clear()
	_laid_for = Vector2(-1, -1)
	error = ""
	if not FileAccess.file_exists(path):
		error = "no file at %s" % path
		return error
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not (parsed as Dictionary).get("features") is Array:
		error = "%s is not a GeoJSON collection of features" % path.get_file()
		return error
	source = str((parsed as Dictionary).get("attribution", ""))
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	# Stage S29: a shape that is not what GeoJSON says it is (a feature that is not an object, a
	# point that is not two numbers) is a fault, left out, and the rest drawn; never a script error.
	var n := 0
	var said_faults: Array = []  # what _points finds (an Array: a packed one would be copied)
	for feature in (parsed as Dictionary)["features"]:
		n += 1
		if not feature is Dictionary or not feature.get("geometry") is Dictionary:
			faults.append("feature %d has no geometry" % n)
			continue
		var said: Dictionary = feature.get("properties", {}) if feature.get("properties") is Dictionary else {}
		var kind := str(feature["geometry"].get("type", ""))
		var coordinates: Variant = feature["geometry"].get("coordinates", [])
		if not coordinates is Array:
			faults.append("feature %d: its coordinates are not a list" % n)
			continue
		if kind == "Polygon" or kind == "MultiPolygon":
			var code := str(said.get("code", ""))
			if code == "":
				continue
			var rings: Array = _regions.get(code, {}).get("rings", [])
			# A polygon's first ring is its edge; any others are holes in it, which a map of
			# regions that cover the land fills with another region, so they are passed over.
			for polygon in ([coordinates] if kind == "Polygon" else coordinates):
				if not polygon is Array or (polygon as Array).is_empty():
					faults.append("%s: a polygon that is not a list of rings" % code)
					continue
				if polygon is Array and not (polygon as Array).is_empty():
					var ring := _points(polygon[0], said_faults, code)
					if ring.size() >= 2 and ring[0] == ring[-1]:
						ring.remove_at(ring.size() - 1)
					if ring.size() < 3:
						continue
					if Geometry2D.triangulate_polygon(ring).is_empty():
						# Left unfilled (the lines round it still draw); the check holds that
						# the game's own map has none.
						faults.append("%s: a ring of %d points cannot be filled" % [code, ring.size()])
						continue
					rings.append(ring)
			_regions[code] = {"name": str(said.get("name", code)), "rings": rings}
		elif kind == "LineString" or kind == "MultiLineString":
			for line in ([coordinates] if kind == "LineString" else coordinates):
				var points := _points(line, said_faults, "line %d" % n)
				if points.size() >= 2:
					_lines.append({"a": str(said.get("a", "")), "b": str(said.get("b", "")), "points": points})
	for line in said_faults:
		faults.append(str(line))
	for code in _regions:
		for ring in _regions[code]["rings"]:
			for p in ring:
				low = low.min(p)
				high = high.max(p)
	if _regions.is_empty() or _regions.values().all(func(r: Dictionary) -> bool: return (r["rings"] as Array).is_empty()):
		error = "%s has no polygon with a code that can be drawn" % path.get_file()
		_regions.clear()
		return error
	_bounds = Rect2(low, high - low)
	queue_redraw()
	return ""


## A list of [x, y] as points, north turned to the top of the screen. Stage S29: a point that is
## not two finite numbers is left out and said in `faults` (once for its shape, `where`).
static func _points(list: Variant, faults: Array = [], where := "") -> PackedVector2Array:
	var out := PackedVector2Array()
	var bad := 0
	if not list is Array:
		faults.append("%s: its points are not a list" % where)
		return out
	for pair in list:
		if pair is Array and (pair as Array).size() >= 2 and (pair[0] is float or pair[0] is int) and (pair[1] is float or pair[1] is int) \
				and is_finite(float(pair[0])) and is_finite(float(pair[1])):
			out.append(Vector2(float(pair[0]), -float(pair[1])))
		else:
			bad += 1
	if bad > 0:
		faults.append("%s: %d points that are not two numbers" % [where, bad])
	return out


## The codes of the map's regions, and a region's name.
func codes() -> PackedStringArray:
	return PackedStringArray(_regions.keys())


func region_name(code: String) -> String:
	return str(_regions.get(code, {}).get("name", ""))


## The place a region belongs to (its index in `places`), or -1.
func place_of(code: String) -> int:
	for i in places.size():
		if code in (places[i].get("regions", []) as Array):
			return i
	return -1


## The place at a point of the control, or -1 off the land.
func place_at(at: Vector2) -> int:
	_lay_out()
	for code in _rings:
		for ring in _rings[code]:
			if Geometry2D.is_point_in_polygon(at, ring):
				return place_of(code)
	return -1


## A point well inside a place, on the control: the middle of the box round its largest piece
## if that is on the piece, else one of the piece's own points. For the checks.
func point_in(index: int) -> Vector2:
	_lay_out()
	var best := PackedVector2Array()
	var most := 0.0
	for code in places[index].get("regions", []):
		for ring in _rings.get(str(code), []):
			var area := _box(ring).get_area()
			if area > most:
				most = area
				best = ring
	if best.is_empty():
		return Vector2(-1, -1)
	var middle := _box(best).get_center()
	if Geometry2D.is_point_in_polygon(middle, best):
		return middle
	var triangles := Geometry2D.triangulate_polygon(best)
	if triangles.size() >= 3:
		return (best[triangles[0]] + best[triangles[1]] + best[triangles[2]]) / 3.0
	return best[0]


static func _box(ring: PackedVector2Array) -> Rect2:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	return box


## Where the land is drawn on the control.
func land() -> Rect2:
	_lay_out()
	return _land


func _lay_out() -> void:
	if _laid_for == size or _regions.is_empty():
		return
	_laid_for = size
	var room := Vector2(maxf(size.x - 8.0, 16.0), maxf(size.y - Palette.em(KEY_HEIGHT) - 8.0, 16.0))  # stage S29: the key grows with the text
	if plain:
		room = Vector2(maxf(size.x, 16.0), maxf(size.y, 16.0))  # stage S32: no key; the land fills its room
	var scale := minf(room.x / maxf(_bounds.size.x, 1.0), room.y / maxf(_bounds.size.y, 1.0))
	var drawn := _bounds.size * scale
	# The land stands at the top of its room, the key close beneath it.
	var origin := Vector2(floorf((size.x - 5.0 - drawn.x) * 0.5), 2.0)
	if plain:
		origin = ((size - drawn) * 0.5).floor()  # stage S32: in the middle of its room
	_land = Rect2(origin, drawn)
	_rings.clear()
	for code in _regions:
		var made := []
		for ring in _regions[code]["rings"]:
			made.append(_placed(ring, origin, scale))
		_rings[code] = made
	_paths.clear()
	for line in _lines:
		_paths.append({"a": line["a"], "b": line["b"], "points": _placed(line["points"], origin, scale)})


func _placed(points: PackedVector2Array, origin: Vector2, scale: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(points.size())
	for i in points.size():
		out[i] = origin + (points[i] - _bounds.position) * scale
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_key_input(event as InputEventKey)
	elif event is InputEventMouseMotion:
		var at := place_at((event as InputEventMouseMotion).position)
		by_key = false
		if at != chosen:
			chosen = at
			place_entered.emit(at)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at := place_at((event as InputEventMouseButton).position)
		if at >= 0:
			place_pressed.emit(at)
			accept_event()


func _key_input(event: InputEventKey) -> void:
	if not event.pressed or places.is_empty() or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
		return
	var at := chosen if by_key else -1
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_right", true):
		at = 0 if at < 0 else mini(at + 1, places.size() - 1)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_left", true):
		at = 0 if at < 0 else maxi(at - 1, 0)
	elif event.keycode == KEY_HOME:
		at = 0
	elif event.keycode == KEY_END:
		at = places.size() - 1
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if by_key and chosen >= 0:
			accept_event()
			if not event.echo:
				place_pressed.emit(chosen)
		return
	elif event.keycode == KEY_ESCAPE and by_key and chosen >= 0:
		choose_by_key(-1)
		accept_event()
		return
	else:
		return
	choose_by_key(at)
	accept_event()


## Stage S24: marks place `index` out by the keys (-1 for none), as the pointer does.
func choose_by_key(index: int) -> void:
	by_key = index >= 0
	if index != chosen:
		chosen = index
		place_entered.emit(index)
	queue_redraw()


## Stage S24: what a screen reader is given: the map's name, each place and its figure in one
## sentence (the table beside says the same, row by row), and while a place is marked out by
## the keys, that place as the description. Set as it is drawn, so only when it changes.
func _speak() -> void:
	var parts := PackedStringArray()
	for place in places:
		parts.append("%s %s" % [str(place.get("label", "")), _figure_of(place)])
	var said := "%s by place: %s" % [measure, ", ".join(parts)] if not parts.is_empty() else ""
	if accessibility_name != said:
		accessibility_name = said
	var about := ""
	if by_key and chosen >= 0 and chosen < places.size():
		about = "%s %s" % [str(places[chosen].get("label", "")), _figure_of(places[chosen])]
	if accessibility_description != about:
		accessibility_description = about


static func _figure_of(place: Dictionary) -> String:
	if bool(place.get("silent", false)):
		return "none"
	return Format.percent(float(place["value"])) if place.get("value") != null else "–"


## The line beneath the key names the place under the pointer and its figure; only a place
## with no figure needs more said (why it has none).
func _get_tooltip(at: Vector2) -> String:
	var i := place_at(at)
	return str(places[i].get("note", "")) if i >= 0 and bool(places[i].get("silent", false)) else ""


func _draw() -> void:
	if _regions.is_empty():
		return
	_lay_out()
	if plain:
		_draw_plain()
		return
	_speak()
	if has_focus(true):
		draw_style_box(_ring, Rect2(Vector2.ZERO, size))
	# The land: each region in its place's tint. Stage S31: no hard shadow under it.
	for code in _rings:
		var index := place_of(code)
		var place: Dictionary = places[index] if index >= 0 else {}
		var silent := bool(place.get("silent", false))
		var tint := Palette.PRESSED  # stage S31: a place with no figure yet, a shade off white
		if index >= 0 and not silent and place.get("value") != null:
			tint = band_colour(band_of(float(place["value"]), bands()))
		elif silent:
			tint = Palette.CARD
		for ring in _rings[code]:
			draw_colored_polygon(ring, tint)
			if silent:
				_hatch(ring)
	# The lines: between two places a fine one, round the coast a firmer one; none between
	# two regions of one place.
	for path in _paths:
		var a := place_of(str(path["a"]))
		var b := place_of(str(path["b"])) if str(path["b"]) != "" else -2
		if b == -2:
			draw_polyline(path["points"], Palette.INK, 1.5, true)
		elif a != b:
			draw_polyline(path["points"], Palette.INK, 1.0, true)
	# The place marked out: its own edge, heavier. Stage S31: a white band under an ink line, so the
	# edge shows on the darkest tint too (3 px of ink alone was lost there).
	if chosen >= 0 and chosen < places.size():
		var edge := []
		for path in _paths:
			var a := place_of(str(path["a"])) == chosen
			var b := str(path["b"]) != "" and place_of(str(path["b"])) == chosen
			if a != b:
				edge.append(path["points"])
		for points in edge:
			draw_polyline(points, Palette.CARD, 7.0, true)
		for points in edge:
			draw_polyline(points, Palette.INK, 3.0, true)
	_draw_key()


## Stage S32: the land as a picture: the main colour, the regions parted by fine lines of a paler shade of it.
func _draw_plain() -> void:
	for code in _rings:
		for ring in _rings[code]:
			draw_colored_polygon(ring, Palette.MAIN)
	var parting := Palette.MAIN.lerp(Palette.PAPER, 0.3)
	for path in _paths:
		if str(path["b"]) != "":
			draw_polyline(path["points"], parting, 1.0, true)


## Slanting lines across a ring: a place with no figure.
func _hatch(ring: PackedVector2Array) -> void:
	var box := _box(ring)
	var reach := box.size.y
	var x := box.position.x - reach
	while x < box.end.x:
		var stroke := PackedVector2Array([Vector2(x, box.end.y), Vector2(x + reach, box.position.y)])
		for piece in Geometry2D.intersect_polyline_with_polygon(stroke, ring):
			if piece.size() >= 2:
				draw_line(piece[0], piece[-1], Palette.MUTED, 1.0, true)
		x += 5.0


## The key beneath the land: the bands, light to dark, with the figure at each edge; a hatched
## box where a place has no figure; and the place marked out, in words.
func _draw_key() -> void:
	var body := Palette.text(500)
	var strong := Palette.text(600)
	var top := _land.end.y + 14.0
	# Stage S29: the key is read with the card: its words grow with the text, and its bands widen
	# with them so that the figures at their edges keep apart.
	var caps_px := Palette.type_size("caps")
	var under := Palette.em(15)
	var box := Vector2(maxf(26.0, minf(Palette.em(26), floorf((size.x - 60.0) / (BANDS.size() + 1.0)) - 2.0)), 10)  # wider only as far as the map is
	var x := 2.0
	for i in BANDS.size():
		var at := Rect2(Vector2(x + i * (box.x + 2.0), top), box)
		draw_rect(at, band_colour(i))
		draw_rect(at, Palette.INK, false, 1.0)
	var marks := key_marks()
	for i in marks.size():
		var words := marks[i]
		var centre := x + i * (box.x + 2.0) - 1.0
		draw_string(body, Vector2(centre - 20.0, top + box.y + under), words, HORIZONTAL_ALIGNMENT_CENTER, 40.0, caps_px, Palette.MUTED)
	var silent := false
	for place in places:
		silent = silent or bool(place.get("silent", false))
	if silent:
		var at := Rect2(Vector2(x + BANDS.size() * (box.x + 2.0) + 34.0, top), Vector2(box.y + 4.0, box.y))
		draw_rect(at, Palette.CARD)
		_hatch(PackedVector2Array([at.position, Vector2(at.end.x, at.position.y), at.end, Vector2(at.position.x, at.end.y)]))
		draw_rect(at, Palette.INK, false, 1.0)
		draw_string(body, Vector2(at.position.x - 13.0, top + box.y + under), "none", HORIZONTAL_ALIGNMENT_CENTER, 40.0, caps_px, Palette.MUTED)
	var line := measure
	var ink := Palette.MUTED
	if chosen >= 0 and chosen < places.size():
		var place: Dictionary = places[chosen]
		line = str(place.get("label", ""))
		if not bool(place.get("silent", false)) and place.get("value") != null:
			line += "  " + Format.percent(float(place["value"]))
		ink = Palette.INK
		if bool(place.get("silent", false)):
			line += "  none"
	draw_string(strong if ink == Palette.INK else body, Vector2(x, top + Palette.em(KEY_HEIGHT) - 8.0), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - x, Palette.type_size("caption"), ink)
