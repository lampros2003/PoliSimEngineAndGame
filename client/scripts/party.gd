extends RefCounted
## Stage S36: the party's base. Each party has base groups and a place on each stance; your own
## party's standing with you (0 to 100) moves with your base's approval and with how far your laws
## stand from its places. The model measures all of it (models/uk/party, a mod the scenario's
## [play.party] adds): the rebels each bill brings in the Commons, what the base adds to or takes
## from the political capital, and the months before a leadership challenge. This file reads it
## and draws the party's block on the Parliament sheet.

const Palette := preload("res://scripts/palette.gd")
const Focus := preload("res://scripts/focus.gd")
const Format := preload("res://scripts/format.gd")
const Cabinet := preload("res://scripts/cabinet.gd")

## The question a challenge puts (the mod's dilemma).
const QUESTION := "party_challenge"


## The party as the model has it after the last month, or {} when the game has none:
## {standing, was, line, warning, months_left, odds (of losing a vote next month), faced (the odds
## a vote this month had), funds, policy, resign_cost, relief: [base, vote, buy], buy_capital,
## player (the bloc's place from 0), base: [{key, label, approval, change}], bases: {bloc place:
## [group labels]}, base_keys: {bloc place: [group keys]}, places: {stance row: [each bloc's
## place]}, away: {stance row: further than 2024}, out, causes: [[row, name]] (what moves standing,
## cause by cause), month_most (the most it moves in a month before an answer)}.
static func read(game: Object, catalogue: Dictionary) -> Dictionary:
	var now: Variant = game.latest("party_standing_new")
	if now == null:
		return {}
	var number := func(row: String, otherwise: float) -> float:
		var v: Variant = game.latest(row)
		return float(v) if v != null else otherwise
	var was: Variant = game.previous("party_standing_new")
	var members := {}
	for d in catalogue.get("dims", []):
		members[str(d["name"])] = d
	var group_keys: Array = members.get("group", {}).get("members", [])
	var approval: Dictionary = game.cells("group_approval")
	var labels: PackedStringArray = approval.get("labels", PackedStringArray())
	var shares: PackedFloat64Array = approval.get("values", PackedFloat64Array())
	var change: PackedFloat64Array = game.cells("party_group_change").get("values", PackedFloat64Array())
	var masks: PackedFloat64Array = game.cells("party_bases").get("values", PackedFloat64Array())
	var player := int(number.call("party_player", 0.0))
	var base := []
	var bases := {}
	var base_keys := {}
	for i in mini(masks.size(), mini(group_keys.size(), labels.size())):
		var mask := int(masks[i])
		for b in 16:
			if mask & (1 << b) == 0:
				continue
			if not bases.has(b):
				bases[b] = []
				base_keys[b] = []
			(bases[b] as Array).append(labels[i])
			(base_keys[b] as Array).append(str(group_keys[i]))
		if mask & (1 << player) != 0:
			base.append({"key": str(group_keys[i]), "label": labels[i], "approval": shares[i] if i < shares.size() else 0.0,
				"change": change[i] if i < change.size() else 0.0})
	var places := {}
	var away := {}
	var stance_keys: Array = members.get("party_stance", {}).get("members", [])
	var stance_labels: Array = members.get("party_stance", {}).get("labels", [])
	# Stage S36: what moves standing, cause by cause, as the model adds it up each month: the
	# answer to a challenge, each base group, each stance, the poll, the drift and resignations.
	var causes := [["party_part_relief", "Leadership challenge"]]
	# Stage S38: the answers to the questions of models/uk/events, where the game has them.
	if game.latest("events_party_now") != null:
		causes.append(["events_party_now", "Your decisions"])
	for b in base:
		causes.append(["party_part_base_" + str(b["key"]), "Core constituency: " + str(b["label"])])
	for i in stance_keys.size():
		causes.append(["party_part_laws_" + str(stance_keys[i]), "Your laws: " + str(stance_labels[i] if i < stance_labels.size() else stance_keys[i])])
	causes += [["party_part_poll", "Your poll rating"], ["party_part_level", "Drift to the party's level"], ["party_part_resigned", "Ministers resigned"]]
	var further: PackedFloat64Array = game.cells("party_away").get("values", PackedFloat64Array())
	for i in stance_keys.size():
		var key := str(stance_keys[i])
		places["stance_" + key] = game.cells("party_place_" + key).get("values", PackedFloat64Array())
		away["stance_" + key] = further[i] if i < further.size() else 0.0
	return {"standing": float(now), "was": float(was) if was != null else float(now),
		"line": number.call("party_shown_line", 30.0), "warning": int(number.call("party_shown_warning", 3.0)),
		"months_left": int(number.call("party_months_left", 0.0)), "odds": number.call("party_challenge_odds", 0.0), "faced": number.call("party_odds_now", 0.0),
		"funds": number.call("party_funds", 0.0), "policy": number.call("party_policy", 0.0),
		"resign_cost": number.call("party_shown_resign_cost", 0.0),
		"relief": [number.call("party_shown_pay_relief", 0.0), number.call("party_shown_vote_relief", 0.0), number.call("party_shown_buy_relief", 0.0)],
		"buy_capital": number.call("party_shown_buy_capital", 0.0), "player": player, "base": base, "bases": bases, "base_keys": base_keys,
		"places": places, "away": away, "out": game.latest("party_out") == true, "causes": causes,
		"month_most": number.call("party_shown_month_most", 15.0)}


