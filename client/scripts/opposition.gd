extends RefCounted
## Stage S39: the opposition. The largest party that does not govern has a leader with a name, and
## always runs a campaign on one subject, which moves your approval by how that subject's statistic
## stands. The model holds all of it (models/uk/opposition, a mod the scenario's [play.opposition]
## adds). This file reads it, and draws the leader on the Parliament sheet and the campaign's
## figures on its card.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")

## The pennant of a campaign is the situation `opposition_<subject>`.
const PREFIX := "opposition_"
## The words before the leader's name, and over it.
const TITLE := "Leader of the Opposition"


## The opposition as the model has it after the last month, or {} when the game has none or your
## party does not govern: {party (its place in the list of parties), party_label, leader, share (in the
## polls), campaign: {} or {key, situation, label, now,
## base, moved, months_left, row (the value's row)}}.
static func read(game: Object, catalogue: Dictionary, intention: String) -> Dictionary:
	var party: Variant = game.latest("opposition_party")
	if party == null or game.latest("opposition_any") != true or game.latest("player_governs") == false:
		return {}
	var dims := {}
	for d in catalogue.get("dims", []):
		dims[str(d["name"])] = d
	var at := int(party)
	var leaders: Array = dims.get("opposition_leader", {}).get("labels", [])
	var blocs: Array = dims.get("bloc", {}).get("labels", [])
	var shares: PackedFloat64Array = game.cells(intention).get("values", PackedFloat64Array()) if intention != "" else PackedFloat64Array()
	var out := {"party": at, "party_label": str(blocs[at]) if at < blocs.size() else "", "leader": str(leaders[at]) if at < leaders.size() else "",
		"share": shares[at] if at < shares.size() else NAN, "campaign": {}}
	var subject := int(game.latest("opposition_subject_new") if game.latest("opposition_subject_new") != null else 0)
	var topics: Dictionary = dims.get("opposition_topic", {})
	var keys: Array = topics.get("members", [])
	if subject >= 1 and subject <= keys.size():
		var key := str(keys[subject - 1]).trim_prefix("on_")
		var number := func(row: String) -> float:
			var v: Variant = game.latest(row)
			return float(v) if v != null else NAN
		out["campaign"] = {"key": key, "situation": PREFIX + key, "label": str(topics.get("labels", [])[subject - 1]),
			"row": "opposition_value_" + key, "now": number.call("opposition_value_" + key), "base": number.call("opposition_base_" + key),
			"worse": number.call("opposition_worse_" + key), "moved": number.call("opposition_shown_moved"),
			"months_left": int(number.call("opposition_months_left"))}
	return out


## Whether a situation is an opposition campaign's pennant.
static func is_campaign(name: String, entries: Dictionary) -> bool:
	return name.begins_with(PREFIX) and str(entries.get(name, {}).get("situation", "")) != ""


## The leader's line, as a question's sheet names its minister: "[b]Edward Hale[/b], Leader of the
## Opposition · Centre-right", and with `campaign` the campaign's subject after it when one runs.
static func named(data: Dictionary, campaign := false) -> String:
	if data.is_empty() or str(data["leader"]) == "":
		return ""
	var said := "[b]%s[/b], %s · %s" % [str(data["leader"]), TITLE, str(data["party_label"])]
	if campaign and not (data["campaign"] as Dictionary).is_empty():
		said += " · Campaign: " + str(data["campaign"]["label"])
	return said


## Stage S39 pass 2: a question's lead as the model words it, and for the leader's attack the
## subject of the campaign after "your record" ("attacks your record on unemployment"), taken from
## the campaign's own words ("The opposition campaigns on unemployment"). As it is without one.
const ATTACK := "opposition_challenge"
const CAMPAIGNS_ON := "The opposition campaigns on "
const RECORD := "attacks your record"


static func lead(name: String, doc: String, data: Dictionary, entries: Dictionary) -> String:
	if name != ATTACK or data.is_empty() or (data["campaign"] as Dictionary).is_empty() or not doc.contains(RECORD):
		return doc
	var said := str(entries.get(str(data["campaign"]["situation"]), {}).get("doc", ""))
	if not said.begins_with(CAMPAIGNS_ON):
		return doc
	return doc.replace(RECORD, RECORD + " on " + said.trim_prefix(CAMPAIGNS_ON))


