"""Prepare a GitHub Pages site from docs/ and its versioned Godot Web exports."""

import hashlib
import json
import re
import shutil
import sys
import tempfile
from datetime import date
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"


def read_build(folder):
    config = folder / "build.json"
    try:
        data = json.loads(config.read_text(encoding="utf-8-sig"))
    except (OSError, UnicodeError, json.JSONDecodeError) as error:
        raise ValueError(f"Could not read {config}: {error}") from error

    if not isinstance(data, dict):
        raise ValueError(f"Expected a JSON object in {config}")
    version = data.get("version")
    info = data.get("info", "")
    release_date = data.get("date")
    build_type = data.get("type", "stable")
    archived = data.get("archived", False)
    if not isinstance(version, str) or not version.strip():
        raise ValueError(f"Expected a non-empty version in {config}")
    if not isinstance(info, str):
        raise ValueError(f"Expected info to be a text string in {config}")
    if build_type not in ("stable", "experiment", "test"):
        raise ValueError(f"Expected type to be stable, experiment or test in {config}")
    if not isinstance(archived, bool):
        raise ValueError(f"Expected archived to be true or false in {config}")
    try:
        if date.fromisoformat(release_date).isoformat() != release_date:
            raise ValueError
    except (TypeError, ValueError) as error:
        raise ValueError(f"Expected a valid date in YYYY-MM-DD format in {config}") from error

    return {
        "folder": folder.name, "version": version.strip(), "info": info, "date": release_date,
        "type": build_type, "archived": archived,
    }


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
    catalog = [read_build(folder) for folder in sources.glob("*/")]
    catalog.sort(key=lambda build: (build["date"], build["folder"]), reverse=True)
    for build in catalog:
        publish_export(sources / build["folder"], builds)
    (builds / "manifest.json").write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8",
    )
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
