extends VBoxContainer
## A policy's popup. Its name, pictogram, area and what it is; one control per
## lever (a slider and an exact field, in the units the screen shows: rates in percent,
## large amounts in millions or billions, flows at the rate amounts are shown), the setting
## now and the change waiting (with Undo), what a change costs in political capital and the
## Commons vote it would get; what the waiting change would do in a year; and the lever's
## history with the player's changes marked.
##
## The controls come first; the year's bars are sage or brick where the scenario says
## which way is better, and the groups most affected follow the indicators. Fields read as
## people write numbers: £12,570, 21%, 21.5%, £12.4bn.
##
## A level policy is chosen by name on a row of steps; an age or a year is a
## whole number ("18 years", "2030"); a duty set as a multiple of 2024's rates reads as a
## change on today's ("as now", "+20%"), fuel duty in pence. A policy not in force opens to be
## introduced: its control starts at its `off` setting, "In a year" and the Commons vote
## follow the setting picked, and nothing is put to the Commons until "Put to the Commons".
## A policy in force that has an `off` setting can be repealed, with its cost and its vote.
##
## Marks and figures in place of sentences. A bill's cost is the top bar's coin and a
## figure, its vote a tick or a cross and "428–222"; the setting in force is a tick on the
## slider's track, said in words only once the control has left it; a repeal that cannot be paid
## for has a disabled button. "In a year" opens on the groups of voters; under them the figures,
## those of one unit together on one scale and in order of size.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Chart := preload("res://scripts/chart.gd")
const Bar := preload("res://scripts/bar.gd")
const Format := preload("res://scripts/format.gd")
const Cabinet := preload("res://scripts/cabinet.gd")  # a minister's roundel beside their saving
const Sound := preload("res://scripts/sound.gd")
const PopupCard := preload("res://scripts/popup.gd")  # how narrow a card can be

signal lever_changed(name: String, raw: String)
signal lever_cancelled(name: String)
## The player asked for an indicator's or a group's popup (from the year-ahead table).
signal follow(name: String)
## A setting picked for a policy being introduced (not yet a bill), and a
## repeal asked for.
signal draft_changed(name: String, raw: String)
signal repeal_pressed(name: String)
## "More" opened or closed (the popup fits itself again).
signal more_toggled

var fmt: RefCounted
var key := ""  # the board's policy key
var levers: PackedStringArray = []
## Unused; a policy's popup is always one column.
var wide := false
var chart: Chart
## The bills waiting as the engine votes them, in order, [lever, cost]; the capital
## there is; and whether each of this policy's would carry (from show_vote). A bill is paid
## for from what the bills before it leave, so only those that come after the money runs out
## are short (each was said to be short, whichever came first, once the total passed the capital).
var _bills: Array = []
var _capital := -1.0
## The minister whose post this policy's bills are in ({name, post, factor}), or {}.
var minister := {}
## How the changes waiting move ministers' loyalty next month, under the first row with
## a change waiting (show_loyalty).
var _loyalty: HFlowContainer
var _carries := {}
var _rows := {}  # name -> {entry, spin, slider, now, pending, cancel, vote}
var _units := {}  # name -> amount one unit of a money input stands for: 1, 1e6 or 1e9
var _dragging := ""
var _chart_lever := ""
## The year-ahead table as shown: [label, change] per row, for tests; groups in year_groups.
var year_shown: Array = []
var year_groups: Array = []
var year_all_groups: Array = []  # every group's change, shown or not
var year_heading := ""
## True while a forecast is being worked out (the last figures shown greyed).
var measuring := false
## Set before build: true to introduce the policy, and its `off` setting as
## the engine stores it (null for a policy that cannot be repealed).
var introducing := false
var off_stored: Variant = null
## Out of office: the settings are read and not moved, and no bill is put.
var fixed := false
## The setting picked while introducing: lever -> [raw as typed, value as stored].
var draft := {}
## What the setting picked would cost in political capital (set by the screen).
var draft_cost := -1.0
var put_button: Button
var repeal_button: Button
var repeal_marks: BillMarks  # the repeal's cost and vote
var _alone := false  # true for a policy of one setting
var _title_words := ""
var _controls: VBoxContainer
var _holder: VBoxContainer  # where the next lever's row goes: the main controls or "More"
var _more: VBoxContainer
## The levers under "More", whose rows are built when first needed (the fold opened,
## a change to one of them waiting, or a call that reaches one), and what to show in them then.
var _rest: Array = []
var _start_of: Callable
## The folded settings the fold has been opened for: one with a bill waiting, or moved from its start.
var _unfolded := {}
## The settings that can be none of what they set, each with the value it then has (set before build).
var offs := {}
var _last_refresh: Array = []
var _last_votes := {}  # name -> [preview, left], for a row not built yet
var _history: VBoxContainer
## The history has a change in it: the line moves, or a change of the player's is
## marked (a policy never changed drew a flat line, which showed nothing).
var history_changed := false
var _year: VBoxContainer
var _year_title: Label
var _year_note: Label
var _year_rows: GridContainer
var _group_title: Label
var _group_rows: GridContainer
var _figure_title: Label
## "Most affected now": the groups the law moves most while it stands away from 2024.
const GROUPS_NOW := "Most affected now"
const GROUPS_NOW_MOST := 5
## The tables' name and figure columns, as a group card's (group_card.gd NAME_WIDTH,
## FIGURE_WIDTH), so a card beside the board's centre keeps its rows.
const NAME_COLUMN := 224.0
const FIGURE_COLUMN := 88.0
var _now: VBoxContainer
var _now_rows: GridContainer
## For the checks: the rows of "Most affected now" as shown, [label, points as a fraction]; [] when none.
var groups_now: Array = []


## A lever's exact field: the number as people write it, read back however it is typed
## (separators, a symbol or a unit are ignored); the up and down keys step it.
class Field extends LineEdit:
	signal value_changed(value: float)
	var value := 0.0
	var min_value := -1e15
	var max_value := 1e15
	var step := 0.01
	var arrow_step := 1.0
	var prefix := ""
	var suffix := ""
	## For money: the amount one unit of the value stands for (1, a million or a billion);
	## the field shows the amount itself, short (£125,140, £812m, £12.4bn).
	var money_unit := 0.0
	## "+" before a rise, words for nought ("2024 rates"), a year without separators.
	var signed := false
	var zero_text := ""
	var plain := false
	## An age that moves by months: shown as "65 years 4 months", and typed so or as "65.5".
	var age := false
	## How many figures a large number is shown to (Format.figures_apart), and how many the player typed:
	## what is typed stays as it was typed.
	var figures := Format.FIGURES
	var _typed := 0
	var _typing := 0
	static var _numbers := RegEx.create_from_string("[0-9]+(\\.[0-9]+)?")
	var _said := ""  # the text as the field last wrote it
	## The fewest decimals shown, so the field reads as the rest of the screen says
	## the same setting: a rate "23.0%", a duty "52.95p".
	var places_min := 0

	func _ready() -> void:
		text_submitted.connect(func(_t: String) -> void: _read())
		focus_exited.connect(_read)
		# Taking the keyboard, the whole value is chosen, so what is typed replaces it
		# ("21" typed after Tab read "2120.1%", and Enter set 100.0%).
		select_all_on_focus = true
		_show()

	## Sets the value; `notify` sends value_changed when it changed.
	func apply(v: float, notify := true) -> void:
		v = clampf(snappedf(v, step), min_value, max_value)
		var changed := not is_equal_approx(v, value)
		value = v
		if changed:
			_typed = _typing
		_typing = 0
		_show()
		if notify and changed:
			value_changed.emit(value)

	func _read() -> void:
		if text == _said:
			return  # nothing typed: the value is finer than the text, and stays
		# The words for nought hold a year ("2024 rates"): they are nought, not 2024.
		if zero_text != "" and text.strip_edges().to_lower() == zero_text.to_lower():
			apply(0.0)
			return
		if age:
			var numbers := _numbers.search_all(text)
			if numbers.is_empty():
				_show()
			else:
				apply(float(numbers[0].get_string()) + (float(numbers[1].get_string()) / 12.0 if numbers.size() > 1 else 0.0))
			return
		var digits := ""
		for ch in text.replace("−", "-"):
			if ch in "0123456789.-":
				digits += ch
		if not digits.is_valid_float():
			_show()
			return
		_typing = mini(digits.replace("-", "").replace(".", "").lstrip("0").length(), 6)
		if money_unit > 0.0:
			var said := text.to_lower()
			var times := 1e9 if said.contains("b") else (1e6 if said.contains("m") else (1e3 if said.contains("k") else 1.0))
			apply(float(digits) * times / money_unit)
		else:
			apply(float(digits))

	func _show() -> void:
		_write()
		_said = text

	func _write() -> void:
		if age:
			text = Format.age(value)
			return
		var most := maxi(figures, _typed)
		if money_unit > 0.0:
			var amount := value * money_unit
			text = ("−" if amount < 0.0 else "") + prefix + Format.money_compact(absf(amount), absf(amount) < 1e4, true, most)
			return
		if zero_text != "" and is_zero_approx(value):
			text = zero_text
			return
		var places := places_min
		for d in range(places_min, 4):
			places = d
			if is_equal_approx(snappedf(value, pow(10.0, -d)), value):
				break
		var body := "%d" % int(roundf(value)) if plain else Format.grouped(Format.rounded(value, most), places)
		text = ("+" if signed and value > 0.0 else "") + prefix + body + suffix  # by hand: a field's own text, as it is typed

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_UP, KEY_DOWN]:
			apply(value + (arrow_step if event.keycode == KEY_UP else -arrow_step))
			accept_event()


