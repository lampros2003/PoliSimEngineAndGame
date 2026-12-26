extends VBoxContainer
## A question's answers, each with what it would do, in figures, on the question's
## sheet: a row an answer, its label and the model's words for it, then its figures; a column a
## figure: approval always, the Budget balance where the answers differ in it, then the
## statistics, groups of voters or Budget lines the answers differ on most (no column
## that says the same for every answer). Each figure is the change from now to the month its column is
## read at, with its verdict's mark (`Palette.verdict`), in one unit down its column.
## The figures are the engine's own (the bridge's `request_answers`): each answer given and a year
## run, whatever other questions come in it. A column is read in the last month in which the answers' work
## on it is done and not yet over (`Answers::month_of`), so what an answer did for six months is not looked for after a
## year; the table is headed "In a year", and a column read before that says when under its name. While they are
## worked out the columns stand with dashes (not yet known) under "Measuring…", as a policy's
## card does; the answers' buttons work all the while.
## Where an answer costs or earns political capital (sacking a minister), a column
## "Political capital" with each answer's figure in whole capital, the change in what the month
## earns (`set_capital`); a cost larger than the capital the player has is marked (`short`).
## A first, muted row, "Regardless", gives where each figure goes by
## then with the question left unanswered (the engine's `none`); each answer's row gives only its
## own part, the difference from that row, and nothing where it makes none. A column that
## reads the same for every answer is not shown, but for approval.

## The first row's words: what comes whatever the answer.
const WHATEVER := "Whatever you choose"
const Palette := preload("res://scripts/palette.gd")
const Bar := preload("res://scripts/bar.gd")
const Format := preload("res://scripts/format.gd")

## The width of a figure's column, and how many columns of figures there are at most: approval,
## the Budget balance and the two the answers differ on most.
const FIGURE_WIDTH := 112.0
const COLUMNS_MOST := 4
## The least width the answers' words keep beside the Budget balance.
const WORDS_LEAST := 300.0
## The months a sheet looks ahead.
const MONTHS := 12
## Money under this share of the largest in its column is nothing beside it, and is not shown: an answer that spends
## nothing stood at −£3m a year beside −£486m, from the pay a slightly worse service costs in time.
const LEAST := 0.02
const GAP := 16

var fmt: RefCounted
## The answers' labels and words, in order.
var answers: PackedStringArray = []
var words: PackedStringArray = []
## For the checks: what is shown, by column label, one text an answer ({} while measuring).
var shown := {}
## For the checks: the columns shown, as [row key, label, entry, texts].
var shown_rows := []
## For the checks and the report: by column label, the "Regardless" text,
## and by row key the value there with no answer and the column's largest part (its unit).
var whatever := {}
var paths := {}
## For the checks: the stated column that gave way to the Budget balance, "" when none did.
var yielded := ""
## Each column shown, by its heading: {d (one an answer), better}.
var judged := {}
var heading_text := ""
var measuring := true
## How many times the figures were filled. One sheet has one measurement: a second
## fill (a late reply to a request made twice) could change its columns after the player read them.
var fills := 0
var _grid: GridContainer
var _width := 0.0
## False in a game without political capital: no capital column ever.
var _capital_on := true
## The capital column for the next fill ({} for none): {given, d, texts}; and, for the
## checks and main, which answers cost more capital than the player has.
var _capital_item := {}
var short: Array = []
## Columns whose figures the model states ({given, d, texts}), shown whatever
## and with one column more room: a leadership challenge's "Party" and "Chance of losing".
var _stated: Array = []


func _init() -> void:
	name = "answer_figures"
	add_theme_constant_override("separation", 8)


## `width`: the room the table has across.
## `capital`: whether the game has political capital.
func setup(labels: PackedStringArray, docs: PackedStringArray, format: RefCounted, width: float, capital := true) -> void:
	_capital_on = capital
	answers = labels
	words = docs
	fmt = format
	_width = width
	_grid = GridContainer.new()
	_grid.name = "figures"
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", 8)
	add_child(_grid)
	# No note under the table on what an answer costs; the table says it.


## The awaiting state: the answers with their words, and approval's and the balance's columns
## with a dash for each figure.
func awaiting(first: Array) -> void:
	measuring = true
	shown = {}
	shown_rows = []
	whatever = {}
	paths = {}
	judged = {}
	heading_text = "Measuring…"
	var columns := []
	for given in first:
		var texts := PackedStringArray()
		for i in answers.size():
			texts.append("–")
		columns.append({"given": given, "texts": texts, "d": []})
	_lay_out(columns + _stated, true)


