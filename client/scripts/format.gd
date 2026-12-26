extends RefCounted
## Numbers and dates for people. Values arrive as the engine stores them: money in minor
## units (such as pence), rates as fractions, flows per step. With `per_year` on, flows
## are shown at an annual rate (a month's flow times twelve), which is how published
## accounts and budgets are given.

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August",
	"September", "October", "November", "December"]

var minor := 100
var symbol := ""
var currency := ""
var start_year := 2027
var start_month := 0  # 0 = January
var step_unit := "month"
var steps_per_year := 12
var per_year := false
## The sector whose payments in and out are the Budget's lines.
var government := "government"

const STEPS_PER_YEAR := {"month": 12, "quarter": 4, "year": 1, "week": 52}


func configure(catalogue: Dictionary, play: Dictionary) -> void:
	minor = int(catalogue.get("minor", 100))
	currency = str(catalogue.get("currency", ""))
	symbol = str(play.get("currency_symbol", currency))
	step_unit = str(catalogue.get("step_unit", "month"))
	steps_per_year = int(STEPS_PER_YEAR.get(step_unit, 1))
	var start := str(play.get("start", "2027-01")).split("-")
	if start.size() == 2:
		start_year = int(start[0])
		start_month = clampi(int(start[1]) - 1, 0, 11)
	government = str(play.get("government", "government"))
	# The year whose rates a duty set as a multiple is measured from (2017 in the 2017
	# game, which read "2024 rates").
	rates_year = str(play.get("rates_year", "2024"))


## A payment into the government or out of it named as the money it is, by one rule
## for every line of the Budget: "Income tax receipts", "Spending on public sector pay". Under
## its own name ("Income tax") it read as the tax, and as the policy of that name, in its own
## popup and in a policy's "In a year". A name that already says it is money paid ("Other
## public receipts", "Carbon price paid by firms") stands as it is, as does anything else.
func money_name(entry: Dictionary, label: String) -> String:
	if str(entry.get("kind", "")) != "flow" or label == "":
		return label
	var words := " " + label.to_lower() + " "
	if str(entry.get("to", "")) == government:
		return label if words.contains(" receipts ") or words.contains(" paid ") else label + " receipts"
	if str(entry.get("from", "")) == government:
		if words.contains(" spending "):
			return label
		# The first letter in small, unless the word is all capitals ("VAT", "UK").
		var second := label.substr(1, 1)
		var first := label.left(1).to_lower() if second != "" and second == second.to_lower() else label.left(1)
		return "Spending on " + first + label.substr(1)
	return label


## "Revenue" or "Spending" for a payment into or out of the government, as the
## Budget's own sections say; "" for anything else.
func money_side(entry: Dictionary) -> String:
	if str(entry.get("kind", "")) != "flow":
		return ""
	if str(entry.get("to", "")) == government:
		return "Revenue"
	if str(entry.get("from", "")) == government:
		return "Spending"
	return ""


## The month a step covers: step 0 is the start month.
func month_name(step: int, short := false) -> String:
	var index := start_month + step
	var name: String = MONTHS[posmod(index, 12)]
	if short:
		name = name.substr(0, 3)
	return "%s %d" % [name, start_year + floori(index / 12.0)]


static func grouped(value: float, decimals := 0) -> String:
	var negative := value < 0.0
	var text := String.num(absf(value), decimals)
	if decimals > 0 and not text.contains("."):
		text += "." + "0".repeat(decimals)
	elif decimals > 0:
		var have := text.length() - text.find(".") - 1
		text += "0".repeat(maxi(0, decimals - have))
	var whole := text.get_slice(".", 0)
	var rest := text.substr(whole.length())
	var out := ""
	for i in whole.length():
		if i > 0 and (whole.length() - i) % 3 == 0:
			out += ","
		out += whole[i]
	# A figure that rounds to nought never carries a minus.
	return (MINUS if negative and not is_nought(text) else "") + out + rest


## True when a number as written has no digit but nought ("0", "0.00", "£0").
static func is_nought(text: String) -> bool:
	for ch in text:
		if ch in "123456789":
			return false
	return true


## How many figures a large number is given to, as a statistics office prints one: "202,000",
## "3.98m", "49.4bn".
const FIGURES := 3
## The units a large number is said in, the largest first.
const LARGE := [[1e12, "tn"], [1e9, "bn"], [1e6, "m"]]


## `size` rounded to `figures` figures from a thousand up; a smaller one as it is.
static func rounded(size: float, figures := FIGURES) -> float:
	if absf(size) < 1000.0:
		return size
	return snappedf(size, pow(10.0, maxi(0, str(int(absf(size))).length() - figures)))


