"""Build the game for players on a desktop: Windows or Linux, from Godot's export templates.

    cargo build --release -p polisim-godot
    python3 tools/build_desktop.py --godot PATH_TO_GODOT --platform linux [--check]

It writes dist/PoliSim-<platform>/ and dist/PoliSim-<platform>.zip. The folder holds:
  - the game (PoliSim.exe or PoliSim.x86_64) and its pack (PoliSim.pck), exported with Godot's
    release template: no editor;
  - the engine library (polisim_godot.dll or libpolisim_godot.so), which Godot puts beside the
    game;
  - models/uk and models/uk2017: the files the two UK games read, from tools/release_files.py
    (the web build packs the same list); no notes, goldens, hindcast or test scenarios;
  - THIRD-PARTY-NOTICES.md and GODOT_COPYRIGHT.txt (Godot 4.7.2's COPYRIGHT.txt).
Nothing else from the repository: no docs, tools, tests or mods.

The engine library must be built for the platform first: on Windows, `cargo build --release`
gives polisim_godot.dll; on Linux, libpolisim_godot.so. --library names another file. The export
itself runs on any system (CI exports the Windows game on Windows). The templates are
downloaded on the first run (tools/release_files.py).

--check, after the build: lists the pack and the folder and fails on an editor, a note, a test
or a golden; then, where the game can run here, starts it without a window (the start screen
and a new 2025 game, for 600 frames), and plays a short game in it with the game's own option
--release-run (client/scripts/release_run.gd; Godot's release templates run no other script),
which it also plays in the development project: the state hashes must be the same.

macOS is not built: see docs/S46-PLAN.md for what it needs.
"""

from __future__ import annotations

import argparse
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import release_files  # noqa: E402

ROOT = release_files.ROOT
PLATFORMS = {
    # platform: (Godot's export platform, executable, engine library)
    "linux": ("Linux", "PoliSim.x86_64", "libpolisim_godot.so"),
    "windows": ("Windows Desktop", "PoliSim.exe", "polisim_godot.dll"),
}
HOST_LIBRARY = {"win32": "polisim_godot.dll", "darwin": "libpolisim_godot.dylib"}.get(sys.platform, "libpolisim_godot.so")
HOST_PLATFORM = {"win32": "windows", "linux": "linux"}.get(sys.platform, "")
MONTHS = 12  # of each UK game, in --check
COPYRIGHT_URL = f"https://raw.githubusercontent.com/godotengine/godot/{release_files.VERSION}/COPYRIGHT.txt"

PRESET = """[preset.0]

name="{name}"
platform="{name}"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path=""
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.0.options]

custom_template/debug=""
custom_template/release=""
debug/export_console_wrapper=0
binary_format/embed_pck=false
binary_format/architecture="x86_64"
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
{extra}"""

WINDOWS_OPTIONS = """codesign/enable=false
application/modify_resources=true
application/icon="res://icon.png"
application/file_version=""
application/product_version=""
application/company_name=""
application/product_name="PoliSim"
application/file_description="PoliSim"
application/copyright=""
application/trademarks=""
"""

# What a release must not carry, by part of a path in it (the pack's or the folder's).
FORBIDDEN = ("tests/", "golden", "hindcast", "Godot_v", "editor", ".md", "docs/", "tools/", "mods/")
ALLOWED = ("THIRD-PARTY-NOTICES.md",)


def run(command: list[str], **kw) -> subprocess.CompletedProcess:
    print("+", " ".join(command), flush=True)
    return subprocess.run(command, check=True, **kw)


def godot_copyright() -> Path:
    """Godot 4.7.2's COPYRIGHT.txt, from its source at the release's tag (kept with the templates)."""
    path = release_files.TEMPLATES / "COPYRIGHT.txt"
    if not path.exists():
        release_files.TEMPLATES.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(COPYRIGHT_URL, timeout=120) as response:
            text = response.read()
        if b"Godot Engine" not in text:
            sys.exit(f"{COPYRIGHT_URL} is not Godot's COPYRIGHT.txt")
        path.write_bytes(text)
    return path


