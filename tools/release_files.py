"""What every build for players carries, in one place.

The web build (tools/build_web.py) packs these files into the game; the desktop builds
(tools/build_desktop.py) put them in a folder beside the executable. Both download Godot's
export templates through `get_templates`.
"""

from __future__ import annotations

import hashlib
import os
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION = "4.7.2-stable"


def _godot_data() -> Path:
    """Where Godot's editor keeps its data, export templates included, on this system."""
    if sys.platform == "win32":
        return Path(os.environ.get("APPDATA", Path.home() / "AppData" / "Roaming")) / "Godot"
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Application Support" / "Godot"
    return Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share") / "godot"


TEMPLATES = _godot_data() / "export_templates" / VERSION.replace("-", ".")
RELEASES = f"https://github.com/godotengine/godot/releases/download/{VERSION}"

# What a player's game reads: the two UK models (with their scenarios, cabinets, parties and
# events) and the notices. Notes, goldens, the hindcast and test scenarios stay out.
MODELS = ("models/uk", "models/uk2017")
LEFT_OUT_DIRS = {"golden", "hindcast"}
LEFT_OUT_SCENARIOS = {"dog_licence.toml", "wealth_tax.toml"}  # they load test mods
NOTICES = "THIRD-PARTY-NOTICES.md"

# The templates each build needs, by the name of the file inside Godot's templates archive.
WEB_TEMPLATES = ("web_dlink_release.zip", "web_dlink_debug.zip")
DESKTOP_TEMPLATES = {
    "linux": ("linux_release.x86_64",),
    "windows": ("windows_release_x86_64.exe", "windows_release_x86_64_console.exe"),
    "macos": ("macos.zip",),
}


# The head of an export preset, the same for every platform.
PRESET = """[preset.0]

name="{name}"
platform="{name}"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="{include}"
exclude_filter=""
export_path=""
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.0.options]

custom_template/debug=""
custom_template/release=""
"""


def run(command: list[str], **kw) -> subprocess.CompletedProcess:
    """Runs a command, printed first; one that fails stops the build."""
    print("+", " ".join(command), flush=True)
    return subprocess.run(command, check=True, **kw)


def preset(platform: str, options: str, include: str = "") -> str:
    """The export preset for one of Godot's platforms, with the platform's own `options` last."""
    return PRESET.format(name=platform, include=include) + options


def game_files() -> list[Path]:
    """The files a player's game reads, as paths under ROOT, in a fixed order."""
    files = [ROOT / NOTICES]
    for model in MODELS:
        for path in sorted((ROOT / model).rglob("*")):
            parts = set(path.relative_to(ROOT / model).parts)
            if not path.is_file() or path.suffix == ".md" or parts & LEFT_OUT_DIRS:
                continue
            if path.parent.name == "scenarios" and path.name in LEFT_OUT_SCENARIOS:
                continue
            files.append(path)
    return files


def get_templates(wanted: tuple[str, ...] | list[str]) -> None:
    """Puts the named templates where Godot looks for them. When one is missing, it downloads
    the release's templates archive (about 1.3 GB), checks it against the release's SHA-512
    sums, and keeps only the named ones from it."""
    if all((TEMPLATES / name).exists() for name in wanted):
        return
    keep = set(wanted) | {"version.txt"}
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
        raise SystemExit(f"{archive_name}: checksum does not match the release's SHA512-SUMS.txt")
    with zipfile.ZipFile(archive) as z:
        for name in z.namelist():
            base = name.rsplit("/", 1)[-1]
            if name.startswith("templates/") and base in keep:
                with z.open(name) as source, (TEMPLATES / base).open("wb") as target:
                    while chunk := source.read(1 << 20):
                        target.write(chunk)
    archive.unlink()
    missing = [name for name in wanted if not (TEMPLATES / name).exists()]
    if missing:
        raise SystemExit("the templates archive lacks " + ", ".join(missing))