## The warning's words: "Leadership challenge in 3 months", "Leadership challenge next month".
static func warning(party: Dictionary) -> String:
	return Block.warning(party)


## The chance of losing a vote on your leadership, as a whole percent: "35%".
static func odds(party: Dictionary) -> String:
	return "%d%%" % roundi(float(party.get("odds", 0.0)) * 100.0)


## The party's block on the Parliament sheet, under the government's figures, in two parts that
## wrap with the text: its standing on the cabinet's gauge (the figure,
## last month's move, and "→ 42" while changes wait), the months to a challenge while it is below
## the line, and the base groups with their approval and its change since the start (each opens
## its group's card).
class Block extends HFlowContainer:
	signal group_pressed(key: String, origin: Rect2)

	var party := {}
	var next := -1.0

	static func warning(data: Dictionary) -> String:
		var months := int(data.get("months_left", 0))
		if months <= 0:
			return ""
		return "Leadership challenge " + ("next month" if months <= 1 else "in %d months" % months)

	func _init() -> void:
		name = "party"
		add_theme_constant_override("h_separation", 32)
		add_theme_constant_override("v_separation", 8)
		visible = false

	func show_party(data: Dictionary, coming: float, colour: Color) -> void:
		party = data
		next = coming
		visible = not data.is_empty()
		for child in get_children():
			remove_child(child)
			child.queue_free()
		if not visible:
			return
		var standing := VBoxContainer.new()
		standing.name = "standing"
		standing.add_theme_constant_override("separation", 4)
		add_child(standing)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var dot := ColorRect.new()
		dot.color = colour
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(dot)
		head.add_child(Palette.caps("Your party"))
		standing.add_child(head)
		var meter := Cabinet.Words.meter(float(data["standing"]), float(data["was"]), float(data["line"]), coming, "Party")
		# Stage S37: "Last month" and "Next" over their figures, as on the Cabinet sheet.
		var moves := meter.find_child("moved", false, false) != null
		var ahead := meter.find_child("next", false, false) != null
		if moves or ahead:
			standing.add_child(Cabinet.Words.meter_head("", moves, ahead))
		standing.add_child(meter)
		Focus.tip(meter, "Party %d · challenge below %d" % [floori(float(data["standing"])), roundi(float(data["line"]))])
		meter.mouse_filter = Control.MOUSE_FILTER_PASS
		var words := warning(data)
		if words != "":
			var warn := Label.new()
			warn.name = "warning"
			warn.text = words
			Palette.set_type(warn, "caption")
			Palette.verdict(warn, "bad")
			standing.add_child(warn)
		var grid := GridContainer.new()
		grid.name = "base"
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 0)
		for heading in ["Core constituency", "Approval", "Since start"]:
			var said := Palette.column_head(heading)
			Palette.set_type(said, "caption")
			if heading != "Core constituency":
				said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(said)
		for g in data["base"]:
			var button := Button.new()
			button.name = "base_" + str(g["key"])
			button.text = str(g["label"])
			button.theme_type_variation = "LinkRow"
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var key := "group:" + str(g["key"])
			button.pressed.connect(func() -> void: group_pressed.emit(key, button.get_global_rect()))
			grid.add_child(button)
			var share := Label.new()
			share.text = Format.percent(float(g["approval"]))
			share.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			share.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			Palette.set_type(share, "caption")
			grid.add_child(share)
			var moved := Label.new()
			var d := float(g["change"])
			# Stage S40: points of approval carry "pts", as every other change of approval does.
			moved.text = (Format.signed(d, 1) if absf(d) >= 0.05 else "0.0") + " pts"
			moved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			moved.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			Palette.set_type(moved, "caption")
			Palette.verdict(moved, "nothing" if absf(d) < 0.05 else ("good" if d > 0.0 else "bad"))
			Focus.tip(moved, "%s: approval %s since the start" % [str(g["label"]), moved.text.trim_suffix(" pts") + " points"])
			moved.mouse_filter = Control.MOUSE_FILTER_PASS
			grid.add_child(moved)
		add_child(grid)
