# Stage S50: a board that holds 140 policies

Done on 2026-12-20. The board held about 40 policies. With more, the rim ran out of room: discs
shrank, names collided, and the 2017 board had one name that read as another node's. This stage
lets the board hold 140 policies at 1366x768 and stay readable at a glance.

## What was built

All in `client/scripts/web.gd` (the board), with two small hooks in `main.gd`.

### The rim in two rows

- When one row would draw the policies under 0.62 of their size (`TWO_ROWS_BELOW`), each area's
  policies stand in two rows, by turns in the outer and the inner row, all one size.
- The two rows take no more depth than one row of the largest discs did, so the statistics keep
  their room. The outer row stands 6 px inside that depth, clear of the area names' letters.
- Discs are never under 16 px across (`DISC_LEAST`, radius 8), so with the 4 px round each that
  a click takes, each target is at least 24 px (WCAG 2.5.8, as stage S24 set).
- Each area's share of the rim (`_share_rows`): first what it cannot do without (its discs at
  the least, its statistics' discs side by side), then what is left goes to the statistics'
  names, then to the policies' comfort. The inner row runs on a shorter ellipse, most down the
  sides, and the share allows for it.
- An area with room for its policies in one row keeps one row. An area with room for one more
  keeps a place free at its end. An area starts in the row the one before it did not end in,
  so two areas' neighbours are never both in the inner row.
- `_settle_rows` places the rows again until no two discs come nearer than their gauges and
  1 px, or their click margins: an area first gives up its free place; two discs too near in
  one row start their area in the other row, then bring the inner row out; two too near across
  the rows shrink the discs, then move the rows apart. If none is clear it keeps the nearest.
- A policy brought in later takes a free place in its area, or a gap in either row, or just
  inside the inner row (`_fitted_in_rows`). Failing that, only its own area spreads again. The
  rest of the board stays put (board_check: no more than 5 other nodes move).

### Names at rest

A policy's name stands at rest only where it matters now (`named_at_rest`):

- a National Taboo's policy;
- a pledge's policy;
- a policy changed this term, or brought in since the game began;
- a bill waiting;
- a policy a situation has flagged.

The rest are discs with their icon and gauge. A name shows at once on hover and when the keys
are on the disc, beside the disc toward the centre. A name with no clear place is not shown at
rest. If a statistic's name has no clear place while policies' names stand, all names are
placed again without the policies' (a statistic's name must stand; a policy's may give way).

### Opening an area

- An area's name on the rim is drawn as a link (blue, `Palette.BLUE`), and in the link-hover
  colour under the pointer, with the pointing-hand cursor. No words say it opens.
- A click on the name, or Enter when the keys are on it, opens the area. Its policies glide
  (0.3 s, ease out) to a card in the middle of the board, in up to 6 columns of up to 20
  policies, each disc with its whole name. The card is placed to cover as few of the lit
  statistics as it can.
- The rest of the board dims. The statistics those policies move stay lit, with their links.
- Esc, the name again, or a click outside closes it. The keys return to the area's name.
- Arrow keys reach every area name at rest, and every policy in an open area.
- Search and "Add policy" open the area of the policy found (`open_area_of`).

## Checks

- `client/tests/board_many_check.gd` (new, in `tools/check_client.py`): the 2025 board as it
  is, then with copies of its policies added in memory to 60, 100 and 140, at 1366x768 and
  1920x1080. At rest: no discs or click margins overlap, no disc under 16 px, nothing in
  `overlaps()`, every shown name belongs to its node (board_check's rule), only the policies
  that matter are named, every policy found by the pointer and by the arrows. Every area
  opened: every policy on the card with its whole name, found by pointer and keys; closed, all
  back where it was. By hand: click and Enter open, click outside and Esc close, a search
  opens the area. `--scenario=` checks another board, `--shots=DIR` takes pictures.
- `board_check.gd`: a policy named at rest that does not matter now is a fault. "Labelled"
  now counts statistics only, and "no name at rest" is no longer a fault for a policy.

## Limits

- In two rows the discs are at their least size (16 px) at every size checked, 2560x1440
  included, because the two rows are held to one row's depth so the statistics keep their
  room. The real 2017 board is in two rows at every size (one row would draw it under 0.62 of
  its size), so its discs are 16 to 18 px.
- The 2017 board with 60 or more policies (it has more statistics than 2025) still has
  statistics' names that collide at 1366x768. The proof at 140 is on the 2025 board.
- A statistic lit by an open area can lie under the card. The card is shaped to avoid lit
  statistics and their names, and the check counts them: none up to 100 policies; with 140,
  8 of 120 at 1366x768 and 5 at 1920x1080 (the card for 18 policies is wide).
- The 2017 board_check stops at a figure that is not this stage's: Majority for the deal shows
  "–" at rest where the model has 0.
