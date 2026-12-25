extends RefCounted
## Colours, type, sizes, boxes and the theme. One place, so every screen agrees.
##
## The Commons green scheme, after the benches and the despatch boxes of the House of
## Commons. A pale green-grey ground, white cards with a hairline edge and a soft shadow, green-black
## ink, Commons green for the plates, the map, the line under the top bar and what is chosen, a
## despatch-box red main button, road-sign yellow for what is waiting.
## Green and red are for verdicts only, always with a mark beside the colour. Titles, node
## labels and big numerals in Jost; text and figures in IBM Plex Sans with tabular figures.
## Icons are white silhouettes from game-icons.net, tinted when drawn.
## tests/contrast_check.gd (through scripts/contrast.gd) holds every pair of ink and ground.

# Grounds.
const PAPER := Color("#eef2ef")  # the ground under the board and every screen
const CARD := Color("#ffffff")  # cards, sheets, popups
const BAR := Color("#ffffff")  # the top bar
const BAR_EDGE := Color("#00513b")  # the line under the top bar: the main green
const FIELD := Color("#ffffff")  # a field to type in
const HOVER := Color("#e7eee9")  # a card or a plain button under the pointer
const PRESSED := Color("#dae4dd")  # a plain button pressed

# Inks. Text in each reaches 4.5 to 1 on every ground above.
const INK := Color("#0e1f18")  # text, rules, edges
const TEXT := INK
const MUTED := Color("#4f5b58")  # captions, units, states
const BLUE := Color("#1d5fa8")  # links (the only blue text: the design lint), a policy's gauge
const LINK_HOVER := Color("#0b3c73")  # a link under the pointer
const LINE := Color("#64716a")  # a thin ink line; disabled words
const RULE := Color("#c4cec8")  # rules between rows, a card's hairline edge
const SHADOW := Color("#0e1f18", 0.14)  # a card's soft shadow

# The main colour, Commons green: the plates, the start screen's map, the line under
# the top bar, the term's arc at the centre, a pledge's ring, the chosen tint. Never text and never a
# verdict. It is held apart from BETTER by hue (a blue-green, 166 degrees in CIELAB, against a
# yellow-green, 137) and by lightness (L* 30 against 46), and it is used only in large or plain
# shapes, never in the dot or the ring before a figure.
const MAIN := Color("#00513b")

# The main action. A deep despatch-box red. It is held apart from WORSE and BAD by
# lightness (L* 28 against 43 and 38) and by use: it fills only the main button, a block with
# white words; WORSE is a small mark and BAD is text.
const PRIMARY := Color("#7f1726")  # Next month, New game: despatch-box red
const PRIMARY_HOVER := Color("#962033")  # the main button under the pointer
const PRIMARY_PRESSED := Color("#66101c")  # the main button pressed
const PRIMARY_INK := Color("#ffffff")  # the main button's words

# Waiting and chosen.
const WAITING := Color("#ffd200")  # a change waiting, a question: road-sign yellow, always with an ink edge
const ASK := WAITING
const PENDING := Color("#5c4f00")  # waiting, as text
const CHOSEN := Color(MAIN, 0.10)  # the chosen row or tab, with its ink edge

# Verdicts: one green and one red (rule 13), each with a mark that is not colour (rule 17).
const GOOD := Color("#44603c")  # good, as text
const BAD := Color("#9a3926")  # bad, as text: lighter than ink for every sight (contrast_check)
const BETTER := Color("#4d7743")  # good, as a fill
const BRICK := Color("#b0412c")
const WORSE := BRICK  # bad, as a fill
const SAGE := Color("#5f7f55")  # the fourth of a chart's lines
## A verdict's text colour by its word, set only through `verdict` and `draw_verdict`.
const VERDICT_INK := {"good": GOOD, "bad": BAD, "neither": INK, "nothing": MUTED, "waiting": PENDING}
## A verdict's drawn mark (a dot, a ring, an arrow, a badge) by its word; ink where there is none.
const VERDICT_FILL := {"good": BETTER, "bad": WORSE}

# The board.
const STEADY := BLUE  # a statistic or link that is neither good nor bad
const MIXED := Color("#8597bb")  # A group's middling approval: slate blue; held apart from BETTER, WORSE, WAITING and NO_FIGURE by contrast_check
const NO_FIGURE := Color("#d3d9d5")  # A group with no figure: pale grey (lighter, so it stays apart from MIXED)
const SERIES := [BLUE, BRICK, Color("#6a4c93"), SAGE]  # a chart's lines, in order

## The spacing scale. Every margin, and every gap between one thing and the next, is nought or
## one of these; a number off it has "off the scale:" and the reason beside it.
## tools/check_client.py reads the scale from this line and holds the scripts to it.
const SPACE := [4, 8, 12, 16, 24, 32]
## The ring round whatever has the keyboard: 2 px, 3 px clear of the control.
const FOCUS := INK

const FONT_SIZE := 15
const SMALL := 14
const CAPS := 13  # tracked capitals for small labels
const TITLE := 26
const FIGURE := 34

## Every size of type in the game, by what the text is, at 100%. A script asks for a
## size by its kind through `type_size` (a label's or a button's: `set_type`), never in pixels of
## its own: tests/text_check.gd reads the scripts for it. What is read at length (cards, sheets,
## the month's report, the strip's line, tooltips, the start screen) grows with the player's size
## of text (`text_scale`, the Menu's "Size of the text"); the kinds in FIXED do not: the top bar
## keeps room for every figure at its widest (rule 26), and a pennant is a flag on the strip, whose
## height the board is laid out under. The board draws its own names at the size its layout gives
## them (web.gd), which the window holds no more of.
const TYPE := {
	"body": FONT_SIZE,  # running words, a table's cell, a button's or a field's words
	"caption": SMALL,  # a caption, a unit, a link, a step, a figure's change, a chart's axis
	"caps": CAPS,  # small tracked capitals: a heading, a fold, a tab, a scale's ends, the House's counts
	"aside": 13,  # the report's few words beside a line's coin
	"tick": 12,  # a word at a tick of a drawn scale (a situation's thresholds)
	"tile": 13,  # a household tile's words (12 at the least, where a line is long)
	"tile_least": 12,
	"action": 16,  # the primary button
	"price": 17,  # Add policy: the verb and the price on a row's button
	"row_name": 19,  # Add policy: a policy's name in its row
	"issue": 16,  # Parliament: an issue's figure since the election
	"lead": 20,  # Parliament: when the next election is
	"subtitle": 22,  # a title inside a sheet (an area of Add policy)
	"verdict": 22,  # a government's verdict ("Majority 4"), a tile's figure, a ledger's total
	"report_head": 24,  # the month's report's heading
	"title": TITLE,  # a card's title
	"sheet_title": 32,  # a sheet's title
	"figure": FIGURE,  # a figure that heads a card in words ("Now", "Not now")
	"headline": 44,  # a card's headline figure
	"display": 64,  # the game's name on the start screen
	"tooltip": SMALL,  # a tooltip's words (they grow on the top bar too)
	"bar_figure": 21,  # the top bar's figures and its date
	"bar_caption": SMALL,  # a change under a figure on the top bar
	"pennant": 14,  # a pennant's words on the strip
}
const FIXED := ["bar_figure", "bar_caption", "pennant"]
## The sizes of text on offer, as factors of TYPE. 150% is the most that every card and
## sheet holds at 1366x768 with the screen at 100% (tests/text_check.gd, folds_check --text).
const TEXT_SIZES := [1.0, 1.15, 1.3, 1.5]
## The size of text applied now (1 for 100%).
static var text_scale := 1.0


## The one place a size of type is given: the size of `kind` (a key of TYPE) in
## pixels, grown by the player's size of text unless the kind is FIXED or `grows` is false (the
## top bar's own theme). At 100% every kind is as it was set before, and none is under 12 px.
static func type_size(kind: String, grows := true) -> int:
	assert(TYPE.has(kind), "no kind of type called " + kind)
	var px: int = TYPE.get(kind, FONT_SIZE)
	if not grows or FIXED.has(kind):
		return px
	return roundi(px * text_scale)


