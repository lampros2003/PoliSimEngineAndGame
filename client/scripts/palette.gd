extends RefCounted
## Colours, type, sizes, card stock and the theme. One place, so every screen agrees.
##
## Stage S13.2: pictorial statistics, the mid-century public-information print tradition.
## Warm paper with grain, a few flat inks (navy for text and line work, blue, brick, ochre,
## sage), card stock a shade lighter than the paper with a firm ink edge and a hard offset
## shadow, rules in ink. Ochre is the one accent: "you can act here, a change is waiting".
## Good and bad are a green and a red, always with a sign or arrow beside the colour (stage
## S24: their own green and red, apart from the sage and brick of the print). Titles, node
## labels and big numerals in Jost; text and figures in IBM Plex Sans with tabular
## figures. Icons are white silhouettes from game-icons.net, tinted when drawn.

const PAPER := Color("#efe6d2")
const PAPER_EDGE := Color("#d9ccae")  # the vignette's edge
const CARD := Color("#f8f2e4")
const CARD_DEEP := Color("#e8dcc1")  # a band of card stock a shade darker (the top bar)
const INK := Color("#1c2733")
const BLUE := Color("#1f4e79")
const BRICK := Color("#b0412c")
const OCHRE := Color("#d99a27")
const SAGE := Color("#5f7f55")

# The names the panels reused from S12 read.
const BG := PAPER
const PANEL := CARD
const PANEL_RAISED := Color("#f1e9d6")
const FIELD := Color("#fffaf0")  # a field to type in: a shade lighter than card stock
const HOVER := Color("#fbf3dc")  # card stock under the pointer
const PRIMARY_HOVER := Color("#e6ac43")  # the one main action under the pointer, and pressed
const PRIMARY_PRESSED := Color("#c4871b")
const LINK_HOVER := Color("#0f2f4d")  # a link under the pointer
const LINE := Color("#7d8590")  # an ink rule, thinned
const RULE := Color("#cdbf9f")  # rules between rows: ink on paper, light
const TEXT := INK
# Stage S17.1: the inks text is set in reach 4.5 to 1 on every ground it stands on: card
# stock, the top bar's band and the paper to its darkest corner (tests/contrast_check.gd).
# Each is the S13 ink a shade deeper; brick, sage and ochre themselves are kept for fills.
const MUTED := Color("#505a66")
const ACCENT := BLUE
const PENDING := Color("#7b500a")  # ochre dark enough to read as text, and to ring what has the keyboard
# Stage S24: good and bad told apart by readers who do not see red from green (one man in twelve).
# For a protanope the old pair (#44603c, #9a3926) was one olive, 7.9 apart (CIELAB dE76; 20.3
# for a deuteranope). Found by a search for the least shift from the old pair that holds them 25
# apart for both (tests/contrast_check.gd; scratchpad s24/colour/text_minloss.py): a red a good
# deal darker, a difference of lightness every sight has, and a green a touch bluer. The green
# cannot be lighter: text in it stands on the paper's darkest corner at 4.7 to 1.
# Stage S25: the pair the owner approved, back (#445d4a and #710104 were S24's). The deep red made
# bad read as ink for a protanope (L* 15 against 16: the second reading's B5); now a verdict wears
# a sign that is not colour (`verdict`, `draw_verdict`), colour need not tell good from bad alone,
# and contrast_check holds what the text pair must still do: bad lighter than ink and good apart
# from muted for every sight but the rarest, and 4.5 to 1 on card stock and the paper. BETTER and
# WORSE, the fills, stay as S24 set them.
const GOOD := Color("#44603c")
const BAD := Color("#9a3926")
# Stage S25: a verdict's text colour by its word, set only through `verdict` (a label) and
# `draw_verdict` (words drawn on a canvas), which set the sign that is not colour with it.
const VERDICT_INK := {"good": GOOD, "bad": BAD, "neither": INK, "nothing": MUTED, "waiting": PENDING}
const SHADOW := Color("#1c2733")
const SERIES := [BLUE, BRICK, Color("#b07a12"), SAGE]

