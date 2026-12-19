"""Build the game for a web browser: a folder and a zip ready for itch.io.

    python3 tools/build_web.py --godot PATH_TO_GODOT

It writes dist/web/ (index.html at the top) and dist/PoliSim-web.zip. It needs:
  - nightly Rust with rust-src and the wasm32-unknown-emscripten target
      rustup toolchain install nightly --profile minimal --component rust-src \\
          --target wasm32-unknown-emscripten
  - Emscripten 4.0.20 (the version Godot 4.7's web templates are built with), active
      git clone --branch 4.0.20 https://github.com/emscripten-core/emsdk
      emsdk/emsdk install 4.0.20 && emsdk/emsdk activate 4.0.20
      source emsdk/emsdk_env.sh
  - Godot 4.7.2 (tools/get_godot.py). Its web templates are downloaded on the first run (about
    1.3 GB, checked against the release's SHA-512 sums) unless they are already installed.

Steps: the engine library as WebAssembly (with threads), a copy of the game project with that
library and an archive of the files the two UK games read (client/scripts/web_files.gd writes
them out in the browser), Godot's web export, then the zip. Options: --jobs for cargo,
--toolchain for a given nightly (as nightly-2026-12-19), --out for another folder,
--skip-engine to reuse the last library built.

The game needs cross-origin isolation (it uses threads, and the engine library is loaded as an
extension): serve it with "Cross-Origin-Opener-Policy: same-origin" and
"Cross-Origin-Embedder-Policy: require-corp". On itch.io, tick "SharedArrayBuffer support".
docs/S45-PLAN.md has the upload steps.
"""

from __future__ import annotations

import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION = "4.7.2-stable"
EMSCRIPTEN = "4.0.20"
TARGET = "wasm32-unknown-emscripten"
TEMPLATES = Path.home() / ".local" / "share" / "godot" / "export_templates" / VERSION.replace("-", ".")
RELEASES = f"https://github.com/godotengine/godot/releases/download/{VERSION}"

# The flags of the godot-rust book's page on exporting to the web, with threads. Panics abort:
# the web templates are built without exceptions, so the library must not need them.
RUSTFLAGS = " ".join([
    "-C link-args=-pthread",
    "-C target-feature=+atomics",
    "-C link-args=-sSIDE_MODULE=2",
    "-C llvm-args=-enable-emscripten-cxx-exceptions=0",
    "-C panic=abort",
    "-Z default-visibility=hidden",
    "-Z link-native-libraries=no",
])

# What a player's game reads: the two UK models (with their scenarios, cabinets, parties and
# events) and the notices. Notes, goldens, the hindcast and test scenarios stay out.
MODELS = ("models/uk", "models/uk2017")
LEFT_OUT_DIRS = {"golden", "hindcast"}
LEFT_OUT_SCENARIOS = {"dog_licence.toml", "wealth_tax.toml"}  # they load test mods

# The export. Threads: each is a web worker from a pool made when the page loads. Godot keeps
# four for itself; the engine's own run to eight at once (the game, the effects table and its two
# helpers, a forecast, next month, a question's answers, a month without its bills). A thread
# asked for beyond the pool starts only when the page's main thread is free, and closing a game
# waits on the main thread for the engine's threads: so the pool holds them all, with room over.
PRESET = """[preset.0]

name="Web"
platform="Web"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="game_files.zip"
exclude_filter=""
export_path=""
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=true
variant/thread_support=true
threads/emscripten_pool_size=16
threads/godot_pool_size=4
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
"""


def run(command: list[str], **kw) -> None:
    print("+", " ".join(command), flush=True)
    subprocess.run(command, check=True, **kw)


def build_engine(jobs: int, toolchain: str) -> Path:
    emcc = shutil.which("emcc")
    if emcc is None:
        sys.exit("emcc not found: activate Emscripten %s (see the top of this file)" % EMSCRIPTEN)
    version = subprocess.run([emcc, "--version"], capture_output=True, text=True).stdout.splitlines()[0]
    if f" {EMSCRIPTEN} " not in version + " ":
        sys.exit(f"Emscripten {EMSCRIPTEN} is needed (Godot 4.7's web templates); found: {version}")
    env = dict(os.environ, RUSTFLAGS=RUSTFLAGS)
    run(["cargo", f"+{toolchain}", "build", "--release", "-p", "polisim-godot", f"-j{jobs}",
         "-Zbuild-std=std,panic_abort", "--target", TARGET], cwd=ROOT, env=env)
    return ROOT / "target" / TARGET / "release" / "polisim_godot.wasm"