## The one form of a large number, of people, of things or of pounds, wherever a statistic or a
## setting is shown: FIGURES figures, in millions, billions or trillions from a million up ("3.98m",
## "11.0m", "566m"), in grouped digits below ("202,000", "4,570"), and in full below a thousand.
static func compact(amount: float, figures := FIGURES) -> String:
	var near := rounded(amount, figures)
	for unit in LARGE:
		if absf(near) >= float(unit[0]):
			return grouped(near / float(unit[0]), _large_places(near / float(unit[0]), figures)) + str(unit[1])
	if absf(near) >= 1000.0 or is_equal_approx(near, roundf(near)):
		return grouped(roundf(near))
	return grouped(near, plain_places(absf(near)))


## The decimals that give `size`, in its unit, `figures` figures: two below ten, one below a
## hundred, none from there ("3.98", "49.4", "566").
static func _large_places(size: float, figures := FIGURES) -> int:
	return maxi(0, figures - str(int(absf(size))).length())


## A sum given in billions of pounds, whole ("£39bn").
static func billions(bn: float) -> String:
	return "£%dbn" % roundi(bn) if roundi(bn) != 0 else "£0"


## An amount of money in its short form, in whole pounds below a million ("£1,330"); `pence` keeps
## them for the price of one thing ("£9.90 an item": see keeps_pence). `exact` is for a setting: a
## threshold or a rate for one person is the sum the law names ("£12,570"), not a rounded one.
static func money_compact(amount: float, pence := false, exact := false, figures := FIGURES) -> String:
	var size := absf(amount)
	if pence and size < 1e6 and not is_equal_approx(amount, roundf(amount)):
		return grouped(amount, 2)
	return grouped(roundf(amount)) if exact and size < 1e6 else compact(roundf(amount), figures)


## True for a setting the player can change (the catalogue's levers), not a statistic.
static func is_setting(entry: Dictionary) -> bool:
	return str(entry.get("kind", "")) == "lever"


## True for money priced in pence: a duty given in pence ("52.95p a litre",
## `show_as` "pence"), or the price of one thing the scenario names (`per` "an item", "a
## journey": "£9.90 an item"). An amount for a year ("£5,000 a year") is in whole pounds.
static func keeps_pence(entry: Dictionary) -> bool:
	if str(entry.get("show_as", "")) == "pence":
		return true
	var per := str(entry.get("per", ""))
	return per != "" and not per.ends_with("year")


## When something comes, so many months from now: "this month", "next month", "in 3 months".
static func months_ahead(months: int) -> String:
	return "this month" if months < 1 else ("next month" if months == 1 else "in %d months" % months)


## One form for a number of things, whole ("643 seats", "202,000 people", "1.25bn").
static func count_text(n: float) -> String:
	return compact(roundf(n))


## Units that are measured rather than counted one by one: a figure in one of them
## is not rounded to a whole, and in a short form ("462.2m") carries its unit ("462.2m tonnes").
const MEASURES := ["tonne", "kilogram", "kg", "gram", "litre", "metre", "kilometre", "km", "mile",
	"hour", "minute", "day", "week", "month", "quarter", "year", "watt", "kwh", "mwh", "gwh", "twh"]


## The first part of an entry's unit ("tonne" of "tonne/month").
static func _top_unit(entry: Dictionary) -> String:
	return str(entry.get("unit", "1")).split("/")[0]


## True for a number of things counted (people, homes, incidents, deaths, or a figure
## the scenario says is a count): whole (count_text).
func counted(entry: Dictionary) -> bool:
	if str(entry.get("show_as", "")) == "count":
		return true
	if entry.has("levels") or entry.has("show_as") or is_money(entry) or is_rate(entry) or is_plain(entry):
		return false
	var top := _top_unit(entry)
	return top != "" and top != "1" and top != currency and not MEASURES.has(top.to_lower())


## Whether a plain number counts things that come whole (people, homes, bags), by the first word
## of what it is measured in: its change is whole too ("+584 students a year").
const THINGS := ["people", "households", "students", "days", "bags", "homes"]


static func of_things(entry: Dictionary) -> bool:
	return is_plain(entry) and THINGS.has(str(entry.get("measure", "")).get_slice(" ", 0))


## The unit a measured figure carries after a short form ("tonnes"), or "".
func measure_noun(entry: Dictionary) -> String:
	if is_money(entry) or is_rate(entry) or entry.has("show_as") or entry.has("levels"):
		return ""
	var top := _top_unit(entry)
	return top + ("s" if not top.ends_with("s") else "") if MEASURES.has(top.to_lower()) else ""


