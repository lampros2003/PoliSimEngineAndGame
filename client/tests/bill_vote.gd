extends SceneTree
## Stage S5.4: a bill voted down, through the interface. Opens the UK's hung-parliament test
## scenario (an election in the second month leaves the player's centre-left leading a
## coalition without a majority of its own), plays two months, raises the basic rate, plays
## a third, and checks that the House of Commons voted it down 324 to 326: the rate kept its
## value, the change is recorded as defeated with its vote, the player is told, and the
## chart marks nothing. Stage S13.2: through the basic rate's popup on the board.
## Stage S23: first a cut in the basic rate, which passes easily, whose popup names no bloc
## against it; then the rise, which falls, whose popup does.
## Stage S27: a bill that falls costs nothing (the engine spends capital only on a bill that
## passes): the rise, typed as a player types it, leaves the top bar's capital as it is (no "→"),
## its price on the card is struck through, muted, and said to cost nothing; after the month its
## report line carries a price of nought and the capital's account spends nothing on bills.
## Stage S31: that third month follows the election that made the coalition: the approval on the
## top bar and the centre show no change, and the month's "Most affected" has no backing figures.
## Stage S43.2: --bill=LEVER:VALUE (a 2017 scenario, models/uk2017/scenarios) plays the opening
## election, puts the bill through the lever's popup, plays a month, and checks that the Commons
## passed it by the count the popup gave, with --ayes=N votes for it (the parties named in
## --with=A+B among them), and that the policy took its new setting.

