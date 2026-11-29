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
6. **A change is its sign and its figure**, in the good or bad colour. Never an arrow beside a
   sign; an arrow alone only where no figure is shown.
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
    The colour goes on the figure wherever its bar or row is coloured. The government's
    approval is good when it rises, in every scenario.
11. **Blue text is a link and nothing else** (held: a lint reads the scripts for blue set on
    anything but a link).
12. **Ochre is what is waiting or chosen**: a change waiting, a question, the chosen row or tab.
13. **Text is never set in a fill colour.** Brick, sage and ochre are for fills; their text
    shades are BAD, GOOD and PENDING (held: `contrast_check.gd`).

## Controls

14. **A thing that can be pressed looks it, and a thing that cannot does not.** A primary
    button, a plain button, a link, a row that opens, a tab, a pennant, a price button: each
    kind looks the same wherever it stands, and its disabled state is drawn.
15. **Chosen is drawn one way**: the ochre tint with the ink edge (`Palette.chosen_row`, the
    Tab style), in a list, a row of tabs and a menu.
16. **What scrolls says so** (`MoreBelow`), and a card's head stays above what scrolls.

## Marks

17. **Each mark means one thing.** A tick: it passes. A cross: it does not. The coin:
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
