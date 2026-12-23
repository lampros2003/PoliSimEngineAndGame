#!/usr/bin/env python3
"""Make the folder that GitHub Pages serves, from the web build.

Usage: python tools/web/make_site.py dist/web site

Pages cannot send the two headers the game needs (see tools/build_web.py). The open
coi-serviceworker script (MIT, Guido Zuidhof) adds them in the browser: the page loads it first,
it registers itself and reloads the page once.
"""
import pathlib
import shutil
import sys

HERE = pathlib.Path(__file__).resolve().parent
TAG = '<script src="coi-serviceworker.js"></script>'


def main() -> int:
    src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(src, out)
    for name in ("coi-serviceworker.js", "coi-serviceworker-LICENSE.txt"):
        shutil.copy(HERE / name, out / name)
    page = out / "index.html"
    text = page.read_text(encoding="utf-8")
    if "<head>" not in text:
        print("make_site: index.html has no <head>", file=sys.stderr)
        return 1
    page.write_text(text.replace("<head>", "<head>\n\t\t" + TAG, 1), encoding="utf-8")
    (out / ".nojekyll").write_text("", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
