extends SceneTree
## Stage S49.7: the National Taboos through the interface, for the 2017 scenario given. The model
## declares five; each wears its mark on the board, on the policy whose line it has (or, for care,
## the statistic it is measured by), and none of the five marks is hollow at the start. Each card
## says the taboo's line, what a bill across it costs in capital (×2) and in points of approval,
## before anything is crossed. A fuel duty typed above the line waits costing twice what the same
## step below it costs. Parliament's sheet lists the five with a figure each. With --shots=DIR the
## board, the fuel duty card with a rise waiting, and Parliament's sheet are photographed
## ("taboo-board.png", "taboo-card.png", "taboo-sheet.png"); after the rise passes and a month
## runs, the board with the mark hollow ("taboo-crossed.png").

const Contrast := preload("res://scripts/contrast.gd")

var main: Control
var shots := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.content_scale_factor = 1.0
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1366, 768)
	await _settle()
	root.size = Vector2i(1366, 768)
	await _settle()
	if main.failed or not main.started:
		return _fail("the game did not start")
	# The figures are known once a month has run (May 2017).
	main.advance(1)
	await _settle()
	if not await _until(func() -> bool: return int(main.game.steps_done()) >= 1):
		return _fail("the opening month did not run")
	await _settle()
	await _close_all()
	var board = main.board
	if main.taboos.size() != 5:
		return _fail("the model declares %d taboos" % main.taboos.size())
	var marked: Dictionary = board.taboo
	if marked.size() != 5:
		return _fail("the board marks %d nodes as taboo: %s" % [marked.size(), marked.keys()])
	for key in marked:
		if not board.nodes.has(key):
			return _fail("the taboo mark is on %s, not on the board" % key)
		if bool(marked[key]["broken"]):
			return _fail("%s's mark is hollow at the start" % key)
	await _shot("taboo-board")
	# Each card says the line, the capital and the points before anything is crossed.
	var lined := 0
	for name in main.taboos:
		var t: Dictionary = main.taboos[name]
		var key: String = main.taboo_node(t)
		main.open_node(key)
		await _settle()
		var card: Control = main.policy_card() if key.begins_with("policy:") else main.indicator_card()
		var row: Control = card.find_child("taboo_row", true, false) if card != null else null
		if row == null or not row.is_visible_in_tree():
			return _fail("%s's card shows no taboo" % key)
		var words := _words(row)
		if t.has("lever"):
			lined += 1
			var at := words.find("Capital to cross")
			if at < 0 or not words.has("×2"):
				return _fail("%s's card does not say the capital: %s" % [key, words])
			var points := words.find("Approval if crossed")
			if points < 0 or not words.any(func(w): return str(w).ends_with(" pts") and str(w).begins_with("−")):
				return _fail("%s's card does not say the points: %s" % [key, words])
			if words.has("Crossed") or words[words.find("Line") + 1 if words.find("Line") >= 0 else 0] == "":
				return _fail("%s's card has no line before crossing: %s" % [key, words])
		main.close_popup()
		await _settle()
	if lined != 4:
		return _fail("%d taboos have a line" % lined)
	# The cost is announced before a bill is sent: the same step, inside and across.
	main.type_lever("fuel_duty", 55.95)
	await _settle()
	var inside := _cost(main.policy_card().bill_said("fuel_duty"))
	main.type_lever("fuel_duty", 59.95)
	await _settle()
	var across := _cost(main.policy_card().bill_said("fuel_duty"))
	if inside <= 0.0 or absf(across / inside - 2.0) > 0.05:
		return _fail("a fuel duty rise costs %.2f capital, the same cut %.2f" % [across, inside])
	await _shot("taboo-card")
	main.close_popup()
	await _settle()
	main.open_overlay("parliament")
	await _settle()
	await _until(func() -> bool: return main.politics.taboos_shown.size() == 5 and not main.politics.taboos_shown.values().has("–"), 300)
	var shown: Dictionary = main.politics.taboos_shown
	if shown.size() != 5 or shown.values().any(func(w): return str(w) == "" or str(w) == "–"):
		return _fail("Parliament's sheet lists the taboos as %s at month %d" % [shown, main.game.steps_done()])
	await _shot("taboo-sheet")
	main.close_overlay()
	await _settle()
	# Sent and passed, the line is crossed: the mark goes hollow.
	main.advance(1)
	await _settle()
	await _until(func() -> bool: return int(main.game.steps_done()) >= 2)
	await _settle()
	await _close_all()
	var fuel: String = main.taboo_node(main.taboos["fuel_duty"])
	var crossed := _fuel_crossed()
	if crossed and not bool(board.taboo[fuel]["broken"]):
		return _fail("fuel duty stands past its line and its mark is whole")
	await _shot("taboo-crossed")
	print("taboo_check: five taboos marked on the board, each card with its line, capital ×2 and points before crossing; a rise across the fuel duty line costs %.2f against %.2f inside; Parliament lists five; fuel duty %s" % [across, inside, "crossed and hollow" if crossed else "not passed"])
	quit(0)


func _close_all() -> void:
	for i in 6:
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
			await _settle()
			break
		if main.dilemma_dialog != null and is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.visible:
			main.dilemma_dialog.close()
			await _settle()
		if main._dialog != null and is_instance_valid(main._dialog) and main._dialog.visible:
			main._dialog.close()
			await _settle()
		if main.report.visible:
			main.report.dismiss()
			await _settle()


func _fuel_crossed() -> bool:
	var v = main.game.latest("fuel_duty")
	return v != null and float(v) > float(main.taboos["fuel_duty"]["at"])


## "Costs 7.4 political capital, ..." -> 7.4.
func _cost(said: String) -> float:
	var at := said.find("Costs ")
	if at < 0:
		return -1.0
	return said.substr(at + 6).get_slice(" ", 0).to_float()


func _words(row: Control) -> Array:
	var out := []
	for c in row.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	return out


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(shots.path_join("%s.png" % name))


func _until(ready: Callable, frames := 1200) -> bool:
	for i in frames:
		if ready.call():
			return true
		await create_timer(0.01).timeout
	return ready.call()


func _settle() -> void:
	for i in 4:
		await process_frame
	while main.game.is_busy() or main.advance_queued():
		await process_frame
	for i in 4:
		await process_frame


func _fail(message: String) -> void:
	push_error("taboo_check: " + message)
	print("taboo_check FAILED: " + message)
	quit(1)