## The campaign's card: under its head, the leader, then the statistic at the election and in
## `month` (the last month played), and the approval the campaign has moved so far, as tiles.
## `value` formats the statistic.
static func card_section(data: Dictionary, colour: Color, value: Callable, month: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "opposition"
	box.add_theme_constant_override("separation", 12)
	box.add_child(Block.leader_line(data, colour))
	var c: Dictionary = data["campaign"]
	var tiles := HBoxContainer.new()
	tiles.name = "figures"
	tiles.add_theme_constant_override("separation", 32)
	box.add_child(tiles)
	var worse := float(c["worse"])
	tiles.add_child(Block.tile("at_election", "At the election", str(value.call(float(c["base"])))))
	tiles.add_child(Block.tile("now", month, str(value.call(float(c["now"]))), "nothing" if absf(worse) < 0.05 else ("bad" if worse > 0.0 else "good")))
	var moved := float(c["moved"])
	tiles.add_child(Block.tile("moved", "Approval so far", Block.points(moved), "nothing" if absf(moved) < 0.05 else ("good" if moved > 0.0 else "bad")))
	return box


## Stage S39: the Leader of the Opposition on the Parliament sheet, under your party's block: the
## name and party, the party's share in the polls, and the campaign it runs (a link to its card).
## What the campaign costs is the causes of approval's row, so it is not said twice here.
class Block extends VBoxContainer:
	signal campaign_pressed(situation: String, origin: Rect2)

	var data := {}

	## The points a campaign has moved, as the causes of approval write them: "−0.8 pts" (stage S39
	## pass 2: one decimal, as that row has).
	static func points(moved: float) -> String:
		return Format.signed(moved if absf(moved) >= 0.05 else 0.0, 1) + " pts"


	## A heading over a figure, the figure flush under it (docs/DESIGN.md, rule 18).
	static func tile(key: String, heading: String, words: String, tone := "") -> VBoxContainer:
		var box := VBoxContainer.new()
		box.name = key
		box.add_theme_constant_override("separation", 0)
		box.add_child(Palette.column_head(heading))
		var figure := Label.new()
		figure.name = "figure"
		figure.text = words
		figure.add_theme_font_override("font", Palette.display(500))
		Palette.set_type(figure, "verdict")
		if tone == "":
			figure.add_theme_color_override("font_color", Palette.INK)
		else:
			Palette.verdict(figure, tone)
			var room: StyleBox = figure.get_theme_stylebox("normal").duplicate()
			room.content_margin_left = 0.0
			figure.add_theme_stylebox_override("normal", room)
			figure.set_meta("mark_hangs", true)
		box.add_child(figure)
		return box


	## The leader: the party's colour, the name, the party, and its share in the polls.
	static func leader_line(data: Dictionary, colour: Color) -> HBoxContainer:
		var line := HBoxContainer.new()
		line.name = "leader"
		line.add_theme_constant_override("separation", 8)
		var dot := ColorRect.new()
		dot.color = colour
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(dot)
		var who := Label.new()
		who.name = "name"
		who.text = str(data["leader"])
		who.add_theme_font_override("font", Palette.text(600))
		who.add_theme_color_override("font_color", Palette.INK)
		line.add_child(who)
		var party := Label.new()
		party.name = "party"
		party.text = str(data["party_label"])
		party.theme_type_variation = "Muted"
		line.add_child(party)
		return line

	func _init() -> void:
		name = "opposition"
		add_theme_constant_override("separation", 4)
		visible = false

	func show_opposition(given: Dictionary, colour: Color) -> void:
		data = given
		visible = not given.is_empty()
		for child in get_children():
			remove_child(child)
			child.queue_free()
		if not visible:
			return
		add_child(Palette.caps(TITLE))
		var row := HBoxContainer.new()
		row.name = "row"
		row.add_theme_constant_override("separation", 32)
		add_child(row)
		var who := VBoxContainer.new()
		who.add_theme_constant_override("separation", 0)
		who.add_child(Palette.column_head("Leader"))
		who.add_child(leader_line(given, colour))
		row.add_child(who)
		var share := float(given["share"])
		if not is_nan(share):
			row.add_child(tile("poll", "In the polls", Format.percent(share)))
		var c: Dictionary = given["campaign"]
		if not c.is_empty():
			var campaign := VBoxContainer.new()
			campaign.name = "campaign"
			campaign.add_theme_constant_override("separation", 0)
			campaign.add_child(Palette.column_head("Campaign"))
			var link := Button.new()
			link.name = "campaign_link"
			link.text = str(c["label"])
			link.theme_type_variation = "Link"
			Palette.set_type(link, "body")
			var situation := str(c["situation"])
			link.pressed.connect(func() -> void: campaign_pressed.emit(situation, link.get_global_rect()))
			campaign.add_child(link)
			row.add_child(campaign)