# Stage S14.1: what a colour says on the board, by role, in the same flat inks. An indicator,
# a situation or a link is green when it is good (better than when the government took
# office; good for what a link reaches), red when bad, blue when neither can be said. A
# group's approval arc is green, mustard or red against the scenario's thresholds, grey
# where there is no figure.
const STEADY := BLUE
# Stage S24: the fills of good and bad (a statistic's ring, a group's gauge, a pennant, a link, a
# bar), held 25 apart for a protanope and a deuteranope as GOOD and BAD are (the old #4d7743 and
# brick were 10.2 and 17.9), and no nearer than before to blue, mustard, grey, ochre or ink for
# any sight: a greener green and a deep red. WORSE was brick; brick and sage stay the print's inks
# (a plate's field, spending in the Budget, a chart's second line), which say nothing good or bad.
# Stage S26: one green and one red. With every verdict a fill carries also told by a sign that is
# not colour (a hollow bar, the hollow arrow on the top bar and on a statistic's badge, a broken
# ring where less is better, a link's dotted line, a hollow gauge, a hollow flag: tests/
# contrast_check.gd holds each from the drawing code), the fills go back to the pair the owner
# approved (docs/S26-PLAN.md, "One green and one red"): S24's #2c7849 and #89040b beside the text
# pair read as two greens and two reds (the audit's finding 4). WORSE is the print's brick again,
# as it was before S24: one red, its text shade BAD. The pair is 10.2 apart for a protanope and
# 17.9 for a deuteranope, which the signs, not the colours, now carry.
const BETTER := Color("#4d7743")  # card stock's words on it at 4.7 to 1 (a pennant's)
const WORSE := BRICK  # card stock's words on it at 5.2 to 1
# Stage S26: a mark drawn for a verdict (the dot or ring before a figure, an arrow, a badge, a
# trigger's mark) is a fill, in the hue family of its figure (rule 13): this is its colour by the
# verdict's word, ink where there is none.
const VERDICT_FILL := {"good": BETTER, "bad": WORSE}
const MIXED := Color("#c9a227")  # mustard: yellower than the ochre that means "act here"
const NO_FIGURE := Color("#9b968a")
const ASK := OCHRE

## Stage S17.1: the spacing scale. Every margin, and every gap between one thing and the
## next, is nought or one of these; a number off it has "off the scale:" and the reason beside
## it. tools/check_client.py reads the scale from this line and holds the scripts to it.
const SPACE := [4, 8, 12, 16, 24, 32]
## The ring round whatever has the keyboard: 2 px of PENDING, 3 px clear of the control.
const FOCUS := PENDING

const FONT_SIZE := 15
const SMALL := 14
const CAPS := 13  # tracked capitals for small labels
const TITLE := 26
const FIGURE := 34

## Stage S29: every size of type in the game, by what the text is, at 100%. A script asks for a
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
	"subtitle": 22,  # a title inside a sheet (an area of Add policy) or the guide's step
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
## Stage S29: the sizes of text on offer, as factors of TYPE. 150% is the most that every card and
## sheet holds at 1366x768 with the screen at 100% (tests/text_check.gd, folds_check --text).
const TEXT_SIZES := [1.0, 1.15, 1.3, 1.5]
## Stage S29: the size of text applied now (1 for 100%).
static var text_scale := 1.0


## Stage S29: the one place a size of type is given: the size of `kind` (a key of TYPE) in
## pixels, grown by the player's size of text unless the kind is FIXED or `grows` is false (the
## top bar's own theme). At 100% every kind is as it was set before, and none is under 12 px.
static func type_size(kind: String, grows := true) -> int:
	assert(TYPE.has(kind), "no kind of type called " + kind)
	var px: int = TYPE.get(kind, FONT_SIZE)
	if not grows or FIXED.has(kind):
		return px
	return roundi(px * text_scale)


## Stage S29: a label's, a button's, a field's or a rich text's size set by its kind (`type_size`),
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


## Stage S29: a label set at the size another control's words have now (a price on its button).
static func same_type(control: Control, as_words_of: Control) -> void:
	var px := as_words_of.get_theme_font_size("font_size")
	if not control.has_theme_font_size_override("font_size") or control.get_theme_font_size("font_size") != px:
		control.add_theme_font_size_override("font_size", px)


## Stage S29: every size set by `set_type` under `root` set again at the size of text now.
static func retype(root: Node) -> void:
	for node in root.find_children("*", "Control", true, false):
		if node.has_meta("type"):
			set_type(node, str(node.get_meta("type")))
	if root is Control and root.has_meta("type"):
		set_type(root, str(root.get_meta("type")))


## Stage S29: a length that grows with the text (a card's width, a column's, a drawn scale's room
## for its words): `px` at 100%, in ems of the size of text. Whole pixels.
static func em(px: float) -> float:
	return roundf(px * text_scale)

const TEXT_FILE := preload("res://fonts/IBMPlexSans.ttf")
const DISPLAY_FILE := preload("res://fonts/Jost.ttf")
## Kept for the panels that name the old constants.
const SANS_FILE := TEXT_FILE
const SERIF_FILE := DISPLAY_FILE