## Columns whose figures the model states, one an answer: each {label, texts, d,
## better} (`d` the signed sizes for the verdicts, `better` "high" or "low"). Call before awaiting.
func set_stated(items: Array) -> void:
	_stated = []
	for item in items:
		if (item["texts"] as PackedStringArray).size() != answers.size():
			continue
		# An answer that leaves the figure alone shows nothing. An
		# answer with no chance too, as other columns leave a cell empty ("0%" read as a figure).
		var texts := PackedStringArray(item["texts"])
		for i in texts.size():
			var none: bool = float(item["d"][i]) == 0.0 if item.get("chance", false) and i < (item["d"] as Array).size() else Format.is_nought(texts[i])
			if none and not item.get("level", false):  # a level of nought is a figure ("EU accepts 0")
				texts[i] = ""
		_stated.append({"given": ["stated:" + str(item["label"]), str(item["label"]), {}, "stated", 3, str(item.get("better", "high"))],
			"d": item["d"], "texts": texts, "stated": true, "level": item.get("level", false), "yields": item.get("yields", false)})


## The columns of figures at most: one more where the model states some.
func _most() -> int:
	return COLUMNS_MOST + (1 if not _stated.is_empty() else 0)


## What each answer does to the political capital in the month it is given: `d` the
## change, one an answer, in what the month earns (a cost is negative), `have` the capital the
## player has to spend (with the bills waiting paid). Whole figures: the costs are whole. No column
## when every answer says the same (an answer that neither costs nor earns). Call before fill.
func set_capital(d: Array, have: float, label := "Political capital") -> void:
	_capital_item = {}
	short = []
	if not _capital_on or d.size() != answers.size():
		return
	var texts := PackedStringArray()
	for x in d:
		# An answer that neither costs nor earns shows nothing.
		texts.append("" if roundf(float(x)) == 0.0 else Format.signed(roundf(float(x)), 0))
	if not Array(texts).any(func(t): return t != ""):
		return
	for x in d:
		var cost := roundf(-float(x))
		short.append(cost > 0.0 and cost > have + 1e-9)
	# Every answer short: the question must still be answered, so none is marked.
	if not short.has(false):
		short = []
	# An answer out of reach: the column's heading says what is left to spend, beside the
	# cost (a reader set the cost against the top bar's capital before the bills waiting).
	if short.has(true):
		label += "\n%.1f left" % maxf(have, 0.0)
	_capital_item = {"given": ["capital_earned", label, {}, "capital", 3, "high"], "d": d, "texts": texts, "capital": true}


## The political capital answer `answer` (from 1) moves, by its column; 0 with no column.
func capital_of(answer: int) -> float:
	return float(_capital_item["d"][answer - 1]) if not _capital_item.is_empty() else 0.0


