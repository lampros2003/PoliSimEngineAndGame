"""Throws broken files at the game and says what it did with each.

The game reads files a player or a modder can get wrong: a saved game, an engine save, a
model's TOML and its data, a scenario, a mod, a language file. This script copies the
models it needs into a temporary folder, makes broken copies of their files (each from a
recipe: the kind of damage, the place, the seed), runs the command-line runner on each and
sorts what happened:

  refused    the runner stopped with exit 1 or 2 and said why (the expected end of a
             file that is broken)
  ran        it ran (exit 0); right for damage the game may take (a value changed to
             another usable value), wrong for a file it must refuse
  PANIC      a panic or a signal (an abort for want of memory among them)
  HANG       it ran past the time limit
  ACCEPTED   exit 0 on a file it must refuse (a misspelt key ignored, a newer save read)
  WRONG      a damaged save loaded without a word and the game went on differently from the
             good save

The runner is `polisim run` (an engine save with `--resume`) and `polisim game` (a game as
the client plays it: a saved game, the mods, the language). What only the client reads (a
scenario's `[play]`, the map, the settings file) is not run here: see the S29 report.

    python3 tools/break_files.py                  # every case, seed 29
    python3 tools/break_files.py --quick          # the few hundred cases tests/test_break_files.py runs
    python3 tools/break_files.py --seed 7 --only save --keep /tmp/broken

`--keep DIR` keeps the files of every case that did not end well, one folder per case, with
the command in `command.txt`. Standard library only; the runner must be built first
(`cargo build --release`).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXE = ROOT / "target" / "release" / ("polisim.exe" if sys.platform == "win32" else "polisim")
SEED = 29
LIMIT = 30.0  # seconds a case may take
PNG = bytes.fromhex("89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d4944415478da63f8ffff3f0005fe02fea7d6a4f50000000049454e44ae426082")

# ----------------------------------------------------------------------------- TOML out


def _key(k: str) -> str:
    return k if re.fullmatch(r"[A-Za-z0-9_-]+", k) else json.dumps(k, ensure_ascii=False)


def _value(v) -> str:
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        if math.isnan(v):
            return "nan"
        if math.isinf(v):
            return "inf" if v > 0 else "-inf"
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        return "[" + ", ".join(_value(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ", ".join(f"{_key(k)} = {_value(x)}" for k, x in v.items()) + "}"
    return str(v)  # a date or time


def dumps(doc: dict) -> str:
    """A TOML document: top-level values, then one `[section]` per table, its values inline."""
    lines = [f"{_key(k)} = {_value(v)}" for k, v in doc.items() if not isinstance(v, dict)]
    for name, table in doc.items():
        if isinstance(table, dict):
            lines.append(f"\n[{_key(name)}]")
            lines += [f"{_key(k)} = {_value(v)}" for k, v in table.items()]
    return "\n".join(lines) + "\n"


# ----------------------------------------------------------------------------- the cases


@dataclass
class Case:
    """One broken file and the command that reads it."""

    recipe: str  # kind of damage, file, place, seed: enough to make it again
    tree: str  # the model copied: toy, valmora, uk
    writes: dict  # path in the tree -> bytes (or None: remove the file)
    command: list  # the runner's arguments, paths relative to the tree
    must_refuse: bool  # exit 0 is wrong
    compare: str = ""  # "save": when it loads, it must play on as the good save does
    file: str = ""  # the damaged file's name, which a refusal should give
    extra: list = field(default_factory=list)  # files written outside the tree: (path, bytes)


TREES = {
    "toy": ["models/toy"],
    "valmora": ["models/valmora", "mods/dock_strike", "mods/year_on_year"],
    "uk": ["models/uk", "mods/dog_licence"],
}

# The scenario each tree is run from, and the months a case runs.
SCENARIO = {
    "toy": "models/toy/scenarios/baseline.toml",
    "valmora": "models/valmora/scenarios/dock_strike.toml",
    "uk": "models/uk/scenarios/2025.toml",
}


def game(tree: str, *more: str, scenario: str = "") -> list:
    return ["game", scenario or SCENARIO[tree], "--steps", "1", *more]


def read(path: str) -> bytes:
    return (ROOT / path).read_bytes()


def toml_of(path: str) -> dict:
    return tomllib.loads(read(path).decode("utf-8"))


def walk(doc, prefix=()):
    """Every (path, value) in a parsed TOML document, tables included."""
    if isinstance(doc, dict):
        for k, v in doc.items():
            yield prefix + (k,), v
            yield from walk(v, prefix + (k,))
    elif isinstance(doc, list):
        for i, v in enumerate(doc):
            if isinstance(v, (dict, list)):
                yield prefix + (i,), v
                yield from walk(v, prefix + (i,))


def get(doc, path):
    for p in path:
        doc = doc[p]
    return doc


def edited(doc: dict, path: tuple, how) -> dict:
    """A deep copy of `doc` with the entry at `path` changed by `how(parent, key)`."""
    # json turns inf and nan into Infinity and NaN, which it reads back; dates become text,
    # which no model file the cases edit holds.
    copy = json.loads(json.dumps(doc, default=str))
    parent = get(copy, path[:-1])
    how(parent, path[-1])
    return copy


def misspelt(key: str, rng: random.Random) -> str:
    if len(key) > 3:
        i = rng.randrange(len(key) - 1)
        swapped = key[:i] + key[i + 1] + key[i] + key[i + 2 :]
        if swapped != key:
            return swapped
    return key + "x"


WRONG_KINDS = {
    "text for a number": "12",
    "a table for a list": {"a": 1},
    "a list for a text": ["a"],
    "a negative count": -3,
    "NaN": float("nan"),
    "an enormous number": 1e308,
    "an empty text": "",
    "true for a number": True,
    "a huge whole number": 9223372036854775807,
}


def toml_cases(tree: str, path: str, rng: random.Random, count: int, must: bool, command: list, tag: str) -> list:
    """Structural damage to one TOML file: keys removed, misspelt, given values of the
    wrong kind, names pointing at nothing, and the file cut short or not TOML at all."""
    text = read(path)
    doc = toml_of(path)
    name = Path(path).name
    out = []

    def case(kind, data, must_refuse=must, where=""):
        recipe = f"{tag}: {kind}" + (f" at {where}" if where else "") + f" in {path}"
        out.append(Case(recipe, tree, {path: data}, command, must_refuse, file=name))

    case("empty file", b"")
    case("a PNG named .toml", PNG)
    for n in sorted({len(text) // 7, len(text) // 3, len(text) // 2, len(text) - 2, 1, 17}):
        case(f"cut short at {n} bytes", text[:n], must_refuse=False, where=f"byte {n}")
    for _ in range(2):
        at = rng.randrange(len(text))
        flipped = bytearray(text)
        flipped[at] ^= 1 << rng.randrange(8)
        case("one bit turned", bytes(flipped), must_refuse=False, where=f"byte {at}")
    case("not UTF-8", text[:40] + b"\xff\xfe" + text[40:])

    entries = [(p, v) for p, v in walk(doc) if isinstance(p[-1], str) and len(p) >= 2]
    rng.shuffle(entries)
    for p, v in entries[:count]:
        where = ".".join(str(x) for x in p)
        case("a key removed", dumps(edited(doc, p, lambda t, k: t.pop(k))).encode(), must_refuse=False, where=where)
        wrong = misspelt(p[-1], rng)

        def rename(t, k, wrong=wrong):
            t[wrong] = t.pop(k)

        case(f"a key misspelt ({wrong})", dumps(edited(doc, p, rename)).encode(), where=where)
        label, value = rng.choice(list(WRONG_KINDS.items()))

        def retype(t, k, value=value):
            t[k] = value

        case(f"a value of the wrong kind ({label})", dumps(edited(doc, p, retype)).encode(), must_refuse=False, where=where)
        if isinstance(v, str) and re.fullmatch(r"[a-z_][a-z0-9_.]*", v):

            def dangle(t, k):
                t[k] = "nothing_of_that_name"

            case("a name that points at nothing", dumps(edited(doc, p, dangle)).encode(), where=where)
    # The file as this script writes it, unchanged: it must load and run as the original.
    case("rewritten unchanged", dumps(doc).encode(), must_refuse=False)
    return out


# ------------------------------------------------------------------- saves: structure


def engine_save_fields(data: bytes, start: int = 0) -> list:
    """(offset, size, what) of every count and length in an engine save (save.rs)."""
    fields = []
    pos = start + 8

    def u(n):
        nonlocal pos
        v = int.from_bytes(data[pos : pos + n], "little")
        pos += n
        return v

    def name(what):
        nonlocal pos
        fields.append((pos, 2, what))
        n = u(2)
        pos += n

    fields.append((pos, 4, "format"))
    u(4)
    name("engine version length")
    pos += 32 + 8
    fields.append((pos, 8, "steps completed"))
    pos += 8 + 32
    fields.append((pos, 4, "parameter count"))
    for i in range(u(4)):
        name(f"parameter {i} name length")
        tag = u(1)
        if tag <= 1:
            pos += 8
        elif tag == 2:
            pos += 1
        else:
            fields.append((pos, 8, f"parameter {i} count"))
            n = u(8)
            pos += n * (1 if tag == 5 else 8)
    fields.append((pos, 4, "value count"))
    values = u(4)
    for i in range(values):
        name(f"value {i} name length")
        tag = u(1)
        u(1)
        fields.append((pos, 8, f"value {i} count"))
        n = u(8)
        pos += n * (1 if tag == 2 else 8)
    fields.append((pos, 4, "dimension count"))
    for i in range(u(4)):
        name(f"dimension {i} name length")
        fields.append((pos, 4, f"dimension {i} member count"))
        for j in range(u(4)):
            name(f"dimension {i} member {j} length")
    fields.append((pos, 4, "entity count"))
    for i in range(u(4)):
        name(f"entity {i} name length")
        pos += 32
    for i in range(values):
        pos += 1
        fields.append((pos, 4, f"value {i} entity"))
        pos += 4
        fields.append((pos, 1, f"value {i} dimension count"))
        n = u(1)
        pos += 4 * n
    return fields


def session_fields(data: bytes) -> list:
    """(offset, size, what) of every count and length in a saved game (session.rs, version 7
    to 10), and those of the engine saves inside it."""
    fields = [(8, 4, "version")]
    pos = 12
    version = int.from_bytes(data[8:12], "little")

    def u(n):
        nonlocal pos
        v = int.from_bytes(data[pos : pos + n], "little")
        pos += n
        return v

    def text(what):
        nonlocal pos
        fields.append((pos, 2, what))
        n = u(2)
        pos += n

    def val():
        nonlocal pos
        tag = u(1)
        if tag == 3:
            text("a text value's length")
        else:
            pos += 1 if tag == 2 else 8

    fields.append((pos, 4, "mod count"))
    for i in range(u(4)):
        text(f"mod {i} folder length")
    fields.append((pos, 8, "engine save length"))
    n = u(8)
    fields += engine_save_fields(data, pos)
    pos += n

    def month_before():
        nonlocal pos
        fields.append((pos, 1, "month before flag"))
        if u(1) == 1:
            fields.append((pos, 8, "month before length"))
            n = u(8)
            fields.extend(engine_save_fields(data, pos))
            pos += n

    if version >= 10:
        month_before()
    fields.append((pos, 4, "command count"))
    for i in range(u(4)):
        pos += 8
        text(f"command {i} lever length")
        val()
    fields.append((pos, 4, "change count"))
    for i in range(u(4)):
        pos += 8
        text(f"change {i} lever length")
        val()
        pos += 1 + 16 + 1 + 8
    fields.append((pos, 4, "history name count"))
    names = u(4)
    for i in range(names):
        text(f"history name {i} length")
    fields.append((pos, 4, "history step count"))
    steps = u(4)
    pos += steps * 40 + names * steps * 8
    for which in ("latest", "previous"):
        fields.append((pos, 4, f"{which} count"))
        for i in range(u(4)):
            text(f"{which} {i} name length")
            val()
    for which in ("latest cells", "previous cells"):
        fields.append((pos, 4, f"{which} count"))
        for i in range(u(4)):
            text(f"{which} {i} name length")
            fields.append((pos, 8, f"{which} {i} length"))
            n = u(8)
            pos += 8 * n
    fields.append((pos, 1, "effects flag"))
    if u(1) == 1:
        return fields  # the effects table is not walked; none of the saves made here has one
    if version < 10:
        month_before()
    fields.append((pos, 1, "election flag"))
    if version >= 8 and u(1) == 1:
        pass
    return fields


def as_version_7(data: bytes) -> bytes:
    """A saved game of version 10 as version 7 wrote it: the run a month before stands after the
    effects table, and there is no checksum."""
    at = {what: offset for offset, _, what in session_fields(data)}
    start, end, election = at["month before flag"], at["command count"], at["election flag"]
    return data[:8] + (7).to_bytes(4, "little") + data[12:start] + data[end:election] + data[start:end] + data[election:-32]


def sealed(data: bytes) -> bytes:
    """A saved game of version 8 with its checksum made right again after damage, so that the
    damage reaches the reader's own checks."""
    versioned = {b"PSIMSESS": 8, b"PSIMSAVE": 2}
    if len(data) >= 44 and data[:8] in versioned and int.from_bytes(data[8:12], "little") >= versioned[data[:8]]:
        return data[:-32] + hashlib.sha256(data[:-32]).digest()
    return data