const PAPER_SHADER := """
shader_type canvas_item;
uniform vec4 paper : source_color;
uniform vec4 edge : source_color;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = floor(FRAGCOORD.xy);
	float fine = hash(px) - 0.5;
	float coarse = hash(floor(px / 3.0) + 17.0) - 0.5;
	vec2 c = (UV - 0.5) * vec2(1.0, 1.25);
	float vignette = smoothstep(0.32, 0.92, length(c));
	vec3 tone = mix(paper.rgb, edge.rgb, vignette * 0.75);
	COLOR = vec4(tone + fine * 0.022 + coarse * 0.016, 1.0);
}
"""

static var _fonts := {}


## A font at a weight, with tabular figures so columns of numbers line up.
static func font(file: FontFile, weight: int, spacing := 0) -> FontVariation:
	var key := "%s/%d/%d" % [file.resource_path, weight, spacing]
	if _fonts.has(key):
		return _fonts[key]
	var ts := TextServerManager.get_primary_interface()
	var f := FontVariation.new()
	f.base_font = file
	f.variation_opentype = {ts.name_to_tag("wght"): weight}
	f.opentype_features = {ts.name_to_tag("tnum"): 1}
	if spacing != 0:
		f.spacing_glyph = spacing
	_fonts[key] = f
	return f


static func text(weight := 400) -> FontVariation:
	return font(TEXT_FILE, weight)


static func display(weight := 500, spacing := 0) -> FontVariation:
	return font(DISPLAY_FILE, weight, spacing)


## Stage S18.1: the display face for words set along a curve. Each letter there is turned to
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
	var key := "turned/%d/%d" % [weight, spacing]
	if _fonts.has(key):
		return _fonts[key]
	var ts := TextServerManager.get_primary_interface()
	var f := FontVariation.new()
	f.base_font = _turned_file
	f.variation_opentype = {ts.name_to_tag("wght"): weight}
	if spacing != 0:
		f.spacing_glyph = spacing
	_fonts[key] = f
	return f


## Card stock: a shade lighter than the paper, a firm ink edge and a hard shadow down and
## to the right, like a printed plate.
static func card(margin := 24, shadow := 6, border := 2, colour := CARD) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = INK
	box.set_border_width_all(border)
	box.set_content_margin_all(margin)
	if shadow > 0:
		box.shadow_color = Color(SHADOW, 0.92)
		box.shadow_size = 1
		box.shadow_offset = Vector2(shadow, shadow)
	box.anti_aliasing = false
	return box


static func panel_style(color: Color = PANEL, _radius: int = 0, margin: int = 16) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(margin)
	return box