## A label's, a button's, a field's or a rich text's size set by its kind (`type_size`),
## and kept on it (meta "type") so that `retype` sets it again when the size of text changes.
## Returns the control.
static func set_type(control: Control, kind: String) -> Control:
	control.set_meta("type", kind)
	var px := type_size(kind)
	if control is RichTextLabel:
		for key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
			control.add_theme_font_size_override(key, px)
	else:
		control.add_theme_font_size_override("font_size", px)
	return control


## A label set at the size another control's words have now (a price on its button).
static func same_type(control: Control, as_words_of: Control) -> void:
	var px := as_words_of.get_theme_font_size("font_size")
	if not control.has_theme_font_size_override("font_size") or control.get_theme_font_size("font_size") != px:
		control.add_theme_font_size_override("font_size", px)


## Every size set by `set_type` under `root` set again at the size of text now.
static func retype(root: Node) -> void:
	for node in root.find_children("*", "Control", true, false):
		if node.has_meta("type"):
			set_type(node, str(node.get_meta("type")))
	if root is Control and root.has_meta("type"):
		set_type(root, str(root.get_meta("type")))


## A length that grows with the text (a card's width, a column's, a drawn scale's room
## for its words): `px` at 100%, in ems of the size of text. Whole pixels.
static func em(px: float) -> float:
	return roundf(px * text_scale)

const TEXT_FILE := preload("res://fonts/IBMPlexSans.ttf")
const DISPLAY_FILE := preload("res://fonts/Jost.ttf")
## The four marks the faces lack (the close cross and the folds' triangles), from
## DejaVu Sans. They came from the computer's own fonts, and a browser has none.
const MARKS_FILE := preload("res://fonts/Marks.ttf")

static var _fonts := {}  # file -> weight -> spacing -> font


## A font at a weight, with tabular figures so columns of numbers line up.
## Kept by file, weight and spacing in nested tables, so a call from a drawing builds
## no string to look it up.
static func font(file: FontFile, weight: int, spacing := 0) -> FontVariation:
	var by_spacing := _kept(file, weight)
	var known: FontVariation = by_spacing.get(spacing)
	if known != null:
		return known
	var ts := TextServerManager.get_primary_interface()
	var f := FontVariation.new()
	f.base_font = file
	f.variation_opentype = {ts.name_to_tag("wght"): weight}
	f.opentype_features = {ts.name_to_tag("tnum"): 1}
	f.fallbacks = [MARKS_FILE]
	if spacing != 0:
		f.spacing_glyph = spacing
	by_spacing[spacing] = f
	return f


## The table of fonts kept for one file and weight, by spacing.
static func _kept(file: Object, weight: int) -> Dictionary:
	if not _fonts.has(file):
		_fonts[file] = {}
	var by_weight: Dictionary = _fonts[file]
	if not by_weight.has(weight):
		by_weight[weight] = {}
	return by_weight[weight]


static func text(weight := 400) -> FontVariation:
	return font(TEXT_FILE, weight)


static func display(weight := 500, spacing := 0) -> FontVariation:
	return font(DISPLAY_FILE, weight, spacing)


## The display face for words set along a curve. Each letter there is turned to
## the curve, and a letter's ordinary picture, made for the pixel grid upright, goes soft when
## turned; this copy of the face is drawn from distance fields, which stay sharp at any angle
## and size. Upright text keeps the ordinary pictures, which are crisper at small sizes.
static var _turned_file: FontFile


static func display_turned(weight := 600, spacing := 2) -> FontVariation:
	if _turned_file == null:
		_turned_file = FontFile.new()
		_turned_file.data = DISPLAY_FILE.data
		_turned_file.multichannel_signed_distance_field = true
		_turned_file.msdf_pixel_range = 10
		_turned_file.msdf_size = 48
		_turned_file.resource_path = ""
	var by_spacing := _kept(_turned_file, weight)
	var known: FontVariation = by_spacing.get(spacing)
	if known != null:
		return known
	var ts := TextServerManager.get_primary_interface()
	var f := FontVariation.new()
	f.base_font = _turned_file
	f.variation_opentype = {ts.name_to_tag("wght"): weight}
	if spacing != 0:
		f.spacing_glyph = spacing
	by_spacing[spacing] = f
	return f


## A card: white, a hairline edge and a soft shadow below. `shadow` is how far the
## card stands off the ground (the shadow's blur is twice it); `border` 0 drops the edge.
static func card(margin := 24, shadow := 6, border := 1, colour := CARD) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = RULE
	box.set_border_width_all(1 if border > 0 else 0)
	box.set_content_margin_all(margin)
	if shadow > 0:
		box.shadow_color = SHADOW
		box.shadow_size = 2 * shadow
		box.shadow_offset = Vector2(0, maxf(2.0, shadow / 2.0))
	box.anti_aliasing = false
	return box