def save_cases(tree: str, path: str, data: bytes, kind: str, rng: random.Random, count: int, command) -> list:
    """Damage to a save: cut short, a bit turned, a count or length made huge, a newer version,
    empty, not a save. `command(file)` is the runner's arguments that load `file`."""
    out = []
    session = data[:8] == b"PSIMSESS"
    fields = session_fields(data) if session else engine_save_fields(data)
    version_at = 8
    name = Path(path).name

    def case(what, broken, where="", seal=False):
        # A damaged file whose checksum is made right again is a forged one: it may load (as a
        # game saved with other model files, say), but it must not panic, hang or allocate
        # without bound.
        must, compare = True, "save"
        if seal:
            broken = sealed(broken)
            what += ", checksum made right"
            must, compare = False, ""
        recipe = f"{kind}: {what}" + (f" at {where}" if where else "") + f" (of {len(data)} bytes)"
        out.append(Case(recipe, tree, {}, command(path), must, compare=compare, file=name, extra=[(path, broken)]))

    case("empty file", b"")
    case("a PNG named as a save", PNG)
    case("another kind of save", (b"PSIMSAVE" if session else b"PSIMSESS") + data[8:])
    newer = bytearray(data)
    current = int.from_bytes(data[version_at : version_at + 4], "little")
    newer[version_at : version_at + 4] = (current + 1).to_bytes(4, "little")
    case(f"made by a newer version ({current + 1})", bytes(newer))
    case(f"made by a newer version ({current + 1})", bytes(newer), seal=True)
    lengths = sorted({1, 7, 8, 11, 12, 13, 20, 64, len(data) - 1, len(data) - 31, len(data) - 32, len(data) - 33}
                     | {rng.randrange(len(data)) for _ in range(count)})
    for n in lengths:
        if 0 < n < len(data):
            case("cut short", data[:n], where=f"byte {n}")
    for at in sorted({rng.randrange(min(64, len(data))) for _ in range(3)} | {rng.randrange(len(data)) for _ in range(count)}):
        flipped = bytearray(data)
        flipped[at] ^= 1 << rng.randrange(8)
        case("one bit turned", bytes(flipped), where=f"byte {at}")
        case("one bit turned", bytes(flipped), where=f"byte {at}", seal=True)
    picked = fields if len(fields) <= count * 3 else rng.sample(fields, count * 3)
    for offset, size, what in sorted(picked):
        for huge in ([2**size * 8 - 1, 2 ** (size * 8 - 1)] if size > 1 else [255]):
            big = bytearray(data)
            big[offset : offset + size] = (huge % 2 ** (size * 8)).to_bytes(size, "little")
            case(f"{what} made huge ({huge})", bytes(big), where=f"byte {offset}", seal=True)
    case("one byte too many", data + b"\0")
    return out