static func _flat(bg: Color, border: Color, width := 2, margin_h := 12, margin_v := 4, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.content_margin_left = margin_h
	box.content_margin_right = margin_h
	box.content_margin_top = margin_v
	box.content_margin_bottom = margin_v
	box.anti_aliasing = false
	if shadow > 0:
		box.shadow_color = SHADOW
		box.shadow_size = 1
		box.shadow_offset = Vector2(shadow, shadow)
	return box


## Stage S17.1: the ring round whatever has the keyboard, the same on every control.
static func focus_ring() -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.border_color = FOCUS
	ring.set_expand_margin_all(3)
	ring.anti_aliasing = false
	return ring


## Stage S17.1: for a control whose kind draws no ring of its own in this engine (a slider
## only brightens its grabber): the ring, drawn over it while it has the keyboard.
static func ring_when_focused(control: Control) -> void:
	var ring := focus_ring()
	control.set_meta("focus_drawn", true)
	control.focus_entered.connect(control.queue_redraw)
	control.focus_exited.connect(control.queue_redraw)
	control.draw.connect(func() -> void:
		if control.has_focus():
			control.draw_style_box(ring, Rect2(Vector2.ZERO, control.size)))


## Stage S17.1: the row chosen in a list (a menu, the search's matches): the ochre tint, with
## an ink edge down its left so it is told from its neighbours by more than a tint.
static func chosen_row(margin_h := 8, margin_v := 4) -> StyleBoxFlat:
	var row := _flat(Color(OCHRE, 0.35), INK, 0, margin_h, margin_v)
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


## Stage S29: every size of type the theme gives, by its kind (`type_size`): grown by the size of
## text, or not (`grows` false: the top bar's own theme). Called again when the size of text
## changes: a theme changed in place lays out again everything under it.
static func size_theme(theme: Theme, grows := true) -> void:
	theme.default_font_size = type_size("body", grows)
	for item in [["Primary", "action"], ["Quiet", "body"], ["Link", "caption"], ["Fold", "caps"], ["Tab", "caps"],
			["Step", "caption"], ["Title", "title"], ["Figure", "figure"], ["Heading", "caps"], ["Muted", "caption"]]:
		theme.set_font_size("font_size", item[0], type_size(item[1], grows))
	theme.set_font_size("font_size", "TooltipLabel", type_size("tooltip"))  # a tooltip grows wherever it stands


## Stage S29: `grows` false for the top bar's own theme, whose words keep their size.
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
	theme.set_color("selection_color", "RichTextLabel", Color(OCHRE, 0.45))
	theme.set_color("font_selected_color", "LineEdit", INK)
	theme.set_color("selection_color", "LineEdit", Color(OCHRE, 0.5))
	theme.set_color("caret_color", "LineEdit", INK)

	# Buttons: card stock with an ink edge; pressed sinks into its shadow. Stage S17.1: what
	# has the keyboard wears a ring that can be seen on every ground (ochre was 2 to 1 on paper).
	var focus := focus_ring()
	for type in ["Button", "MenuButton", "OptionButton", "LinkButton", "RichTextLabel"]:
		theme.set_stylebox("focus", type, focus)
	theme.set_font("font", "Button", text(500))
	# 8 px above and below the words: with a line of 15 px type a button is 37 px tall, over the
	# 32 px a target needs (4 px made it 29).
	_button_states(theme, "Button", _flat(CARD, INK, 2, 12, 8, 3), _flat(HOVER, INK, 2, 12, 8, 3),
		_flat(CARD_DEEP, INK, 2, 12, 8, 0), _flat(PAPER, LINE, 2, 12, 8, 0), INK, INK, LINE)
	# Primary: the one main action (Next month); ochre, the colour of acting.
	theme.set_type_variation("Primary", "Button")
	_button_states(theme, "Primary", _flat(OCHRE, INK, 2, 16, 8, 4), _flat(PRIMARY_HOVER, INK, 2, 16, 8, 4),
		_flat(PRIMARY_PRESSED, INK, 2, 16, 8, 0), _flat(Color(OCHRE, 0.35), Color(INK, 0.35), 2, 16, 8, 0), INK, INK, Color(INK, 0.45))
	theme.set_font("font", "Primary", display(600, 1))
	# Quiet: secondary actions on the top bar, text with an ink edge only on hover.
	theme.set_type_variation("Quiet", "Button")
	_button_states(theme, "Quiet", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8, 8), _flat(Color(INK, 0.06), INK, 2, 8, 8),
		_flat(Color(INK, 0.12), INK, 2, 8, 8), _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8, 8), INK, INK, LINE)
	theme.set_font("font", "Quiet", display(500, 1))
	theme.set_constant("h_separation", "Quiet", 8)
	theme.set_constant("icon_max_width", "Quiet", 20)
	# Link: an action inside a card ("Undo", "Back"): blue text.
	theme.set_type_variation("Link", "Button")
	# Stage S13.6: underlined on hover, so every link answers the pointer.
	# Stage S17.1: nothing at a link's sides, so its words start and end where the plain text
	# above and below them does (4 px each side set every link 4 px off its neighbours).
	var underline := _flat(Color(0, 0, 0, 0), LINK_HOVER, 0, 0, 4)
	underline.border_width_bottom = 1
	_button_states(theme, "Link", _empty(0, 4), underline, underline, _empty(0, 4), BLUE, LINK_HOVER, LINE)
	theme.set_font("font", "Link", text(600))
	# Stage S14.1: a link in a table's row, with no more room above and below than its text.
	theme.set_type_variation("LinkRow", "Link")
	var row_line := _flat(Color(0, 0, 0, 0), LINK_HOVER, 0, 0, 0)
	row_line.border_width_bottom = 1
	_button_states(theme, "LinkRow", _empty(0, 0), row_line, row_line, _empty(0, 0), BLUE, LINK_HOVER, LINE)
	# Stage S13.6: a line of the month's report, or a row in a sheet: a tint under the pointer.
	theme.set_type_variation("ReportLine", "Button")
	_button_states(theme, "ReportLine", _empty(8, 4), _flat(Color(INK, 0.07), Color(0, 0, 0, 0), 0, 8, 4),
		_flat(Color(INK, 0.13), Color(0, 0, 0, 0), 0, 8, 4), _empty(8, 4), INK, INK, MUTED)
	theme.set_font("font", "ReportLine", text(500))
	# Chip: a figure on the top bar that opens its popup.
	theme.set_type_variation("Chip", "Button")
	_button_states(theme, "Chip", _empty(8, 4), _flat(Color(INK, 0.06), Color(INK, 0.0), 0, 8, 4),
		_flat(Color(INK, 0.12), Color(INK, 0.0), 0, 8, 4), _empty(8, 4), INK, INK, INK)

	# Stage S14.1: the heading of a section that opens and closes: tracked capitals in ink.
	theme.set_type_variation("Fold", "Button")
	var fold_hover := _flat(Color(INK, 0.06), Color(0, 0, 0, 0), 0, 0, 4)
	fold_hover.expand_margin_left = 4  # the tint under the pointer reaches past the words; the words stay on the text's edge
	fold_hover.expand_margin_right = 4
	_button_states(theme, "Fold", _empty(0, 4), fold_hover, fold_hover, _empty(0, 4), INK, INK, MUTED)
	theme.set_font("font", "Fold", display(600, 1))

	# Stage S20: a tab, one of a row of sections of which one shows (Parliament's): tracked
	# capitals as a fold's heading; the one chosen wears the chosen row's ochre tint, its ink
	# edge along the foot where the row's is down its left, so it reads as chosen without colour.
	theme.set_type_variation("Tab", "Button")
	var tab_chosen := _flat(Color(OCHRE, 0.35), INK, 0, 12, 8)
	tab_chosen.border_width_bottom = 3
	_button_states(theme, "Tab", _empty(12, 8), _flat(Color(INK, 0.06), Color(0, 0, 0, 0), 0, 12, 8),
		tab_chosen, _empty(12, 8), INK, INK, MUTED)
	theme.set_font("font", "Tab", display(600, 1))

	# Stage S13.5: a step of a level policy's control: card stock, the step chosen in ink.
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

	# Fields: card stock, an ink edge; with the keyboard, the ring every control wears.
	var field := _flat(FIELD, INK, 2, 8, 4)
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", focus)  # drawn over the field's own box
	theme.set_stylebox("read_only", "LineEdit", _flat(PAPER, LINE, 2, 8, 4))
	theme.set_color("clear_button_color", "LineEdit", MUTED)  # stage S17.1: the cross could hardly be seen
	theme.set_color("clear_button_color_pressed", "LineEdit", INK)
	theme.set_font("font", "LineEdit", text(500))

	# Sliders: an ink track, an ochre grabber.
	var track := StyleBoxFlat.new()
	track.bg_color = Color(INK, 0.25)
	track.content_margin_top = 2  # off the scale: half the track's own thickness, not a gap
	track.content_margin_bottom = 2  # off the scale: as above
	var filled := StyleBoxFlat.new()
	filled.bg_color = INK
	filled.content_margin_top = 2  # off the scale: as the track
	filled.content_margin_bottom = 2  # off the scale: as the track
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", filled)
	theme.set_stylebox("grabber_area_highlight", "HSlider", filled)
	theme.set_icon("grabber", "HSlider", _grabber(false))
	theme.set_icon("grabber_highlight", "HSlider", _grabber(true))
	# A slider draws no "focus" box in this engine: Palette.ring_when_focused draws its ring.

	# Menus, tooltips, option buttons.
	theme.set_stylebox("panel", "PopupMenu", card(8, 4))
	# Stage S17.1: the row the pointer or the arrows are on: the ochre tint, edged so it can be
	# told from its neighbours without the colour.
	theme.set_stylebox("hover", "PopupMenu", chosen_row())
	theme.set_constant("v_separation", "PopupMenu", 12)  # stage S16.1: rows of 32 px
	theme.set_color("font_hover_color", "PopupMenu", INK)
	theme.set_color("font_disabled_color", "PopupMenu", MUTED)
	theme.set_color("font_separator_color", "PopupMenu", MUTED)
	theme.set_stylebox("panel", "TooltipPanel", _flat(INK, INK, 0, 12, 8))
	theme.set_color("font_color", "TooltipLabel", CARD)
	theme.set_icon("arrow", "OptionButton", _triangle(12, false, INK))
	theme.set_constant("arrow_margin", "OptionButton", 12)  # stage S14.1: clear of the edge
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
		rule.color = INK
		rule.thickness = 2
		rule.vertical = type == "VSeparator"
		theme.set_stylebox("separator", type, rule)
	for type in ["VScrollBar", "HScrollBar"]:
		var lane := StyleBoxFlat.new()
		lane.bg_color = Color(0, 0, 0, 0)
		lane.set_content_margin_all(3)  # off the scale: half the scroll bar's own thickness, not a gap
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color(INK, 0.35)
		grab.set_content_margin_all(3)  # off the scale: as the lane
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


