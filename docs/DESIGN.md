# One design: the rules

The game's interface is made by many hands, several at once. These are the rules that keep it
one design. Each is short enough to apply in a minute, and the ones a script can hold are
held (`tools/check_client.py` and `client/tests/folds_check.gd`); the rest are for whoever
reviews a change. They were written in stage S22 from an audit of every screen side by side
(`docs/S22-PLAN.md`), and they rest on the owner's standing rule (`docs/PLAN.md`, Decisions):
**show, don't tell**.

## Words

1. **One noun for one thing.** Approval: the player's own party's share, and with one
   party governing a group's, a place's and a household's too; where more than one party
   governs, the governing parties' share and seats together are the Coalition's. Share of
   voters. Statistic. Policy. Bill. Question. Situation. Political capital. Party.
   Load. Before adding a word for something, search the scripts for what it is already
   called. The model's own words (a name, a description, a question) are read by the player
   and are held to this too: no stage tags, no modeller's words (held: `tests/test_words.py`).
   A translation covers every label the player sees.
2. **No explainer notes.** A piece of muted text on a card is a caption, a unit or a state,
   never a sentence on how to use the thing (held: no muted text over 72 characters that is
   not the model's own words).
3. **Headings and titles name months in full.** Short month names stand only on a chart's
   axis and on the strip.
4. **The strip's and a button's words are labels**: no full stop.

## Figures

5. **Every figure goes through `format.gd`.** No script formats a signed number by hand (held:
   a lint reads the scripts for it). A vote's count ("324–326") and a shortfall ("35.0
   short") have one form each, made there. A count is not written as a change: "1 mod", not
   "+1".
6. **A change is its sign and its figure**, in the good or bad colour with its mark (a dot
   for the better, a ring for the worse: rule 17). Never an arrow beside a sign; an arrow
   alone only where no figure is shown.
7. **Points carry "pts"**, with the places `Format.points_places` gives: one from one point
   up, two below. **A large number has three figures** (`Format.compact`, for people, things
   and pounds alike): m, bn or tn from a million up ("3.98m people", "−£49.4bn a year"), grouped
   digits below ("202,000 people a year"). A figure and its target, side by side, are rounded
   alike. A setting of the law below a million is exact ("£12,570"), and so are seats and votes.
   A column of money is in one unit, taken from its largest row, amounts and changes alike, to one
   place at least in bn and tn. A change too small for its figure's unit is said in the unit below. A plain number (the model marks it, on a statistic, a setting or a parameter
   alike) has no "%" and no "pts", and three figures
   that mean something: two places below ten, one from ten, none from a thousand.
8. **"Nothing" in a column is a muted nought in the column's own form.** "no change" stands
   only in running words. A dash means not yet known.
9. **Nothing is drawn that has nothing to show**: no chart of fewer than three points, no
   column of dashes, no section that opens on an apology, no line on the board that means
   nothing.

## Colour

10. **Green is good and red is bad, for the thing in the title**; ink is for what is neither.
    An amount is not a verdict: in the Budget a line's change is ink, and the balance is the
    judge.
    The colour goes on the figure wherever its bar or row is coloured, and it is never set
    without its mark: `Palette.verdict` and `Palette.draw_verdict` set the two together, and
    no script names GOOD or BAD itself (held: a lint reads the scripts). The government's
    approval is good when it rises, in every scenario.
11. **Blue text is a link and nothing else** (held: a lint reads the scripts for blue set on
    anything but a link).
12. **Yellow is what is waiting**: a change waiting, a question. It always has an ink edge,
    since yellow alone is too light on the ground. Never a state: capital that is "full" is
    ink. The main red, a deep despatch-box red, is the main action and nothing else (Next month;
    grey with muted words while it cannot be pressed; "New game" when out of office). The main
    green, Commons green, is the line under the top bar, the plates, the start screen's map, a
    pledge's ring and the chosen tint. Neither is ever text or a verdict.
