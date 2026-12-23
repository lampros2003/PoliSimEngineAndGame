# Changelog

One line per stage, newest first. Stages before S53 have their own `docs/S*-PLAN.md`.

- **S59** (2026-12-23): room on the board for many more policies: when names do not all fit, those with less money a year give way first, area by area, and an area's name shows how many policies it holds; a board of 100 or 120 policies is laid out faster and evenly; both sides' 2017 boards are checked.
- **S58** (2026-12-23): a clean-up with no change in the game: stage tags and history are out of the comments of the client, the tests and the tools; party rows, colour squares and figures of capital and per cent each have one shared copy; the slow tests play each game once and answer in copies of it (`fork` in `polisim serve`); CI runs two client checks at a time.
- **S57** (2026-12-23): eleven more real policies in the 2017 game: council borrowing to build, Right to Buy, public health, a cap on care costs, the nursing bursary, youth services, betting stakes, refugees, the NHS surcharge on visas, bus services and the research tax credit; a policy's card lists what it moves off the board. The board has room for about four more named policies at 1366x768; on a fuller board the check lets one name in five give way, never one that matters now.
- **Fix** (2026-12-23): a press of Next month just after the engine finished a month, and before the month was shown, ran a second month, even past the end of the term. Such a press now waits (`state_check` case 12). CI runs once per branch; the desktop build retries a hung import.
- **S56** (2026-12-23): a clean-up with no change in the game: the client's checks, the behaviour tests, the mods' generators and the popups' heads, cells and muted lines each have one shared copy, dead code is gone, and the behaviour tests start their slowest module first.
- **Play link** (2026-12-23): CI publishes the web build of main to GitHub Pages once Pages is switched on (`tools/web/make_site.py`).
- **S55** (2026-12-23): room on the board: a full rim takes two rows with every policy named from 1366x768 up, a board of some 130 entries fits, and it is laid out faster; rail journeys are on the 2017 board.
- **S54** (2026-12-22): disability benefits go to the homes that have them in DWP's figures; a new policy, disability benefit rules; homes built rise with nothing done, as they did; the wings and Brexit tests hold over many seeds; tests read the engine through a buffer, and run faster.
- **S53** (2026-12-22): eight more real policies in the 2017 game: the two-child limit, the benefit cap, Local Housing Allowance, the bank surcharge, the bank levy, student maintenance grants, rail fare rises, and motorways and main roads.