static func _grabber(hot: bool) -> Texture2D:
	var size := 18
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(3, 0, size - 6, size), INK)
	image.fill_rect(Rect2i(5, 2, size - 10, size - 4), PRIMARY_HOVER if hot else OCHRE)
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


## The paper the board and every screen sits on: a full-rect node with grain and vignette.
static func paper() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = PAPER
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = PAPER_SHADER
	material.shader = shader
	material.set_shader_parameter("paper", PAPER)
	material.set_shader_parameter("edge", PAPER_EDGE)
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect


## An icon from client/icons by name (game-icons.net silhouettes, drawn white so a colour
## can tint them). Stage S18.1: with `px`, made at that many pixels across (see `sized`);
## without, the picture as its file has it, for a caller that hands it on to be sized where it
## is drawn. Stage S22: a name that has none gets the neutral mark (a plain ring), not another
## kind's pictogram: the cog is a policy's, the crossed arrows a situation's ("policy" and
## "indicator" ask for them by name).
static func icon(name: String, px := 0) -> Texture2D:
	var path := "res://icons/%s.svg" % name
	var picture: Texture2D = load(path) if name != "" and ResourceLoader.exists(path) else neutral_mark()
	return sized(picture, px) if px > 0 else picture


## Stage S22: the mark for a thing with no pictogram of its own: a ring, drawn white as the
## pictograms are, 512 units across as they are, so it is tinted and sized as they are.
const NEUTRAL_MARK := "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 512 512\"><circle cx=\"256\" cy=\"256\" r=\"150\" fill=\"none\" stroke=\"#fff\" stroke-width=\"64\"/></svg>"
static var _neutral: Texture2D = null