13. **One green and one red.** BETTER, WORSE and the waiting yellow are for fills (a ring, a
    gauge, a pennant, a link, a bar); their text shades are GOOD, BAD and PENDING, and text is
    never set in a fill colour. A drawn mark (the dot or ring before a figure, an arrow, a
    badge, a flag) is a fill, in the hue family of its figure. Brick is the red of the worse.
    Every plate is the main green. The main green is darker and bluer than the green of the
    better (L* 30 against 46), and the main red darker than the red of the worse (L* 28
    against 43); each stands only in a block, a line or a plate, never in the dot or ring
    before a figure. A slider's filled part and a node's pulse are ink. A group's middling approval is slate blue, held apart from
    the green, the red and the yellow. A chart's first line is the
    thing its card is about, in its own colour; every line after it is a comparison, thinner
    and in the grey of a thinned rule with its scale muted, so that no second line reads as
    a verdict (held: `contrast_check.gd`).

## Controls

14. **A thing that can be pressed looks it, says what it does, and a thing that cannot does
    not.** A price alone is not a button: "Add" with its price is. A primary
    button, a plain button, a link, a row that opens, a tab, a pennant, a price button: each
    kind looks the same wherever it stands, and its disabled state is drawn.
15. **Chosen is drawn one way**: the pale green tint with the ink edge (`Palette.chosen_row`,
    the Tab style), in a list, a row of tabs and a menu.
16. **What scrolls says so** (`MoreBelow`), and a card's head stays above what scrolls.

## Marks

17. **Each mark means one thing.** A tick: it passes. A cross: it does not, or cannot be paid
    for. Hollow or broken: for the worse; solid: for the better; neither has no mark, or the
    arrow in ink. The whole mark is hollow, never a part of it: a ring before a figure (a dot
    for the better); a hollow bar; the arrow, on the top bar and as a statistic's badge (its
    outline for the worse, a plain arrow with a stem for neither), never so small that its
    outline closes; a link in round dots with a hollow head (an unbroken line and a solid
    head for the better; dashes for neither); a hollow gauge for a group under the floor; a hollow flag; a broken ring
    where less is better. The coin:
    political capital. A square of colour: a bloc, told from every other bloc's by readers
    who do not see red from green too (held: `contrast_check.gd`). A pictogram: one kind of
    thing, and a fallback is the area's own, never another kind's.

## Structure

18. **A card is built one way**: its pictogram and kind, its title, its headline figure with
    its change, then its sections; its close button top right; its actions at its foot. A
    sheet likewise: its kind, its title, its body, its state, its actions at the foot (a
    question asked and the same question answered are one sheet in two states). In a row of
    tiles (a heading over a figure) every figure stands flush under its heading and a mark
    hangs into the gap before it.
19. **A scenario without a table of its own gets the same forms, not cruder ones**: an
    automatic board, a mod's policy and the second country are held to these rules too.
20. **Space is from the scale** 4, 8, 12, 16, 24, 32 (`SPACE` in `palette.gd`, whose makers of boxes,
    grids, labels and buttons every script uses; held: `tools/check_client.py` reads the scripts), and no
    text is under 12 px (held: `folds_check.gd`). **A size of type is asked for by what the
    text is** (`Palette.type_size(kind)`, `Palette.set_type`), never in pixels, so the
    player's size of text applies to it; a width that holds words is in ems (`Palette.em`)
    (held: `text_check.gd` reads the scripts).

## Everyone

These five came from stage S24's audit against WCAG 2.2 and the Game Accessibility
Guidelines (`docs/S24-PLAN.md`).

21. **Whatever the pointer does, keys do.** Space runs a month; Enter never does: Enter acts
    on what holds the keyboard. What holds the keyboard wears the ring, the keyboard is never
    left nowhere after a key, and the arrows never leave an open card for what is behind it.
    Esc closes what is on top and gives the keyboard back. Tab follows the screen: the top
    bar, the strip, the board. The Keyboard sheet lists every key, and the Menu shows the
    key of each item that has one. Nothing that ends a game takes one key (held:
    `keyboard_check.gd`, `focus_check.gd`).
22. **Nothing a decision needs is said only under the pointer.** A figure or a state goes on
    the card. A tooltip is set with `Focus.tip`, so it also shows beside its control when a
    key gives it the keyboard, and is its description for a screen reader. It never covers
    its own control or the next one, and is not shown where it only repeats the control's
    words (held: `reader_check.gd`).
