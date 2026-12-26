# The game client

How the Godot client, the engine and the model files fit together. The client is written
for no particular model: everything on screen comes from the model's catalogue and the
scenario's `[play]` table, and, for the board, its `[play.web]` table.

Related: [engine contract](00-engine-contract.md), [model format](01-model-format-v0.md),
[save format](04-save-format-v0.md).

## Pieces

| Path | Language | Role |
|---|---|---|
| `crates/core/src/describe.rs` | Rust | The catalogue: every named value with kind, unit, label, help text and result-row name, and the flows into and out of each sector |
| `crates/core/src/explain.rs` | Rust | Why a value changed over the last step |
| `crates/core/src/session.rs` | Rust | A game: run, history, policy changes, pending changes, saved games, forks for looking ahead |
| `crates/godot/src/lib.rs` | Rust | The `PoliSim` class Godot sees: every call the scripts make |
| `crates/godot/src/worker.rs` | Rust | The thread the session runs on, the requests it takes in order, and the threads that look ahead |
| `crates/godot/src/mirror.rs` | Rust | The copy of the game's figures the class reads, and what the worker sends to keep it up to date |
| `crates/godot/src/scenarios.rs`, `play.rs` | Rust | What the start screen lists: scenarios and mods, read without opening one; a scenario's `[play]` table put right |
| `crates/godot/src/convert.rs`, `pack.rs` | Rust | Values between Godot and the engine; the packed save file |
| `crates/godot/src/names.rs`, `rim.rs` | Rust | Where names stand on the board, and how the policies share its rim |
| `client/scripts/main.gd` | GDScript | The screen: the top bar, the board, popups, sheets, the month's report, keys, settings, and the methods the scripted checks call |
| `client/scripts/web.gd` | GDScript | The board: layout, nodes, the group ring, links, gauges, the automatic board |
| `client/scripts/strip.gd` | GDScript | Stage S14.1: the strip under the top bar: the notice line and the situations' pennants |
| `client/scripts/key_page.gd` | GDScript | Stage S14.1: the key, drawn by the board's own code |
| `client/scripts/popup.gd` | GDScript | The one popup, which grows from a node and has Back |
| `client/scripts/lever_panel.gd` | GDScript | A policy's popup: controls, cost, vote, "In a year", history |
| `client/scripts/add_policy.gd` | GDScript | Stage S15.1: the Add policy sheet's content: the areas, and each area's policies not in force with cost, vote and the groups For and Against (it replaces `introduce_list.gd`) |
| `client/scripts/search.gd` | GDScript | Stage S15.1: the search field on the top bar, its index and its list of matches |
| `client/scripts/indicator_card.gd` | GDScript | An indicator's popup (also a budget line's, a top-bar figure's, a situation's) |
| `client/scripts/group_card.gd` | GDScript | A group's popup and a household's account |
| `client/scripts/sheet.gd` | GDScript | A sheet laid over the board: the Budget, Parliament, a question, election night, help, the key |
| `client/scripts/budget_panel.gd`, `politics_panel.gd` | GDScript | The contents of the Budget and Parliament sheets |
| `client/scripts/month_report.gd` | GDScript | The month's report |
| `client/scripts/start_screen.gd` | GDScript | The start screen |
| `client/scripts/trace_panel.gd`, `breakdown_panel.gd`, `chart.gd`, `bar.gd` | GDScript | "Behind last month's change", the breakdown tables, the history chart, a signed bar |
| `client/scripts/plate.gd` | GDScript | The plate at the head of a question's sheet, election night, the end of a term and the start screen ([Plates](#plates-stage-s183)) |
| `client/scripts/focus.gd`, `contrast.gd`, `settings.gd`, `answer_figures.gd`, `country_map.gd` | GDScript | The keyboard's ring and tooltips; the contrast and colour-blind measures the checks use; settings read one way; the figures beside a question's answers; the map on the Parliament sheet |
| `client/scripts/format.gd`, `palette.gd`, `sound.gd` | GDScript | Numbers, dates and units for people; the look (colours, type, pictograms, theme); the interface's sounds and its music |
| `client/scripts/web_probe.gd`, `tools/web/smoke.js` | GDScript, JavaScript | The web build played in a browser: the game says what it shows, and the script presses it ([How the client is tested](#how-the-client-is-tested)) |
| `tools/build_client.py`, `tools/check_client.py`, `tools/run_tests.py` | Python | Puts the bridge's library in `client/bin` in one step; runs the client's scripted checks ([How the client is tested](#how-the-client-is-tested)); runs the Python tests in parallel |
| `client/icons/`, `client/fonts/`, `client/sounds/` | Assets | Pictograms from game-icons.net (CC BY 3.0), Jost and IBM Plex Sans (OFL), recorded desk sounds from Kenney and others on OpenGameArt (CC0) and the music "Waiting II" by Kistol (CC0); each folder holds its credits or licences |

## Starting a game

Stage S7.1. Started with `--scenario=PATH` (after `--` on Godot's command line, as the
tests and the Valmora launcher do), the client opens that scenario, with the mods in
`--mods=a,b` (folders) after the scenario's own, in `--language=CODE` if given, and with the
scenario's own seed unless `--seed=N` gives one. It
stays at step 0, and every figure reads as awaiting the first month. Without it, it shows
the start screen (`client/scripts/start_screen.gd`): every scenario with a `[play] title`
under the game's `models` folder except one that says `listed = false` under `[play]` (Valmora;
the bridge leaves it off the list and the checks open it by its path). With one country the
card names it in the display face and gives its `summary`; a list stands there only when there
is more than one to choose. Stage S43.2: the list has three, in the order of their paths: the
United Kingdom in 2025 (chosen first), then the 2017 Parliament as the Conservatives and as
Labour (`models/uk2017/scenarios/2017_conservative.toml`, `2017_labour.toml`). Stage S43.5:
scenarios with the same title and a `[play.wing]` table are one item; under it a table of their
wings in `order` (a row each, chosen as a radio button: name, `mps` as a share, `aim`, `core` with
the pictogram `core_icon`, and `trust`, the chosen wing's figure for each row, marked good above
the middle figure and bad below); the chosen row's file is the game started. The bridge's
`scenarios()` passes `wing`. The screen is in two halves: the country's map (`country_map.gd`, from the scenario's `[play.web] map`) in plain Commons green (`Palette.MAIN`) on the left, and the card on the right. The map is hidden when its half is under 160 pixels, or when the scenario has no map, and the card then stands in the middle. The mods for its model (a mod that names another model is not
offered), from the game's `mods` folder and the player's own (`user://mods`, created if
missing and named on the screen), each with a tick box and its description; a mod that cannot
be read is shown with its error. The game is in English: the card has no choice of language
(the language files and their checks stay; [text](08-text.md)). **New game** starts the
scenario with the ticked mods and a seed of its own (below) and plays its first month, so that
no figure is blank (stage S13.6); **Load**, when the scenario has a save, opens it and loads the save, mods and all. The title
bar names the mods in play, and notes from loading them ([mods](07-mods.md)) are shown when
the game starts.

A game opens straight on the board, with its first month played.

**The seed.** A new game from the start screen or the Menu draws a seed of its own
(`main.new_seed()`), so that each game meets its chance events in other months. The bridge's
`open_with_params` (`Session::open_seeded` in the engine) opens the scenario with it. The save keeps
the seed, so a loaded game plays on as it would have. A run without a display and a scripted run
(the checks, the tour) keep the scenario's seed unless `--seed=N` is given, so no recorded hash
moves.

## The screen

The window holds the top bar, the strip under it (34 pixels, always there) and the board
below them, and over them at most one popup and one sheet and the month's report.
Nothing else. Only the window's size changes the board's: the report, the notices
and the popups float over it (stage S14.1).

**The top bar.** From left to right: the country (with the mods in play) and the month; a
button for each of the first six values of `[play] headline` (or of `watch` when there is
no `headline`), showing the value and its change on last month, which opens that value's
popup; the search field (stage S15.1, [Search](#search)); **Add policy** ([The Add policy
sheet](#the-add-policy-sheet)); a status line; **Next month**, **3 months** and **Year**, which
are one segmented control (the main button and a pale button for each run); **Budget** and **Parliament**; "?", which opens the key; and **Menu**.

**What gives way on a narrow bar (stage S17.1).** The bar never needs more room than the
window has, and what gives way as the window narrows does so in a stated order, each step
only when the one before was not enough: first the words on **Budget** and **Parliament**
(their pictograms stay) and on **3 months** and **Year** ("3 mo", "1 yr"); then the search
field, from 190 pixels to 150 and then to its button, the magnifier alone (it opens to type
in, with "/", Ctrl+F or a click, and shuts again when it loses the keyboard empty; while
it is open the figures give way to it); then the headline figures, one at a time, least
important first: in the order of `[play] give_way`, then any that names not, from the
right (each is still on the board or in the Budget); last, Add policy's words. Approval and
political capital never give way. On the UK three months in, the words go at about 2,130
pixels, the search field shuts at about 1,900, and the figures go at about 1,790 (GDP),
1,680 (debt), 1,570 (inflation), 1,480 (unemployment) and 1,340 (the budget balance): at
1920 wide every headline figure shows. The smallest window is 1,200 pixels wide (1,100
before: the bar's fixed parts alone need about 1,170). The country's name is cut short with
an ellipsis at the width of the month under it (its tooltip has it whole, with the mods).
`main.bar_state()` says how far the bar has given way. Pressing the month opens the last month's report
again (or closes it). A `headline` name with a leading `-` is shown negated. A
figure's label is `[play] labels[key]`, else the catalogue's. Approval and political
capital lead the top bar: capital with what the bills waiting will cost ("bills
waiting N"), or, in red, how far short it is when they cost more than there is ("N short",
alone since stage S17.1: both figures together pushed a headline figure off a 1920-pixel
bar; the tooltip has the rest). They never give way,
and the bar is drawn above every popup's and sheet's veil. The centre of the
board shows the approval, and not the capital.

**The strip** (`strip.gd`). At its left, under the date, one line: a notice (6 s), an
ordinary month's news (3 s) or a problem (in red, until clicked; a click on a notice of
several lines opens the whole of it). At its right, the flags in force as pennants: each
situation, a question waiting ("Decide: <label>", yellow with an ink edge) and each answer while it lasts
([Situations](#situations), [Dilemmas](#dilemmas)). Pointing at a pennant says since when
and gives its `doc`; a click on a situation's lights its statistic and opens the situation
(stage S15.1), and a click on a question's asks it. The pennants are rebuilt only when they
change.

**The menu.** Save, Load; "Amounts a year" (a check item: flows at an annual rate or per
step); "Size of the screen" (Automatic, 100%, 125%, 150%, 175%, 200%); "Size of the text"
(100%, 115%, 130%, 150%); "Full screen" (F11); Sound (a check item), Volume (25%, 50%,
75%, 100%) and Music (a check item: a quiet piece looped under the game, which follows Volume
and is silent with no display); "The key" (K); Keyboard; Credits; "Letter keys" (a check item); and New game, last.
There is no item for reloading the model: F5 does it ([Reloading a model](#reloading-a-model)).
The screen size is `ui/scale` in `user://settings.cfg` (0 for automatic: the window's height
over 960 pixels, rounded to a quarter and held between 1 and 2, applied as the window's
content scale); the size of the text, sound, volume and music are kept there too. Keyboard is a
sheet with the keys. Credits is a sheet of its own with the credits for icons, type, sounds,
music and the map.

**Sounds** (`sound.gd`, stage S42). Recorded desk sounds, CC0 (`client/sounds/CREDITS.md`),
each trimmed, faded 5 ms in and out, mono Ogg Vorbis: paper for a card opening and closing, one
of three soft wooden taps (`AudioStreamRandomizer`, no repeat, pitch within 4%) for a control,
a gavel for a bill, a file closed for a bill withdrawn, a page turned for a month, a thud for a
change refused or a month gone badly, a bell for a question and a deeper bell for an election. Pointing makes no sound. Each
event lies within −22 to −19 dB of active loudness and 600 ms (the election 2.5 s); a tap
within −27 to −23 dB, 250 ms, at least 3 dB under the softest event. `feel_check.gd` decodes
every file and measures these, and `tests/test_sounds.py` checks the files, imports and credits.

**The key** (`key_page.gd`, stage S14.1). A sheet, opened by "?", K or the menu: one row
each for policies, indicators, groups of voters, links and situations, each with a sample
drawn by the board's own code (small boards in demo mode, `web.gd`, and the strip's
pennants), so it cannot drift from the board; the groups' row states the scenario's
`approval_good` and `approval_bad` and the gauge's full mark.

**Keys.** Handled by `main.gd` unless a text field has the focus:
Space, Enter or Keypad Enter, next month (not while a question waits); B and P, open or
close the Budget and Parliament; A, open or close the Add policy sheet (stage S15.1); "/",
focus the search field and select its text; K, open or close the key; Esc, close the popup,
else the month's report, else the topmost closable sheet; F11, full screen; F5, reload the model's files. Ctrl+F focuses
the search field too. In the search field the arrows move between matches, Enter
opens the chosen one and Esc clears the search and leaves the field. No key moves the
board.

**The keyboard inside a popup or a sheet (stage S17.1, `focus.gd`).** Opening one takes the
keyboard into it: to the card itself, so nothing wears the ring until Tab is pressed. Tab
and Shift+Tab then go through its controls in the order the card is built (top to bottom,
left to right) and round again, never out to the board or the top bar behind; what the
keyboard reaches is scrolled into view. Esc closes the topmost thing (a popup over a sheet
before the sheet) and the keyboard goes back to whatever had it: the button that opened
the sheet, the Budget line that opened the popup. So a popup opened from the search
closes first and leaves the search as it was; Esc there then clears it. Whatever holds the
keyboard shows it: a ring 2 pixels wide, 3 clear of the control, in `Palette.FOCUS` (ink), the same on buttons, links, fields, sliders, menus and text that can be
selected; a check box wears it as its own outline. The row chosen in a menu or among the
search's matches has an ink edge down its left as well as its tint. The pictures on the key
are not controls and the keyboard passes them by.

**The month buttons** are off while the game is busy, while a dilemma waits (their tooltip
then says to answer it first) and after the player has lost. Advancing asks the engine at
once, then closes the popup, the report and the notice line, and records what the report
will compare with. A month asked for
while the engine is finishing something else is kept and runs after the month in hand,
never dropped. Queued months do not run while a sheet is open or under election night.

## The board

Stage S13.2. `web.gd` is one `Control` filling the window below the top bar and the strip,
drawn in layers (the rings, area names and families' names; the links; the nodes and their
effects) so that pointing redraws only what moved, and a layer is redrawn only while
something on it moves (stage S14.1): a link drawing in or fading, a node lifting, a pulse,
the links' flow while the pointer is on a node. With a popup open and nothing happening,
nothing is redrawn. The layout is authored and stable: nodes are placed by rule from the
scenario's `[play.web]`, never by simulation.

**Fixed** (stage S14.1). The board is the screen. It cannot be dragged or zoomed: a drag
and the wheel do nothing, and no key moves it. It fills the room it is given and nothing
docks beside it. It is laid out again only when the window's size changes, when the
groups' shares are first known, and when a policy comes onto the board or leaves it (the
nodes then glide to their new places over 0.3 s). Sizes scale with a unit,
the smaller of the width over 1.55 and the height, over 800 pixels, held between 0.72 and
2.2.

**Motion.** When a month turns, the group gauges, the statistics' figures, the badges, the
approval figure and the centre's rim move from their old values to the new ones over 0.35 s
(`MOVE_TIME`, cubic ease out). The top bar's figures count to their new values in the same time
(`COUNT_TIME`). Nothing waits for it, and a month that comes mid-move starts from what is on
screen. A run without a display skips it. At rest the board redraws nothing.

**The paper.** A faint grain lies over the ground (`Palette.PAPER_GRAIN`: a 512 px tile,
`client/grain.png`, made by `tests/make_art.gd` from the engine's own noise, in ink at no more than 4%). Cards stay white.

**Rings.** Concentric ellipses, wider than tall, fitted to the window, and a circle for the
groups.

| Place | Nodes |
|---|---|
| Outer ring | Policies, in an arc for each area, in the order `[[play.web.areas]]` lists them, with the area's name set along the rim outside. An area's share of the ring is what its policies need, or what its indicators need on the middle ring over the same angle, whichever is more. Where the first area begins is tried at up to eleven places round the rim (`START_TURNS`: five from stage S14.5, eleven since S15.3) and the first that labels every policy and indicator at rest is kept, else the one that labels most. The rim holds only policies in force (and ghosts): since stage S15.1 there is no "New policy" node; the policies not in force are on the Add policy sheet |
| Middle ring | The indicators of each area, in that area's sector; down the sides, a sector too narrow for them in one row puts every second one in a second row on an inner ring, between the first row's nodes; above and below the group ring an area takes more of the rim instead |
| Group ring | Stage S14.4: one circle round the centre, as large as the indicators allow. Each group is an arc of it ([below](#the-group-ring)) |
| Centre | One medallion, filling what is inside the group ring (radius 58 to 120 pixels at a unit of 1) |

A board with more nodes than its rings hold draws them smaller, to two thirds of their
size at least, and never overlapping.

**Labels.** Every node that has room for one gets a label at rest, the largest nodes first
(indicators before policies of the same size, the groups last). Policies label towards the
centre, indicators outward, then below; each tries a wide label, then one on two lines,
then the other places round the node, and takes the first that clears every node, the
group ring, the rim's area names and the labels already placed; up to three rounds of
repair then place a failed label first among its neighbours, kept only if all still fit.
The largest nodes have the larger type. The groups' names, each just outside its arc, are
shown at rest only when every one of them fits, else none (a group pointed at shows its
own). A policy's label on the board is `[play] labels[<policy key>]` when the scenario gives
one (stage S15.3: "Police and courts" for "Police, courts and prisons"), unless a result row
has that key; its popup keeps the whole name (the node's `long_label`). A node lit by search
or a situation shows its label too, and while a search matches six nodes or fewer, so do
they.

<a id="the-group-ring"></a>**The group ring** (stages S14.1 and S14.4). Each family takes
room for its number of groups, apart from the next by a gap of 16 pixels (3 between two
groups of a family); the first family is centred at the top, and each family's name is set
once along the inside of the circle. Within its family, each group's arc is as long as its
share of the electorate (`share`, taken once, when first known, so the ring never shifts
from month to month), and never shorter than 1.02 times the band's thickness (`ARC_LEAST`,
stage S15.3: room for its pictogram, set square). The band is 34 pixels thick at a unit of
1 (about 42 at 1920x1080). Stage S15.1: when the ring cannot hold every group at that
thickness inside the room the indicators leave, the band thins until every arc still takes
its least length, never below two thirds of its full thickness; `board_check.gd` proves a
ring of thirty groups in seven families at 1366x768. Stage S15.3: every family is named
once; a family name longer than its family's arc takes room from its neighbours', the names
being pushed apart round the ring until none overlaps (if together they are longer than the
ring, none is set). Just outside each arc, 3 pixels off, runs its
approval as a gauge 7 pixels thick (9 at 1920x1080): a pale track filled from the arc's
start in proportion to approval, full at 60% (`APPROVAL_FULL`), green from
`approval_good`, red under `approval_bad`, slate blue (`MIXED`) between, pale grey (`NO_FIGURE`) with no figure. A group
is pointed at and clicked anywhere on its band and gauge.

**Node kinds.**

| Kind | Shape | Size | Gauge and marks |
|---|---|---|---|
| `policy` | Disc with a pictogram | Three tiers, from `size`: radius 17, 22 or 29 pixels at a unit of 1 | A gauge arc over three quarters of a circle from the lower left: where the first lever's value sits between its minimum and maximum (when the maximum is more than four times the starting value, and the minimum is nought, the top is twice the starting value). A short ink tick across the gauge marks where the setting stood when the game began (2024), shown only on a policy that has moved from it. A short dark yellow line on the gauge marks the change waiting, and a yellow dot on the node says one is waiting on any of its levers. A policy to be introduced, its bill waiting, is a ghost: dashed edge, faint pictogram, no gauge |
| `indicator` | Ring with a pictogram | The same three tiers | Its ring is one ink (`rings = "kind"` in `[play.web]` colours it by kind instead: green for a good thing (`better = "high"`), red for a bad thing (`"low"`), blue for the rest). A triangle on a small badge for last month's rise or fall, green or red where `better` says which is good and ink where it does not; a pulse after a month in which it moved by at least 0.1 points (a rate) or 0.5%; the pulse is ink |
| `group` | An arc of the group ring with a pictogram | The arc's length, as above | The approval gauge. A group with a `note` and an approval of nought shows a dash and a grey gauge |
| `centre` | Large medallion | | The government's approval, its change, the months to the election ("Election in N months"; with one month left "Election next month", bold on the waiting yellow; "Election this month" at nought), and a seats line, "411 seats now · 326 to win", with a solid green dot when the seats are at or above the number to win and a hollow red ring below it. The seats count the governing parties together from the `[play.web] projected` row ("If held now"), against `majority`; there is no seats line out of office or in a model with no election. The inside of its rim fills from the top as the term passes. It shows no political capital (the top bar does); a line too wide goes on two |

The `introduce` kind (a dashed disc with a plus, "New policy", at the end of an area's arc)
was removed in stage S15.1.

The centre's approval is `[play.politics] support` (else the first headline value).
Questions and answers are pennants on the strip only ([The screen](#the-screen)). A
situation in force is a pennant on the strip and also, since stage S15.1, a small pennant on
a staff at the upper left of the statistic it belongs to ([Situations](#situations)), one
per situation, green for a good one and red for a bad one (`node_flags`).

**Search and lighting** (stage S15.1). While a search has text, every node that does not
match (but the centre) is drawn faint, and the match chosen in the list is lit. A lit node
(`light(key)`, also used by a situation) wears a broad yellow ring with an ink hairline
outside it, drawn under the labels, and pulses once.

**Links.** Only the node under the pointer (else the selected node) has links drawn; the
rest of the board dims at once, in one redraw, and the links draw in over about 0.15 s.
Leaving a node waits 0.15 s, so crossing a gap does not blink the links. A link has a
direction (an arrow from cause to effect), a tone, a sign and a strength (the flow of its
dashes, and which links are drawn). Stage S42: every link is drawn in one stroke
(`Web.link_width`: twice the unit, snapped to half a pixel, at least 1.5), antialiased; its
head is a narrow dart with a shallow notch at its back (stage S44: `Web.head_shape`, 1.56 times
as long as it is wide, 4.5 link widths long and never under 17 px), drawn from its exact corners
at the screen's own pixels, pointing at the middle of the node it reaches. The curve ends at the
head's back and runs straight on under it, so the line meets the head along its middle. Each end stands
`LINK_GAP` (5 units) clear of the node's ring and gauge, turned aside (`END_TURNS`) where
the head would touch a statistic's badge. Each curve takes, from `LINK_BENDS`, the bend that
stays on the board and off the centre and crosses the fewest names of the lit nodes
(`_tessellate`, `route`). Its tone says whether the effect is good for what it reaches
(stage S14.1): green when it moves the target the way its `better` wants (for a group,
approval up), red when the other way, blue when the target has no `better`, and grey for a
link read from the formulas, not measured. A small square of card by the arrowhead holds +
(the target rises) or - (it falls), so colour never carries the direction.

- A policy's links go to indicators and groups. For the policy's first lever, the client
  takes each row's change from the effects table (below), divides it by that row's scale,
  the median change in that row over every lever of the table above a floor of 0.0005, so
  that a rate and an amount of money compare, caps the ratio at ten, and multiplies it by
  the square of the target's tier. The seven best indicators are drawn, and the budget balance
  (`[play.web] balance`) as well whenever the policy moves it.
  A policy of several levers is measured by its first, so a link's sign always means
  "raising this". Until the table has arrived, or for a target it does not cover, the links
  go to the nodes the policy's levers reach through the model's formulas without passing
  another node on the board (a search over each catalogue entry's `inputs` and
  `lagged_inputs`), drawn grey at one strength. A ghost has no links. This search is the
  board's own (`reaches`). It stops at the first node shown along each route.
- **A line to a group** is drawn only while the law stands away from its 2024 setting (where
  the game began) or has a change waiting. An untouched law draws no line to any group. Its
  weight is the group's approval in points from `board.set_standing(table)`, where `table` is
  `{policy key: {group key: points}}`, built by `main.gd` from `[play.web]` `group_laws`
  (a row over the groups for each law, in units of utility) times `group_slope` (approval for
  one unit) times 100; before a table is given the weight is the effects table's step times the
  way the law has moved. A change waiting shows its preview. The five groups the law moves
  most are drawn (the five its card lists under "Most affected now"; the three strongest before a table is
  given), the dashes at their fastest at 2 points. A policy that has moved wears a short ink tick
  on its gauge at its 2024 place.
- An indicator's links come from the policies that move it most, the same table read the other
  way, seven at most. A group's come from `movers(group)`, which returns only the laws that
  have moved or have a change waiting.
- While the table arrives for a node held under the pointer, its links change at most once,
  from the formulas' to the measured; measured links already shown stay until the pointer
  moves on.

**The effects table.** After a game opens and 0.3 s after each month (later if the engine
is busy), the client calls `request_effects_first(first, levers, 12)`
([Looking ahead](#looking-ahead-stage-s131)) for every lever of a board policy, and (stage
S15.1) the first lever of every policy not in force, not yet measured this month, `first`
being the levers of the policy open in a popup, else of the
policy under the pointer. A pointer resting 0.25 s on a policy not yet measured while the
table runs asks again with that policy first. For each lever the client keeps, for each
row, the change as a share of the as-is value (ten times the change in the rate, for a
rate), signed as for a rise when the table had to nudge the lever down. The last table's
values stay in use until the new month's replace them lever by lever; a table the bridge
restarts by itself after a lever change is taken as it comes. While the table runs, a
node pointed at whose links are not all measured shows its name and detail only. A loaded
game gets the table kept in its save straight after `loaded`, so nothing is asked for
until the next month.

**Pointing and selecting.** Pointing sets the hover, which the links follow, and lifts the
node; a click on a node opens its popup and selects the node while the popup is open. The
pointer leaving the board, or a popup or sheet opening over it, clears the hover. The
focused node's label sits on a tag with its value and change under it.

**What a node says.** After each month the client sets every node's value, change and trend
and pulses those that moved notably. A policy's value is its lever's value as the policy's
`levels`, `unit` and `per` read it; one whose repeal waits says so. A group's state is its
approval's `good`, `mixed`, `bad` or `none`. Stage S14.1: an engine event refreshes only
what it changed: a month refreshes the screen (during a run of months only the date
follows each month, the rest once the run ends); the effects table, a forecast, an
explanation or households touch only their own panel.

**The automatic board.** A scenario with no `[play.web]` gets a board made from the model:
one area for each lever `group`, in the order the model names them (levers with none go to
"Policy"); one policy for each lever, of the largest tier when the model has twelve levers
or fewer and the middle one otherwise, with a generic pictogram; the `headline` and `watch`
rows as indicators (the largest tier for a headline row, the middle one for the rest), each
in the sector of the first area whose levers reach it through the formulas, or of the area
with fewest indicators; no groups, so the middle is empty. Nothing is hidden and nothing can
be introduced.

## Popups

`popup.gd` shows one popup at a time: a card 640 pixels wide, one column, sized to what it
holds (on the board, no wider than the room beside the centre disc, less 16 pixels each side, when that room is at least 544 em; otherwise the usual width), that fades in and rises 8 px over 80 ms (it is placed by the node, top-bar figure or budget line that was
clicked), closes faster than it opens, and dims the board, which then ignores the pointer. Esc or a click
outside closes it. Following something inside it (a cause, a policy, a group) replaces its
content and offers **Back**; a section opened inside asks it to fit again. At 1920x1080 no
popup needs a scroll bar. `main.popup_kind()` names the kind open: `policy`, `indicator`
(also a situation's), `group` or `household`, and `add_policy` while the Add policy sheet is
open (the `introduce` kind went with the "New policy" node in stage S15.1).

**Policy** (`lever_panel.gd`). The area, the policy's whole name (`long_label`), and its lever's `doc` when it has
one lever. It opens with its main controls (stage S14.1): its first lever, and any rate
among its first three (Income tax's three rates, not its thresholds); the rest wait under
**More** ("More: " and their names, or "More: N further settings"). One control for each
lever, with its setting now and any change waiting (in the dark yellow of waiting, with **Undo**):

- A number is a slider with an exact field. Rates are typed in percent; money in major
  units, or in millions (`m`) or billions (`bn`) when the top of the range is at least ten
  million or ten billion in the units shown; a lever whose unit is per step follows the
  "Amounts a year" choice, so a monthly amount is typed as a yearly figure and divided by
  twelve, to the penny, when it is sent to the engine. An age or a year is whole; with a
  `unit` of `multiple` the field reads as a change on 2024's rates, and nought as "2024 rates"; with `per`, the amount
  is followed by it.
- A policy with `levels` is a row of named steps, from the lever's minimum (the step at 2024 is named "As in 2024", or for example "Means-tested, as in 2024").
- Stage S98: a setting with `next` (two rows: the value a timetable takes it to next, 0 for none, and the month it is
  reached, counted from the start) says so under its slider ("→ 66 years, October 2020"), while no bill of the
  policy waits. A further setting that says `shown = true` in `pers` is not folded under "More".
  With `while` (a row) it is shown only while that row is above nought, a bill for it waits or it is off its
  start. An age that is a setting reads in years and months ("65 years 4 months"), and its history stands between whole years.
- Stage S99: a figure of the board that moves in steps may name a `because` (Bank Rate's rule): its card gives that one
  cause for the whole move, none in a month without one, and its history is drawn as steps. `causes` of `[play.events]` also name an answer whose
  time is over (`ends`, `given`, `by`) and a row that rises (`grows`), under what they move in the month's report.
- While the law in force stands away from its 2024 setting, a muted tick on the slider's track marks that setting, captioned "2024". Then, under the controls, **Most affected now** lists up to five groups the law moves most, each with a link, a bar and its figure in points (`show_groups_now`). A law at its 2024 setting shows neither.

A change is a bill: the bridge's `set_lever` takes it and `bill_cost` prices it. The popup
shows the cost in political capital of the bills waiting against the capital there is (and
says when not all can be put to the Commons), and, from `vote_preview`, the vote each
would get ("The Commons would pass this ..." or "would vote this down", with the count),
with a note when the capital left after the bills before it does not cover its cost.
Without a legislature the popup says that changes take effect from next month.

*In a year.* Under the controls stands the policy's history chart, with the player's changes
marked; once a control has moved, "In a year" takes its place (stage S14.1). With a change
waiting in the policy's levers, 0.05 s after the last edit (stage S14.4; a newer forecast
stops an older one in the bridge) the client calls `request_forecast` over 12 months with
the policy's levers at their present settings. "As is" is then the game with all the
changes waiting, and "changed" the game with this policy's change taken out, so the table
reads as what the change adds. While it runs the last figures stay, greyed, under a small
"measuring" mark; afterwards the heading names the setting ("at £2,500 a car",
"repealed"). The rows are the budget balance first;
then up to three lines of the Budget and up to six indicators on the board, taken in the
order of how far each moves for its size (a rate against at least two points, else a share
of its value) weighted by the square of its tier; then, under "Groups most affected",
the five groups whose approval moves most, in points. A bar is solid green where the board's
`better` calls the change good and hollow red where bad, ink where it says nothing. Each name
opens that indicator's or group's popup. A policy not in force and one with `levels` have
no history chart.

*Introducing and repealing* (stage S13.5; the sheet, stage S15.1). A policy is in force
when its first lever is not at its `off` setting. A policy with an `off` and one lever, not
in force, is available: off the board, and offered by the Add policy sheet
([below](#the-add-policy-sheet)). Choosing one there closes the sheet and opens its popup,
"not in force", set to the smallest step in (the next level, else a tenth of the range,
towards the other end when that would pass the top) as if picked, so its cost, vote and
**In a year** show at once; another setting may be picked, and nothing is sent until **Put
to the Commons** ("Bring it in" without a legislature). The bill stands as a ghost until the
vote; when the lever leaves its `off` setting the ghost grows onto the board and the policy
leaves the sheet. A policy in force with an `off` has **Repeal**, which sends the `off`
setting as a bill and shows its cost and vote; when it passes, the policy leaves the board
and is available again. An `off` on a policy of several levers is ignored.

**Indicator** (`indicator_card.gd`). The figure and last month's change ("awaiting the
first month's figures" before a month has run); its history, with the player's changes
marked and a menu to lay over it one other board indicator with the same unit; **Why it
moved last month** (`trace_panel.gd`; [Explaining a change](#explaining-a-change)), whose
inputs open their own popups; **Who gains, who loses**, when the value has breakdowns
(`breakdown_panel.gd`): those of `[play] breakdowns` whose total, in `breakdown_totals`, it
is, or, for `breakdown_all`, every breakdown with no total of its own; and **Driven
by**, the policies that move it, strongest first, from the effects table (else from the
formulas), each opening its popup. A value that is not on the board (a Budget line, a
top-bar figure, a cause followed) gets the same popup without its area.

**Situation** (`indicator_card.gd`, stage S15.1). A situation's own popup, opened by its
pennant, its line in the report or search, never by a chart of noughts and ones: "In force"
or "Not in force", "since <month>" while in force, its `doc`, and **Triggered by**, the label
and value now of the statistic it belongs to, a link to that statistic's popup. It grows
from that statistic's node, which is lit; a situation with no node opens under the strip
and has no "Triggered by". It has no "Behind last month's change". Stage S21: a situation that is a
threshold on one value (the catalogue's `trigger`) draws, under that line, the value now as
a mark on a short ink line against its two thresholds, each a tick named "starts" or
"ends", the mark in the situation's colour while it holds; any other draws nothing more.

**Group** (`group_card.gd`). The approval row's figure and change (a dash for a group whose
`note` applies, with the note); its history against the national rating; its share of the
electorate as a hundred figures; **Driven by**: one row for each law the player has
moved from its 2024 setting that moves the group (the law's name, a link to its card, a bar and a
figure in points of approval: the group's `group_slope` for the law times how far the law has
moved times 100), then, when it is not nought, one row "Your decisions", then each other driver of
`group_drivers` as a signed bar with its figure in points, read from `cells()` at the group's
place in the group dimension (the member whose `group_share` is nearest the group's share). All
rows share one bar scale, the strongest first; a row too small to print is hidden. With more than
five laws the strongest four show and the rest fold under "N more laws". There is no total and
no row for the lumps "The government's decisions" and "Where the government stands". The built
table comes from `main._group_drivers` and `main._law_table`. A group in
`group_drift_movers` has its "Share of voters" heading read "23.5%, heading for 24.5%" (the share now and
the share it is heading for) when they differ in a printed digit; inside are "Driven by" with the
law as a link, or the stance as a link that opens Parliament at "Where the government stands"
(the target "parliament:<section>", `PoliticsPanel.open_section`), then a chart of the share over
time. Below "Driven by" is a fold **One step up in**: up to five rows from `main._group_steps`, each a law in force whose next step up (`_step_up`) would move the group most, with the law's name as a link to its card, the size of the step, a signed bar and a figure in points, under the column head "In a year"; it shows once the effects table is measured. A group with no mover (the public sector workers) has no "Moved by" row. A group that does
not drift shows its share alone. and **Households**: the bridge's `request_records(entity, flag, 8,
columns, key)` for the group's `households` flag, with the columns `household` names, shown
as eight pictograms (adults and children), each with a tooltip, which open **a household's
account**: the lines of `household.account` for the year (a leading `-` takes the amount
away) and its net income, "before housing costs; other income is not in the model". A group
with `estimate` has no `households` flag, and says where its membership comes from in their
place. Stage S15.3: a belief group (the `low_group` or `high_group` of one of `[play.web]
stances`) says under its approval which stance it reads and where the government stands on
it ("Liberty or order: 1.0 to order, their way", or "as in 2024; they want order" within 0.05 of nought), and opens with **Driven
by** unfolded.

## Sheets and the month's report

`sheet.gd` is a sheet over the board with a title and a close button, closed by Esc or a
click outside when `closable`. Opening one closes the popup and any other sheet.

- **The Budget** (`budget_panel.gd`): the flows into the sector named by `[play] government`
  (revenue) and out of it (spending), this month and last, with totals, each line opening
  its popup; its title says "at an annual rate" when amounts are shown a year. Its lines
  are the budget lines the year-ahead table may list.
- **Parliament** (`politics_panel.gd`, only with `[play.politics]`; stage S30: a party with a
  scandal running wears a megaphone mark and "Scandal · N mo left" on its row in the parties list, from the model's `scandal_running` or the row `[play.politics] scandal`
  names): the House as rows of
  seats by bloc, the governing blocs first, a line at `majority`; for each bloc its voting
  intention and change, its seats, and its seats if an election were held now (blocs under
  half a percent with no seats are hidden); the government, its seats, rating and turnout;
  the month of the next general election; the issues voters weigh against the last election
  (`issues`, `issues_at_election`); and "Approval by group" ("The country by group" until stage S22): each group's share,
  approval and change, a row opening the group's popup. Stage S15.3, in folds: **Where the
  government stands** (open first when `[play.web] stances` has any, else "The parties"):
  each stance a scale: a line with ticks, nought in the middle captioned "2024", a marker
  at the stance's value, each end's words with its belief group and that group's approval, and
  under the scale what moved it last ("last moved by <policy>, <month>": the newest passed bill
  among the levers the stance's formula reads, from the catalogue); and **Approval by place** ("The country by place" until stage S22): a row for each of `[play.web] places`, with
  its share of adults, its backing for the government (or the `note` and a dash) and last
  month's change. In a month with an election a sheet gives the results (votes, seats,
  change) and the new government. In the month after a change of government, Approval and Coalition show no change and the Change column of the parties, groups and places reads a dash (`politics.new_government`). With `[play.politics] supply = true` partners may come and go, and it is a change of government only when the player's own bloc comes in or goes out (stage S81). When the player's bloc is out of government the game is
  over: time stops, and a saved game can still be loaded.
- <a id="the-add-policy-sheet"></a>**Add policy** (`add_policy.gd`, stage S15.1), opened by
  the top bar's button, A, a search result for a policy not in force or a report line
  about one: the areas down the side in board order, each with its pictogram and how many
  policies it has to add (greyed when none; a tooltip gives the count); for the area chosen (at first
  the first with something to add, or the area of the policy asked for, scrolled to its
  row), each policy not in force with its pictogram, its `line` (else the first sentence of
  its lever's `doc`), the smallest step's cost in political capital, the vote
  `vote_preview` gives it (the word Commons, then a tick and the count when it would pass, a cross and the count when it
  would be voted down, a cross and the shortfall when the capital is short), and the groups **For** and **Against**: the three whose approval the effects table
  has the smallest step raise most and the three it lowers most (moves under 0.0005 left
  out). The list scrolls when it is taller than the
  window leaves. Choosing a row closes the sheet and opens the policy's popup at that step.
  It is rebuilt each time it opens.
- A question (a dilemma), election night, Keys and the key are sheets too.

<a id="search"></a>**Search** (`search.gd`, stage S15.1). A field on the top bar. Its
index, built once per model (and on reload), holds every policy, indicator and group on the
board, every policy not in force and every situation, each with the words it is found by,
in order: its label; its `also` words; its levers' names and labels, its model name and its
whole name; its `doc`. A query matches a thing when every word of it is found in one of
those; matches rank by the latest of those places any word needed (the label first), then
by whether the label begins with the first word, then by kind (policies, statistics,
groups, situations, policies to add). Each key typed runs the query on the index, with no
engine call. Under the field a list shows the first ten matches grouped by kind ("and N
more on the board" for the rest, "Nothing called that." for none; a second list is headed "Other statistics"); the board dims to the
matches' nodes (a situation's node is its statistic's) and lights the chosen one. The
arrows and the pointer move the choice; Enter or a click opens it: a node's popup, a
situation's popup on its node, or the Add policy sheet at a policy not in force. Esc clears
the field and leaves it.

**The month's report** (`month_report.gd`). After the months of an advance have run, the
report is filled; several months played at once give one report, headed with the first
and last month. It has up to five sections: *Bills*, each change put to the Commons since
the advance began, in words such as "Fuel duty to 62.95p a litre", "Electric car grant
introduced at £2,500 a car", "School breakfasts, introduced: Every primary school" (a level is
named) or "Electric car grant repealed", marked passed, voted down
(with the count) or refused (with the capital it needed), with a note when one was voted
down or refused; *Situations* that began or ended; *Election*, a general election in those
months, whose line opens Parliament; *Your decisions*, the answers given; and *Most affected*, up
to four board indicators and groups, ranked by the change against the value's own mean
monthly move before, or against its course of the three months before where that is larger (stage S100: a
figure that keeps to its course is not news), tinted by `better`. Stage S21: in a one-month report in which a bill
took effect, each *Most affected* line also carries the bills' part of its move, "from your bills
+2.10 pts" (the figure now less the figure the month gives without the bills, from the
bridge's `without_bills` event; the report's `aside`), filled in when it arrives; nothing
in a month with no bill, nor for a report of several months. Stage S14.1: it is a window 460 pixels wide over
the board, at its top left under the date, never beside it, and the board keeps its size.
It opens by itself only when there are bills, situations, an election or decisions to tell;
otherwise the strip's line says "<month>: " and the two largest moves (or "a quiet month")
for 3 s. It stays until closed (Close, Esc, a line clicked, the next month asked for) and
the date opens it again. A line opens its node's popup (a value off the board, its own
popup; a situation's line, the situation on its node; a bill about a policy not in force,
the Add policy sheet at it). A refusal or a defeat is told once, in the report, not also in a notice. Nothing is
shown after the base month when no bill was put.

## Situations

Stage S7.3. The model's situations ([model format 1](06-model-format-1.md#situations-stage-s73))
that are on are shown as pennants on the strip under the top bar (stage S14.1; before, flags
on the board), each with the month it began (from the history; a tooltip says it, without the
model's `doc`): green for a good one, red for a bad one (a situation is one or the other; an
answer in force is white with an ink edge, a question waiting is yellow); a pennant opens the
situation's popup. The situations that began or ended in the months played are listed in
the month's report. Nothing is announced for a game just opened, loaded or reloaded.

Stage S15.1: **a situation belongs to a statistic.** The client finds each situation's node
once per model, the first of: a field of the situation's catalogue entry naming a value
(`statistic`, `set_off_by` or `row_of`; none is set by the model format today); the
scenario's `[play.web] situations` table (situation name to a row or catalogue name); the
first value its condition reads (`inputs`) that is an indicator on the board. A situation
whose name finds none has no node. While it is on, its node wears a small pennant
([Node kinds](#the-board)); its strip pennant, its report line and a search for it light the
node and open its popup there, with "Triggered by" ([Popups](#popups)). The UK maps all of
its situations in `[play.web] situations` (strong growth and a recession to Growth, a wave
of strikes to days lost to strikes, and so on).

Stage S30: a scandal in an opposition party is a situation, good for the player: it shows on
the strip and in the month's report under Situations in the good colour, and the party's row
in Parliament wears the scandal mark. A scandal in the governing party or a partner is a
question: the strip shows "Decide: …", and the report names it so, then as "Your decision on …"
once it is answered.

## Dilemmas

Stage S9.1. The catalogue lists the model's dilemmas ([model format
1](06-model-format-1.md#dilemmas-stage-s91)) with their answers, in the model's words or
the game's language. When a step leaves a dilemma open with no answer given for the next
month, the client asks it in a dialog: its `doc`, each answer's label and `doc`, and a
button for each answer. Choosing one sets the dilemma's lever to the answer's number, for
the next month. No month runs while a dilemma waits: the month buttons are off, and a run
of several months (a quarter, a year) stops at the month the dilemma opens, which the
bridge enforces on its own thread (`Session::unanswered_dilemmas`). The player may close
the dialog to look around; the yellow pennant "Decide: <label>" on the strip asks again.
Once answered, a white pennant with an ink edge shows the answer, "from next month" until it applies, then
"until <month>" for an answer that lasts some months, or the answer alone for one that lasts
for good. A dilemma's lever is not a policy on the board (its catalogue entry has `player`
false and `dilemma` set). `polisim play` asks a dilemma the same way, as numbered answers
for `set <name> N`.

## Show, don't tell (stage S19)

The owner's standing rule (`docs/PLAN.md`, Decisions): the interface is understood by using
it, not by reading about it. The client keeps to it in these ways, and where an older section
of this page describes a note, a sentence or a wording that this stage removed, this section
is the one that holds.

- **No notes.** No card, fold or sheet carries a sentence that says how to use it or what a
  thing is. A piece of muted text is a caption, a unit or a state. `tests/folds_check.gd`
  fails on one over 72 characters that is not the model's own words. The model's own words (a
  policy's or a statistic's description, a mod's, the basis of an estimate) are marked with
  `Palette.content(label, whole)` and show only their head, `Palette.lead(words)`: what they say up
  to the first colon or full stop. No tooltip shows a model note. A control with no words of
  its own (a pictogram, a figure) has a tooltip that is its name and its key.
- **One colour rule in every popup** (`bar.gd`, `Bar.set_better`): green is good for the
  statistic in the title, red bad, ink where neither can be said. The side of the centre line
  a bar is on is its direction.
- **One unit a column** (`format.gd`, `Format.column`, `change_in`, `amount_in`): a column of
  money takes its unit from its largest row, with fixed decimals; percentage points have two
  places. A policy's "In a year" puts the rows of one unit on one scale, in order of size,
  the groups it moves before the statistics it moves.
- **Nothing drawn that has nothing to show**: a History chart until it has two points, "Why
  it moved" until it has rows, a Change column until there is a month to compare with, the
  Households of a group that is an estimate.
- **Marks for what was a sentence.** A change waiting in a policy's popup: "→ 23.0%", the
  capital coin and its cost, a tick or a cross and the vote ("428–222"), Undo; the words are
  under the pointer. A tick on a slider's track is the value in force. Add policy's rows end
  in a button carrying the coin and the price, disabled when it cannot be afforded.
- **A card never covers the strip.** A popup's `top_margin` is the top bar's height plus the strip's.
- **What scrolls says so** (`popup.gd`, `MoreBelow`, used by `sheet.gd` too): the last 40 px
  fade while there is more below, and a chevron in a white circle at the bottom edge says the card scrolls. A scrolled card ends between two rows and always shows its scroll bar. Nothing is drawn, and nothing
  redrawn, for a card that does not scroll.
- **Parliament** opens with figures under their names (Government, Seats, Approval, Turnout;
  and since the election, spending per person served on health, education and policing, and
  the path to net zero), not sentences; the rule on the House is "326 TO WIN"; the tables'
  bars are headed by their scale. The same number is "Approval" wherever it appears.
- **The month's report** is two columns: what happened in link blue where it opens something,
  its outcome right-aligned in good, bad or ink.
- **Search** shows beside a match the words it was found by when they are not its name.
- **The key** is a legend: each sample beside its own few words. **Keyboard** (the menu; "Keys" until stage S20) lists the
  keys and the credits.
- **The board's names** (`web.gd`, `Names` and `_place_labels`): every policy's and
  statistic's name is placed by one rule, once when the board is laid out: sixteen places
  round its node, on one line and on two, the cheapest that is clear of every other node and
  name; where none is, the name moves out and a hairline joins it to its node.
  `tests/board_check.gd` holds at 1366x768, 1440x900 and 1920x1080 that every name is against
  its own node or on a leader, that no other node is as near to it, that two names never read
  as one, and that no more than one name in five is on a leader.

## A second reading (stage S20)

What stage S20 changed, after what S19 left and a reading of the game in the order a player
meets it (`docs/S20-PLAN.md`). Where an older section of this page says otherwise, this one
holds.

- **The top bar.** The date is the month alone (no count of months played). The capital's
  figure carries what the bills waiting leave, "47.0 → 38.4" (the arrow and remainder in
  the dark yellow of waiting, red with a minus when they cost more than there is), in room kept at rest, so a
  change waiting pushes no headline figure off. The short forms of the run buttons are
  "3 mo" and "1 yr". A change is written one way everywhere: the signed figure in the good or
  bad colour, with no arrow beside a sign.
- **The board at rest** shows figures: the largest statistics (the highest size the scenario
  gives, when twelve or fewer) carry their figure under their name, small and muted, in the
  form the popup's headline uses. It is a row of the name's own box, with room kept, so a
  month changes figures and moves nothing. The pointer on a group says "Approval" before its
  figure.
- **A policy joining** does not lay the board out again: it takes the slot in its area that
  moves fewest other nodes, borrowing from the nearest gaps where its area is full, and only
  the names that must move are placed again. `tests/board_check.gd` brings in each policy not
  in force at three window sizes and holds that no more than five other nodes move.
- **An automatic board** (a scenario with no `[play.web]`) of more than thirty levers has one
  policy for each group of levers, and its names are placed by the same rule as a designed
  board's.
- **Parliament's sections are tabs** in one row under the House (`Tab` in `palette.gd`), the
  chosen one marked; the Change column of its tables is left out until there is a month to
  compare with; the issues' headings are the scenario's (`[play.politics] issue_measures`).
- **Sheets** start below the strip, and a sheet's card keeps its top while its content
  changes height. **A popup** opens on the far side of the window from the node it was opened
  from, when it can stay clear of it, so the node and most of its links stay in view.
- **The month's report**: a report of several months is headed by its span alone; a run that
  a question stopped ends with that question, in its colour, which opens it; a bad situation
  ending takes the good colour.
- **A lost election** is not a dead end: its sheet offers New game (the start screen), and
  Load only when a save exists; the centre reads "Out of office", and the main button reads "New game", is enabled and goes to the start screen (3 mo and 1 yr stay disabled; Space, the month key and a kept press start nothing). No setting moves then, no policy is added or repealed and no minister changed: the cards and the Cabinet only show what stands (stage S85). At the end of the term the buttons are unchanged and Carry on runs months. The menu has New game.
  Loading says "Game loaded" and the month.
- **Popups**: a payment's popup is named as money by one rule (`Format`: "Income tax
  receipts", "Spending on defence"); a description that only lists a policy's levels is left
  off the card; a change waiting shows its cost, the vote and Undo, not its own setting again;
  a compared series takes a scale of its own on the right when sharing would flatten either
  line; a group's pictogram stands before its name wherever a group is named.
- **`tests/tour.gd`** (a tool for people, not a check) plays the first ten minutes and saves a
  numbered picture of each step: `--shots=DIR`, `--w=`, `--h=`, and `--part=election` for the
  run to election night.

## The rest of the game (stage S21)

What stage S21 changed in the client after a whole term, a hung parliament, a mod and the
second country were played and read (`docs/S21-PLAN.md`); the bridge's part (a save's month
before, a situation's trigger, the month without its bills, a lever's `icon`, how each bloc
votes) is described where the bridge is. Where an older section says otherwise, this holds.

- **The strip** shows what asks for an answer or warns of a date first, then situations in force, bad before
  good, then answers that have a time limit; an answer with no end leaves after its first month. A situation over
  a year old stands last and says since when ("Record NHS waiting list since 2018"); a countdown to a date
  never does. `[play.web] situation_pledges` names a pledge that makes a situation good for the player who made it. A row too wide ends
  in a "+N" pennant that opens the rest as a list. A pennant is shown whole or not at all.
- **Election night** opens with a verdict as a figure in the good or bad colour ("307 seats ·
  19 short of 326"), then the House in seats (`politics_panel.gd`, `draw_house`, the one
  Parliament draws), the government as its blocs' coloured squares, and the blocs' table.
  After it the centre counts to the next election.
- **The end of the term** names the election's verdict, the bills passed and voted down, each
  headline figure first and last with its change in colour, and offers Carry on, New game,
  and Load only when a save exists.
- **A bill beyond the capital** says so in its own marks ("✕ 9.5 short"), worked out in the
  order the engine votes. The pointer on a vote names the blocs against.
- **Parliament**: a coalition is its blocs' coloured squares with seats and "majority N" or "N
  short"; the sheet opens on The parties when an election is within six months.
- **The Budget**'s columns are headed by their months, with a column of change since the
  game began from the third month; a line that is nought throughout is left out.
- **The top bar**: the date keeps the room of the term's longest month; a country's name is
  never cut (mods are "+1", their names under the pointer); capital at its most says "full".
- **Figures** (`format.gd`): a plain number (since stage S23 one the model marks `plain`; in
  S21 a statistic first seen above 2.5 whose unit is "1") has no "%" and no "pts"; a change in points has one place from one point up and two
  below; a headline's change smaller than a tenth of its unit is said in its own unit.
- **Popups**: the head (pictogram, title, headline figure) stays above the part that scrolls;
  "In a year" has one heading; a household's opened view shows the change its card shows.
- **The board**: an area's whole name at every size (smaller down to 12 px, then on two
  lines); names keep clear of situation flags; an automatic board names no area it made up;
  a lever's `group` and `icon` place and picture a mod's policy.
- **The interface's scale** is worked out again after full screen is restored at launch and
  after a resize, when it is set to Automatic.

## One design (stage S22)

After three stages in which many hands changed different screens at once, every screen was
read side by side for one thing done two ways, and twenty were found and made one
(`docs/S22-PLAN.md`). The rules that keep it so are in **`docs/DESIGN.md`**: thirty rules on
words, figures, colour, controls, marks, structure and access. Read it before changing the client.
Two of them are held by a reading of the scripts' source (`tools/check_client.py`,
`check_design`): no script puts a sign on a number itself unless its line says "by hand:" and
why (every figure goes through `format.gd`), and no script sets blue on a control's words
unless its line says "a link:" and what it opens. Where an older section of this page shows
an older form, the rules hold: a change is its sign and figure in the good or bad colour with
no arrow; a group's, a place's and a household's support is "Approval"; a count is grouped
digits and a measure carries its unit ("461m tonnes"); money is whole pounds below a million;
"nothing" in a column is a muted nought in the column's form; election night is titled
"Election night" whether won or lost, and its verdict is the government's ("Majority 32",
"Out of office"). Stage S33: a government of more than one party is headed "Coalition" and
written as its sum, "303 + 19 + 4 = 326 seats", each figure after its party's square; one party
is headed "Government", as before. Parliament's tabs are The parties, Where the government stands, Approval
by group and Approval by place; a chosen row, tab or menu item is the pale green tint with the ink
edge; a fallback pictogram is a neutral ring, and the crossed arrows mark a situation only.

## What two stages left (stage S23)

`docs/S23-PLAN.md` has the whole list. What a reader of this page needs:

- **A plain number** is one the model marks (`plain = true`, or `plain = "hours"`: the model
  format's page, "Plain numbers"); the bridge passes `plain` and `measure` on every entry and
  `Format.is_plain` reads them. It has two places below ten, one from ten and none from a
  thousand (`plain_places`); beside its figure its change keeps the figure's places, and
  takes one more rather than read "0.0" (`plain_change_places`). The measure is said where a
  figure's unit words already are ("Behind last month's change": "now 62.0 hours").
- **Figures made where they are shown** are down to three lines (a field's own text, a count
  of hidden pennants). `Format.signed(v, places)` writes seats and the steps of a stance
  ("+139", "−203", "0"); `Format.percent_change(fraction, places)` a per cent change.
- **A save** (version 7) holds the last election: the month the House's seats or government
  changed, and those cells before and after (`last_election()` on the bridge). On a load
  `main.gd` `_restore_election` rebuilds the verdict from them, so the end of a term is the
  same sheet after a load. The bills were in a save all along.
- **A report of several months** carries the bills' part as a month's does: the bridge keeps
  a copy of the game before a run of more than one month and, on a thread, runs the months
  again without the bills put in them (`without_bills`).
- **The blocs' colours** (`PoliticsPanel.BLOC_COLOURS`) are Paul Tol's "muted" scheme, each
  hue kept and darkened to 3 to 1 on card stock. `contrast.gd` holds every pair a scenario
  uses at least 25 apart (CIELAB ΔE76) for normal sight and 10 for protanopia and
  deuteranopia, simulated with the matrices of Machado, Oliveira and Fernandes (2009).
- **The House** (`draw_house`, on Parliament's sheet and election night) has the words of
  the majority line over it, a gap between the government and the rest, and each bloc's
  seats on one line under its band, left out where the band is too narrow.
- **Election night** is handed its plate (`election_night(cells, won, plate)`) and sets it as
  a square beside the verdicts, the House beside the table: no scroll at 1366x768.
- **A vote's "Against"** names the blocs voting against where the bill falls or the ayes lead
  by under a tenth of the House.
- **A policy's history** is drawn once the setting has changed, and as steps (`stepped` on a
  chart's series): a setting changes on a day.
- **Every scenario of a country can take one board**: `[play] from = "2025.toml"` (the table
  of `[play]` keys below). The UK's three scenarios of elections and votes do.

## Everyone can play it (stage S24)

An audit against WCAG 2.2 and the Game Accessibility Guidelines found fifteen ways a player
was shut out or hindered (`docs/S24-PLAN.md`); `docs/DESIGN.md` rules 21 to 25 keep them
out. What a reader of this page needs:

- **Keys** (`main.gd` `_input`/`_unhandled_input`, `focus.gd`). Space and Enter act on the
  control that holds the keyboard; they run a month only when nothing holds it, when the
  board holds it with no node lit, or on Next month. `Focus.enter`/`leave` hand the keyboard
  to a card and back, hidden if it came by a click. While a question waits Next month reads
  "Decide" and reopens it. The Menu, the date (it reopens the report, as R does), the
  strip's pennants and its line take the keyboard. Ctrl with +, − and 0 change the size of
  the screen; "Letter keys" in the Menu turns B, P, A, K, R and / off. Esc closes what is
  on top (a tooltip first, then the popup, the sheet, the report).
- **The board by keys** (`web.gd`). The arrows step to the nearest node within 45° of their
  direction (a step aside counts double; failing that, the nearest on that side), Home goes
  to the centre, Enter or Space opens the lit node, Esc puts it out. The lit node is drawn
  as under the pointer, with a ring only while the keyboard came by a key. The map's places
  (`country_map.gd`) and a chart's months (`chart.gd`) step with the arrows too.
- **The size of the screen** (`set_ui_scale`): only factors that keep the logical window at
  least 1200 by 700 are offered or applied; a kept factor comes down when the window does.
- **Colour** (`palette.gd`). GOOD and BAD (text) and BETTER and WORSE (fills: rings, gauges,
  pennants, links, bars) are at least 25 apart for ordinary sight, protanopia, deuteranopia
  and tritanopia (`contrast.gd` `verdict_faults`). BRICK is the fill WORSE is; SAGE is a chart's fourth line.
  A ring where less is better is broken (`_broken_ring`); a badge for the worse is hollow.
- **Under the pointer** (`focus.gd`). `Focus.tip(control, words)` sets a tooltip and the
  same words as the control's description; `Focus.watch` shows a control's tooltip beside it
  when Tab or an arrow gives it the keyboard. A vote's shortfall and the blocs against, and
  what a bill leaves of the capital, are on the policy's card.
- **A screen reader** (Godot's AccessKit, on by itself when a reader runs). Every control
  that takes the keyboard has `accessibility_name`; a chip's is its label, figure and
  change; a card is named by its title when it opens; the board, a chart, the map, a bar and
  the House have a summary; the strip's line, the report's heading, a question's title and
  election night's verdict are live regions. Not done: the board's nodes as elements, tables
  read by row, a test with a real reader.
- **The strip's line** stays until the next month or a press.

## A second reading of S24 (stage S25)

A reviewer who had not seen S24's fixes replayed them cold and found seventeen new faults
(`docs/S25-PLAN.md`). Where this page's S24 section and this one differ, this one holds:

- **Space runs a month; Enter never does.** Enter acts on what holds the keyboard. When a
  card closes by a key the keyboard goes back to what opened it, else to Next month with
  its ring; the arrows never leave an open card (`Focus.kept_inside`); Tab with no card
  open goes the top bar, the strip, the report if open, the board (`main.gd`), and the
  board lights the node last lit, or the centre, when the keyboard arrives.
- **A verdict's mark** (`palette.gd`). `Palette.verdict(label, tone)` sets a label's colour
  and its mark together, and `Palette.draw_verdict(…)` does it for text drawn on a canvas:
  tone "good" is GOOD with a solid dot before the figure, "bad" is BAD with a hollow ring,
  "neither" ink, "nothing" a muted nought, "waiting" the dark yellow text shade (`PENDING`); `Bar.verdict(better,
  d)` gives the tone of a change. A bar for the worse is hollow (`Bar.hollow`). No script
  names `Palette.GOOD` or `Palette.BAD` itself (the design lint), except on a line that says
  what else says it ("said without colour:", "not a verdict:").
- **Colours.** GOOD and BAD (text) are the pair approved before S24; BETTER and WORSE (fills)
  are S24's. `contrast.gd` holds the fills 25 apart for four kinds of sight, bad text lighter
  than ink, good text apart from muted, and the marks (`sign_faults`).
- **A tooltip beside what holds the keyboard** (`focus.gd`) stands beside the card or the
  row, else on the side the next stop is not; follows its control; goes when the value
  changes; is not shown where it only repeats the control's words.
- **Leaving a game**: New game is the Menu's last item and, with months not saved, opens a
  sheet (Save and leave, Leave, Stay).
- **A policy's card**: a typed field is selected whole when it takes the keyboard; "Against:
  …" is a line of its own under the vote; the capital chip on the top bar says what a
  waiting bill, or the row of Add policy under the keyboard or the pointer, leaves.
- **Parliament**: a place or a group with no figure says "none".
- **The size of the screen**: "Automatic, 125%" is the one item marked; the Menu's own text
  takes the scale.

## One design again (stage S26)

A second audit of every screen side by side, three stages after S22's
(`docs/S26-PLAN.md`). Where an older section of this page differs, this one holds:

- **Approval and the Coalition** (`politics_panel.gd` `approval_word()`, `COALITION`).
  "Approval" is the player's own party's share (the model's `own` row) on the top bar, at
  the centre and in Parliament's head and parties table. Where more than one party governs,
  the governing parties together are the "Coalition": a tile beside Approval in the head,
  the tabs "Coalition by group" and "Coalition by place", a group's card, gauge and tag
  (`Web.group_word`), the report's lines, the key page, and election night's caption over a
  coalition's seats. With one party governing every one of these says "Approval".
- **One green and one red** (`palette.gd`). BETTER is #4d7743 and WORSE is the brick (#b0412c); GOOD and BAD are their text shades; a drawn mark takes the fill of its kind
  (`Palette.mark_fill`). Every verdict a fill carries has a sign that is not colour, each
  from one helper a check can read: a statistic's badge is the top bar's arrow
  (`Palette.draw_arrow`: solid, its mitred outline, or an open chevron in ink; stage S44: a sharp
  triangle an odd number of pixels across and 0.9 of that high, drawn from exact corners at the
  screen's own pixels and placed on them, `Palette.arrow_size`, `arrow_box`; beside a top-bar
  figure 0.66 of its capitals high, centred on them, a quarter of their height after it) on a
  disc of card stock; a link's
  pattern is `Web.link_dash` (dashes for the better, dots for the worse, one period for
  all) with a hollow head for the worse; a voter group's gauge is hollow under the floor
  (`gauge_hollow`); a bad situation's flag is hollow; a ring is broken where less is better
  (`Web.ring_broken`); a bar for the worse is hollow.
- **Figures** (`format.gd`): `Format.vote(ayes, noes)` is "324–326" and `vote_spoken` "324
  to 326"; `Format.short` is a shortfall ("35.0 short"); the Budget's amount columns are in
  one unit a column, as its changes are.
- **Rows of tiles** (a heading over a figure): every figure flush under its heading, a
  verdict's mark hanging into the gap before it (`PoliticsPanel.hang_mark`).
- **Sheets**: the answered question is the asked one in another state (kind, title, the
  question's words, "YOUR DECISION"); "Credits" is a sheet of its own from the Menu; the
  Keyboard sheet lists every key; the Menu shows the key of each item that has one.
- **The top bar** gives up the count of mods on its kicker ("UNITED KINGDOM · 1 MOD") first,
  before any figure; a keyboard tooltip on the bar or the strip goes under the strip.
- **The model's words** are edited for the player and held by `tests/test_words.py`; the
  UK model's generated files are changed in their sources under `tools/uk`, held by
  `tests/test_generated.py`.

## Read cold (stage S27)

Three readers who had been told nothing were shown seventeen pictures of a session; what
they misread was changed (`docs/S27-PLAN.md`). Where an older section differs, this holds:

- **An answer given** (`main.gd` `answer_words`) reads "Your decision on <question>: <answer> ·
  from <month>" (or "until <month>") on the strip, in the report ("Your decisions"), on the
  answered sheet and in the list of more. Its pennant has the tone "answer": card stock, an
  ink edge and a staff. The strip's order is questions waiting, situations, answers; the tab
  for the rest reads "2 more" (`Strip.more_words`).
- **Political capital.** The report has its account in one line ("Earned +6.7, bills −31.6",
  "47.0 → 22.1": earned is the capital after, less the capital before, plus what passed
  bills spent) and each bill's price under its outcome. The capital's chip opens the
  capital's own card (`open_capital()`: an `IndicatorCard` with the coin, its history, and
  the account for last month and since the start). A bill that would be voted down costs
  nothing (the engine spends only on a bill that passes): its price is struck through on
  its card and in Add policy, and the bar previews no spending for it (`_falls`,
  `_spending()`).
- **The top bar** keeps room for every chip at its widest (`_reserve_room`) and so shows
  the same figures all game at one width: beside the capital, approval alone at 1366 wide,
  with the Budget balance at 1440, Unemployment too at 1600, all six at 1920.
- **A run cut short** is headed "5 OF 12 MONTHS" and opens with "Awaiting your decision".
  Only an unanswered question (or a failure) stops a run.
- **Add policy's button** reads "Add" with the coin and the price; a policy's card,
  "Put to the Commons" with them.
- **The Budget's pictogram** is a pie chart (`client/icons/balance.svg`).
- **The board** (`web.gd`). A statistic's badge is 10 px in radius at every size
  (`BADGE_LEAST`), the arrow's outline 2 px round a hole half its size; neither better nor
  worse is a plain arrow with a stem (`arrow_kind` "line"); badges are placed clear of
  every name (`_place_badges`). The tag under the pointer or the keys wears the verdict's
  mark and takes the nearest place clear of its node, its lit neighbours' names and the
  links' tags. A + or − tag stands only on a link that is neither good nor bad for what it
  reaches, set back along its link (`place_link_tags`). The dotted guides and spokes at
  rest are gone.
- **The key** is in three columns, whole at 1366x768, and shows the coin, an answer's
  pennant, the tagged links and the badge's three forms.
- **The Budget.** A line's change is ink with no mark; the balance alone carries a verdict.
  The two bars are grey and the gap between them is drawn as the deficit (hollow, in the
  red of the worse) or the surplus (solid green).
- **Charts** (`chart.gd`). The first series is the card's subject in its own colour; every
  later one is a comparison in `Chart.COMPARE` (the grey of a thinned rule), thinner, its
  scale muted. A history is drawn from three points (`FEWEST`); a level's scale spans at
  least a tenth of the line's size. A dashed line, in a quiet grey, marks a bill passed. A
  statistic's chart marks those of the policies the board links to it (stage S81), and no answer.
- **The House** (`house_layout`). Each bloc has columns of its own with a gap before the
  next (a wider one between the government and the rest) and its count under or over its
  band. The blocs' colours keep Tol's hues at a lightness that holds every pair 20 apart for
  protanopia and deuteranopia (`Contrast.APART_RED_GREEN`).
- **The month's report** scrolls, with the sign that it does, when it would pass the
  window's bottom.

## A question's answers in figures (stage S28)

- **The bridge** (rule of stage S91): `request_answers(dilemma, months, until, tag)` asks the engine
  (`Session::answers`, `crates/core/src/session.rs`) what each answer to an open question
  would do. Each answer is given on its own copy of the game (with the bills waiting taken
  as passed, as every look ahead takes them), and one more copy leaves the question unanswered.
  Every copy runs all of `months`, twelve for a sheet. Every other question, open now or
  put on the way, is left unanswered in all of them. Each row is read in one month, the same for
  every answer: the last in which the answers' work on it is done and not yet over
  (`Answers::month_of`), and no later than `until` has it. So what lasts is read in a year and what
  one answer does for six months in the sixth. `until` holds the voters' rows to the
  election, one that an answer calls too, and the capital to the first month (a month, or the name of
  a true/false row: the first month it holds in one of the copies). In the 2017 game exit day waits in a look while a
  question on Brexit does: no other answer ends in no deal, nor is Brexit settled by one. It comes in the look
  where the player's own answers have settled it: a deal passed, no deal chosen, or no vote left before it
  (`events_exit_waits`, `tools/uk/brexit.py`). It runs on a thread of its own; a month, a load or
  a reload makes it stale. The `answers` event carries `months`, `rows` (a row's name to one value an
  answer), `none` (the row with no answer) and `at` (the month from 1 it is read in).
- **The sheet** (`main.gd` `ask_dilemma`, `answer_figures.gd`): a row an answer (its label,
  the model's words) and a column a figure. Approval always shows. Every other column shows
  only when the answers differ in it as printed: the Budget balance, **Political capital**, and
  the statistics, groups or Budget lines the answers differ on most (four columns at most).
  On a sheet with many stated columns the Budget balance gives way where the answers' words would have under 300 px;
  where an answer is better than another in the budget alone, prices in the end (else GDP in the end) give way in its place.
  Each figure is the change from now to the month its column is read in, with its mark; the heading is
  "IN A YEAR", and a column read sooner has the time under its name ("in 6 months"); "MEASURING…" with dashes until the
  figures come. Stage S38 pass 2: the first row, muted, is **Regardless**: where each
  figure goes by its column's month with no answer (`none`, less now). Each answer's cell is then
  only its own part, its value less that path, in the column's unit; a part too small to show is
  an empty cell, not "0", and a column no answer changes is dropped (Approval stays). The stated
  columns and the capital column leave an answer that changes nothing empty too (stage S39 pass
  2: and a chance column an answer with no chance, where it showed "0%"). The report of each month
  the sheet reads shows the answer's own part of each
  figure read in it under the answer's line (`answer_part_lines`), in the sheet's unit: the sheet's own
  figure, so a bill or another answer of the same months is not counted as the answer's
  (stage S77). Stage S87: that report opens though the month has no other news, and a run of several
  months past such a month tells it too. A scandal's answer has its cost in political capital
  under it and in the capital's own line. Stage S39 pass 2: a
  look ahead never lets a chance go wrong (the model's `look_ahead`, [§6 of the engine
  contract](00-engine-contract.md#6-random-numbers)), so an answer with a chance shows on the
  sheet as it is when it works, the chance column gives the odds, and the answer's words say what
  going wrong costs. When it goes wrong in play (`<question>_lost`), the report of the
  month gives the answer's part as the sheet said it, then a line of its own, the outcome's words
  and the odds ("It came out  34% chance"), and under it what going wrong did to each figure. The capital column is each answer's change in the model's `capital_earned` in
  the first month (a cost is negative), in whole figures. An answer that costs more capital than
  is left, with the bills waiting paid, has its cost in bold red and its button off, and the capital
  column's heading gets a second line with what is left ("6.0 left"); when every answer would, none is marked. The other buttons work at once. An answer is
  not a bill: it is not voted on.
- **A report that named a question** follows its answer: "Decide: …" under "Awaiting your
  decision" becomes the answer's words as the strip has them (`_report_answered`).
- **`plain`** may stand on a lever and a param as well as a var and a state.

## A size for text, and broken files (stage S29)

- **Type** (`palette.gd`). `Palette.type_size(kind, grows := true)` is the one place a size
  of type comes from: the kinds are body, caption, caps, aside, tick, tile, action, price,
  row_name, lead, issue, subtitle, verdict, report_head, title, sheet_title, figure,
  headline, display and tooltip, which grow with the player's size of text, and bar_figure,
  bar_caption and pennant, which do not. `Palette.set_type(control, kind)` sets a control's
  size and records its kind, so `Palette.retype(root)` can set it again when the size
  changes; `Palette.size_theme(theme, grows)` does the theme's; `Palette.em(px)` is a length
  that grows with the words. `text_check.gd` fails on a script that sets a size any other way.
- **The setting** (`main.gd`): Menu, "Size of the text", 100%, 115%, 130%, 150%, kept as
  `ui/text_size`. A size the window cannot hold (`TEXT_ROOM`: 1200, 1260 and 1366 wide) is
  greyed, and a kept one is brought down when the window narrows. Open cards and sheets
  are rebuilt in place when it changes. It composes with the size of the screen.
- **What grows**: cards, sheets, the month's report, the strip's line, tooltips, the start
  screen, and text drawn inside them. The board's own drawing, the top bar and
  pennants do not. A card is 640 ems wide (or the room beside the centre disc, as in Popups) and a sheet its base width in ems, each up to the
  window; a tooltip wraps at 560 ems and is never wider than the window.
- **Settings** (`settings.gd`): `Settings.read(section, key, default, least, most)` gives the
  default for a value of the wrong kind, out of range or not finite, and for a file that
  does not parse.
- **A map** with a malformed shape is drawn without it (a fault); one with nothing to draw
  is hidden and "by place" shows its table alone.
- **The bridge mends `[play]`** (`crates/godot/src/play.rs`): a value of the wrong kind, a
  name the model lacks, a term that is not a sensible number, a map outside the model's
  tree or not a map, is left out before the client sees it, with a note that names the file
  and the key (shown at the start as the scenario's).
- **Broken files**: `tools/break_files.py` (`--quick` for the 683 cases the behaviour tests
  run) makes them by a fixed seed and requires the runner to refuse each in words. The
  runner has `polisim game <scenario> [--mod DIR]… [--load FILE] [--steps N] [--save FILE]`,
  which plays a saved game as the bridge does.

## The look (stage S31)

A group's row in the report under a coalition reads "The young: coalition approval".
The group wheel has light tile edges and empty tracks. A question's answer buttons are one
even row across the sheet. A screen reader hears the lead of a note, the same words a sighted
player sees. Rows under "More settings" and folds that start shut are built when first shown.
The Keyboard sheet lists F5, "Reload files".

The colour scheme is Commons green (stage S34; it was Union navy), after the benches and the
despatch boxes of the House of Commons. `client/scripts/palette.gd` holds every colour and name;
this section says what each is for.

| Role | Name and value |
|---|---|
| Ground under the board and every screen | `PAPER` #eef2ef, a pale green-grey |
| Cards, sheets, popups, the top bar | `CARD`, `BAR` #ffffff |
| Text and edges | `INK` #0e1f18, a green-black; `MUTED` #4f5b58 for captions |
| Main button | `PRIMARY` #7f1726, a deep despatch-box red, with white words (`PRIMARY_INK`) |
| The line under the top bar, plates, the start screen's map, the term's arc at the centre, a pledge's ring | `MAIN` #00513b, Commons green |
| Links | `BLUE` #1d5fa8 |
| Waiting (a change waiting, a question), always with an ink edge | `WAITING` #ffd200; its text shade is `PENDING` #5c4f00 |
| A chosen row or tab | `CHOSEN`, the main green at 10%, with an ink edge |
| Better, worse | `BETTER` #4d7743 and `WORSE` #b0412c as fills; `GOOD` and `BAD` as text |
| A group's middling approval on the gauge | `MIXED` #8597bb (slate blue) |
| A group with no approval figure | `NO_FIGURE` #d3d9d5 |

- The ground is one pale green-grey with a faint grain (`Palette.PAPER_GRAIN`). A card is white with a hairline edge (`RULE`) and a soft
  shadow (`SHADOW`). Nothing casts a hard offset shadow.
- Every plate is the main green ([Plates](#plates-stage-s183)).
- The main green and the green of the better are held apart by hue (166 against 137 degrees in
  CIELAB) and lightness (L* 30 against 46); the main red and the red of the worse by lightness
  (L* 28 against 43). The main colours stand only in blocks, lines and plates, never in the dot
  or ring before a figure, and are never text.
- A main button that cannot be pressed is grey with muted words.
- **Next month**, **3 months** and **Year** are one control: the main button and a pale
  `Segment` button for each run, the same height.
- A popup, a sheet and the report fade in and rise 8 px over 80 ms. The veil behind a card is
  light.
- A slider has a light track, a filled part in ink and a round handle. A node's pulse is ink.
- A column's or a tile's head is in sentence case (`Palette.column_head`). Small capitals are
  for a section's head (`Palette.caps`).
- Party colours, `BETTER` and `WORSE` are the same as before S31 and S34.
- `tests/contrast_check.gd` holds every pair of ink and ground at its ratio, and holds
  `MIXED` apart from `BETTER`, `WORSE`, `WAITING` and `NO_FIGURE`.

## Pledges (stage S33)

A scenario whose `[play.pledges]` offers some starts a new game from the start screen with a
choice of pledges. The first month is played, then a sheet that cannot be closed, "Make 3
pledges", lists the offered statistics (`client/scripts/pledges.gd`, `Choice`): a tick box, the
statistic's pictogram and name, its figure now, where it is heading by the election as things
stand (a forecast with no changes, `request_forecast({}, months, "pledges")`, shown when it
comes), the target (`pledge_<row>_target`), and the points a pledge kept and broken is worth at
the election, from `stake`, under one column head over both, "Your vote at the election".
Once three are ticked the others are faint and cannot be ticked.
**Make these pledges** opens the game again with `pledge_<row> = true` for each one made
(the bridge's `open_with_params`) and plays the first month again: the stakes are nothing until
the last year of the term, so it comes out as it did. A run without a display, and a scripted
run, offers none and plays with none, unless `main.pledges_in_scripts` is set (the check does);
so no recorded hash moves. The params are in the save, so a loaded game keeps its pledges.

The model measures them (models/uk/pledges.toml): `pledge_<row>_progress` is 0 where the
statistic stood and 1 at the target; `pledge_line` is the share of the term gone; a pledge is
on course (`pledge_<row>_on_course`) while its progress is at least the line. `pledge_term` is
true until the election the pledges are for. `pledge_judged` is false for the first
`pledge_grace` (6) months of a term: no verdict is shown or reported then.

The verdict the game shows (`main._pledge_course`) is steadier than the model's: the first one of
a term is the model's, and after it a turn counts once two months running show it. The tracker,
the report and the card all use it; election night uses the model's verdict in the month itself.

After an election won, once election night is put away, the month's report and any card close
and the sheet opens again for the new term
("A new term. Judged at the election, July 2034"). Each target is where the statistic stands then
plus `pledge_<row>_change`, the change a new term asks for, and a pledge whose `pledge_<row>_open` is
false is not offered (its statistic is near the goal it is for). Made, the game sets the model's
parameters during the run (the bridge's `set_params`): `pledge_since` (`months_elapsed` in the
election month), each `pledge_<row>`, and the start and goal of each one made. They hold from the
next month, and the tracker shows the new pledges without a verdict until then.

On the board (`Tracker`, named `pledge_tracker`): a card at the upper left under the strip,
"Your pledges", one row per pledge: the pictogram in a ring of the main green, the name, a gauge and the
verdict, "On course" or "Off course" with the verdict's mark, or no word before the first
verdict. The gauge fills as far as `progress`: plain ink before the first verdict, then solid
green on course, hollow with a red edge off course; an ink tick stands at the line. A row is a button: Enter or a click opens the statistic's popup. The tracker follows the
strip in the keyboard's order. On election night the rows say "Kept" or "Broken". The tracker
goes once the term is over, until new pledges are made. While the tracker shows, the month's
report opens under it (`report.top_margin`), so both are in view. A pledged statistic's card has a
row under its figure: "PLEDGE 8,900,000 by July 2029" and the verdict (`pledge_row`). A pledged statistic wears a ring of the main green just outside its node
(`Pledges.draw_mark`, `web.pledged`).

The month's report has a section "Your pledges" when a pledge's verdict changed in the months
played: the first verdict of a term ("on course", "off course"), then "off course" or "back on
course"; a line opens the statistic. Election night ends with "Your pledges": each one made, "Kept" or "Broken", and the
points it was worth under the head "Your vote", by the model's figures in the election month
(`pledge_verdicts`).

The check is `client/tests/pledges_check.gd`.

Stage S43.8: a model may say the months to the election its pledges are judged at
(`pledge_months_ahead`), and the sheet, the card's "by" and the forecast read it
(`_pledge_months`). The 2017 game's pledges are made in May 2017, before the election of its second
month: while the model's `pledge_opening` held in an election's month, election night and the
tracker show no verdicts and no new pledges are asked for (`_election_opens_pledges`). The 2025 game has neither row
and reads as before. The check `client/tests/pledges_2017_check.gd`, on each side: the scenario's
list offered, judged "May 2022", the sheet fitting 1366x768 with nothing to scroll; three made; no
verdict (on election night or in the tracker) and no new sheet in June 2017; the supply question put after it, its
sheet showing the partners' column and fitting; a pledged card's target "by May 2022"; on to June
2018 with the tracker.

## The cabinet (stage S35)

A scenario whose `[play.cabinet]` names a mod plays with it (the UK: `models/uk/cabinet`, written by
`tools/uk/cabinet.py`). The model measures everything: each post's minister (`cabinet_holder`),
each minister's ability, side, loyalty (`cabinet_loyalty`, a state), whether they are restless
and the months left (`cabinet_restless`, `cabinet_months_left`), what bills in each post's areas
cost with its minister (`cabinet_factor`, and `cabinet_factor_<post>` for the levers'
`capital_factor`), and what a change costs (`cabinet_price`, `cabinet_reshuffle`, taken from
`capital_earned`). The client reads it with `cells()` (`client/scripts/cabinet.gd`, `read`).

The top bar has a **Cabinet** button (the `people` pictogram) beside Budget and Parliament; C
opens and shuts it. The sheet, "The Cabinet" (`Cabinet.Sheet`, `main.cabinet_panel`), has a row
per post (`post_<key>`): a roundel with the minister's initials (an empty ring for an empty post),
the name over the post and its areas' pictograms, ability as five dots, loyalty as a gauge with a
tick at the restless line and the figure (below the line, the fill hollow and red, with "May
resign in 3 months"), the side's pictogram and name, and what bills cost ("−10%", by the verdict's
rule), then **Replace** or **Appoint**. The button shows the back benches (`bench_<key>`): the
sitting minister with what replacing them does ("Tom Hargreaves goes to the back benches · the
others' loyalty −5"), then each minister free to serve with the same figures, the price with the
coin and **Appoint**, disabled when the capital left does not cover it. Esc goes back to the
posts. Appointing sets `cabinet_pick_<post>` (`set_params`); the row then shows the new minister in
the waiting colour, "· from February", and **Undo**; the top bar's capital counts the price.

Stage S35 (pass 2): the column of what bills cost is headed "Bills" with the capital's coin. Beside
each loyalty figure is last month's move ("−8", "+3"; nothing when none), and the stretch of each
gauge below the restless tick is tinted the worse colour. While bills or changes wait, the bridge's
`request_next_month(tag)` runs next month on a fork with them (a `next_month` event with `rows`
and `cells`, the newest request winning; a month, a load or a reload stops it). From it each row
shows where loyalty will be ("→ 42", in the waiting colour, red when it falls below the line) with
a ghost tick on the gauge, and the client takes the cabinet's changes waiting from its
`cabinet_fresh` and `cabinet_pick`, so a saved game's come back after a load (the engine keeps the
parameters set since the last month when it replays that month on loading). A policy card with a
bill waiting shows under its first waiting row how the bills waiting move each minister's loyalty
next month, the model's `cabinet_policy` after the monthly cap ("Marsh loyalty −15 · Petrie +15"),
with the worse mark for one they take below the line. The report says a resignation's and an
appointment's price as a signed loss with the worse mark ("−10.0"), and a month that took more
capital than it gave "Lost 5.6" (the capital card's row "Lost").

A policy's card names the minister's part of a bill's cost after the price ("Helen Marsh −0.7",
`BillMarks.minister`): the cost less the cost with a factor of 1. A restless minister in post flies
a pennant on the strip ("Chancellor may resign in 3 months"), which opens the sheet. The month's
report has a section "Cabinet": who was appointed (with the price), who went to the back benches,
who resigned (with its cost in capital) or was let go over a scandal, a post left empty and what
its bills cost, and each restless minister with the months left; only news opens the report. A
scandal question in the government names its minister (`scandal_minister`).

The check is `client/tests/cabinet_check.gd`.

## The party's base (stage S36)

A scenario whose `[play.party]` names a mod plays with it, after the cabinet (the UK:
`models/uk/party`, written by `tools/uk/party_base.py`). Each party has two or three groups in its core constituency
and a place on each of the four stances; your own party's standing with you (`party_standing`,
0 to 100, "Party") moves each month with your core constituency's approval since the start (counted
twice) and your party's poll rating, and with how far your laws stand from its places. The model
measures all of it, and the client reads it with `latest()` and `cells()` (`client/scripts/party.gd`,
`read`): `party_standing_new`, `party_bases` (whose base each group is), `party_group_change`,
`party_place_<stance>`, `party_away`, `party_months_left`, `party_challenge_odds`, `party_funds`,
`party_policy`, `party_out`, and the sizes it shows (`party_shown_*`). Standing moves at most
`party_month_most` (15) a month before an answer to a challenge; the model gives the month's move
cause by cause (`party_part_*`: the answer, each group of the core constituency, each stance, the poll, the drift to
the party's level, resignations), and they add up to the move.

- **Rebels.** The mod gives each stance's levers `rebels` (model format 1, [Rebels](06-model-format-1.md#rebels-stage-s36)).
  At most a third of the party's MPs rebel on one bill (`rebels_most`). A policy card's vote line
  carries them as a figure: "✓ 615–35 · 18 rebels", and "✕ 310–340 · 118 rebels" for a bill they
  defeat (`BillMarks.rebels`, from the bridge's `vote_preview`); the card says a vote as the
  report does, the count and the rebels, for every bill (the shortfall, "16 short of 326", is in
  its words under the pointer or the keyboard). The month's report adds them to what became of the
  bill ("passed · 18 rebels", "voted down, 310–340 · 118 rebels"), from `changes()`.
- **The look ahead.** From next month's rows (`request_next_month`), the loyalty line under a
  waiting row starts with the party's move, the model's `party_policy`, beside the party's colour
  square ("■ Party −4"), and the ministers' follow under a small "Cabinet"; the Parliament sheet's
  gauge shows where standing will be ("→ 63", a ghost tick).
- **The Parliament sheet.** Under the government's figures, "Your party": the standing on the cabinet's gauge
  (`Cabinet.Words.meter`: the figure, last month's move, "→ 63"), "Leadership challenge in 3
  months" while it is below the line, and the core constituency's groups with their approval and its change
  since the start (each opens its group's card). Under the parties' table ("Core constituencies"), each
  party's core constituency. On each stance's scale, a ring in your party's colour marks its place, named "party";
  where the laws stand further from it than the 2024 laws did, the stretch between is tinted the
  worse colour.
- **Money.** `party_funds` (up to 15% of what the month earns, either way, with the base's
  approval) is part of `capital_earned`; the report's capital line names it ("Earned +4.8 (your
  core constituency −0.1)"), and buying off the rebels too ("Lost 11.3 (your decision −15.0, your core constituency −0.4)").
  Stage S40: above `party_capital_slow_from` (50) what is earned, the base's part with it, slows
  in a straight line to none at `capital_most`; `party_capital_slowed` is what it held back, taken
  from `capital_earned` and named in the report ("near the top −2.4").
- **A challenge.** Below the line, the strip flies "Leadership challenge in 3 months" (it opens
  the Parliament sheet; the top bar adds nothing) and the report's section "Party" says so, with
  the standing where it moved by 3 or more or crossed the line ("Party 30 → 28") and under it what
  moved it: the answer to a challenge, then the three largest other causes, summed over the
  report's months and rounded to whole points ("Your laws: State or market −6", "Drift to the
  party's level +6", "Core constituency: Public sector workers −1"). After the months of warning, the
  question "Leadership challenge" (the mod's dilemma `party_challenge`) has three answers: give the
  unions a pay rise, face the vote, buy off the rebels. Its figures add two columns whose
  figures the model states (`AnswerFigures.set_stated`): what each answer gives standing
  ("+30", "+20 if won", "+15") and the chance of losing ("0%", "20%", "0%"); a look ahead would
  give the vote's own draw away. The capital column gives what buying off costs, stated too ("0",
  "0", "−15"): the month's own move in what is earned is the same whatever the answer. The report
  after an answer shows its figure as its own row in "Party" ("Leadership challenge +30"). A vote
  says how it went at the odds offered ("Vote on your leadership: won · 20% chance of losing"); a vote lost
  (`party_out`) ends the game as a lost election does, on the sheet "Leadership lost": the vote
  ("Lost"), the chance of losing the question gave ("20%"), the party's standing from the start to now and what moved
  it, with New game and Load. The month's report opens once it is put away and leads with
  it under "Leadership lost".
- **The card of a group in a core constituency** wears a tag for each party whose core
  constituency it is in: the party's colour and "Centre-left core constituency".
- Notes that one mod the scenario adds patches what another patched are not shown: they were
  made to go together.

The check is `client/tests/party_check.gd`.

## More questions (stage S38)

A scenario whose `[play.events]` names a mod plays with it, after the party (the UK:
`models/uk/events`, written by `tools/uk/events.py`). It adds 29 questions of five kinds:
the cabinet (each names the minister in the post, from `cabinet_holder`), the party and its base,
pledges (a review of each pledge off course halfway through, an attack from the opposition,
a windfall), openings that cost political capital, and the country (each tied to a figure).

- **Pacing.** The mod paces all questions, its own and the model's. A month with no question
  raises the chance of one next month (`events_pace`: `events_pace_first` after a month with a
  question, then `events_pace_step` more for each quiet month, at most 0.95 and never below
  nought; `events_quiet` counts the quiet months). Stage S40: fewer questions, −0.45 and 0.2 (they
  were 0.45 and 0.3): the deck waits three quiet months, then fills the quiet, so a term brings
  about 17 questions in all, a month in three or four, and no quiet run longer than about 6. Only a
  month the model's own questions leave empty draws. The mod draws one
  of its questions by weight (`events_pick`); a question's weight follows its figures (the
  waiting list for the Health Secretary's bid, capital for a summit deal). No question of the
  mod is put beside a scandal or another question. Each of the model's own questions has a
  `<name>_room` var: the mod patches it to "fewer than two other questions put this month", so
  no month brings three. Without the mod every room is true. Stage S40: the deck also draws
  nothing in a month that starts with two or more things the cabinet and the party ask
  (`events_asking`: empty posts, restless ministers, a challenge to come).
- **Stated columns.** As for a challenge, the model states what each answer gives
  (`events_<name>_party_<k>`, `_capital_<k>`, `_loyalty_<k>`, `_loyalty2_<k>`, `_bills_<k>`,
  `_chance_<k>`, `_election_<k>`, `_rebels_<k>`), and the sheet adds them as columns with
  `AnswerFigures.set_stated`: "Party", "Loyalty" (or "Marsh loyalty" when two ministers are
  named), "Bills cost", the model's own label for a chance ("Chance of losing the seat"), for what
  a pledge missed costs at the election ("If missed at the election", "−1.5 points") and for the
  rebels on a bill ("Rebels on your bills", "−50%"). The minister line above the lead names who is asked
  ("**Helen Marsh**, Chancellor"; "on the back benches").
- **Odds.** A by-election and a donor's gift carry a chance. The chance shown is the model's
  (`events_<name>_odds_now`): the by-election's follows your approval. Stage S39 pass 2: in a
  look ahead it never goes wrong (`and not look_ahead`), and a vote on your leadership is never
  lost there, nor does a scandal grow. The draw is made the month
  after the answer; a seat lost goes to the party strongest in the polls after yours (`events_taker`).
- **Triggers.** Each question waits for its moment: a pact only after rebels put a vote at risk
  in the last year (`events_close_vote`: rebels on a vote and a working majority under 40, a
  measure of a close vote, as the model keeps no votes); a royal commission or a minister carrying
  a bill only when a bill is likely to cost dear (capital under 1.5 times what bills have cost of
  late, `events_bill_spend`, or a weak minister in a post, `events_weak_post`); a pledge's review
  from halfway through the term, once a pledge and twice a term at most (`events_reviews`); a
  by-election not in the last six months; and no two questions on one subject in a term
  (`events_subject_<s>`: the NHS's money, a costly bill, the party against business; any other
  question is its own subject), the same question again only 30 months on (`AGAIN_IN_TERM`;
  the conference may come each September).
- **No answer best everywhere.** Each strong answer has a cost on the sheet: capital, the Budget,
  a minister's loyalty, the party or a group's view of the government.
- **The report** under each answer gives what it did: "Party +8", "Marsh loyalty +5",
  "Political capital −10", and "Seat lost: 25% chance".

The check is `client/tests/events_check.gd`: it puts every question, takes every answer, and
compares the figures promised with the report's and the odds with the model's; it finds no
answer as good as another in every column and better in one; and it plays on to the sheet's month
and compares the answer's own part in the report with the sheet's cell, and for every eighth
answer what a run past that month tells.
The client takes `--params=name=value,...` on the command line and sets those parameters when a
game opens (a model without one leaves it). The checks that play months for something else pass
`--params=events_pace_first=0,events_pace_step=0`, the deck at rest (`tools/check_client.py`, `REST`).

## Brexit as dated questions (stage S43.3)

The 2017 games take `models/uk2017/brexit` as their deck (`[play.events] mod`). Its id is
`events`, so the sheet, the report and the checks treat its questions as the 2025 deck's. What it
adds to the client:

- **Three more kinds of stated figure** (`EVENT_KINDS`): `majority` ("Majority for the deal",
  signed seats, more is better), `exit` ("Exit day moves", "+7 months") and `remain` ("Chance
  Brexit is stopped", a per cent, like a chance). Exit day and the referendum are neither good
  nor bad (`EVENT_BETTER`): Leave and Remain voters differ.
- **Stage S43.6: two kinds more**, `gdp` ("GDP in the end", more is better) and `prices` ("Prices
  in the end", less is better): what an answer leads to fifteen years on against staying in the
  EU, a signed per cent ("−3.6%"). A question whose columns of figures (the approval, the budget,
  the capital and the stated ones) are more than five gets a sheet a column wider for each more
  (`question_width(name)`), up to 24 px from the window's edges. Where the widest sheet has no
  room for every stated kind (its answers' words keep 200 px), the economy's give way, prices
  first (`ECONOMY_KINDS`), so at 1366 the crossroads after a lost vote shows GDP and not prices.
- **The report** under an answer that put the deal to the Commons says how it went, with the
  majority the sheet counted ("Deal passed  +4", "Deal voted down  −112", from `[play.events]
  vote`), and says exit day where the answer moved it ("Exit day  October 2019").
- **The exit clock.** The situation `events_exit_clock` is on from the first month; its card
  shows exit day, the months to go and the majority for the deal (`situation_figures`, kinds
  `month`, `count`, `seats`). Stage S43.4: a row may have a fourth element, a boolean the model
  holds; the row is shown only while it is true (the majority, from the first round of the
  talks: `events_whip_counted`). The board's Brexit area has one policy, the Brexit aim
  (`brexit_line`); its indicators are the months to exit day, the majority for the deal and the
  barriers to EU trade.
- **The whips' count** (stage S43.4, `[play.events] whips`: `seats`, `ayes`, `noes`, `bloc`, each
  a variable over the model's `events_whip` dimension; `counted`, a boolean; `questions`; and
  `situation`). While `counted` holds, the sheets of the named questions show it above their
  figures in two columns, and the named situation's card under its figures in one: a heading
  with the totals ("For 288 · Against 355") and the signed majority, then a row for each wing or
  party with seats: its party's colour, its name, a bar as long as its seats (the part for the
  deal in the good fill, the part against in the bad fill) and "80–0". The rows sum to the
  totals (`client/scripts/whip_count.gd`).
- **The deal in four parts** (stage S51, `[play.events] deal`, `client/scripts/deal_view.gd`): rows
  over the model's `events_part`: `asked` (the text's place, 0 close to the EU to 4 apart), `text`
  (as the EU would sign it), `most` (how far apart it accepts in full), `against` (votes lost);
  `levels` (words for each part's places; none for the money, whose `bill` is in £bn), `irish` (the
  guarantee's row, the part it stands by and its words), `accept` and `signs`, `gdp`, `no_deal` and
  `ticks`. A row for each part has its name, its words, a line and its votes lost: the line's thick
  stretch is what the EU accepts, a dot the text's place, a ring a place past it with an upright
  where the EU would sign. Two gauges stand under the rows: "EU accepts 82 of 100" with an upright
  at 50, and "GDP in the end" from nought to no deal. The sheets of `questions` (the final text and
  the vote) show it with the whips' count beside it, in place of the question's words; the
  `situation`'s card shows it between its figures and the count, and the card's count names the part
  each wing holds against the deal (`part`). A stated kind `accept` ("EU accepts", 0 to 100, more is
  better) says where each answer of the talks leaves the EU. The deal's sheets leave out "Prices in
  the end", so the answers' words keep their room.
- **A second referendum's result** (stage S43.4, `[play.events] referendum`: `held`, a boolean of
  the month, and `remain`, Remain's share): the month's report gives a line "Second referendum:
  Leave 54.1%", the winner and its share.
- **Stage S43.8: the partners' support.** A stated kind `partner` ("Partners", more is better):
  how far an answer moves the support of the parties that keep the government in office. A
  situation figure of the kind `score` reads "55 of 100"; the exit clock's card shows the
  partners' support with it, and so does the card of `events_partner_strain`.
- **Known causes** (stage S81, `[play.events] causes`, each `{row, moves, label, after, sign}`): in the
  month a `row` first leaves nought, the report's "Most affected" gives the statistic it `moves`, and
  under it the cause's `label` and size. `after`: the months from the row to what it moves. The 2017 games
  name the end of payments to the EU and the settlement, which move the budget balance.
- **What a question is about** (`[play.events] about`, a question's name to a statistic of the board): the
  statistic has a column of its own on the question's sheet, after the budget balance, where an answer moves it.
  `stepped` lists statistics that move in steps (Bank Rate): no sheet picks them for a column.
- **Every question is a choice** (stage S88): a column that reads the same for every answer is not shown, but for
  approval, the political capital, the majority a vote would have and a chance. Two stated kinds more: `defence`
  (defence spending as a share of GDP with the answer, in the end; more is better) and `emissions` (how far an answer has cut
  emissions in ten years; less is better). A question of the model's own can state a kind too: a scandal's sheet has
  the chance that more comes out (`scandal_..._chance_2`). `tests/test_uk2017_choices.py` works out each sheet as the
  client does and fails on an answer that another equals or beats on all it shows and in what follows.
- **A supply arrangement.** `[play.politics] supply = true`: the governing parties together are
  the "Government side" (in place of "Coalition") and election night heads them "Government,
  with the support of the DUP". The 2025 game has no such key and reads as before.

The check is `client/tests/brexit_check.gd`, on each side: the exit clock's card as the model
has it, then every question put by `events_force` from a save in the fourth month and every
answer taken, as `events_check` does, with the vote's line and exit day's in the report. Stage
S43.4: the whips' count on the clock's card and on the vote's sheet, row by row as the model has
it, summing to the majority shown. Stage S43.5: the window is 1366x768 headless too (set after the first
frames: a headless window is 64 px square until then, and sheets took a narrower width from it),
and a sheet whose body scrolls fails the check. A question's plate is left out when the sheet
would scroll with it (`sheet.gd` `_place`); the cabinet sheet shows each minister's wing under
their side where `[play.cabinet] wings` names them (`cabinet_wing_of`). Stage S43.8: the clock's
card shows the partners' support; on Labour's side the check puts its supply terms, the building
safety bill and the questions of the state (the NHS winter, rail strikes) too. Stage S51: the deal's
four parts, votes lost and gauges as the model has them, on the clock's card and on both sheets.

## A whole term, played with everything on (stage S40)

A term was played with the pledges, the cabinet, the party and the events on
(`client/tests/tour_term.gd`, a tool). What it showed changed these. Where an older section
differs, this holds:

- **The question waits behind the report.** After a month whose report opens, the question
  waiting is not put at once (`_ask_after_month`): the main button reads Decide, its yellow
  pennant leads the strip, and Decide (or Space) puts it. A month with no report puts it at once,
  as before. A load puts it at once.
- **An answer's pennant** shows for its first three months (`ANSWER_SHOWN`), "until <month>"; an
  answer for good, in its first month only. The report of its month and its sheet keep it.
- **The month's report** reads by importance: Election, Approval, Bills, Your decisions, Your
  pledges, Party, Cabinet, Situations, Political capital, Most affected, Awaiting your decision. A run cut short
  and a leadership vote lost still lead.
- **The capital's account** names what answers to any question added or took ("your answer
  −10.0", from `events_capital_now` as well as the party's challenge) and, in the UK game, what
  holding near the top cost ("near the top −2.4", `party_capital_slowed`).
- **Figures**: what a pledge missed costs at the election reads "−1.5 pts"; the party block's
  "Since start" reads "−8.6 pts".
- **The balance of the deck** (pass 2). The owner chose fewer questions (pacing, above) and had
  the opposition of stage S39 taken out. The deck's answers were then sized so that, against the
  same courses with no deck, random answers cost at most about a point and careful ones gain about
  half a point to a point and a half: admitting a pledge is behind halves what each pledge still
  off course costs at the election, and each capital price buys something the player sees (a
  campaign about half a point of approval while it runs; a full trade deal 1.5% more exports for
  10 capital). `tests/test_deck_balance.py` holds it.

## Plates (stage S18.3)

`plate.gd` is the picture at the head of a question's sheet, of election night's, of the end
of a term's and of the start screen: a flat field of the main green (`Palette.MAIN`, with no
rays, no frame and no shadow) with a white roundel in its middle, one large pictogram in the
roundel and smaller ones either side. Every plate is the same green. A plate carries no verdict:
election night won or lost is told by its words and the mark beside it. Nothing is drawn for
one event: a plate is a pictogram's name (the open set in `client/icons`), a tone name and the
pictograms beside it, so `[play] plates` gives a question its plate in one line. The tone names
(ochre, blue, brick, sage, ink) are read so that a model's plates load, and each draws the main
blue. A question with no line (a mod's) has the plain plate, a podium. The game's icon
(`client/icon.png`) and its opening picture (`client/splash.png`) are painted by the same code
(`tests/make_art.gd`, run with a display).

## The country as a map (stage S18.4)

`country_map.gd` draws the file `[play.web] map` names, on the right of the Parliament sheet
beside the House, in view whichever section is open: the land in five bands of one hue by the
government's backing in each place (nought to a half in tens, the scale of the bars in the
table; when any place is above 50% the bands and the key run nought to 100 in steps of 20: `WIDE_BANDS`), an ink coast, a fine line between two places and none between two regions of one, and a key beneath. A place whose figure is silent (its `note`
shown instead: Northern Ireland, where the governing party does not stand) is hatched. The
pointer on a place marks it out, names it under the key with its figure, and tints its row
of "Approval by place" when that section is open; the pointer on a row marks the place on
the map; a press on a place opens the section. The file's `attribution` is shown at the foot
of the Keyboard sheet.

The file is GeoJSON on a flat grid with north up, in any unit: polygons with a `code` (and a
`name`), and lines with `a` and `b`, the codes either side (`b` empty on the coast). Only a
polygon's outer ring is drawn. A file that is missing or cannot be read leaves the table
alone and warns in the log. The United Kingdom's is `models/uk/map/regions.geojson`, made by
`tools/uk/map.py` from the Office for National Statistics' open boundaries
(`models/uk/map/README.md`).

**Sharp at every size (stage S18.1).** The pictograms are imported as drawings, not pictures
(`importer="svg"`, Godot's `DPITexture`). `Palette.icon(name, px)` and `Palette.sized(picture,
px)` hand back one made at `px` pixels, kept by drawing and size, and the engine makes it
again at the screen's scale; the board asks at each node's own size and snaps the picture to
the pixel grid. `Palette.unsharp(root)` lists every picture under `root` whose made size is
not the size it is shown at. Discs and dots are drawn anti-aliased. Words set along a curve
use `Palette.display_turned`, a distance-field copy of the display face, which stays sharp
turned; upright words keep the ordinary face.

**The whole screen (stage S18.2).** F11, or Menu, "Full screen", switches between the whole
screen and a window; the choice is kept in the settings file, and the automatic size of the
interface is worked out again for the new height.

## A whole term, played again (stage S41)

The term was played again (`client/tests/tour_term.gd`). In 55 months, 23 opened no report and
36 had nothing to decide, six in a row at most. What it showed changed these:

- **Next month runs on.** With `[play] run_on` above 1 (the UK: 12), the main button (and
  Space) runs on past months that have nothing to tell, and stops at the first month that does:
  a question, a bill, a pledge, an election, a situation begun or ended, the party's or the
  cabinet's news, an answer's chance gone wrong. It also stops after `run_on` months, in the last
  month before an election, when a sheet or popup opens, and when a new urgent pennant goes up.
  Pressed again while it runs, it stops after the month running. The months show in one report
  ("May to August 2026"), as a run of 3 mo or 1 yr does. An answer taking effect is told in
  advance, so it does not stop a run. `client/tests/feel_check.gd` checks each stop.
- **Every question waiting** is named in the report's Awaiting your decision section, not only the first.
- **Most affected** compares a group's approval with the whole's: a group that moved as the whole
  did is not news. Its usual movement is its own less the whole's.
- **A situation's own figures.** `[play.web] situation_figures` gives a situation's card a few
  figures under its trigger line (see below). The UK's early warning on borrowing uses it.

## The scenario's `[play]` table

Presentation settings. The engine ignores them and they never affect a run.

| Key | Meaning | Default |
|---|---|---|
| `from` | Stage S23: a scenario file in the same folder whose `[play]` this one takes, its own entries laid over it (tables merged key by key, anything else replaced whole); the engine follows it and the client never sees it ([format 1](06-model-format-1.md#scenarios-play-from-stage-s23)) | none |
| `title`, `summary` | Stage S7.1: the scenario's name and a sentence about it on the start screen, which lists only scenarios with a `title` | not listed |
| `listed` | Stage S32: `false` keeps the scenario off the start screen's list (the bridge's `scenarios()` leaves it out); it still opens by its path. Valmora says it | `true` |
| `country` | Name shown in the title bar and the top bar | the scenario's file name |
| `currency_symbol` | Shown before money, with a space only if it ends in a letter (`£12.4bn`, `Cr 12.4bn`) | the model's currency code |
| `amounts` | `"year"` to show flows (values whose unit is per step, such as `GBP/month`) at an annual rate, twelve times the month, as published accounts are; `"step"` to show them per step. The player can switch with the menu's "Amounts a year"; lever inputs follow the same choice | `"step"` |
| `start` | The month step 0 covers, as `YYYY-MM` | `2027-01` |
| `term` | Steps in a term; the end-of-term summary appears after this many | 60 |
| `government` | The sector whose flows make up the Budget | `government` |
| `headline` | Up to six result-row names for the top bar's figures; a leading `-` shows the value negated (an account held as a negative number, such as public debt) | `watch` |
| `give_way` | Stage S17.1: the headline figures in the order they give way on a top bar short of room, the first first. The approval is never among them | from the right |
| `watch` | Values `polisim play` prints after each step; the top bar's figures when there is no `headline`; with an automatic board, indicators beside the headline's | none |
| `labels` | Overrides of labels by key, including negated keys such as `"-gov_money"`, for the top bar and the board. Stage S15.3: a `[play.web]` policy's `key` here gives that policy a shorter name on the board (the UK: `policing = "Police and courts"`); its popup keeps the whole `label`. A key that is also a result row's name is that row's label, not the policy's | none |
| `breakdowns` | Names of values with one dimension, shown as tables in the popups of the values they break down (format 1; see below) | none |
| `breakdown_all` | The national value that the breakdowns with no total of their own average to; they appear in its popup, with it as their last line, "All households" | none |
| `breakdown_totals` | A table from breakdown names to the national value shown as their last line instead, under its own label (stage S6.4: jobs by industry and their total); the breakdown appears in that value's popup | none |
| `politics` | A table naming the model's politics for Parliament and election night (stage S5.5): `intention`, `seats`, `projected` (values over one dimension of blocs: voting intention, seats held, seats if an election were held now), `governing` (true/false by bloc), `support` and `turnout` (national: the government's poll rating, turnout), `election` (true in a month with a general election), `months_to_election`, `player` (true while the player's bloc governs) and `majority` (seats); and (stage S8.3) `issues` and `issues_at_election` (values over one dimension of issues, 1 where things stood). `support` is also the centre's approval. Stage S43.2: `own_bloc`, a row whose value is the player's party's place in the blocs (from 0): election night names that party beside the verdict, which a game that starts out of office needs; without it, the largest party that governed before the election. Stage S43.3: `supply = true`, partners who back the government from outside it: "Government side" for the governing parties together and "Government, with the support of the ..." on election night | none: no Parliament sheet |
| `web` | The board: see below | an automatic board |
| `pledges` | Stage S33: `offered` (the statistics the player may pledge, by result-row name; each needs `pledge_<row>_progress` in the model), `choose` (how many, 3) and `stake` (the share of the vote a pledge kept adds at the election, for the sheet's figures; the model's own `pledge_stake` decides the run). No table, or `offered` empty, offers none ([Pledges](#pledges-stage-s33)) | none |
| `cabinet` | Stage S35: `mod` (a mod folder, relative to the scenario, that the game adds to every game it opens, after the player's; the engine's scripted runs never read it) and `sides` (each side a minister may lean to, by the mod's `cabinet_side` member name, to the group whose pictogram shows it). No table: no cabinet ([The cabinet](#the-cabinet-stage-s35)) | none |
| `party` | Stage S36: `mod` (a mod folder, relative to the scenario, that the game adds after the cabinet's). No table: no party's base ([The party's base](#the-partys-base-stage-s36)) | none |
| `events` | Stage S38: `mod` (a mod folder the game adds after the party's), `outcomes` (for a question with a chance, the words for each outcome). Stage S43.3: `vote` (the words for a vote on the deal, passed and lost) | no deck |
| `run_on` | Stage S41: the most months Next month runs while they have nothing to tell; 1 runs one month a press ([A whole term, played again](#a-whole-term-played-again-stage-s41)) | 1 |
| `plates` | Stage S18.3: a table from a question's name, or `election`, `election_lost`, `term`, to the plate at the head of its sheet: a pictogram's name, or `{ icon, tone, beside }` (`tone` one of ochre, blue, brick, sage, ink, all drawn in the main green; `beside` smaller pictograms either side) ([Plates](#plates-stage-s183)) | a plain plate |

Any model element may carry `label` (a short name) and `doc` (a sentence) for the
client's labels and cards (a card shows only the lead of a `doc`). A `real` whose unit starts with the currency (an average
income, `GBP/month/household`) is shown as money: it is held in minor units like money
itself ([model format](01-model-format-v0.md)).

## The scenario's `[play.web]` table

Stages S13.2 to S15.3. Read by the client only: the engine ignores it, so no model hash
changes with the layout. Names are catalogue names (levers, values) or result-row names as
noted; an item whose name the model lacks is skipped.

| Key | Meaning | Default |
|---|---|---|
| `hide` | Levers the player does not hold on the board (the UK hides Scotland's own income tax rates) | none |
| `approval_good`, `approval_bad` | Stage S14.1: the approval (a fraction) from which a group's gauge is green, and below which it is red; slate blue between | 0.38, 0.28 |
| `situations` | Stage S15.1: a table from a situation's name to the row (or catalogue name) of the indicator it belongs to ([Situations](#situations)) | each situation's first input on the board |
| `situation_moves` | A list of situations that move the statistic `situations` puts them at; the card says "Moves" before it, not "Triggered by" | none |
| `situation_figures` | Stage S41: a table from a situation's name to rows `[label, value, kind]` shown on its card under the trigger line; `kind` is `share` (a change in points of GDP), `approval` (signed points, red when it costs), `chance` (a per cent); stage S43.3: `month` (a month of the game, "March 2019"), `count` (a whole number), `seats` (signed, red below nought), `score` (of 100), `of_gdp` (a share of GDP, "2.1% of GDP") | none |
| `question_figures` | A table from a question's name to rows of the same form, shown on its sheet under its words | none |
| `also` | Stage S15.1: a table from any name (a situation's, a policy's key, a row) to a list of other words search finds it by; `also = [...]` on a policy, an indicator or a group entry does the same for that item (by its key, row and levers). The UK gives none | none |
| `stances` | Stage S15.3: Parliament's scales, a list of tables: `row` (a national value, nought at the start), `label`, `low` and `high` (the ends' words), and optionally `low_group` and `high_group` (the keys of the groups at each end, which the scales name with their approval and whose popups say they read this stance) | none: no scales |
| `places` | Stage S15.3: Parliament's "Approval by place", a list of tables: `label`, `row` (approval), `share`, and optionally `note` (said in place of an approval of nought). The UK lists the seven regions that left the ring | none |
| `map` | Stage S18.4: a map of the country, a path to a GeoJSON file from the scenario's own folder; each of `places` then carries `regions`, the codes of the map's regions it is made of ([The country as a map](#the-country-as-a-map-stage-s184)) | no map: the table alone |
| `rings` | Stage S32: `"kind"` colours each statistic's ring by what kind of thing it is (green where more is better, red where less is, blue for neither). Anything else, or nothing, draws every ring in one ink and keeps green and red for the badge that says it rose or fell for the better or the worse; the key follows | plain |
| `shelf` | Stage S15: statistics kept off the board but still reachable, a list of tables: `row`, and `see`, the statistic on the board that stands for it. Search lists them under "Not on the board" and Enter opens the indicator popup; the popup of `see` links to them under "See also". The UK shelves the nine statistics the S15.2 audit took off the board | none |
| `group_laws` | Stage S30.3: a table from a policy's key to a value over the group dimension: what that law, by how far it stands from its 2024 setting, does to each group now, in units of utility. Nil while the law is at its 2024 setting. With `group_slope`, it gives the board's lines from laws to groups in points of approval | none |
| `group_answers` | Stage S30.3: one value over the group dimension: what the government's answers to questions, and anything else in "The government's decisions" that is not a law, do to each group now, in units of utility | none |
| `group_slope` | Stage S30.3: one value over the group dimension: points of a group's approval for one unit of utility, now. A figure in points is the slope times the term times 100 | none |
| `group_drift` | Stage S30.2: a table of four values over the group dimension, `drift` (a group's size against the first month, 1 at the start), `target` (where it is heading), `least` and `most` (its range; 1 and 1 for a group that does not drift) | none: no drift shown |
| `group_drift_movers` | Stage S30.2: a table from a drifting group's key to the one thing that moves it: a board entry's key, or a stance's row | none |
| `balance` | The result row a policy's links always include when it moves it | `budget_balance` |
| `group_share` | The value over the group dimension that gives each group's share, from which a group's place in the dimension is found | `group_share` |
| `groups` | A list of interest groups, each a table (below) | none: no groups |
| `group_drivers` | A table from a driver's key to a value over the group dimension: what moves each group, read with `cells()`; shown in its order, as many as given. The UK has eight: since stage S15.2, `stances` ("Where the government stands") and `conditions` ("Rents, bills, pay and farm incomes") join the six before | none |
| `group_driver_labels` | A table from a driver's key to its plain name on screen | the value's label |
| `household` | A table naming the households a group's popup shows (below) | none: no households |
| `[[play.web.areas]]` | One table for each policy area, in order round the board (below) | none |

A **group** has `key`, `label`, `icon`, `row` (the national result row of its approval),
`share` (the row of its share of the electorate, which sets its arc's length within its
family) and `family` (groups of one family stand together on the ring, in the order the
list gives, a gap between families), and optionally `households` (the per-record true/false
value that picks its households), `note` (said in place of an approval of nought) and
`estimate` (where an estimated group's membership comes from, said in place of households).
A group whose `row` the model lacks is dropped. An `icon`, here and everywhere, is the name
of a file in `client/icons` without `.svg`.

The **household** table: `entity` (the record set, default `household`); `support`,
`net_income`, `change`, `adults` and `children` (values of the entity, by name); `region`
and `type` (each `"column:dimension"`, a data column read as a word through that
dimension's labels); and `account`, a list of the entity's values for the year's account,
a leading `-` taking the amount away.

An **area** has `name` (set along the rim), `icon`, `policies` and `indicators`.

A **policy** has `key`, `label`, `icon`, `size` (1 to 3, the importance, default 2) and
`levers`, one or several, of which the first sets the gauge. A lever the player does not
hold, or that is in `hide`, is dropped, and a policy left with none is dropped. Optional,
stage S13.5:

| Key | Meaning |
|---|---|
| `levels` | The names of a level policy's settings, in order from the lever's minimum; chosen by name, never as a number |
| `off` | The setting, as typed (pounds for money), at which the policy is not in force: off the board, offered by the Add policy sheet, and repealable when in force. Only for a policy of one lever |
| `line` | One line on what the policy does, on the Add policy sheet |
| `unit` | How the value reads: `years` (an age: "18 years"), `year` (a calendar year: "2030"), `multiple` (of 2024's rates: "2024 rates" at nought, "+20%"), `pence` ("52.95p"), `count` (a plain number) |
| `per` | What an amount is for: `"a car"` reads "£2,500 a car" |

An **indicator** has `row` (a national result row, a leading `-` showing it negated),
`icon`, `size` (default 2) and `better` (`"high"` or `"low"`; empty where neither is
clear). Stage S14.1: `better` decides the indicator's colour on the board, which never
changes in play: `"high"` a good thing (green), `"low"` a bad thing (red), none neither
(blue); it also decides the tone of the links that reach the indicator, the tint of its
trend badge, its lines in the month's report and the bars of "In a year". It may carry
`unit` as a policy does. An indicator whose `row` the model lacks is dropped.

A lever that no policy places and that is not hidden gets a policy of its own (the middle
tier, with the generic pictogram) in the area named by its `group`, added at the end of the
board if no area has that name ("Other" for a lever with no group), so a mod's levers are on
the board.

The UK scenario (`models/uk/scenarios/2025.toml`) has ten areas, 55 policies (40 in force
at the start, 15 on the Add policy sheet), 41 indicators (stage S15.2 took nine off the board
and added twelve; `models/uk/STATISTICS.md`), 27 groups in seven families (Beliefs, Work,
Homes and places, Ages, Incomes, Families, Ways of life), four stances and seven places;
its comment block documents the table in place, up to stage S14.1 (the keys new in S15 are
documented here).

## Explaining a change

For the last completed step `t`, and a value `x` computed by a formula `f`:

- The **change** is `x` at the end of step `t` minus `x` at the end of step `t - 1`.
- The **context** of step `t` is what `f` read while step `t` ran: the end-of-step values
  of levers, variables and flows, the start-of-step values of accounts and of states not
  yet updated in the formula's phase, and the end of step `t - 1` for anything read through
  `prev()`. It is rebuilt from end-of-step snapshots; the explanation checks that `f` in
  this context reproduces `x` exactly and refuses to explain otherwise.
- The **effect** of one input is `f(context of t)` minus `f(context of t with that one
  input taken from the context of t - 1)`. Random draws count as an input: their effect
  uses step `t - 1`'s draws.
- The answer in force to a dilemma and the months since it are one input, held back together
  and named by the dilemma: an answer for some months needs both, and held back one at a
  time each had the whole effect.
- The **remainder** is the change minus the sum of effects. It is zero for any formula
  that adds and subtracts its inputs; otherwise it is the part due to inputs acting
  together, and the client shows it.
- An **account**'s change is split into the flows that entered and left it during step
  `t`, which is exact.
- A per-record value is explained through its weighted total over all records.

Explanations need snapshots of the last three end-of-step states, so they are available
from the second completed step after a game starts, loads or reloads.

## Reloading a model

The model files are read again and the run continues on the new model from the same
step. Lever settings, account balances, states and remembered values are carried across
when the new model has a value of the same name, kind, type and shape; anything else
starts from the new model's initial value and is listed for the player. Parameters and
formulas come from the new files. If the new files fail to load, nothing changes and the
error is shown. Reloading unchanged files gives exactly the run that was never reloaded
(tested). F5 starts it; the Menu has no item for it. The notice "Files reloaded. Changes show
from next month" says it is done.

## Saved games

The client packs a saved game before it writes it (`crates/godot/src/pack.rs`; the
[save format](04-save-format-v0.md#the-clients-file) has the layout). It reads files that are not packed too.
The engine's session is at version 10. Every older version still loads.

Since stage S29 a saved game (version 8 on) ends in a SHA-256 of everything before it, checked
before anything else is read, and the engine save inside it (format 2) does too: a file cut
short or with one bit turned is refused ("the saved game is damaged or cut short"), where a
turned bit in a parameter or in the history used to load without a word. A save from a
newer game is refused in words that say so. Versions 7 and older (which have no checksum)
still load. Every count read from a save is checked against the bytes left in the file
before anything is allocated.

A saved game is the engine save (save format 2, with its checksum) plus the commands still to come, the
policy changes made (with their votes, from version 2), the full history of every result and the last two steps' values,
dimensioned values' cells included, in one file (`crates/core/src/session.rs` documents the
layout). Version 1 added the cells; a version 0 file still loads, and its breakdowns by
dimension fill from the next month. Version 5 (stage S14.3) adds the last complete effects
table, which older saves load without. Version 6 (stage S21) adds the engine save of the
run one month before, when the game keeps one: loading resumes it and runs that month
again with the same commands, and when the result is exactly the saved state (by the state
hash) it is the game, so every value of the month saved in is there, each household's
results among them, and a group's Households show at once. An older save, or one loaded
into other model files, goes on without them until a month has run. Version 7 (stage S23)
adds the last election: the month it was held in (as the steps done after it) and the
legislature's seats and who governs as that month left them and as they were before it, so
that a loaded game's end of term gives the election's verdict as election night gave it; an
older save has none until its next election. Version 9 (stage S36) adds each policy change's
rebels; an older save loads with none. Version 10 puts the engine save of the month before straight
after the last one, so that the two pack well. Loading continues
exactly and brings the charts and the board's links back.

Stage S7.0: a game saved with other model files (an older version of the model, or one the
player has edited) still loads. The game carries on with the current model, carrying every
value that still fits ([save format 1](04-save-format-v0.md#loading-into-a-changed-model));
scheduled changes to levers the model no longer has are dropped, the record of policy
changes and the charts' history are kept, and the player is told how many values were
carried, which started again, which policies were moved to their new limits, and what
was renamed or is gone. A game saved before format 1 loads only with its own model files.

## The bridge

GDScript creates `PoliSim.new()` and calls `open(scenario_path)`. Requests (`advance`,
`set_lever`, `cancel_lever`, `request_explanation`, `save_game`, `load_game`,
`reload_model`, and from stage S13.1 `request_forecast`, `request_effects` and
`request_records`) go to a worker thread in order; `poll()` returns what has finished, as
dictionaries with a `kind` key. Everything the screen reads (`latest`, `previous`,
`pending`, `series`, `changes`, `hashes`, `catalogue`, `play_settings`, `cells`) comes
from a mirror the worker refreshes after each request, so reading never waits for the
simulation. No Godot object is touched off the main thread.

Stage S14.3: the worker sends the mirror only what changed: after a month, that month's
results (appended to the history and the changes the mirror keeps) and the latest and
previous values; after any other request, the changes waiting; after a load or a reload,
everything. A request costs the same in the first month and the hundredth, and every
reading returns what it did before. `is_busy()` counts the requests on the worker;
forecasts and the effects table run on threads of their own and are not counted, so
"Next month" never waits for them.

Stage S33: `open_with_params(scenario_path, mods, language, seed, params)` opens as
a game with a seed does, with some params set (a dictionary from name to value; the engine's
`Session::open_with_params` refuses a name that is not a param). The pledges use it.
`set_params(params)` sets parameters with no dimensions during a game, from the next month on
(`Session::set_params`, all or none); a new term's pledges use it. The save keeps them.
Stage S35: `capital_factor(lever)` gives the name a lever's bills' cost is multiplied by ("" for
none), and `bill_cost` includes it.

Stage S7.1: `open_with_params` takes the mods the player chose; `scenarios(base)` and
`mods(folders)` list what the start screen offers, read without opening anything; `active_mods()`
and `mod_notes()` describe the game in play; the `loaded` event adds `missing_mods`, and, when the
save was made with other model files, `migrated` with what was `carried`, `reset`, `clamped`,
`dropped` and `renamed` (stage S7.0). Stage S35: a mod the scenario's `[play.cabinet]` adds is
marked `play` in `active_mods()` (stage S36: and `[play.party]`'s; stage S38: and
`[play.events]`'s). Stage S36: `vote_preview` and `changes()` give `rebels`.

Stage S32: `open_with_params(scenario_path, mods, language, seed, params)` opens a game with a seed of its own (the
engine's `Session::open_seeded`), and the save keeps it; `scenarios(base)` leaves out a scenario
with `listed = false` under `[play]`.

**A game built in steps.** A game started or loaded on a screen is built over several frames, so the page or the
window goes on being drawn. `prepare(scenario_path, mods, seed, params)` reads the scenario and opens the game on a
thread. `is_prepared()` says when it is done, and `open_with_params` with the same arguments then opens it at once.
`main.gd` builds the panels a part a frame (`_breathe`) and the board lays itself out the same way
(`lay_in_steps`). A part ends once it has taken `Web.STEP_MS`. Nothing can be pressed until the game stands. The
scripted checks build a game in one go unless they set `in_steps`; `tests/state_check.gd` holds that
both ways give the same board and figures.

Stage S5.4: the catalogue says whether the model has a `legislature`, and each lever's
`leaning`, and (stage S21) its `icon`, the pictogram its lever's `icon` key names ("" for
none), which the board draws a lever no policy places with; `changes()` gives each policy change's vote (`passed`, `votes_for`, `seats`).
A policy's popup then says that changes are bills; a defeated bill is announced after
the step and never marked on the chart.

Format 1: the catalogue gives each entry's `dims` (dimension names) and a `dims` list of
every dimension with its members' `labels` (stage S35: and their names, `members`). `cells(name)` returns a value with one
dimension: `values` and `previous` (the cells after the last step and the one before, in
member order; `previous` is empty after the first step), `dim` and `labels`. Only values
of one dimension of at most 64 members are mirrored, so the mirror stays small; others
return an empty dictionary.

Stage S21: a situation's catalogue entry has `trigger`, "above" or "below" when its start
and end compare one value with a threshold on opposite sides (after any guard that does
not read the value), the side it starts on; "" otherwise (`crates/core/src/trigger.rs`).
`trigger(name)` gives that situation's `value`, `start` and `end` after the last month, as
stored (worked out with the month's results, about a tenth of a millisecond for the UK's
25). After a month in which a bill took effect, the worker hands the month, as it stood
before it with its bills (every lever change but a question's answer) taken out, to a
thread of its own, after the month's update and event; its rows come back as a
`without_bills` event (`steps_done`, `rows`), unless another month, a load or a reload came
first. The state before the month is the copy tracing keeps, so it is exact: the same
month run again with its bills ends in the game's own state hash (tested).

Values come back as the engine stores them (money in minor units). Lever settings go in
as a person types them (money in major units, rates as fractions), and are checked
against the lever's range before they are accepted.
An answer to a question that is not open, or that is not one of its answers, is refused at
once with the engine's words ("dilemma NAME is not open"), and so is a change to what bills
spent, which the engine sets.

## Looking ahead (stage S13.1)

A look ahead runs an in-memory copy of the game (a fork: `Session::fork`, a copy of the
run with tracing off and no history kept) and never touches the game itself. In a fork,
the lever changes waiting and those asked about are **applied directly** at the first
month: not voted on and not charged political capital, since the question is what a change
would do if it passed. Commands scheduled for later months run as in the game. A fork never
answers a dilemma: one open, or opening on the way, stays unanswered, as the model runs it
when nobody answers. A month that fails gives the error, never a crash.

Events from these calls carry both `kind` and `type` (the same value).

| Call | Answer |
|---|---|
| `request_forecast(changes, months, tag)` | A `forecast` event: `tag`, `months`, `rows` (every result row, as `latest()` names them, to `[as_is, changed]`), `cells` (every one-dimensional value of at most 64 cells to `{as_is, changed}`, each a `PackedFloat64Array`) and `error` ("" when it ran). "As is" is the game with the changes already waiting; "changed" adds `changes` (lever name to value as typed), replacing any waiting change to the same lever |
| `request_effects(levers, months)` | One `effects` event per lever, in the order they finish: `lever`, `step`, `rows`, `cells` and `error`, each against one shared "as is" branch; then `effects_done` with `count` |
| `request_effects_first(first, levers, months)` | Stage S14.3: as `request_effects`, starting with the levers of `first` that are also in `levers` (the policy under the pointer), then the rest in order |
| `path(from, to)` | Stage S14.3: at once: a shortest chain from `from` to `to`, both ends included, each reading the one before it, as `{name, lagged}` (`lagged`: the link into it is through a lag). Empty when `to` cannot be reached |
| `vote_preview(lever, value)` | At once, from the mirror: `bill`, `votes_for`, `seats`, `passes` (the vote would carry), `cost` (-1 without political capital or when the change is no bill) and `affordable` (the capital less what the bills already waiting would spend before it, in the order they were made, covers the cost); stage S21: `blocs`, with a legislature, each bloc's `label` (its member's label in the legislature's dimension), `seats` and `aye` (whether it votes for it; none when the change is no bill), the ayes' seats summing to `votes_for`. Empty when the lever or value is not valid |
| `request_records(entity, where_row, count, columns, tag)` | A `records` event: `tag`, `records` (each `id`, `weight` and the latest value of each of `columns`) and `error`. Up to `count` records for which `where_row` is true (a per-record true/false value, or a formula of the entity's values; "" for all), every k-th of those that match, so the same request gives the same records. Unknown names give an error naming them |

**The step of the effects table.** A real lever, or a money lever, with a finite range
moves by 5% of the range; one without a range by 5% of its value (1 if it is 0); any other
whole-number lever by 1; each downwards instead when up would pass the top. A true/false
lever takes the other value. `step` is the signed move in stored units (money in minor
units; 1 or -1 for true/false). Levers the player cannot set (`player = false`, dilemmas,
what bills spent) come back with an `error` saying why.

**Staleness.** The table is computed off the worker (stage S13.1: two levers at a time;
since S14.3 on every core but one, below), so the next month never waits for it. A month, a load, a reload or a new table makes it stale: the
computation stops and nothing more of it reaches `poll()`.

**Stage S14.3.** A forecast runs on a thread of its own. The newest request wins: an older
forecast, or one of a game since stepped, loaded or reloaded, stops and
sends no event (a lever change does not stop it; the client asks again after one). The
effects table runs on every core but one (at most 16), stops when stale (inside the month it is working on: `Simulation::advance_until` asks a `stop` function between the groups of values a month works out, and a month stopped so is thrown away), and waits between months while a forecast runs, so the forecast
comes first. A lever change (`set_lever`, `cancel_lever`) changes the "as is" branch, so a
table asked for since the last month starts again at once with that lever first; its
`effects_done` still comes. A forecast and the table of the same game share their "as is"
branch: a forecast after the table has run only its changed branch. A save keeps the last
complete table of the game as it is (session file version 5); loading it sends its
`effects` events and `effects_done` straight after `loaded`, so the board has its links
from the first frame. An older save loads without one.

## Lever inputs and political capital

A lever's optional `group` (a name) is its policy area (stage S12.1) when the scenario
does not place it.

Money is typed in major units and rates in percent, as the policy popup describes. A policy
the scenario describes with `levels`, `unit` or `per` is held in its lever's catalogue
entry as `levels`, `show_as` and `per`, which `format.gd` reads so that every screen says a
value the same way.

With **political capital** (format 1, stage S12.4) the catalogue gives `capital` and
`capital_spent` (the state and the lever, "" without capital). The bridge's
`bill_cost(lever, value)` applies the engine's formula to the lever's current value (-1
when the change would be no bill), and `changes()` gives each change's `cost` (-1 for none)
and `refused`; saved games keep both (from session file version 4; the current version is
8: see Saved games). The client shows the capital on the top bar; shows each waiting change's cost in its popup; and reports a bill
refused for want of capital in the month's report.

## How the client is tested

`tools/check_client.py` first reads the scripts' source for the spacing scale (below), then
runs its scripts, some of them once for each scenario, in Godot without a display (it needs the bridge
put into `client/bin` by `tools/build_client.py`, after `cargo build --release --workspace`
has compiled it, and the release runner). `--godot PATH` names the Godot executable. Every
check runs through one helper that stops it at its first script error and at a time limit of
its own, and gives it a data folder of its own, so no check touches the player's settings or
another check's. `--jobs N` runs N checks at once (`perf_check` always runs last and alone,
as it measures time), `--only NAME[,NAME]` runs the checks whose names contain one of the
words, `--list` shows the checks and stops, and `--timeout-scale F` multiplies every time
limit for a slow machine. Each check's time is printed. The first two scripts compare state
hashes with the command-line runner's; the others check what the screen shows against the
model, the runner or published figures. Every check fails on a script error. Since stage
S15.1 the UK checks read the scenario's areas, groups and families, so a scenario change does
not need a check change. The checks reach the screen through the
methods of `main.gd` listed after the table, as a player would. `tools/run_tests.py` runs
the Python tests in parallel groups, one `unittest` process each (`-j N`; module names to
run only those).

| Script | Checks |
|---|---|
| `tests/scripted_run.gd` | 60 months through the bridge with lever changes: the same state hash as the runner on every step |
| `tests/ui_run.gd` | The same through the interface's controls (typed values, button presses), with a save, an unchanged reload and a load along the way |
| `tests/reload_run.gd` | A typo in a model file is reported and the game carries on; a real change takes effect the next month |
| `tests/situations_check.gd` | Stage S7.3: in `2025.toml`, no situation after a quiet first month; then, with health spending cut by about a third, a recession: told once, in the month's report, which opens for it, and shown as a pennant on the strip with the month it began. Stage S21: the recession's popup draws output growth as a mark left of its start, which is left of its end, in the recession's red; strong growth's, not holding, in ink short of its start Stage S30: in the scandals test, an opposition party's scandal is good news: the report says "Liberal scandal began" in the good tone, the strip flies a good pennant, and Parliament's row for the party wears the scandal mark with the months left. |
| `tests/bills_doing_check.gd` | Stage S21: in `2025.toml`, a month with a third off health spending: each figure that moved most carries "your bills" and its part, which is the figure less the same figure in a second game that ran the month with no bill (whose every mirrored row equals the bridge's `without_bills` rows); a month with no bill carries nothing |
| `tests/dilemma_check.gd` | Stage S9.1: Valmora with the dock strike mod: a year's run stops at the third month and asks; no month runs until answered; the answer shows as a pennant and raises the government's purchases by a fifth; then the same in French Stage S30: the sheet's other columns show only when the answers differ in them (none for an answer set with no capital cost); a government scandal puts a question; a look kept from one game is dropped by a new game. |
| `tests/lag_check.gd` | Stage S10.5: Valmora with the year-on-year mod: the catalogue marks the lag and its twelve states; the board's search links the lag to output as one lagged input; after fourteen months the lag holds the second month's output; its popup's "why it moved" follows it to output's popup |
| `tests/language_check.gd` | Stage S7.4: the start screen offers no language; Valmora (not listed, loaded by path) in French, chosen through the start screen's signal, has a French Budget and policy popups, and so does a game saved and loaded |
| `tests/start_screen.gd` | Stage S7.1: started without a scenario, the start screen lists the United Kingdom in 2025, then in 2017 as the Conservatives and as Labour (stage S43.2; a list, 2025 chosen first), with no language choice, and offers the example mod (`mods/dog_licence`, stage S17.1: a mod that adds what the model lacks; the wealth tax that doubled the UK's own is no longer offered) for the UK only; with it ticked, the game starts with the mod's lever on the board, its name in the title bar, and, once the fee is set, a dog licences line in the Budget Stage S43.2: with `--start=TITLE` it picks that 2017 scenario from the list (its summary and map shown), starts it, and finds the 2015 House (232 Labour, 330 Conservative and the rest, Sinn Féin's four left out) and the player's party. Stage S43.5: the side shows its three wings in rows inside the window, each row's trust as the chosen wing has it; with `--wing=N` the row is pressed, and the game starts with that wing's whips' row, Brexit aim and trust (run for wings 0 and 2 of each side). |
| `tests/migrate_check.gd` | Stage S7.0, run twice on a copy of Valmora: a game saved after four months with the basic rate at 30%; then, with the model's files changed (a new state, the basic rate limited to 25%), the save loads, the rate is at 25%, the player is told, and the next month runs on the new model |
| `tests/second_model.gd` | A model with different names (`models/mini`) gets a working Budget, an automatic board with two policies, two headline figures, and a lever change that reaches the Budget |
| `tests/politics_check.gd` | Stage S5.5, run twice: in `2025.toml`, after a month Parliament shows the 2024 House (411 centre-left seats and the rest), the government's poll rating and the next election in July 2029, and (stage S15.3) as many stance scales and place rows as `[play.web] stances` and `places` give; in `early_election.toml`, the election in the second month is announced, the player has lost office, and advancing no longer moves time. Stage S17, a third session on the early election: a year asked for in one go runs across the election, which is announced all the same (a run of months is one event, and only an election in its last month used to count), the player has lost office, no question is put and time stops Stage S31: once the player has lost office the main button reads "New game", is enabled and goes to the start screen; 3 mo and 1 yr stay disabled; Space, the month key and a kept press start nothing; at the end of the term the buttons are unchanged and Carry on still runs months. Stage S34: the parties' table has no "Core" column. Stage S43.2, `--expect=elected` on each 2017 scenario: the opening election in the second month is announced with the player in office, the player's party and its seats beside the verdict (317 Conservative; 300 Labour), the government's parties ("Conservative and DUP"; "Labour, Liberal Democrats and SNP") and the new House in the panel. |
| `tests/web_walk.gd` | Stage S6.1, through the board: the shortest chain of the model's own connections from the basic rate to the government's poll rating (stage S14.4: from the bridge's `path`), walked back from the rating's popup by following each cause, each step opening that value's popup, and Back |
| `tests/bill_vote.gd` | Stage S43.2, with `--bill=LEVER:VALUE` on each 2017 scenario: after the opening election the bill is put through its popup and passes by the popup's count (`--ayes`, 327 for the Conservatives with the DUP to 19% basic rate; 332 for Labour with the SNP, Plaid Cymru and the Green to 21%), the partner named in `--with` voting for it. Stage S5.4: in the UK's hung-parliament test scenario the player's coalition raises the basic rate through its popup and is voted down 324 to 326: the rate keeps its value, the change is recorded as defeated, the player is told, and the chart marks nothing; stage S31: in the month after an election that changes who governs, approval figures show no change and those rows are left out of "Moved most" Stage S31: in the month after a change of government, Parliament's Approval and Coalition show no change and the Change column of the parties, groups and places reads a dash. |
| `tests/capital_check.gd` | Stage S12.5: after a month the capital shows on the top bar; a basic rate of 22% costs 7.4; two big bills in one month leave the second refused, and the player is told |
| `tests/board_check.gd` | Stage S13.2: every pictogram `[play.web]` names exists in `client/icons` (stage S15.3); the UK board is built from `[play.web]` with exact counts, all read from the scenario (its areas; the policies in force; those not in force kept off it, at least one, each area offering exactly its own; the indicators; the groups in the scenario's order and families); the board holds only centre, group, indicator and policy nodes (no `introduce` node); every lever is on the board or available to introduce. At 1366x768, 1920x1080 and 2560x1440 (the board's size being the window less the top bar and the strip): no two nodes and no labels shown at rest overlap, no node or label is off the board, no node or label but a group's own lies in the group ring or on the rim's area names, and the ring has no faults (an arc running into the next, shorter than its pictogram needs, or out of its family's order; `ring_problems()`); the ring is a circle; every policy and indicator is labelled at rest; the groups' names are at rest all or none. Stage S15.1: the ring grown to thirty groups (the scenario's, its last family filled with copies) at 1366x768 still has no overlap and no fault, its names all at rest or none. A drag and the wheel move no node; every indicator's colour follows its `better`; every node kind opens the right popup (the centre opens Parliament); a basic rate typed in Income tax's popup waits with its cost; pointing at a policy shows links, none passing under the centre; the Budget's lines open popups. Then `models/mini` gets an automatic board. Stage S32: rings are whole and one ink by default. Stage S30: a law draws a line to a group only while it stands away from its 2024 setting or has a change waiting. |
| `tests/forecast_check.gd` | Stage S13.3: after a month a basic rate of 21% shows, under "In a year", income tax and the budget balance up, and the Commons vote line says it would pass; once the effects table has arrived, Income tax's links are measured and point the way the table has the rate move them; a VAT rise typed after an expensive income tax bill says there is not enough capital |
| `tests/people_check.gd` | Stage S13.4: after three months a group's popup shows the model's approval and as many drivers as the scenario names; Northern Ireland shows a dash (only while it is on the ring; it left in S15.2); stage S15.3: the Socialists' popup lists "Where the government stands" among its drivers and names "State or market"; Sentencing set to Tougher shows, in "In a year", the Conservatives' approval up and the Liberals' down, and in the effects table the order stance up; eight households are shown for a group, each in it, and a household's account adds up to its net income; stage S21: saved and loaded at once, the group shows the same eight households with the same figures, and no note; a basic rate of 21% lowers high incomes' approval by more than low incomes' in "In a year"; pointing at Income tax links the budget balance and unemployment, both up (green and red by what is good for each). Valmora, which has no groups, gets a board with an empty middle. Stage S30: in a new game no law has a row; a moved law's row equals its slope times its row times 100; a law put back leaves no row; the smokers' share falls with tobacco duty up and links tobacco duty; the socialists' stance link opens Parliament; "One step up in" lists at most five laws, strongest first, each a step and a figure in points, the strongest equal to the effects table's, and its link opens that law's card; a share that is moving reads "heading for"; a chart's marks have at most two places in their unit and never all end in a shared nought. |
| `tests/policies_check.gd` | Stage S13.5: each area's list on the Add policy sheet (stage S15.1) holds exactly its policies not in force; the new indicators have figures; the electric car grant introduced at £2,500 shows the electric share up and the balance down, puts a ghost on the board and spends capital, is in force after the month and in the report, and leaves the board when repealed; a level policy offers its named levels and stores the level chosen; the drinking age reads in years and raising it lowers the young's approval in a year; a higher fuel duty shows motorists against and receipts up, and pointing at it draws no line to motorists until the duty has moved from its 2024 setting (then it does); an unaffordable introduction is refused, its ghost goes and the report says why; an estimated group's popup says so and shows no households |
| `tests/add_search_check.gd` | Stage S15.1: after a month, no "New policy" node on the board; A opens the Add policy sheet, and every area lists exactly its policies not in force (an area with none greyed); choosing one closes the sheet and opens its popup at its first step, ready to put to the Commons; put, it waits on the board as a ghost, and after the month it is in force (or the report says why not). "/" focuses search; "strong growth" finds the situation and lights the Growth node; "fuel" finds Fuel duty first and Enter opens it; Esc clears; a situation's pennant lights its node and opens it with "Set off by"; a situation in force flags its node |
| `tests/full_term.gd` | Stage S13.6: all sixty months of the UK's term played through `main.gd`'s methods with nineteen decisions (taxes, spending, three introductions, level policies, a repeal), every question answered, each kind of popup and both sheets opened; no month fails; each bill's fate is what the report said, a third bill in one month is refused for capital, and capital adds up and never goes below zero; the report after every month (open for a month with bills, else its line under the date); the election comes in July 2029 and its result is announced; a game saved in month 24 and loaded gives the same state hashes to month 36 |
| `tests/feel_check.gd` | Stage S13.6, at 1366x768: at step 0 every figure shows the awaiting state, and every popup kind and both sheets open with no "nan"; no change too small to show reads as a signed nought; a game from the start screen opens on the board with its first month played; Space and Enter run months; a bill refused for want of capital and one passed appear in the report with the figures that moved most, and the refusal is not also in a notice. Stage S14.1: the report floats (the board keeps its size and the centre its place), the date opens it again, it does not cover the centre, Esc closes it, and the next month asked for closes it at once and runs; the links of a node held under the pointer while the table arrives change at most once; B, P, K (the key, with at least four of the board's own drawings) and Esc do their jobs, and Space does nothing in a focused field. Stage S14.4: a game saved and loaded has measured links on the first hover, from the table in its save, and asks for no table. A game from the start screen opens with its first month played; the sound helper asks for its sounds and makes no player headless Stage S32: the centre shows approval, its change and the months to the election, with no capital, and its rim fills as the term passes; no motion without a display; a figure counted part-way; the paper's grain is faint. |
| `tests/contrast_check.gd` | Stage S17.1, without a scenario: every pair of ink and ground in `contrast.gd`'s `pairs` (the words the scripts draw themselves, the inks text is set in on every ground, the theme's states under the pointer and pressed, and the marks that carry meaning) reaches its WCAG 2.1 ratio, 4.5 to 1 for text and 3 to 1 for text of 18 px or more and for marks; then the start screen, the top bar (at the start, after three months, with the capital short, while searching), the strip (with a problem announced), the search's matches are walked as they stand and every piece of text measured against what is under it |
| `tests/folds_check.gd` | Stage S17.1: at 1366x768 and 1920x1080, a policy (at rest, with a change waiting and its year ahead, of levels, repealable, being introduced with and without a setting), five statistics on the board and one off it with each fold open, four groups of voters with each fold open and a household's account, a situation, and The Budget, Parliament with each fold, Add policy, the key, help and the month's report: each card inside the window and under the top bar, nothing in it poking out of its sides, no label or button narrower than its words, no text under 12 px, and every piece of text at its contrast ratio against the ground it stands on. `--shots=DIR` with a display also photographs each card and the whole screen |
| `tests/focus_check.gd` | Stage S17.1: with Next month holding the keyboard, a policy, a statistic, a group of voters, a situation, The Budget, Parliament, Add policy, the key, help and a question are opened in turn and Tab pressed once for each control: the keyboard goes in, reaches each control once in the order the card is built (never up and to the left at once), each shows a ring (2 px, 3 to 1 against the ground round it), the press after the last returns to the first and Shift+Tab goes back; Esc closes the card and Next month has the keyboard again; a popup opened from a Budget line closes first, back to that line |
| `tests/bar_check.gd` | Stage S17.1: three months in, at 2560 wide the top bar has every figure, the search field and every word; narrowed ten pixels at a time to 1200 it never needs more than the window, gives way in the stated order and never out of it, keeps every headline figure at 1920 and approval and capital throughout, also with the capital short; at 1366 "/" opens the search's button and Esc shuts it; widened, all comes back. Stage S18: at 1366 The Budget and Parliament are opened and shut, and no piece of the bar lies over another (the search's button used to be left as wide as its field, over Add policy) |
| `tests/map_check.gd` | Stage S18.4: the scenario's map reads, twelve regions each of which can be filled, with its publisher's acknowledgement; every place is made of regions the map has and every region is in exactly one place; the key's bands are each at least 1.3 to 1 darker than the last; at 1366x768 and 1920x1080 the land and its key are inside the Parliament sheet, a point in each place is found to be that place, each place is in the band of its own figure and one is hatched; the pointer on a place marks it on the map and in the table, a press opens "The country by place", the pointer off the land marks nothing, the pointer on a row marks the map; How to play carries the acknowledgement; a map that is not there leaves the table alone and says why Stage S31: when any place is above 50% the bands and the key run 0 to 100 in steps of 20; otherwise 0 to 50 in tens. |
| `tests/plates_check.gd` | Stages S18.2 and S18.3: the project names an icon and an opening picture that exist and are of a size to be seen; every pictogram in `client/icons` has its line in `CREDITS.md` and the credits name no file that is gone; every question of the model, `election`, `election_lost` and `term` has a plate in `[play] plates`, the table names no question the model lacks, every pictogram named is in `client/icons` and every tone is one a plate is printed in; a question with no plate gets the plain one; the first question put has its plate at the head of its sheet, the sheet's width across, with every pictogram made at the size shown; and the month's report is drawn under the sheets |
| `tests/perf_check.gd` | Stage S14.1, the speed budget, at 1920x1080 on the UK after a month; it prints every figure and fails if one is over (stage S17: it first times the machine, on the engine's own twelve-month look ahead and a fixed loop of script, and where the machine takes k times the reference's time the budgets the processor bounds, every one but a popup's opening and closing and the idle count, are k times as long; a forecast over budget is measured once more): a click to a popup fully open 120 ms and its close 80 ms (medians of five over two policies, two indicators and a group, measured again once if over); board redraws in an idle second with a popup open 0; "Next month" to the date and board showing it 150 ms (median of three, while the last table is measured); twelve months 1 s; pointing at a policy straight after to measured links 16 ms (one frame); and (stage S14.4) a basic rate typed to "In a year" filled 600 ms (median of three); and (stage S15.1) a key typed into search, its matches, list and the board's dimming, 4 ms on average over "unemployment" typed and deleted a letter at a time, with no engine call; and a saved game loaded 1.5 s, with the board not laid out again |
| `tests/start_click_check.gd` | A new 2017 game started from the start screen by the mouse and the keys, on each side: a wing, New game, three pledges, then a policy, a statistic and a group opened by a click; the board is laid out once from New game to the pledges made |
| `tests/cards_2017_check.gd` | Every policy card of the 2017 game, on each side: each sum says what it is a sum of; no word is cut and no card leaves the window; "More" names the settings under it, as many as its line takes, and counts the rest; the wheel over a slider scrolls the card and leaves the setting; no figure of a million or more is given in full; every further setting is found by search and opened in view |
| `tests/board_many_check.gd` | The board with 60, 100 and 140 policies, at two sizes: nothing overlaps and names give way in order |
| `tests/taboo_check.gd` | The five National Taboos of the 2017 game: their marks on the board, the cost on the card before the line is crossed, and their list in Parliament |
| `tests/world_check.gd` | The world's shocks after 2019, switched on for the check: the start screen's tick, and each shock's warning, question and card |
| `tests/budget_dump.gd` | The UK's Budget after one month, read as text and parsed back: every line within 1% of the 2024 public finances in `models/uk/data/annual.csv` (totals, shown to three figures, within 0.6%), and no input marked `player = false` among a policy's controls. Then every breakdown, as shown in the popups of the figures they break down, after that month and after a second with the basic rate one point higher: every group shown with its label; all households' net income equal to the runner's to the pound; the rise taking from the fifth decile up, from each of the top three at least £100 a year more than from the poorest, and from every region but Scotland, which sets its own rates |
| `tests/keyboard_check.gd` | Stage S24, with real key events on the UK: the start screen by the keyboard; Space runs a month and Enter never does; Esc, Tab, the Menu, the size of the screen, "Letter keys" and Ctrl with plus, minus and nought; a question closed with Esc comes back; the board by the arrows (every node reached from every other, lit, ringed and opened by Enter); a chart's and the map's months and places by the arrows; the Tab order follows the screen |
| `tests/reader_check.gd` | Stage S24, with real key events on the UK: every control that takes the keyboard has a name that can be spoken, a fold says if it is open, a tooltip is also the control's description and shows beside the control a Tab gave the keyboard to, a card or sheet has a name when it opens, the live lines are read out, and each headline chip and Budget line carries its figure and change |
| `tests/text_check.gd` | Stage S29: the Menu's "Size of the text" offers each size the window holds and applies it at once; at the largest size on a 1366x768 window a chosen few cards and sheets still fit; the size composes with the size of the screen; and no script sets a size of type but `palette.gd`'s one function |
| `tests/state_check.gd` | Stage S31 and S32: sixteen cases of input that came at an awkward time, each a bug found and fixed: a double click on a node or the date leaves its card open; the mouse wheel over a policy's slider scrolls the card and puts no bill; a card is placed inside the window again when the window shrinks; a sheet whose keyboard owner was freed still closes; the end of the term waits for election night; Parliament's tables built again after a game of another model keep no freed scale; a load closes the open question and the old report; Undo takes away the year ahead; New game on the end-of-term sheet asks first; Next month pressed while the engine is busy runs once it is free; the board after a load is laid out as the played game had it (the layout depends only on the game's start and the policies brought in since); a press of Next month while the engine is busy is kept and run after the month in hand, and queued months do not run while a sheet is open or under election night Also: a card never covers the strip row under the top bar; a node pointed at while the effects table comes in shows its name and detail only. Stage S32: two new games with other seeds meet their chances in other months and the same seed gives the same game again; a saved game, loaded, goes on month for month as the game it was saved from. A 2017 game loaded after exit day, with a policy brought in, has every node, name, area and line where they were. |

**The web build in a browser.** `node tools/web/smoke.js dist/web` plays the build made by `tools/build_web.py` in
Chromium with no window: the 2017 game started, its pledges made, months run, a card opened, a search typed, the
game saved, the page loaded again and the save loaded. It fails on an error in the browser's console, on a step over
its time, and on a page that stands still for over 1 second. It needs Playwright. CI runs it after the web build.

**Spacing, contrast and type, held by checks (stage S17.1).** Every margin, and every gap
between one thing and the next, is nought or on one scale, 4, 8, 12, 16, 24, 32 pixels,
named once (`Palette.SPACE`); a number off it has "off the scale:" and the reason on its
line (the leading closed up between a caption and its figure on the top bar; the thickness
of a slider's track and of a scroll bar, which are marks, not gaps). `check_client.py` reads
this from the source (container separations and margins, style boxes' content margins, the
margins handed to the palette's box makers), so it holds for screens no check opens; sizes
of things and the coordinates of what the scripts draw themselves are not gaps and are not
held to it. Text is set in inks that reach 4.5 to 1 on every ground it stands on (card
stock, the top bar's band, a field, the paper to its darkest corner): `MUTED`, `GOOD`, `BAD`
and `PENDING` are each a shade deeper than before, and `BAD` is not brick itself,
which is kept for fills. A mark that carries meaning reaches 3 to 1 or
is keyed in ink: what is filled of a group's approval gauge (slate blue for the middle band), the ring round the node whose popup is open; an unmeasured
link is ink at 60%; three blocs' colours (gold, yellow, grey) are deeper; the search's
placeholder is ink at 70%. No text is under 12 pixels. A button is 37 pixels tall (8 above
and below a line of 15-pixel type). A link has nothing at its sides, so its words start and
end where the plain text above and below them does, and a popup's Back and Close stand on
its content's edges; a fold's heading likewise, its tint under the pointer reaching 4
pixels past its words. A chart gives its marks the room the widest needs, writes a mark with at most two places
in its unit, marks both ends
of its range, leaves off a mark that reads as the one below it, gives a rate's marks one
number of places, and draws a single point 4 pixels in radius. No bar is drawn beside a
change that reads "no change" or "0.00". In a question's sheet money under 2% of the largest
in its column is not shown (`answer_figures.gd`, `LEAST`). A column of money is in whole pounds when any of
its rows is. A nought has no sign, and a negative percentage a true minus sign. An area
too narrow for its name on the rim is named by what comes before its "and" (ENVIRONMENT),
and one too narrow for that keeps only its arc. A popup holds one content: opening one
empties the card of whatever a closing cut short had left in it.

**What `main.gd` offers the checks.** Actions: `open_node(key)` (a board key, or the key
of a policy not in force), `open_indicator(name, row, origin)`, `open_add_policy(key)`
(stage S15.1: the Add policy sheet, at a policy not in force or, with "", the first area with
something to add), `search_for(words)` (focuses the search field and types; returns the
matches), `open_situation(name)`, `open_overlay("budget" | "parliament")`, `close_overlay()`, `close_popup()`,
`type_lever(lever, value)` (into the policy's popup, opened if need be, as a person types),
`hover(key)`, `introduce_policy(key, value)` (opens the popup of a policy not in force, picks
the setting and presses **Put to the Commons**; returns the bill's text, or "" if none was
put), `repeal_policy(key)`, `open_introduce(area)` (since S15.1 the Add policy sheet at that
area), `advance(months)`, `answer_dilemma(name,
answer)`, `ask_dilemma()`, `menu_action(action)`, `set_ui_scale(choice)`,
`set_volume(volume)`, `show_key()`, `show_per_year(on)`,
`save_game()`, `load_game()`, `start(path)` and `start_from_screen(path, mods, resume)`.
Readers: `popup_kind()`, `policy_card()`, `group_card()`, `indicator_card()`,
`add_sheet_open()`, `add_list` (the sheet's content: `area`, `keys`, `rows`),
`situation_node(name)`, `search` (the field: `found`, `chosen`, `text`), `strip` (its
`flag_pressed` signal, as a click on a pennant), `current_trace()`, `overlay_open()`, `board_levers()`,
`available_policies(area)`, `latest_value(row)`, `previous_value(row)`, `flag_text(key)`,
`capital_text()`, `title_text()`, `notice_text()`, `notice_visible()`, `dilemma_title()`,
`unanswered_dilemmas()`, `can_advance()`, `advance_queued()`, `awaiting()`,
`situation_onset(row)`; the fields `effects_running` and `effects_requests` (stage S14.4:
the table asked for, and how many times); the month's report's `lines_shown`, `visible`,
`reopen()` and `dismiss()`; and the cards' own fields (for the policy card, `year_shown`,
`year_groups`, `year_all_groups`, `measuring` and `draft`; for the group card, `records`,
`drivers_shown`, `approval_text` and `stance_text`; for a situation's card, its "Triggered by"
words; Parliament's `stance_rows` and place rows). The board's `nodes`, `order`, `areas`,
`available`, `available_in(area)`, `policy_of(lever)`, `policy_node(key)`, `effects`,
`link_sets`, `links_for(key)`, `linked(key)`, `keys_of(kind)`, `layout()`, `overlaps()`
and (stage S15.1) `searching`, `matches`, `lit` and `node_flags` are read directly, and board_check and feel_check also read a few of its private fields (the group
ring, the links shown).

`tests/screens.gd` saves screenshots of a scripted Valmora session
(`--scenario=models/valmora/scenarios/term.toml`, `--shots=DIR`). `tests/look.gd` saves one
screenshot of any scenario, for a person to look at; it needs a display (on a server,
`xvfb-run`), and Godot's `--resolution WxH` before `--path` sets the window size. Its
options, after `--`:

| Option | Effect |
|---|---|
| `--scenario=PATH` | The scenario; without it, the start screen |
| `--choose=N` | Stage S43.2: on the start screen, pick the Nth scenario of the list (from 0) |
| `--months=N` | Play N months first, answering any question with its first answer |
| `--shot=FILE` | Where the picture goes (default `user://look.png`) |
| `--node=KEY` | Open a node's popup: `policy:income_tax`, `indicator:gdp`, `group:pensioner`, `centre` |
| `--entry=NAME` | Open any value's popup by catalogue name |
| `--overlay=budget` or `parliament` | Open a sheet |
| `--hover=KEY` | Point at a node, so its links show |
| `--effects=1` | Wait for the effects table first, so hover links are measured |
| `--type=LEVER:VALUE` | Type a change into the lever's policy popup (closed again unless `--node` is given); `--then=N` plays N more months |
| `--introduce=KEY:VALUE[,KEY:VALUE]` | Introduce policies not in force (`--then=N` plays on) |
| `--draft=KEY:VALUE` | Open a policy not in force with that setting picked, and wait for "In a year" |
| `--household=N` | With a group node, open its Nth household's account |
| `--dilemma=1` | Leave the question on screen |
| `--report=1` | Show the month's report |
| `--key=1` | Show the key |
| `--add=1`, `--add=KEY` or `--add=area:NAME` | Stage S15.1: open the Add policy sheet, at a policy not in force or at an area (`+` for a space) |
| `--search=WORDS` | Type into search (`+` for a space) |
| `--situation=NAME` | Open a situation, lit on its node |
| `--menu=1` | Open the Menu |
| `--notice=1` | Show a problem notice |