## The figures arrived: `rows` row name to one value per answer (the bridge's "answers" event),
## `none` row name to its value with no answer, `at` row name to the month both are read at, `candidates` the rows that may
## be shown ([row, label, entry, kind, tier, better]; the first `always` of them first), `now` gives
## a row's value now (by its key, "-" for a negated row included).
func fill(rows: Dictionary, none: Dictionary, at: Dictionary, candidates: Array, always: int, now: Callable) -> void:
	measuring = false
	fills += 1
	shown = {}
	shown_rows = []
	whatever = {}
	paths = {}
	yielded = ""
	heading_text = "In a year"
	var kept := []
	var rest := []
	for i in candidates.size():
		var given: Array = candidates[i]
		var key := str(given[0])
		var row := key.trim_prefix("-")
		var base: Variant = now.call(key)
		if not rows.has(row) or not none.has(row) or base == null or typeof(base) == TYPE_BOOL:
			continue
		var values: Array = rows[row]
		if values.size() != answers.size():
			continue
		var path := -float(none[row]) if key.begins_with("-") else float(none[row])
		var d := []
		for v in values:
			var after := -float(v) if key.begins_with("-") else float(v)
			d.append(after - path)
		var entry: Dictionary = given[2]
		var texts := _texts(entry, d, base)
		var item := {"given": given, "d": d, "texts": texts, "path": path, "base": float(base), "at": int(at[row]),
			"whatever": _texts(entry, [path - float(base)], base, false)[0], "top": _top(d)}
		# Approval stands whatever, as the one figure every question is judged by.
		if i == 0:
			kept.append(item)
			continue
		# A column that reads the same for every answer tells nothing of the choice.
		if not Array(texts).any(func(t): return t != texts[0]):
			continue
		if i < always:
			kept.append(item)
			continue
		var spread := _top(d)
		var size := spread / maxf(absf(float(base)), 0.02) if fmt.is_rate(entry) else spread / maxf(absf(float(base)), 1e-9)
		var tier := float(given[4]) if given.size() > 4 else 2.0
		item["rank"] = size * tier * tier
		rest.append(item)
	rest.sort_custom(func(a, b): return a["rank"] > b["rank"])
	# The capital column stands after the ones always shown, before the rest.
	if not _capital_item.is_empty():
		kept.append(_capital_item)
	kept.append_array(_stated)
	var columns: Array = kept + rest.slice(0, maxi(_most() - kept.size(), 0))
	if columns.is_empty():
		visible = false
		return
	# Beside many stated figures the Budget balance gives way, where the answers' words would have too little room.
	if columns.size() > _most() and _width - columns.size() * (Palette.em(FIGURE_WIDTH) + GAP) < Palette.em(WORDS_LEAST):
		var fewer := columns.filter(func(item): return is_same(item, kept[0]) or not item.has("path"))
		# But where an answer is better than another in the budget alone ("Refuse to pay"), the last of the
		# figures that yield (prices in the end, else GDP) gives way in its place.
		if _beaten(fewer) > _beaten(columns):
			var yields := columns.filter(func(item): return item.get("yields", false))
			if not yields.is_empty():
				columns.erase(yields[-1])
				yielded = str(yields[-1]["given"][1])
		else:
			columns = fewer
	for item in columns:
		var given: Array = item["given"]
		shown[str(given[1])] = item["texts"]
		judged[str(given[1])] = {"d": item["d"], "better": str(given[5]) if given.size() > 5 else ""}
		shown_rows.append([str(given[0]), str(given[1]), given[2], item["texts"]])
		whatever[str(given[1])] = str(item.get("whatever", ""))
		if item.has("path"):
			paths[str(given[0])] = {"at": item["at"], "path": item["path"], "top": item["top"], "entry": given[2], "base": item["base"], "label": str(given[1]),
				"better": str(given[5]) if given.size() > 5 else "", "d": item["d"]}  # each answer's part, as shown
	_lay_out(columns, false)


## How many answers another beats: as good down every column, and better in one. A column with no better way
## tells any two apart.
func _beaten(columns: Array) -> int:
	var count := 0
	for b in answers.size():
		for a in answers.size():
			if a != b and _beats(columns, a, b):
				count += 1
				break
	return count


func _beats(columns: Array, a: int, b: int) -> bool:
	var better := false
	for item in columns:
		if item["texts"][a] == item["texts"][b]:
			continue
		var given: Array = item["given"]
		var way := str(given[5]) if given.size() > 5 else ""
		var gain := float(item["d"][a]) - float(item["d"][b])
		if way != "high" and way != "low" or (gain < 0.0 if way == "high" else gain > 0.0):
			return false
		better = better or gain != 0.0
	return better


## The months to the last of the columns' own.
func reach() -> int:
	return paths.values().reduce(func(most, r): return maxi(most, int(r["at"])), 0)


## When a column is read, where that is before the year is out ("in 5 months").
static func _when(item: Dictionary) -> String:
	return "" if int(item.get("at", MONTHS)) >= MONTHS else Format.months_ahead(int(item["at"]))


static func _top(d: Array) -> float:
	var top := 0.0
	for x in d:
		top = maxf(top, absf(float(x)))
	return top


## Each answer's change down a column, in one unit (the largest's). An answer's
## part too small to show is nothing (""); with `blank` false, a nought muted in that form.
func _texts(entry: Dictionary, d: Array, base: Variant, blank := true) -> PackedStringArray:
	return say(fmt, entry, d, base, _top(d), blank)


## Changes `d` said in the unit of a column whose largest change is `top`; the
## month's report says an answer's part this way, to the sheet's own unit.
static func say(format: RefCounted, entry: Dictionary, d: Array, base: Variant, top: float, blank := true) -> PackedStringArray:
	var unit: Dictionary = format.column(entry, top)
	var out := PackedStringArray()
	# A plain number's column has the places of its largest: "+0.01" stood over "−0.3".
	var places := -1
	if unit.is_empty() and base != null and Format.is_plain(entry):
		places = Format.plain_change_places(top * format.factor(entry), float(base) * format.factor(entry))
	for x in d:
		var lost: bool = places >= 0 and Format.is_nought(Format.grouped(absf(x) * format.factor(entry), places))
		if format.is_money(entry) and absf(x) < LEAST * top:
			lost = true
		var said: String = ("no change" if lost else format.change(entry, x, base)) if unit.is_empty() else ("no change" if lost or format.too_small(entry, x, unit) else format.change_in(entry, x, unit))
		if said == "no change" or Format.is_nought(said):
			if blank:
				said = ""
			else:
				said = format.nought(entry, base) if unit.is_empty() else format.nought_in(entry, unit)
		out.append(said)
	return out


