extends "res://tests/check.gd"
## Stage S13.2: the board, through the interface (models/uk/scenarios/2025.toml). The UK
## board is built from [play.web]: ten areas, 24 policies (stage S13.6: at least, as many as
## the table places) holding every lever the player
## has but Scotland's own income tax, 24 indicators; no two nodes, and no label shown at
## rest, nor four situation flags, overlap at 1366x768, 1920x1080 or 2560x1440; every node opens the right popup (the
## centre, Parliament); a basic rate typed in Income tax's popup waits with its cost in
## political capital; pointing at a policy shows its links; the Budget's lines open their
## popups. Then models/mini, which has no [play.web], gets an automatic board. Stage S13.4:
## the 18 interest groups round the centre in their five families, each family together;
## a label at rest for most nodes, none touching another node, label or flag at the three
## sizes; a group opens a group popup; models/mini's board has an empty middle. Stage S13.6:
## every node labelled at rest at 1920x1080 and 2560x1440, at least 95% at 1366x768; no
## hover link passes under the centre medallion. Stage S13.5: exact counts from [play.web]:
## the policies in force on the board, those not in force kept off it and counted on their
## areas' introduce nodes (stage S15.1: none; the Add policy sheet), the indicators, and the
## groups in their families as the scenario gives them (the estimated
## groups' "Ways of life" last); every lever is on the board or available to introduce; at
## least 90% of nodes labelled at 1366x768. Stage S14.1: the board is the screen: the 23
## groups are arcs of one ring, in family order, none running into the next or too short for
## its pictogram, at the three sizes; every policy and indicator labelled at rest at all three
## (the groups only where they fit); nothing in the ring; a drag and a wheel move no node; an
## indicator's colour follows its `better`. Stage S14.4: the group ring a circle, its names
## all at rest or none; no label on the rim's names. Stage S19: every name belongs visibly to
## its own node at 1366x768, 1440x900 and 1920x1080 (see `label_faults`): beside it, and no other
## node as near; or, moved away, joined to it by a leader line; clear of every other node and
## name; never stacked with another node's name so that the two read as one name of two lines;
## and a leader the exception, for no more than one name in five. Stage S20: the statistics of
## the largest size show their figures under their names, as their popups' headlines say them,
## inside the names' boxes, at the three sizes; a month changes them and moves no node; a
## policy brought in (each in turn, at the three sizes) moves no more than MOVED_MOST other
## nodes by more than MOVED_PX, every name still with its own node; and the United Kingdom
## without a [play.web] gets an automatic board whose names keep the same rule at 1440x900
## (stage S23: dog_licence.toml, no [play] at all; early_election.toml, which this used, now
## takes the 2025 board).
## Stage S21: every area's whole name on the rim at every size (`_rim_wrong`: on one line or
## two, 12 px or more, on the board and clear of every node); with flags on the largest
## statistics no name stands under a flag; mini's automatic board names no area of its own on
## the rim and heads no statistic "Policy".

## Stage S19: the sizes at which every name must belong visibly to its own node.
const LABEL_SIZES := [Vector2(1366, 768), Vector2(1440, 900), Vector2(1920, 1080)]
## Stage S20: a policy brought in moves no more than this many other nodes by more than this
## many pixels.
const MOVED_MOST := 5
const MOVED_PX := 3.0


