"""The 2017 Parliament (docs/S43-PLAN.md, stage S43.2), run as the game runs it: `polisim serve`
on each side's scenario, with the cabinet and the party's base.

The run starts in May 2017, in the 2015 Parliament, and its first month is the general election
of June 2017. On the Conservative side the election gives the seats as they were (Sinn Féin's
seven left out, as they are not taken) and the Conservatives govern with the Democratic Unionist
Party. On the Labour side a set swing makes Labour the largest party, governing with the
Liberal Democrats and the SNP.
"""

from __future__ import annotations

import csv
import functools
import json
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
POLISIM = ROOT / "target" / "release" / "polisim"
BLOCS = ["centre_left", "centre_right", "liberal", "populist_right", "green", "scottish_nationalist",
         "welsh_nationalist", "northern_ireland", "other"]
# The House of 2015 as the run starts (Sinn Féin's four left out) and of June 2017 (its seven).
SEATS_2015 = [232, 330, 8, 1, 1, 56, 3, 8, 7]
SEATS_2017 = [262, 317, 12, 0, 1, 35, 4, 10, 2]
STEPS = 3
NAMES = ["seats", "governing", "vote_intention", "player_governs", "own_bloc", "majority", "party_player"]


@functools.lru_cache(maxsize=None)
def play(side: str) -> list[dict]:
    """Each month's values of NAMES on one side, from `polisim serve`."""
    command = [str(POLISIM), "serve", str(UK2017 / "scenarios" / f"2017_{side}.toml"),
               "--mod", str(UK2017 / f"cabinet_{side}"), "--mod", str(UK2017 / "party")]
    with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True,
                          encoding="utf-8") as server:
        def ask(line: str) -> dict:
            server.stdin.write(line + "\n")
            server.stdin.flush()
            answer = json.loads(server.stdout.readline())
            if "error" in answer:
                raise AssertionError(f"polisim serve, {line}: {answer['error']}")
            return answer

        assert json.loads(server.stdout.readline()).get("ok"), "polisim serve did not start"
        months = []
        for _ in range(STEPS):
            ask("step")
            months.append({name: ask(f"get {name}")["value"] for name in NAMES})
        server.stdin.write("quit\n")
        server.stdin.flush()
    return months


@functools.lru_cache(maxsize=None)
def shares_2017() -> list[float]:
    """Each bloc's share of the valid vote in the United Kingdom in 2017, from the committed results."""
    with open(UK2017 / "data" / "elections" / "ge2017.csv", newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    valid = sum(int(r["valid_votes"]) for r in rows)
    return [sum(int(r[b]) for r in rows) / valid for b in BLOCS]


def governing(month: dict) -> list[str]:
    return [b for b, flag in zip(BLOCS, month["governing"]) if flag]


@unittest.skipUnless(POLISIM.exists(), "needs the engine built (cargo build --release)")
class ConservativeSide(unittest.TestCase):
    def test_the_run_opens_in_the_2015_parliament(self):
        self.assertEqual(play("conservative")[0]["seats"], SEATS_2015)
        self.assertEqual(governing(play("conservative")[0]), ["centre_right"])

    def test_the_election_gives_the_2017_seats_exactly(self):
        for month in play("conservative")[1:]:
            self.assertEqual(month["seats"], SEATS_2017)
        self.assertEqual(sum(SEATS_2017), 643)
        self.assertEqual(play("conservative")[1]["majority"], 322)

    def test_the_votes_are_the_2017_shares(self):
        for got, real, bloc in zip(play("conservative")[1]["vote_intention"], shares_2017(), BLOCS):
            self.assertAlmostEqual(got, real, delta=0.005, msg=bloc)

    def test_the_conservatives_govern_with_the_dup(self):
        month = play("conservative")[1]
        self.assertEqual(governing(month), ["centre_right", "northern_ireland"])
        self.assertTrue(month["player_governs"])
        self.assertEqual(month["own_bloc"], 1)
        self.assertEqual(month["party_player"], 1)
        self.assertGreaterEqual(month["seats"][1] + month["seats"][7], 322)


@unittest.skipUnless(POLISIM.exists(), "needs the engine built (cargo build --release)")
class LabourSide(unittest.TestCase):
    def test_the_run_opens_in_the_2015_parliament(self):
        self.assertEqual(play("labour")[0]["seats"], SEATS_2015)
        self.assertEqual(governing(play("labour")[0]), ["centre_right"])

    def test_labour_is_the_largest_party_short_of_a_majority(self):
        seats = play("labour")[1]["seats"]
        self.assertEqual(sum(seats), 643)
        self.assertEqual(max(range(len(seats)), key=seats.__getitem__), 0)
        self.assertLess(seats[0], 322)
        self.assertGreater(seats[0], seats[1])

    def test_labour_governs_with_the_liberal_democrats_and_the_snp(self):
        for month in play("labour")[1:]:
            self.assertEqual(governing(month), ["centre_left", "liberal", "scottish_nationalist"])
            self.assertTrue(month["player_governs"])
            self.assertEqual(month["own_bloc"], 0)
            self.assertEqual(month["party_player"], 0)
        seats = play("labour")[1]["seats"]
        self.assertGreaterEqual(seats[0] + seats[2] + seats[5], 322)

    def test_labour_leads_the_vote(self):
        votes = play("labour")[1]["vote_intention"]
        self.assertGreater(votes[0], votes[1])


if __name__ == "__main__":
    unittest.main()
