# S44: arrows as chart marks

The owner turned down the S42 arrows and three hand-made samples. He asked for the look of
professional statistics: polished, sleek, with proper proportions.

## As built

- Marks beside figures and on badges: a sharp triangle, an odd number of pixels wide, 0.9 of
  the width high. Up and down are exact mirrors.
- Hollow marks: a mitred outline 1.5 px thick with the same outer shape.
- The "neither" mark: an open chevron of the same size and stroke.
- Top bar: the mark is 0.66 of the figure's cap height, centred on the capitals, a quarter of
  the cap height after the figure.
- Link heads: a narrow dart 1.56 times as long as wide, with a notch a tenth of its length.
  The line ends inside the head and the head points along the end of the curve.
- Bends are drawn in up to 96 steps of about 6 px.
- Marks and heads are made at the screen's own pixels. The eight SVG files from S42 are gone.

## Verified

- `board_check` tests the mark shapes, the line end and the smoothness of the curve.
- `board_check`, `contrast`, `bar_check`, `plates`, `reader`, `feel_check`, `keyboard`,
  `web_walk`, `ui_run`, `folds_check`, `text_check` and `focus_check` pass.
- The Python tests pass (374, 1 skipped). The Rust code is not touched.
- A before and after sheet at real size and four times was looked at.

## Left for later

- The owner looks at the marks in play. The gap after a figure may want adjusting.