var main: Control


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	var given := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			given[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	if given.has("bill"):
		var problem: String = await _bill(given)
		if problem != "":
			return _fail(problem)
		return quit(0)
	if main.failed or not main.catalogue.get("legislature", false):
		return _fail("the game did not start with a legislature")
	# Stage S23: the scenario takes the 2025 scenario's board ([play] from = "2025.toml"): its
	# areas, and its short names on the board and the top bar ("GDP", not "Output (GDP)").
	var areas: Array = main.board.areas.map(func(a): return str(a["name"]))
	if not main.board.authored or areas != ["Economy", "Tax", "Welfare", "Health", "Education", "Law and order", "Transport", "Environment and energy", "Housing", "Foreign and trade"]:
		return _fail("the hung parliament's board is not the 2025 board: authored %s, areas %s" % [main.board.authored, areas])
	var named: Array = Array(main.board.order).filter(func(k): return str(main.board.nodes[k]["label"]) in ["GDP", "Output (GDP)"]).map(func(k): return str(main.board.nodes[k]["label"]))
	var chip: Control = main._chip.get("gdp", {}).get("button")
	var on_bar: Array = [] if chip == null else chip.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	if named != ["GDP"] or not "GDP" in on_bar:
		return _fail("the hung parliament says GDP as %s on the board and %s on the top bar" % [named, on_bar])
	main.open_node(main.board.policy_of("basic_rate"))
	if main.policy_card() == null:
		return _fail("the policy's popup did not open")
	main.advance(2)
	await _settle()
	if main.lost:
		return _fail("the player lost office at the election")
	# Stage S31: the election month's figures are the old government's (one party), so its report
	# names a group's share "approval", not "coalition approval".
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	await _settle()
	var named_coalition: Array = Array(main.report.lines_shown).filter(func(l): return str(l).contains("coalition approval"))
	if not named_coalition.is_empty() or main._backing_words() != "approval" or main.politics.approval_words() != "coalition approval":
		return _fail("the election month's report names the old government's figures as the coalition's: '%s', %s" % [main._backing_words(), named_coalition])
	# Stage S23: a bill that passes easily (a cut, which the Liberals' votes carry) does not name
	# the blocs against it under the pointer: only one that falls or passes narrowly does.
	var easy: Dictionary = main.game.vote_preview("basic_rate", 0.19)
	var easy_noes: Array = easy.get("blocs", []).filter(func(b): return not b["aye"] and int(b["seats"]) > 0)
	if not easy.get("passes", false) or easy_noes.is_empty() or int(easy["votes_for"]) * 2 - int(easy["seats"]) < int(easy["seats"]) / 10:
		return _fail("a cut in the basic rate is not a bill that passes easily with blocs against it: %s" % [easy])
	var cut: String = main.game.set_lever("basic_rate", 0.19)
	if cut != "":
		return _fail(cut)
	await _settle()
	main.open_node(main.board.policy_of("basic_rate"))
	await _settle()
	var easy_said: String = main.policy_card().bill_said("basic_rate") if main.policy_card() != null else ""
	if not easy_said.contains("would pass it") or easy_said.contains("Against"):
		return _fail("the popup of a bill that passes %d to %d says: %s" % [int(easy["votes_for"]), int(easy["seats"]) - int(easy["votes_for"]), easy_said])
	main.close_popup()
	await _settle()
	main.type_lever("basic_rate", 21.0)
	await _settle()
	if not is_equal_approx(float(main.game.pending().get("basic_rate", 0.0)), 0.21):
		return _fail("the rise was not put: %s" % [main.game.pending()])
	# Stage S27: the capital owes nothing for a bill that falls.
	var bar_change: Label = main._capital.get_meta("change")
	if bar_change.text.begins_with("→") or main.capital_text().contains("for bills waiting") or str(main.board.centre.get("capital", "")).contains("→"):
		return _fail("a bill that falls is charged: the top bar reads '%s', '%s', the centre '%s'" % [bar_change.text, main.capital_text(), main.board.centre.get("capital", "")])
	# Stage S21: the popup says, under the pointer, which blocs vote against the bill that falls.
	main.open_node(main.board.policy_of("basic_rate"))
	await _settle()
	var said: String = main.policy_card().bill_said("basic_rate") if main.policy_card() != null else ""
	var preview: Dictionary = main.game.vote_preview("basic_rate", 0.21)
	var noes: Array = preview.get("blocs", []).filter(func(b): return not b["aye"] and int(b["seats"]) > 0)
	if noes.is_empty() or str(noes[0]["label"]) == "" or not said.contains("Against: ") or not said.contains(str(noes[0]["label"])):
		return _fail("the popup of the bill that falls names no bloc against: %s (%s)" % [said, preview.get("blocs", [])])
	# Stage S25: on the card, who votes against is a line of its own under the vote's row, whole
	# (wrapped, never cut short), and the row no longer says what the capital leaves (the top bar
	# says "x → y" while a bill waits: capital_check holds that).
	var marks: Control = main.policy_card()._rows["basic_rate"]["marks"]
	var against: Label = marks.against
	var largest := noes.duplicate()
	largest.sort_custom(func(a, b): return int(a["seats"]) > int(b["seats"]))
	var whole: String = "Against: " + ", ".join(largest.map(func(b): return "%s %d" % [str(b["label"]), int(b["seats"])]))
	if not against.is_visible_in_tree() or against.text != whole or marks.is_ancestor_of(against) or against.clip_text \
			or against.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING or against.get_visible_line_count() < against.get_line_count():
		return _fail("who votes against on the card: shown %s, '%s' (want '%s'), in the row %s, cut %s" % [against.is_visible_in_tree(), against.text, whole, marks.is_ancestor_of(against), against.clip_text])
	var against_said := against.text
	if not marks.falls or marks.cost.get_theme_color("font_color") != main.Palette.MUTED or not marks.cost.tooltip_text.begins_with("The Commons would vote this down"):
		return _fail("the card shows the price of a bill that falls as if it will be paid: falls %s, '%s'" % [marks.falls, marks.cost.tooltip_text])
	var row_words: Array = marks.find_children("*", "Label", true, false).filter(func(l): return (l as Label).is_visible_in_tree()).map(func(l): return (l as Label).text)
	if row_words.any(func(w): return str(w).ends_with(" left")):
		return _fail("the vote's row still says what the capital leaves: %s" % [row_words])
	main.close_popup()
	main.advance(1)
	await _settle()
	var changes: Array = main.game.changes()
	if changes.size() != 1 or changes[0]["passed"] or int(changes[0]["votes_for"]) != 324 or int(changes[0]["seats"]) != 650:
		return _fail("the change was not recorded as defeated 324 to 326: %s" % [changes])
	if absf(float(main.game.latest("basic_rate")) - 0.2) > 1e-12:
		return _fail("the basic rate changed although the bill was defeated")
	# Stage S14.1: told once, in the month's report, not also in a notice.
	# Stage S26: the count in its one form, Format.vote ("324–326"), as the card says it.
	var told := Array(main.report.lines_shown).filter(func(l): return str(l).contains(": voted down, 324\u2013326"))
	if not main.report.visible or told.size() != 1 or main.notice_text().contains("voted down"):
		return _fail("the player was not told once: report %s %s, notice %s" % [main.report.visible, main.report.lines_shown, main.notice_text()])
	# Stage S31: this is the month after the election changed who governs (the centre-left alone, then
	# its coalition): backing for the government is not set against the old government's. The top
	# bar's approval and the centre show no change, and "Most affected" leaves out the approval, the
	# coalition's total and the groups' shares.
	var approval_key: String = main._approval_key()
	var moved_most: Array = []
	for section in main.report._sections:
		if str(section[0]) == "Most affected":
			moved_most = section[1]
	var backing: Array = moved_most.filter(func(l): return main.backs_government(str(l.get("row", ""))))
	var bar_moved: String = main._chip[approval_key]["button"].get_meta("change").text
	if not main.government_changed_since(main.game.steps_done() - 1) or bar_moved != "" or main.board.centre.has("change") \
			or not backing.is_empty() or main._chip[approval_key]["button"].accessibility_name.contains("last month"):
		return _fail("the month after the change of government sets its approval against the last one's: top bar '%s', centre '%s', moved most %s" % [bar_moved, main.board.centre.get("change", ""), moved_most.map(func(l): return l["text"])])
	# Stage S27: the bill's line costs nought, and the capital's account spends nothing on bills.
	# Stage S40: found by heading (the report's order changed: approval first, the capital after the bills).
	var bill_line: Array = []
	var account: Array = []
	for section in main.report._sections:
		if str(section[0]) == "Bills":
			bill_line = section[1]
		elif str(section[0]) == "Political capital":
			account = section[1]
	if bill_line.is_empty() or float(bill_line[0].get("price", -1.0)) != 0.0 or account.is_empty() or str(account[0]["name"]).contains("bills"):
		return _fail("the report charges a bill that fell: %s / %s" % [bill_line, account])
	# Stage S26: in the coalition the election made, "Approval" at Parliament's head is the top
	# bar's (the player's party), and the governing parties' total is "Coalition", another figure;
	# the player's party's change in the parties' table wears its verdict, as on the top bar.
	main.open_overlay("parliament")  # refreshed while it is open
	await _settle()
	var figures: Dictionary = main.politics.figures_shown
	var chip_value: String = main.fmt.percent(float(main.latest_value(main._approval_key())))  # the top bar's, as it ends
	if not main.politics.coalition or str(figures.get("polls", "")) != chip_value or not figures.has("coalition") \
			or str(figures["coalition"]) == str(figures["polls"]) or main.politics.approval_word() != "Coalition" \
			or main.Web.group_word != "Coalition" or not main.board.tag_detail(main.board.nodes["group:young"]).begins_with("Coalition "):
		return _fail("the coalition's head reads %s beside the top bar's %s" % [figures, chip_value])
	# Stage S31: Parliament's sheet in the month after the change of government: no change on the
	# approval, the coalition's total, any party, group or place ("–" in the tables), as on the top bar.
	# Stage S40: the party's "Since start" column now carries "pts". It counts from the start of the
	# game, not from last month, and was on show before without a unit, so it is left out here.
	var base_grid: Node = main.politics.find_child("base", true, false)
	var tiles_moved: Array = main.politics.find_children("*", "Label", true, false).filter(func(l): return (l as Label).is_visible_in_tree() and (l as Label).text.ends_with(" pts") \
			and not (base_grid != null and base_grid.is_ancestor_of(l)))
	var rows_moved: Array = (main.politics._group_rows + main.politics._place_rows).filter(func(g): return str(g["cells"][3].text) != "–")
	if not tiles_moved.is_empty() or not rows_moved.is_empty():
		return _fail("Parliament sets the new government's figures against the old: %s; rows %s" % [tiles_moved.map(func(l): return l.text), rows_moved.map(func(g): return g["cells"][3].text)])
	var own_change: Label = main.politics._rows[0]["cells"][2]
	if main.Palette.verdict_of(own_change) not in ["good", "bad", "nothing"] or main.Palette.verdict_of(main.politics._rows[1]["cells"][2]) not in ["", "neither", "nothing"]:
		return _fail("the parties' changes: the player's party's is '%s', another's '%s'" % [main.Palette.verdict_of(own_change), main.Palette.verdict_of(main.politics._rows[1]["cells"][2])])
	main.close_overlay()
	await _settle()
	main.open_node(main.board.policy_of("basic_rate"))
	await _settle()
	if not main.policy_card().chart.markers.is_empty():
		return _fail("the chart marks a change that never took effect")
	print("bill vote: the basic rate rise was voted down 324–326, the rate kept, the player told; the coalition's approval and its total named apart; the popup said: %s; on the card, a line of its own: %s" % [said, against_said])
	quit(0)


## Stage S43.2: a bill the player's government carries in the 2017 Parliament. "" when all is well.
func _bill(given: Dictionary) -> String:
	var parts: PackedStringArray = str(given["bill"]).split(":")
	var lever := parts[0]
	var typed := float(parts[1])
	main.advance(2)
	await _settle()
	if main.lost or main._dialog == null or main._dialog.title != "Election night":
		return "the opening election was not won"
	main._dialog.close()
	await _settle()
	main.open_node(main.board.policy_of(lever))
	await _settle()
	if main.policy_card() == null:
		return "the popup of %s did not open" % lever
	main.type_lever(lever, typed)
	await _settle()
	var value := float(main.game.pending().get(lever, NAN))
	if is_nan(value):
		return "the bill was not put: %s" % [main.game.pending()]
	var preview: Dictionary = main.game.vote_preview(lever, value)
	var said: String = main.policy_card().bill_said(lever)
	var ayes: Array = preview.get("blocs", []).filter(func(b): return b["aye"] and int(b["seats"]) > 0).map(func(b): return str(b["label"]))
	for party in str(given.get("with", "")).replace("+", " ").split(","):
		if party != "" and not party in ayes:
			return "%s does not vote for the bill: the ayes are %s" % [party, ayes]
	if not preview.get("passes", false) or int(preview["votes_for"]) != int(given.get("ayes", "-1")) or not said.contains("would pass it"):
		return "the popup's vote: %s; it says %s" % [preview, said]
	main.close_popup()
	await _settle()
	# Stage S43.3: the first round of Brexit talks waits in July 2017; answered, as a player must.
	for d in main.unanswered_dilemmas():
		main.answer_dilemma(str(d["name"]), 1)
	await _settle()
	main.advance(1)
	await _settle()
	# Stage S43.3: the answer to the talks is a change of its own; the bill is the one change of its lever.
	var changes: Array = main.game.changes().filter(func(c): return not str(c["lever"]).begins_with("events_"))
	if changes.size() != 1 or not changes[0]["passed"] or int(changes[0]["votes_for"]) != int(preview["votes_for"]):
		return "the bill was not passed by the popup's count %d: %s" % [int(preview["votes_for"]), changes]
	if absf(float(main.game.latest(lever)) - value) > 1e-9:
		return "the policy did not take its new setting: %s" % main.game.latest(lever)
	print("bill vote: %s to %s passed %d–%d, as the popup said (%s); for it %s" % [
		lever, parts[1], int(changes[0]["votes_for"]), int(changes[0]["seats"]) - int(changes[0]["votes_for"]), said, ", ".join(ayes)])
	return ""


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame
