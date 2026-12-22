# Stage S50: a board that holds 140 policies

Done on 2026-12-20. The board held about 40 policies. With more, the rim ran out of room: discs
shrank, names collided, and the 2017 board had one name that read as another node's. This stage
lets the board hold 140 policies at 1366x768 and stay readable at a glance.

## What was built

All in `client/scripts/web.gd` (the board), with two small hooks in `main.gd`.

### The rim: degrade per area, only as far as crowding forces

- One row first, as before S50. No disc is drawn under 16 px across (`DISC_LEAST`, radius 8:
  with the 4 px round a click takes, a 24 px target, WCAG 2.5.8 as stage S24 set); a disc held
  at that size stands further in, its outer edge where it was, clear of the areas' names.
- Since the smallest discs cannot shrink with the rest, an area of small discs asks for the
  length they need at the least, and the room comes from areas of larger discs.
- Two discs nearer than their gauges and 1.5 px, or their click margins (`_settle_row`): the
  areas they stand in draw their discs a little smaller (`_area_scale`, 4% a step, never under
  16 px).
- An area that still has not the room takes its policies in two rows of its own, by turns a
  little outside and inside the ring, the outer row clear of the area names (`_area_rows`,
  `_place_zigzag`). The other areas keep one.
- An area's share of the rim follows its statistics as much as its policies. An area whose
  share is shorter than its discs need at their size as drawn asks for more, the room coming
  from areas with length to spare.
- Only when that fails too, or when one row would draw the policies under 0.36 of their size
  (`TWO_ROWS_BELOW`), does the whole rim take two rows:
  - the two rows take no more depth than one row of the largest discs did, so the statistics
    keep their room; the outer row stands 6 px inside that depth, clear of the area names;
  - each area's share of the rim (`_share_rows`): first what it cannot do without (its discs at
    the least, its statistics side by side), then the statistics' names, then the policies;
  - an area with room for its policies in one row keeps one row; an area starts in the row the
    one before it did not end in;
  - `_settle_rows` places the rows again until no two discs come too near: an area gives up its
    free place, starts in the other row, the inner row comes out, discs shrink, rows move apart;
  - a policy brought in later takes a free place in its area (`_fitted_in_rows`), else only its
    own area spreads again (board_check: no more than 5 other nodes move).
- The real 2017 and 2025 boards stay in one row at 1366x768, 1920x1080 and 2560x1440, every
  policy named. On 2017, four or five areas (Tax, Transport, Foreign and trade, Law and order,
  Welfare) draw their discs at 0.61 to 0.85 of their size; no area takes two rows.

- Where the areas begin round the rim is tried from several places (stage S14.5). The first
  is laid out in full; the others are first looked at quickly (are the statistics' names
  clear?), and only one that passes is laid out in full. Where no beginning in one row leaves
  every statistic's name clear, the rim in two rows is tried as well, and the layout with
  fewest faults kept. A statistic's name that does not read as its own counts as a fault here.
  The real 2017 board takes about 2.5 s to lay out at 1366x768 headless (2025: 0.2 s).

### Names at rest

A policy's name stands at rest when its area is in one row and its names fit
(`named_at_rest`). Where they do not, that area's names give way (`_quiet`), and its policies
are named at rest only where they matter now:

- a National Taboo's policy;
- a pledge's policy;
- a policy changed this term, or brought in since the game began;
- a bill waiting;
- a policy a situation has flagged.

An area's names give way when one of them does not read as its own node's by board_check's
rule (`_name_faults`), when two of them find no clear place, or when they stand near a
statistic whose name finds none, or (the area with most) when more than one name in five
would stand on a leader. An area in two rows names only the policies that matter now.
A name shows at once on hover and when the keys are on the disc. A statistic's name must
stand; a policy's may give way.

### Opening an area

- An area's name on the rim stays in ink, with a small drawn chevron after it. Under the
  pointer it takes the hover tint and the pointing-hand cursor; open, the chosen tint with an
  ink edge. It is not blue: blue text is a link and nothing else (DESIGN.md rule 11), and a
  blue rim was loud. No words say it opens.
- A click on the name, or Enter when the keys are on it, opens the area. Its policies glide
  (0.3 s, ease out) to a card of up to 20 policies in up to 8 columns, each disc with its
  whole name.
- The card stands beside its own area, inside the board (`_card_plan`): it may not cover the
  centre figure, nor any lit statistic's disc or name. It tries every column count and place
  near the area's name and takes the nearest that covers nothing lit; each column is as wide
  as its own names, and where no place is clear the card is laid out tighter (discs at the
  least, closer rows).
- The rest of the board dims. The statistics those policies move stay lit, with their links.
- Esc, the name again, or a click outside closes it. The keys return to the area's name.
- Arrow keys reach every area name at rest, and every policy in an open area.
  On the rim a policy's neighbours along the rim come first when they lie within 45
  degrees of the arrow, so no disc on a crowded diagonal is out of reach (`step_from`).
- Search and "Add policy" open the area of the policy found (`open_area_of`).

## Checks

