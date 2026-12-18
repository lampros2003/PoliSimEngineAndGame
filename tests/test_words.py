"""The model's words as the player reads them (stage S26, docs/MODDING.md, "Words").

An entry's `label` is its name on screen and its `doc` is said under a card's title, as a
tooltip and to a screen reader; a question's and an answer's words are on the question's sheet;
a scenario's `[play]` holds the names and summaries the start screen and the board show. These
tests read every model and mod (the TOML directly; the engine only for what a language file
leaves out) and fail, naming the file, the entry and the words, on:

- a stage tag ("stage S13.7", "(S4.0)") or a project file's name in any text of any model, mod
  or language file: the project's history is in its plans, not in what the player reads;
- a doc the player can reach that is longer than DOC_LONGEST characters;
- a modeller's word (BANNED) in a text the player can reach;
- a language file that leaves a scenario's `[play]` words or the catalogue's untranslated, or
  whose copy of a `[play]` table differs from the scenario's in anything but its words.

What the player can reach, in a model a game can open (one with a scenario that has a [play]
table) and in every mod: the label and doc of every lever, situation, question and answer, and
of every entry the model gives a label (an entry without one is internal: it may keep a
modeller's doc, though not a stage tag), and the words in every scenario's `[play]` and every
mod's name and description.
"""

from __future__ import annotations

import re
import subprocess
import sys
import tomllib
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from engine import EXE  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]

# A tooltip wraps at 560 px (client/scripts/focus.gd, TIP_WIDEST); in the game's 15 px text that
# is about 80 characters a line, so 250 characters is about three lines: a sentence or two. A
# longer doc holds a modeller's reasoning, which belongs in a TOML comment above the entry.
DOC_LONGEST = 250

# Stage tags: "stage S13.7", "Stage S9.2:", "(S4.0)", "S14.5". "Key stage 4" (a school year) is
# not one: a tag names a stage of this project, S and a number.
STAGE = re.compile(r"\b[Ss]tage S\d|\bS\d+\.\d+\b|\(S\d+\)")
# A project file or folder: "finances.toml", "models/uk/README.md", "tools/".
FILE = re.compile(r"\b[\w./-]+\.(?:toml|md|py|csv|rs|gd|json|geojson)\b|\b(?:docs|tools|crates|client|models|mods)/")

# Words a modeller or a programmer uses where the game has its own (docs/DESIGN.md, rule 1),
# each with the game's word. Left out, because each is also a plain English word the models use
# rightly: "driver" (a car's driver: congestion, a rebate for rural drivers), "term" (a
# parliament's term), "state" (the state against the market; the State Pension; a policy's
# "state" is never written so), and "the model" (a doc says honestly what the model leaves out).
BANNED = [
    (re.compile(r"\bblocs?\b", re.I), "a party, the parties (Parliament's sheet: \"The parties\")"),
    (re.compile(r"\butility\b", re.I), "approval"),
    (re.compile(r"\bvoter[ -]types?\b|\bvoter type's\b", re.I), "a kind of voter"),
    (re.compile(r"\blevers?\b", re.I), "a policy, a setting"),
    (re.compile(r"\bdilemmas?\b", re.I), "a question"),
    (re.compile(r"\b(?:approval|its) drivers\b|\bdrivers? of approval\b", re.I), "what weighs on approval"),
    (re.compile(r"\bbase (?:month|year)\b", re.I), "the first month, 2024"),
    (re.compile(r"\bthe engine\b", re.I), "the game, or nothing"),
    (re.compile(r"\b(?:vars?|cells?|rows?|flags?)\b", re.I), "the thing itself"),
    (re.compile(r"`|\b[a-z][a-z0-9]*_[a-z0-9_]+\b"), "a name in words, not an identifier"),
]

# Keys under [play] whose strings are words on screen (the rest are names, keys and settings).
PLAY_TEXT = {"title", "summary", "country", "currency_name", "label", "long_label", "line", "note",
             "estimate", "family", "per", "high", "low", "levels"}
PLAY_TEXT_TABLES = {"labels", "group_driver_labels", "issue_measures"}
# A word the same in every language: a country's own name.
SAME_IN_EVERY_LANGUAGE = {"Valmora", "United Kingdom"}


def read(path: Path) -> dict:
    return tomllib.loads(path.read_text(encoding="utf-8"))


def played(model: Path) -> bool:
    """Whether a game can open the model: one of its scenarios has a [play] table. The others
    (cohort, raking, the UK's households on their own) are run only by the tests."""
    return any("play" in read(s) for s in (model / "scenarios").glob("*.toml"))


def model_files() -> list[tuple[Path, Path, bool]]:
    """(model or mod folder, file, played) for every file of every model and mod."""
    out = []
    for manifest in sorted(ROOT.glob("models/**/model.toml")):
        files = read(manifest)["model"].get("files", [])
        on = played(manifest.parent)
        out += [(manifest.parent, manifest, on)] + [(manifest.parent, manifest.parent / f, on) for f in files]
    for manifest in sorted(ROOT.glob("mods/*/mod.toml")) + sorted(ROOT.glob("models/*/*/mod.toml")):
        out += [(manifest.parent, manifest.parent / f, True) for f in read(manifest)["mod"]["files"]]
    return out


