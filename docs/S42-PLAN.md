# Stage S42: desk sounds, drawn arrows, political wording

## Context

The owner played the Windows build and gave three notes:

- the click sounds are "annoying zips and zaps" and should be proper sounds;
- the arrows look unpolished: the triangles beside statistics, and the lines that join
  policies and statistics;
- the wording is good on most points, but "what moved, what moved it" does not read as
  politics. He asked for terms such as "Most affected" and "core constituency".

## Sound

The old clicks were synthetic ticks of 10 to 20 ms. Open and close had their energy near
12 kHz. Loudness differed by 5 to 10 dB between sounds, and pointing at a control played a
tick.

The new set is recorded desk sounds, all CC0, from opengameart.org
(`client/sounds/CREDITS.md` names each file's pack, author and address):

| Event | Sound |
|---|---|
| Card opens, card closes | paper sliding |
| Control changed | one of three wooden taps, never the same twice, pitch within 4% |
| Bill | a gavel |
| Bill withdrawn | a file closing |
| Month | a page turning |
| Change refused, or a bad month | a low thud |
| Question | a bell |
| Election | a low bell |

Each file is trimmed, filtered (no energy above 9 kHz), faded and set to one loudness: events
within 1.3 dB of each other, taps 3.7 dB below. Pointing makes no sound. The music is as it
was.

The sounds were chosen by measurement (length, peak, loudness, brightness, attack). Nobody
has heard them yet. The owner's ear decides.

## Arrows

What was wrong: the triangles and arrowheads were drawn as raw polygons with no smoothing,
off the pixel grid. The hollow arrowhead read as a broken chevron. Line widths ran from 1.5
to 5.5 px. Heads landed on trend badges, and lines ran through names.

- **Marks.** Up and down marks are drawn assets (`client/icons/mark-*.svg`), made at the
  size shown and placed on whole pixels. Solid is better, hollow is worse, a plain arrow is
  neither. The top bar and the labels use the same marks.
- **Lines.** One stroke weight, smoothed. One arrowhead (`client/icons/link-head-*.svg`). Ends
  stop a set gap from the ring and turn aside from a badge. A curve takes the bend that
  crosses the fewest names. Strength is shown by which links are drawn and how fast their
  dashes move, no longer by thickness.

## Wording

| Old | New |
|---|---|
| Moved most | Most affected |
| Groups now | Most affected now |
| The groups it moves most, The statistics it moves most | Groups most affected, Statistics most affected |
| What moves it most, What is moving them, Moved by | Driven by |
| Why it moved last month | Behind last month's change |
| Set off by | Triggered by |
| Your answers, Your answer | Your decisions, Your decision |
| Question, Stopped by a question | Awaiting your decision |
| Whatever you choose | Regardless |
| Base groups, Base, your base | Core constituencies, Core constituency |

"Since start" and "Situations" stay. A card of a belief group looked its fold up by the old
title and would have stopped opening; that is fixed.

## Checks

- `client/tests/feel_check.gd`: every sound exists and loads, its length and loudness are in
  its band, the click has three variants, the taps are at least 3 dB under the events, the
  credits name every file, no file is unused, pointing is silent.
- `tests/test_sounds.py`: every event has a file, the credits are complete.
- `client/tests/board_check.gd`, at 1366x768 and 1920x1080: marks are whole-pixel, links have
  one stroke, every end sits at the gap, no head is on a badge, a link crosses a name only
  where no bend avoids it.
- The text checks hold the new terms.

## Verified

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (350, 1 skipped),
8 goldens the same, the client built, 40 client checks.

## Left for later

- The owner listens to the sounds.
- kenney.nl refused the download; the same packs came from opengameart.org.