def stage(project: Path, platform: str, library: Path) -> None:
    """A copy of the game project for the export: no tests, no import cache, no libraries but
    the platform's (and the editor's own, so it can check the scripts), no web page."""
    if project.exists():
        shutil.rmtree(project)
    ignore = shutil.ignore_patterns("tests", ".godot", "bin", "web", "*.tmp")
    shutil.copytree(ROOT / "client", project, ignore=ignore)
    (project / "bin").mkdir()
    shutil.copy2(library, project / "bin" / PLATFORMS[platform][2])
    host = ROOT / "client" / "bin" / HOST_LIBRARY
    if host.exists() and not (project / "bin" / HOST_LIBRARY).exists():
        shutil.copy2(host, project / "bin" / HOST_LIBRARY)
    extra = WINDOWS_OPTIONS if platform == "windows" else ""
    (project / "export_presets.cfg").write_text(PRESET.format(name=PLATFORMS[platform][0], extra=extra))


def export(godot: str, project: Path, platform: str, folder: Path) -> None:
    command = [godot, "--headless", "--path", str(project), "--import"]
    # As tools/build_client.py: an import may abort while quitting (an access violation on Windows,
    # seen twice in a row on CI once). Up to two quiet tries; the third is the check.
    # An import can also hang (seen on CI, Linux): a quiet try stops after five minutes.
    for _ in range(2):
        try:
            if subprocess.run(command, capture_output=True, timeout=300).returncode == 0:
                break
        except subprocess.TimeoutExpired:
            pass
    else:
        run(command, timeout=900, stdout=subprocess.DEVNULL)
    if folder.exists():
        shutil.rmtree(folder)
    folder.mkdir(parents=True)
    name, exe, lib = PLATFORMS[platform]
    run([godot, "--headless", "--path", str(project), "--export-release", name, str(folder / exe)], timeout=900)
    for wanted in (exe, "PoliSim.pck", lib):
        if not (folder / wanted).exists():
            sys.exit(f"the export lacks {wanted}: " + ", ".join(sorted(p.name for p in folder.iterdir())))


def add_files(folder: Path) -> int:
    """The models the games read and the notices, beside the game."""
    files = release_files.game_files()
    for path in files:
        target = folder / path.relative_to(ROOT)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, target)
    shutil.copy2(godot_copyright(), folder / "GODOT_COPYRIGHT.txt")
    return len(files)


def pack_files(pck: Path) -> list[str]:
    """The paths in a Godot pack (format 2 to 4, directory not encrypted)."""
    with pck.open("rb") as f:
        if f.read(4) != b"GDPC":
            sys.exit(f"{pck} is not a Godot pack")
        version, _major, _minor, _patch, flags = struct.unpack("<5I", f.read(20))
        if flags & 1:
            sys.exit(f"{pck}: its directory is encrypted")
        _file_base = struct.unpack("<Q", f.read(8))[0]
        if version >= 3:
            f.seek(struct.unpack("<Q", f.read(8))[0])
        else:
            f.read(64)
        count = struct.unpack("<I", f.read(4))[0]
        paths = []
        for _ in range(count):
            length = struct.unpack("<I", f.read(4))[0]
            paths.append(f.read(length).rstrip(b"\0").decode("utf-8"))
            f.read(8 + 8 + 16 + 4)
        return paths


def check_contents(folder: Path) -> list[str]:
    """Every file of the build, the pack's with "pck:" before them; exits on a forbidden one."""
    listed = [p.relative_to(folder).as_posix() for p in sorted(folder.rglob("*")) if p.is_file()]
    listed += ["pck:" + p for p in pack_files(folder / "PoliSim.pck")]
    bad = [p for p in listed if p.split("/")[-1] not in ALLOWED and any(mark in p for mark in FORBIDDEN)]
    if bad:
        sys.exit("the build carries what a release must not:\n  " + "\n  ".join(bad))
    return listed


def run_game(command: list[str], limit: int) -> subprocess.CompletedProcess:
    with tempfile.TemporaryDirectory(prefix="polisim_user_") as data:
        env = dict(os.environ, XDG_DATA_HOME=data, APPDATA=data)
        print("+", " ".join(command), flush=True)
        done = subprocess.run(command, capture_output=True, encoding="utf-8", errors="replace", timeout=limit, env=env)
    for stream in (done.stdout, done.stderr):
        if "SCRIPT ERROR" in stream or "Parse Error" in stream:
            print(stream[-3000:], file=sys.stderr)
            sys.exit("the game reported a script error")
    if done.returncode != 0:
        print(done.stdout[-3000:], done.stderr[-3000:], sep="\n", file=sys.stderr)
        sys.exit(f"exit code {done.returncode}")
    return done


