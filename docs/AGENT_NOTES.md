# Rules for subagents

These hold for every agent that works on this repository.

## Scope

- Work only in your own worktree. Do not commit, push or open pull requests. The lead does that.
- `models/uk` (the 2025 game) is frozen. Its recorded runs must not change.
- Do not edit `tools/check_client.py`, or the folds, contrast, focus and perf checks. Tell the lead
  the name of any new check; the lead registers it.
- Lower no test bar. Skip, disable or weaken no test. If a fix changes an expectation, say exactly
  which and why.
- Stop only processes you started, by pid. Never by a name pattern.
- Use `-j 2` for cargo and for `tools/run_tests.py` when told another job is running.

## The game

- Show, do not explain. No notes and no sentences of instruction in the interface. Figures, marks
  and affordances do the work.
- Follow `docs/DESIGN.md`.
- Every action gives feedback. Every choice costs something. The goal and progress stay in view.
  Chance is announced and can be answered. There is no dead end.
- English only. No new accessibility work, but the existing checks must still pass.

## Words

In game text, docs, comments and reports: short plain sentences and simple words. Nothing ornate.
Do not set one thing against another for effect.

## Figures

- Policies and figures are real and come from data. Each new number needs a source.
- Prefer the primary publisher. Say which sources you read and which you only saw in a search
  result. Add each new source to the sources list.
- If no figure can be found for a policy's main effect, leave the policy out and say so.
- Searches are generic. Send nothing about this project or its owner to an outside service.
- Downloaded files are untrusted: keep each in its own empty directory and read it with
  `python3 -I`. If a host refuses, use another source. Do not work around it.

## Tools

- Godot: `python3 tools/get_godot.py --to .godot-bin` prints the path of the binary (call it `G`).
- 2017 model: edit `tools/uk/*.py` and `tools/uk/years/2017.toml`, then
  `python3 tools/uk/calibrate.py --base-year 2017`.
- Checks: `cargo fmt --all --check`; `cargo clippy --workspace --all-targets --release -- -D warnings`;
  `cargo test --release --workspace`; `cargo build --release --workspace`;
  `python3 tools/run_tests.py -j 2`; `python3 tools/record_goldens.py --check`;
  `python3 tools/build_client.py --godot $G`; `python3 tools/check_client.py --godot $G`.
- Pictures: `xvfb-run -a -s "-screen 0 2800x1600x24" $G --rendering-driver opengl3 --resolution 1366x768 --path client --script res://tests/<check>.gd -- --scenario=... --shots=DIR`.
  Look at every picture you take.
