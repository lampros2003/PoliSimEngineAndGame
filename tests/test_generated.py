"""The generators make the model that is committed (stage S26, docs/MODDING.md).

Most of models/uk is written by the scripts in tools/uk from the templates in
tools/uk/template and the committed inputs (models/uk/data, the households). A generated
file is changed in its source, never by hand: these tests run each generator that works
offline into a temporary folder and fail, naming the file and showing where it parts, when
what it writes is not byte for byte the committed file. The generators that read downloads
which are not in the repository (.cache/uk: pipeline.py extract, households.py,
industries.py, population.py, elections.py, history.py, regions.py, map.py and the extract
steps of jobs.py, emissions.py, nhs.py, trade.py and functions.py) are not run here, and
screen.py takes about four minutes: each is named in the skipped test below.

Linux only. The generators compute with the C library's exp and log (the population's
rates, the voters' fit, the hindcast), whose last digits differ between platforms, so on
another platform the files would part for no fault of the model; CI checks the hindcast on
Linux alone for the same reason (.github/workflows/ci.yml).
"""

from __future__ import annotations

import csv
import difflib
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UK = ROOT / "models" / "uk"
TOOLS = ROOT / "tools" / "uk"

# What each generator writes, relative to models/uk. calibrate.py also writes through
# make_rules.py, voters.py, trade.py, functions.py, emissions.py, nhs.py, jobs.py and beliefs.py,
# and copies two inputs (data/population.csv, households/households.csv) beside the model.
CALIBRATE = [
    "beliefs.toml", "cabinet/cabinet.toml", "cabinet/mod.toml", "calibration.toml", "capital.toml", "dilemmas.toml", "economy.toml", "emissions.toml",
    "events/events.toml", "events/mod.toml", "finances.toml", "functions.toml", "group_laws.toml", "households.toml", "industries.toml", "labour.toml", "model.toml",
    "nhs.toml", "party/mod.toml", "party/party.toml", "pledges.toml", "policies.toml", "politics.toml", "population.toml", "prices.toml", "scandals.toml",
    "situations.toml",
    "statistics.toml", "trade.toml",
    "data/population.csv", "emissions/industries.csv",
    "functions/health_weights.csv", "functions/products.csv", "functions/split.csv",
    "households/age_bands.csv", "households/alignment.csv", "households/household_types.csv",
    "households/households.csv", "households/workers_by_region.csv",
    "industries/jobs.csv", "industries/leontief.csv", "industries/ratios.csv", "industries/shares.csv",
    "politics/age_effects.csv", "politics/constituencies.csv", "politics/drift.csv",
    "politics/estimated_groups.csv",
    "politics/governing.csv", "politics/intercepts.csv", "politics/issue_weights.csv", "politics/positions.csv",
    "politics/quintiles.csv", "politics/regional_shares.csv", "politics/regional_unemployment.csv",
    "politics/seat_shares.csv", "politics/seats.csv", "politics/voter_ages.csv", "politics/voter_types.csv",
    "population/by_age.csv", "population/by_age_women.csv", "population/by_region.csv",
    "trade/shares.csv",
]
MAKE_RULES = ["households/model.toml", "households/rules.toml"]  # the standalone households model

# Stage S43.1: the 2017 model, models/uk2017, written by the same generators with --base-year 2017.
# Its households are the 2024 records carried back (households.py --carry-back 2017, which reads
# only committed files). Stage S43.2: with the 2017 Parliament (its politics, from the committed
# results in models/uk2017/data/elections), a cabinet and a party for either side; no deck of
# questions yet.
UK2017 = ROOT / "models" / "uk2017"
CALIBRATE_2017 = [name for name in CALIBRATE if not name.startswith("events/")]
CALIBRATE_2017 += ["brexit/mod.toml", "brexit/brexit.toml"]  # Stage S43.3: tools/uk/brexit.py
# Stage S43.5: a cast for each side, in place of the one cabinet.
CALIBRATE_2017 = [name for name in CALIBRATE_2017 if not name.startswith("cabinet/")]
CALIBRATE_2017 += [f"cabinet_{side}/{name}" for side in ("conservative", "labour") for name in ("cabinet.toml", "mod.toml")]
CARRY_BACK_2017 = ["households.csv", "HOUSEHOLDS.md"]
PIPELINE_CHECK = ["data/CHECKS.md"]
AUDIT = ["STATISTICS.md"]