## The symbol and the amount: "£12.4bn", but "Cr 12.4bn" for a symbol ending in a letter.
func with_symbol(amount_text: String) -> String:
	if symbol == "":
		return amount_text
	var last := symbol.unicode_at(symbol.length() - 1)
	var letter := (last >= 65 and last <= 90) or (last >= 97 and last <= 122)
	return symbol + (" " if letter else "") + amount_text


# A true minus sign, joined to what follows so a line never breaks between them.
const MINUS := "\u2212\u2060"


## Words as a screen reader is given them: without the word joiner that keeps a
## minus on its figure's line (U+2060), which a reader may spell out or stop at.
static func spoken(words: String) -> String:
	return words.replace("\u2060", "")


## A change as a screen reader says it: "+0.07 pts" is "up 0.07 points", "−£1.2bn"
## "down £1.2bn", a nought ("£0.00bn", "0.00 pts") or "no change" is "no change".
static func spoken_change(said: String) -> String:
	said = spoken(said.strip_edges())
	if said == "" or said == "no change" or is_nought(said):
		return "no change"
	var up := not said.begins_with("\u2212") and not said.begins_with("-")
	var size := said.trim_prefix("+").trim_prefix("\u2212").trim_prefix("-")
	if size.ends_with(" pts"):
		size = size.trim_suffix(" pts") + " points"
	return ("up " if up else "down ") + size


func money(minor_units: float, pence := false, exact := false, figures := FIGURES) -> String:
	var amount := minor_units / float(minor)
	var size := money_compact(absf(amount), pence, exact, figures)
	return (MINUS if amount < 0.0 and not is_nought(size) else "") + with_symbol(size)


## True when a unit is an amount per step, such as GBP/month.
func is_flow(unit: String) -> bool:
	var parts := unit.split("/")
	for i in range(1, parts.size()):
		if parts[i] == step_unit:
			return true
	return false


## What a stored value is multiplied by for display: twelve for a monthly flow shown a
## year, otherwise one. `shown` picks the unit of totals, as in value().
func factor(entry: Dictionary, shown := true) -> float:
	if not per_year or is_rate(entry):
		return 1.0
	var unit: String = entry.get("shown_unit" if shown else "unit", "1")
	return float(steps_per_year) if is_flow(unit) else 1.0


static func percent(fraction: float, decimals := 1) -> String:
	# Its places kept (grouped): String.num dropped the second ("3.4%" for "3.40%").
	var text := grouped(absf(fraction) * 100.0, decimals)
	# A true minus sign, as money has ("Growth -0.4%" had a hyphen).
	return (MINUS if fraction < 0.0 and not is_nought(text) else "") + text + "%"


## A change of a fraction, as a per cent, always signed: "+1.2%", "−0.4%" (Parliament's
## issues since the election, a share's change in a breakdown, a household's income on a year
## before). One too small to show at `decimals` places is its nought, unsigned ("0.0%"), as
## percent() has it; a caller that says nothing for it asks is_nought().
static func percent_change(fraction: float, decimals := 1) -> String:
	var text := percent(fraction, decimals)
	return text if fraction < 0.0 or is_nought(text) else "+" + text


## A signed number with no unit, to `places` places: steps along a stance ("+1.5"), a
## pull on a vote ("−0.31"), the ends of a scale ("+3"), a change in seats ("+139", "−203"; whole
## seats are a count, count_text). Nought is unsigned, in the same form ("0", "0.0"): in a column
## it is shown muted (docs/DESIGN.md, rule 8).
static func signed(v: float, places := 0) -> String:
	var text := grouped(v, places)
	return text if v < 0.0 or is_nought(text) else "+" + text


## A vote's count, ayes first, in its one form: "324–326" (an en dash), wherever it is
## said: a policy's card, Add policy, the report's line for a bill, a tooltip, the checks (the
## card said "324–326" and the report "324 to 326"). Focus.plain gives a reader "324 to 326".
static func vote(ayes: int, noes: int) -> String:
	return "%d–%d" % [ayes, noes]


## A shortfall of political capital, in its one form wherever it is said, on a card,
## in Add policy, on the top bar and the centre: "9.5 short".
static func short(lack: float) -> String:
	return "%.1f short" % lack


## An amount of political capital in words: "8.6 political capital".
static func capital(amount: float) -> String:
	return "%.1f political capital" % amount