func _lay_out(columns: Array, waiting: bool) -> void:
	Palette.clear(_grid)
	_grid.columns = 1 + columns.size()
	# The answers' words keep one width whatever the figures, so nothing moves when they come.
	var column := Palette.em(FIGURE_WIDTH)  # a column in ems
	# More columns than the most (a sheet with many stated figures) narrow the words.
	var wide := _width - maxi(_most(), columns.size()) * (column + GAP)
	var head := Palette.caps(heading_text)
	head.name = "heading"
	head.size_flags_vertical = Control.SIZE_SHRINK_END
	head.custom_minimum_size = Vector2(wide, 0)
	_grid.add_child(head)
	for item in columns:
		var title := Palette.label(str(item["given"][1]))
		title.add_theme_font_override("font", Palette.text(600))
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title.custom_minimum_size = Vector2(column, 0)
		var named := Palette.vbox(0)
		named.size_flags_vertical = Control.SIZE_SHRINK_END
		named.add_child(title)
		var at := _when(item)
		if at != "":
			var said := Palette.column_head(at)
			said.name = "when"
			said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			named.add_child(said)
		_grid.add_child(named)
	# What comes whatever the answer, muted, before the answers' own parts.
	if not waiting:
		var plain := Label.new()
		plain.name = "whatever"
		plain.text = WHATEVER  # plain words ("Regardless" read as a word missing its "of")
		plain.custom_minimum_size = Vector2(wide, 0)
		Palette.verdict(plain, "nothing")
		_grid.add_child(plain)
		for item in columns:
			var figure := Palette.label(str(item.get("whatever", "")))
			figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			figure.custom_minimum_size = Vector2(column, 0)
			Palette.verdict(figure, "nothing")
			figure.accessibility_name = WHATEVER + ", %s: %s" % [str(item["given"][1]), Format.spoken_change(figure.text)]
			_grid.add_child(figure)
	for i in answers.size():
		var said := RichTextLabel.new()
		said.name = "answer_%d" % (i + 1)
		said.bbcode_enabled = true
		said.fit_content = true
		said.scroll_active = false
		said.focus_mode = Control.FOCUS_NONE
		said.custom_minimum_size = Vector2(wide, 0)
		said.text = "[b]%s[/b]%s" % [answers[i], (": " + words[i] + ".") if words[i] != "" else ""]
		said.set_meta("content", true)  # the model's own words
		_grid.add_child(said)
		for item in columns:
			var texts: PackedStringArray = item["texts"]
			var figure := Palette.label(texts[i])
			figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			figure.custom_minimum_size = Vector2(column, 0)
			figure.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var d: Array = item["d"]
			var given: Array = item["given"]
			var better := str(given[5]) if given.size() > 5 else ""
			var tone := "nothing" if (waiting and not item.get("stated", false)) or texts[i] == "" or (Format.is_nought(texts[i]) and not item.get("level", false)) or d.is_empty() \
				else Bar.verdict(better, float(d[i]))
			Palette.verdict(figure, tone)
			# A cost the player cannot pay: the figure in weight, its answer's button off (main).
			if item.get("capital", false) and i < short.size() and short[i]:
				figure.add_theme_font_override("font", Palette.text(700))
				figure.name = "short_%d" % (i + 1)
			# What a screen reader says of it: the answer, the figure and the change in words.
			figure.accessibility_name = "%s, %s: %s" % [answers[i], str(given[1]), "not yet known" if waiting else Format.spoken_change(texts[i])]
			_grid.add_child(figure)


## What an answer would do, in words, for its button's description: "By September 2025:
## Approval down 0.34 points, Budget balance down £8.28bn, ...", or "" before the figures come.
func said_of(answer: int) -> String:
	if measuring or answer < 0 or answer >= answers.size():
		return ""
	var parts := PackedStringArray()
	for row in shown_rows:
		var at := int(paths.get(str(row[0]), {}).get("at", MONTHS))
		parts.append("%s%s %s" % [str(row[1]), "" if at >= MONTHS else " " + Format.months_ahead(at), Format.spoken_change(str(row[3][answer]))])
	return heading_text + ": " + ", ".join(parts)
