# Plan from here

Written 2026-11-14, after stage S1. This is the working plan: what gets built next, in
what order, how each piece is checked, and what is needed from the project owner and
when. The long-range roadmap and the evidence behind it are in
`reports/PoliSim engine architecture pathways.md`; the current state of each exit test is
in `README.md`. Update the status column here as milestones close.

## Where we are

| Stage | State |
|---|---|
| S0 Specification, oracle, data gate | Done except the data-licence check, which is recorded as not passed |
| S1 Rust core | Done except the Python module, which was deferred |
| S2 Playable shell | Built and tested in CI (2026-11-14). The two exit tests that need the owner at a Windows machine are open |
| S3 to S7 | Outlined below; S3 is planned in `docs/S3-PLAN.md` (done), S4 in `docs/S4-PLAN.md` (done), S5 in `docs/S5-PLAN.md` (done), S6 in `docs/S6-PLAN.md` (done), S7 in `docs/S7-PLAN.md` (its building milestones done; the business decisions are the owner's) |
| S8 What government does | Added after S7: spending by function, what services deliver, emissions, the issues voters weigh (`docs/S8-PLAN.md`, done but for the NHS waiting list, whose source is not reachable from this environment) |
| S9 Dilemmas, prices, history | Chosen by the owner on the decision page (2026-11-14): the NHS waiting list, dilemmas, taxes that reach prices, and the voters' reactions fitted to past elections (`docs/S9-PLAN.md`, done; the fit to past elections is weak evidence and only moves the judgements a little). Open for the play test: a seed of its own for each new game, and the size of the dilemmas' political costs |
| S10 The engine: speed, reliability, power | At the owner's request (2026-11-14) (`docs/S10-PLAN.md`, done): a profile by formula; records, cells, sums and independent formulas on several threads (the UK's month 29 to 20 ms, every hash unchanged); thread-count, fuzzing and failure-order tests, and a game that survives a panic in its simulation thread; `div`, `mod`, `largest`, `smallest` and `sum_by` in the formula language; loading three times faster; lags (`[lag.x]`); `ln`, `sqrt`, `pow` and `quantile`; national parts of record formulas computed once |
| S11 Curves, who loses out, speed | Chosen by the owner (2026-11-14): effect curves and the UK on them, poverty and median income against the government's statistics, and engine speed (`docs/S11-PLAN.md`, done). The UK's month is 14 to 16 ms on four threads with the poverty measures |
| S12 Pages, the policy web, political capital, a map | At the owner's request (2026-11-14) (`docs/S12-PLAN.md`, done). The client it made was rejected the next day as a dashboard with pages; political capital, an engine rule, stayed |
| S13 The web is the game | The owner's brief (2026-11-14, `docs/S13-PLAN.md`, done): one full-screen board of policies, statistics and groups of voters, everything opened by clicking a node; looking ahead (forecasts, an effects table); nineteen real policies introduced and repealed; a whole term played as a check, and the balance report (`docs/S13-BALANCE.md`); the public finances made to matter |
| S14 After the first playtest | The owner played on 2026-11-16 (`docs/S14-PLAN.md`, done): the board fixed to the screen, the groups as one ring with approval gauges, colours by what a thing is, a speed budget the checks enforce; the Python reference retired (the engine is the only implementation, `polisim serve`); a bridge that never makes the next month wait; Bank Rate, mortgages, slumps that last |
| S15 After the second playtest | "Better by quite a bit" (2026-11-16, `docs/S15-PLAN.md`, done): groups by belief, work and place; an Add policy sheet in place of the bubbles; search; twelve policies and twelve statistics more |
| S16 After the third playtest | 2026-11-16 (`docs/S16-PLAN.md`, done): political capital and approval back on the top bar; a first polish pass (24 faults listed, 20 fixed); belief groups sized from published segments |
| S17 The second polish pass | Asked for by the owner on 2026-11-16, done on 2026-11-22 (`docs/S17-PLAN.md`): contrast measured, one spacing scale, the keyboard inside popups and sheets, the top bar's order of giving way, every fold photographed at two sizes, a mod that adds what the model lacks; each with a check that keeps it fixed. Before it, two checks that failed now and then in CI were traced to their causes (a real fault in the bridge, and a speed budget that took no account of the machine) |
| S18 The look, to the genre's standard | Asked for by the owner on 2026-11-28, done the same day (`docs/S18-PLAN.md`): every pictogram made at the size it is shown, so sharp at any size and scale; a plate (a poster-style picture from the open pictograms) at the head of every question, of election night and of the end of a term; the country as a map on the Parliament sheet, from the ONS's open boundaries; the game's own icon and opening picture, and the whole screen on F11; each with a check that keeps it fixed. Two faults found on the way were fixed: the search's button lying over Add policy after a sheet opened, and the month's report drawn over the sheets |
| S19 Show, don't tell | Asked for by the owner on 2026-11-28, done the same day (`docs/S19-PLAN.md`): the explainer notes are gone and a check keeps them out; figures, headings, marks and states stand where sentences did; two reviewers given only the pictures and the rule found 38 faults, of which 29 are fixed, 4 partly and 5 left with their reasons, among them one colour rule in every popup, bars to one scale, every name on the board beside its own disc (held by a check at three window sizes), and a sign on anything that scrolls |
| S20 A second reading, and the first ten minutes | Asked for by the owner on 2026-11-28, done on 2026-11-29 (`docs/S20-PLAN.md`), the code written by subagents: what S19 left (Parliament's sections as tabs, one form for a change, a popup placed clear of its node's links, a compared series on its own scale, groups' pictograms beside their names); then a tour that plays the first ten minutes and photographs each step (`client/tests/tour.gd`), read by a reviewer who listed 25 faults, of which 20 are fixed, 2 to a stated limit, 1 built as an option for the owner and 2 left: among them a way on after a lost election, figures on the board at rest, a board that keeps still when a policy joins, and a top bar that keeps its figures |
| S21 The rest of the game, and three things under the hood | Asked for by the owner on 2026-11-29, done the same day (`docs/S21-PLAN.md`), the code written by subagents: every open decision in one file and one page (`docs/DECISIONS.md`); households shown straight after a load, a situation's statistic drawn against its trigger, and the month's report saying what the bills did, each mended in the bridge with a test that fails without it; then a whole term, a hung parliament, a mod and the second country played and read, 25 faults listed, 21 fixed, 1 partly, 2 the owner's to decide and 1 left: among them a strip that keeps situations in view, an election night and an end of term that say how it went, and four statistics that had been shown a hundred times too large |
| S22 One design | Done on 2026-11-29 under the owner's word to work as much as possible (`docs/S22-PLAN.md`): after three stages of many hands, every screen was read side by side for one thing done two ways; 20 were found and made one (a change, a nought, a count, money, a group's approval, what blue and a chosen row mean, how an election's verdict is said); the rules that keep it one design are twenty lines in `docs/DESIGN.md`, two of them held by a lint |
| S23 What two stages left | Done on 2026-11-29 (`docs/S23-PLAN.md`): the lists "Seen and left" of S21 and S22, cleared. The model says which of its numbers are plain (55 in the UK; the client's guess is gone, and a test fails on one unmarked); a save holds the last election, so the end of a term is whole after a load; a report of several months says what the bills did; the blocs' colours are an open scheme held apart for readers who do not see red from green; election night fits small windows; every UK scenario a player meets takes the one board (`[play] from`); the last figures made by hand go through `format.gd` |
| S24 Everyone can play it | Done on 2026-11-29 (`docs/S24-PLAN.md`): an audit against WCAG 2.2 and the Game Accessibility Guidelines found 15 ways a player was shut out or hindered, three of them outright for anyone playing by keyboard (Enter on any button also ran a month; a question closed with Esc could not be reopened; the Menu could not be reached). 13 are fixed and 2 partly: the whole game plays by keys, the board, map and charts included; good and bad are 25 apart for readers who do not see red from green, where they were 8, with a second sign (the owner is shown the new colours: `docs/DECISIONS.md`, 14); nothing a decision needs is said only under the pointer; every control has a name for a screen reader; the screen is never scaled past what the window holds. Two new checks and five more rules in `docs/DESIGN.md` hold it |
| S25 A second reading of S24 | Done on 2026-11-29 (`docs/S25-PLAN.md`): a reviewer who had not seen S24's fixes replayed them cold. They held, but brought seventeen faults of their own, all now fixed: arrows left an open card for the board behind it, the Menu opened on New game (two Enters ended a game), a tooltip beside a focused control covered its neighbour, Enter still spent months by accident (Space alone runs a month now), and S24's deeper red read as ink to the very readers it was for. So a verdict now has a mark that is not colour (a dot for the better, a ring for the worse, a hollow bar), set with its colour by one helper and kept by a lint, and the text green and red are back to the pair the owner approved |
| S26 One design again | Done on 2026-11-30 (`docs/S26-PLAN.md`), the owner having said to keep working overnight: every screen read side by side again, three stages after S22. 23 found: 19 made one, 1 partly, 3 left as taste. "Approval" is one figure (the player's party's) and a coalition's total is the Coalition's; hollow means the worse on every mark, the board's badge being the top bar's arrow; every verdict a fill carried by colour alone has its sign, and with that the game is back to one green and one red, the pair he approved; the model's own words are edited for the player (158 rewritten, stage tags gone) and held by a test; and the generators of the UK model, which two stages had bypassed, produce the committed files again, held by a test |
| S27 Does it show? | Done on 2026-11-30 (`docs/S27-PLAN.md`): the owner's rule put to its only test. Three readers told nothing (a strategy player, a newspaper reader, a player who does not see red from green) were shown seventeen pictures of a session. They read the policy card, the marks, the report and the House rightly without help. They misread nineteen things: sixteen are fixed (an answer given read as the game deciding for them: now "Your answer to …"; capital moved unexplained: now its account is in the report and on a card of its own; a headline figure left the bar: the bar is now the same all game; nobody could name the Budget's pictogram: now a pie chart; the Budget judged every spending rise: now the balance alone is judged; the colour-blind reader could not read the board's badges or tell three pairs of parties apart: larger badges with an open outline, a higher floor for the blocs and gaps between them), and two are the owner's open decisions 1 and 2, with the readers' words now on his page |
| S28 Read cold again; an answer's figures | Done on 2026-11-30 (`docs/S28-PLAN.md`). Two new cold readers confirmed what S27 changed ("Your answer", the capital's account, the deficit, Add, the House by its counts) and found ten things more: seven fixed (a link that harms is dots and one that helps a line, where the colour-blind reader could not tell them; the guide points at the right things and has a step for the key; a report follows its question's answer; GDP's pictogram is no longer an arrow). And the thing readers of both rounds asked for: each answer to a question now shows what it would do, in figures, by the engine's own look ahead to the month the game would next stop, held against the game played out by a test. The engine takes `plain` on a lever and a param |
| S29 Larger text, and nothing a file can do | Done on 2026-11-30 (`docs/S29-PLAN.md`). **A size for text**: the Menu sets what is read at length (cards, sheets, the report, tooltips) from 100% to 150% on any window, a 1366x768 one included, which S24 and S25 had left; every size of type now comes from one function, and at 100% the screens are pixel for pixel what they were. **Broken files**: a harness makes some 1,500 damaged or mistaken saves, models, scenarios, mods and language files by a fixed seed. It found saves that loaded wrong without a word when one bit was turned (saves now end in a checksum), a model or a mod able to make the game read any file on the disk (now only its own folder), a client that hung or raised errors on a scenario's wrong values (the bridge now leaves them out with a note), a settings file that could stop the game from starting, and many misspelt keys passed over in silence (now refused with the file and the key). 683 of the cases run with the behaviour tests |
| S30 What a Democracy 3 player said | Done on 2026-12-17 (`docs/S30-PLAN.md`). The owner passed on three points on 2026-12-13. **Scandals on both sides**: one can strike the governing party from month 6 and puts a question (let the minister go, stand by them, or hold an inquiry); one that strikes an opposition party is good news that fades. A term has about two of the first and two or three of the second. **A firm core, a slow drift** (his choice): each party keeps a core, about a fifth of its vote, that the worst government that could be scripted does not fall below; six groups change size over years with the laws, within limits. The first month and the fit to past elections are the same to the last bit. **Changes decide approval** (kept, and now shown): a group's card names each law the player has moved with its figure, and what one step up in a law would do; the board links a law to a group only while the law stands away from 2024; a policy's card marks 2024 and lists the groups reacting now. A reader from Democracy 3, given pictures only, worked out the rule |
| S31 Speed, bugs, look and text | Done on 2026-12-16 (`docs/S31-PLAN.md`), by Opus agents at medium effort and Sonnet agents, in waves of disjoint files. **Speed**: the engine does a quarter less work a month (427M to 320M instructions) with every recorded hash the same; a year in the client takes about a sixth less time; a month no longer waits for the effects table; the screen's refresh after a month went from 13 ms to 3. **Bugs**: ten in the client, four in the bridge, the engine and `serve`, and more found by readers (a kept press of Next month, the same board after a load, figures the month after a change of government), each with a test. **Look**: the orange is gone; Union navy on a light grey ground with white cards, chosen from three schemes drawn on the real screens; yellow means only that something waits for the player. **Text**: the first-game guide and every tooltip that showed a model note are removed; the words on screen are short and plain. Four cold readers judged pictures between passes. The tools run the checks and tests in parallel |
| S32 The answers on the decision page | Done on 2026-12-17 (`docs/S32-PLAN.md`), beside S30, by the owner's word of 2026-12-16 ("build the page answers then resume S30"). Plain rings by default. The board's centre shows approval, the months to the election and the seats now against the number to win; the month before an election is announced. A new seed each new game, kept in the save. A month's change moves into place over a third of a second. A faint paper grain under the board. Music (CC0), with a switch in the Menu. The start screen shows the country's map, one country and no language choice. Three cold readers judged pictures, and what they missed was changed. The game is English only and no new accessibility work is done, by the same word |
| S33 Pledges | Done on 2026-12-17 (`docs/S33-PLAN.md`), after a games reviewer said a term had no aim of the player's own. At the start of a term the player picks three of eight pledges, each a target for one statistic by the election, set by measurement to be hard and within reach. A tracker on the board shows the three. A kept pledge is worth about 1.5 points at the election and a broken one costs as much. A cold reader said what the aim was and how it was going |
| S34 The owner's answers of 2026-12-17 | Done on 2026-12-17 (`docs/S34-PLAN.md`). The core vote of S30 is removed at his word ("this is not waht a core constituency is"); the slow drift and the scandals stay. The game wears Commons green: a pale green ground, Commons green as the main colour, a despatch-box red main button. He chose a cabinet as the next thing to build |
| S35 A cabinet | Done on 2026-12-17 (`docs/S35-PLAN.md`). Seven posts and thirteen invented ministers. Ability changes what a bill costs in political capital; policy moving away from a minister's side lowers loyalty; a restless minister resigns after three months' warning; a reshuffle from the back benches has a stated price. A game without the cabinet plays as before |
| S36 The party's base | Done on 2026-12-17 (`docs/S36-PLAN.md`), from the owner's meaning of "core voter base". Each party has base groups and a place on each belief. The governing party's standing with its leader falls when the base is unhappy or the laws leave the party's places. Low standing brings rebels in the Commons, less political capital, and a leadership challenge with a warning first |
| S37 Polish, a whole term played | Done on 2026-12-17 (`docs/S37-PLAN.md`). A driver plays a term and photographs it. Fixed: the strip's order, an empty post's prompt, wrong figures on questions before an election, the policy card's price, report lines. Approval's causes are named on screen, and the penalty for borrowing is capped |
| S38 More questions and events | Done on 2026-12-18 (`docs/S38-PLAN.md`). 29 new questions in a mod: cabinet, party, pledge reviews, openings, the country. About two months in three bring one, and no month brings three. The question sheet shows what each answer itself does |
| S39 An opposition that acts | Done on 2026-12-18 (`docs/S39-PLAN.md`). A named Leader of the Opposition runs one campaign at a time on a figure that has got worse. It costs approval while the figure stays worse, and three new questions come from it. A look-ahead no longer shows how a roll will fall. Taken out in S40 at the owner's word, as needlessly complex; the look-ahead rule stays |
| S40 Polish: a term with everything on | Done on 2026-12-18 (`docs/S40-PLAN.md`). A term was played with the pledges, cabinet, party and events on, and what it showed was fixed. At the owner's word the opposition was removed, questions come about 17 a term, and reckless borrowing can cost about 16 points of approval. The answers were sized so that random play costs little and careful play gains |
| S41 Polish: borrowing warning, quiet months | Done on 2026-12-18 (`docs/S41-PLAN.md`). A "Borrowing rising" pennant warns at a rise of 1.5 points of GDP, about a year before "Debt rising fast". Next month runs on through months with nothing to tell and shows them in one report. The Windows test build keeps its `.godot` folder |
| S42 Sound, arrows, wording | Done on 2026-12-18 (`docs/S42-PLAN.md`). Recorded desk sounds at one loudness in place of synthetic clicks; trend marks and joining lines redrawn as assets; political terms such as "Most affected", "Driven by" and "Core constituency" |
| S43 The UK from June 2017 | Planned (`docs/S43-PLAN.md`), ten sub-stages. A second model tree for 2017, a choice of Conservatives or Labour and a wing, and Brexit as the centre of the term. First playable after S43.3. S43.1 done on 2026-12-18: `models/uk2017/`, the 2017 economy and people, every macro total within 0.01% of 2017 and 2018 to 2019 inside the hindcast's bands. S43.2 done on 2026-12-18: the start screen offers the UK in 2017 as Conservatives or Labour; the June 2017 election is played in the second month with a set result (the real seats for the Conservatives, Labour largest with 300 on the Labour side); real party names; 322 to win. S43.3 done on 2026-12-18: Brexit as dated questions with an exit clock, a Commons vote on the deal, and four endings (deal, no deal, extension, Brexit stopped); an early election can follow a lost vote; the first playable Brexit term. S43.4 done on 2026-12-19: a Brexit aim the player sets by a bill, Leave and Remain voters sized from the 2016 result, and a deal vote counted wing by wing and party by party. S43.5 done on 2026-12-19: three wings a side to pick at the start, each with its own aim, core vote and trust; an invented cabinet of 15 for each side. S43.6 done on 2026-12-19: each Brexit ending moves trade, investment, prices and the budget, and the questions show GDP and prices in the end; Bank Rate now rises as it did. S43.7 done on 2026-12-19: household records, spending, industry tables, trade, duties, emissions and jobs from 2017's own published figures; lever start values checked against 2017-18. S43.8 done on 2026-12-19: pledges for each side and wing, the terms of supply as a question with a figure for the partners' support, an NHS winter crisis, rail strikes and the party conference from the state of the country, ten 2025 questions turned off, about 90 texts reworded to 2017, and a term down from about 30 questions to about 22; the 2017 game has its own copy of the map. S43.9 on 2026-12-19: the pandemic, the gas price jump, the invasion of Ukraine and the shifted dates are built as a skeleton and switched off (`world_events = 0`), at the owner's word; the base game is unchanged. S43.10 done on 2026-12-19: a term played and read on each side; a sheet's figures are measured once and for the state the answer meets; at most 26 questions a game; a careful player passes a deal on every wing; a fair deficit pledge; the crime figure corrected; a line in Credits on invented ministers. S43.11 done on 2026-12-19: the election was measured again with pledges made, as the game requires: three kept wins on every wing and three broken loses; capital is earned on 2017's scale; a promise to MPs is charged once. Open with the owner: how much pledges decide the election |
| S44 Arrows as chart marks | Done on 2026-12-18 (`docs/S44-PLAN.md`). Trend marks and link heads drawn as exact shapes at the screen's own pixels |
| S45 The game in a web browser | Done on 2026-12-19 (`docs/S45-PLAN.md`). The engine as WebAssembly with threads, the game files unpacked into the browser's memory, saves kept in the browser, a Licences sheet from Credits, `tools/build_web.py` and a CI job that uploads `PoliSim-web` for itch.io. The same state hashes as the desktop game for 12 months of both UK games |
| S46 Builds fit to hand to players | Done on 2026-12-19 (`docs/S46-PLAN.md`). In the browser a save counts as done only once the browser's storage holds it; the strip says when storage is off or full; one tab plays at a time; a stopped engine shows a Reload button and the month last saved; the game saves at each month's end on the web. Windows and Linux builds from Godot's release templates (`tools/build_desktop.py`): the game, its pack, the engine library, the UK models and the notices, nothing else. CI uploads `PoliSim-windows` and `PoliSim-linux`. The Linux build plays 12 months of each UK game with the development project's state hashes; the Windows build is checked the same way by CI. macOS is not built |
| S47 The board answers from the start; figures and links that make sense | Done on 2026-12-19 (`docs/S47-PLAN.md`). The board took no clicks after the pledges until a card was opened and shut: the pledges sheet was freed without telling the board. Fixed, with a check that plays from the start screen to a click on the board by mouse and keys. The pledges sheet shakes when put away without choosing. Every 2017 figure has a unit (output per hour in pounds, counts with what they count, rates with of what, Bank Rate to two places, 2017 rates for duties). Links from shared formula terms are gone (exit day has no driver); each 2017 policy lists what it moves; the tuition fee cap moves university funding, graduate debt, numbers and the budget at the IFS's sizes |
| S49.3 to S49.5 Votes by the state of the country | Done on 2026-12-19 (`docs/S49-PLAN.md`). In the 2017 game seven issues move the vote: NHS waits, schools, crime, immigration, housing, poverty and emissions, each one statistic, weighted by Ipsos's 2017 Issues Index and tilted by age, income, region, the referendum and renting. A pledge makes its issue count half again; a broken one costs trust with every voter. Three kept pledges add about 1 point. The causes of approval, the group cards and election night name the issues. A careful term still wins every time |
| S49.2, S49.6 and S49.7 The cuts and the National Taboos | Done on 2026-12-20 (`docs/S49-PLAN.md`). Congestion charging and the sugar levy leave the 2017 game; identity cards, the drinking age and help with energy bills stay with checked sizes. Five National Taboos: the NHS, the pensions promise, fuel duty, care and the family home, the green belt. Each counts more with voters; four have a line, and a bill across it costs twice the capital and a blow to approval that fades over 24 months. The board marks them, the card shows the cost before crossing, and Parliament lists them. A careful Conservative term no longer always wins |
| S49.8 New policies, first batch | Done on 2026-12-20 (`docs/S49-PLAN.md`). In the 2017 game: inheritance tax, air passenger duty, vehicle excise duty, VAT on home energy, State Pension uprating and aid as a share of national income, each with a yield checked against HMRC's ready reckoner or a named source; the carbon price floor starts at £18. Fixed: unemployment benefit now raises unemployment, spending adds to debt to GDP at once, rents follow migration as population and rise a point below prices, and each defeat of the Brexit deal costs the government votes. Pension Credit and the two-child limit were left out for want of evidence. The board holds about forty policies at 1366x768 |
| S49.9 New policies, second batch | Built on 2026-12-20 (`docs/S49-PLAN.md`). In the 2017 game: capital gains tax, the dividend allowance and police officers are new, each sized from HMRC, GOV.UK or the NAO; employee, employer and self-employed National Insurance, VAT on home energy, vehicle excise duty, State Pension uprating and the Universal Credit taper are entries of their own. Pensioner poverty starts at 16.4% (published 17% before housing costs), and the records' National Insurance is 6% to 11% above HMRC's receipts, from 23% and 60%. Working-age uprating, roads, Pension Credit and the two-child limit were left out for want of evidence. The 2017 board fails `board_check` with the new entries (`docs/S49-PLAN.md`) |
| S49.10 Records and third batch | Built on 2026-12-21 (`docs/S49-PLAN.md`). In the 2017 game the household records hold savings, dividends, large incomes, working-age Housing Benefit, disability benefits and council tax: income tax is £177.9bn against receipts of £180.0bn, the penny yields within 10% of HMRC's ready reckoner, and poverty 16.1%, children 18.3% and pensioners 16.8% against the published 16%, 19% and 17%. Working-age benefit uprating (the freeze, £0.94bn a year a point against HM Treasury's £0.87bn) and a 50p minimum unit price for alcohol are new. Disability benefit rates, the benefit cap and the levies were left out for want of evidence |
| S49.11 The economy and fourth batch | Built on 2026-12-22 (`docs/S49-PLAN.md`). In the 2017 game public spending and taxes move output as the OBR's multipliers have it (capital 0.81, services 0.59, VAT 0.33, income tax 0.34 in the first year, fading over five); rents and house prices read all the homes there are; employer and Class 4 National Insurance are within 3% of receipts. New: the National Living Wage, business rates, the apprenticeship levy, tax inspectors, an energy price cap, flood defences, Help to Buy and stamp duty for first-time buyers, each within 10% of a published figure |
| S50 A board for 140 policies | Done on 2026-12-20 (`docs/S50-PLAN.md`). A crowded area gives way on its own: smaller discs (never under 16 px), then no policy names at rest but those that matter now, then two rows; a full rim takes two rows throughout. The real 2017 and 2025 boards keep one row with names. An area's name (ink, with a chevron) opens the area on a card beside it, clear of the centre and of the lit statistics. `board_many_check.gd` proves 60, 100 and 140 policies at two sizes; board_check runs on the 2017 board too. |
| S51 The Brexit deal in four parts | Built on 2026-12-22 (`docs/S51-PLAN.md`). In the 2017 game the deal is trade, money, borders and laws. Two gauges say how far the EU accepts it (it signs at 50 of 100) and what it does to GDP in the end, by the figures of November 2018. Each wing judges the parts by its own lines and the whips' count says which part costs votes. A new answer carries a customs union with the opposition's votes, so One Nation has a route to a deal again |
| S52 The 2017 game against the record | Built on 2026-12-22 (`docs/S52-PLAN.md`). With nothing done, growth, prices, Bank Rate, trade, the waiting list, strikes, migration and emissions now follow 2017 to 2019 (`tests/test_uk2017_record.py`). 25 wrong figures or dead controls are fixed: the State Pension age, council tax, the double cost of crossing a National Taboo, tariffs, rent controls and more |