static func neutral_mark() -> Texture2D:
	if _neutral == null:
		_neutral = DPITexture.create_from_string(NEUTRAL_MARK, 1.0)
	return _neutral


## Stage S18.1: a pictogram at the size it is drawn. The files are vector drawings 512 units
## across, imported as scalable textures; shown small they used to be one 512-pixel picture
## squeezed to 16 or 20 on the way to the screen, which is why the smallest were ragged or
## soft. One made here at `px` is drawn from the vectors at exactly `px` pixels, times the
## screen's own scale, and kept: the same picture at the same size is made once.
static var _sized := {}


static func sized(picture: Texture2D, px: int) -> Texture2D:
	if picture == null or px <= 0 or not picture is DPITexture:
		return picture
	var drawing: DPITexture = picture.get_meta("drawing") if picture.has_meta("drawing") else picture
	var key := "%d/%d" % [drawing.get_instance_id(), px]
	if _sized.has(key):
		return _sized[key]
	var across := float(drawing.get_width()) / maxf(drawing.base_scale, 0.001)
	var made := DPITexture.create_from_string(drawing.get_source(), float(px) / maxf(across, 1.0))
	made.set_meta("drawing", drawing)
	_sized[key] = made
	return made


## For the checks: how many pixels across a picture `sized` made is drawn from, or 0 for one
## that was not made by it.
static func made_at(picture: Texture2D) -> int:
	return picture.get_width() if picture is DPITexture and picture.has_meta("drawing") else 0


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
## Stage S19: the rows are counted as the grid lays them out, from the cells that show (a cell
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