## A fraction as a whole per cent, unsigned: "35%".
static func whole_percent(fraction: float) -> String:
	return "%d%%" % roundi(fraction * 100.0)


## Describes the part of a unit that is not the currency: " a month", " per household".
func unit_words(unit: String) -> String:
	var parts := unit.split("/")
	var words := PackedStringArray()
	var top := parts[0]
	if top == "person":
		words.append("people")
	elif top != "1" and top != currency:
		words.append(top + ("s" if not top.ends_with("s") else ""))
	for i in range(1, parts.size()):
		var bottom := parts[i]
		if per_year and bottom == step_unit:
			words.append("a year")
		elif bottom == "month" or bottom == "year" or bottom == "quarter":
			words.append("a " + bottom)
		else:
			words.append("per " + bottom)
	return "" if words.is_empty() else " " + " ".join(words)


## True for an amount of money: a `money` value, or a real whose unit is the currency (an
## average income, say), which the engine also holds in minor units.
func is_money(entry: Dictionary) -> bool:
	if entry.get("money", false):
		return true
	return currency != "" and entry.get("type", "") == "real" and str(entry.get("unit", "")).split("/")[0] == currency


## True for a dimensionless real, which reads best as a percentage. Not for one
## the scenario says reads otherwise (an age, a count, a multiple of 2024's rates).
## Nor for a plain number (is_plain).
static func is_rate(entry: Dictionary) -> bool:
	return entry.get("type", "") == "real" and str(entry.get("unit", "")) == "1" and not entry.has("show_as") \
		and not entry.has("levels") and not entry.get("plain", false)


## A value the model gives in no unit ("1") that is a number of its own and neither a
## rate nor a share: an index or a score (business confidence 39, productivity 100, congestion 62
## hours, air pollution 7.5 micrograms). As a rate it read "3900.0%", and its month's move "+101.5
## pts", as percentage points of a share gone wrong. The model says which (its `plain`
## key, passed by the bridge as the entry's "plain"). Levers are
## never plain: the scale they are set on stays as it is.
static func is_plain(entry: Dictionary) -> bool:
	return entry.get("plain", false)


## The places a plain number is given to, so a reading of a hundred is not "100.00".
## To three figures that mean something: two places below ten ("1.03", "7.50"), one
## from ten to a thousand (business confidence "39.0", "100.0"), none from a thousand. An index
## near one kept one place from one (alcohol use "0.98" became "1.0", and "Price level 1.0" hid a
## rise of three per cent).
static func plain_places(size: float) -> int:
	return 0 if size >= 999.95 else (1 if size >= 9.995 else 2)


## The places of a plain number's change `d`. Beside its figure `v` (a headline and its
## move, the board's figure under a node), the figure's places ("39.0 +1.5", "1.03 +0.03"), and
## one more where those would say "0.0" of a move the next place shows (as points_places gives a
## change of points under one its second place). On its own (the report's "Most affected", a column
## of causes), as points are: one place from one, two below ("+1.5", "+0.66"); none from a
## thousand.
static func plain_change_places(d: float, v: Variant = null) -> int:
	var size := absf(d)
	if v == null:
		return 0 if size >= 999.95 else points_places(size)
	var places := plain_places(absf(float(v)))
	if size > 0.0 and is_nought(grouped(size, places)):
		places += 1
	return places


## A change in points of a rate or a share, one rule for every screen: to one place from
## a point up ("+28.0 pts", "−3.4 pts"), to two below it ("−0.07 pts"), where the second place is
## all there is to the move. The top bar and the centre said "+28.04 pts" where Parliament said
## "+28.0 pts". `points` is the size in points, unsigned.
static func points_places(points: float) -> int:
	return 1 if absf(points) >= 0.995 else 2


## The year of those rates, from [play] `rates_year` (2024 unless the scenario says).
var rates_year := "2024"


## The words for a multiple at nought: "2017 rates" in the 2017 game.
func at_base() -> String:
	return "%s rates" % rates_year
## A bar of approval in points (a group's card, a policy's "Most affected now") is full at the
## largest figure beside it, and never at less than a tenth of a point (as "In a year" has it): a
## lone "+0.02 pts" has a sliver.
const POINTS_FULL := 0.001