def get_templates() -> None:
    wanted = ["web_dlink_release.zip", "web_dlink_debug.zip"]
    if all((TEMPLATES / name).exists() for name in wanted):
        return
    archive_name = f"Godot_v{VERSION}_export_templates.tpz"
    print(f"downloading {archive_name} (about 1.3 GB)", flush=True)
    with urllib.request.urlopen(f"{RELEASES}/SHA512-SUMS.txt", timeout=300) as response:
        sums = response.read().decode()
    expected = next(line.split()[0] for line in sums.splitlines() if line.endswith(" " + archive_name))
    TEMPLATES.mkdir(parents=True, exist_ok=True)
    archive = TEMPLATES / (archive_name + ".part")
    digest = hashlib.sha512()
    with urllib.request.urlopen(f"{RELEASES}/{archive_name}", timeout=600) as response, archive.open("wb") as out:
        while chunk := response.read(1 << 20):
            digest.update(chunk)
            out.write(chunk)
    if digest.hexdigest() != expected:
        archive.unlink()
        sys.exit(f"{archive_name}: checksum does not match the release's SHA512-SUMS.txt")
    with zipfile.ZipFile(archive) as z:
        for name in z.namelist():
            base = name.rsplit("/", 1)[-1]
            if name.startswith("templates/") and (base.startswith("web_dlink") or base == "version.txt"):
                (TEMPLATES / base).write_bytes(z.read(name))
    archive.unlink()


def game_files(to: Path) -> int:
    """The archive of the files the games read; a fixed date on each entry, so the same files
    give the same archive."""
    count = 0
    with zipfile.ZipFile(to, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        files = [ROOT / "THIRD-PARTY-NOTICES.md"]
        for model in MODELS:
            for path in sorted((ROOT / model).rglob("*")):
                parts = set(path.relative_to(ROOT / model).parts)
                if not path.is_file() or path.suffix == ".md" or parts & LEFT_OUT_DIRS:
                    continue
                if path.parent.name == "scenarios" and path.name in LEFT_OUT_SCENARIOS:
                    continue
                files.append(path)
        for path in files:
            info = zipfile.ZipInfo(path.relative_to(ROOT).as_posix(), date_time=(2025, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, path.read_bytes())
            count += 1
    return count


def stage(project: Path, library: Path) -> None:
    if project.exists():
        shutil.rmtree(project)
    ignore = shutil.ignore_patterns("tests", ".godot", "*.so", "*.dll", "*.dylib", "*.tmp")
    shutil.copytree(ROOT / "client", project, ignore=ignore)
    (project / "bin").mkdir(exist_ok=True)
    shutil.copy2(library, project / "bin" / "polisim_godot.wasm")
    # The editor that exports the game checks its scripts against the engine's classes, which it
    # knows only from a library it can load: the desktop one, when there is one (it is not
    # exported). Without it the export still works, with parse errors printed.
    desktop = ROOT / "client" / "bin" / "libpolisim_godot.so"
    if desktop.exists() and sys.platform.startswith("linux"):
        shutil.copy2(desktop, project / "bin" / desktop.name)
    print(f"game_files.zip: {game_files(project / 'game_files.zip')} files")
    (project / "export_presets.cfg").write_text(PRESET)


def export(godot: str, project: Path, web: Path) -> None:
    command = [godot, "--headless", "--path", str(project), "--import"]
    # As tools/build_client.py: a first import may abort while quitting; the second is the check.
    if subprocess.run(command, capture_output=True, timeout=900).returncode != 0:
        run(command, timeout=900, stdout=subprocess.DEVNULL)
    if web.exists():
        shutil.rmtree(web)
    web.mkdir(parents=True)
    run([godot, "--headless", "--path", str(project), "--export-release", "Web", str(web / "index.html")], timeout=900)
    if not (web / "polisim_godot.wasm").exists() and not any(web.glob("*polisim_godot*.wasm")):
        sys.exit("the export holds no engine library")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--godot", required=True, help="the Godot 4.7.2 executable")
    parser.add_argument("--out", type=Path, default=ROOT / "dist")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--toolchain", default="nightly", help="the nightly Rust to build with (CI pins one)")
    parser.add_argument("--skip-engine", action="store_true", help="use the library built last time")
    args = parser.parse_args()
    library = ROOT / "target" / TARGET / "release" / "polisim_godot.wasm"
    if not args.skip_engine:
        library = build_engine(args.jobs, args.toolchain)
    if not library.exists():
        sys.exit(f"{library} not found")
    get_templates()
    out = args.out.resolve()
    project = out / "web-project"
    web = out / "web"
    stage(project, library)
    export(args.godot, project, web)
    archive = out / "PoliSim-web.zip"
    archive.unlink(missing_ok=True)
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
        for path in sorted(web.rglob("*")):
            if path.is_file():
                z.write(path, path.relative_to(web).as_posix())
    for path in sorted(web.iterdir()):
        print(f"{path.stat().st_size / 1e6:8.2f} MB  {path.name}")
    print(f"{archive.stat().st_size / 1e6:8.2f} MB  {archive}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