- `client/tests/board_many_check.gd` (new, in `tools/check_client.py`): the 2025 board as it
  is, then with copies of its policies added in memory to 60, 100 and 140, at 1366x768 and
  1920x1080. At rest: no discs or click margins overlap, no disc under 16 px, nothing in
  `overlaps()`, every shown name belongs to its node (board_check's rule), every policy found
  by the pointer and by the arrows. Every area opened: every policy on the card with its whole
  name, found by pointer and keys; the card on the board, clear of the approval medallion and
  of every lit statistic's disc and name; closed, all back where it was. By hand: click and
  Enter open, click outside and Esc close, a search opens the area. `--scenario=` checks
  another board, `--counts=` some counts only, `--shots=DIR` takes pictures.
- `board_check.gd` now also runs on the 2017 board (`board_check 2017_conservative` in
  `tools/check_client.py`), and `board_many_check.gd` on the 2017 board at its own 42 and at
  60 policies (`board_many_check 2017_conservative`).
- Expectations changed in `board_check.gd`, with their reasons:
  - a policy named at rest that `named_at_rest` says should not be is a fault; "no name at
    rest" is no longer a fault for a policy, and "labelled" counts statistics only (names now
    give way area by area);
  - a figure the client does not know yet (`is_known` false) is expected as "–", not the
    model's number. Majority for the deal is 0 in the model until Parliament votes; stage
    S43.10 shows "–" for it on purpose. This was a fault in the check, not the client or model.

## Limits

- The 2017 board is proved up to 60 policies (`board_many_check 2017_conservative`, two rows
  at 60); 100 and 140 are proved on the 2025 board only. Every 2017 scenario passes
  board_check, each policy that can be brought in at three sizes included.
- With many policies a card can stand over other areas' dimmed names and policies (never
  its own area's name), since the statistics it lights leave no other room.

## Verified by the lead

Run on the tree merged with S49.8, 20 December 2026:

- `cargo fmt --check` and `cargo clippy -D warnings`: clean. Rust tests: all pass.
- Python tests: 470 run, 1 skipped, all pass. Goldens: 15 the same. (Run before the last
  layout fix, which changed only `client/scripts/web.gd` and the check list; after it the word,
  plain-language and generated-file tests were run again: 24 pass.)
- Client checks: 62 pass, with `board_check` and `board_many_check` on the 2017 board.
- Pictures read by eye at 1366x768: the 2017 board at rest, an area open, 140 policies at rest
  and with the fullest area open.

Sent back twice before this: the first hand-in hid every policy name on the real boards and put
the open area's card over the approval figure; the second failed `board_check` once the new
policies of S49.8 were on the 2017 board.

Left: on the 2017 board at 1366x768 five crowded areas name only the policies that matter now.
An open area's card may stand away from its area when that side is full. The 2017 board takes
about 2.5 s to lay out at 1366x768 without a graphics card. The 2017 board is proved to 60
policies, the 2025 board to 140.

## S50.1, as built

- **Slots kept.** Every policy that can be brought in has its place kept on the rim, so bringing
  one in moves nothing else. A rim that would hold more than 100 policies keeps no places.
- **Laid out once.** The same board at the same size is laid out once and its places kept.
- **One row first.** Where the areas can begin round the rim so that it keeps one row, that
  beginning is tried first.
- **Room for the discs.** Where two rows still leave discs too close, the areas concerned get
  more of the rim, and statistics may stand in two rows at the top and bottom too.
- **Statistics' names give way.** A statistic's name stands at rest only where it is clear of
  every other name, disc and ring. Where names collide after the layout, the one that matters
  more stays: pledged, then a National Taboo, then one with a figure at rest, then the larger
  disc. The other shows when pointed at, under the keys, when lit, and while its area is open.
  Its disc and icon always stay.
- **No flicker.** Which names give way is worked out with the layout and kept with it. It can
  change only when what is on the board changes: a policy, a flag, or a bill that is named. A
  new flag or a named bill can take the room of a name until it goes.
- **An open area's card.** On a full board the card may put its longer names on two lines, to
  stay clear of the statistics it lights.

- **The names are placed in the library.** Working out where the names go moved from the client's
  script to `crates/godot/src/names.rs`, which has its own tests. A name can now make room for
  another by moving a second one, so Months to exit day keeps its name when it is flagged.
- **Room kept for a flag.** A layout is chosen only if each statistic with a figure would still
  have its name with a flag on it, where one can be found.
- **The arrows reach everything.** Where a node is the nearest from nowhere, the arrow that comes
  closest to it goes to it.

Statistics' names hidden at rest on the 2017 board, of 49:

| Policies | 1366x768 | 1440x900 | 1920x1080 |
| --- | --- | --- | --- |
| 59 (in force today) | 0 | 0 | 0 |
| 60 | 1 | 0 | 0 |
| 67 | 0 | 0 | 0 |
| 75 | 0 | 0 | 0 |
| 80 | 0 | 1 | 0 |
| 100 | 0 | 0 | 0 |
| 140 | 4 | 0 | 0 |

Expectation changed: `board_many_check.gd` asked for every statistic's name at rest. It now asks
that every statistic is found by the pointer and the keys, that no two names shown overlap, that
a name that gave way can still be shown, and that no more than a third give way. It also runs at
1440x900. `board_check.gd` still asks for every statistic's name on the boards in force.

First layout of the 2017 board, on a four-core machine with nothing else running:

| Size | Before | Now |
| --- | --- | --- |
| 1366x768 | 3.1 s | 0.3 to 0.4 s |
| 1440x900 | 5.1 s | 1.2 to 1.4 s |

Left: a board of 80 policies or more can still take 1 to 4 s to lay out the first time.

## Verified by the lead, 22 December 2026 (S50.1)

- All 62 client checks pass on the real 75-entry board, with `board_check` as it was.
- `events_check` takes 157 s. It took over 300 s on the first version of the fix.
- The web build with `crates/godot/src/names.rs` is checked by CI.