## How a value the scenario describes reads ([play.web] `levels`, `unit` as
## `show_as`, `per`): a level by its name, "18 years", "2030", "2024 rates" or "+20%" of 2024's
## rates, "52.95p", a plain count; "" when the entry has no such description.
func described(entry: Dictionary, v: Variant) -> String:
	if v == null or typeof(v) == TYPE_BOOL:
		return ""
	var f := float(v)
	var levels: Array = entry.get("levels", [])
	if not levels.is_empty():
		return str(levels[clampi(int(roundf(f - float(entry.get("min", 0.0)))), 0, levels.size() - 1)])
	var text := ""
	match str(entry.get("show_as", "")):
		"years":
			var whole := typeof(v) == TYPE_INT
			text = age(f) if is_setting(entry) else ("%d" % int(roundf(f)) if whole else grouped(f, 1)) + " years"
		"year":
			text = "%d" % int(roundf(f))
		"multiple":
			var d := roundf((f - 1.0) * 100.0)
			# Nought is the 2024 rates by name ("as now" was wrong once a change was in force).
			text = at_base() if d == 0.0 else ("+" if d > 0.0 else MINUS) + "%d%%" % int(absf(d))
		"pence":
			text = grouped(f, 2) + "p"
		"count":
			text = count_text(f)  # one form for a count
		_:
			return ""
	return text + _per_words(entry, text)


## An age in years and whole months, as a law gives it: "66 years", "65 years 4 months", "4 months".
static func age(years: float) -> String:
	var months := int(roundf(years * 12.0))
	var parts := PackedStringArray()
	if months >= 12:
		parts.append(number_of(months / 12, "year"))
	if months % 12 > 0 or months == 0:
		parts.append(number_of(months % 12, "month"))
	return " ".join(parts)


## "1 month", "4 months".
static func number_of(n: int, thing: String) -> String:
	return "%d %s%s" % [n, thing, "" if n == 1 else "s"]


## A value with its unit, as the entry describes it. `shown` uses the total's unit.
## `scaled` means `v` has already been multiplied by factor(). `figures` is how many figures a large
## number has, where three would say two settings alike (figures_apart).
func value(entry: Dictionary, v: Variant, shown := true, with_unit := true, scaled := false, figures := FIGURES) -> String:
	if v == null:
		return "–"
	var unit: String = entry.get("shown_unit" if shown else "unit", "1")
	var text := described(entry, v)
	if text != "":
		return text
	if typeof(v) != TYPE_BOOL and not scaled:
		var k := factor(entry, shown)
		if k != 1.0:
			v = v * int(k) if typeof(v) == TYPE_INT else float(v) * k
	if typeof(v) == TYPE_BOOL:
		text = "yes" if v else "no"
	elif is_money(entry):
		text = money(float(v), keeps_pence(entry), is_setting(entry), figures)
	elif is_rate(entry):
		# The places the scenario asks for (Bank Rate "0.25%", where "0.3%" was shown), and
		# with its unit, what the share is of ("37.1% of GDP", "15.1% of adults").
		var rate := percent(float(v), int(entry.get("places", 1)))
		return rate + (_per_words(entry, rate) if with_unit else "")
	elif typeof(v) == TYPE_INT:
		text = compact(float(v), figures)
	else:
		var f := float(v)
		# A measure in a short form carries its unit ("462m tonnes": "478m" on the board could be
		# read as money or metres).
		var noun := measure_noun(entry)
		if counted(entry):
			text = compact(roundf(f), figures)
		elif is_plain(entry):
			text = grouped(f, plain_places(absf(f))) if absf(f) < 1000.0 else compact(f)  # "39.0", not "39.00"
			# What the model says it is measured in stands where a figure's unit words
			# stand ("now 62.0 hours"); a figure on its own, a column or an axis has none, as a
			# figure in any other unit has none there ("62.0" over "Hours a driver loses...").
			var measure := str(entry.get("measure", ""))
			if with_unit and measure != "" and str(entry.get("per", "")) == "":
				return text + " " + measure
		elif noun != "" and absf(f) >= 1e6:
			return compact(f) + (unit_words(unit) if with_unit else " " + noun)
		else:
			text = grouped(f, 2) if absf(f) < 1000.0 else compact(f)
	# An amount the scenario says is for something reads "£2,500 a car".
	if str(entry.get("per", "")) != "":
		return text + _per_words(entry, text)
	return text + (unit_words(unit) if with_unit else "")


## The figures it takes to tell two values of an entry apart, FIGURES or a few more: a setting of
## £152bn moved by £0.3bn reads "£152.3bn" beside "now £152.0bn", not the same figure twice.
func figures_apart(entry: Dictionary, a: Variant, b: Variant) -> int:
	var figures := FIGURES
	while figures < 6 and value(entry, a, false, false, false, figures) == value(entry, b, false, false, false, figures):
		figures += 1
	return figures