## A flat box: a fill, an edge `width` px wide, margins. No box casts a hard shadow
## (`_shadow` is kept so callers need not change), and a visible edge is a hairline: a wider
## one is asked for only by a caller that sets it after (a chosen row's left edge, a tab's foot).
static func _flat(bg: Color, border: Color, width := 1, margin_h := 12, margin_v := 4, _shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(mini(width, 1) if border != bg else width)
	box.content_margin_left = margin_h
	box.content_margin_right = margin_h
	box.content_margin_top = margin_v
	box.content_margin_bottom = margin_v
	box.anti_aliasing = false
	return box


## The ring round whatever has the keyboard, the same on every control.
static func focus_ring() -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.border_color = FOCUS
	ring.set_expand_margin_all(3)
	ring.anti_aliasing = false
	return ring


## For a control whose kind draws no ring of its own in this engine (a slider
## only brightens its grabber): the ring, drawn over it while it has the keyboard.
static func ring_when_focused(control: Control) -> void:
	var ring := focus_ring()
	control.set_meta("focus_drawn", true)
	control.focus_entered.connect(control.queue_redraw)
	control.focus_exited.connect(control.queue_redraw)
	control.draw.connect(func() -> void:
		if control.has_focus():
			control.draw_style_box(ring, Rect2(Vector2.ZERO, control.size)))


## The row chosen in a list (a menu, the search's matches): the chosen tint, with
## an ink edge down its left so it is told from its neighbours by more than a tint.
static func chosen_row(margin_h := 8, margin_v := 4) -> StyleBoxFlat:
	var row := _flat(CHOSEN, INK, 0, margin_h, margin_v)
	row.border_width_left = 3
	return row


static func _empty(margin_h := 4, margin_v := 4) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = margin_h
	box.content_margin_right = margin_h
	box.content_margin_top = margin_v
	box.content_margin_bottom = margin_v
	return box


static func _button_states(theme: Theme, type: String, normal: StyleBox, hover: StyleBox, pressed: StyleBox,
		disabled: StyleBox, text_colour: Color, text_hover: Color, text_disabled: Color) -> void:
	theme.set_stylebox("normal", type, normal)
	theme.set_stylebox("hover", type, hover)
	theme.set_stylebox("pressed", type, pressed)
	theme.set_stylebox("hover_pressed", type, pressed)
	theme.set_stylebox("disabled", type, disabled)
	for key in ["font_color", "font_focus_color"]:
		theme.set_color(key, type, text_colour)
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(key, type, text_hover)
	theme.set_color("font_disabled_color", type, text_disabled)
	for key in ["icon_normal_color", "icon_focus_color"]:
		theme.set_color(key, type, text_colour)
	for key in ["icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		theme.set_color(key, type, text_hover)
	theme.set_color("icon_disabled_color", type, text_disabled)


## A small square drawn in ink: ticked, an ink block inside.
static func _box_icon(ticked: bool, size := 18) -> Texture2D:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(0, 0, size, size), INK)
	image.fill_rect(Rect2i(2, 2, size - 4, size - 4), CARD)
	if ticked:
		image.fill_rect(Rect2i(5, 5, size - 10, size - 10), INK)
	return ImageTexture.create_from_image(image)


## A small solid triangle, pointing down (menus) or up/down (spin boxes).
static func _triangle(size: int, up: bool, colour: Color) -> Texture2D:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in size:
		var row := (size - 1 - y) if up else y
		var half := int((size - 1 - row) * 0.5)
		for x in range(size / 2 - half, size / 2 + half + 1):
			if row < size * 0.7 and x >= 0 and x < size:
				image.set_pixel(x, y if not up else y, colour)
	return ImageTexture.create_from_image(image)


## Every size of type the theme gives, by its kind (`type_size`): grown by the size of
## text, or not (`grows` false: the top bar's own theme). Called again when the size of text
## changes: a theme changed in place lays out again everything under it.
static func size_theme(theme: Theme, grows := true) -> void:
	theme.default_font_size = type_size("body", grows)
	for item in [["Primary", "action"], ["Quiet", "body"], ["Segment", "body"], ["Link", "caption"], ["Fold", "caps"], ["Tab", "caps"],
			["Step", "caption"], ["Title", "title"], ["Figure", "figure"], ["Heading", "caps"], ["Muted", "caption"]]:
		theme.set_font_size("font_size", item[0], type_size(item[1], grows))
	theme.set_font_size("font_size", "TooltipLabel", type_size("tooltip"))  # a tooltip grows wherever it stands


## `grows` false for the top bar's own theme, whose words keep their size.
static func make_theme(grows := true) -> Theme:
	var theme := Theme.new()
	var body := text(400)
	var strong := text(600)
	theme.default_font = body
	for type in ["Label", "LineEdit", "PopupMenu", "CheckBox", "TooltipLabel", "OptionButton"]:
		theme.set_color("font_color", type, INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_font("bold_font", "RichTextLabel", strong)
	theme.set_font("normal_font", "RichTextLabel", body)
	theme.set_color("selection_color", "RichTextLabel", CHOSEN)
	theme.set_color("font_selected_color", "LineEdit", INK)
	theme.set_color("font_uneditable_color", "LineEdit", INK)
	theme.set_color("selection_color", "LineEdit", CHOSEN)
	theme.set_color("caret_color", "LineEdit", INK)

	# Buttons: white with a hairline ink edge. What has the keyboard wears the ring.
	var focus := focus_ring()
	for type in ["Button", "MenuButton", "OptionButton", "LinkButton", "RichTextLabel"]:
		theme.set_stylebox("focus", type, focus)
	theme.set_font("font", "Button", text(500))
	# 8 px above and below the words: with a line of 15 px type a button is 37 px tall, over the
	# 32 px a target needs (4 px made it 29).
	_button_states(theme, "Button", _flat(CARD, INK, 2, 12, 8, 3), _flat(HOVER, INK, 2, 12, 8, 3),
		_flat(PRESSED, INK, 2, 12, 8, 0), _flat(PAPER, LINE, 2, 12, 8, 0), INK, INK, LINE)
	# Primary: the one main action (Next month): despatch-box red, white words.
	theme.set_type_variation("Primary", "Button")
	_button_states(theme, "Primary", _flat(PRIMARY, PRIMARY, 2, 16, 8, 0), _flat(PRIMARY_HOVER, PRIMARY_HOVER, 2, 16, 8, 0),
		_flat(PRIMARY_PRESSED, PRIMARY_PRESSED, 2, 16, 8, 0), _flat(PRESSED, PRESSED, 2, 16, 8, 0), PRIMARY_INK, PRIMARY_INK, MUTED)
	# When it cannot be pressed, the main button is grey with muted words. contrast.gd holds the words at
	# 4.5 to 1.
	theme.set_font("font", "Primary", display(600, 1))
	# Segment: a run of months joined to the main button (3 mo, 1 yr): a pale field,
	# ink words, no edge, the same height as the main button.
	theme.set_type_variation("Segment", "Button")
	_button_states(theme, "Segment", _flat(HOVER, HOVER, 2, 12, 8), _flat(PRESSED, PRESSED, 2, 12, 8),
		_flat(RULE, RULE, 2, 12, 8), _flat(HOVER, HOVER, 2, 12, 8), INK, INK, LINE)
	theme.set_font("font", "Segment", display(500, 1))
	# Quiet: secondary actions on the top bar, text with an ink edge only on hover.
	theme.set_type_variation("Quiet", "Button")
	_button_states(theme, "Quiet", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8, 8), _flat(Color(INK, 0.06), INK, 2, 8, 8),
		_flat(Color(INK, 0.12), INK, 2, 8, 8), _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8, 8), INK, INK, LINE)
	theme.set_font("font", "Quiet", display(500, 1))
	theme.set_constant("h_separation", "Quiet", 8)
	theme.set_constant("icon_max_width", "Quiet", 20)
	# Link: an action inside a card ("Undo", "Back"): blue text.
	theme.set_type_variation("Link", "Button")
	# Underlined on hover, so every link answers the pointer.
	# Nothing at a link's sides, so its words start and end where the plain text
	# above and below them does (4 px each side set every link 4 px off its neighbours).
	var underline := _flat(Color(0, 0, 0, 0), LINK_HOVER, 0, 0, 4)
	underline.border_width_bottom = 1
	_button_states(theme, "Link", _empty(0, 4), underline, underline, _empty(0, 4), BLUE, LINK_HOVER, LINE)
	theme.set_font("font", "Link", text(600))
	# A link in a table's row, with no more room above and below than its text.
	theme.set_type_variation("LinkRow", "Link")
	var row_line := _flat(Color(0, 0, 0, 0), LINK_HOVER, 0, 0, 0)
	row_line.border_width_bottom = 1
	_button_states(theme, "LinkRow", _empty(0, 0), row_line, row_line, _empty(0, 0), BLUE, LINK_HOVER, LINE)
	# A line of the month's report, or a row in a sheet: a tint under the pointer.
	theme.set_type_variation("ReportLine", "Button")
	_button_states(theme, "ReportLine", _empty(8, 4), _flat(Color(INK, 0.07), Color(0, 0, 0, 0), 0, 8, 4),
		_flat(Color(INK, 0.13), Color(0, 0, 0, 0), 0, 8, 4), _empty(8, 4), INK, INK, MUTED)
	theme.set_font("font", "ReportLine", text(500))
	# Chip: a figure on the top bar that opens its popup.
	theme.set_type_variation("Chip", "Button")
	_button_states(theme, "Chip", _empty(8, 4), _flat(Color(INK, 0.06), Color(INK, 0.0), 0, 8, 4),
		_flat(Color(INK, 0.12), Color(INK, 0.0), 0, 8, 4), _empty(8, 4), INK, INK, INK)

	# The heading of a section that opens and closes: tracked capitals in ink.
	theme.set_type_variation("Fold", "Button")
	var fold_hover := _flat(Color(INK, 0.06), Color(0, 0, 0, 0), 0, 0, 4)
	fold_hover.expand_margin_left = 4  # the tint under the pointer reaches past the words; the words stay on the text's edge
	fold_hover.expand_margin_right = 4
	_button_states(theme, "Fold", _empty(0, 4), fold_hover, fold_hover, _empty(0, 4), INK, INK, MUTED)
	theme.set_font("font", "Fold", display(600, 1))

	# A tab, one of a row of sections of which one shows (Parliament's): tracked
	# capitals as a fold's heading; the one chosen wears the chosen row's tint, its ink
	# edge along the foot where the row's is down its left, so it reads as chosen without colour.
	theme.set_type_variation("Tab", "Button")
	var tab_chosen := _flat(CHOSEN, INK, 0, 12, 8)
	tab_chosen.border_width_bottom = 3
	_button_states(theme, "Tab", _empty(12, 8), _flat(Color(INK, 0.06), Color(0, 0, 0, 0), 0, 12, 8),
		tab_chosen, _empty(12, 8), INK, INK, MUTED)
	theme.set_font("font", "Tab", display(600, 1))

	# A step of a level policy's control: white, the step chosen in ink.
	theme.set_type_variation("Step", "Button")
	# 4 px each side, so five steps across a popup each hold two words on one line.
	_button_states(theme, "Step", _flat(CARD, INK, 2, 4, 8, 2), _flat(HOVER, INK, 2, 4, 8, 2),
		_flat(INK, INK, 2, 4, 8, 0), _flat(PAPER, LINE, 2, 4, 8, 0), INK, INK, LINE)
	for key in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(key, "Step", CARD)
	theme.set_font("font", "Step", text(500))

	# Text styles.
	theme.set_type_variation("Title", "Label")
	theme.set_font("font", "Title", display(500))
	theme.set_type_variation("Figure", "Label")
	theme.set_font("font", "Figure", display(500))
	theme.set_type_variation("Heading", "Label")  # small tracked capitals over a section
	theme.set_font("font", "Heading", display(600, 1))
	theme.set_color("font_color", "Heading", MUTED)
	theme.set_type_variation("Muted", "Label")
	theme.set_color("font_color", "Muted", MUTED)

	theme.set_stylebox("panel", "PanelContainer", _empty(0, 0))
	theme.set_type_variation("Card", "PanelContainer")
	theme.set_stylebox("panel", "Card", card())

	# Fields: white, a hairline ink edge; with the keyboard, the ring every control wears.
	var field := _flat(FIELD, INK, 2, 8, 4)
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", focus)  # drawn over the field's own box
	theme.set_stylebox("read_only", "LineEdit", _flat(PAPER, LINE, 2, 8, 4))
	theme.set_color("clear_button_color", "LineEdit", MUTED)  # the cross could hardly be seen
	theme.set_color("clear_button_color_pressed", "LineEdit", INK)
	theme.set_font("font", "LineEdit", text(500))

	# Sliders: a light track 6 px thick, the filled part in ink, a round handle.
	# Ink, since a green fill beside a card's green bars read as a verdict.
	var track := StyleBoxFlat.new()
	track.bg_color = RULE
	track.set_corner_radius_all(3)
	track.content_margin_top = 3  # off the scale: half the track's own thickness, not a gap
	track.content_margin_bottom = 3  # off the scale: as above
	var filled := StyleBoxFlat.new()
	filled.bg_color = INK
	filled.set_corner_radius_all(3)
	filled.content_margin_top = 3  # off the scale: as the track
	filled.content_margin_bottom = 3  # off the scale: as the track
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", filled)
	theme.set_stylebox("grabber_area_highlight", "HSlider", filled)
	theme.set_icon("grabber", "HSlider", _grabber(false))
	theme.set_icon("grabber_highlight", "HSlider", _grabber(true))
	# A slider draws no "focus" box in this engine: Palette.ring_when_focused draws its ring.

	# Menus, tooltips, option buttons.
	theme.set_stylebox("panel", "PopupMenu", card(8, 4))
	# The row the pointer or the arrows are on: the chosen tint, edged so it can be
	# told from its neighbours without the colour.
	theme.set_stylebox("hover", "PopupMenu", chosen_row())
	theme.set_constant("v_separation", "PopupMenu", 12)  # rows of 32 px
	theme.set_color("font_hover_color", "PopupMenu", INK)
	theme.set_color("font_disabled_color", "PopupMenu", MUTED)
	theme.set_color("font_separator_color", "PopupMenu", MUTED)
	theme.set_stylebox("panel", "TooltipPanel", _flat(INK, INK, 0, 12, 8))
	theme.set_color("font_color", "TooltipLabel", CARD)
	theme.set_icon("arrow", "OptionButton", _triangle(12, false, INK))
	theme.set_constant("arrow_margin", "OptionButton", 12)  # clear of the edge
	for type in ["CheckBox", "PopupMenu"]:
		theme.set_icon("checked", type, _box_icon(true))
		theme.set_icon("unchecked", type, _box_icon(false))
		theme.set_icon("radio_checked", type, _box_icon(true))
		theme.set_icon("radio_unchecked", type, _box_icon(false))
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		theme.set_stylebox(state, "CheckBox", _empty(4, 4))
	var box_focus := focus_ring()
	box_focus.set_expand_margin_all(0)  # a check box's ring is its own outline: its row has no room round it
	theme.set_stylebox("focus", "CheckBox", box_focus)
	theme.set_constant("h_separation", "CheckBox", 8)

	for type in ["HSeparator", "VSeparator"]:
		var rule := StyleBoxLine.new()
		rule.color = RULE
		rule.thickness = 1
		rule.vertical = type == "VSeparator"
		theme.set_stylebox("separator", type, rule)
	for type in ["VScrollBar", "HScrollBar"]:
		# A scroll bar that is seen: an 8 px lane in the rule's grey, a rounded handle in
		# the thin line's grey (3 to 1 on the card), ink under the pointer. It was a faint 6 px handle.
		var lane := StyleBoxFlat.new()
		lane.bg_color = Color(RULE, 0.6)
		lane.set_corner_radius_all(4)
		lane.set_content_margin_all(4)  # half the bar's thickness
		var grab := StyleBoxFlat.new()
		grab.bg_color = LINE
		grab.set_corner_radius_all(4)
		grab.set_content_margin_all(4)  # as the lane
		var grab_on := grab.duplicate()
		grab_on.bg_color = INK
		theme.set_stylebox("scroll", type, lane)
		theme.set_stylebox("grabber", type, grab)
		theme.set_stylebox("grabber_highlight", type, grab_on)
		theme.set_stylebox("grabber_pressed", type, grab_on)
	# Spin boxes: the field only, with small ink arrows.
	theme.set_icon("updown", "SpinBox", _updown())
	size_theme(theme, grows)
	return theme