## Decisions this plan rests on

**Standing rules of the owner's**, to be kept in every stage (and the rules of one design that follow from them, twenty-nine, are in `docs/DESIGN.md`):

| Rule | Said |
|---|---|
| **Show, don't tell.** The interface is to be understood by using it, not by reading about it: no explainer notes on things, no instructions under controls, no sentences where a figure, a label, a state or a shape would do. A thing that needs a note to be understood is to be redesigned, not annotated. What stays in words is content (the model's own descriptions, a question's choices, a consequence about to happen) and what is asked for (a tooltip, the key, the keys) | 2026-11-28: "show dont tell, you should not have explainer notes on everything always remember this, ui should be intuitive not patronisingly explained". Held by `client/tests/folds_check.gd` (no muted text over 72 characters on any card, the model's own words apart) |
| **Open material before our own.** Use what is openly licensed and credited before making something from scratch | 2026-11-28 (`docs/S18-PLAN.md`) |
| **Gameplay and appearance first.** The game is English and no translation work is done. No new accessibility work is done. The checks that exist still pass | 2026-12-16: "no need for translations we go full english screw translation for niow screw accesability features too, we focus on gameplay nad appearence" (`docs/S32-PLAN.md`) |
| **Proper game design.** Each change is held to the craft's own principles: every action answered at once on screen; choices that cost something; a goal and the distance to it always in view; chance that is announced, fair and answerable; no dead end; a short loop inside a long one; nothing that punishes without a way back | 2026-12-16: "keep going focus and follow proper game design principles" (`docs/S32-PLAN.md`) |
| **Merge without asking.** A finished stage, verified and green in CI, is opened as a pull request and merged | 2026-12-17: "merge all do not ask for perms to merge merge them" (`docs/S34-PLAN.md`) |

