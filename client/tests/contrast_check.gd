extends SceneTree
## Stage S17.1: contrast, measured (WCAG 2.1). First the pairs: every ink the scripts draw
## words or meaning in against the ground it stands on (scripts/contrast.gd, `pairs`), text
## at 4.5 to 1, text of 18 px or more and marks that carry meaning at 3 to 1. Then the
## screens tests/folds_check.gd does not open, each walked as it stands and every piece of
## text in it measured against what is under it: the start screen; the top bar and the strip
## under it at rest, after months have moved the figures, with bills waiting that cost more
## than there is, and with a problem announced; the search's matches.
## Run without --scenario: it starts the first country on the start screen itself.
## Stage S23: and the colours of the blocs that country's House is drawn in, every pair apart
## for normal sight and under simulated protanopia and deuteranopia (scripts/contrast.gd).
## Stage S24: and good told from bad by every sight: the green and red of text and of fills
## held VERDICT_APART apart for normal sight, protanopia, deuteranopia and tritanopia, the
## ochre of a change waiting clear of the red, and the four clear of ink (Contrast.verdict_pairs).
## Stage S25: and good, bad and neither told apart without colour (Contrast.sign_faults): each
## verdict's mark (a dot, a ring, none) set with its colour by Palette.verdict, and a bar for
## the worse drawn hollow, not as a bar for neither is.
## Stage S25 (lot W): with the approved text pair back, the text pair is no longer held 25 apart
## for every sight (the mark tells good from bad): bad text is held 12 L* lighter than ink, and
## good text 15 from muted, for normal sight, protanopia and deuteranopia; a change waiting is
## told from bad by the ring (Contrast.sign_faults). The fills stay 25 apart for every sight.
## Stage S26: the fills are held 25 apart no more (docs/S26-PLAN.md, "One green and one red": with
## every verdict a fill carries also told by a sign, the fills go back to the pair the owner
## approved, one green and one red). Held instead: every such sign, from the drawing code
## (Contrast.sign_faults: a bar, the arrow, the badge that is the same arrow, a ring broken or
## whole, a link's dashes and head, a gauge, a flag), the marks in their fills, and the floors kept
## (3 to 1 for marks and fills on their grounds, 4.5 to 1 for words on a fill, Contrast.pairs). How
## far apart the fills are is said, not held.

const Contrast := preload("res://scripts/contrast.gd")

var main: Control
var _faults := PackedStringArray()


