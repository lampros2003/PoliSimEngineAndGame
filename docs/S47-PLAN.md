# Stage S47: the board answers from the start, and every figure and link makes sense

Done on 2026-12-19. The owner played the 2017 game in the browser and reported three faults.
The board took no clicks after the pledges until a pledge was clicked and closed. Productivity
read 100. Exit day was shown as driven by policies, and the tuition fee cap moved things it
has nothing to do with. This stage fixes the first fault in the client and audits every figure
and link of the 2017 game. The 2025 game is frozen: its faults are listed at the end.

## The board takes no clicks after the pledges

### Cause

- The board takes clicks only while no sheet or card covers it. `main._update_input()` works
  that out and sets `board.input_enabled`.
- `offer_pledges` opens the pledges sheet and calls `_update_input()`, so the board stops
  taking clicks. That is right.
- When the player made the pledges, `make_pledges` freed the sheet with `queue_free` and did not
  call `_update_input()`. `start()` did not call it either. The board stayed shut.
- Opening and closing a card calls `_update_input()` when the card closes. That is why clicking a
  pledge in the tracker and clicking out made the board work.
- After an election win the pledges are offered again. That path did call `_update_input()`,
  but while the freed sheet was still visible (a freed node goes at the end of the frame), so
  the board stayed shut there too.

The proof: a trace of every `input_enabled` change showed the last one was in `offer_pledges`.
The new check below failed before the fix with "after the pledges the board does not take the
mouse". The browser build showed the same: clicks on Planning rules and Carbon price opened
nothing.

### Fix

- `main._drop_pledge_sheet()` closes the sheet, frees it and calls `_update_input()`. `start()`
  and `make_pledges()` call it.
- `_update_input()` does not count a sheet that is being freed as covering the board.
- The pledges sheet cannot be put away without choosing. A click outside it, or Esc, shakes it
  sideways with a thud (`sheet.nudge()`). Before, Esc closed sheets beneath it and the click
  did nothing. Its button already shows "0 of 3".

### Check

`client/tests/start_click_check.gd`, run twice by `tools/check_client.py` (2017 Conservative,
mainstream wing; 2017 Labour, first wing). From the start screen, by real mouse and key events:
the wing, New game, a click outside the pledges sheet and Esc (the sheet stays and shakes, no
card opens), three pledges, Make these pledges. Then it clicks a policy, a statistic and a
group on the board and needs a card each time.

In the browser (Chromium, the web build with the fix), the same steps open the Planning rules
and Carbon price cards, and the B key opens the Budget straight after the pledges.

## Figures

Every figure of the 2017 game was read from the running game (116 entries). 35 of the 85
indicators and policies changed. The full table is kept with the stage notes.

| Before | Now | Why |
|---|---|---|
| Productivity 100.0 | Output per hour £33.49 an hour | A bare index. ONS: £33.49 in the year to Q2 2017. The index is on the shelf. |
| Barriers to EU trade 0.00 | 0.0% added to prices | A share of prices shown as a plain number. |
| Months to exit day 21 | 21 months | A bare count. |
| Crime 11,030,250 | 11,030,250 crimes a year | Counts say what they count: also alcohol deaths, homelessness, homes built, net migration, strike days, congestion. |
| Poverty 20.0% | 20.0% of people | Rates say of what: also child and pensioner poverty, smoking, school results, tax burden, R&D, electric cars, growth, public services, inequality. |
| Bank Rate 0.3% | 0.25% | Two places for Bank Rate, gilt yield and mortgage rate. |
| Business confidence 19.6 points | 19.6% net balance | The CBI measure is a net balance of per cent. |
| Alcohol duty 2024 rates | 2017 rates | The scenario's year (`rates_year`). Also tobacco duty and sugar levy. |
| Child Benefit £1,076 | £1,076 for the eldest child a year | Who and how often: also Universal Credit and unemployment benefit. |
| Overseas aid £42.28bn | Aid and transfers abroad | The lever is all current transfers abroad, not aid alone. |
| Pay per job, a year per person | a year | The person was said twice. |

Places and units come from [play.web] in `models/uk2017/scenarios/2017_conservative.toml`
(`per`, `places`, `rates_year`) and from the 2017 generators (`tools/uk/years/2017.toml`,
`tools/uk/brexit.py`). `client/scripts/format.gd` reads `places` and `rates_year`.

