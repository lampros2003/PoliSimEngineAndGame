# One design: the rules

The game's interface is made by many hands, several at once. These are the rules that keep it
one design. Each is short enough to apply in a minute, and the ones a script can hold are
held (`tools/check_client.py` and `client/tests/folds_check.gd`); the rest are for whoever
reviews a change. They were written in stage S22 from an audit of every screen side by side
(`docs/S22-PLAN.md`), and they rest on the owner's standing rule (`docs/PLAN.md`, Decisions):
**show, don't tell**.

## Words

1. **One noun for one thing.** Approval (the government's, a group's, a place's, a
   household's). Share of the electorate. Statistic. Policy. Bill. Question. Situation.
   Political capital. Before adding a word for something, search the scripts for what it is
   already called.
2. **No explainer notes.** A piece of muted text on a card is a caption, a unit or a state,
   never a sentence on how to use the thing (held: no muted text over 72 characters that is
   not the model's own words).
3. **Headings and titles name months in full.** Short month names stand only on a chart's
   axis and on the strip.
4. **The strip's and a button's words are labels**: no full stop.

## Figures

5. **Every figure goes through `format.gd`.** No script formats a signed number by hand (held:
   a lint reads the scripts for it).
6. **A change is its sign and its figure**, in the good or bad colour with its mark (a dot
   for the better, a ring for the worse: rule 17). Never an arrow beside a sign; an arrow
   alone only where no figure is shown.
7. **Points carry "pts"**, with the places `Format.points_places` gives: one from one point
   up, two below. **Money is whole pounds below a million**, and bn or tn to two places above;
   a column of money is in one unit, taken from its largest row. **A count is grouped
   digits.** A plain number (the model marks it) has no "%" and no "pts", and three figures
   that mean something: two places below ten, one from ten, none from a thousand.
8. **"Nothing" in a column is a muted nought in the column's own form.** "no change" stands
   only in running words. A dash means not yet known.
9. **Nothing is drawn that has nothing to show**: no chart of one point, no column of dashes,
   no section that opens on an apology.

## Colour

10. **Green is good and red is bad, for the thing in the title**; ink is for what is neither.
    The colour goes on the figure wherever its bar or row is coloured, and it is never set
    without its mark: `Palette.verdict` and `Palette.draw_verdict` set the two together, and
    no script names GOOD or BAD itself (held: a lint reads the scripts). The government's
    approval is good when it rises, in every scenario.
11. **Blue text is a link and nothing else** (held: a lint reads the scripts for blue set on
    anything but a link).
12. **Ochre is what is waiting or chosen**: a change waiting, a question, the chosen row or tab.
13. **Text is never set in a fill colour.** BETTER, WORSE and ochre are for fills (a ring, a
    gauge, a pennant, a bar); their text shades are GOOD, BAD and PENDING. Brick and sage are
    the print's inks (a plate, a chart's second line), never a verdict (held:
    `contrast_check.gd`).

## Controls

14. **A thing that can be pressed looks it, and a thing that cannot does not.** A primary
    button, a plain button, a link, a row that opens, a tab, a pennant, a price button: each
    kind looks the same wherever it stands, and its disabled state is drawn.
15. **Chosen is drawn one way**: the ochre tint with the ink edge (`Palette.chosen_row`, the
    Tab style), in a list, a row of tabs and a menu.
16. **What scrolls says so** (`MoreBelow`), and a card's head stays above what scrolls.

## Marks

17. **Each mark means one thing.** A tick: it passes. A cross: it does not. Hollow or broken:
    for the worse (a ring before a figure, a hollow bar, a hollow badge, a broken ring where
    less is better); solid: for the better (a dot before a figure, a solid bar, a solid
    badge); neither has no mark. The coin:
    political capital. A square of colour: a bloc, told from every other bloc's by readers
    who do not see red from green too (held: `contrast_check.gd`). A pictogram: one kind of
    thing, and a fallback is the area's own, never another kind's.

## Structure

18. **A card is built one way**: its pictogram and kind, its title, its headline figure with
    its change, then its sections; its close button top right; its actions at its foot.
19. **A scenario without a table of its own gets the same forms, not cruder ones**: an
    automatic board, a mod's policy and the second country are held to these rules too.
20. **Space is from the scale** 4, 8, 12, 16, 24, 32 (held: a lint reads the scripts), and no
    text is under 12 px (held: `folds_check.gd`).

## Everyone

These five came from stage S24's audit against WCAG 2.2 and the Game Accessibility
Guidelines (`docs/S24-PLAN.md`).

21. **Whatever the pointer does, keys do.** Space runs a month; Enter never does: Enter acts
    on what holds the keyboard. What holds the keyboard wears the ring, the keyboard is never
    left nowhere after a key, and the arrows never leave an open card for what is behind it.
    Esc closes what is on top and gives the keyboard back. Tab follows the screen: the top
    bar, the strip, the board. Nothing that ends a game takes one key (held:
    `keyboard_check.gd`, `focus_check.gd`).
22. **Nothing a decision needs is said only under the pointer.** A figure or a state goes on
    the card. A tooltip is set with `Focus.tip`, so it also shows beside its control when a
    key gives it the keyboard, and is its description for a screen reader. It never covers
    its own control or the next one, and is not shown where it only repeats the control's
    words (held: `reader_check.gd`).
23. **Good, bad and neither are told apart by every sight**, by a mark that is not colour
    wherever a verdict is shown (rule 17): colour cannot carry three verdicts in small text
    within the lightness text may have. The fills of good and bad are also 25 apart (CIELAB)
    for ordinary sight, protanopia, deuteranopia and tritanopia, and bad text is never as
    dark as ink (held: `contrast_check.gd`). A new colour that carries a meaning is measured
    the same way before it is used.
24. **Every control has a name that can be spoken**, and what changes without the player's
    hand is announced: the strip's line, the report, a question, an election's verdict (held:
    `reader_check.gd`).
25. **The window is never scaled past what it can hold**, and nothing the player must read
    leaves by itself before the next month (held: `keyboard_check.gd`).