# --------------------------------------------------------------- the other kinds of file


def scenario_cases(rng: random.Random) -> list:
    """A scenario's `[scenario]`, mods and `from`, and paths that leave the tree."""
    out = []
    uk = "models/uk/scenarios/2025.toml"
    hung = "models/uk/scenarios/hung_parliament.toml"
    doc = toml_of(hung)

    def case(what, path, data, must=True, command=None, tree="uk", extra=()):
        out.append(
            Case(
                f"scenario: {what} in {path}",
                tree,
                {path: data} if data is not None else {},
                command or game(tree, scenario=path),
                must,
                file=Path(path).name,
                extra=list(extra),
            )
        )

    def with_(changes):
        d = json.loads(json.dumps(doc))
        for (section, key), value in changes.items():
            if value is None:
                d[section].pop(key, None)
            else:
                d.setdefault(section, {})[key] = value
        return dumps(d).encode()

    def set_(section, key, value):
        return with_({(section, key): value})

    case("[play] from names the scenario itself", hung, set_("play", "from", "hung_parliament.toml"))
    case("[play] from a file that is not there", hung, set_("play", "from", "nowhere.toml"))
    case("[play] from a path out of the folder", hung, set_("play", "from", "../../../../../../etc/passwd"))
    case("[play] from an absolute path", hung, set_("play", "from", "/etc/passwd"))
    case("[play] from a number", hung, set_("play", "from", 3))
    case("[play] from an empty text", hung, set_("play", "from", ""))
    two = "models/uk/scenarios/loop_a.toml"
    out.append(Case(f"scenario: [play] from a loop of two files in {hung}", "uk",
                    {hung: set_("play", "from", "loop_a.toml"), two: dumps({**doc, "play": {"from": "hung_parliament.toml"}}).encode()},
                    game("uk", scenario=hung), True, file="hung_parliament.toml"))
    case("[play] from a PNG", hung, set_("play", "from", "picture.toml"),
         extra=[("models/uk/scenarios/picture.toml", PNG)])
    case("[scenario] model out of the tree", hung, set_("scenario", "model", "../../../../../../etc"))
    case("[scenario] model an absolute path", hung, set_("scenario", "model", "/etc"))
    case("[scenario] model a file that is not there", hung, set_("scenario", "model", "../nowhere"))
    case("[scenario] model a number", hung, set_("scenario", "model", 7))
    case("[scenario] mods a folder that is not there", hung, set_("scenario", "mods", ["../../../mods/nowhere"]))
    case("[scenario] mods the scenario's own folder", hung, set_("scenario", "mods", ["."]))
    case("[scenario] mods a text, not a list", hung, set_("scenario", "mods", "../../../mods/dog_licence"))
    case("[scenario] mods a mod twice", hung, set_("scenario", "mods", ["../../../mods/dog_licence", "../../../mods/dog_licence"]))
    case("[scenario] mods out of the tree", hung, set_("scenario", "mods", ["/etc"]))
    case("[scenario] steps negative", hung, set_("scenario", "steps", -5), command=["run", hung, "--out", "out.csv"])
    case("[scenario] steps a text", hung, set_("scenario", "steps", "3"))
    case("[scenario] seed a real number", hung, set_("scenario", "seed", 2.5))
    case("[scenario] preset that is not there", hung, set_("scenario", "preset", "nothing_of_that_name"))
    case("[scenario] preset a number", hung, set_("scenario", "preset", 4))
    case("[scenario] removed", hung, dumps({k: v for k, v in doc.items() if k != "scenario"}).encode())
    case("[scenario] a key misspelt (seeds)", hung, with_({("scenario", "seed"): None, ("scenario", "seeds"): 2025}))
    case("[scenario] an unknown key (step)", hung, set_("scenario", "step", 3))
    case("[params] a name that points at nothing", hung, set_("params", "nothing_of_that_name", 1.0))
    # A number in quotes is read as the number, as a cell of a data file is: taken, not wrong.
    case("[params] a text for a number", hung, set_("params", "parliament_months", "7"), must=False)
    case("[params] NaN", hung, set_("params", "vote_tenure_effect", float("nan")))
    case("[params] a negative count", hung, set_("params", "parliament_months", -7), must=False)
    case("[levers] a name that points at nothing", hung, set_("levers", "nothing_of_that_name", 1.0))
    case("[levers] a text for a number", hung, set_("levers", "basic_rate", "0.2"), must=False)
    case("[levers] a word for a number", hung, set_("levers", "basic_rate", "high"))
    case("[levers] NaN", hung, set_("levers", "basic_rate", float("nan")))
    case("[levers] an enormous number", hung, set_("levers", "basic_rate", 1e308), must=False)
    commands = dict(doc)
    commands["command"] = [{"step": 1, "set": {"nothing_of_that_name": 1.0}}]
    case("[[command]] a lever that is not there", hung, dumps(commands).encode())
    commands["command"] = [{"step": "one", "set": {"basic_rate": 0.21}}]
    case("[[command]] step a text", hung, dumps(commands).encode())
    commands["command"] = [{"step": 1, "set": {"basic_rate": "high"}}]
    case("[[command]] a text for a number", hung, dumps(commands).encode())
    commands["command"] = [{"step": 1, "set": {"basic_rate": float("nan")}}]
    case("[[command]] NaN", hung, dumps(commands).encode())
    commands["command"] = [{"step": 1, "set": [0.21]}]
    case("[[command]] set a list", hung, dumps(commands).encode())
    case("empty file", hung, b"")
    case("a PNG named .toml", hung, PNG)
    case("cut short", hung, read(hung)[: len(read(hung)) // 2], must=False)
    case("the scenario is not there", "models/uk/scenarios/nowhere.toml", None)
    case("not TOML", uk, b"[scenario\nmodel = ..\n")
    return out


def mod_cases(rng: random.Random) -> list:
    """A mod's mod.toml and its files: chosen by the player (`--mod`), as the start screen does."""
    out = []
    manifest = "mods/dog_licence/mod.toml"
    doc = toml_of(manifest)
    uk = SCENARIO["uk"]

    def case(what, writes, must=True, mods=("mods/dog_licence",), file="mod.toml"):
        command = ["game", uk, "--steps", "1"] + [x for m in mods for x in ("--mod", m)]
        out.append(Case(f"mod: {what}", "uk", writes, command, must, file=file))

    def head(**changes):
        d = json.loads(json.dumps(doc))
        for k, v in changes.items():
            if v is None:
                d["mod"].pop(k, None)
            else:
                d["mod"][k] = v
        return {manifest: dumps(d).encode()}

    case("files out of the mod's folder", head(files=["../../../../../../../etc/passwd"]))
    case("files an absolute path", head(files=["/etc/passwd"]))
    case("files another model's file", head(files=["../../models/uk/economy.toml"]))
    case("files a file that is not there", head(files=["nowhere.toml"]), file="nowhere.toml")
    case("files a text, not a list", head(files="dog_licence.toml"))
    case("files the mod.toml itself", head(files=["mod.toml"]))
    case("files one file twice", head(files=["dog_licence.toml", "dog_licence.toml"]), file="dog_licence.toml")
    case("files a PNG", {**head(files=["picture.toml"]), "mods/dog_licence/picture.toml": PNG}, file="picture.toml")
    case("id removed", head(id=None))
    case("id empty", head(id=""))
    case("id a path", head(id="../dog"))
    case("id a number", head(id=5))
    case("model another country", head(model="valmora"))
    case("model a number", head(model=5))
    case("a key misspelt (fiels)", head(files=None, fiels=["dog_licence.toml"]))
    case("[mod] removed", {manifest: b"id = \"dog_licence\"\n"})
    case("mod.toml empty", {manifest: b""})
    case("mod.toml a PNG", {manifest: PNG})
    case("mod.toml not there", {manifest: None})
    case("the mod chosen twice", {}, mods=("mods/dog_licence", "mods/dog_licence"))
    case("the mod folder not there", {}, mods=("mods/nowhere",))
    case("the mod folder a file", {}, mods=("mods/dog_licence/mod.toml",))
    case("the model's own folder as a mod", {}, mods=("models/uk",))
    body = "mods/dog_licence/dog_licence.toml"
    out += [
        Case(c.recipe.replace("model file", "mod file"), "uk", c.writes, ["game", uk, "--steps", "1", "--mod", "mods/dog_licence"],
             c.must_refuse, file=c.file)
        for c in toml_cases("uk", body, rng, 6, False, [], "mod file")
    ]
    # Elements a mod may not add, and names it may not take.
    text = read(body).decode()
    case("an element without the mod's prefix", {body: (text + "\n[param.licence_x]\ntype = \"real\"\nunit = \"1\"\nvalue = 1.0\n").encode()},
         file="dog_licence.toml")
    case("a patch of an element that is not there", {body: (text + "\n[patch.var.nothing_of_that_name]\nexpr = \"{base}\"\n").encode()},
         file="dog_licence.toml")
    case("a patch of a kind it cannot patch", {body: (text + "\n[patch.entity.household]\ndata = \"x.csv\"\n").encode()},
         file="dog_licence.toml")
    case("an element declared twice across mods", {}, mods=("mods/dog_licence", "mods/dog_licence"))
    return out


def text_cases(rng: random.Random) -> list:
    """A language file (`text/fr.toml`) of Valmora and of a mod, through `polisim text` and a game in French."""
    out = []
    scenario = SCENARIO["valmora"]
    for path in ["models/valmora/text/fr.toml", "mods/dock_strike/text/fr.toml"]:
        for c in toml_cases("valmora", path, rng, 5, False, [], "language file"):
            c.command = game("valmora", "--language", "fr")
            out.append(c)
            out.append(Case(c.recipe + " (polisim text)", "valmora", c.writes, ["text", scenario, "fr"], False, file=c.file))
    for code in ["../../../../../../etc/passwd", "/etc/passwd", "fr/../fr", "de"]:
        out.append(Case(f"language: the code {code!r}", "valmora", {}, game("valmora", "--language", code), True, file=""))
    return out


def data_cases(rng: random.Random) -> list:
    """The households' CSV: cut short, a cell of the wrong kind, a duplicate id."""
    out = []
    path = "models/toy/data/households.csv"
    text = read(path).decode()
    lines = text.splitlines()

    def case(what, data, must=True):
        out.append(Case(f"data: {what} in {path}", "toy", {path: data.encode() if isinstance(data, str) else data},
                        game("toy"), must, file="households.csv"))

    case("empty file", "")
    case("only the header", lines[0] + "\n")
    case("a PNG named .csv", PNG)
    case("cut short in a row", text[: len(text) // 2], must=False)
    case("a row with a field too few", "\n".join(lines[:3] + [lines[3].rsplit(",", 1)[0]] + lines[4:]) + "\n")
    case("a duplicate id", "\n".join(lines + [lines[1]]) + "\n")
    case("a negative weight", "\n".join(lines[:1] + [re.sub(r"^(\d+),(\d+)", r"\1,-\2", lines[1])] + lines[2:]) + "\n")
    case("a text for a weight", "\n".join(lines[:1] + [re.sub(r"^(\d+),(\d+)", r"\1,many", lines[1])] + lines[2:]) + "\n")
    case("NaN for a wage", "\n".join(lines[:1] + [re.sub(r"^(\d+),(\d+),([^,]+)", r"\1,\2,nan", lines[1])] + lines[2:]) + "\n")
    case("an enormous wage", "\n".join(lines[:1] + [re.sub(r"^(\d+),(\d+),([^,]+)", r"\1,\2,1e300", lines[1])] + lines[2:]) + "\n")
    case("an id column misspelt", lines[0].replace("id,", "idd,", 1) + "\n" + "\n".join(lines[1:]) + "\n")
    case("not UTF-8", text[:30].encode() + b"\xff" + text[30:].encode())
    model = "models/toy/model.toml"
    m = read(model).decode()
    for what, value in [("out of the tree", "../../../../../../etc/passwd"), ("an absolute path", "/etc/passwd"),
                        ("a file that is not there", "data/nowhere.csv")]:
        out.append(Case(f"data: entity data {what} in {model}", "toy", {model: m.replace('data = "data/households.csv"', f'data = "{value}"').encode()},
                        game("toy"), True, file="model.toml"))
    for what, value in [("out of the tree", '"../../../../../../etc/passwd"'), ("an absolute path", '"/etc/hostname"'),
                        ("the manifest itself", '"model.toml"'), ("a file twice", '"economy.toml", "economy.toml"')]:
        out.append(Case(f"model: files {what} in {model}", "toy", {model: m.replace('files = ["economy.toml"]', f"files = [{value}]").encode()},
                        game("toy"), True, file="model.toml"))
    out.append(Case(f"model: format a newer one (2) in {model}", "toy", {model: m.replace("format = 0", "format = 2").encode()},
                    game("toy"), True, file="model.toml"))
    return out


def all_cases(seed: int, quick: bool, only: str = "") -> list:
    rng = random.Random(seed)
    n = 3 if quick else 8
    cases: list = []
    kinds = {
        "save": lambda: [],  # made after the good saves exist (see run_all)
        "model": lambda: [
            Case(c.recipe.replace("model file", "model file"), "toy", c.writes, game("toy"), c.must_refuse, file=c.file)
            for path in ["models/toy/model.toml", "models/toy/economy.toml"]
            for c in toml_cases("toy", path, rng, n, False, [], "model file")
        ]
        + [
            Case(c.recipe, "uk", c.writes, game("uk"), c.must_refuse, file=c.file)
            for path in (["models/uk/politics.toml"] if quick else ["models/uk/politics.toml", "models/uk/policies.toml", "models/uk/dilemmas.toml"])
            for c in toml_cases("uk", path, rng, 2 if quick else 6, False, [], "model file")
        ],
        "scenario": lambda: scenario_cases(rng),
        "mod": lambda: mod_cases(rng),
        "text": lambda: text_cases(rng),
        "data": lambda: data_cases(rng),
    }
    for kind, make in kinds.items():
        if not only or only == kind:
            cases += make()
    return cases


# ----------------------------------------------------------------------------- running


@dataclass
class Outcome:
    case: Case
    verdict: str  # refused, ran, PANIC, HANG, ACCEPTED, WRONG
    code: int | None
    message: str
    names_file: bool


MEMORY = 2 << 30  # bytes of address space a case may take: more is an allocation the file asked for


def _bound(pid: int) -> None:
    """Limits a started process's memory. This replaces `preexec_fn`, which is not
    safe to use from threads (the cases run in a thread pool) and makes every start slower.
    Only where `resource.prlimit` exists (Linux)."""
    try:
        import resource

        resource.prlimit(pid, resource.RLIMIT_AS, (MEMORY, MEMORY))
    except (ImportError, AttributeError, ValueError, OSError):
        pass


def runner(args: list, cwd: Path, limit: float = LIMIT) -> tuple:
    process = subprocess.Popen([str(EXE), *args], cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    _bound(process.pid)
    try:
        out, err = process.communicate(timeout=limit)
    except subprocess.TimeoutExpired:
        process.kill()
        process.communicate()
        return None, "", ""
    return process.returncode, out.decode("utf-8", "replace"), err.decode("utf-8", "replace")


class Workshop:
    """A folder with one pristine copy of each tree; each case gets a copy of its tree made
    of hard links to it, with its broken files written in place of the links."""

    def __init__(self, base: Path):
        self.base = base
        self.pristine = base / "pristine"
        for paths in TREES.values():
            for p in paths:
                if not (self.pristine / p).exists():
                    shutil.copytree(ROOT / p, self.pristine / p, ignore=shutil.ignore_patterns("golden", "hindcast", "*.md"))
        self.count = 0
        self.good: dict = {}

    def tree(self, case: Case, index: int) -> Path:
        where = self.base / f"case{index}"
        if where.exists():
            shutil.rmtree(where)
        for p in TREES[case.tree]:
            try:
                shutil.copytree(self.pristine / p, where / p, copy_function=os.link)
            except OSError:
                shutil.copytree(self.pristine / p, where / p)
        for p, data in list(case.writes.items()) + list(case.extra):
            target = where / p
            if target.exists():
                target.unlink()
            if data is not None:
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(data)
        return where


def judge(case: Case, code, out: str, err: str, good: str | None) -> str:
    if code is None:
        return "HANG"
    if code < 0 or code > 2 or "panicked" in err or "RUST_BACKTRACE" in err:
        return "PANIC"
    if code == 0:
        if case.compare == "save" and good is not None:
            return "WRONG" if out != good else "ran"
        return "ACCEPTED" if case.must_refuse else "ran"
    return "refused"


def run_all(seed: int = SEED, quick: bool = False, only: str = "", jobs: int = 2, keep: Path | None = None,
            limit: float = LIMIT, log=print) -> list:
    if not EXE.exists():
        raise SystemExit(f"build the runner first: cargo build --release ({EXE} is missing)")
    with tempfile.TemporaryDirectory(prefix="polisim_broken_") as base:
        shop = Workshop(Path(base))
        cases = all_cases(seed, quick, only)
        good_outputs: dict = {}
        if not only or only == "save":
            cases += make_save_cases(shop, seed, quick, good_outputs)
        log(f"{len(cases)} broken files, seed {seed}")

        def one(item):
            index, case = item
            where = shop.tree(case, index)
            code, out, err = runner(case.command, where, limit)
            resaved = where / "resaved.sav"
            if resaved.exists():
                out += resaved.read_bytes().hex()
            good = good_outputs.get(tuple(case.command))
            verdict = judge(case, code, out, err, good)
            message = " / ".join(line.strip() for line in err.strip().splitlines() if line.strip()) if code else ""
            names = bool(case.file) and case.file in message
            if keep and verdict not in ("refused", "ran"):
                kept = keep / f"case{index}"
                shutil.copytree(where, kept, dirs_exist_ok=True)
                (kept / "command.txt").write_text(" ".join(case.command) + "\n" + case.recipe + "\n" + err, encoding="utf-8")
            shutil.rmtree(where, ignore_errors=True)
            return Outcome(case, verdict, code, message, names)

        with ThreadPoolExecutor(max_workers=jobs) as pool:
            outcomes = list(pool.map(one, enumerate(cases)))
    return outcomes


def make_save_cases(shop: Workshop, seed: int, quick: bool, good_outputs: dict) -> list:
    """Makes the good saves with the runner, then the broken ones from them."""
    rng = random.Random(seed * 7919)
    n = 6 if quick else 24
    work = shop.base / "saves"
    work.mkdir(exist_ok=True)
    for p in TREES["toy"] + TREES["valmora"]:
        shutil.copytree(shop.pristine / p, work / p, dirs_exist_ok=True)
    cases = []
    made = [
        ("engine save", "toy", "toy.psav", ["run", SCENARIO["toy"], "--steps", "3", "--out", "out.csv", "--save", "toy.psav"],
         lambda f: ["run", SCENARIO["toy"], "--resume", f, "--steps", "1"]),
        ("saved game", "toy", "toy.sav", ["game", SCENARIO["toy"], "--steps", "3", "--save", "toy.sav"],
         lambda f: ["game", SCENARIO["toy"], "--load", f, "--save", "resaved.sav"]),
        ("saved game with a mod chosen", "valmora", "valmora.sav",
         ["game", "models/valmora/scenarios/term.toml", "--mod", "mods/year_on_year", "--steps", "2", "--save", "valmora.sav"],
         lambda f: ["game", "models/valmora/scenarios/term.toml", "--load", f, "--save", "resaved.sav"]),
    ]
    for kind, tree, file, make, load in made:
        code, _, err = runner(make, work)
        if code != 0:
            raise SystemExit(f"cannot make the good {kind}: {err}")
        data = (work / file).read_bytes()
        # What loading the good save prints: the loaded game must print the same.
        (shop.pristine / file).write_bytes(data)
        code, good, err = runner(load(file), shop.pristine if tree == "toy" else shop.pristine)
        if code != 0:
            raise SystemExit(f"the good {kind} does not load: {err}")
        resaved = shop.pristine / "resaved.sav"
        good_outputs[tuple(load(file))] = good + (resaved.read_bytes().hex() if resaved.exists() else "")
        resaved.unlink(missing_ok=True)
        # A saved game with a mod chosen names the mod's folder as it was given: a relative path
        # from where the game ran, which is the case's own tree too.
        cases += save_cases(tree, file, data, kind, rng, n, load)
        if data[:8] == b"PSIMSESS":
            # The same game as version 7 wrote it (no checksum), whose reader must hold every
            # count to the file by itself. Without the checksum a turned bit in a figure cannot
            # be seen, so these need only end cleanly.
            old = as_version_7(data)
            for c in save_cases(tree, "v7" + file, old, kind + " of version 7", rng, n, load):
                c.must_refuse, c.compare = False, ""
                cases.append(c)
    return cases


def summary(outcomes: list) -> str:
    lines = []
    bad = [o for o in outcomes if o.verdict not in ("refused", "ran")]
    counts: dict = {}
    for o in outcomes:
        kind = o.case.recipe.split(":")[0]
        counts.setdefault(kind, {}).setdefault(o.verdict, 0)
        counts[kind][o.verdict] += 1
    for kind, c in counts.items():
        lines.append(f"  {kind:<32} " + ", ".join(f"{v} {n}" for v, n in sorted(c.items())))
    unnamed = [o for o in outcomes if o.verdict == "refused" and o.case.file and not o.names_file]
    lines.append(f"{len(bad)} did not end well; {len(unnamed)} refusals do not name the file")
    for o in bad:
        lines.append(f"{o.verdict}: {o.case.recipe}\n    polisim {' '.join(o.case.command)}\n    {o.message[:300]}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--seed", type=int, default=SEED)
    parser.add_argument("--quick", action="store_true", help="the cases the behaviour test runs")
    parser.add_argument("--only", default="", help="save, model, scenario, mod, text or data")
    parser.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 1))  # Was 2
    parser.add_argument("--keep", type=Path, help="keep the files of every case that did not end well here")
    parser.add_argument("--unnamed", action="store_true", help="also list refusals that do not name the file")
    parser.add_argument("--all", action="store_true", help="list every case and its message")
    args = parser.parse_args()
    outcomes = run_all(args.seed, args.quick, args.only, args.jobs, args.keep)
    print(summary(outcomes))
    if args.unnamed:
        for o in outcomes:
            if o.verdict == "refused" and o.case.file and not o.names_file:
                print(f"unnamed: {o.case.recipe}\n    {o.message[:300]}")
    if args.all:
        for o in outcomes:
            print(f"{o.verdict:<9} {o.case.recipe}\n    {o.message[:300]}")
    return 1 if any(o.verdict not in ("refused", "ran") for o in outcomes) else 0


if __name__ == "__main__":
    sys.exit(main())
