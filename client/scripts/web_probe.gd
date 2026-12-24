extends RefCounted
## Lets a test read the game in a web browser, where the page is one canvas. The page opened with
## "?probe" in its address gets a function, `window.polisimLook(places)`: it gives, as JSON, what
## the game shows now and, with `places` true, where each button and board node stands, in the
## page's pixels (a slower question, so it is not asked at each frame). The test
## (tools/web/smoke.js) then clicks and types as a player does. It changes nothing in the game.
## Without "?probe" none of this is made.

static var _look: JavaScriptObject  # kept, or the page's function would be freed


static func install(main: Control) -> void:
	if not OS.has_feature("web") or JavaScriptBridge.eval("new URLSearchParams(location.search).has('probe') ? 1 : 0", true) != 1:
		return
	_look = JavaScriptBridge.create_callback(func(args: Array) -> void:
		var seen := look(main)
		if not args.is_empty() and args[0]:
			seen.merge(places(main))
		JavaScriptBridge.get_interface("window").polisimSeen = JSON.stringify(seen))
	JavaScriptBridge.get_interface("window").polisimAsk = _look
	JavaScriptBridge.eval("window.polisimLook = (places) => { window.polisimAsk(Boolean(places)); return window.polisimSeen; };", true)


## What the game shows now. `busy` is true until every month asked for is on the screen.
static func look(main: Control) -> Dictionary:
	var out := {"start": main.start_screen != null, "started": main.started, "failed": main.failed}
	if main.started:
		out["month"] = main.game.steps_done()
		out["date"] = main._date.text
		out["busy"] = main.game.is_busy() or main.advance_queued() or main._month_out or main._board_waits or main._starting or main.board.laying
		out["ahead"] = main._outlook_in  # the run to the next election is in
		out["table"] = not main.effects_running and main._effects_timer.is_stopped()  # and what each policy moves
		out["popup"] = main.popup_kind()
		out["notice"] = main.notice_text() if main.notice_visible() else ""
		out["pledges"] = is_instance_valid(main.pledge_sheet) and main.pledge_sheet.visible
		out["waits"] = not main.unanswered_dilemmas().is_empty()  # a question waits for its answer
		out["question"] = main.dilemma_title()
		out["sheet"] = main._top_sheet() != null
		out["report"] = main.report.visible
		out["found"] = main.search.found.size() if main.search.results.visible else 0
	return out


static func places(main: Control) -> Dictionary:
	var to_page: Transform2D = main.get_viewport().get_final_transform()
	var buttons := []
	for node in main.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node
		if button.is_visible_in_tree():
			var at: Vector2 = to_page * button.get_global_rect().get_center()
			var words: String = button.text if button is Button else ""
			var asks: bool = is_instance_valid(main.dilemma_dialog) and main.dilemma_dialog.is_ancestor_of(button)
			buttons.append({"answers": asks and not words.begins_with("Close"), "name": str(button.name), "text": words if words != "" else button.accessibility_name, "off": button.disabled, "x": at.x, "y": at.y})
	var nodes := {}
	if main.started:
		for key in main.board.nodes:
			var at: Vector2 = to_page * (main.board.position + main.board.nodes[key]["pos"])
			nodes[key] = [at.x, at.y]
	return {"buttons": buttons, "nodes": nodes}