def entries(path: Path):
    """(where, key, words, reachable) for every label and doc of a model or mod file."""
    data = read(path)
    for kind, table in data.items():
        if kind in ("model", "scenario", "play") or not isinstance(table, dict):
            continue
        for name, spec in table.items():
            if not isinstance(spec, dict):
                continue
            reachable = kind in ("lever", "situation", "dilemma") or "label" in spec
            for key in ("label", "doc"):
                if isinstance(spec.get(key), str):
                    yield f"{kind}.{name}", key, spec[key], reachable
            if kind == "dilemma":
                for option in spec.get("option", []):
                    for key in ("label", "doc"):
                        if isinstance(option.get(key), str):
                            yield f"dilemma.{name}.option.{option.get('name')}", key, option[key], True
            for column, cspec in (spec.get("columns", {}) if kind == "entity" else {}).items():
                for key in ("label", "doc"):
                    if isinstance(cspec.get(key), str):
                        yield f"entity.{name}.columns.{column}", key, cspec[key], "label" in cspec


def play_words(play, where="play"):
    """(where, words) for every string of a [play] table that is shown as words."""
    if isinstance(play, dict):
        for key, value in play.items():
            here = f"{where}.{key}"
            if key in PLAY_TEXT_TABLES and isinstance(value, dict):
                for k, v in value.items():
                    if isinstance(v, str):
                        yield f"{here}.{k}", v
            elif key in PLAY_TEXT and isinstance(value, str):
                yield here, value
            elif key in PLAY_TEXT and isinstance(value, list):
                for i, v in enumerate(value):
                    if isinstance(v, str):
                        yield f"{here}[{i}]", v
            elif key == "name" and where.endswith("]") and ".areas[" in where:
                yield here, value  # an area's name, set along the board's rim
            else:
                yield from play_words(value, here)
    elif isinstance(play, list):
        for i, item in enumerate(play):
            yield from play_words(item, f"{where}[{i}]")


def scenarios() -> list[Path]:
    return sorted(ROOT.glob("models/**/scenarios/*.toml"))


def scenario_play(path: Path) -> dict:
    """A scenario's [play], with `from` taken as the engine takes it (one level, tables merged)."""
    own = dict(read(path).get("play", {}))
    source = own.pop("from", None)
    if source is None:
        return own
    base = dict(read(path.parent / source)["play"])

    def merge(into, over):
        for k, v in over.items():
            if isinstance(v, dict) and isinstance(into.get(k), dict):
                into[k] = merge(dict(into[k]), v)
            else:
                into[k] = v
        return into
    return merge(base, own)


def player_texts():
    """(file, where, words, reachable) for every text of every model, mod, scenario and language."""
    for _, path, on in model_files():
        for where, key, words, reachable in entries(path):
            yield path, f"{where}.{key}", words, reachable and on
    for path in scenarios():
        for where, words in play_words(read(path).get("play", {})):
            yield path, where, words, True
    for manifest in sorted(ROOT.glob("mods/*/mod.toml")):
        mod = read(manifest)["mod"]
        for key in ("name", "description"):
            if isinstance(mod.get(key), str):
                yield manifest, f"mod.{key}", mod[key], True
    for path in language_files():
        data = read(path)
        for section in ("element", "sector", "dilemma"):
            for name, spec in data.get(section, {}).items():
                for key, words in spec.items():
                    if isinstance(words, str):
                        yield path, f"{section}.{name}.{key}", words, False
                for option, words in spec.get("option", {}).items():
                    for key, w in words.items():
                        yield path, f"{section}.{name}.option.{option}.{key}", w, False
        for where, words in play_words(data.get("play", {})):
            yield path, where, words, False
        for name, play in data.get("scenario", {}).items():
            for where, words in play_words(play, f"scenario.{name}"):
                yield path, where, words, False


def language_files() -> list[Path]:
    return sorted(list(ROOT.glob("models/**/text/*.toml")) + list(ROOT.glob("mods/*/text/*.toml")))


def show(path: Path, where: str, words: str) -> str:
    return f"{path.relative_to(ROOT).as_posix()}: {where}: {words!r}"


class History(unittest.TestCase):
    def test_no_stage_tags_or_project_files_in_any_text(self):
        found = []
        for path, where, words, _ in player_texts():
            for pattern, what in ((STAGE, "a stage tag"), (FILE, "a project file")):
                hit = pattern.search(words)
                if hit:
                    found.append(f"{what} {hit.group(0)!r} in {show(path, where, words)}")
        self.assertEqual(found, [], "\n" + "\n".join(found))


