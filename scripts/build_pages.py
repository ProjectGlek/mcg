"""Prepare a GitHub Pages site from docs/ and its versioned Godot Web exports."""

import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
VERSION = re.compile(r"v?(\d+(?:\.\d+)*)")


def publication_date(entry):
    # A fresh checkout changes file mtimes. Use the first commit of this export.
    history = subprocess.check_output(
        ["git", "log", "--follow", "--diff-filter=A", "--format=%cI", "--",
         entry.relative_to(ROOT).as_posix()], cwd=ROOT, text=True,
    ).splitlines()
    if history:
        return datetime.fromisoformat(history[-1]).astimezone(timezone.utc).date().isoformat()
    return datetime.fromtimestamp(entry.stat().st_mtime, timezone.utc).date().isoformat()


def publish_export(source, builds):
    entry = source / "index.html"
    required = [entry, source / "index.wasm", source / "index.pck", source / "index.js"]
    for file in required:
        if not file.is_file():
            raise ValueError(f"Incomplete Godot Web export: missing {file}")

    wasm = source / "index.wasm"
    with wasm.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    shared = builds / "_engine" / f"{digest}.wasm"
    shared.parent.mkdir(exist_ok=True)
    if not shared.exists():
        shutil.copyfile(wasm, shared)

    # Preserve every build's shell, game data and matching JS/worklets. Only the
    # main engine binary gets a shared URL, independently of those other files.
    dest = builds / source.name
    def skip_shared_engine(directory, names):
        return {"index.wasm"} if Path(directory) == source else set()

    shutil.copytree(source, dest, ignore=skip_shared_engine)
    html = entry.read_text(encoding="utf-8")
    head = re.search(r"<head\b[^>]*>", html, re.IGNORECASE)
    if not head:
        raise ValueError(f"Missing HTML head in {entry}")
    redirect = f'<script src="../../scripts/build-wasm.js" data-shared="../_engine/{shared.name}"></script>'
    (dest / entry.name).write_text(html[:head.end()] + "\n" + redirect + html[head.end():], encoding="utf-8")
    return {"version": source.name, "date": publication_date(entry)}


def build_site(output):
    def skip_local_files(directory, names):
        ignored = {".obsidian", "desktop.ini"}
        if Path(directory) == DOCS:
            ignored.add("builds")
        return ignored

    shutil.copytree(DOCS, output, ignore=skip_local_files)
    builds = output / "builds"
    builds.mkdir()
    sources = DOCS / "builds"
    releases = []
    for folder in sources.glob("*/"):
        match = VERSION.fullmatch(folder.name)
        if not match:
            raise ValueError(f"Expected a build folder such as v0.4, got {folder.name!r}")
        releases.append((tuple(map(int, match[1].split("."))), folder))
    releases.sort(reverse=True)
    catalog = [publish_export(folder, builds) for _, folder in releases]
    (builds / "manifest.json").write_text(json.dumps(catalog, indent=2) + "\n", encoding="utf-8")
    return len(catalog)


def prepare_site(output):
    if output.resolve().is_relative_to(DOCS):
        raise ValueError("Output must be outside docs/")
    if output.exists() and any(output.iterdir()):
        raise ValueError(f"Choose an empty output directory: {output}")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".mcg-pages-", dir=output.parent) as work:
        stage = Path(work) / "site"
        count = build_site(stage)
        if output.exists():
            output.rmdir()  # Only an empty, explicitly selected destination.
        stage.rename(output)
    print(f"{count} builds in {output}")


if __name__ == "__main__":
    destination = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(tempfile.mkdtemp(prefix="mcg-pages-"))
    prepare_site(destination.resolve())