func _initialize() -> void:
	await _open_game()
	main.advance(1)
	await _settle()
	if main.failed:
		return _fail("the game did not start")
	var board = main.board
	var want_areas: int = main.play["web"]["areas"].size()  # stage S15.1: as the scenario has it
	# Stage S15.3: every pictogram the scenario names exists in client/icons.
	var missing_icons := []
	var icons_named := []
	for area in main.play["web"]["areas"]:
		icons_named.append(area.get("icon", ""))
		for list in [area.get("policies", []), area.get("indicators", [])]:
			for item in list:
				icons_named.append(item.get("icon", ""))
	for g in main.play["web"].get("groups", []):
		icons_named.append(g.get("icon", ""))
	for icon in icons_named:
		if str(icon) != "" and not ResourceLoader.exists("res://icons/%s.svg" % icon):
			missing_icons.append(icon)
	if not missing_icons.is_empty():
		return _fail("pictograms named but missing: %s" % [missing_icons])
	if not board.authored or board.areas.size() != want_areas:
		return _fail("the board has %d areas (authored: %s)" % [board.areas.size(), board.authored])
	var policies: int = board.keys_of("policy").size()
	var indicators: int = board.keys_of("indicator").size()
	# Stage S13.5: exactly what [play.web] places: a policy with `off` whose lever stands
	# there is not in force, off the board (stage S15.1: offered by the Add policy sheet; the
	# board has no introduce nodes).
	var want_policies := 0
	var want_available := 0
	var want_indicators := 0
	for area in main.play["web"]["areas"]:
		var spare := 0
		for p in area.get("policies", []):
			if Array(p.get("levers", [])).any(func(l): return main.entries.has(str(l)) and main.entries[str(l)].get("player", true)):
				var lever := str(p["levers"][0])
				var stored: float = float(p.get("off", 0.0)) * (main.fmt.minor if main.entries[lever].get("money", false) else 1)
				if p.has("off") and absf(float(main.game.latest(lever)) - stored) < 1e-6:
					spare += 1
				else:
					want_policies += 1
		for i in area.get("indicators", []):
			if main.rows.has(str(i.get("row", "")).trim_prefix("-")):
				want_indicators += 1
		want_available += spare
		if main.available_policies(str(area["name"])).size() != spare:
			return _fail("%s: %d policies not in force, %d offered" % [area["name"], spare, main.available_policies(str(area["name"])).size()])
	var kinds := {}
	for key in board.order:
		kinds[board.nodes[key]["kind"]] = true
	if policies != want_policies or board.available.size() != want_available or indicators != want_indicators or want_available < 1 			or not kinds.keys().all(func(k): return k in ["centre", "group", "indicator", "policy"]):
		return _fail("the board has %d policies in force, %d available and %d indicators (kinds %s); [play.web] %d, %d and %d" % [
			policies, board.available.size(), indicators, kinds.keys(), want_policies, want_available, want_indicators])
	# Stage S15.1: the groups and their families as the scenario gives them, in its order, each
	# family together.
	var families := []
	for key in board.keys_of("group"):
		var family := str(board.nodes[key]["family"])
		if families.is_empty() or families[-1] != family:
			families.append(family)
	var want_groups := []
	var want_families := []
	for g in main.play["web"].get("groups", []):
		if main.rows.has(str(g.get("row", ""))):
			want_groups.append("group:" + str(g.get("key", g["row"])))
			if not want_families.has(str(g.get("family", ""))):
				want_families.append(str(g.get("family", "")))
	if Array(board.keys_of("group")) != want_groups or families != want_families:
		return _fail("the groups: %s in families %s; the scenario %s in %s" % [board.keys_of("group"), families, want_groups, want_families])
	var on_board: PackedStringArray = main.board_levers()
	for key in board.available:
		on_board.append_array(board.available[key]["levers"])
	for name in main.entries:
		var entry: Dictionary = main.entries[name]
		if entry["kind"] != "lever" or not entry.get("player", true):
			continue
		var scottish := str(entry.get("group", "")) == "Scottish income tax"
		if on_board.has(name) == scottish:
			return _fail("%s is %s the board" % [name, "on" if scottish else "neither on nor available to"])
	# Stage S57: what a policy moves off the board (`shelf`) is among the rows its card may list.
	for item in main.play["web"].get("shelf", []):
		var row := str(item["row"])
		for key in board.keys_of("policy"):
			if not board.nodes[key].get("moves", PackedStringArray()).has(row):
				continue
			main.open_node(key)
			await process_frame
			if not main._year_rows().any(func(r): return r[0] == row):
				return _fail("%s is not among the rows of %s's card" % [row, key])
			main.close_popup()
	var own_size: Vector2 = board.size
	var rested := []
	for view in [Vector2(1366, 768), Vector2(1920, 1080), Vector2(2560, 1440)]:
		board.size = view - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
		board.layout()
		var found: PackedStringArray = board.overlaps()
		if not found.is_empty():
			return _fail("at %dx%d: %s" % [view.x, view.y, ", ".join(found)])
		var rim_wrong := _rim_wrong(board)
		if rim_wrong != "":
			return _fail("at %dx%d %s" % [view.x, view.y, rim_wrong])
		var labelled := 0
		var labels := 0
		var groups_labelled := 0
		for key in board.order:
			var kind: String = board.nodes[key]["kind"]
			if kind == "group":
				groups_labelled += 1 if board.nodes[key]["rest"] else 0
			elif kind == "policy":
				# Stage S50: a policy is named at rest only where it matters now (web.gd named_at_rest).
				if board.nodes[key]["rest"] and not board.named_at_rest(key):
					return _fail("at %dx%d %s is named at rest, and nothing about it matters now" % [view.x, view.y, key])
			elif kind != "centre":
				labels += 1
				labelled += 1 if board.nodes[key]["rest"] else 0
		# Stage S14.4: the groups' ring is a circle; its names all at rest or none.
		if not is_equal_approx(board._group_ring.rx, board._group_ring.ry):
			return _fail("at %dx%d the group ring is not a circle" % [view.x, view.y])
		if groups_labelled != 0 and groups_labelled != board.keys_of("group").size():
			return _fail("at %dx%d %d of the groups are labelled at rest" % [view.x, view.y, groups_labelled])
		if labelled != labels:
			var missing := Array(board.order).filter(func(k): return board.nodes[k]["kind"] == "indicator" and not board.nodes[k]["rest"])
			return _fail("at %dx%d only %d of %d nodes are labelled at rest: not %s" % [view.x, view.y, labelled, labels, missing])
		rested.append("%d of %d and %d groups at %dx%d" % [labelled, labels, groups_labelled, view.x, view.y])
	# Stage S19: every name with its own node, at the sizes people play at; a leader is the
	# exception (no more than one name in five is on one).
	# Stage S27: the effects table, so that the links are measured and wear their tones and tags.
	var waited := Time.get_ticks_msec()
	while main.effects_running or board.effects.is_empty():
		await process_frame
		if Time.get_ticks_msec() - waited > 150000:
			return _fail("the effects table never arrived")
	var standing_said = _standing_lines(board)
	if standing_said is bool:
		return
	var named_at := []
	var lit_said := []
	for view in LABEL_SIZES:
		board.size = view - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
		board.layout()
		var wrong: Dictionary = label_faults(board)
		if not wrong.is_empty():
			return _fail("at %dx%d %d names do not belong visibly to their own nodes: %s" % [view.x, view.y, wrong.size(), "; ".join(fault_lines(wrong))])
		var names := 0
		var led := 0
		for key in board.order:
			if board.nodes[key]["kind"] in ["policy", "indicator"]:
				names += 1
				led += 1 if (board.nodes[key].get("leader", PackedVector2Array()) as PackedVector2Array).size() == 2 else 0
		if led * 5 > names:
			return _fail("at %dx%d %d of %d names are on leaders" % [view.x, view.y, led, names])
		named_at.append("%dx%d (%d on leaders)" % [view.x, view.y, led])
		# Stage S24: no two discs' hit circles (each disc and the 4 px round it that node_at takes)
		# over one another, so each target is whole (WCAG 2.5.8; 1440x900 set Fuel duty's and
		# Transport's 4 px over each other).
		var crowded := _hits_crowded(board)
		if crowded != "":
			return _fail("at %dx%d %s" % [view.x, view.y, crowded])
		# Stage S20: the largest statistics show their figures, in their names' boxes.
		var figures_wrong := _figures_wrong(board)
		if figures_wrong != "":
			return _fail("at %dx%d %s" % [view.x, view.y, figures_wrong])
		var rim_then := _rim_wrong(board)
		if rim_then != "":
			return _fail("at %dx%d %s" % [view.x, view.y, rim_then])
		# Stage S27: what stands round a lit node is readable (S27.1, findings 10 and 12).
		var lit_wrong := _lit_wrong(board)
		if lit_wrong != "":
			return _fail("at %dx%d %s" % [view.x, view.y, lit_wrong])
		lit_said.append("%dx%d %s" % [view.x, view.y, _lit_said])
	# Stage S20: the figures follow the month, and the board is not laid out again for it: no
	# node moves, and only a name whose figure outgrew its room may.
	board.size = Vector2(1440, 900) - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
	board.layout()
	var was := {}
	for key in board.order:
		was[key] = [board.nodes[key]["pos"], board.nodes[key]["label_rect"], board.figure_of(key)]
	main.advance(1)
	await _settle()
	var figures_then := _figures_wrong(board)
	if figures_then != "":
		return _fail("after a month: %s" % figures_then)
	var figures_moved := 0
	var names_moved := 0
	for key in was:
		if board.nodes[key]["pos"] != was[key][0]:
			return _fail("%s moved when a month ran" % key)
		if board.nodes[key]["label_rect"] != was[key][1]:
			names_moved += 1
		if board.figure_of(key) != was[key][2]:
			figures_moved += 1
	if figures_moved == 0:
		return _fail("no figure on the board changed when a month ran")
	# Stage S21: a situation's flag on a node is never under a name (one over Debt to GDP's figure
	# overprinted it): with every statistic of the largest size flagged, two flags on the first,
	# each name at rest stands clear of every flag and still with its own node.
	var flags_were: Dictionary = board.node_flags
	var flagged := {}
	for key in board.keys_of("indicator"):
		if board.nodes[key].get("figured", false):
			flagged[key] = ["bad", "good"] if flagged.is_empty() else ["bad"]
	board.node_flags = flagged
	var under_flag := []
	for key in board.order:
		var n: Dictionary = board.nodes[key]
		if n["kind"] == "centre" or not n.get("rest", false):
			continue
		for f in flagged:
			for i in (flagged[f] as Array).size():
				if (n["label_rect"] as Rect2).intersects(board.flag_box(board.nodes[f], i)):
					under_flag.append("%s under a flag of %s" % [key, f])
	var flag_faults: Dictionary = label_faults(board)
	board.node_flags = flags_were
	if not under_flag.is_empty() or not flag_faults.is_empty():
		return _fail("with flags on the largest statistics at 1440x900: %s %s" % [", ".join(under_flag), "; ".join(fault_lines(flag_faults))])
	# Stage S20: a policy brought in (its bill put to the Commons, so on the board as a ghost)
	# leaves every other node where it was, or moves no more than MOVED_MOST of them by more
	# than MOVED_PX, with every name still with its own node; each policy that can be brought
	# in, one at a time, at the three sizes.
	var moved_most := 0
	var renamed_most := 0
	var brought := 0
	var pending_now: Dictionary = main.game.pending()
	var lever_of := func(l: String) -> Variant: return main.game.latest(l)
	for view in LABEL_SIZES:
		board.size = view - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
		for key in board.available.keys():
			board.layout()
			var at := {}
			for k in board.order:
				at[k] = [board.nodes[k]["pos"], (board.nodes[k]["label_rect"] as Rect2).get_center()]
			var lever: String = board.available[key]["levers"][0]
			var pending: Dictionary = pending_now.duplicate()
			pending[lever] = float(board.available[key]["off_stored"]) + 1.0
			board.refresh(main.latest_value, main.previous_value, lever_of, main._start_of, pending)
			if not board.nodes.has(key) or not board.nodes[key].get("ghost", false):
				return _fail("%s put to the Commons is not on the board" % key)
			var moved := []
			var renamed := 0
			for k in at:
				if board.nodes.has(k) and (board.nodes[k]["pos"] as Vector2).distance_to(at[k][0]) > MOVED_PX:
					moved.append(k)
				if board.nodes.has(k) and (board.nodes[k]["label_rect"] as Rect2).get_center().distance_to(at[k][1]) > MOVED_PX:
					renamed += 1
			var wrong: Dictionary = label_faults(board)
			var found: PackedStringArray = board.overlaps()
			if not wrong.is_empty() or not found.is_empty():
				return _fail("at %dx%d with %s brought in: %s %s" % [view.x, view.y, key, "; ".join(fault_lines(wrong)), ", ".join(found)])
			if moved.size() > MOVED_MOST:
				return _fail("at %dx%d bringing in %s moved %d other nodes: %s" % [view.x, view.y, key, moved.size(), moved])
			moved_most = maxi(moved_most, moved.size())
			renamed_most = maxi(renamed_most, renamed)
			brought += 1
			board.refresh(main.latest_value, main.previous_value, lever_of, main._start_of, pending_now)
	board.size = Vector2(1440, 900) - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
	board.layout()
	var kept_place := "a month ran with %d figures changed, no node moved and %d names placed again; %d policies brought in one at a time at three sizes, moving at most %d other nodes and %d names" % [
		figures_moved, names_moved, brought, moved_most, renamed_most]
	# Stage S15.1: a ring of thirty groups (the scenario's, its last family grown) still fits at
	# 1366x768: every arc long enough for its pictogram, the families in order, the names all
	# at rest or none, nothing overlapping.
	var real: Array = Array(board.keys_of("group"))
	var extra := []
	var i := 0
	while real.size() + extra.size() < 30:
		var copy: Dictionary = board.nodes[real[i % real.size()]].duplicate()
		copy["key"] = "group:extra_%d" % i
		copy["family"] = board.nodes[real[-1]]["family"]  # the last family grows
		board.nodes[copy["key"]] = copy
		extra.append(copy["key"])
		i += 1
	board._order_nodes()
	board.size = Vector2(1366, 768) - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
	board.layout()
	var crowded: PackedStringArray = board.overlaps()
	var named := Array(board.keys_of("group")).filter(func(k): return board.nodes[k]["rest"]).size()
	for k in extra:
		board.nodes.erase(k)
	board._order_nodes()
	if not crowded.is_empty() or (named != 0 and named != 30):
		return _fail("a ring of 30 groups in 7 families at 1366x768: %s; %d named at rest" % [", ".join(crowded), named])
	board.size = own_size
	board.layout()
	# The board cannot be moved: a drag across it and the wheel leave every node where it was.
	var before := {}
	for key in board.order:
		before[key] = board.nodes[key]["pos"]
	var at: Vector2 = board.size / 2.0 + Vector2(300, 200)
	for e in [_button(at, true), _motion(at + Vector2(80, 40)), _motion(at + Vector2(200, 90)), _button(at + Vector2(200, 90), false)]:
		board._gui_input(e)
	for wheel in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		var e := InputEventMouseButton.new()
		e.button_index = wheel
		e.pressed = true
		e.position = at
		board._gui_input(e)
	await process_frame
	for key in board.order:
		if board.nodes[key]["pos"] != before[key]:
			return _fail("%s moved under a drag or the wheel" % key)
	# Colours: an indicator's state is green for a good thing, red for a bad one, blue for the rest
	# (drawn so where a scenario has `rings = "kind"`).
	for key in board.keys_of("indicator"):
		var want: String = {"high": "better", "low": "worse"}.get(str(board.nodes[key]["better"]), "steady")
		if str(board.nodes[key].get("state", "")) != want:
			return _fail("%s (better %s) is %s" % [key, board.nodes[key]["better"], board.nodes[key].get("state")])
		# Stage S32: plain rings by default (the scenario names none): every ring whole, in one ink.
		if not board.rings_plain or board.ring_broken(str(board.nodes[key].get("state", "")), board.rings_plain):
			return _fail("%s's ring is not plain (plain %s)" % [key, board.rings_plain])
	main.close_popup()
	for key in board.order:
		var kind: String = board.nodes[key]["kind"]
		main.open_node(key)
		await process_frame
		var want: String = {"policy": "policy", "indicator": "indicator", "group": "group", "centre": ""}[kind]
		if main.popup_kind() != want or (kind == "centre" and main.overlay_open() != "parliament"):
			return _fail("%s opened %s" % [key, main.popup_kind() if main.popup_kind() != "" else main.overlay_open()])
		main.close_popup()
		main.close_overlay()
	main.type_lever("basic_rate", 21.0)
	await _settle()
	# Stage S19: the cost is a figure beside the capital's coin; bill_said has it in words.
	if not main.policy_card().bill_said("basic_rate").contains("Costs ") or not main.game.pending().has("basic_rate"):
		return _fail("the change does not wait with its cost: %s / %s" % [main.policy_card().pending_text("basic_rate"), main.policy_card().bill_said("basic_rate")])
	main.close_popup()
	await _settle()
	main.hover("policy:income_tax")
	if board.linked("policy:income_tax").is_empty() or board._links.is_empty():
		return _fail("pointing at Income tax shows no links")
	var centre: Dictionary = board.nodes["centre"]
	for key in board.keys_of("policy") + board.keys_of("indicator") + board.keys_of("group"):
		main.hover(key)
		for link in board._links:
			for p in link["points"]:
				if (p as Vector2).distance_to(centre["pos"]) < centre["r"]:
					return _fail("a link of %s passes under the centre" % key)
	# Stage S42: the drawn marks and the links, at the smallest and the largest size people play at.
	var marks_said := []
	for view in [LABEL_SIZES[0], LABEL_SIZES[2]]:
		board.size = view - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
		board.layout()
		var marks := _marks_wrong(board)
		if marks.begins_with("!"):
			return _fail("at %dx%d %s" % [view.x, view.y, marks.substr(1)])
		marks_said.append("%dx%d %s" % [view.x, view.y, marks])
	board.size = Vector2(1440, 900) - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
	board.layout()
	main.hover("indicator:budget_balance")
	if board.linked("indicator:budget_balance").is_empty():
		return _fail("pointing at the budget balance shows nothing that moves it")
	main.hover("")
	main.open_overlay("budget")
	await _settle()
	var line: Dictionary = main.budget._lines[0]
	line["button"].pressed.emit()
	await process_frame
	if main.popup_kind() != "indicator" or main.indicator_card().name_shown != line["name"]:
		return _fail("the budget's first line did not open its popup")
	main.close_popup()
	main.close_overlay()
	# A model without [play.web]: an automatic board from the levers' groups and the headline.
	board.size = Vector2(1440, 900 - main.BAR_HEIGHT)  # a window's board (none without a display)
	main.start(main.find_file("models/mini/scenarios/island.toml"))
	await _settle()
	if board.authored or board.keys_of("policy").size() != 2 or board.keys_of("indicator").is_empty() or not board.overlaps().is_empty() 			or not board.keys_of("group").is_empty():
		return _fail("mini's automatic board: %d policies, %d indicators, %s" % [board.keys_of("policy").size(), board.keys_of("indicator").size(), board.overlaps()])
	# Stage S21: what an automatic board makes itself is named for what it is: its levers have
	# no group, so their area has no name on the rim (once "POLICY"); a statistic belongs to no
	# area, so its popup is headed by its kind ("Statistic", "Account"), never "Policy".
	var rim_named: Array = board.areas.filter(func(a): return not (a.get("rim_lines", PackedStringArray()) as PackedStringArray).is_empty())
	if not rim_named.is_empty() or not board._rim.is_empty():
		return _fail("mini's automatic board names its own area on the rim: %s" % [rim_named.map(func(a): return a["rim_lines"])])
	for key in board.keys_of("indicator"):
		if str(board.nodes[key]["area"]) != "":
			return _fail("%s on mini's automatic board stands in the area %s" % [key, board.nodes[key]["area"]])
	main.open_node(board.keys_of("indicator")[0])
	await process_frame
	var headed: Array = main.indicator_card().find_children("*", "Label", true, false).filter(func(l): return (l as Label).text == "POLICY")
	main.close_popup()
	if not headed.is_empty():
		return _fail("a statistic on mini's automatic board is headed POLICY")
	# Stage S20: the United Kingdom without its [play.web] gets an automatic board whose names
	# keep the designed board's rule at 1440x900. Stage S23: on dog_licence.toml (the example
	# mod's test, with no [play]): early_election.toml takes the 2025 board now.
	board.size = Vector2(1440, 900) - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
	main.start(main.find_file("models/uk/scenarios/dog_licence.toml"))
	await _settle()
	board.size = Vector2(1440, 900) - Vector2(0, main.BAR_HEIGHT + main.STRIP_HEIGHT)
	board.layout()
	var auto_wrong: Dictionary = label_faults(board)
	var auto_found: PackedStringArray = board.overlaps()
	if board.authored or not auto_wrong.is_empty() or not auto_found.is_empty():
		return _fail("the UK's automatic board (dog_licence.toml) at 1440x900: %s %s" % ["; ".join(fault_lines(auto_wrong)), ", ".join(auto_found)])
	var auto_policies: int = board.keys_of("policy").size()
	var auto_led := Array(board.keys_of("policy") + board.keys_of("indicator")).filter(func(k): return (board.nodes[k]["leader"] as PackedVector2Array).size() == 2).size()
	print("board: %d areas, %d policies in force, %d to add (no New policy nodes), %d indicators and %d group arcs in %d families, nothing overlapping at three sizes (labelled at rest: %s); unmoved by a drag or the wheel; indicator colours by `better`; every node opens its popup; a change waits with its cost; links shown, none under the centre; budget lines open; %s; marks and links: %s; every name with its own node at %s, the largest statistics with their figures; round a lit node: %s; %s; an automatic board for mini, its middle empty; the UK's automatic board (dog_licence.toml), %d policies, every name with its own node at 1440x900 (%d on leaders)" % [want_areas, policies, want_available, indicators, want_groups.size(), want_families.size(), ", ".join(rested), standing_said, "; ".join(marks_said), ", ".join(named_at), "; ".join(lit_said), kept_place, auto_policies, auto_led])
	quit(0)