## Stage S14.1: a section under a heading that opens and closes it (▸ shut, ▾ open). Of the
## sections side by side in one box only one is open at a time, so a popup keeps its height;
## an open or close asks the popup to fit itself again.
static func fold(title: String, body: Control, open := false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "fold_" + title.to_lower().replace(" ", "_").replace(",", "")
	box.add_theme_constant_override("separation", 8)
	var head := Button.new()
	head.theme_type_variation = "Fold"
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(head)
	box.add_child(body)
	var show := func(on: bool) -> void:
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


## Stage S19: the head of one of the model's descriptions: what it says up to its first colon
## or full stop ("Duty on petrol and diesel, in pence a litre", not the history after it).
static func lead(words: String) -> String:
	var cut := words.length()
	for mark in [": ", ". "]:
		var at := words.find(mark)
		if at > 0:
			cut = mini(cut, at)
	return words.left(cut).trim_suffix(".")


## Stage S19: marks a label as the model's own words (a description), not a note of the
## client's: `whole` is said under the pointer when the label shows only its head.
static func content(label: Control, whole := "") -> Control:
	label.set_meta("content", true)
	if whole != "" and label is Label and whole.trim_suffix(".") != (label as Label).text.trim_suffix("."):
		label.tooltip_text = whole
		label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label


## Stage S25: good, bad and neither told apart without colour. For a reader who does not see
## red from green the deep red of BAD is the ink the words around it are set in (L* 15 against
## 16 as a protanope sees them) and the green of GOOD is the muted grey of a caption (L* 38
## against 38): within the lightness text may have on the paper there is room for ink and one
## other level, not three. So a change's figure wears the badge's own shapes at text size
## before its sign: a solid dot for the better, a hollow ring for the worse (rule 17: hollow is
## for the worse), nothing for neither. One rule, set here with the colour, for every figure
## that says good or bad; a script never sets GOOD or BAD as a font colour itself.
##
## `tone`: "good", "bad", "neither" (ink), "nothing" (a muted nought) or "waiting" (the ochre of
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


## Stage S25: the verdict a label was given by `verdict` ("" when none): for the checks.
static func verdict_of(label: Control) -> String:
	return str(label.get_meta("verdict", "")) if label != null else ""


## Stage S25: the room a verdict's mark takes before words of `size_px`: the mark and the gap
## after it (12 px for text of 12 to 18 px, on the scale).
static func mark_room(size_px: int) -> float:
	return maxf(12.0, ceilf(mark_radius(size_px) * 2.0 + mark_gap(size_px)))


static func mark_radius(size_px: int) -> float:
	return maxf(3.0, size_px * 0.24)


static func mark_gap(size_px: int) -> float:
	return maxf(4.0, roundf(size_px * 0.25))


## Stage S25: the mark itself, centred at `centre`, for words of `size_px`: a solid dot for
## "good", a hollow ring for "bad", nothing for anything else.
## Stage S26: in the verdict's fill (`mark_fill`), not its text shade: a drawn mark is a fill, in
## the hue family of its figure (rule 13). Both stand on card stock and the paper at 3 to 1.
static func draw_mark(canvas: CanvasItem, centre: Vector2, size_px: int, tone: String) -> void:
	var r := mark_radius(size_px)
	var kind := mark_kind(tone)
	if kind == "dot":
		canvas.draw_circle(centre, r, mark_fill(tone), true, -1.0, true)
	elif kind == "ring":
		var edge := maxf(1.5, r * 0.42)
		canvas.draw_arc(centre, r - edge / 2.0, 0.0, TAU, 24, mark_fill(tone), edge, true)


## Stage S26: the colour a verdict's drawn mark takes (a dot, a ring, an arrow, a badge): the fill
## of its kind, BETTER or WORSE, and ink for neither. For the drawing and the checks.
static func mark_fill(tone: String) -> Color:
	return VERDICT_FILL.get(tone, INK)


## Stage S25: the mark a verdict wears: "dot" (the better), "ring" (the worse) or "" (neither,
## nothing, a change waiting). For the drawing and the checks (tests/contrast_check.gd).
static func mark_kind(tone: String) -> String:
	return {"good": "dot", "bad": "ring"}.get(tone, "")


## Stage S25: words drawn on a canvas in a verdict's colour with its mark before them, as
## `verdict` sets a label: `at` is where `draw_string` would put the words (their baseline),
## and the mark stands before the words' first letter, wherever `align` puts it in `width`.
## A caller drawing words to the left leaves `mark_room` before them.
static func draw_verdict(canvas: CanvasItem, font: Font, at: Vector2, words: String, align := HORIZONTAL_ALIGNMENT_LEFT,
		width := -1.0, size_px := -1, tone := "neither") -> void:
	tone = tone if VERDICT_INK.has(tone) else "neither"
	size_px = size_px if size_px > 0 else type_size("body")  # stage S29: the body's size, by default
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


## Stage S25: a change said by an arrow alone (a headline chip on the top bar, which has no room
## for the figure), carrying its verdict as the board's badge does (web.gd `_badge`, stage S26: the
## same arrow, drawn by `draw_arrow`): a solid
## triangle for the better, a hollow one (its outline) for the worse, a solid one in ink for
## neither, pointing the way the figure moved (`way` 1 up, −1 down, 0 none drawn). Drawn, not a
## glyph (the faces have no ▲ ▼: they came from a fallback font), so no dot or ring stands beside
## it. Stage S27: neither is a plain arrow (a stem and an open head), not a solid one in ink.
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
		label.custom_minimum_size.x = maxf(label.custom_minimum_size.x, arrow_room(size_px))
		label.draw.connect(func() -> void: _arrow_label(label))
	if was != [tone, signi(way)]:
		label.queue_redraw()
	return label


## Stage S25: which way a label's drawn arrow points (1 up, −1 down, 0 none): for the checks.
static func arrow_of(label: Control) -> int:
	return int(label.get_meta("arrow", 0)) if label != null else 0


## Stage S25: how a verdict's arrow is drawn: "hollow" for the worse, "solid" otherwise.
## Stage S27: "line" for neither, a plain arrow (a stem and an open head) in ink: the colour-blind
## reader could not tell the solid ink arrow of neither from the solid green of the better (S27.1,
## finding 10), so neither has a shape of its own, the arrow anyone draws for "it went up".
static func arrow_kind(tone: String) -> String:
	return {"good": "solid", "bad": "hollow"}.get(tone, "line")


## Stage S25: the room an arrow takes beside words of `size_px` (as the glyph it replaces took).
static func arrow_room(size_px: int) -> float:  # the arrow and a pixel either side
	return ceilf(size_px * 0.9)


## Stage S26: the outline of a hollow arrow.
## Stage S27: and the stroke of a plain one (for neither), a little heavier, since it has no fill.
static func arrow_edge(size_px: float) -> float:
	return maxf(1.5, size_px * 0.125)


static func arrow_stroke(size_px: float) -> float:
	return maxf(2.0, size_px * 0.15)


## Stage S25: the arrow's three corners, in a box `wide` across whose middle is `centre`.
## Stage S27: broader and taller in its box (0.9 by 0.78 of the size, was 0.8 by 0.7): the hollow
## one's hole is what tells it from the solid one, and in the old proportions at the board's
## smallest badge the hole was a pixel across. It still fits the room `arrow_room` keeps.
static func arrow_points(centre: Vector2, size_px: float, way: int) -> PackedVector2Array:
	var half := size_px * 0.45
	var tall := size_px * 0.78
	var tip := centre + Vector2(0, -tall / 2.0 * way)
	var base := centre + Vector2(0, tall / 2.0 * way)
	return PackedVector2Array([tip, base + Vector2(-half, 0), base + Vector2(half, 0)])


## Stage S27: the hole of a hollow arrow, as the share of the whole arrow it spans (for the checks:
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


static func _incentre(p: PackedVector2Array) -> Vector2:
	var a := p[1].distance_to(p[2])
	var b := p[0].distance_to(p[2])
	var c := p[0].distance_to(p[1])
	return (p[0] * a + p[1] * b + p[2] * c) / (a + b + c)


## Stage S25: the arrow drawn on `canvas` at `centre`, solid or hollow by `tone`.
## Stage S26: the one arrow for a move on its own, on the top bar and on a statistic's badge on the
## board alike (web.gd `_badge`), so that hollow means the worse in both (the audit's finding 3);
## in the fill of its kind (`mark_fill`), at `alpha` where the board dims it.
## Stage S27: three shapes, each told from the others without colour: solid for the better; for
## the worse the same triangle's outline, its outer edge on the solid one's, drawn as three bands
## (no notch at the corners); for neither a plain arrow, a stem and an open head, in ink.
static func draw_arrow(canvas: CanvasItem, centre: Vector2, size_px: float, way: int, tone: String, alpha := 1.0) -> void:
	if way == 0:
		return
	var ink := Color(mark_fill(tone), alpha)
	var points := arrow_points(centre, size_px, way)
	match arrow_kind(tone):
		"solid":
			canvas.draw_colored_polygon(points, ink)
		"hollow":
			var middle := _incentre(points)
			var inner := PackedVector2Array()
			var keep := maxf(0.0, (_inradius(points) - arrow_edge(size_px)) / _inradius(points))
			for point in points:
				inner.append(middle + (point - middle) * keep)
			for i in 3:
				var j := (i + 1) % 3
				canvas.draw_colored_polygon(PackedVector2Array([points[i], points[j], inner[j], inner[i]]), ink)
		_:
			var stroke := arrow_stroke(size_px)
			var tip := points[0]
			var tall := (points[1].y - points[0].y)  # signed: down the arrow, from its tip
			var stem_foot := Vector2(tip.x, points[1].y)
			# The head's arms reach half the arrow's height back and nearly its breadth across.
			var arm := Vector2(size_px * 0.4, tall * 0.5)
			canvas.draw_line(tip + Vector2(0, signf(tall) * stroke * 0.5), stem_foot, ink, stroke, true)
			canvas.draw_polyline(PackedVector2Array([tip + Vector2(-arm.x, arm.y), tip, tip + Vector2(arm.x, arm.y)]), ink, stroke, true)


static func _arrow_label(label: Label) -> void:
	var way := arrow_of(label)
	if way == 0:
		return
	var size_px := label.get_theme_font_size("font_size")
	var font := label.get_theme_font("font")
	# On the baseline the words beside it stand on, as the glyph was: the middle of the figures.
	var baseline := (label.size.y - font.get_height(size_px)) / 2.0 + font.get_ascent(size_px)
	var centre := Vector2(arrow_room(size_px) / 2.0, _mark_y(font, baseline, size_px))
	draw_arrow(label, centre, size_px, way, str(label.get_meta("verdict", "neither")))


## A tracked-capitals label for a small heading.
static func caps(words: String) -> Label:
	var label := Label.new()
	label.text = words.to_upper()
	label.theme_type_variation = "Heading"
	return label