## A value as value() writes it, in two: its figure ("9.00", "−£56.2bn", "1.69bn") and the
## words of its unit ("micrograms a cubic metre", "a year"), "" where it has none.
static func apart(text: String) -> PackedStringArray:
	var at := 0
	while at < text.length() and not text[at] in "0123456789":
		at += 1
	at = text.find(" ", at)
	return PackedStringArray([text, ""]) if at < 0 else PackedStringArray([text.left(at), text.substr(at + 1)])


## The scenario's words after a figure, with the space before them; none before a
## per cent sign ("19.6% net balance"). One month is "1 month" (the board said "1 months" to exit day).
static func _per_words(entry: Dictionary, text: String) -> String:
	var per := str(entry.get("per", ""))
	if per == "":
		return ""
	if text == "1" and per == "months":
		per = "month"
	return per if per.begins_with("%") else " " + per


## What a setting's field is in, for the caption by its name: "£ a year", "£ a tonne", "% of
## national income", "officers"; "" for one its own figure tells whole (a plain rate, an age, a
## level, a multiple of a year's rates).
func setting_unit(entry: Dictionary) -> String:
	var as_shown := str(entry.get("show_as", ""))
	if entry.has("levels") or as_shown in ["multiple", "years", "year"]:
		return ""
	var per := str(entry.get("per", ""))
	if as_shown == "pence":
		return ("pence " + per).strip_edges()
	var money := is_money(entry)
	if per != "" and not per.begins_with("for "):  # "for the eldest child": the setting's name says it
		return (symbol + " " if money else "% " if is_rate(entry) else "") + per + (_prices_of(entry) if money else "")
	var parts := str(entry.get("unit", "1")).split("/")
	if money and (parts.has("year") or (per_year and parts.has(step_unit))):
		return symbol + " a year" + _prices_of(entry)
	if not money or parts.size() < 2:
		return ""
	return symbol + " a " + (step_unit if parts.has(step_unit) else parts[parts.size() - 1])


## The year whose prices an amount is set in, where the model's words for it name one: ", 2017 prices". A
## health budget still "£157bn a year" in 2025 read as frozen while the Budget's lines grew.
func _prices_of(entry: Dictionary) -> String:
	var found := _prices.search(str(entry.get("doc", "")))
	return ", %s prices" % found.get_string(1) if found != null else ""


var _prices := RegEx.create_from_string("\\bin (20[0-9]{2}) prices\\b")


## A change, always signed. `beside` is the figure it is shown beside, where it is
## shown with one (a plain number's change then keeps the figure's places: plain_change_places).
func change(entry: Dictionary, delta: Variant, beside: Variant = null) -> String:
	if delta == null:
		return "–"
	var d := float(delta) * factor(entry)
	var size := ""
	var as_shown := str(entry.get("show_as", ""))
	# The scenario's units; the words after the number never count as digits.
	var words := ""
	if entry.has("levels"):
		size = "%d" % int(roundf(absf(d)))
		words = " step" if roundf(absf(d)) == 1.0 else " steps"
	elif as_shown == "years" and is_setting(entry):
		size = age(absf(d))
	elif as_shown == "years":
		size = grouped(absf(d), 2)
		words = " years"
	elif as_shown == "year":
		size = "%d" % int(roundf(absf(d)))
		words = " year" if roundf(absf(d)) == 1.0 else " years"
	elif as_shown == "multiple":
		size = String.num(absf(d) * 100.0, 0) + "%"
		words = " of %s's rates" % rates_year
	elif as_shown == "pence":
		size = grouped(absf(d), 2) + "p"
	elif as_shown == "count":
		size = count_text(absf(d))
	elif is_money(entry):
		size = with_symbol(money_compact(absf(d) / float(minor), keeps_pence(entry), is_setting(entry)))
	elif is_rate(entry):
		# One rule for points (points_places), the places kept ("0.10", not "0.1").
		size = grouped(absf(d) * 100.0, points_places(absf(d) * 100.0)) + " pts"
	elif is_plain(entry) and absf(d) < 1000.0:
		# A plain number's move has no "pts". Its places, plain_change_places.
		var figure: Variant = null if beside == null or typeof(beside) == TYPE_BOOL else float(beside) * factor(entry)
		size = count_text(absf(d)) if of_things(entry) else grouped(absf(d), plain_change_places(d, figure))
		# And what the model says it is measured in, as the board gives the
		# figure ("+0.17 hours", "−0.43 points"); a move with no unit was read as a share.
		var measure := str(entry.get("measure", ""))
		if measure != "" and str(entry.get("per", "")) == "":
			words = " " + measure
	elif typeof(delta) == TYPE_INT or counted(entry):
		size = count_text(absf(d))  # a count's change is whole, as the count
	elif is_plain(entry):
		size = compact(absf(d))
		if str(entry.get("per", "")) == "" and str(entry.get("measure", "")) != "":
			words = " " + str(entry["measure"])
	elif measure_noun(entry) != "" and absf(d) >= 1.0:  # a smaller move too ("−822,506 tonnes")
		size = compact(absf(d)) + " " + measure_noun(entry)  # "−1.02m tonnes"
	else:
		size = grouped(absf(d), 3) if absf(d) < 1000.0 else compact(absf(d))
	# A change too small to show at the figure's precision is no change, never
	# "+0.00 pts" or a negative nought.
	if is_nought(size):
		return "no change"
	return ("+" if d > 0.0 else MINUS) + size + words


