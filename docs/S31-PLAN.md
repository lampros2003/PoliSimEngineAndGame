# Stage S31: speed, bugs, look and text

## Context

On 2026-12-16 the owner asked for a pass over the whole game with three aims. In his words:

1. "speedup, achieving maximum code efficiency where possible"
2. "bugfixing, ensuring correct and responsive behaviour"
3. "appearence and text, modify and improve the games appearence, making it more sleek,
   getting a uk style color scheme instead of the basic and simple orange, and making sure
   to show not tel, removing annoyinhg popups that expliang the backend etc., do not use
   'interesting' phrases and be wary of juxtaposiition, its a bad habit, try to use simple
   language."

He asked for Opus agents at medium effort on the parts of the code where they are needed,
Sonnet agents where they are enough, and for the session to judge the result and repeat
until no more can reasonably be done, then report.

Stage S30 (scandals, a core vote, drifting groups) had only just started when its agents
were stopped by a usage limit on 2026-12-13. It is paused. It is built after this stage, on
the new look and the faster engine.

## Decisions

| Question | Decision |
|---|---|
| Order of work | Waves. In each wave every agent owns its own files, so no two agents edit the same file |
| Engine speed | Results must stay the same to the last bit. The recorded hashes (`tools/record_goldens.py --check`) are the test. A change that alters any hash is dropped |
| Bugs | Each bug gets a test that fails before the fix and passes after it |
| Colour | A scheme drawn from Westminster and British public design. Candidates are rendered on the real screens first and one is chosen from the pictures. Text contrast (4.5 to 1) and the colour-blind checks still hold |
| Popups and notes | Text that explains how the simulation computes is removed from the screen. The model's documents keep it |
| Words | Short plain sentences. No ornate phrasing. No setting of one thing against another for effect. This holds for the game's text, comments and reports |
| Checks | A check that asserts an old colour or wording is updated to the new one. No check is removed or weakened |

## Stages

| # | Stage | Agents | Done when |
|---|---|---|---|
| S31.1 | Engine speed | Opus | Time per month is lower, every hash is the same |
| S31.2 | Client bugs and response | Opus | Each bug found has a check; the client suite passes |
| S31.3 | Look: survey and candidates | Opus | Two or three colour schemes shown on real screens; a ranked list of changes for a cleaner look |
| S31.4 | Text: survey | Sonnet | Every string a player can read is listed with its file; the ones to cut or reword are marked |
| S31.5 | Tools and tests: survey | Sonnet | Bugs and slow steps in the Python tools and tests are listed |
| S31.6 | Look: build | Opus | The chosen scheme and the cleaner look are in the game; contrast and colour-blind checks pass |
| S31.7 | Rust bugs: engine, bridge, command line | Opus | Each bug found has a test; all Rust tests pass |
| S31.8 | Text: build | Sonnet, Opus | The marked strings are cut or reworded in the client and the models |
| S31.9 | Client speed | Opus | Opening, closing, a month and a year take less time; the speed check passes |
| S31.10 | Judge and repeat | Session, Sonnet readers | Pictures reviewed; readers who see only pictures understand the screens; remaining faults fixed |
| S31.11 | Verify | Session | Rust format, lint and tests; Python tests; hashes; the whole client suite; documents updated |

## Status

| # | Status |
|---|---|
| S31.1 | In progress |
| S31.2 | In progress |
| S31.3 | In progress |
| S31.4 | In progress |
| S31.5 | In progress |
| S31.6 | |
| S31.7 | |
| S31.8 | |
| S31.9 | |
| S31.10 | |
| S31.11 | |