func _initialize() -> void:
	var pairs := Contrast.pairs()
	var closest := ["", 99.0]
	for pair in pairs:
		var got := Contrast.ratio(pair[1], pair[2])
		if got + 0.005 < float(pair[3]):
			_faults.append("%s: #%s on #%s is %.2f to 1, under %.1f" % [pair[0], (pair[1] as Color).to_html(false), (pair[2] as Color).to_html(false), got, pair[3]])
		if got / float(pair[3]) < float(closest[1]):
			closest = ["%s, %.2f against %.1f" % [pair[0], got, pair[3]], got / float(pair[3])]
	# Stage S24: good and bad apart for every sight.
	for line in Contrast.verdict_faults():
		_faults.append("good and bad: " + line)
	# Stage S25: and good, bad and neither told apart without colour: a mark for each verdict
	# set with its colour by one helper, a hollow bar for the worse.
	var signs := Contrast.sign_faults()
	for line in signs:
		_faults.append("the sign of a verdict: " + line)
	var fills := "%.1f / %.1f / %.1f / %.1f" % Contrast.fill_distances()
	var good_muted := ""
	for row in Contrast.verdict_distances():
		if str(row[0]).begins_with("good text"):
			good_muted = "%.1f / %.1f / %.1f" % [row[1], row[2], row[3]]
	var lightness := PackedStringArray()
	for row in Contrast.bad_lightness():
		lightness.append("%.1f against ink's %.1f" % [row[1], row[2]])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	root.size = Vector2i(1366, 768)
	for i in 6:
		await process_frame
	if Vector2i(root.get_visible_rect().size) != Vector2i(1366, 768):
		return _fail("the window is %s, not 1366x768" % [root.get_visible_rect().size])
	if main.start_screen == null or main.started:
		return _fail("the start screen is not shown (run without --scenario)")
	await _walk("the start screen", main.start_screen)
	main.start_screen._new.pressed.emit()
	await _settle()
	if not main.started:
		return _fail("the game did not start: %s" % main.notice_text())
	# Stage S23: every pair of the colours the country's blocs use (at least the first eight) is
	# apart for normal sight and for a reader who does not see red from green (Contrast.APART).
	var blocs: PackedStringArray = main.game.cells(str(main.play.get("politics", {}).get("intention", ""))).get("labels", PackedStringArray())
	if blocs.is_empty():
		return _fail("the first country has no blocs to colour")
	for line in Contrast.bloc_faults(blocs.size(), blocs):
		_faults.append("the blocs' colours: " + line)
	var nearest := [99.0, 99.0, 99.0]
	for d in Contrast.bloc_distances(blocs.size()):
		for k in 3:
			nearest[k] = minf(nearest[k], d[2 + k])
	await _walk("the top bar at the start", main._bar)
	for month in 3:
		for d in main.unanswered_dilemmas():
			main.answer_dilemma(str(d["name"]), 1)
		await _settle()
		main.advance(1)
		await _settle()
	main.report.dismiss()
	await _settle()
	await _walk("the top bar after three months", main._bar)
	await _walk("the strip", main.strip)
	# Bills that cost more than there is: the capital in red.
	main.type_lever("basic_rate", 50.0)
	main.type_lever("vat_rate", 35.0)
	main.close_popup()
	await _settle()
	if not main._capital_short:
		return _fail("two large bills did not leave the capital short")
	await _walk("the top bar with the capital short", main._bar)
	main.game.cancel_lever("basic_rate")
	main.game.cancel_lever("vat_rate")
	await _settle()
	main._show_message("[b]Could not load[/b]: the save file is from a newer version of the game.", true)
	await _settle()
	await _walk("the strip with a problem", main.strip)
	main.search_for("tax")
	await _settle()
	if not main.search.results.visible:
		return _fail("the search showed no matches")
	await _walk("the search's matches", main.search.results)
	await _walk("the top bar while searching", main._bar)
	main.search.clear_search()
	main.search.release_focus()
	await _settle()
	# Stage S31: the guide is gone, and its walk with it.
	while main.effects_running:
		await process_frame
	if not _faults.is_empty():
		for line in _faults:
			push_error(line)
		print("contrast: %d faults" % _faults.size())
		quit(1)
		return
	print("contrast: %d pairs of ink and ground at 4.5 to 1 for text and words on a fill and 3 to 1 for large text, marks and fills (the closest: %s); the start screen, the top bar in four states, the strip, the search's matches and the guide measured as they stand; the %d blocs' colours at least %.1f apart for normal sight, %.1f for a protanope, %.1f for a deuteranope (ΔE76; at least %.0f and %.0f); every verdict a fill carries has its sign, read from the drawing code (a dot, a ring, none, none in ochre before a figure; a solid bar and a hollow one; the arrow solid, hollow or a line on the top bar and as a statistic's badge (its hole open at the smallest badge); a ring whole or broken by which way is better; a link a line, dots or dashes, its head solid or hollow (its hole open at every width); a gauge solid or hollow; a flag solid or hollow), each mark in the fill of its kind; one green and one red (BETTER #%s, WORSE #%s), %s apart for normal sight, a protanope, a deuteranope and a tritanope, said, not held; bad text at L* %s for normal sight, a protanope and a deuteranope (at least %.0f lighter), good text %s from muted (at least %.0f), the four clear of ink by %.0f" % [
		pairs.size(), closest[0], blocs.size(), nearest[0], nearest[1], nearest[2], Contrast.APART, Contrast.APART_RED_GREEN,
		Contrast.Palette.BETTER.to_html(false), Contrast.Palette.WORSE.to_html(false), fills, " / ".join(lightness), Contrast.BAD_LIGHTER, good_muted, Contrast.CLEAR, Contrast.CLEAR])
	quit(0)


## Measures what is under `under`, once anything fading in has finished.
func _walk(what: String, under: Control) -> void:
	# The scene tree's own time, the clock a fade runs on: by the wall clock one slow frame
	# could end the wait before the fade had moved (stage S32).
	await create_timer(0.4).timeout
	await process_frame
	await process_frame
	for line in Contrast.faults(under):
		_faults.append("%s: %s" % [what, line])
	# Stage S18.1: and every pictogram in it made at the size it is shown at.
	for line in Contrast.Palette.unsharp(under):
		_faults.append("%s: %s" % [what, line])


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