`tests/test_uk2017_figures.py` fails when a board entry is a count with no "per", a plain
number with no measure, or an index; when a rate reads 100% at the start with no "of what"; and
when the duties are not measured from 2017.

## Links

- **Formula links removed.** Until the effects table arrived, and for statistics it did not
  cover, the board drew links from formula terms two variables shared. Exit day was "driven by"
  Prescriptions, Schools, Culture and the tuition fee cap because they read the same month
  counter. These links are gone from the client (both games). Exit day shows no driver.
- **Each 2017 policy lists what it moves** (`moves`, 56 policies). A measured link outside the
  list is not drawn. Before: 504 links, most of them the fiscal ripple (debt to GDP,
  unemployment, inflation, Bank Rate, growth), some with the wrong sign. Now: 183.
- **Wrong links dropped**, with evidence: unemployment benefit lowering unemployment (longer
  spells, Krueger and Meyer 2002); fuel duty moving farm incomes (farms use rebated diesel);
  sugar levy moving pensioner poverty; trade barriers lowering inflation (tariffs raise prices,
  Amiti, Redding and Weinstein 2019); tobacco and alcohol duty moving strike days; drinking age
  moving the trade balance; sentencing moving growth and child poverty.
- **Tuition fee cap remodelled** (IFS BN211 2017, BN266 2019):

  | Fee cap | Funding a student | Debt on leaving | Students | Public cost a year |
  |---|---|---|---|---|
  | £9,250 | £9,940 | £50,950 | 1.08m | £0 |
  | £0 | £9,940 | £19,500 | 1.08m | £6.49bn |
  | £12,000 | £12,690 | £60,300 | 1.05m | £0.90bn |

  The unrepaid share is 35% (it was 30%). A cut is paid to universities as grant, so funding and
  numbers hold. University funding and graduate debt are new statistics on the board. Its
  group law (the young, parents) was already there.

## Left for the policy redesign

- Unemployment benefit: the model's sign on unemployment is wrong; only its link is hidden.
- Carbon price starts at £0, though the carbon price floor and the EU ETS stood in 2017.
- Sugar levy, prescription charge, identity cards, subsidies, defence: only the budget moves.
- Aid should be its own lever, apart from other transfers abroad.
- Free childcare, drinking age, sentencing: right in sign, sizes need evidence.
- The year-on fiscal ripple of every spending lever is too large and often of the wrong sign.
- Doubtful starting levels: emissions (566m tonnes), pensioner poverty (26.1%), rents.

## The same fault stands in the 2025 game

The 2025 model, scenario and goldens are unchanged.

- Productivity is a bare index.
- Counts with no unit, rates with no "of what", Bank Rate to one place, business confidence in
  "points", "a year per person".
- No `moves` lists, so its board still draws the fiscal ripple, including debt to GDP falling
  with spending, unemployment benefit lowering unemployment and fuel duty moving farm incomes.
- The tuition fee cap moves only the public cost.
- Fixed for both: the start bug and the formula links (the client is shared).

## Changed expectations

- The 2017 goldens (`models/uk2017/golden/*.hashes.csv`, 7 files) were re-recorded on purpose:
  the tuition model, output per hour and the barrier's unit changed the 2017 model. The 2025
  goldens are unchanged.
- No test was weakened, skipped or deleted.

## Verified by the lead

Run on the merged tree, 19 December 2026:

- `cargo fmt --check` and `cargo clippy -D warnings`: clean. Rust tests: all pass.
- Python tests: 436 run, 1 skipped, all pass.
- Goldens: 15 the same as recorded.
- Client checks: 58 pass, with `start_click_check` among them.
- Pictures of the board read by eye: the tuition fee cap points at university funding and
  graduate debt; exit day stands alone and reads "22 months".

## After the merge

One of the two Windows CI runs on the merge commit failed: `brexit_check 2017_conservative`
ran out of its 300 seconds (the other run took 272). The check puts 22 questions and measures
each. Its limit is now 900 seconds, as for the other long checks. The lead merged before reading
that run; the fix followed in the next pull request.

The next CI run showed a second passing fault: on one of two Windows release builds Godot's
`--import` stopped with an access violation on both tries. `tools/build_desktop.py` now tries
three times. The export and the 12-month check that follow are unchanged.