## Stage S42: the board's drawn marks and links as laid out now: "!" and the first fault, or what
## was measured. Every statistic's trend arrow is a whole number of pixels across, set on whole
## pixels, and made at the size it is drawn. Stage S44: it is a sharp triangle an odd number of
## pixels across, 0.85 to 1 of that high, its base one full row, the way down the exact mirror of
## the way up, and the hollow one inside the solid one's edge. With each policy and statistic
## pointed at in turn:
## every link has the one stroke, on a half pixel; each end stands the gap (LINK_GAP) out from the
## edge of the node's drawing (a policy's gauge, a statistic's ring, a group's gauge), and a
## head comes no nearer a statistic's badge than that gap and its own half-breadth; and no link
## crosses more of the names shown than the least of the bends it could take.
func _marks_wrong(board) -> String:
	var unit: float = board._unit
	var arrows := 0
	for key in board.keys_of("indicator"):
		var n: Dictionary = board.nodes[key]
		if int(n.get("trend", 0)) == 0:
			continue
		var box: Rect2 = board.badge_arrow_rect(n)
		if box.position != box.position.round() or box.size != box.size.round():
			return "!%s's trend arrow is drawn in %s, off the pixel grid" % [key, box]
		var nominal: float = board.badge_radius(float(n["r"])) * board.BADGE_ARROW
		var px := Palette.arrow_size(nominal)
		if Vector2(px) != box.size or px.x % 2 == 0 or float(px.y) / px.x < 0.85 or float(px.y) / px.x > 1.0:
			return "!%s's trend arrow is %s in a box %s: not an odd width, 0.85 to 1 of it high" % [key, px, box.size]
		var tone := str(board.badge_tone(str(n["better"]), int(n["trend"])))
		var picture := Palette.mark_texture(int(n["trend"]), Palette.arrow_kind(tone), px, Palette.arrow_edge(nominal))
		if Vector2(picture.get_size()) != box.size:
			return "!%s's trend arrow is made at %s px and drawn at %s" % [key, picture.get_size(), box.size]
		var shape := _mark_shape_wrong(px, Palette.arrow_edge(nominal))
		if shape != "":
			return "!%s's trend arrow: %s" % [key, shape]
		arrows += 1
	var stroke: float = board.link_width(unit)
	if stroke < 1.5 or not is_equal_approx(stroke * 2.0, roundf(stroke * 2.0)):
		return "!a link's stroke is %.2f px" % stroke
	var gap: float = board.LINK_GAP * unit
	var head: float = board.link_head(stroke, unit)
	var links := 0
	var sharpest := 0.0
	var sharpest_at := ""
	var crossed := 0
	var turned := 0
	var turned_at := []
	for key in board.keys_of("policy") + board.keys_of("indicator"):
		board.set_hover(key)
		for link in board._links:
			var pts: PackedVector2Array = link["points"]
			for end in [[board.nodes[link["from"]], pts[0]], [board.nodes[link["to"]], pts[pts.size() - 1]]]:
				var n: Dictionary = end[0]
				var at: Vector2 = end[1]
				var off: float
				if n["kind"] == "group":
					off = at.distance_to(board._link_end(n))
				else:
					off = absf(at.distance_to(n["pos"]) - board.link_reach(n) - gap)
				if off > 0.5:
					return "!a link of %s stands %.1f px off its gap at %s" % [key, off, n["key"]]
			# Stage S44: no corner in the curve (at each point the two steps stand off the true curve
			# by little: about a step's length times its turn, over 8), and the line stops inside its
			# head: its end, both edges of it, lies within the head's outline, short of the notch.
			for i in range(1, pts.size() - 1):
				var turn := absf((pts[i] - pts[i - 1]).angle_to(pts[i + 1] - pts[i]))
				var step := maxf(pts[i].distance_to(pts[i - 1]), pts[i].distance_to(pts[i + 1]))
				if step * turn / 8.0 > sharpest:
					sharpest = step * turn / 8.0
					sharpest_at = "%.1f degrees over %.1f px, %s to %s" % [rad_to_deg(turn), step, link["from"], link["to"]]
			var end_at: Vector2 = pts[pts.size() - 1]
			var into: Vector2 = (board.nodes[link["to"]]["pos"] as Vector2) - end_at if board.nodes[link["to"]]["kind"] != "group" else end_at - pts[pts.size() - 2]
			var outline: PackedVector2Array = board.head_shape(end_at, into, head, board.link_head_edge(head), false)[0]
			var cut: PackedVector2Array = board._trim_end(pts, board.line_stop(head))
			var stop := cut[cut.size() - 1]
			var across := (stop - cut[cut.size() - 2]).normalized().orthogonal() * stroke / 2.0
			for corner in [stop + across, stop - across]:
				if not Geometry2D.is_point_in_polygon(corner, outline):
					return "!a link of %s from %s to %s shows its end beside its head (%s)" % [key, link["from"], link["to"], corner - end_at]
			var target: Dictionary = board.nodes[link["to"]]
			if target["kind"] == "indicator" and int(target.get("trend", 0)) != 0:
				var tip := pts[pts.size() - 1]
				var out := (tip - (target["pos"] as Vector2)).normalized()  # the head points at the middle
				if not board.head_clear(target, tip, out, head * 0.98):
					turned += 1
					turned_at.append("%s to %s" % [link["from"], link["to"]])
			var least := 1 << 30
			for bend in board.LINK_BENDS:
				var tried: Array = board.route(link, bend)
				if int(tried[1]) == 0:
					least = mini(least, int(tried[2]))
			if least < 1 << 30 and int(link["crossed"]) > least:
				return "!a link of %s crosses %d points of names, where a bend crosses %d" % [key, link["crossed"], least]
			crossed += 1 if int(link["crossed"]) > 0 else 0
			links += 1
	board.set_hover("")
	if turned > 0:
		return "!%d links' heads come nearer a statistic's badge than the gap: %s" % [turned, ", ".join(turned_at)]
	if sharpest > LINK_CORNER:
		return "!a link's curve has a corner %.2f px off its curve (%s)" % [sharpest, sharpest_at]
	return "%d trend arrows on the pixel grid, sharp, mirrored; %d links of one %.1f px stroke, each end %.1f px clear, the line ending inside its head, no corner more than %.2f px off the curve, no head on a badge, %d crossing a name where no bend could avoid it" % [arrows, links, stroke, gap, sharpest, crossed]