def last_line(done: subprocess.CompletedProcess) -> str:
    """The last line the game printed. (A Windows game without a console may print nothing.)"""
    return (done.stdout.strip().splitlines() or ["(no output)"])[-1]


def check_executable(archive: Path, name: str) -> None:
    """Stage S46.1: the zip marks the Linux game as a program (unzip then keeps it runnable)."""
    with zipfile.ZipFile(archive) as z:
        mode = z.getinfo(name).external_attr >> 16
    if not mode & 0o111:
        sys.exit(f"{name} is not marked executable in {archive.name} (mode {mode:o})")
    print(f"{name}: mode {mode & 0o777:o} in {archive.name}")


def check_runs(godot: str, folder: Path, platform: str) -> None:
    """The exported game starts without a window, and plays the same game as the project."""
    exe = str(folder / PLATFORMS[platform][1])
    started = run_game([exe, "--headless", "--quit-after", "600", "--", "--scenario=models/uk/scenarios/2025.toml"], 300)
    print("the game started and closed:", last_line(started))
    with tempfile.TemporaryDirectory() as scratch:
        for scenario in ("models/uk2017/scenarios/2017_conservative.toml", "models/uk/scenarios/2025.toml"):
            args = [f"--scenario={scenario}", f"--months={MONTHS}"]
            ours = Path(scratch) / "exported.csv"
            theirs = Path(scratch) / "project.csv"
            done = run_game([exe, "--headless", "--", *args, f"--release-run={ours}"], 600)
            print("exported game:", last_line(done))
            done = run_game([godot, "--headless", "--path", str(ROOT / "client"), "--", *args, f"--release-run={theirs}"], 600)
            print("project:      ", last_line(done))
            if ours.read_text() != theirs.read_text():
                sys.exit(f"{scenario}: the exported game and the project differ")
            print(f"{scenario}: the same {len(ours.read_text().splitlines()) - 1} state hashes in the exported game and the project")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--godot", required=True, help="the Godot 4.7.2 executable (the editor)")
    parser.add_argument("--platform", choices=sorted(PLATFORMS), default=HOST_PLATFORM or None, required=not HOST_PLATFORM)
    parser.add_argument("--library", type=Path, help="the engine library built for the platform")
    parser.add_argument("--out", type=Path, default=ROOT / "dist")
    parser.add_argument("--check", action="store_true", help="check the contents, and run the game where it can run")
    args = parser.parse_args()
    platform = args.platform
    library = args.library or ROOT / "target" / "release" / PLATFORMS[platform][2]
    if not library.exists():
        sys.exit(f"{library} not found: build the engine library for {platform} first")
    release_files.get_templates(release_files.DESKTOP_TEMPLATES[platform])
    out = args.out.resolve()
    folder = out / f"PoliSim-{platform}"
    stage(out / f"{platform}-project", library=library, platform=platform)
    export(args.godot, out / f"{platform}-project", platform, folder)
    print(f"models and notices: {add_files(folder)} files")
    archive = out / f"PoliSim-{platform}.zip"
    archive.unlink(missing_ok=True)
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
        for path in sorted(folder.rglob("*")):
            if path.is_file():
                info = zipfile.ZipInfo.from_file(path, (Path(folder.name) / path.relative_to(folder)).as_posix())
                info.compress_type = zipfile.ZIP_DEFLATED
                if platform == "linux" and path.name == PLATFORMS[platform][1]:
                    # Stage S46.1: the game can be run once unpacked, wherever the zip was made.
                    info.create_system = 3
                    info.external_attr = (0o100755 << 16)
                with path.open("rb") as source:
                    z.writestr(info, source.read())
    for path in sorted(folder.iterdir()):
        size = sum(p.stat().st_size for p in path.rglob("*") if p.is_file()) if path.is_dir() else path.stat().st_size
        print(f"{size / 1e6:8.2f} MB  {path.name}")
    print(f"{archive.stat().st_size / 1e6:8.2f} MB  {archive}")
    if args.check:
        listed = check_contents(folder)
        print(f"contents: {len(listed)} files, none an editor, a note, a test or a golden")
        if platform == "linux":
            check_executable(archive, f"{folder.name}/{PLATFORMS[platform][1]}")
        if platform == HOST_PLATFORM:
            check_runs(args.godot, folder, platform)
        else:
            print(f"the {platform} game cannot run here; it was not started")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