## One unit down a column of figures. Each row of a column took its own ("+£2.51bn"
## over "+£974m" over "−£321,463": the smallest looked the largest), and of two changes in
## points one had a place fewer ("−0.2 pts" beside "−0.23 pts"). This is the unit the largest
## figure of a column sets (`biggest`, as stored), for change_in() and amount_in(): {} for a
## figure that needs none (a number of people, an age), which reads as it did.
func column(entry: Dictionary, biggest: float, shown := true) -> Dictionary:
	if entry.has("levels") or entry.has("show_as"):
		return {}
	if is_rate(entry):
		# The places points_places gives the largest change of the column.
		return {"per": 0.01, "suffix": " pts", "decimals": points_places(absf(biggest) * 100.0)}
	if not is_money(entry):
		return {}
	var top := absf(biggest) * factor(entry, shown) / float(minor)
	var large := _large_unit(top)
	if not large.is_empty():
		return large
	# Whole pounds below a million, unless priced in pence (keeps_pence).
	return {"per": 1.0, "suffix": "", "decimals": 2 if top < 1e4 and keeps_pence(entry) else 0}


## The large unit of a column whose largest figure is `top`, with its places: the largest to FIGURES
## figures, and in billions and trillions never fewer than one place, since the smaller figures under it
## need it ("£740.3bn" over "£0.8bn"). {} below a million.
static func _large_unit(top: float) -> Dictionary:
	var near := rounded(top)
	for unit in LARGE:
		if near >= float(unit[0]):
			return {"per": float(unit[0]), "suffix": str(unit[1]), "decimals": maxi(1 if float(unit[0]) >= 1e9 else 0, _large_places(near / float(unit[0])))}
	return {}


## The unit a headline figure is shown in (value() of `v`), for its change beside it:
## "353m ▼ −0.6m", not "▼ −562,000"; "−£145bn ▲ +£3.3bn"; a rate's change in points to
## two places, as the tables under it ("−0.20 pts"). {} for a figure in words of its own (a
## level, an age, a year), whose change reads as change() has it.
func figure_unit(entry: Dictionary, v: Variant, shown := true) -> Dictionary:
	if v == null or typeof(v) == TYPE_BOOL or entry.has("levels") or entry.has("show_as"):
		return {}
	if is_rate(entry) or is_money(entry):
		return column(entry, float(v), shown)
	var f := absf(float(v) * factor(entry, shown))
	var large := _large_unit(f)
	if large.is_empty():
		var places := plain_places(f) if is_plain(entry) else (0 if typeof(v) == TYPE_INT or counted(entry) or f >= 1000.0 else 2)
		return {"per": 1.0, "suffix": "", "decimals": places}
	# A measure's short form carries its unit ("−0.8m tonnes").
	var noun := measure_noun(entry)
	if noun != "":
		large["suffix"] = str(large["suffix"]) + " " + noun
	return large