## What a bill costs and the vote it would get, as marks and figures: the top bar's
## coin beside the cost in political capital (red, with what is left, when it cannot be paid
## for), and a tick or a cross beside the Commons vote, ayes first ("428–222"). The pointer is
## told each in words.
## A bill the capital left does not pay for is refused before any vote, so its own
## marks say so where the vote stood: a cross and what it lacks ("✕ 9.5 short"), in the bad
## colour.
class BillMarks extends HBoxContainer:
	var cost: Label
	var vote: Label
	## True when the capital left does not pay for the bill.
	var short := false
	var passes := true
	## What the capital left lacks to pay for the bill (while `short`).
	var lack := 0.0
	## True when the Commons would vote the bill down: it then costs nothing (the engine
	## spends capital only on a bill that passes), and its price is struck through, muted, coin and
	## all, beside the cross and the count: the readers asked whether a bill that falls still costs.
	var falls := false
	## The price is shown on the button that puts the bill, not in this row.
	var price_elsewhere := false
	## The minister whose post the bill is in: {name, post, factor} ({} for none); their
	## part of the cost is named after the price ("Helen Marsh −1.5").
	var minister := {}
	var _minister: Label
	var _minister_part: HBoxContainer  # the minister's roundel and their part of the price
	var _full: Label  # the price with a middling minister, struck through, before the price paid
	var _coin: TextureRect
	var _mark: Control
	var _house: Label  # "Commons" before the mark and the count
	var _known := false  # a vote has been shown (show_vote)
	var _ayes := 0
	var _noes := 0
	var _against := ""  # who votes against, when the preview says
	var rebels := 0  # the governing party's own MPs who vote against
	## Who votes against, shown. On a line of its own under the row, which
	## the row's maker places (`against` is not in the row); what the capital leaves is the top
	## bar's ("50.7 → 44.5", while a bill waits).
	var against: Label

	func _init() -> void:
		add_theme_constant_override("separation", 16)
		var price := Palette.hbox(4)
		price.visible = false
		add_child(price)
		_coin = Palette.coin(16)
		price.add_child(_coin)
		# A minister's part of the price reads as a discount: the full price struck
		# through, then the price paid, then the minister's roundel with the saving.
		_full = _figure()
		_full.name = "full_price"
		_full.add_theme_color_override("font_color", Palette.MUTED)
		_full.visible = false
		_full.draw.connect(func() -> void:
			var y := roundf(_full.size.y * 0.55) + 0.5
			_full.draw_line(Vector2(-1.0, y), Vector2(_full.size.x + 1.0, y), Palette.MUTED, 1.5))
		price.add_child(_full)
		cost = _figure()
		price.add_child(cost)
		cost.draw.connect(func() -> void:
			if falls:
				var y := roundf(cost.size.y * 0.55) + 0.5
				cost.draw_line(Vector2(-1.0, y), Vector2(cost.size.x + 1.0, y), Palette.MUTED, 1.5))
		# The minister's part of the cost, after the price.
		_minister_part = Palette.hbox(4, "minister_part")
		_minister_part.visible = false
		add_child(_minister_part)
		_minister = _figure()
		_minister.name = "minister"
		_minister.visible = false
		_minister.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_minister_part.add_child(_minister)
		# What is left of the capital is not in the row: the top bar says it while a bill waits.
		var count := Palette.hbox(4)
		add_child(count)
		# The word Commons before the mark and the count, so a new player can tell the
		# count is the vote there.
		_house = Palette.label("Commons", "Muted")
		_house.name = "commons"
		Palette.set_type(_house, "body")
		_house.visible = false
		_house.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_house.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.add_child(_house)
		count.add_child(Control.new())  # 4 px more between the word and the mark
		_mark = Control.new()
		_mark.custom_minimum_size = Vector2(14, 14)
		_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mark.visible = false
		_mark.draw.connect(func() -> void:
			var ticked := passes and not short
			var tone := Palette.GOOD if ticked else Palette.BAD  # said without colour: the tick or the cross itself
			if ticked:
				_mark.draw_polyline(PackedVector2Array([Vector2(1.5, 7.5), Vector2(5.5, 11.5), Vector2(12.5, 2.5)]), tone, 2.2, true)
			else:
				_mark.draw_line(Vector2(2.5, 2.5), Vector2(11.5, 11.5), tone, 2.2, true)
				_mark.draw_line(Vector2(11.5, 2.5), Vector2(2.5, 11.5), tone, 2.2, true))
		count.add_child(_mark)
		vote = _figure()
		vote.visible = false
		# The screen hides the vote by its figure: the mark goes with it.
		vote.visibility_changed.connect(func() -> void:
			_mark.visible = vote.visible
			_house.visible = vote.visible and _known and not short
			if not vote.visible and against != null:
				against.visible = false)
		count.add_child(vote)
		# Who votes against a bill that falls or passes narrowly, on the card.
		# On a line of its own under the row, whole, wrapped where it must be (in the row it was
		# cut to "Against: Centre-right …"). The blocs' names and seats are the model's own words.
		against = Label.new()
		against.name = "against"
		against.theme_type_variation = "Muted"
		Palette.set_type(against, "caption")  # by its kind
		against.visible = false
		against.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		against.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		against.set_meta("content", true)

	func _figure() -> Label:
		var label := Label.new()
		label.add_theme_font_override("font", Palette.text(600))
		Palette.set_type(label, "caption")
		label.mouse_filter = Control.MOUSE_FILTER_PASS  # for its words under the pointer
		return label

	## The cost (none below nought: a model without political capital), with `left`, what the
	## other bills waiting leave to pay it with, and `capital`, all there is (below nought: not known).
	func show_cost(amount: float, left := -1.0, capital := -1.0) -> void:
		var was_short := short
		cost.get_parent().visible = amount >= 0.0 and not price_elsewhere
		short = amount >= 0.0 and left >= 0.0 and amount > left + 1e-9
		lack = amount - left if short else 0.0
		_show_minister(amount)
		if amount < 0.0:
			if was_short:
				vote.visible = false  # the shortfall stood where the vote does: it goes with the bill
			return
		# The cost alone; what it lacks stands in the vote's place (_paint).
		cost.text = "%.1f" % amount
		Focus.tip(cost, "Costs " + Format.capital(amount) + (", more than the %.1f left" % left if short \
			else ("" if left < 0.0 or capital < 0.0 else ", %.1f of %.1f left" % [left - amount, capital])))
		# In the verdict's ink, the coin with it, but without a mark of its own: a cost too
		# high is said beside it by the cross and "28.1 short" in the vote's place (_paint), and a
		# ring here as well marked one shortfall twice in one row.
		# A price is not a verdict: the cost in ink with the coin as it is everywhere else
		# (in ink); the shortfall beside it ("✕ 35.0 short", in the vote's place) is the verdict.
		cost.add_theme_color_override("font_color", Palette.INK)
		_coin.self_modulate = Palette.INK
		if short or was_short:
			_paint()
		_price_look()

	## What the minister adds to the cost or takes from it: the cost less what it would be
	## with a minister of middling ability (factor 1). Nothing for a bill no post holds.
	func _show_minister(amount: float) -> void:
		var factor := float(minister.get("factor", 1.0))
		var part := amount - amount / maxf(factor, 0.01) if amount >= 0.0 else 0.0
		_minister.visible = not minister.is_empty() and amount >= 0.0 and absf(part) >= 0.05
		_minister_part.visible = _minister.visible
		_full.visible = _minister.visible and not price_elsewhere
		if not _minister.visible:
			return
		_full.text = "%.1f" % (amount / maxf(factor, 0.01))
		var face := _minister_part.get_node_or_null("face")
		if face == null or str(face.get_meta("who", "")) != str(minister["name"]):
			if face != null:
				_minister_part.remove_child(face)
				face.queue_free()
			face = Cabinet.Roundel.new(str(minister["name"]), 22.0)
			face.name = "face"
			face.set_meta("who", str(minister["name"]))
			_minister_part.add_child(face)
			_minister_part.move_child(face, 0)
		_minister.text = Format.signed(part, 1)
		Palette.verdict(_minister, "good" if part < 0.0 else "bad")
		Focus.tip(_minister, "%s, %s: bills here cost %s" % [str(minister["name"]), str(minister["post"]),
			Format.percent_change(factor - 1.0, 0)])

	## The price as it will be paid, or struck through, muted, when the bill would be
	## voted down and so cost nothing.
	func _price_look() -> void:
		var was := falls
		falls = _known and not passes and not short
		if falls:
			cost.add_theme_color_override("font_color", Palette.MUTED)
			_coin.self_modulate = Palette.MUTED
			Focus.tip(cost, "The Commons would vote this down.")
		elif was:
			cost.add_theme_color_override("font_color", Palette.INK)
			_coin.self_modulate = Palette.INK
			Focus.tip(cost, "Costs %s political capital" % cost.text)
		if falls != was:
			cost.queue_redraw()
		_full.visible = _minister.visible and not price_elsewhere and not falls  # one price struck at a time

	## The vote, from the bridge's vote_preview; none for a change that is no bill (`bill` is
	## what a preview that does not say is taken to be).
	func show_vote(preview: Dictionary, bill := true) -> void:
		_known = not preview.is_empty() and preview.get("bill", bill)
		if _known:
			_ayes = int(preview.get("votes_for", 0))
			_noes = int(preview.get("seats", 0)) - _ayes
			passes = preview.get("passes", false)
			_against = blocs_against(preview)
			rebels = int(preview.get("rebels", 0))
		_paint()

	## The vote's place: what the bill lacks in capital while it cannot be paid for
	## (it is refused before any vote), else the vote; nothing when neither is known.
	func _paint() -> void:
		against.visible = false
		if short:
			vote.text = Format.short(lack)  # the one form, as Add policy and the top bar say it
			var told := Format.capital(lack) + " short"
			if _known:
				told += ". The Commons would %s, %s" % ["pass it" if passes else "vote it down", Format.vote(_ayes, _noes)]
			Focus.tip(vote, told)
			vote.add_theme_color_override("font_color", Palette.BAD)  # said without colour: the tick or the cross before it
			vote.visible = true
		elif _known:
			# The count in its one form (Format.vote), on the card and in its words alike.
			vote.text = Format.vote(_ayes, _noes)
			var told := ("The Commons would pass it, %s" if passes else "The Commons would vote it down, %s") % Format.vote(_ayes, _noes)
			# Your own MPs who vote against it, as a figure on the line ("· 30 rebels").
			if rebels > 0:
				told += ", %d of your own MPs against" % rebels
				vote.text += "  ·  %d rebel%s" % [rebels, "" if rebels == 1 else "s"]
			var needed := (_ayes + _noes) / 2 + 1
			if not passes and _ayes < needed:
				# Why it falls: how far short of a majority, and who votes against when the
				# bridge says (its vote_preview gives no blocs yet: see blocs_against).
				told += ", %d short of the %d it needs" % [needed - _ayes, needed]
				# The card says a vote as the month's report says it, the count and
				# the rebels ("222–428  ·  87 rebels"), the cross and the colour saying it falls; the
				# shortfall is in its words under the pointer ("104 short of 326" after the count
				# and the rebels was hard to read).
			# Who votes against only where it matters: a bill that falls, or one that
			# passes narrowly (see `narrow`); on one that passes easily the list told nothing.
			if _against != "" and (not passes or narrow(_ayes, _noes)):
				told += ". Against: " + _against
				against.text = "Against: " + _against
				against.visible = true
			Focus.tip(vote, told)
			vote.add_theme_color_override("font_color", Palette.GOOD if passes else Palette.BAD)  # said without colour: the tick or the cross before it
			vote.visible = true
		else:
			vote.visible = false
		_house.visible = vote.visible and _known and not short
		_mark.queue_redraw()
		_price_look()

	## A vote won by fewer than a tenth of the House (the ayes' lead over the noes
	## under 65 of 650 seats): a twentieth of the members changing sides would lose it, so who
	## votes against is worth knowing.
	static func narrow(ayes: int, noes: int) -> bool:
		return ayes - noes < (ayes + noes) / 10.0

	## The blocs that vote against, largest first with their seats ("Liberal 73,
	## Green 4"), from a preview's `blocs` ([{label, seats, aye}]) where the bridge gives them;
	## "" where it does not (the bridge's vote_preview has only the totals).
	static func blocs_against(preview: Dictionary) -> String:
		var noes: Array = []
		for bloc in preview.get("blocs", []):
			if bloc is Dictionary and not bloc.get("aye", true) and int(bloc.get("seats", 0)) > 0:
				noes.append(bloc)
		noes.sort_custom(func(a, b): return int(a["seats"]) > int(b["seats"]))
		return ", ".join(noes.map(func(b): return "%s %d" % [str(b.get("label", "")), int(b["seats"])]))

	## For the checks: the cost and the vote in words, as the pointer is told them.
	func said() -> String:
		var words := PackedStringArray()
		if cost.get_parent().visible or (price_elsewhere and cost.text != ""):
			words.append(cost.tooltip_text + ".")
		if _minister.visible:
			words.append(_minister.tooltip_text + ".")
		if vote.visible:
			words.append(vote.tooltip_text + ".")
		return " ".join(words)