# The voters' regional intercepts are fitted by iterative scaling to 1e-12. The committed ones
# were fitted before stage S14.5 spread the households' pensions, which moved voters between
# income quintiles but not between regions and age bands, the only totals the fit reads: the fit
# is the same, its last digits are not (the sums run over the types in another order). They are
# held to the fit's own tolerance rather than byte for byte, and stay as committed until the
# model is next recalibrated on purpose (calibrate.py into models/uk rewrites them; the four
# UK golden runs' state hashes do not move, as checked in stage S26).
TOLERANT = {"politics/intercepts.csv": 1e-12}


def parting(name: str, made: Path, committed: Path, lines: int = 24, tree: str = "models/uk") -> str:
    """The first lines where the generated file and the committed one differ."""
    if not committed.exists():
        return f"{name}: the generator writes it, but it is not committed"
    diff = list(difflib.unified_diff(committed.read_text(encoding="utf-8").splitlines(),
                                     made.read_text(encoding="utf-8").splitlines(),
                                     f"{tree}/{name} (committed)", f"{name} (generated)", n=1, lineterm=""))
    shown = "\n".join(diff[:lines]) + ("\n..." if len(diff) > lines else "")
    return (f"{tree}/{name} is not what its generator writes; change the generator or its template in "
            f"tools/uk (not the generated file) until they agree:\n{shown}")


def numbers_part(made: Path, committed: Path, tolerance: float) -> str:
    """'' when two CSV tables have the same cells, numbers within `tolerance`."""
    with open(made, newline="", encoding="utf-8") as a, open(committed, newline="", encoding="utf-8") as b:
        ours, theirs = list(csv.reader(a)), list(csv.reader(b))
    if len(ours) != len(theirs):
        return f"{len(ours)} rows generated, {len(theirs)} committed"
    for k, (x, y) in enumerate(zip(ours, theirs)):
        if len(x) != len(y):
            return f"row {k + 1}: {x} against {y}"
        for p, q in zip(x, y):
            try:
                if abs(float(p) - float(q)) > tolerance:
                    return f"row {k + 1}: {p} against {q}"
            except ValueError:
                if p != q:
                    return f"row {k + 1}: {p!r} against {q!r}"
    return ""


@unittest.skipUnless(sys.platform.startswith("linux"), "the generators use the platform's exp and log, whose last "
                     "digits differ between platforms: checked on Linux only, as CI checks the hindcast")