## Stage S44: the most a link's drawn steps may stand off its true curve at a point, in px (a
## quarter of a pixel does not show).
const LINK_CORNER := 0.25


## Stage S44: what is wrong with the trend marks of `px` pixels and outline `edge`, or "": the
## solid one's base is one full row; down is the exact mirror of up for each kind; the hollow one
## lies within the solid one, and so does the chevron.
func _mark_shape_wrong(px: Vector2i, edge: float) -> String:
	var pictures := {}
	for kind in ["solid", "hollow", "line"]:
		for way in [1, -1]:
			pictures["%s%d" % [kind, way]] = Palette.mark_texture(way, kind, px, edge).get_image()
	var solid: Image = pictures["solid1"]
	if solid.get_pixel(px.x / 2, px.y - 1).a < 0.95 or solid.get_pixel(px.x / 2, 0).a < 0.3:
		return "the solid one's base or tip is soft"
	for kind in ["solid", "hollow", "line"]:
		var up: Image = pictures["%s1" % kind]
		var down: Image = pictures["%s-1" % kind]
		for y in px.y:
			for x in px.x:
				if absf(up.get_pixel(x, y).a - down.get_pixel(x, px.y - 1 - y).a) > 0.02:
					return "the %s one pointing down is not the mirror of the one pointing up" % kind
				if absf(up.get_pixel(x, y).a - up.get_pixel(px.x - 1 - x, y).a) > 0.02:
					return "the %s one is not even both sides" % kind
				if kind != "solid" and up.get_pixel(x, y).a > solid.get_pixel(x, y).a + 0.02:
					return "the %s one reaches outside the solid one" % kind
	return ""