class Length(unittest.TestCase):
    def test_a_reachable_doc_is_a_sentence_or_two(self):
        found = [f"{len(words)} characters (most {DOC_LONGEST}) in {show(path, where, words)}"
                 for path, where, words, reachable in player_texts()
                 if reachable and where.endswith(".doc") and len(words) > DOC_LONGEST]
        self.assertEqual(found, [], "\n" + "\n".join(found))


class Words(unittest.TestCase):
    def test_no_modellers_words_where_the_player_reads(self):
        found = []
        for path, where, words, reachable in player_texts():
            if not reachable:
                continue
            for pattern, instead in BANNED:
                hit = pattern.search(words)
                if hit:
                    found.append(f"{hit.group(0)!r} (say: {instead}) in {show(path, where, words)}")
        self.assertEqual(found, [], "\n" + "\n".join(found))

    def test_the_banned_words_are_caught(self):
        for words in ["The player's bloc's share", "on the governing blocs' utility", "each voter type",
                      "Set by the engine", "added to government_standing", "since the base month",
                      "Format 1 (S4.0)", "stage S13.7", "see finances.toml"]:
            caught = any(p.search(words) for p, _ in BANNED) or STAGE.search(words) or FILE.search(words)
            self.assertTrue(caught, words)
        for words in ["Key stage 4 performance", "Hours a driver loses to congestion", "A rebate for rural drivers",
                      "The state against the market", "State Pension age", "39% in December 2024 (ONS)"]:
            caught = any(p.search(words) for p, _ in BANNED) or STAGE.search(words) or FILE.search(words)
            self.assertFalse(caught, words)


class Languages(unittest.TestCase):
    """Each language file against each scenario of its model (and of its mod's model)."""

    def cases(self):
        out = []
        for path in scenarios():
            scenario = read(path)
            model = (path.parent / scenario["scenario"]["model"]).resolve()
            folders = [model] + [(path.parent / m).resolve() for m in scenario["scenario"].get("mods", [])]
            languages = sorted({f.stem for d in folders for f in (d / "text").glob("*.toml")})
            for language in languages:
                out.append((path, folders, language))
        return out

    def text(self, folders, language) -> dict:
        """The language's words, the model's file then each mod's, later keys winning."""
        merged: dict = {}

        def merge(into, over):
            for k, v in over.items():
                if isinstance(v, dict) and isinstance(into.get(k), dict):
                    merge(into[k], v)
                else:
                    into[k] = v
        for folder in folders:
            file = folder / "text" / f"{language}.toml"
            if file.is_file():
                merge(merged, read(file))
        return merged

    def test_every_play_word_is_translated(self):
        found = []
        for path, folders, language in self.cases():
            text = self.text(folders, language)
            play = scenario_play(path)
            translated = dict(play)
            # As the engine's Text::apply_play: [play], then [scenario.<file name>], key by key.
            for source in (text.get("play", {}), text.get("scenario", {}).get(path.stem, {})):
                translated.update(source)
            before = dict(play_words(play))
            after = dict(play_words(translated))
            for where, words in before.items():
                if words in SAME_IN_EVERY_LANGUAGE:
                    continue
                if after.get(where) == words:
                    found.append(f"{path.relative_to(ROOT).as_posix()} in {language!r}: {where}: {words!r}")
        self.assertEqual(found, [], "\n" + "\n".join(found))

    def test_a_copied_play_table_differs_only_in_its_words(self):
        def blank(value, key=""):
            if isinstance(value, dict):
                return {k: ("" if k in PLAY_TEXT or k in PLAY_TEXT_TABLES or (k == "name" and key == "areas")
                            else blank(v, k)) for k, v in value.items()}
            if isinstance(value, list):
                return [blank(v, key) for v in value]
            return value
        found = []
        for path, folders, language in self.cases():
            text = self.text(folders, language)
            play = scenario_play(path)
            for source in (text.get("play", {}), text.get("scenario", {}).get(path.stem, {})):
                for key, value in source.items():
                    if key in PLAY_TEXT_TABLES or not isinstance(value, (dict, list)) or key not in play:
                        continue
                    if blank(value, key) != blank(play[key], key):
                        found.append(f"{path.relative_to(ROOT).as_posix()} in {language!r}: [play] {key} is not "
                                     "the scenario's but for its words; copy the scenario's again")
        self.assertEqual(found, [], "\n" + "\n".join(found))

    def test_the_catalogue_is_translated(self):
        if not EXE.exists():
            self.skipTest(f"the engine is not built: {EXE}")
        found = []
        for path, folders, language in self.cases():
            done = subprocess.run([str(EXE), "text", str(path), language], capture_output=True, encoding="utf-8")
            if done.returncode != 0:
                missing = done.stdout.split() or [done.stderr.strip()]
                found += [f"{path.relative_to(ROOT).as_posix()} in {language!r}: {m}" for m in missing]
        self.assertEqual(found, [], "\n" + "\n".join(found))


if __name__ == "__main__":
    unittest.main()
