#!/usr/bin/env python3
"""Write assets/licenses/engine.txt: the licences of the open source libraries
built into the native engine, shown in the app under Settings > Open source
licences. Flutter lists the Dart packages there by itself, but not these.

Needs cargo and the engine's source (rust/aegis_core). Run it again after the
engine gains or loses a library:

    python tool/engine_licences.py           # write the file
    python tool/engine_licences.py --check   # only report libraries it misses
"""

import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ENGINE = ROOT / "rust" / "aegis_core"
OUT = ROOT / "assets" / "licenses" / "engine.txt"
TARGETS = (
    "aarch64-linux-android",
    "armv7-linux-androideabi",
    "x86_64-linux-android",
    "aarch64-apple-ios",
)
SEPARATOR = "-" * 80
STD = "Rust standard library"


def run(*args):
    return subprocess.run(
        args, cwd=ENGINE, check=True, capture_output=True, encoding="utf-8"
    ).stdout


def shipped():
    """(name, version) of every library linked into a build we ship."""
    found = set()
    for target in TARGETS:
        tree = run(
            "cargo", "tree", "-e", "normal,no-proc-macro", "--target", target,
            "--prefix", "none", "--format", "{p}",
        )
        for line in tree.splitlines():
            match = re.match(r"(\S+) v(\S+)", line)
            if match and match[1] != "aegis_core":
                found.add((match[1], match[2]))
    return found


def licence_text(package):
    folder = pathlib.Path(package["manifest_path"]).parent
    files = sorted(
        f for f in folder.iterdir()
        if f.is_file() and re.match(r"(?i)(licen[cs]e|copying|copyright|notice)", f.name)
    )
    expression = package["license"] or ""
    # Where a library offers a choice that includes MIT, take MIT. Otherwise
    # every licence file it carries applies.
    if "MIT" in expression and " AND " not in expression:
        files = [f for f in files if re.search(r"(?i)mit", f.name)] or files
    if not files:
        sys.exit(f"{package['name']}: no licence file ({expression})")
    texts = (f.read_text(encoding="utf-8").replace("\r\n", "\n") for f in files)
    return "\n\n".join(text.strip("\n").rstrip() for text in texts)


def entries():
    metadata = json.loads(run("cargo", "metadata", "--format-version", "1"))
    packages = {(p["name"], p["version"]): p for p in metadata["packages"]}
    by_text = {}
    for key in sorted(shipped()):
        by_text.setdefault(licence_text(packages[key]), set()).add(key[0])
    sysroot = pathlib.Path(run("rustc", "--print", "sysroot").strip())
    std = next(sysroot.glob("share/doc/**/LICENSE-MIT"))
    text = std.read_text(encoding="utf-8").replace("\r\n", "\n").strip()
    by_text.setdefault(text, set()).add(STD)
    return sorted((sorted(names), text) for text, names in by_text.items())


def listed():
    blocks = OUT.read_text(encoding="utf-8").split(f"\n{SEPARATOR}\n")
    return {name for b in blocks for name in b.split("\n\n", 1)[0].split("\n")}


if sys.argv[1:] == ["--check"]:
    missing = sorted({name for name, _ in shipped()} - listed())
    if missing:
        sys.exit(
            f"{OUT.name} misses {', '.join(missing)}: "
            "run python tool/engine_licences.py"
        )
else:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(
        f"\n{SEPARATOR}\n".join(
            "\n".join(names) + "\n\n" + text for names, text in entries()
        ) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    print(f"{OUT.relative_to(ROOT)}: {len(listed())} libraries")