Taken by the owner on 2026-11-14:

| Question | Decision |
|---|---|
| First screen | Budget screen, one chart, one cause-and-effect view |
| Cause-and-effect view | A trace of one number now; a Democracy-style icon web in a later stage |
| Who tests S2 | The owner alone. Outside testers move to stage S4 |
| Branches | Create `main`; each stage arrives as one pull request |
| First build target | Windows (the owner's machine); Linux is kept working by CI |
| First real country | The United Kingdom (owner, 2026-11-14) |
| Owner testing | The owner cannot test builds or check licence pages for now (2026-11-14). Work continues; items that need the owner are listed as open, not skipped |
| After S8 (decision page, 2026-11-14) | Losing an election ends the game; descriptive blocs, not real parties; the judgements stand until data replace them; the Open Parliament Licence still to be checked before release; a play test within a week; Early Access decided after it; Steam Workshop with Early Access; no second country yet; closed source (`docs/S9-PLAN.md`) |

Earlier decisions (the 22-question ballot) are in
`research_notes/PoliSim engine architecture pathways/ballot_decisions.md`.

## How we work

- **One pull request per stage** into `main`, built up from small commits on the working
  branch. The owner reads and merges it; nothing reaches `main` any other way. (In practice
  stages S2 to S17 shared one branch; from here on a stage is a pull request again.)
- **Every milestone ends with something the owner can run** on Windows, downloaded from
  the pull request's CI run, plus a short note saying what to try.
- **CI is the gate.** A milestone is not done until CI is green on Windows and Linux:
  formatting, lints, the engine's tests, the behaviour tests in `tests/`, the recorded
  hashes, the hindcast check, and from S2 on a scripted test of the client. (Until stage
  S14.2 it also ran the Python reference's tests and random scenarios through both
  implementations.)
- **The specification is the definition.** Since stage S14.2 the engine is the only
  implementation: any change to simulation behaviour goes into the contract (`docs/spec/`)
  first, then the engine, and re-records the hashes on purpose. Features that only observe a
  run (the trace view, charts, history) must not change a state hash.
- **Benchmarks before optimisation.** Nothing is tuned without a measurement that says it
  matters.
- **This file is the memory.** Cloud sessions start with nothing but the repository, so
  each session begins by reading this file and the README, and ends by updating them.

## Stage S2: the playable shell

**Goal.** A Godot client in which the owner plays one five-year term of a stylised
country by setting taxes and spending, watching what happens, and asking why.

**Out of scope for S2.** Real data, regions, parties and elections, art, sound,
localisation, Steam, the icon web, multiplayer. The model stays the toy economy, rescaled
and renamed.

### Shape of the client

```
client/              Godot 4.7 project: scenes and GDScript for the interface
crates/godot/        Rust library loaded by Godot (godot-rust), the only bridge
crates/core/         the engine, unchanged in behaviour
```

- The interface is written in GDScript, because interface code changes constantly and
  GDScript reloads without a rebuild. Everything that computes is Rust.
- The bridge exposes one object to the interface: open a scenario, list levers, set a
  lever, advance time, read the latest results, read a history, explain a number, save,
  load, reload the model.
- The simulation runs on its own thread inside the Rust library. The interface thread
  only ever receives finished results, so a slow step can never freeze the window.
- The interface is generated from the model, not written for the toy. Levers come from
  the model's lever declarations; the budget screen comes from the flows into and out of
  the government sector; names, units and help text come from the model files. A
  different model should produce a different, working interface with no client change.

### Milestones

Status on 2026-11-14: M2.0 to M2.6 are built. Every "done when" that a script can check
passes in CI on Windows and Linux; the ones that need the owner at a Windows machine are
open.

| # | Milestone | What is built | Done when |
|---|---|---|---|
| M2.0 | Tracer bullet | The Rust library compiles against Godot 4.7 on Windows and Linux; a one-label scene opens the toy scenario, runs 12 months and shows the state hash; CI builds a Windows download | The hash on screen equals the recorded one, in a cloud screenshot and on the owner's machine |
| M2.1 | Shell | Simulation thread and results channel; a top bar with the date and advance buttons (month, quarter, year); a headline strip; the lever list generated from the model, with limits and units | A scripted client run of 60 months with lever changes gives the same hashes as the command-line runner |
| M2.2 | Budget screen | Revenue and spending lines generated from government flows, with this month, last month and change; levers edited in place, shown as pending until the next step; an end-of-term summary after month 60 | The owner can raise a tax, advance a quarter and see the budget lines move, without instructions |
| M2.3 | Chart | A time-series control drawn by hand: any national figure, several at once, policy changes marked on the time axis, values on hover | Any figure on the budget screen can be sent to the chart in one click |
| M2.4 | Trace | Engine: for any national figure, its inputs, their values last month and this month, and how much of the change each explains. Client: a panel that shows this and lets the player walk from a figure to its inputs | For figures that are sums, the parts add up to the change exactly; for others the unexplained remainder is shown, never hidden |
| M2.5 | Hot reload | Engine: reload the model files and carry the run's state across by name. Client: a reload button, and a panel that shows a model error as text instead of crashing | Editing a formula in a text editor and pressing reload changes the next month; a typo shows a readable error and the game continues on the old model |
| M2.6 | Term | The toy rescaled to a mid-sized country with an invented name; tooltips from the model's help text; money and percentages formatted for people; save and load; a one-page guide | The owner plays a full term on Windows unaided |

M2.0 comes first because it retires the largest unknowns at once: the Rust-to-Godot
bridge, the Windows build, and whether numbers survive the trip unchanged. If the bridge
library proves unworkable, the fallback is a small C interface to the engine with a thin
native shim; the last resort is the client driving the existing command-line session.

### Engine work S2 needs

All of it observes or restructures; none of it may change a state hash.

| Addition | Why | How it is tested |
|---|---|---|
| Previous-step copy of every national value | The trace compares this month with last | Hashes unchanged with it on |
| `explain(name)` | The trace view | Parts plus remainder equal the change; exact for whole-number sums |
| Model reload with state carried across | Hot reload | Reloading an unchanged model changes no later hash; reloading a changed one equals a fresh run of the new model from the same state |
| Descriptions for the interface: kinds, units, help text, which flows touch which sector | Generated screens | The client test checks a second, different model produces a working budget screen |
| A step-timing counter per phase | To know where time goes before anyone optimises | Printed by the runner's `--time` |

### How I check the client from the cloud

Godot 4.7.2 is installed in the `PoliSimEngineAndGame` cloud environment and renders on a
virtual display. For each milestone I run a scripted session, save screenshots and look
at them, and CI runs the same script without a display on Windows and Linux and compares
state hashes with the command-line runner. What I cannot check from here is how it looks
and feels on a real screen: font sizes, scaling on a high-resolution display, mouse
feel. That is the owner's part at each milestone.

### S2 exit test

1. The owner finishes a 60-month term on Windows without help from me.
2. The owner can explain one chain of cause and effect using the trace view, for example
   why a spending cut did not close the deficit.
3. An edited formula reloads without restarting the game.
4. The client gives the same state hashes as the command-line runner for the same inputs,
   on both systems, in CI.
5. The stage's pull request is merged.

The roadmap asked for outside players at this point. With one tester the first two tests
are weaker than intended, because the owner already knows the model. Outside testing is
therefore the first item of S4, when households make "who gains and who loses" visible.

### Risks in S2

| Risk | Sign | Response |
|---|---|---|
| The bridge library's threading support is still marked experimental | Crashes or build failures in M2.0 | The design never touches Godot objects off the main thread; fall back as described above |
| The cloud renders in software, the owner's machine does not | Layout or fonts look different on Windows | Owner screenshots at every milestone; fixed minimum window size |
| Windows blocks an unsigned download | A SmartScreen warning | Expected; the guide says how to proceed. Signing waits until release |
| The interface grows faster than the game | Milestones slipping on polish | Each milestone has one "done when"; anything else goes to a list for later |
| The trace is confusing for figures that are not sums | The owner cannot explain a chain | Show the remainder honestly; prefer walking through sums, which are exact |

## What I need from the owner

**The open decisions are kept in one place: `docs/DECISIONS.md`**, which is also a page he can
answer by clicking (its address is at the head of that file). The table below is the same
list with the asks that are not decisions (play the build, say what confused).

As it stands on 2026-12-17, after S32 and S30 (`docs/DECISIONS.md` is the list that is kept up to date; the rows below are from S29 and are kept for the record. Since then he has answered twelve on the page, which S32 built: the rings, the centre, the seed and the finish among them. Open now: the colour scheme and the first-game guide from S31, the size of the core vote and the music from S30 and S32, the size of the dilemmas' costs, the licence pages, and outside players):

| When | What | Why |
|---|---|---|
| Now | Play the newest Windows build (the `PoliSim-windows` download on the latest CI run) at the window size you use, once with the keyboard (Tab through a popup, Esc out of it) and once on the whole screen (F11). Open Parliament and a question, and say what you think of the map and the plates | S17's checks measure contrast, spacing, fit and focus, and S18's that pictures are sharp and the map is right. How it looks and feels on a real screen is yours to say |
| Now | Say whether you want more of S18's kind: a paper texture under the board, motion when a month turns, music. Each was looked at and left for you to ask for (`docs/S18-PLAN.md`, Decisions) | They are matters of taste, and a texture sits under text whose contrast S17 measured |
| Now | Choose how a statistic's ring is coloured. Today it says what kind of thing the statistic is: red where less is better (unemployment, crime), green where more is. Three reviewers shown the board cold, each on his own, read red as "in trouble", so on the first day half the country looks to be failing. The other way is built and waiting: every ring in one ink, with green and red kept for the small badge that says it rose or fell for the better or the worse. To switch, add `rings = "plain"` under `[play.web]` in `models/uk/scenarios/2025.toml` | It is your S14 choice ("colours by what a thing is"), so it is yours to change. Two pictures of the same board, one each way, were sent with the S20 report |
| Now | Say whether the top bar's buttons should keep their words (Budget, Parliament) before the headline figures give way, and whether the board's centre should go on repeating the approval and capital that the top bar shows | Both are as you asked in S16 and S17; the same reviewer found the bare pictograms unclear and the repetition a waste of the largest type |
| Now | Say whether each new game should have a seed of its own | Today every game of a scenario meets its chance events in the same months |
| Now | Say whether the dilemmas' political costs are the right size, and whether the S11 effect curves feel right in play | Open since S9 and S11 |
| Before any release | Open the licence pages in `docs/data/first-country-licences.md` (the Open Parliament Licence among them) and confirm them | I could only read search summaries of those pages |
| When you want outside eyes | Name one or two people to play it cold | Every playtest so far has been yours, and you know the model |

The list as it was written after S1, kept for the record (the first-country and election-study
rows were settled on 2026-11-14):

| When | What | Why |
|---|---|---|
| Now | In GitHub: Settings, General, Default branch, switch to `main` | So new sessions and pull requests start from the trunk |
| M2.0 | Download the Windows build from the CI run, start it, send a screenshot | Confirms the bridge and the build on a real machine |
| M2.0 | Run the bundled benchmark program and paste its output | Stage S0 still lacks numbers from real hardware |
| Each milestone | Ten minutes with the new build; say what confused you | The only feedback on feel I can get |
| End of S2 | Play a full term; explain one chain; read and merge the pull request | The exit test |
| Before S3 | Choose the first country | Everything in S3 depends on it |
| Before S3 | Open the licence pages listed in `docs/data/first-country-licences.md` for that country and confirm them, or tell me to proceed on the summaries at your risk | I could only read search summaries of those pages |
| Before S5 | Decide whether to ask the British Election Study (or its equivalent elsewhere) for permission | Without it the voter model uses published results only |

## After S2, in outline

Each stage gets a plan like the one above when it starts. Order and exit tests follow the
roadmap; the notes here record what has changed since it was written.

| Stage | Builds | Changed by what we now know |
|---|---|---|
| S3 National books | A real country's sector accounts, budget by function, cohort table, 10 to 15 industries, one rest-of-world sector, and a one-command data pipeline | Needs regions, industries and cohort ageing in the model format, so it opens with a format 1 proposal. The Python module is built here, for calibration |
| S4 Households | A synthetic population of 20,000 then 100,000 households; real tax and benefit rules; alignment to the cohort table | Opens with outside testers. The engine already steps 100,000 households in 12 ms on toy rules; the open question is rule depth, which S0 put at 55 to 71 ms for a deep system |
| S5 Politics | Voters, parties as blocs, a legislature, bills that can fail | Voter data needs a licence decision first. The icon web belongs here or in S6 |
| S6 Depth and calibration | Full industry detail, regions, trading blocs, low, central and high presets, sensitivity screening | Threads and other optimisation only if measurements ask for them |
| S7 Content and public surface | Interface depth, mod documentation, save migration, Workshop, Early Access, a second country, opening the engine's source | Business decisions (price, store page, timing) arrive here |

## Loose ends carried forward

| Item | From | Plan |
|---|---|---|
| Data licences not confirmed | S0 | Owner's check before S3; see the table above |
| No benchmark on real hardware | S0 | Owner runs the bundled benchmark at M2.0 |
| Python module not built | S1 | Built in S3, when calibration needs it |
| No overflow checks in the S0 benchmark | S0 | Done in S4.4: with overflow checks and the 2024-25 rules, 100,000 households take 68 ms a month (`models/uk/households/README.md`) |
| Saves break when any model file changes | S1 | Done in S7.0: save format 1 follows the model when its files change (`docs/spec/04-save-format-v0.md`) |
| A loaded game has no household figures for the month it was saved in: a group's Households fold is empty until a month has run (the save keeps the simulation's lasting values, not each month's per-household results) | S13, found in review of the pull request on 2026-11-22 | Done in S21: a save (version 6) also holds the state of the month before, and a load runs that month again, taking the result only if its state hash matches the saved one; older saves load as before (`docs/S21-PLAN.md`) |
| Engine timings are for shallow rules only | S1 | Done in S4.4: the UK model with 20,000 households takes about 15 ms a month, with 100,000 about 68 ms, on a four-core server |