## A slider's handle: a white disc with an ink edge, 20 px; under the pointer its
## middle is ink. Each pixel is shaded by how much of it the disc covers.
static func _grabber(hot: bool) -> Texture2D:
	var size := 20
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size, size) / 2.0
	for y in size:
		for x in size:
			var d := (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(centre)
			var outer := clampf(size / 2.0 - d, 0.0, 1.0)
			var inner := clampf(size / 2.0 - 2.0 - d, 0.0, 1.0)
			var middle := clampf(5.0 - d, 0.0, 1.0) if hot else 0.0
			var fill := CARD.lerp(INK, middle)
			var colour := INK.lerp(fill, inner)
			image.set_pixel(x, y, Color(colour, outer))
	return ImageTexture.create_from_image(image)


static func _updown() -> Texture2D:
	var w := 12
	var h := 20
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for row in 5:
		for x in range(w / 2 - row, w / 2 + row):
			image.set_pixel(x, 3 + row, INK)
			image.set_pixel(x, h - 4 - row, INK)
	return ImageTexture.create_from_image(image)


## A row of controls, `between` px between them.
static func hbox(between: int, name := "") -> HBoxContainer:
	return _spaced(HBoxContainer.new(), between, name)


## A column of controls, `between` px between them.
static func vbox(between: int, name := "") -> VBoxContainer:
	return _spaced(VBoxContainer.new(), between, name)


static func _spaced(box: BoxContainer, between: int, name: String) -> BoxContainer:
	if name != "":
		box.name = name
	box.add_theme_constant_override("separation", between)
	return box


## A table of `columns`, `across` px between its columns and `down` px between its rows.
static func grid(columns: int, across: int, down: int, name := "") -> GridContainer:
	var table := GridContainer.new()
	if name != "":
		table.name = name
	table.columns = columns
	table.add_theme_constant_override("h_separation", across)
	table.add_theme_constant_override("v_separation", down)
	return table


## A label of `words`, in the theme's `variation` of a label when one is given.
static func label(words: String, variation := "") -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = variation
	return made


## A button of `words` in one of the theme's variations.
static func button(words: String, variation: String) -> Button:
	var made := Button.new()
	made.text = words
	made.theme_type_variation = variation
	return made


## An empty place `wide` by `tall` px.
static func gap(wide: float, tall := 0.0) -> Control:
	var made := Control.new()
	made.custom_minimum_size = Vector2(wide, tall)
	return made


## An empty place that takes the room left in its row.
static func stretch() -> Control:
	var made := Control.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


## A pictogram shown whole in a square of `px`.
static func picture(texture: Texture2D, px: int) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.custom_minimum_size = Vector2(px, px)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return made


## Takes every child out of `node` and frees it.
static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## A small block of one flat colour that marks a line or a row as a party's.
static func square(colour: Color, size := Vector2(10, 10)) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = colour
	rect.custom_minimum_size = size
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rect


## The ground the board and every screen sits on: a full-rect node of one flat colour.
## No grain, no vignette, so no shader.
## A faint paper grain over it (the owner's decision 5), from the engine's own noise,
## tiled. The tile is made once and kept; the grain is a still picture, so it costs no time by
## the frame. Cards and sheets stand on it in plain white.
static func paper() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = PAPER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grain := TextureRect.new()
	grain.name = "grain"
	grain.texture = paper_grain()
	grain.stretch_mode = TextureRect.STRETCH_TILE
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.add_child(grain)
	return rect


## How dark the grain is at its darkest, as ink over the paper: faint enough that the
## ground stays one light grey to the eye and every word on it reads as before.
const GRAIN := 0.04
## The tile's side. At 256 px a soft mottle in it read as a blotch repeating across the
## start screen; the tile is larger now and holds fine grain only, so no shape in it is large
## enough to be seen again.
const GRAIN_TILE := 512
static var _grain: Texture2D = null
static var _grain_image: Image = null


## The paper's grain, a tile that repeats without a seam: fine fibre (noise a few pixels
## across) with a little texture a little larger, in ink at no more than GRAIN.
static func paper_grain() -> Texture2D:
	if _grain != null:
		return _grain
	var fibre := FastNoiseLite.new()
	fibre.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	fibre.frequency = 0.4
	fibre.fractal_type = FastNoiseLite.FRACTAL_NONE
	fibre.seed = 7
	var tooth := FastNoiseLite.new()
	tooth.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tooth.frequency = 0.08
	tooth.fractal_type = FastNoiseLite.FRACTAL_NONE
	tooth.seed = 11
	var fine := fibre.get_seamless_image(GRAIN_TILE, GRAIN_TILE).get_data()
	var mid := tooth.get_seamless_image(GRAIN_TILE, GRAIN_TILE).get_data()
	# Ink in every pixel, its alpha from the noise; written as bytes, once.
	var ink := [roundi(INK.r * 255.0), roundi(INK.g * 255.0), roundi(INK.b * 255.0)]
	var data := PackedByteArray()
	data.resize(GRAIN_TILE * GRAIN_TILE * 4)
	var top := GRAIN * 255.0
	for i in GRAIN_TILE * GRAIN_TILE:
		var v := (0.75 * fine[i] + 0.25 * mid[i]) / 255.0
		data[i * 4] = ink[0]
		data[i * 4 + 1] = ink[1]
		data[i * 4 + 2] = ink[2]
		data[i * 4 + 3] = roundi(top * clampf((v - 0.35) / 0.65, 0.0, 1.0))
	var image := Image.create_from_data(GRAIN_TILE, GRAIN_TILE, false, Image.FORMAT_RGBA8, data)
	_grain_image = image
	_grain = ImageTexture.create_from_image(image)
	return _grain


## The grain's tile as an image (for the checks: how dark it is).
static func paper_grain_image() -> Image:
	paper_grain()
	return _grain_image


## An icon from client/icons by name (game-icons.net silhouettes, drawn white so a colour
## can tint them). With `px`, made at that many pixels across (see `sized`);
## without, the picture as its file has it, for a caller that hands it on to be sized where it
## is drawn. A name that has none gets the neutral mark (a plain ring), not another
## kind's pictogram: the cog is a policy's, the crossed arrows a situation's ("policy" and
## "indicator" ask for them by name).
static func icon(name: String, px := 0) -> Texture2D:
	var path := "res://icons/%s.svg" % name
	var picture: Texture2D = load(path) if name != "" and ResourceLoader.exists(path) else neutral_mark()
	return sized(picture, px) if px > 0 else picture


## The mark for a thing with no pictogram of its own: a ring, drawn white as the
## pictograms are, 512 units across as they are, so it is tinted and sized as they are.
const NEUTRAL_MARK := "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 512 512\"><circle cx=\"256\" cy=\"256\" r=\"150\" fill=\"none\" stroke=\"#fff\" stroke-width=\"64\"/></svg>"
static var _neutral: Texture2D = null


static func neutral_mark() -> Texture2D:
	if _neutral == null:
		_neutral = DPITexture.create_from_string(NEUTRAL_MARK, 1.0)
	return _neutral


## A pictogram at the size it is drawn. The files are vector drawings 512 units
## across, imported as scalable textures. One made here at `px` is drawn from the vectors at exactly `px` pixels, times the
## screen's own scale, and kept: the same picture at the same size is made once.
## Kept by drawing, then by size, so a call from a drawing builds no string.
static var _sized := {}  # drawing -> px -> picture


static func sized(picture: Texture2D, px: int) -> Texture2D:
	if picture == null or px <= 0 or not picture is DPITexture:
		return picture
	var drawing: DPITexture = picture.get_meta("drawing") if picture.has_meta("drawing") else picture
	if not _sized.has(drawing):
		_sized[drawing] = {}
	var by_px: Dictionary = _sized[drawing]
	var known: Texture2D = by_px.get(px)
	if known != null:
		return known
	var across := float(drawing.get_width()) / maxf(drawing.base_scale, 0.001)
	var made := DPITexture.create_from_string(drawing.get_source(), float(px) / maxf(across, 1.0))
	made.set_meta("drawing", drawing)
	by_px[px] = made
	return made


## For the checks: every pictogram under `root` that is on screen at a size other than the
## one it was made at (a 512-pixel drawing in a 20-pixel button, say), as lines of words.
static func unsharp(root: Control) -> PackedStringArray:
	var out := PackedStringArray()
	var controls: Array = root.find_children("*", "Control", true, false)
	controls.append(root)
	for c in controls:
		var control := c as Control
		if not control.is_visible_in_tree():
			continue
		var picture: Texture2D = null
		var shown := 0.0
		if control is TextureRect:
			picture = (control as TextureRect).texture
			shown = minf(control.size.x, control.size.y)
		elif control is Button:
			picture = (control as Button).icon
			var cap := control.get_theme_constant("icon_max_width")
			shown = float(cap) if cap > 0 and picture != null else (float(picture.get_width()) if picture != null else 0.0)
		if picture == null or not picture is DPITexture:
			continue
		if absf(float(picture.get_width()) - shown) > 1.0:
			out.append("the pictogram of %s is made at %d px and shown at %.0f" % [control.name, picture.get_width(), shown])
	return out


## Ink rules between the rows of a table laid out as a GridContainer.
## The rows are counted as the grid lays them out, from the cells that show (a cell
## hidden takes no place in it: a table that leaves columns out kept its rules by the old count).
static func rule_rows(grid: GridContainer) -> void:
	grid.sort_children.connect(grid.queue_redraw)
	grid.draw.connect(func() -> void:
		var gap := grid.get_theme_constant("v_separation")
		var cells: Array[Control] = []
		for child in grid.get_children():
			if child is Control and (child as Control).visible:
				cells.append(child)
		var count := cells.size()
		for start in range(0, count, grid.columns):
			var bottom := 0.0
			for i in range(start, mini(start + grid.columns, count)):
				bottom = maxf(bottom, cells[i].position.y + cells[i].size.y)
			if bottom > 0.0 and start + grid.columns < count:
				var y := floorf(bottom + gap / 2.0) + 0.5
				grid.draw_line(Vector2(0, y), Vector2(grid.size.x, y), RULE, 1.0))


## A section under a heading that opens and closes it (▸ shut, ▾ open). Of the
## sections side by side in one box only one is open at a time, so a popup keeps its height;
## an open or close asks the popup to fit itself again.
## With `later`, a fold that starts shut keeps what its body holds out of the tree
## until it is first opened: a card's shut folds were most of its parts, and they entered the
## tree on every opening. The body itself stays the fold's second child.
static func fold(title: String, body: Control, open := false, later := false) -> VBoxContainer:
	var box := vbox(8, "fold_" + title.to_lower().replace(" ", "_").replace(",", ""))
	var head := Button.new()
	head.theme_type_variation = "Fold"
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(head)
	box.add_child(body)
	var shelf: Shelf = null
	if later and not open and body.get_child_count() > 0:
		shelf = Shelf.new()
		for child in body.get_children():
			body.remove_child(child)
			shelf.node.add_child(child)
		box.set_meta("shelf", shelf)  # freed with the fold, and what it holds with it
	var show := func(on: bool) -> void:
		if on and shelf != null and shelf.node.get_child_count() > 0:
			for child in shelf.node.get_children():
				shelf.node.remove_child(child)
				body.add_child(child)
			retype(body)  # the size of text may have changed since it was built
		body.visible = on
		head.text = ("▼   " if on else "▶   ") + title.to_upper()
	show.call(open)
	box.set_meta("fold", show)
	head.pressed.connect(func() -> void:
		var on := not body.visible
		if on and box.get_parent() != null:
			for other in box.get_parent().get_children():
				if other != box and other.has_meta("fold"):
					(other.get_meta("fold") as Callable).call(false)
		show.call(on)
		if box.is_inside_tree():
			box.get_tree().call_group("popups", "relayout"))
	return box


## Where a shut fold keeps its parts out of the tree. They are freed with it.
class Shelf extends RefCounted:
	var node := Node.new()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(node):
			node.free()


## The head of one of the model's descriptions: what it says up to its first colon
## or full stop ("Duty on petrol and diesel, in pence a litre", not the history after it).
static func lead(words: String) -> String:
	var cut := words.length()
	for mark in [": ", ". "]:
		var at := words.find(mark)
		if at > 0:
			cut = mini(cut, at)
	return words.left(cut).trim_suffix(".")


## Marks a label as the model's own words (a description), not a note of the
## client's.
static func content(label: Control) -> Control:
	label.set_meta("content", true)
	return label


## Good, bad and neither told apart without colour. For a reader who does not see
## red from green the deep red of BAD is the ink the words around it are set in (L* 15 against
## 16 as a protanope sees them) and the green of GOOD is the muted grey of a caption (L* 38
## against 38): within the lightness text may have on the paper there is room for ink and one
## other level, not three. So a change's figure wears the badge's own shapes at text size
## before its sign: a solid dot for the better, a hollow ring for the worse (rule 17: hollow is
## for the worse), nothing for neither. One rule, set here with the colour, for every figure
## that says good or bad; a script never sets GOOD or BAD as a font colour itself.
##
## `tone`: "good", "bad", "neither" (ink), "nothing" (a muted nought) or "waiting" (the yellow of
## a change waiting); anything else is "neither". The mark stands before the label's first
## letter: a label set to the left keeps room for it at its left edge (whatever its tone, so a
## column of figures starts in one line), and one set to the right or the middle needs that
## room beside its words (MARK_ROOM; a column's width or the gap before it). Call it after the
## label's alignment is set. Returns the label.
static func verdict(label: Label, tone: String) -> Label:
	tone = tone if VERDICT_INK.has(tone) else "neither"
	label.add_theme_color_override("font_color", VERDICT_INK[tone])
	var was := str(label.get_meta("verdict", ""))
	label.set_meta("verdict", tone)
	if not label.has_meta("verdict_drawn"):
		label.set_meta("verdict_drawn", true)
		if label.horizontal_alignment in [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_FILL]:
			var size_px := label.get_theme_font_size("font_size") if label.has_theme_font_size_override("font_size") else type_size("body")
			var room: StyleBox = label.get_theme_stylebox("normal").duplicate() if label.has_theme_stylebox_override("normal") else StyleBoxEmpty.new()
			room.content_margin_left = maxf(room.content_margin_left, 0.0) + mark_room(size_px)
			label.add_theme_stylebox_override("normal", room)
		label.draw.connect(func() -> void: _mark_label(label))
	if was != tone:
		label.queue_redraw()
	return label


## The verdict a label was given by `verdict` ("" when none): for the checks.
static func verdict_of(label: Control) -> String:
	return str(label.get_meta("verdict", "")) if label != null else ""


## The room a verdict's mark takes before words of `size_px`: the mark and the gap
## after it (12 px for text of 12 to 18 px, on the scale).
static func mark_room(size_px: int) -> float:
	return maxf(12.0, ceilf(mark_radius(size_px) * 2.0 + mark_gap(size_px)))


static func mark_radius(size_px: int) -> float:
	return maxf(3.0, size_px * 0.24)


static func mark_gap(size_px: int) -> float:
	return maxf(4.0, roundf(size_px * 0.25))


## The mark itself, centred at `centre`, for words of `size_px`: a solid dot for
## "good", a hollow ring for "bad", nothing for anything else.
## In the verdict's fill (`mark_fill`), not its text shade: a drawn mark is a fill, in
## the hue family of its figure (rule 13). Both stand on cards and the ground at 3 to 1.
static func draw_mark(canvas: CanvasItem, centre: Vector2, size_px: int, tone: String) -> void:
	var r := mark_radius(size_px)
	var kind := mark_kind(tone)
	if kind == "dot":
		canvas.draw_circle(centre, r, mark_fill(tone), true, -1.0, true)
	elif kind == "ring":
		var edge := maxf(1.5, r * 0.42)
		canvas.draw_arc(centre, r - edge / 2.0, 0.0, TAU, 24, mark_fill(tone), edge, true)


## The colour a verdict's drawn mark takes (a dot, a ring, an arrow, a badge): the fill
## of its kind, BETTER or WORSE, and ink for neither. For the drawing and the checks.
static func mark_fill(tone: String) -> Color:
	return VERDICT_FILL.get(tone, INK)


## The mark a verdict wears: "dot" (the better), "ring" (the worse) or "" (neither,
## nothing, a change waiting). For the drawing and the checks (tests/contrast_check.gd).
static func mark_kind(tone: String) -> String:
	return {"good": "dot", "bad": "ring"}.get(tone, "")


## Words drawn on a canvas in a verdict's colour with its mark before them, as
## `verdict` sets a label: `at` is where `draw_string` would put the words (their baseline),
## and the mark stands before the words' first letter, wherever `align` puts it in `width`.
## A caller drawing words to the left leaves `mark_room` before them.
static func draw_verdict(canvas: CanvasItem, font: Font, at: Vector2, words: String, align := HORIZONTAL_ALIGNMENT_LEFT,
		width := -1.0, size_px := -1, tone := "neither") -> void:
	tone = tone if VERDICT_INK.has(tone) else "neither"
	size_px = size_px if size_px > 0 else type_size("body")  # the body's size, by default
	canvas.draw_string(font, at, words, align, width, size_px, VERDICT_INK[tone])
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var x := at.x
	if width > 0.0 and align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = at.x + width - wide
	elif width > 0.0 and align == HORIZONTAL_ALIGNMENT_CENTER:
		x = at.x + (width - wide) / 2.0
	draw_mark(canvas, Vector2(x - mark_gap(size_px) - mark_radius(size_px), _mark_y(font, at.y, size_px)), size_px, tone)


## The height of a mark's centre for words on `baseline`: the middle of the figures (their
## height is the capitals').
static func _mark_y(_font: Font, baseline: float, size_px: int) -> float:
	return baseline - size_px * 0.35


static func _mark_label(label: Label) -> void:
	var tone := str(label.get_meta("verdict", ""))
	if mark_kind(tone) == "" or label.text.strip_edges() == "" or label.get_total_character_count() == 0:
		return
	var first := label.get_character_bounds(0)
	if first.size.y <= 0.0:
		return
	var size_px := label.get_theme_font_size("font_size")
	var font := label.get_theme_font("font")
	var baseline := first.position.y + font.get_ascent(size_px)
	draw_mark(label, Vector2(first.position.x - mark_gap(size_px) - mark_radius(size_px), _mark_y(font, baseline, size_px)), size_px, tone)


## A change said by an arrow alone (a headline chip on the top bar, which has no room
## for the figure), carrying its verdict as the board's badge does (web.gd `_badge`, the
## same arrow, drawn by `draw_arrow`): a solid
## triangle for the better, a hollow one (its outline) for the worse, a solid one in ink for
## neither, pointing the way the figure moved (`way` 1 up, −1 down, 0 none drawn). Drawn, not a
## glyph (the faces have no ▲ ▼: they came from a fallback font), so no dot or ring stands beside
## it. Neither is a plain arrow (a stem and an open head), not a solid one in ink.
## The label keeps the arrow's room whatever it shows, so the chip keeps its width; its text
## is empty (what it says is in the chip's spoken name). Returns the label.
static func verdict_arrow(label: Label, tone: String, way: int) -> Label:
	tone = tone if VERDICT_INK.has(tone) else "neither"
	label.text = ""
	label.add_theme_color_override("font_color", VERDICT_INK[tone])
	var was: Array = [str(label.get_meta("verdict", "")), int(label.get_meta("arrow", 0))]
	label.set_meta("verdict", tone)
	label.set_meta("arrow", signi(way))
	if not label.has_meta("arrow_drawn"):
		label.set_meta("arrow_drawn", true)
		var size_px := label.get_theme_font_size("font_size") if label.has_theme_font_size_override("font_size") else type_size("body")
		label.custom_minimum_size.x = maxf(label.custom_minimum_size.x, arrow_room(size_px, label))
		label.draw.connect(func() -> void: _arrow_label(label))
		# Placed by the figure beside it, so drawn again when either moves or resizes.
		label.item_rect_changed.connect(label.queue_redraw)
		var figure := _figure_beside(label)
		if figure != null:
			figure.item_rect_changed.connect(label.queue_redraw)
	if was != [tone, signi(way)]:
		label.queue_redraw()
	return label


## Which way a label's drawn arrow points (1 up, −1 down, 0 none): for the checks.
static func arrow_of(label: Control) -> int:
	return int(label.get_meta("arrow", 0)) if label != null else 0


## How a verdict's arrow is drawn: "hollow" for the worse, "solid" otherwise.
## "line" for neither, a plain arrow (a stem and an open head) in ink: the colour-blind
## reader could not tell the solid ink arrow of neither from the solid green of the better, so
## neither has a shape of its own, the arrow anyone draws for "it went up".
static func arrow_kind(tone: String) -> String:
	return {"good": "solid", "bad": "hollow"}.get(tone, "line")


## The room an arrow takes beside words of `size_px` (as the glyph it replaces took).
## Beside a figure (`_figure_beside`), the arrow's own width and its gap from the
## figure, less the gap the row already keeps between them.
static func arrow_room(size_px: int, label: Control = null) -> float:
	var figure := _figure_beside(label)
	if figure == null:
		return ceilf(size_px * 0.9)
	var cap := _cap(figure)
	return maxf(1.0, arrow_size(_mark_nominal(cap)).x + _mark_gap(cap) - _row_gap(label))


## The trend mark, drawn as a chart's mark is: an isosceles triangle with sharp
## corners, MARK_WIDE of its nominal size across (an odd number of pixels, so the tip stands on
## the middle of a pixel) and MARK_TALL of its width high (a whole number of pixels, so its base
## is one clean row). Beside a figure it is MARK_CAP of the figure's capitals high, its middle
## on the middle of the capitals, MARK_GAP of the capitals from the figure.
const MARK_WIDE := 0.8
const MARK_TALL := 0.9
const MARK_CAP := 0.66
const MARK_GAP := 0.25
## The capitals' height as a share of the size of type (Jost and IBM Plex Sans: 0.70).
const CAP_HEIGHT := 0.7


## The mark's width and height in whole pixels, for a nominal size `size_px` drawn at
## `scale` pixels to a unit.
static func arrow_size(size_px: float, scale := 1.0) -> Vector2i:
	var wide := maxi(5, 2 * floori(size_px * MARK_WIDE * scale / 2.0) + 1)
	return Vector2i(wide, maxi(4, roundi(wide * MARK_TALL)))


## The outline of a hollow arrow.
## And the stroke of a plain one (for neither).
## About an eighth of the width, in half pixels, never under 1.5 px; the plain one (an
## open chevron) takes the same stroke, so the three read as one family.
static func arrow_edge(size_px: float, scale := 1.0) -> float:
	return _mark_edge(arrow_size(size_px, scale).x)


static func _mark_edge(wide_px: int) -> float:
	return maxf(1.5, roundf(wide_px * 0.125 * 2.0) / 2.0)


## The arrow's three corners, the tip first, about `centre`.
## The corners of the triangle as drawn at a scale of 1 (`arrow_box`).
static func arrow_points(centre: Vector2, size_px: float, way: int) -> PackedVector2Array:
	var box := arrow_box(centre, size_px)
	var tip_y := box.position.y if way >= 0 else box.end.y
	var base_y := box.end.y if way >= 0 else box.position.y
	return PackedVector2Array([Vector2(box.get_center().x, tip_y), Vector2(box.position.x, base_y), Vector2(box.end.x, base_y)])


## The hole of a hollow arrow, as the share of the whole arrow it spans (for the checks:
## the triangle the outline leaves, about the triangle's own middle, its incentre).
static func arrow_hole(size_px: float) -> float:
	var points := arrow_points(Vector2.ZERO, size_px, 1)
	return maxf(0.0, (_inradius(points) - arrow_edge(size_px)) / _inradius(points))


static func _inradius(p: PackedVector2Array) -> float:
	var a := p[1].distance_to(p[2])
	var b := p[0].distance_to(p[2])
	var c := p[0].distance_to(p[1])
	var area := absf((p[1] - p[0]).cross(p[2] - p[0])) / 2.0
	return 2.0 * area / (a + b + c)


## The arrow drawn on `canvas` at `centre`, solid or hollow by `tone`.
## The one arrow for a move on its own, on the top bar and on a statistic's badge on the
## board alike (web.gd `_badge`), so that hollow means the worse in both (the audit's finding 3);
## in the fill of its kind (`mark_fill`), at `alpha` where the board dims it.
## Three shapes, each told from the others without colour.
## A chart's mark, drawn from exact geometry at the screen's own pixels (`mark_texture`)
## and set on whole screen pixels: solid for the better; for the worse the same triangle's
## outline, mitred, its outer edge on the solid one's; for neither an open chevron of the same
## size and stroke. Up and down are mirror images.
static func draw_arrow(canvas: CanvasItem, centre: Vector2, size_px: float, way: int, tone: String, alpha := 1.0) -> void:
	if way == 0:
		return
	var to_screen := pixel_transform(canvas)
	var scale := to_screen.get_scale().x
	var px := arrow_size(size_px, scale)
	var at := (to_screen * centre - Vector2(px) / 2.0).round()
	var back := to_screen.affine_inverse()
	var rect := Rect2(back * at, Vector2(px) / scale)
	canvas.draw_texture_rect(mark_texture(way, arrow_kind(tone), px, arrow_edge(size_px, scale)), rect, false, Color(mark_fill(tone), alpha))


## From a canvas's own units to the screen's pixels (the window's scale with it).
static func pixel_transform(canvas: CanvasItem) -> Transform2D:
	if canvas == null or not canvas.is_inside_tree():
		return Transform2D.IDENTITY
	return canvas.get_viewport().get_final_transform() * canvas.get_global_transform_with_canvas()


## The box a trend arrow is drawn in, on whole pixels. For the drawing and the checks.
## The triangle's own box, at a scale of 1.
static func arrow_box(centre: Vector2, size_px: float) -> Rect2:
	var px := arrow_size(size_px)
	return Rect2((centre - Vector2(px) / 2.0).round(), Vector2(px))


## A trend mark as a picture `px` pixels across and high: white, to be tinted; its
## kind "solid", "hollow" or "line" (`arrow_kind`), its outline `edge` px. Drawn from exact
## corners (`mark_shape`), made once for each size.
static var _marks := {}


static func mark_texture(way: int, kind: String, px: Vector2i, edge: float) -> Texture2D:
	var key := "%d %s %d %d %.2f" % [signi(way), kind, px.x, px.y, edge]
	if not _marks.has(key):
		var path := ""
		for ring in mark_shape(way, kind, Vector2(px), edge):
			path += "M" + " L".join(Array(ring).map(func(p: Vector2) -> String: return "%.3f %.3f" % [p.x, p.y])) + " Z "
		var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\"><path d=\"%s\" fill=\"#fff\" fill-rule=\"evenodd\"/></svg>" % [px.x, px.y, px.x, px.y, path]
		var image := Image.new()
		image.load_svg_from_string(svg, 1.0)
		_marks[key] = ImageTexture.create_from_image(image)
	return _marks[key]


## The outlines of a trend mark in a box `size` (its corner at 0, 0), as rings of
## points: the solid triangle; the hollow one, its outer edge and, inside it, the edge of its hole
## `edge` in from each side; the chevron, the two sides `edge` thick, cut level with the base.
static func mark_shape(way: int, kind: String, size: Vector2, edge: float) -> Array:
	var outer := PackedVector2Array([Vector2(size.x / 2.0, 0.0), Vector2(size.x, size.y), Vector2(0.0, size.y)])
	var rings: Array = []
	match kind:
		"hollow":
			rings = [outer, inset(outer, edge)]
		"line":
			var inner := inset(outer, edge)
			var across := edge * outer[0].distance_to(outer[1]) / size.y  # the side's thickness, level
			rings = [PackedVector2Array([outer[0], outer[1], Vector2(size.x - across, size.y), inner[0], Vector2(across, size.y), outer[2]])]
		_:
			rings = [outer]
	if way < 0:
		for i in rings.size():
			var flipped := PackedVector2Array()
			for p in rings[i]:
				flipped.append(Vector2(p.x, size.y - p.y))
			rings[i] = flipped
	return rings


## A polygon's sides each moved `by` inward, its corners where they meet (mitred). The
## polygon may have one inward corner (a link head's notch).
static func inset(points: PackedVector2Array, by: float) -> PackedVector2Array:
	var n := points.size()
	var area := 0.0
	for i in n:
		area += points[i].cross(points[(i + 1) % n])
	var turn := 1.0 if area > 0.0 else -1.0  # inward is to the left of each side when positive
	var lines: Array = []
	for i in n:
		var a := points[i]
		var b := points[(i + 1) % n]
		var normal := Vector2(-(b - a).y, (b - a).x).normalized() * turn
		lines.append([a + normal * by, b - a])
	var out := PackedVector2Array()
	for i in n:
		var l0: Array = lines[(i + n - 1) % n]
		var l1: Array = lines[i]
		var met: Variant = Geometry2D.line_intersects_line(l0[0], l0[1], l1[0], l1[1])
		out.append(met if met != null else (l1[0] as Vector2))
	return out


## A filled shape as a picture made at the screen's own pixels: `rings` are outlines
## in screen pixels (a hole is a ring inside another). Returns [the picture, the box of whole
## pixels it covers]. Made once for each shape and place within a pixel; a few hundred are kept.
static var _shapes := {}


static func shape_texture(rings: Array) -> Array:
	var low := Vector2(INF, INF)
	var high := -low
	for ring in rings:
		for p in ring:
			low = low.min(p)
			high = high.max(p)
	var box := Rect2(low.floor() - Vector2.ONE, (high.ceil() - low.floor()) + Vector2.ONE * 2.0)
	var path := ""
	for ring in rings:
		path += "M" + " L".join(Array(ring).map(func(p: Vector2) -> String: return "%.2f %.2f" % [p.x - box.position.x, p.y - box.position.y])) + " Z "
	var key := "%d %d %s" % [box.size.x, box.size.y, path]
	if not _shapes.has(key):
		if _shapes.size() > 400:
			_shapes.clear()
		var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\"><path d=\"%s\" fill=\"#fff\" fill-rule=\"evenodd\"/></svg>" % [box.size.x, box.size.y, box.size.x, box.size.y, path]
		var image := Image.new()
		image.load_svg_from_string(svg, 1.0)
		_shapes[key] = ImageTexture.create_from_image(image)
	return [_shapes[key], box]


## The figure a change's arrow stands beside: the label before it in its row, or null.
static func _figure_beside(label: Control) -> Label:
	if label == null or not label.get_parent() is BoxContainer or label.get_index() == 0:
		return null
	var before := label.get_parent().get_child(label.get_index() - 1)
	return before as Label


static func _cap(figure: Label) -> float:
	return figure.get_theme_font_size("font_size") * CAP_HEIGHT


## The nominal size of a mark MARK_CAP of capitals `cap` high.
static func _mark_nominal(cap: float) -> float:
	return cap * MARK_CAP / (MARK_WIDE * MARK_TALL)


static func _mark_gap(cap: float) -> float:
	return roundf(cap * MARK_GAP)


static func _row_gap(label: Control) -> float:
	return float(label.get_parent().get_theme_constant("separation")) if label.get_parent() is BoxContainer else 0.0


static func _arrow_label(label: Label) -> void:
	var way := arrow_of(label)
	if way == 0:
		return
	var tone := str(label.get_meta("verdict", "neither"))
	var figure := _figure_beside(label)
	if figure != null:
		# Sized by the figure's capitals, its middle on theirs, a set gap after it.
		var size_px := figure.get_theme_font_size("font_size")
		var font := figure.get_theme_font("font")
		var cap := _cap(figure)
		var nominal := _mark_nominal(cap)
		var baseline := figure.position.y - label.position.y + (figure.size.y - font.get_height(size_px)) / 2.0 + font.get_ascent(size_px)
		var left := _mark_gap(cap) - _row_gap(label)  # the row keeps its gap after the figure
		draw_arrow(label, Vector2(left + arrow_size(nominal).x / 2.0, baseline - cap / 2.0), nominal, way, tone)
		return
	var own := label.get_theme_font_size("font_size")
	var own_font := label.get_theme_font("font")
	var own_base := (label.size.y - own_font.get_height(own)) / 2.0 + own_font.get_ascent(own)
	draw_arrow(label, Vector2(arrow_room(own) / 2.0, own_base - own * CAP_HEIGHT / 2.0), own, way, tone)


## A column's or a tile's head: the words as given (sentence case), muted, at the
## caption's size from the theme. Capitals (`caps`) are for a section's head only.
static func column_head(words: String) -> Label:
	var made := label(words, "Muted")
	made.add_theme_font_override("font", text(500))
	return made


## A tracked-capitals label for a small heading.
static func caps(words: String) -> Label:
	return label(words.to_upper(), "Heading")


## The badge and the column of titles at the head of a policy's, a statistic's and a group's card.
static func card_titles(head: HBoxContainer, icon_drawn: Texture2D) -> VBoxContainer:
	var badge := picture(sized(icon_drawn, 56), 56)
	badge.self_modulate = INK
	head.add_child(badge)
	var titles := vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	return titles


## A muted line of words that wraps, at least `wide` ems across.
static func muted(words: String, wide: float) -> Label:
	var made := label(words, "Muted")
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size = Vector2(em(wide), 0)
	return made


## A cell of a table of figures, set by its kind. `color` is a colour, or a verdict's word ("good",
## "bad", "neither", "nothing"), which `verdict` sets with its mark after the alignment. `wide` is the
## width in ems of a column of figures, and the names take the room left; 0 leaves both to their words.
static func cell(text: String, color: Variant, right: bool, kind: String, wide := 0.0) -> Label:
	var made := label(text)
	if color is Color:
		made.add_theme_color_override("font_color", color)
	set_type(made, kind)
	if kind == "caption":
		made.theme_type_variation = "Heading"
	if right:
		made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if wide > 0.0 and right:
		made.custom_minimum_size = Vector2(em(wide), 0)
	elif wide > 0.0:
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if color is String:
		verdict(made, color)
	return made