## Stage S27: what is wrong round the board's nodes as they are now laid out, or "": every
## statistic's badge stands with its arrow clear of every name at rest and its disc clear of every
## other node (`badge_clash`); and, with each policy, statistic and group pointed at in turn, no
## two of the sign tags on its links overlap (S27.1, finding 12: "tiny and pile up on top of each
## other"); and the tag of GDP and of Unemployment (the readers' pictures 02 and 12) covers none of
## the names of the nodes its links run to. How many tags were shown, and how many tags of every
## node pointed at lay on a lit neighbour's name (the rest had no room clear), go in `_lit_said`.
var _lit_said := ""


func _lit_wrong(board) -> String:
	for key in board.keys_of("indicator"):
		var clash: String = board.badge_clash(board.nodes[key])
		if clash != "":
			return "the badge of %s lies on %s" % [key, clash]
	var tags := 0
	var tagged_nodes := 0
	var covering := []
	for key in board.keys_of("policy") + board.keys_of("indicator") + board.keys_of("group"):
		main.hover(key)
		var boxes: Array = board.link_tag_boxes()
		tags += boxes.size()
		tagged_nodes += 1 if not boxes.is_empty() else 0
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				if (boxes[i] as Rect2).intersects(boxes[j]):
					main.hover("")
					return "pointing at %s two tags on its links overlap: %s and %s" % [key, boxes[i], boxes[j]]
		var tag: Rect2 = board.tag_box()
		var covered := []
		for other in board.linked(key):
			if other != key and board.nodes[other]["kind"] != "group" and tag.intersects(board.nodes[other]["label_rect"]):
				covered.append(other)
		if not covered.is_empty():
			if key in ["indicator:gdp", "indicator:unemployment_rate"]:
				main.hover("")
				return "pointing at %s its tag lies on the names of %s" % [key, covered]
			covering.append(key)
	main.hover("")
	if tags == 0:
		return "no link wears a sign tag (none neither good nor bad was measured)"
	_lit_said = "%d sign tags on the links of %d nodes, none over another; %d tags on a lit neighbour's name %s" % [tags, tagged_nodes, covering.size(), covering]
	return ""


