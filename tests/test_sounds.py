"""The game's sound files and their credits (stage S42).

client/scripts/sound.gd maps each event to one or more files in client/sounds. These tests read
the script and the folder (no engine, no decoder): every mapped file is there with Godot's import
record beside it, every .ogg in the folder is played or is the music, and client/sounds/CREDITS.md
names every file with its source, pack, author and address under a CC0 licence. The files'
lengths and loudness are measured by client/tests/feel_check.gd, which decodes them.
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOUNDS = ROOT / "client" / "sounds"
SCRIPT = ROOT / "client" / "scripts" / "sound.gd"


def mapped() -> dict[str, list[str]]:
    """The FILES table of sound.gd: event -> file names (without .ogg)."""
    text = SCRIPT.read_text(encoding="utf-8")
    block = re.search(r"const FILES := \{(.*?)\}\n", text, re.S)
    assert block, "sound.gd has no FILES table"
    return {name: re.findall(r'"([^"]+)"', files)
            for name, files in re.findall(r'"(\w+)": \[([^\]]*)\]', block.group(1))}


def music() -> str:
    found = re.search(r'const MUSIC_FILE := "res://sounds/([^"]+)"', SCRIPT.read_text(encoding="utf-8"))
    assert found, "sound.gd names no music file"
    return found.group(1)


class SoundFiles(unittest.TestCase):
    def test_every_event_has_a_file_that_is_there(self) -> None:
        table = mapped()
        for event in ("open", "close", "change", "bill", "withdraw", "month", "notice", "question", "election"):
            self.assertTrue(table.get(event), f"sound.gd plays nothing for {event}")
        for event, files in table.items():
            for name in files:
                self.assertTrue((SOUNDS / f"{name}.ogg").is_file(), f"{event}: client/sounds/{name}.ogg is missing")
                self.assertTrue((SOUNDS / f"{name}.ogg.import").is_file(), f"{event}: {name}.ogg has no import record")

    def test_the_click_has_variants(self) -> None:
        self.assertGreaterEqual(len(mapped()["change"]), 2, "the slider's tap, heard most, has one file only")

    def test_no_file_lies_unused(self) -> None:
        used = {f"{name}.ogg" for files in mapped().values() for name in files} | {music()}
        for path in SOUNDS.glob("*.ogg"):
            self.assertIn(path.name, used, f"client/sounds/{path.name} is played by nothing")
        for path in SOUNDS.glob("*.import"):
            self.assertTrue((SOUNDS / path.stem).is_file(), f"client/sounds/{path.name} has no sound beside it")

    def test_credits_name_every_file(self) -> None:
        credits = (SOUNDS / "CREDITS.md").read_text(encoding="utf-8")
        self.assertIn("CC0", credits)
        rows = {row.split("|")[1].strip(): row for row in credits.splitlines() if row.startswith("| ") and ".ogg" in row}
        for files in mapped().values():
            for name in files:
                row = rows.get(f"{name}.ogg")
                self.assertIsNotNone(row, f"CREDITS.md does not name {name}.ogg")
                cells = [c.strip() for c in row.split("|")[1:-1]]
                self.assertEqual(len(cells), 6, f"CREDITS.md's row for {name}.ogg: {cells}")
                self.assertTrue(cells[5], f"CREDITS.md does not say when {name}.ogg is played")
                self.assertTrue(cells[4].startswith("https://"), f"CREDITS.md gives no address for {name}.ogg")
                self.assertTrue(all(cells[1:4]), f"CREDITS.md leaves out the source, pack or author of {name}.ogg")
        self.assertIn(music(), credits)


if __name__ == "__main__":
    unittest.main()