23. **Good, bad and neither are told apart by every sight**, by a mark that is not colour
    wherever a verdict is shown, a fill's verdict included (rule 17; held from the drawing
    code by `contrast_check.gd`): colour cannot carry three verdicts in small text within
    the lightness text may have. Colour carries one green and one red, the pair the owner
    approved, at 3 to 1 for marks and fills on their grounds and 4.5 to 1 for words on a
    fill; bad text is never as dark as ink. A new colour that carries a meaning is measured
    for four kinds of sight before it is used.
24. **Every control has a name that can be spoken**, and what changes without the player's
    hand is announced: the strip's line, the report, a question, an election's verdict (held:
    `reader_check.gd`).
25. **The window is never scaled past what it can hold, nor the text set larger than it can
    hold** (a size it cannot hold is greyed), and what is read at length can be made larger
    on any window the game runs in: cards, sheets, the report, tooltips (held:
    `text_check.gd`). Nothing the player must read leaves by itself before the next month
    (held: `keyboard_check.gd`).
26. **What the screen shows at one width it shows all game**: the top bar keeps room for
    every figure at its widest and chooses its figures once (held: `bar_check.gd`).
27. **A choice shows what it will do before it is made, in figures**: a bill its vote, its
    cost and what it moves in a year; an answer to a question what it does by the month the
    game would next stop. A forecast never assumes a choice the player has not yet made.
    **A thing the player did reads as the player's**: an answer given says "Your answer",
    never the words of something about to happen to them. A figure that moves by the
    player's hand and by the game's shows both parts (political capital: earned and spent).
28. **Read cold.** After a stage that adds a mark or a form, the screens are put before
    readers who have been told nothing, one of them through the simulation of colour
    blindness; what two misread is a fault of the screen (`docs/S27-PLAN.md`).
29. **Nothing a file can do.** A file the game reads (a save, a model, a scenario, a mod, a
    language file, a map, the settings) that is damaged, mistaken or made elsewhere ends in
    words that name the file and what is wrong, or is passed over with a note; never a
    panic, a hang, a script error or a silent wrong figure. A model or a mod reads nothing
    outside its own folder (held: `tools/break_files.py` by `tests/test_break_files.py`;
    `crates/core/tests/broken_files.rs`).
30. **Flat and light.** The ground is one pale green-grey with a faint paper grain. A card is white with a hairline edge
    and a soft shadow below; nothing casts a hard offset shadow. Capitals are for a section's
    head; a column's or a tile's head is in sentence case (`Palette.column_head`).
31. **The board names the policies that count most.** Every policy in force is a disc in its
    area. A rim with too many policies to name in one row takes two rows side by side: the outer
    row's names stand outside it and the inner row's inside. Each area gets the room its names
    need. While every name fits, every policy is named (76 policies and 51 statistics fit at
    1366x768). When they do not all fit, policies' names give way in a fixed order, area by area:
    - A policy that matters now always keeps its name: a National Taboo, a pledge, changed this
      term, a bill waiting, flagged.
    - Then the policies with more money a year come first. After them come those with no money of
      their own, the ones with more effect first (their size on the board, then how many
      statistics they move).
    - The areas that name the most policies lose names first. No policy is left without a name
      while one after it in its area has one.
    - A policy without a name keeps its disc. The discs without a name are spread evenly among
      the named ones. Its name shows at once under the pointer and the keys, and on its area's card.
    - Its area's name on the rim then shows how many policies the area holds, as a figure in grey
      after the name. An area with every policy named shows no figure.

    A statistic's name may give way too. It then shows only when pointed at, under the keys, when
    lit or while its area is open. Its disc always stays, and the names that matter most go last.
    A policy that would lie under the pledges' box steps out beside it. Where the box would cover
    an area's name on a rim in two rows, the rim begins at another place. An area's name on the rim
    stays in ink with a drawn chevron, and takes the hover tint and the hand under the pointer. It
    opens the area on a card beside it that covers neither the centre nor a lit statistic (held:
    `board_check.gd`, `board_many_check.gd`).