func _button(at: Vector2, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	return e


func _motion(at: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = Vector2(40, 20)
	return e


## Stage S30.3: a law draws a line to a group only while it stands away from where the game began
## (solid for, dotted against, the way it has moved) or has a change waiting (its preview); an
## untouched law draws none; a table given by `set_standing` decides the weight. Returns what it
## found in words, or false after failing.
func _standing_lines(board) -> Variant:
	var groups_of := func(p: String) -> Array:
		return board.links_for(p).filter(func(l): return board.nodes[l["to"]]["kind"] == "group")
	var untouched := 0
	for p in board.keys_of("policy"):
		var n: Dictionary = board.nodes[p]
		if n.get("ghost", false):
			continue
		var stands: bool = not (n.get("away", {}) as Dictionary).is_empty() or not (n.get("ahead", {}) as Dictionary).is_empty()
		if not stands:
			untouched += 1
			if not groups_of.call(p).is_empty():
				_fail("%s stands where the game began, with nothing waiting, and draws lines to %s" % [p, groups_of.call(p)])
				return false
	var p: String = board.policy_of("fuel_duty")
	var pn: Dictionary = board.nodes[p]
	var kept := [pn.get("away", {}), pn.get("ahead", {})]
	var g := ""
	var step := 0.0
	for k in board.keys_of("group"):
		var row := str(board.nodes[k]["row"])
		var e := float(board.effects.get("fuel_duty", {}).get(row.trim_prefix("-"), 0.0)) * (-1.0 if row.begins_with("-") else 1.0)
		if absf(e) >= board.LINK_FLOOR and absf(e) > absf(step):
			g = k
			step = e
	if g == "":
		_fail("fuel duty moves no group in the effects table")
		return false
	var said := []
	pn["away"] = {}
	pn["ahead"] = {}
	said.append(groups_of.call(p).size() == 0 and not board.movers(g).any(func(m): return m[0] == p))
	pn["away"] = {"fuel_duty": 1.0}
	var up: Array = board.standing_weight(p, g)
	said.append(not up.is_empty() and signf(up[0]) == signf(step) and groups_of.call(p).any(func(l): return l["to"] == g) and board.movers(g).any(func(m): return m[0] == p))
	pn["away"] = {"fuel_duty": -1.0}
	var down: Array = board.standing_weight(p, g)
	said.append(not down.is_empty() and signf(down[0]) == -signf(step))
	pn["away"] = {}
	pn["ahead"] = {"fuel_duty": 1.0}
	said.append(board.standing_weight(p, g) == up)
	pn["ahead"] = {}
	pn["away"] = {"fuel_duty": 1.0}
	board.set_standing({p: {g: -1.5}})
	var other: String = board.keys_of("group")[0] if board.keys_of("group")[0] != g else board.keys_of("group")[1]
	said.append(board.standing_weight(p, g) == [-1.5, true, true] and board.standing_weight(p, other).is_empty()
		and groups_of.call(p).size() == 1 and groups_of.call(p)[0]["sign"] == -1.0)
	pn["ahead"] = {"fuel_duty": 1.0}
	said.append(board.standing_weight(p, g) == up)  # a change waiting shows its preview, table or none
	# Stage S30.3: the card's rule: a figure that prints as nought (under 0.05 pts) draws no line.
	pn["ahead"] = {}
	board.set_standing({p: {g: 0.049}})
	said.append(board.standing_weight(p, g).is_empty() and groups_of.call(p).is_empty())
	board.set_standing({p: {g: -0.05}})
	said.append(board.standing_weight(p, g) == [-0.05, true, true])
	# Stage S32: from the table, lines to the five groups it moves most, the card's five, no more.
	var seven := {}
	var groups_all: Array = board.keys_of("group")
	for i in mini(7, groups_all.size()):
		seven[groups_all[i]] = (0.1 + 0.2 * i) * (1.0 if i % 2 == 0 else -1.0)
	board.set_standing({p: seven})
	var drawn: Array = groups_of.call(p).map(func(l): return l["to"])
	drawn.sort()
	var strongest: Array = groups_all.slice(2, 7)
	strongest.sort()
	said.append(drawn == strongest)
	board.set_standing({})
	pn["away"] = kept[0]
	pn["ahead"] = kept[1]
	if said.has(false):
		_fail("lines from fuel duty to %s: untouched, moved up, moved down, waiting, table, table and waiting, 0.049 pts, 0.05 pts, five of seven: %s" % [g, said])
		return false
	return "%d untouched laws with no line to a group; fuel duty's line to %s only once moved or waiting, signed by the way it moved, its weight from a table when given, none under 0.05 pts, five at most" % [untouched, g]


# ---------------------------------------------------------------------------- stage S21: the rim

## Stage S21: what is wrong with the areas' names on the rim, or "": each area's whole name is
## set (on one line or two, the words in order: never a shorter word, as LAW for Law and order
## once was in a larger window), in letters of 12 pixels or more, every letter on the board and
## clear of every node.
func _rim_wrong(board) -> String:
	for a in board.areas:
		var lines: PackedStringArray = a.get("rim_lines", PackedStringArray())
		if " ".join(lines) != str(a["name"]).to_upper():
			return "the area %s is named %s on the rim" % [a["name"], " / ".join(lines)]
	var whole := Rect2(Vector2.ZERO, board.size)
	for g in board._rim:
		var box: Rect2 = board._glyph_box(g)
		if int(g[4]) < 12:
			return "a letter of an area's name on the rim is %d px" % int(g[4])
		if not whole.encloses(box.grow(-2.0)):
			return "the letter %s of an area's name is off the board" % g[0]
		for key in board.order:
			var n: Dictionary = board.nodes[key]
			if board._rect_circle(box.grow(-2.0), n["pos"], board.node_reach(n)):
				return "the letter %s of an area's name is on %s" % [g[0], key]
	return ""


# ---------------------------------------------------------------------------- stage S20: figures

## Stage S20: what is wrong with the figures at rest, or "": the statistics of the largest size
## the board gives (eight to twelve of them) each show the model's value under its name, as the
## headline of its popup says it, inside its name's box; no other node shows one.
func _figures_wrong(board) -> String:
	var top := 0
	for key in board.keys_of("indicator"):
		top = maxi(top, int(board.nodes[key]["tier"]))
	var want := Array(board.keys_of("indicator")).filter(func(k): return int(board.nodes[k]["tier"]) == top)
	if want.size() < 8 or want.size() > 12:
		return "%d statistics of the largest size" % want.size()
	for key in board.order:
		var n: Dictionary = board.nodes[key]
		var shown: String = board.figure_of(key)
		if not want.has(key):
			if shown != "":
				return "%s shows a figure, %s" % [key, shown]
			continue
		var model: String = main.fmt.value(main.entries[n["name"]], main.latest_value(str(n["row"])), true, false)
		if not board.is_known(n, main.latest_value):
			model = "–"  # stage S43.10: a figure that means nothing yet is a dash (the 2017 game's whips' count)
		if shown != model:
			return "%s shows %s at rest; the model has %s" % [key, shown, model]
		var rect: Rect2 = n["label_rect"]
		var px: int = board.figure_size(n)
		var tall: float = (n["lines"] as PackedStringArray).size() * (board.node_label_size(n) + 2.0) + px + 2.0
		if rect.size.x + 0.5 < board._text_w(Palette.text(500), shown, px) or rect.size.y + 0.5 < tall:
			return "%s's figure %s is not inside its name's box" % [key, shown]
	return ""


# ---------------------------------------------------------------------------- stage S19: names

## Stage S19: what is wrong with the names of the board's policies and statistics as they are
## laid out now: key -> the faults of that node's name, as text. A name belongs visibly to its
## own node when all of this holds, in pixels (`u` is the board's unit, 1 at about 1440x900):
##  - it is shown at rest, clear of its own node (1 px) and no more than `near` from its edge
##    (the larger of 6 px and 8u), or it is joined to its node by a leader line the board
##    records (node["leader"], from the node's edge to the name's box);
##  - every other node's edge is at least `lead` (the larger of 4 px and 4u) further from the
##    name's box than its own node's edge is; and, since a name centred under one disc with
##    its corner against another reads as the first one's, the same measured to the middles of
##    the box's four sides (`_side_gap`), by twice as much;
##  - a name on a leader is at least `near` from every other node's edge, and `near` and
##    `lead` from it by the middles of its sides, so it cannot be taken for a name set beside one;
##  - a leader is no longer than 48u and crosses no other node and no other name;
##  - two names on the same rows are at least `side` apart (the larger of 8 px and two thirds
##    of the text's height), so they do not read as one line;
##  - two names one above the other are 2 px apart, and where one covers more than half the
##    other's width, `stack` apart (the larger of 6 px and half the text's height): the gap
##    between two names is then plainly wider than the gap between the lines of one.
## A node's edge is what is drawn of it at rest (web.gd, node_reach: a policy's gauge counts).
## Stage S50.1: with `gave_way`, a statistic whose name gave way on a crowded board (web.gd
## _give_way) is not at fault for having none at rest (board_many_check; this check's own boards
## keep every statistic's name).
static func label_faults(board, gave_way := false) -> Dictionary:
	var out := {}
	var u: float = board._unit
	var near := maxf(6.0, 8.0 * u)
	var lead := maxf(4.0, 4.0 * u)
	var keys: Array = Array(board.order).filter(func(k): return board.nodes[k]["kind"] in ["policy", "indicator"])
	var shown := []  # the keys whose names stand at rest, groups among them
	for key in board.order:
		var n: Dictionary = board.nodes[key]
		if n["kind"] != "centre" and n.get("rest", false) and (n["label_rect"] as Rect2).size != Vector2.ZERO:
			shown.append(key)
	for key in keys:
		var n: Dictionary = board.nodes[key]
		if not shown.has(key):
			# Stage S50: a policy's name stands at rest only where it matters now and has room; the
			# pointer and the keys show the others'. A statistic's always stands.
			if n["kind"] != "policy" and not (gave_way and board.gave_way(key)):
				_fault(out, key, "no name at rest")
			continue
		var rect: Rect2 = n["label_rect"]
		var own := _gap(rect, n["pos"], board.node_reach(n))
		var own_side := _side_gap(rect, n["pos"], board.node_reach(n))
		var leader: PackedVector2Array = n.get("leader", PackedVector2Array())
		var led := leader.size() == 2
		if own < 1.0:
			_fault(out, key, "touches its own node")
		if led:
			if absf(leader[0].distance_to(n["pos"]) - board.node_reach(n)) > 3.0 or _gap(rect, leader[1], 0.0) > 3.0:
				_fault(out, key, "its leader does not run from its node to its name")
			if leader[0].distance_to(leader[1]) > 48.0 * u:
				_fault(out, key, "its leader is %.0f px long" % leader[0].distance_to(leader[1]))
		elif own > near:
			_fault(out, key, "%.0f px from its node, with no leader" % own)
		for other in keys:
			if other == key:
				continue
			var m: Dictionary = board.nodes[other]
			var reach: float = board.node_reach(m)
			var g := _gap(rect, m["pos"], reach)
			if g < 3.0:
				_fault(out, key, "touches %s" % other)
			elif led and (g < near or _side_gap(rect, m["pos"], reach) < near + lead):
				_fault(out, key, "on a leader, yet %.0f px from %s" % [g, other])
			elif not led and g < own + lead:
				_fault(out, key, "%.0f px from its own node, %.0f px from %s" % [own, g, other])
			elif not led and _side_gap(rect, m["pos"], reach) < own_side + 2.0 * lead:
				_fault(out, key, "its sides %.0f px from its own node, %.0f px from %s" % [own_side, _side_gap(rect, m["pos"], reach), other])
			if led and Geometry2D.get_closest_point_to_segment(m["pos"], leader[0], leader[1]).distance_to(m["pos"]) < reach + 2.0:
				_fault(out, key, "its leader crosses %s" % other)
		if led:
			for other in shown:
				if other != key and _segment_in_rect(leader[0], leader[1], (board.nodes[other]["label_rect"] as Rect2).grow(1.0)):
					_fault(out, key, "its leader crosses the name of %s" % other)
	for i in shown.size():
		var a: Rect2 = board.nodes[shown[i]]["label_rect"]
		var a_px: float = board.node_label_size(board.nodes[shown[i]])
		for j in range(i + 1, shown.size()):
			var b: Rect2 = board.nodes[shown[j]]["label_rect"]
			var px: float = maxf(a_px, board.node_label_size(board.nodes[shown[j]]))
			var across := maxf(a.position.x - b.end.x, b.position.x - a.end.x)  # under nought: one over the other
			var down := maxf(a.position.y - b.end.y, b.position.y - a.end.y)  # under nought: on the same rows
			var wrong := ""
			if across < 0.0 and down < 0.0:
				wrong = "overlaps the name of %s"
			elif down < 0.0:
				if across < maxf(8.0, px * 2.0 / 3.0):
					wrong = "%.0f px beside the name of %%s, on the same rows" % across
			elif across < 0.0:
				if down < 2.0:
					wrong = "touches the name of %s"
				elif -across > 0.5 * minf(a.size.x, b.size.x) and down < maxf(6.0, px * 0.5):
					wrong = "stacked %.0f px from the name of %%s: they read as one name" % down
			elif maxf(across, down) < 2.0:
				wrong = "touches the name of %s"
			if wrong != "":
				_fault(out, shown[i], wrong % shown[j])
				_fault(out, shown[j], wrong % shown[i])
	return out


## The faults of `label_faults` as lines of text, a node to a line.
static func fault_lines(faults: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for key in faults:
		lines.append("%s: %s" % [key, ", ".join(PackedStringArray(faults[key]))])
	return lines


static func _fault(out: Dictionary, key: String, words: String) -> void:
	if not out.has(key):
		out[key] = []
	out[key].append(words)


## The gap from a rectangle to a circle's edge (under nought: they overlap).
static func _gap(rect: Rect2, c: Vector2, r: float) -> float:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) - r


## The gap from the nearest of the middles of a rectangle's four sides to a circle's edge: as
## the gap itself where the rectangle stands squarely over, under or beside the circle, and
## wider the further askew it stands.
static func _side_gap(rect: Rect2, c: Vector2, r: float) -> float:
	var m := rect.get_center()
	var least := INF
	for at in [Vector2(m.x, rect.position.y), Vector2(m.x, rect.end.y), Vector2(rect.position.x, m.y), Vector2(rect.end.x, m.y)]:
		least = minf(least, (at as Vector2).distance_to(c))
	return least - r


## True when a segment passes through a rectangle.
static func _segment_in_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for k in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[k], corners[(k + 1) % 4]) != null:
			return true
	return false


## Stage S24: the first two policies or statistics whose hit circles overlap, or "".
func _hits_crowded(board: Control) -> String:
	var keys: Array = Array(board.order).filter(func(k): return board.nodes[k]["kind"] in ["policy", "indicator"])
	for i in keys.size():
		var a: Dictionary = board.nodes[keys[i]]
		for j in range(i + 1, keys.size()):
			var b: Dictionary = board.nodes[keys[j]]
			var gap: float = (a["pos"] as Vector2).distance_to(b["pos"]) - float(a["r"]) - float(b["r"]) - 8.0
			if gap < 0.0:
				return "the hit circles of %s and %s overlap by %.1f px" % [keys[i], keys[j], -gap]
	return ""