## Stored value to input value: rates as percentages; money in major units, or millions
## or billions for large amounts; flows at the rate the screen shows them (a year or a
## step).
func _scale(entry: Dictionary) -> float:
	if fmt.is_rate(entry) or str(entry.get("show_as", "")) == "multiple":
		return 100.0
	if entry.get("money", false):
		return fmt.factor(entry, false) / float(fmt.minor) / float(_units.get(entry["name"], 1.0))
	return fmt.factor(entry, false)


## What is taken from a stored value before scaling: a multiple of 2024's rates
## is shown as its change on them.
static func _offset(entry: Dictionary) -> float:
	return 1.0 if str(entry.get("show_as", "")) == "multiple" else 0.0


## Large amounts are typed in millions or billions, judged by the top of the range.
func _money_unit(entry: Dictionary) -> float:
	if not entry.get("has_range", false):
		return 1.0
	var top: float = absf(float(entry["max"])) * fmt.factor(entry, false) / float(fmt.minor)
	if top >= 1e10:
		return 1e9
	if top >= 1e7:
		return 1e6
	return 1.0


## The popup's width for this content. One column, never wider than 640 pixels.
func popup_width() -> float:
	return 640.0


## The levers a policy opens with: its first, and any rate among its first three (Income tax's three
## rates, not its thresholds) but one that began out of force, and one the scenario says is `shown`; the
## rest wait under "More".
func _is_main(index: int, entry: Dictionary) -> bool:
	return index == 0 or entry.has("shown") or (index < 3 and fmt.is_rate(entry) and not offs.has(str(entry["name"])))


## `node` is the board's policy node; `entries` the levers' catalogue entries in order;
## `start_of(name)` where a lever began (the slider spans up to twice that for a lever
## whose range is far wider than play). One column: the main control(s), the
## cost and the vote they would get, "More" for the other levers, then the history, which
## "In a year" replaces once a control has moved.
func build(node: Dictionary, entries: Array, legislature: bool, start_of: Callable) -> void:
	key = str(node.get("key", ""))
	add_theme_constant_override("separation", 12)
	var head := Palette.hbox(16)
	add_child(head)
	var titles := Palette.card_titles(head, node.get("icon"))
	# The pictogram and the title stay above the part of the popup that scrolls.
	set_meta("head", [head])
	titles.add_child(Palette.caps(str(node.get("area", "Policy")) + (" · not in force" if introducing else "")))
	var title := Palette.label(str(node.get("long_label", node.get("label", ""))), "Title")
	titles.add_child(title)
	_title_words = title.text
	_alone = entries.size() == 1
	if entries.size() == 1 and str(entries[0].get("doc", "")) != "":
		var doc := str(entries[0]["doc"])
		# A policy of levels whose description is the list of its levels, numbered as
		# the engine stores them ("none (0), ... (2)"), says what its steps already say: it is left out.
		# The first part stands under the title; the rest of the doc is not shown.
		if not lists_levels(entries[0], Palette.lead(doc)):
			# A reader hears the lead alone, as it is shown. The rest of the doc holds
			# sources and notes for people who write models.
			var lead := Palette.content(_muted(Palette.lead(doc)))
			add_child(lead)
	_controls = Palette.vbox(8)
	add_child(_controls)
	var rest := []
	for i in entries.size():
		if _is_main(i, entries[i]):
			_holder = _controls
			_lever_row(entries[i], start_of.call(str(entries[i]["name"])))
		else:
			rest.append(entries[i])
		levers.append(str(entries[i]["name"]))
	if not rest.is_empty():
		var more := Button.new()
		more.name = "more"
		more.theme_type_variation = "Link"
		more.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var names := PackedStringArray(rest.map(func(e: Dictionary) -> String: return str(e.get("label", e["name"]))))
		_controls.add_child(more)
		_more = Palette.vbox(12, "more_controls")
		_more.visible = false
		_controls.add_child(_more)
		var say := func() -> void:
			var words := more_words(names, size.x)
			var open := _more.visible
			more.text = ("▼  " if open else "▶  ") + words  # the folds' own triangles
			more.accessibility_name = words + (", expanded" if open else ", collapsed")  # its state in words
		say.call()
		resized.connect(say)
		_turn_more = func(open: bool) -> void:
			_build_more()
			_more.visible = open
			say.call()
			more_toggled.emit()
		more.pressed.connect(func() -> void: _turn_more.call(not _more.visible))
		# The rows themselves are built when first needed (_build_more): they were
		# most of a card's nodes, and entering the tree hidden still cost time on every opening.
		_rest = rest
		_start_of = start_of
	# The bill that brings the policy in, or the one that repeals it.
	var with_bill := not fixed and not levers.is_empty()
	if with_bill and introducing:
		put_button = Palette.button("Put to the Commons" if legislature else "Bring it in", "Primary")
		put_button.name = "put_to_commons"
		put_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		put_button.disabled = true
		var first := levers[0]
		put_button.pressed.connect(func() -> void:
			if draft.has(first):
				lever_changed.emit(first, str(draft[first][0])))
		_controls.add_child(put_button)
		_build_put_price()
	elif with_bill and off_stored != null:
		var row := Palette.hbox(16)
		repeal_button = Button.new()
		repeal_button.name = "repeal"
		repeal_button.text = "Repeal"
		repeal_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var first := levers[0]
		repeal_button.pressed.connect(func() -> void: repeal_pressed.emit(first))
		row.add_child(repeal_button)
		repeal_marks = BillMarks.new()
		repeal_marks.minister = minister  # a repeal is a bill in the post's areas too
		row.add_child(repeal_marks)
		_controls.add_child(row)
		_controls.add_child(repeal_marks.against)  # on a line of its own, under the row
	# What the law does to the groups now, while it stands away from 2024 (show_groups_now).
	_now = Palette.vbox(8, "groups_now")
	_now.visible = false
	add_child(_now)
	var now_title := Palette.caps(GROUPS_NOW)
	now_title.add_theme_color_override("font_color", Palette.INK)  # a section's own heading, as "In a year"
	_now.add_child(now_title)
	_now_rows = _table()
	_now.add_child(_now_rows)
	_year =VBoxContainer.new()
	_year.name = "in_a_year"
	_year.add_theme_constant_override("separation", 8)
	_year.visible = false
	add_child(_year)
	_year_title = Palette.caps("In a year")
	_year_title.add_theme_color_override("font_color", Palette.INK)  # the section's own heading, over the two tables'
	_year.add_child(_year_title)
	_year_note = _muted("")
	_year_note.visible = false
	_year.add_child(_year_note)
	# The groups of voters first (what decides an election is not left under the
	# card's edge on a small screen), then the figures.
	_group_title = Palette.caps("Groups most affected")
	_group_title.visible = false
	_year.add_child(_group_title)
	_group_rows = _table()
	_year.add_child(_group_rows)
	# "statistics", the one name search, the key and a popup's kind give them.
	_figure_title = Palette.caps("Statistics most affected")
	_figure_title.visible = false
	_year.add_child(_figure_title)
	_year_rows = _table()
	_year.add_child(_year_rows)
	_chart_lever = levers[0] if not levers.is_empty() else ""
	# A policy not in force has no history to show, and a level policy's names
	# do not fit a chart's axis (its setting and its changes are told above).
	if introducing or (_chart_lever != "" and _row_of(_chart_lever)["entry"].has("levels")):
		return
	_history = Palette.vbox(8)
	add_child(_history)
	_history.add_child(Palette.caps("History" if levers.size() == 1 else "History: " + str(_row_of(_chart_lever)["entry"].get("label", _chart_lever))))
	chart = Chart.new()
	chart.fmt = fmt
	chart.custom_minimum_size = Vector2(0, Palette.em(160))  # taller with its words
	_history.add_child(chart)
	_history.visible = false  # until show_history gives it two months