## The change `d` of a headline figure `v`, in the figure's unit (figure_unit); one
## too small to show there is in the unit its own size takes ("£2.91tn ▲ +£2.3bn", where
## "+£0.00tn" would hide a move the chart under it shows); "no change" when even that is nought.
## And one under a tenth of the figure's unit is said in the unit below ("£3.32tn ▲
## +£12.4bn", where "+£0.01tn" rounded a move of £12bn away): in the change's own unit, to one
## place for billions and trillions. A rate's change is in points by its own size (points_places).
func figure_change(entry: Dictionary, v: Variant, d: float, shown := true) -> String:
	var unit := figure_unit(entry, v, shown)
	if is_rate(entry):
		unit = column(entry, d, shown)
	elif is_plain(entry) and not unit.is_empty() and float(unit["per"]) == 1.0:
		# In the figure's places, or one more where those would hide the move.
		var k := factor(entry, shown)
		unit = {"per": 1.0, "suffix": "", "decimals": plain_change_places(d * k, float(v) * k)}
	elif not unit.is_empty() and float(unit["per"]) > 1.0 and absf(d) * factor(entry, shown) / (float(minor) if is_money(entry) else 1.0) < 0.1 * float(unit["per"]):
		var below := figure_unit(entry, d, shown)
		if not below.is_empty() and float(below["per"]) < float(unit["per"]):
			unit = below
			if float(unit["per"]) >= 1e9:
				unit["decimals"] = 1
	if float(unit.get("per", 0.0)) == 1e6:
		unit["decimals"] = maxi(1, int(unit["decimals"]))  # "−0.8m" beside "566m"
	if too_small(entry, d, unit, shown):
		unit = figure_unit(entry, d, shown)
	return "no change" if too_small(entry, d, unit, shown) else change_in(entry, d, unit, shown)


## Nothing, as a change of the headline figure `v` would be said: a nought in the
## figure's own form ("0.00 pts", "£0.00bn", "0"), for a column or a head where a month moved
## nothing ("no change" is for running words). Shown muted by its caller.
func nought(entry: Dictionary, v: Variant, shown := true) -> String:
	if is_rate(entry):
		return grouped(0.0, points_places(0.0)) + " pts"
	if entry.has("levels"):
		return "0 steps"
	match str(entry.get("show_as", "")):
		"years":
			return "0.00 years"
		"year":
			return "0 years"
		"multiple":
			return "0%"
		"pence":
			return "0.00p"
		"count":
			return "0"
	var unit := figure_unit(entry, v, shown)
	return nought_in(entry, unit) if not unit.is_empty() else "0"


## A nought in a column's unit (column()): "£0.00bn", "0.00 pts", "£0".
func nought_in(entry: Dictionary, unit: Dictionary) -> String:
	if unit.is_empty():
		return nought(entry, null)
	return _in_column(entry, 0.0, unit)


## The size of a figure in a column's unit, unsigned: "£0.97bn", "0.20 pts".
func _in_column(entry: Dictionary, size: float, unit: Dictionary) -> String:
	var text := grouped(rounded(size) if float(unit["per"]) == 1.0 else size / float(unit["per"]), int(unit["decimals"])) + str(unit["suffix"])
	return with_symbol(text) if is_money(entry) else text


## A change in its column's unit (see column()), always signed: "+£0.97bn" under "+£2.51bn".
## One too small for the column to show is "<£0.01bn", and none at all "no change".
## A plain number's too (figure_unit), which is neither money nor a rate.
func change_in(entry: Dictionary, delta: Variant, unit: Dictionary, shown := true) -> String:
	if delta == null or unit.is_empty():
		return change(entry, delta)
	var d := float(delta) * factor(entry, shown) / (float(minor) if is_money(entry) else 1.0)
	if d == 0.0:
		return "no change"
	if is_money(entry) and float(unit["per"]) == 1e6 and absf(d) >= 1e9:
		unit = column(entry, float(delta), shown)  # a column in millions still says a billion as one
	var size := _in_column(entry, absf(d), unit)
	if is_nought(size):
		return "<" + _smallest(entry, unit)
	return ("+" if d > 0.0 else MINUS) + size


## True for a change that its column cannot show: none, or one under its last place.
func too_small(entry: Dictionary, delta: Variant, unit: Dictionary, shown := true) -> bool:
	var text := change_in(entry, delta, unit, shown)
	return text == "no change" or text.begins_with("<") or text == "–"


## An amount of money in its column's unit: "£0.8bn" under "£201.3bn", and "<£0.1bn" for one the column
## is too coarse to show. Anything else, and a column in whole pounds, reads as value() has it.
func amount_in(entry: Dictionary, v: Variant, unit: Dictionary, shown := true) -> String:
	if v == null or unit.is_empty() or not is_money(entry) or float(unit["per"]) == 1.0:
		return value(entry, v, shown, false)
	var amount := float(v) * factor(entry, shown) / float(minor)
	var size := _in_column(entry, absf(amount), unit)
	if is_nought(size) and roundf(amount) != 0.0:
		return "<" + _smallest(entry, unit)
	return (MINUS if amount < 0.0 and not is_nought(size) else "") + size


## The smallest amount a column's unit can show: "£0.1bn".
func _smallest(entry: Dictionary, unit: Dictionary) -> String:
	return _in_column(entry, float(unit["per"]) * pow(10.0, -int(unit["decimals"])), unit)
