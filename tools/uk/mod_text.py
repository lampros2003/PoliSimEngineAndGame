"""What the generators of the game's mods share (brexit.py, cabinet.py, events.py, party_base.py):
pieces of formula, tables of TOML, the questions already in the game, and the writing of a mod's two files."""

from __future__ import annotations

import argparse
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def number(x) -> str:
    """A number as a formula reads it, with no minus nought; words pass as they are."""
    if isinstance(x, str):
        return x
    return repr(float(x) + 0.0) if x != 0 else "0.0"


def add_table(lines: list[str], head: str, spec: dict) -> None:
    """The table `[head]` with the keys of `spec` as TOML, and a blank line, put after `lines`. A key
    whose value is None is left out."""
    lines.append(f"[{head}]")
    for k, v in spec.items():
        if v is None:
            continue
        if isinstance(v, bool):
            v = "true" if v else "false"
        elif isinstance(v, str):
            v = '"' + v.replace('"', '\\"') + '"'
        elif isinstance(v, float):
            v = repr(v)
        elif isinstance(v, list):
            v = "[" + ", ".join(f'"{x}"' for x in v) + "]"
        lines.append(f"{k} = {v}")
    lines.append("")


def chain(cases: list[str], var: str, default: str = "0.0") -> str:
    """A formula that is the k-th case where `var` is k (from 1), else `default`."""
    out = default
    for k in range(len(cases), 0, -1):
        out = f"select({var} == {k}, {cases[k - 1]}, {out})"
    return out


def by_member(cases: list[str], dim: str) -> str:
    """A formula over `dim` that is the i-th case at the i-th member."""
    out = cases[-1]
    for i in range(len(cases) - 2, -1, -1):
        out = f"select(coord({dim}) == {i}, {cases[i]}, {out})"
    return out


def other_questions(out_dir: Path) -> list[tuple[str, str, int | None, bool]]:
    """Every question the game has before a deck's own: (name, start, again_after, whether it waits for
    room), the scandals and the party's challenge first (they answer what has already happened, so
    they never wait), then the model's own in their order (each opens only while `<name>_room`)."""
    found = []
    for path, room in [(out_dir / "scandals.toml", False), (out_dir / "party" / "party.toml", False),
                       (out_dir / "dilemmas.toml", True)]:
        for name, d in tomllib.loads(path.read_text(encoding="utf-8")).get("dilemma", {}).items():
            if room and f"{name}_room" not in d["start"]:
                raise SystemExit(f"{path}: the question {name} does not wait for room ({name}_room)")
            found.append((name, d["start"], d.get("again_after"), room))
    return found


def watch_others(var, out_dir: Path) -> tuple[list[str], list[tuple[str, str]]]:
    """Writes with `var` whether each question the game has before a deck's own opens next month. Returns
    those variables, and for each question that waits for room, those put before it as a sum."""
    terms, rooms = [], []
    for name, start, again, room in other_questions(out_dir):
        guard = f"{name}_choice == 0" if again is None else f"({name}_choice == 0 or {name}_age + 1 >= {again})"
        var(f"events_opens_{name}", "int", f"select(select({name}_open, {name} == 0, ({start}) and {guard}), 1, 0)",
            doc="Whether this question is put next month (1) or not (0)")
        if room:
            rooms.append((name, " + ".join(terms) or "0"))
        terms.append(f"events_opens_{name}")
    return terms, rooms


def dilemma_head(n: str, q: dict, again: int | None) -> list[str]:
    """The first lines of the question `q` as the dilemma `n`; `again` None for one put once."""
    return [f"[dilemma.{n}]", f'label = "{q["label"]}"', f'doc = "{q["doc"]}"', f'start = "{n}_starts"',
            *([f"again_after = {again}"] if again is not None else []), ""]


def dilemma_option(n: str, o: dict, effect: dict[str, str]) -> list[str]:
    """An answer of the dilemma `n` and what it does, with {age} the months since; the caller ends it."""
    lines = [f"[[dilemma.{n}.option]]", f'name = "{o["name"]}"', f'label = "{o["label"]}"', f'doc = "{o["doc"]}"']
    if o["months"]:
        lines.append(f"months = {o['months']}")
    if effect:
        parts = [f'{target} = "{formula}"'.replace("{age}", f"{n}_age") for target, formula in effect.items()]
        lines.append("effect = { " + ", ".join(parts) + " }")
    return lines


def write_mod(folder: Path, name: str, texts: tuple[str, str]) -> None:
    """A mod's two files: mod.toml and `name`.toml."""
    folder.mkdir(parents=True, exist_ok=True)
    for file, text in zip(("mod.toml", f"{name}.toml"), texts):
        (folder / file).write_text(text, encoding="utf-8", newline="\n")


def run(write, name: str, model: str, about: str) -> None:
    """A generator run by itself: writes the mod `name` into a model's folder."""
    parser = argparse.ArgumentParser(description=about.split("\n")[0])
    parser.add_argument("--out", type=Path, default=ROOT / "models" / model)
    out = parser.parse_args().out
    write_mod(out / name, name, write(out))