## The bill's price on the button that puts it, after its verb, as Add policy's rows
## have it ("Put to the Commons  🪙 23.0"). Struck through, muted, when the Commons would vote the bill down (it then costs
## nothing). The button's own ink, greyed with it while it cannot be pressed.
var put_price: Label
var _put_coin: TextureRect
var _put_box: HBoxContainer


func _build_put_price() -> void:
	_put_box = Palette.hbox(4, "put_price")
	_put_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put_box.visible = false
	_put_coin = Palette.coin(18)
	_put_box.add_child(_put_coin)
	put_price = Label.new()
	put_price.name = "price"
	put_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put_price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	put_price.draw.connect(func() -> void:
		if put_price.has_meta("struck"):
			var y := roundf(put_price.size.y * 0.55) + 0.5
			put_price.draw_line(Vector2(-1.0, y), Vector2(put_price.size.x + 1.0, y), put_price.get_theme_color("font_color"), 1.5))
	_put_box.add_child(put_price)
	put_button.add_child(_put_box)
	put_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# The price in the button's own face and ink, whatever its state.
	put_button.draw.connect(func() -> void:
		if put_price == null:
			return
		put_price.add_theme_font_override("font", put_button.get_theme_font("font"))
		Palette.same_type(put_price, put_button)
		var ink := put_button.get_theme_color("font_disabled_color" if put_button.disabled else "font_color")
		if put_price.has_meta("struck") and not put_button.disabled:
			ink = Palette.MUTED
		put_price.add_theme_color_override("font_color", ink)
		_put_coin.self_modulate = ink)