class TheGeneratorsMakeTheCommittedModel(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = tempfile.TemporaryDirectory()
        out = Path(cls.folder.name)
        cls.out = {"calibrate": out / "calibrate", "make_rules": out / "make_rules", "pipeline": out / "pipeline",
                   "audit": out / "audit", "calibrate_2017": out / "calibrate_2017",
                   "make_rules_2017": out / "make_rules_2017", "carry_back_2017": out / "carry_back_2017"}
        # The generators run side by side: the audit, the slowest, takes about twenty seconds.
        jobs = {
            "calibrate": ["tools/uk/calibrate.py", "--out", str(cls.out["calibrate"])],
            "make_rules": ["tools/uk/make_rules.py", "--out", str(cls.out["make_rules"] / "households")],
            "pipeline": ["tools/uk/pipeline.py", "check", "--out", str(cls.out["pipeline"] / "data")],
            "audit": ["tools/uk/audit.py", "--out", str(cls.out["audit"])],
            "hindcast": ["tools/uk/hindcast.py", "--check"],
            # Stage S43.1: the 2017 tree; the carry-back, about forty seconds, runs beside the rest.
            "calibrate_2017": ["tools/uk/calibrate.py", "--base-year", "2017", "--out", str(cls.out["calibrate_2017"])],
            "make_rules_2017": ["tools/uk/make_rules.py", "--year", "2017", "--out",
                                str(cls.out["make_rules_2017"] / "households")],
            "carry_back_2017": ["tools/uk/households.py", "--carry-back", "2017", "--out", str(cls.out["carry_back_2017"])],
        }
        started = {name: subprocess.Popen([sys.executable, *args], cwd=ROOT, stdout=subprocess.PIPE,
                                          stderr=subprocess.STDOUT, text=True) for name, args in jobs.items()}
        cls.done = {}
        try:
            for name, process in started.items():
                output, _ = process.communicate(timeout=300)
                cls.done[name] = (process.returncode, output)
        except BaseException:
            # Stage S31: a generator that does not end must not stay running, and the folder
            # must go (tearDownClass does not run when setUpClass fails).
            for process in started.values():
                process.kill()
                process.communicate()
            cls.folder.cleanup()
            raise

    @classmethod
    def tearDownClass(cls):
        cls.folder.cleanup()

    def same(self, generator: str, names: list[str], tree: Path = UK):
        code, output = self.done[generator]
        self.assertEqual(code, 0, f"tools/uk/{generator}.py failed:\n{output[-2000:]}")
        folder = self.out[generator]
        written = sorted(str(p.relative_to(folder)).replace("\\", "/") for p in folder.rglob("*") if p.is_file())
        self.assertEqual(written, sorted(names), f"tools/uk/{generator}.py writes other files than this test lists")
        for name in names:
            with self.subTest(file=name):
                made, committed = folder / name, tree / name
                if tree != UK:
                    if not committed.exists() or made.read_bytes() != committed.read_bytes():
                        self.fail(parting(name, made, committed, tree=str(tree.relative_to(ROOT)).replace("\\", "/")))
                    continue
                if name in TOLERANT and committed.exists():
                    part = numbers_part(made, committed, TOLERANT[name])
                    self.assertEqual(part, "", f"models/uk/{name} is not what its generator writes, within "
                                               f"{TOLERANT[name]:g}: {part}")
                elif not committed.exists() or made.read_bytes() != committed.read_bytes():
                    self.fail(parting(name, made, committed))

    def test_calibrate_writes_the_uk_model(self):
        self.same("calibrate", CALIBRATE)

    def test_make_rules_writes_the_standalone_households_model(self):
        self.same("make_rules", MAKE_RULES)

    def test_the_pipeline_check_writes_its_report(self):
        self.same("pipeline", PIPELINE_CHECK)

    def test_the_audit_writes_the_statistics_report(self):
        self.same("audit", AUDIT)

    def test_calibrate_writes_the_2017_model(self):
        self.same("calibrate_2017", CALIBRATE_2017, UK2017)

    def test_make_rules_writes_the_2017_households_model(self):
        self.same("make_rules_2017", MAKE_RULES, UK2017)

    def test_the_2017_households_are_the_2024_records_carried_back(self):
        code, output = self.done["carry_back_2017"]
        self.assertEqual(code, 0, f"tools/uk/households.py --carry-back 2017 failed:\n{output[-2000:]}")
        folder = self.out["carry_back_2017"]
        for name in CARRY_BACK_2017:
            with self.subTest(file=name):
                made, committed = folder / name, UK2017 / "households" / name
                if not committed.exists() or made.read_bytes() != committed.read_bytes():
                    self.fail(parting(f"households/{name}", made, committed, tree="models/uk2017"))

    def test_the_hindcast_reproduces_its_results(self):
        code, output = self.done["hindcast"]
        self.assertEqual(code, 0, f"tools/uk/hindcast.py --check: {output[-2000:]}")

    @unittest.skip("not run here: they read downloads that are not in the repository (.cache/uk, "
                   "`python tools/uk/pipeline.py fetch`), or, screen.py, take about four minutes")
    def test_the_generators_that_need_downloads_or_minutes(self):
        """For the record. pipeline.py extract writes models/uk/data/*.csv and MANIFEST.toml from every
        dataset in sources.toml; households.py writes households/households.csv and HOUSEHOLDS.md
        (households2025, ashe3, ashe6); industries.py data/industries.csv, io_*.csv and INDUSTRIES.md
        (iot2023); population.py data/population*.csv, life_table.csv and POPULATION.md (mye24,
        lifetables); elections.py data/elections/ge2024.csv, census_pcon.csv and ELECTIONS.md;
        history.py data/elections/history.csv and HISTORY.md; regions.py data/labour_regions.csv
        (aps_regions); jobs.py data/industry_jobs.csv (workforce_jobs); emissions.py
        data/emissions.csv (emissions_ghg); nhs.py data/nhs_rtt.csv (nhs_rtt); trade.py
        data/trade_partners.csv (trade_partners); functions.py data/functions.csv (pesa2025_ch5);
        map.py map/regions.geojson (the ITL1 boundaries, and mapshaper through npx). screen.py
        writes SENSITIVITY.md from 323 runs of 60 months: `python tools/uk/screen.py --out DIR`.
        Stage S43.1, the 2017 model's data: population.py --year 2017 writes
        models/uk2017/data/population*.csv, life_table.csv and POPULATION.md (myeb2024, mye24,
        lifetables); regions.py --year 2017 data/labour_regions.csv (aps_regions_2017);
        households.py --targets 2017 data/household_targets.csv (households2025). Stage S43.2:
        elections.py --year 2017 writes models/uk2017/data/elections/ge2015.csv, ge2017.csv and
        ELECTIONS.md (ge2015, ge2015parties, ge2017, ge2017parties)."""


# Stage S31: the small models that tools/make_*.py write (Valmora from the toy model, the cohort and the
# raking test models). Each script writes into a folder with `--out`; every file it writes must be the
# committed one, byte for byte. Files of the committed model that no script writes (golden hashes, the
# mods' scenarios, the French text) are not looked at.
SMALL_MODELS = {
    "make_valmora": ("valmora", ["model.toml", "economy.toml", "data/households.csv", "scenarios/term.toml"]),
    "make_cohort": ("cohort", ["model.toml", "scenarios/base.toml", "data/fertility.csv", "data/mortality.csv",
                                "data/population.csv", "data/regions.csv", "data/towns.csv"]),
    "make_raking": ("raking", ["model.toml", "scenarios/base.toml", "data/growth.csv", "data/households.csv",
                                "data/people.csv", "data/regional_growth.csv", "data/sizes.csv"]),
}


@unittest.skipUnless(sys.platform.startswith("linux"), "the cohort's rates use the platform's exp: checked on Linux only")
class TheSmallModelsAreWhatTheirScriptsMake(unittest.TestCase):
    def test_each_script_writes_the_committed_files(self):
        with tempfile.TemporaryDirectory() as folder:
            for script, (model, names) in SMALL_MODELS.items():
                with self.subTest(script=script):
                    out = Path(folder) / model
                    done = subprocess.run([sys.executable, str(ROOT / "tools" / f"{script}.py"), "--out", str(out)],
                                          cwd=ROOT, capture_output=True, text=True, timeout=300)
                    self.assertEqual(done.returncode, 0, f"tools/{script}.py failed:\n{done.stdout[-1000:]}{done.stderr[-1000:]}")
                    written = sorted(str(p.relative_to(out)).replace("\\", "/") for p in out.rglob("*") if p.is_file())
                    self.assertEqual(written, sorted(names), f"tools/{script}.py writes other files than this test lists")
                    for name in names:
                        committed = ROOT / "models" / model / name
                        if not committed.exists() or (out / name).read_bytes() != committed.read_bytes():
                            self.fail(parting(f"../{model}/{name}", out / name, committed)
                                      .replace("models/uk/", "models/", 1).replace("tools/uk (not", "tools (not"))


if __name__ == "__main__":
    unittest.main()