## Sets the price on the button that puts the bill (none below nought), struck when
## the bill would fall.
func _show_put_price() -> void:
	if put_button == null or _put_box == null:
		return
	var first := levers[0] if not levers.is_empty() else ""
	var falls: bool = _rows.has(first) and (_rows[first]["marks"] as BillMarks).falls
	var shown := draft_cost >= 0.0 and draft.has(first)
	_put_box.visible = shown
	put_price.text = "%.1f" % draft_cost if shown else ""
	if falls:
		put_price.set_meta("struck", true)
	else:
		put_price.remove_meta("struck")
	var face := put_button.get_theme_font("font")
	var px := put_button.get_theme_font_size("font_size")
	var words := ceilf(face.get_string_size(put_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var priced := ceilf(face.get_string_size(put_price.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 18.0 + 4.0 if shown else 0.0
	var box := put_button.get_theme_stylebox("normal")
	put_button.custom_minimum_size.x = words + (16.0 + priced if shown else 0.0) + box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT)
	_put_box.anchor_left = 1.0
	_put_box.anchor_right = 1.0
	_put_box.anchor_top = 0.0
	_put_box.anchor_bottom = 1.0
	_put_box.offset_right = -box.get_margin(SIDE_RIGHT)
	_put_box.offset_left = -box.get_margin(SIDE_RIGHT) - priced
	_put_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	Focus.tip(put_button, ("The Commons would vote this down." if falls else "Costs " + Format.capital(draft_cost)) if shown else "")
	put_button.accessibility_name = put_button.text + (", " + Format.capital(draft_cost) if shown else "")
	put_button.queue_redraw()


## True when `words` (a lever's description) gives one of the lever's levels by its
## code as the engine stores it, "(1)" or "(0, as in 2024)": the scenarios' descriptions of
## level policies number the levels only where they list them, so such words are the list of
## what the steps say. Never true for a lever without levels.
static func lists_levels(entry: Dictionary, words: String) -> bool:
	var levels: Array = entry.get("levels", [])
	if levels.is_empty():
		return false
	var lowest := int(float(entry.get("min", 0.0)))
	var code := RegEx.create_from_string("\\((\\d+)[),]")
	for found in code.search_all(words):
		var k := int(found.get_string(1))
		if k >= lowest and k < lowest + levels.size():
			return true
	return false


## "In a year" stands where the history was, once a control has moved.
## And the history's box is out of the popup while its chart has nothing to show.
func _show_year_part(on: bool) -> void:
	_year.visible = on
	if _history != null:
		_history.visible = not on and chart.worth_showing() and history_changed


func _table() -> GridContainer:
	var grid := Palette.grid(3, 12, 4)
	return grid


func _muted(words: String) -> Label:
	return Palette.muted(words, 420)


func _lever_row(entry: Dictionary, start: Variant) -> void:
	var name: String = entry["name"]
	if entry.get("money", false):
		_units[name] = _money_unit(entry)
	var box := Palette.vbox(4)
	var rule := HSeparator.new()
	rule.add_theme_stylebox_override("separator", _thin_rule())
	box.add_child(rule)
	var top := Palette.hbox(12)
	box.add_child(top)
	var label := Label.new()
	# A policy of one setting does not say its name twice ("Fuel duty" under "Fuel duty").
	label.text = "" if _alone and str(entry["label"]).to_lower() == _title_words.to_lower() else str(entry["label"])
	label.add_theme_font_override("font", Palette.text(600))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(label)
	# What the field is in ("£ a year", "% of national income"), beside the setting's name.
	label.size_flags_horizontal = Control.SIZE_FILL
	var in_what := Palette.label(fmt.setting_unit(entry), "Muted")
	in_what.name = "unit"
	in_what.visible = in_what.text != ""
	in_what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var now := Label.new()
	now.theme_type_variation = "Muted"
	now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(now)
	top.add_child(in_what)
	top.move_child(in_what, 1)
	var controls := Palette.hbox(16)
	box.add_child(controls)
	var levels: Array = entry.get("levels", [])
	if not levels.is_empty():
		# A level policy's settings, each a labelled step; the one in force (or
		# chosen) pressed.
		controls.add_theme_constant_override("separation", 8)
		var steps := []
		var lowest := float(entry.get("min", 0.0))
		for i in levels.size():
			var step := Button.new()
			step.name = "level_%s_%d" % [name, i]
			step.text = str(levels[i])
			step.accessibility_name = "%s: %s" % [str(entry["label"]), str(levels[i])]  # the setting's name too
			step.theme_type_variation = "Step"
			step.toggle_mode = true
			step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			step.custom_minimum_size = Vector2(60, 44)
			var value := lowest + i
			step.pressed.connect(func() -> void:
				Sound.play("change")
				_typed(name, value))
			controls.add_child(step)
			steps.append(step)
		_finish_row(name, entry, box, null, null, steps)
		_rows[name]["start"] = start
		return
	var slider := HSlider.new()
	Palette.ring_when_focused(slider)
	slider.name = "slider_" + name
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(200, 24)
	# The wheel scrolls the card. Over a slider it moved the setting and put a bill to
	# the Commons that the player never meant.
	slider.scrollable = false
	controls.add_child(slider)
	var spin := Field.new()
	spin.custom_minimum_size = Vector2(Palette.em(150), 0)
	spin.name = "lever_" + name
	spin.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var scale := _scale(entry)
	var offset := _offset(entry)
	var rate: bool = fmt.is_rate(entry)
	var money: bool = entry.get("money", false)
	var as_shown := str(entry.get("show_as", ""))
	if entry.get("has_range", false):
		spin.min_value = (float(entry["min"]) - offset) * scale
		spin.max_value = (float(entry["max"]) - offset) * scale
	if as_shown == "multiple":
		spin.step = 1.0
		spin.arrow_step = 5.0
		spin.suffix = "%"
		spin.signed = true
		spin.zero_text = fmt.at_base()  # the scenario's year
	elif as_shown == "pence":
		spin.step = 0.01
		spin.arrow_step = 1.0
		spin.suffix = "p"
		spin.places_min = 2
	elif as_shown in ["years", "year"]:
		spin.age = as_shown == "years" and entry.get("type", "") == "real"
		spin.step = 1.0 / 12.0 if spin.age else 1.0
		spin.arrow_step = 1.0
		spin.suffix = " years" if as_shown == "years" else ""
		spin.plain = as_shown == "year"
	elif rate:
		spin.step = 0.1
		spin.arrow_step = 0.5
		spin.suffix = "%"
		spin.places_min = 1
	elif money:
		var unit: float = _units[name]
		spin.step = 0.001 if unit > 1.0 else 0.01
		spin.arrow_step = 1.0 if unit > 1.0 else 10.0
		spin.prefix = fmt.symbol
		spin.money_unit = unit
	else:
		spin.step = 1.0
	# A screen reader names the field and the slider by their setting, the slider with
	# its value as the field says it (the label beside them is not theirs to a reader).
	spin.accessibility_name = str(entry["label"])
	slider.accessibility_name = str(entry["label"])
	spin.value_changed.connect(func(_v: float) -> void: _name_slider(slider, entry, spin))
	spin.value_changed.connect(func(value: float) -> void: _typed(name, value))
	controls.add_child(spin)
	# The slider spans the lever's range, or nought to twice where it began when the range
	# is far wider than play (spending lines go up to ten times their start).
	slider.min_value = spin.min_value
	slider.max_value = spin.max_value
	if start != null and entry.get("has_range", false) and float(entry["min"]) == 0.0 and float(start) > 0.0 \
			and float(entry["max"]) > 4.0 * float(start):
		slider.max_value = 2.0 * float(start) * scale
	slider.step = spin.step
	slider.value_changed.connect(func(value: float) -> void:
		Sound.play("change")
		spin.apply(value, _dragging != name)
		_name_slider(slider, entry, spin))
	slider.drag_started.connect(func() -> void: _dragging = name)
	slider.drag_ended.connect(func(changed: bool) -> void:
		_dragging = ""
		if changed:
			_typed(name, spin.value))
	# A tick on the track at the setting in force (the meta "in_force", in the
	# slider's own terms): the grabber stands on it until it is moved, and leaves it behind.
	# And a muted tick at the setting the game started with (the meta "at_2024", set only while the
	# setting in force stands away from it), captioned with its year under the track (`caption`).
	slider.draw.connect(func() -> void:
		var held := roundf(slider.ratio * (slider.size.x - _grabber(slider)) + _grabber(slider) / 2.0)
		var at_2024: Variant = slider.get_meta("at_2024") if slider.has_meta("at_2024") else null
		var x24 := _tick_x(slider, at_2024)
		if x24 >= 0.0 and absf(x24 - held) > _grabber(slider) / 2.0 - 2.0:
			slider.draw_rect(Rect2(x24 - 1.0, slider.size.y / 2.0 - 8.0, 2.0, 16.0), Palette.MUTED)
		var x := _tick_x(slider, slider.get_meta("in_force") if slider.has_meta("in_force") else null)
		if x >= 0.0 and absf(x - held) > _grabber(slider) / 2.0 - 2.0:  # clear of the grabber's own block
			slider.draw_rect(Rect2(x - 1.0, slider.size.y / 2.0 - 8.0, 2.0, 16.0), Palette.INK))
	# The caption of the tick at the start's setting, its year, on a strip under the row of the slider and the field.
	var caption := Control.new()
	caption.name = "caption_2024_" + name
	caption.custom_minimum_size = Vector2(0, Palette.em(12))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.visible = false
	caption.draw.connect(func() -> void:
		var x := _tick_x(slider, slider.get_meta("at_2024") if slider.has_meta("at_2024") else null)
		if x < 0.0:
			return
		var face := Palette.text(600)
		var px := Palette.type_size("caption")
		var year: String = fmt.rates_year
		var wide := face.get_string_size(year, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var left := clampf(slider.position.x + x - wide / 2.0, 0.0, maxf(caption.size.x - wide, 0.0))
		caption.draw_string(face, Vector2(left, face.get_ascent(px) - 4.0), year, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MUTED))
	box.add_child(caption)
	slider.draw.connect(caption.queue_redraw)
	if entry.has("next"):
		var next := Palette.label("", "Muted")
		next.name = "next_" + name
		next.visible = false
		box.add_child(next)
	_finish_row(name, entry, box, spin, slider, [])
	_rows[name]["caption"] = caption
	_rows[name]["start"] = start


## The width of a slider's grabber.
static func _grabber(slider: HSlider) -> float:
	return float(slider.get_theme_icon("grabber").get_width())


## Where on `slider` the value `at` (in the slider's own terms) stands, from its left
## edge; -1 for none or off the track.
static func _tick_x(slider: HSlider, at: Variant) -> float:
	var span := slider.max_value - slider.min_value
	if at == null or span <= 0.0 or float(at) < slider.min_value or float(at) > slider.max_value:
		return -1.0
	return roundf((float(at) - slider.min_value) / span * (slider.size.x - _grabber(slider)) + _grabber(slider) / 2.0)


## A slider's name for a screen reader: its setting and the value its field shows.
static func _name_slider(slider: HSlider, entry: Dictionary, spin: Field) -> void:
	slider.accessibility_name = "%s, %s" % [str(entry["label"]), spin.text]


## The rest of a lever's row: the change waiting, what it costs and the vote it would get, on
## one line with Undo.
func _finish_row(name: String, entry: Dictionary, box: VBoxContainer, spin: Field, slider: HSlider, steps: Array) -> void:
	var top: HBoxContainer = box.get_child(1)
	var now: Label = top.get_child(2)
	var bottom := Palette.hbox(16)
	box.add_child(bottom)
	var pending := Label.new()
	pending.add_theme_color_override("font_color", Palette.PENDING)
	pending.add_theme_font_override("font", Palette.text(600))
	Palette.set_type(pending, "caption")
	bottom.add_child(pending)
	var marks := BillMarks.new()
	marks.price_elsewhere = introducing  # on the button that puts the bill
	marks.minister = minister
	bottom.add_child(marks)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_stretch_ratio = 0.0
	bottom.add_child(gap)
	var cancel := Palette.button("Undo", "Link")
	cancel.visible = false
	cancel.pressed.connect(func() -> void: lever_cancelled.emit(name))
	bottom.add_child(cancel)
	box.add_child(marks.against)  # who votes against, on a line of its own under the row
	_holder.add_child(box)
	if fixed and spin != null:
		spin.editable = false
		slider.editable = false
	_rows[name] = {"entry": entry, "spin": spin, "slider": slider, "steps": steps, "top": top, "label": top.get_child(0), "unit": top.get_child(1), "now": now,
		"pending": pending, "cancel": cancel, "marks": marks, "cost": marks.cost, "vote": marks.vote, "box": box}


static func _thin_rule() -> StyleBoxLine:
	var rule := StyleBoxLine.new()
	rule.color = Palette.RULE
	rule.thickness = 1
	return rule


func _typed(name: String, value: float) -> void:
	var entry: Dictionary = _rows[name]["entry"]
	var raw := ""
	var per_step: float = fmt.factor(entry, false)
	if entry.has("levels") or (str(entry.get("type", "")) == "int" and not entry.get("money", false)):
		raw = "%d" % int(roundf(value / per_step))
	elif _offset(entry) != 0.0:
		raw = String.num(value / 100.0 + _offset(entry), 6)
	elif fmt.is_rate(entry):
		raw = String.num(value / 100.0, 6)
	elif entry.get("money", false):
		raw = String.num(value * float(_units[name]) / per_step, 2)
	else:
		raw = String.num(value / per_step, 6)
	if introducing:
		# Only a draft until it is put to the Commons.
		var stored: float = float(raw) * (fmt.minor if entry.get("money", false) else 1)
		if off_stored != null and absf(stored - float(off_stored)) < 1e-6:
			draft.erase(name)
		else:
			draft[name] = [raw, stored]
		if put_button != null:
			put_button.disabled = draft.is_empty()
		draft_changed.emit(name, raw)
		return
	lever_changed.emit(name, raw)


## True for a lever whose row stands under "More".
func _is_rest(name: String) -> bool:
	return _rest.any(func(e): return str(e["name"]) == name)


## The row of a lever, built first when it stands under "More" and is not built yet.
## Every call that reaches a lever's row goes through here, so a row built late is the same.
func _row_of(name: String) -> Dictionary:
	if not _rows.has(name) and _is_rest(name):
		_build_more()
	return _rows.get(name, {})


var _turn_more: Callable  # opens the fold (true) or shuts it


## Brings a setting into view with the keyboard on it, its fold opened.
func show_setting(name: String) -> void:
	var row := _row_of(name)
	if row.is_empty():
		return
	if _is_rest(name) and not _more.visible:
		_turn_more.call(true)
	var steps: Array = row["steps"]
	var at: Control = row["slider"] if steps.is_empty() else steps[0]
	for step: Button in steps:
		if step.button_pressed:
			at = step
	await get_tree().process_frame
	await get_tree().process_frame  # the card has laid itself out, and has the keyboard
	if is_instance_valid(at) and at.is_visible_in_tree() and at.focus_mode != Control.FOCUS_NONE:
		at.grab_focus()


## The words of "More": the settings by name, as many as one line `wide` takes, then how many are
## left ("More: Personal allowance, Higher rate threshold and 2 more").
static func more_words(names: PackedStringArray, wide: float) -> String:
	var font := Palette.text(600)
	var px := Palette.type_size("caption")
	var room := maxf(wide, Palette.em(PopupCard.NARROWEST) - 48.0)
	var between := "; " if ",".join(names).get_slice_count(",") > names.size() else ", "  # a name can hold a comma
	var out := ""
	for n in range(names.size(), 0, -1):
		out = "More: " + between.join(names.slice(0, n)) + (" and %d more" % (names.size() - n) if n < names.size() else "")
		if font.get_string_size("▶  " + out, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room:
			break
	return out


## Builds the rows under "More", once, and shows in them what the card was last told.
func _build_more() -> void:
	if _more == null or _rest.is_empty() or _more.get_child_count() > 0:
		return
	var holder_was := _holder
	for entry in _rest:
		_holder = _more
		_lever_row(entry, _start_of.call(str(entry["name"])))
	_holder = holder_was
	if not _last_refresh.is_empty():
		refresh(_last_refresh[0], _last_refresh[1], _last_refresh[2], _last_refresh[3])
	for name in _last_votes:
		show_vote(name, _last_votes[name][0], _last_votes[name][1])
	_last_votes.clear()


## A policy being introduced, set to `raw` (as a bill takes it) as if picked.
func preset(name: String, raw: String) -> void:
	_row_of(name)
	if not introducing or not _rows.has(name):
		return
	var entry: Dictionary = _rows[name]["entry"]
	draft[name] = [raw, float(raw) * (fmt.minor if entry.get("money", false) else 1)]
	if put_button != null:
		put_button.disabled = false
	draft_changed.emit(name, raw)


## Shows current settings and changes waiting for next month.
## `costs`: each waiting change's cost in political capital; `capital`: what
## there is to spend, or -1 for a model without it.
func refresh(current: Callable, pending: Dictionary, costs := {}, capital := -1.0) -> void:
	# A change waiting to a lever under "More" needs its row.
	_last_refresh = [current, pending, costs, capital]
	for entry in _rest:
		var folded := str(entry["name"])
		if draft.has(folded):
			_build_more()
		# A bill waiting under the fold, or a setting moved from its start, opens it, once.
		var now: Variant = current.call(folded)
		var start: Variant = _start_of.call(folded)
		if not _unfolded.has(folded) and (pending.has(folded) or now != null and start != null and not is_equal_approx(float(now), float(start))):
			_unfolded[folded] = true
			if not _more.visible:
				_turn_more.call(true)
	# The bills in the order they are voted (the changes waiting keep it).
	_capital = capital
	_bills.clear()
	for name in pending:
		if float(costs.get(name, -1.0)) >= 0.0:
			_bills.append([str(name), float(costs[name])])
	for name in _rows:
		var row: Dictionary = _rows[name]
		var entry: Dictionary = row["entry"]
		var value: Variant = current.call(name)
		var shown: Variant = pending.get(name, value)
		if introducing:
			shown = draft[name][1] if draft.has(name) else off_stored
		# The setting in force is the tick on the slider's track (the step pressed, for
		# levels); it is said in words only once the control has left it, and not at all where
		# its own name said it ("as now"). A policy not in force says so once, in its heading.
		# No step and no field says "as now" any more ("As in 2024", "2024 rates"), so the
		# setting in force is said whenever the control has left it ("now 2024 rates").
		var moved: bool = not introducing and value != null and shown != null and not is_equal_approx(float(shown), float(value))
		var figures: int = fmt.figures_apart(entry, value, shown) if moved else Format.FIGURES
		var said: String = fmt.value(entry, value, false, false, false, figures) if moved else ""
		var unit: Label = row["unit"]
		if unit.text != "" and Format.apart(said)[1] == unit.text:
			said = Format.apart(said)[0]  # the unit stands beside the name already
		# A setting that is none of what it sets says so, as a policy's head does.
		if value != null and offs.has(name) and is_equal_approx(float(value), float(offs[name])):
			said = "not in force"
		row["now"].text = ("now " + said if moved else said) if said != "" else ""
		unit.visible = unit.text != ""
		row["label"].visible = row["label"].text != ""
		row["top"].visible = row["label"].visible or unit.visible or row["now"].text != ""
		var spin: Field = row["spin"]
		var at: float = (float(shown) - _offset(entry)) * _scale(entry) if shown != null else 0.0
		if spin != null:
			spin.figures = figures
		if spin != null and shown != null and not spin.has_focus():
			spin.apply(at, false)
		if spin != null and shown != null and _dragging != name:
			row["slider"].set_value_no_signal(at)
		if spin != null:
			_name_slider(row["slider"], entry, spin)
		if row["slider"] != null:
			var slider: HSlider = row["slider"]
			# A policy not in force has no setting to mark (a meta set to null is taken away).
			slider.set_meta("in_force", null if introducing or value == null else (float(value) - _offset(entry)) * _scale(entry))
			# The 2024 setting, marked and captioned only while the setting in force stands
			# away from it (at the start the two are one tick).
			var start: Variant = row.get("start")
			var away: bool = not introducing and value != null and start != null and typeof(start) in [TYPE_INT, TYPE_FLOAT] \
				and not is_equal_approx(float(start), float(value))
			slider.set_meta("at_2024", (float(start) - _offset(entry)) * _scale(entry) if away else null)
			if row.has("caption"):
				(row["caption"] as Control).visible = away
			slider.queue_redraw()  # set without a signal, the slider does not draw itself again
		if entry.has("next"):
			# Where a timetable takes the setting and by which month, while no bill of this policy waits.
			var next: Label = row["box"].get_node("next_" + name)
			var ahead: Array = entry["next"].map(func(n): return current.call(n))
			next.visible = not introducing and not null in ahead and int(ahead[0]) > 0 and not _rows.keys().any(func(l): return pending.has(l))
			if next.visible:
				next.text = "→ %s, %s" % [fmt.value(entry, int(ahead[0])), fmt.month_name(int(ahead[1]))]
		if entry.has("while"):
			# No timetable has a step to come: whether to stop it is no longer a choice.
			row["box"].visible = pending.has(name) or value != row.get("start") or current.call(entry["while"]) not in [null, 0]
		var steps: Array = row["steps"]
		for i in steps.size():
			var chosen: bool = shown != null and int(roundf(float(shown) - float(entry.get("min", 0.0)))) == i
			var step: Button = steps[i]
			step.set_pressed_no_signal(chosen)
			if fixed:  # the one in force stays marked
				step.disabled = not chosen
				step.mouse_filter = Control.MOUSE_FILTER_IGNORE
				step.focus_mode = Control.FOCUS_NONE
			# A step chosen but not yet in force is yellow, the colour of what waits. A policy
			# not in force stands at its off setting, where nothing waits.
			var waits: bool = chosen and (not is_equal_approx(float(shown), float(off_stored)) if introducing else pending.has(name))
			if waits:
				step.add_theme_stylebox_override("pressed", Palette._flat(Palette.WAITING, Palette.INK, 2, 4, 8, 0))
				step.add_theme_color_override("font_pressed_color", Palette.INK)
			else:
				step.remove_theme_stylebox_override("pressed")
				step.remove_theme_color_override("font_pressed_color")
		var repeal: bool = off_stored != null and pending.has(name) and absf(float(pending[name]) - float(off_stored)) < 1e-6
		if repeal_button != null:
			repeal_button.get_parent().visible = not repeal
		# The new setting, its cost and its vote as figures on one line (the vote from
		# show_vote); what the other bills waiting leave to pay for this one decides the cost's colour.
		# The new setting is not said again under the control that shows it ("→ 23.0%"
		# under a field reading 23.0%, "→ Minimum service levels" under the step pressed): the
		# line has the cost, the vote and Undo. Only a repeal is said, which no control shows.
		var waiting := false
		row["pending"].text = ""
		if introducing:
			waiting = draft.has(name)
			row["cancel"].visible = false
		elif pending.has(name):
			waiting = true
			row["pending"].text = "→ repealed" if repeal else ""
			row["cancel"].visible = true
		else:
			row["cancel"].visible = false
			row["vote"].visible = false
		row["pending"].visible = row["pending"].text != ""
		# No empty line under a control with nothing waiting.
		row["pending"].get_parent().visible = waiting
	# The capital there is, and what the bills before each leave to pay for it: its
	# cost in red, and what it lacks in its vote's place, when that is not enough. The
	# sentence under the controls ("The bills waiting cost 48.4, 9.5 more than there is: the bills
	# that come last are refused") went: the marks of the bill that is refused say it.
	_settle_costs()


## What the bills before each of this policy's leave to pay for it, as the engine
## votes them: in order, each paid for out of what is left if it carries and the capital left
## covers it, the next from the rest. A policy being introduced comes after every bill waiting.
## `_carries` says which of this policy's bills the Commons would pass; another policy's bill is
## taken to (its vote is not known here), so what is left is never said to be more than it is.
func _settle_costs() -> void:
	var spent := 0.0
	var left_for := {}
	for bill in _bills:
		var left := _capital - spent
		left_for[bill[0]] = left
		if float(bill[1]) <= left + 1e-9 and _carries.get(bill[0], true):
			spent += float(bill[1])
	for name in _rows:
		var marks: BillMarks = _rows[name]["marks"]
		if introducing:
			var cost := draft_cost if draft.has(name) else -1.0
			marks.show_cost(cost, _capital - spent if _capital >= 0.0 else -1.0, _capital)
		elif left_for.has(name):
			var cost: float = _bills.filter(func(b): return b[0] == name)[0][1]
			marks.show_cost(cost, float(left_for[name]) if _capital >= 0.0 else -1.0, _capital)
		else:
			marks.show_cost(-1.0)
	_show_put_price()


## The Commons vote a waiting change would get (the bridge's vote_preview), and whether the
## political capital left (`left`, after the other bills waiting) pays for it.
func show_vote(name: String, preview: Dictionary, left := -1.0) -> void:
	if not _rows.has(name) and _is_rest(name):
		_last_votes[name] = [preview, left]  # shown when its row is built
		return
	if not _rows.has(name) or preview.is_empty():
		return
	var marks: BillMarks = _rows[name]["marks"]
	marks.show_vote(preview)
	var cost := float(preview.get("cost", -1.0))
	if introducing:
		# The setting picked goes after every bill waiting, as the preview has it: the engine's
		# word on whether it is paid for stands (`left` may count a bill that will be voted down).
		if preview.get("bill", true) and cost >= 0.0:
			var affordable: bool = preview.get("affordable", true)
			marks.show_cost(cost, maxf(left, cost) if affordable else clampf(left, 0.0, cost - 0.05), _capital)
		_show_put_price()
		return
	# A bill already waiting keeps its place in the order, where the preview puts it
	# last: whether it is paid for is worked out in order (_settle_costs), with this vote.
	var carries: bool = not preview.get("bill", true) or preview.get("passes", true)
	if _carries.get(name, true) != carries:
		_carries[name] = carries
		_settle_costs()


## How the changes waiting move ministers' loyalty next month, after the monthly cap:
## `moves` is [{name, full, move, worse}], `name` the minister's surname and `worse` true for one
## the changes take below the restless line (the worse mark). Shown under the first row with a
## change waiting: "Marsh loyalty −15", "Petrie +15". The party's standing last, an
## entry with `party` true: "Party −6".
func show_loyalty(moves: Array) -> void:
	var box: VBoxContainer = null
	if not introducing:
		for name in _rows:
			if (_rows[name]["cancel"] as Button).visible:
				box = _rows[name]["box"]
				break
	if _loyalty == null or not is_instance_valid(_loyalty):
		_loyalty = HFlowContainer.new()
		_loyalty.name = "loyalty"
		_loyalty.add_theme_constant_override("h_separation", 12)
		_loyalty.add_theme_constant_override("v_separation", 4)
	if _loyalty.get_parent() != box:
		if _loyalty.get_parent() != null:
			_loyalty.get_parent().remove_child(_loyalty)
		if box != null:
			box.add_child(_loyalty)
	Palette.clear(_loyalty)
	_loyalty.visible = box != null and not moves.is_empty()
	if not _loyalty.visible:
		return
	# The party's move first and apart, beside its colour's square as the
	# Parliament sheet draws it ("■ Party −17"), then the ministers under a small "Cabinet" (the
	# names in one run with the party's read as MPs).
	for m in moves:
		if not m.get("party", false):
			continue
		var group := Palette.hbox(4, "party_group")
		var square := Palette.square(m.get("colour", Palette.INK))
		square.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_child(square)
		var item := _loyalty_item(m, "Party " + Format.signed(float(m["move"])))
		item.name = "party"
		Focus.tip(item, "%s: standing %s next month%s" % [str(m["full"]), Format.signed(float(m["move"])),
			", below the challenge line" if m.get("worse", false) else ""])
		group.add_child(item)
		_loyalty.add_child(group)
	var first := true
	for i in moves.size():
		var m: Dictionary = moves[i]
		if m.get("party", false):
			continue
		if first:
			var head := Palette.caps("Cabinet")
			head.name = "cabinet_head"
			head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_loyalty.add_child(head)
		# Every minister reads the same way under the Cabinet heading ("Marsh −7").
		var item := _loyalty_item(m, "%s %s" % [str(m["name"]), Format.signed(float(m["move"]))])
		item.name = "minister_%d" % i
		Focus.tip(item, "%s: loyalty %s next month%s" % [str(m["full"]), Format.signed(float(m["move"])),
			", below the restless line" if m.get("worse", false) else ""])
		_loyalty.add_child(item)
		first = false


## One move on the loyalty line, in the caption's size and the verdict's colour.
func _loyalty_item(m: Dictionary, text: String) -> Label:
	var item := Palette.label(text)
	item.add_theme_font_override("font", Palette.text(600))
	Palette.set_type(item, "caption")
	Palette.verdict(item, "bad" if m.get("worse", false) else "neither")
	item.mouse_filter = Control.MOUSE_FILTER_PASS
	return item


## The loyalty line goes with the card, whether or not a row holds it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _loyalty != null and is_instance_valid(_loyalty) and _loyalty.get_parent() == null:
		_loyalty.free()


## What repealing the policy would cost in political capital and the vote it
## would get (the bridge's vote_preview), with `left` the capital the other bills leave.
func show_repeal(cost: float, preview: Dictionary, left := -1.0) -> void:
	if repeal_marks == null:
		return
	repeal_marks.show_cost(cost, left)
	repeal_marks.show_vote(preview, false)
	# A repeal that cannot be paid for cannot be pressed.
	repeal_button.disabled = repeal_marks.short
	# The pointing hand is for what can be pressed (the screen gives it to every button made).
	repeal_button.mouse_default_cursor_shape = Control.CURSOR_ARROW if repeal_marks.short else Control.CURSOR_POINTING_HAND


## What the changes waiting would do in a year, as signed bars: `rows` is the forecast's
## {row: [as is, without the change]}, `shown` the [row key, label, entry, kind, tier,
## better] that may be listed: the five groups (kind "group") whose approval moves most; and,
## under them, the first always, then the three budget lines (kind "budget") and the six
## other rows that move most for their size.
## A bar's length is the change itself, on one scale for all the rows of a unit:
## the figures stand in blocks, one to a unit (money a year, points, people...), each in order
## of size, so a longer bar is a larger change wherever two can be compared.
func show_year(rows: Dictionary, shown: Array, working := false, _heading := "") -> void:
	_show_year_part(true)
	var parts := [_group_title, _group_rows, _figure_title, _year_rows]
	if working:
		# The last figures stay, greyed, under a small "measuring" mark, until the
		# new ones replace them; nothing jumps or goes blank while the engine works.
		measuring = true
		_year_title.text = "IN A YEAR  ·  MEASURING…"
		_year_note.visible = false  # the heading says it is being measured
		for part in parts:
			part.modulate.a = 0.4
		return
	measuring = false
	for part in parts:
		part.modulate.a = 1.0
	_year_note.visible = false
	_clear_year()
	# One heading, "In a year", whatever the change: the marks above it show what is
	# waiting. The
	# `heading` the screen passes is not used.
	_year_title.text = "IN A YEAR"
	year_heading = _year_title.text
	var items := []
	for given in shown:
		var row := str(given[0]).trim_prefix("-")
		if not rows.has(row):
			continue
		var pair: Array = rows[row]
		# A line of the Budget named as the money it is, as its own popup is titled
		# ("Income tax receipts" under the policy Income tax, where it read as the policy itself).
		var item: Array = given.duplicate()
		item[1] = fmt.money_name(item[2], str(item[1]))
		var d := float(pair[0]) - float(pair[1])
		if str(item[0]).begins_with("-"):
			d = -d
		var base := maxf(absf(float(pair[1])), 1e-9)
		# How far it moves for its size (a rate against at least two points), weighted by how
		# much the row matters (its tier on the board, squared; budget lines count as 2): this
		# picks the rows listed, not the length of their bars.
		var size := absf(d) / maxf(absf(float(pair[1])), 0.02) if fmt.is_rate(item[2]) else absf(d) / base
		var weight := pow(float(item[4]) if item.size() > 4 else 2.0, 2.0)
		items.append({"item": item, "d": d, "rank": size * weight, "kind": str(item[3]) if item.size() > 3 else "",
			"shown": absf(d) * fmt.factor(item[2]), "level": absf(float(pair[1])) * fmt.factor(item[2]), "said": "", "fraction": 0.0})
	if items.is_empty():
		_show_year_part(false)
		return
	# The first row (the budget balance) is always listed; the rest, the largest moves.
	var first: Array = items.slice(0, 1)
	var rest: Array = items.slice(1).filter(func(it): return it["rank"] > 1e-5)
	rest.sort_custom(func(a, b): return a["rank"] > b["rank"])
	var board_rows: Array = rest.filter(func(it): return not it["kind"] in ["budget", "group"])
	var budget_rows: Array = rest.filter(func(it): return it["kind"] == "budget")
	var all_groups: Array = rest.filter(func(it): return it["kind"] == "group")
	year_all_groups = all_groups.map(func(it): return [str(it["item"][1]), float(it["d"])])
	# The groups: the five that move most, on one scale (all are points of approval).
	var group_items: Array = _scaled(all_groups).slice(0, 5)
	year_groups = group_items.map(func(it): return [str(it["item"][1]), float(it["d"])])
	_group_title.visible = not group_items.is_empty()
	_fill(_group_rows, [group_items])
	# The figures: a block to a unit, in the order their first rows rank.
	var blocks := []
	var place := {}
	for it in first + budget_rows.slice(0, 3) + board_rows.slice(0, 6):
		var unit := _unit_of(it["item"][2])
		if not place.has(unit):
			place[unit] = blocks.size()
			blocks.append([])
		blocks[place[unit]].append(it)
	for i in blocks.size():
		blocks[i] = _scaled(blocks[i], first[0])
	blocks = blocks.filter(func(block): return not block.is_empty())
	year_shown = []
	for block in blocks:
		year_shown.append_array(block.map(func(it): return [str(it["item"][1]), float(it["d"])]))
	_figure_title.visible = _group_title.visible  # alone, they stand under the section's own heading
	_fill(_year_rows, blocks)


## The rows of one unit, largest first, each with its bar's length as a share of the
## largest and its change said to the same number of decimals as the others. A row whose
## change is too small to say at that precision is left out, unless it is `keep`.
## The largest change fills its bar unless it is itself slight: less than a tenth of a point,
## or than a thousandth of the largest figure it stands beside, never does (the one row of
## its unit, "+0.01 pts", had a bar as long as any).
func _scaled(rows: Array, keep: Variant = null) -> Array:
	var top := 0.0
	var level := 0.0
	for it in rows:
		top = maxf(top, it["shown"])
		level = maxf(level, it["level"])
	var full := maxf(top, 0.001 if not rows.is_empty() and fmt.is_rate(rows[0]["item"][2]) else level * 0.001)
	var out := []
	for it in rows:
		it["said"] = _change_words(it["item"][2], it["d"], top)
		var nought: bool = it["said"] == "no change"
		if nought:
			# A row kept with nothing to show (the budget balance) has a nought in its
			# column's form, as a column says nothing ("no change" is for running words).
			var unit: Dictionary = fmt.column(it["item"][2], top / maxf(fmt.factor(it["item"][2]), 1e-9))
			it["nought"] = fmt.nought_in(it["item"][2], unit)
		it["fraction"] = 0.0 if nought or full <= 0.0 else it["shown"] / full * signf(it["d"])
		if not nought or is_same(it, keep):
			out.append(it)
	out.sort_custom(func(a, b): return a["shown"] > b["shown"])
	return out


## The unit a row's change is said in: the rows of one unit share a scale. Rates are
## all points; anything else is its unit as shown (a monthly flow shown a year is a yearly one);
## a plain number with no unit (days lost to strikes, the homeless) is a kind of its own.
func _unit_of(entry: Dictionary) -> String:
	if fmt.is_rate(entry):
		return "points"
	var unit := str(entry.get("shown_unit", entry.get("unit", "1")))
	if unit == "1" or entry.has("levels"):
		return "own:" + str(entry.get("name", entry.get("label", "")))
	if fmt.factor(entry) != 1.0:
		var parts := Array(unit.split("/")).map(func(part): return "year" if part == fmt.step_unit else part)
		unit = "/".join(PackedStringArray(parts))
	return unit


## A change as the tables say it: as everywhere (Format.change), but to one number
## of decimals for all the rows of a unit: points to two places ("−0.10 pts" among "−0.24
## pts"), money in the unit of the largest row beside it (`top`, as shown, in minor units:
## "+£0.05bn" under "+£1.51bn").
## In the column's unit as Format.column sets it (this panel had a copy of its own);
## a change too small for the column to show is "no change", and its row is left out.
func _change_words(entry: Dictionary, d: float, top: float) -> String:
	var unit: Dictionary = fmt.column(entry, top / maxf(fmt.factor(entry), 1e-9))
	if unit.is_empty():
		return fmt.change(entry, d)
	return "no change" if fmt.too_small(entry, d, unit) else fmt.change_in(entry, d, unit)


## The tables' rows: a name that opens its popup, a bar, the change. `blocks` are rows as
## _scaled leaves them; a gap parts one block from the next (each has its own scale).
func _fill(grid: GridContainer, blocks: Array) -> void:
	var begun := false
	for block in blocks:
		if begun and not block.is_empty():
			for i in grid.columns:
				grid.add_child(Palette.gap(0, 4))
		for it in block:
			begun = true
			var item: Array = it["item"]
			var name := Palette.button(str(item[1]), "LinkRow")
			name.alignment = HORIZONTAL_ALIGNMENT_LEFT
			# One width for the names in both tables (what it would do, who would
			# cheer), so their bars start from one line; a longer name ("Spending on debt interest to UK
			# holders") takes two lines.
			# 224 at least (group_card.gd NAME_WIDTH) and the column's share of the card's room beyond, so a card made
			# narrow to keep clear of the board's centre (popup.gd) still holds its rows.
			name.custom_minimum_size = Vector2(Palette.em(NAME_COLUMN), 0)  # columns in ems
			name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			Focus.tip(name, str(item[1]))
			var target := str(item[6]) if item.size() > 6 else str(item[2].get("name", ""))
			# A group of voters is named after its own pictogram, as the board draws it.
			if it["kind"] == "group":
				with_pictogram(name, pictogram(self, target))
			name.pressed.connect(func() -> void: follow.emit(target))
			grid.add_child(name)
			var bar := Bar.new()
			bar.custom_minimum_size = Vector2(Palette.em(150), 18)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# No bar beside "no change" (a move too small to show had a sliver of one).
			bar.fraction = it["fraction"]
			# Sage for a change for the better, brick for the worse; ink where the scenario does not
			# say which way is better (a tax's receipts, Bank Rate).
			bar.set_better(str(item[5]) if item.size() > 5 else "")
			grid.add_child(bar)
			var amount := Palette.label(str(it.get("nought", it["said"])))
			amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			amount.custom_minimum_size = Vector2(Palette.em(FIGURE_COLUMN), 0)  # as a group card's figures
			# The figure in its bar's colour (GOOD, BAD or ink; muted with no bar): the
			# verdict was in the bar alone, beside a figure in ink.
			bar.figure = amount
			grid.add_child(amount)


## Where a card finds a board key's pictogram (a group of voters' on the board).
## The screen may set `icon_of` (key -> Texture2D); until it does, the board is found among the
## card's ancestors (main.gd has it as the child "board", whose nodes carry their "icon").
var icon_of: Callable


## `icon_of`, where the card or a card it stands in has it set, is asked first; the
## board found among the ancestors only when no one has set it.
static func pictogram(card: Node, key: String) -> Texture2D:
	if card == null or key == "":
		return null
	var up := card
	while up != null:
		var told: Variant = up.get("icon_of")
		if told is Callable and (told as Callable).is_valid():
			return (told as Callable).call(key)
		up = up.get_parent()
	# Stopgap: the search of the ancestors for the board can go once main.gd sets `icon_of`
	# on every card that shows a group's pictogram (it sets it on a policy's popup now).
	var nodes := _board_nodes(card)
	return nodes[key].get("icon") if nodes.has(key) else null


## The pictogram of the group of voters whose approval is the catalogue entry
## `name` (a row of "why it moved"), or null for anything that is not a group's.
## Stopgap: the group's key is found on the board among the ancestors; this can go to `icon_of`
## too once main.gd sets it with the groups' entry names (as it sets it with board keys).
static func group_pictogram(card: Node, name: String) -> Texture2D:
	var nodes := _board_nodes(card)
	for key in nodes:
		if str(nodes[key].get("kind", "")) == "group" and str(nodes[key].get("name", "")) == name:
			return pictogram(card, key)
	return null


## The board's nodes, found among `card`'s ancestors; {} when it is not on the screen.
## Stopgap until main.gd sets `icon_of` (see pictogram): it can go then.
static func _board_nodes(card: Node) -> Dictionary:
	var up := card.get_parent() if card != null else null
	while up != null:
		var board := up.get_node_or_null("board")
		if board != null and board.get("nodes") is Dictionary:
			return board.get("nodes")
		up = up.get_parent()
	return {}


## A pictogram 16 px across, in ink, before a button's words (nothing without one).
static func with_pictogram(button: Button, picture: Texture2D) -> void:
	if picture == null:
		return
	button.icon = Palette.sized(picture, 16)
	button.expand_icon = false
	button.add_theme_constant_override("h_separation", 8)
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color", "icon_disabled_color"]:
		button.add_theme_color_override(state, Palette.INK)


## What the law does to the groups now, by how far it stands from its 2024 setting:
## `rows` [[group key, label, signed points as a fraction]], strongest first, at most five shown;
## `entry` a group's approval (the unit of the figures). No rows, no section.
func show_groups_now(rows: Array, entry: Dictionary) -> void:
	groups_now = []
	Palette.clear(_now_rows)
	var shown: Array = rows.slice(0, GROUPS_NOW_MOST)
	var top := 0.0
	for r in shown:
		top = maxf(top, absf(float(r[2])))
	var unit: Dictionary = fmt.column(entry, top)
	var items := []
	for r in shown:
		var d := float(r[2])
		if fmt.too_small(entry, d, unit):
			continue
		items.append({"item": [str(r[0]), str(r[1]), entry, "group", 0, "high", str(r[0])], "kind": "group", "d": d,
			"said": fmt.change_in(entry, d, unit), "fraction": d / maxf(top, Format.POINTS_FULL)})
		groups_now.append([str(r[1]), d])
	_now.visible = not items.is_empty()
	_fill(_now_rows, [items])


func _clear_year() -> void:
	Palette.clear(_year_rows)
	Palette.clear(_group_rows)
	_group_title.visible = false
	_figure_title.visible = false


func hide_year() -> void:
	_show_year_part(false)
	_clear_year()
	_year_title.text = "IN A YEAR"


## The first lever's history, with the player's past changes to any of the policy's levers.
func show_history(steps: PackedInt64Array, values: PackedFloat64Array, markers: Array) -> void:
	if _chart_lever == "" or chart == null:
		return
	var entry: Dictionary = _row_of(_chart_lever)["entry"]
	var k: float = fmt.factor(entry)
	for i in values.size():
		values[i] *= k
	chart.entry = entry
	# A setting changes on a day, so its history is drawn as steps (chart.gd).
	chart.series = [{"row": _chart_lever, "label": str(entry.get("label", _chart_lever)), "values": values, "color": Palette.BLUE, "stepped": true}]
	chart.set_data(steps, markers)
	history_changed = not markers.is_empty()
	for v in values:
		if not is_nan(v) and not is_nan(values[0]) and absf(v - values[0]) > 1e-9 * maxf(1.0, absf(values[0])):
			history_changed = true
			break
	_show_year_part(_year.visible)


func chart_lever() -> String:
	return _chart_lever


## For tests: types a value into a lever's input as a player would. The value is in the
## lever's own terms: money in major units a step, rates in percent.
func type_value(name: String, value: float) -> void:
	_row_of(name)
	var entry: Dictionary = _rows[name]["entry"]
	var spin: Field = _rows[name]["spin"]
	if spin == null:
		_typed(name, value)  # a level, by its value
	elif _offset(entry) != 0.0:
		spin.apply((value - _offset(entry)) * _scale(entry))
	elif fmt.is_rate(entry):
		spin.apply(value)
	elif entry.get("money", false):
		spin.apply(value * float(fmt.minor) * _scale(entry))
	else:
		spin.apply(value * _scale(entry))


## For tests: what a lever's field reads.
func field_text(name: String) -> String:
	_row_of(name)
	if not _rows.has(name):
		return ""
	if _rows[name]["spin"] == null:
		for step in _rows[name]["steps"]:
			if step.button_pressed:
				return step.text
		return ""
	return str(_rows[name]["spin"].text)


## The names on a level policy's steps, in order.
func level_names(name: String) -> PackedStringArray:
	_row_of(name)
	var out := PackedStringArray()
	for step in _rows.get(name, {}).get("steps", []):
		out.append(step.text)
	return out


func pending_text(name: String) -> String:
	_row_of(name)
	return str(_rows[name]["pending"].text) if _rows.has(name) else ""


## For the checks: a waiting change's cost and its vote in words, as the pointer
## is told them ("Costs 7.4 political capital, 39.6 of 47.0 left. The Commons would pass it,
## 428 to 222.").
func bill_said(name: String) -> String:
	_row_of(name)
	return (_rows[name]["marks"] as BillMarks).said() if _rows.has(name) else ""
