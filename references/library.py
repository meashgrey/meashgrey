#!/usr/bin/env python3
"""Export and restore the Ferref bibliography and its collections."""

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent
BIBLIOGRAPHY = ROOT / "library.bib"
COLLECTIONS = ROOT / "collections.json"


def ferref_json(*args, env=None):
    result = subprocess.run(
        ["ferref", *args], env=env, stdout=subprocess.PIPE, text=True
    )
    if result.returncode and result.stdout:
        print(result.stdout, file=sys.stderr, end="")
    result.check_returncode()
    return json.loads(result.stdout)


def export_library():
    paths = ferref_json("collection", "ls", "--json")
    collections = {}
    for collection in paths:
        path = collection["path"]
        entries = ferref_json("list", "--json", f"--collection={path}")
        collections[path] = sorted(entry["cite_key"] for entry in entries)

    with TemporaryDirectory(dir=ROOT) as staging:
        bibliography = Path(staging) / BIBLIOGRAPHY.name
        manifest = Path(staging) / COLLECTIONS.name
        subprocess.run(
            ["ferref", "export", "--biblatex", "--out", str(bibliography)], check=True
        )
        text = bibliography.read_text(encoding="utf-8")
        bibliography.write_text(
            "\n".join(line.rstrip() for line in text.split("\n")), encoding="utf-8"
        )
        manifest.write_text(
            json.dumps(collections, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
            encoding="utf-8",
        )
        bibliography.replace(BIBLIOGRAPHY)
        manifest.replace(COLLECTIONS)


def import_library():
    collections = json.loads(COLLECTIONS.read_text(encoding="utf-8"))
    with TemporaryDirectory() as preview:
        env = dict(os.environ, FERREF_HOME=preview)
        ferref_json("import", "--json", str(BIBLIOGRAPHY), env=env)
        source = ferref_json("list", "--json", env=env)

    known_keys = {entry["cite_key"] for entry in source}
    collection_keys = {key for members in collections.values() for key in members}
    unknown_keys = collection_keys - known_keys
    if unknown_keys:
        missing = ", ".join(sorted(unknown_keys))
        raise ValueError(f"Collection entries missing from the bibliography: {missing}")

    result = ferref_json("import", "--json", str(BIBLIOGRAPHY))
    entries = ferref_json("list", "--json")
    by_key = {entry["cite_key"]: entry for entry in entries}
    by_doi = {entry["doi"].lower(): entry for entry in entries if entry["doi"]}

    resolved = {}
    for entry in source:
        key, doi = entry["cite_key"], entry["doi"]
        target = by_doi.get(doi.lower()) if doi else None
        if target is None:
            target = by_key.get(key)
            if target is None or (doi and target["doi"]):
                raise ValueError(f"Cannot match bibliography entry {key!r} in the target library")
        resolved[key] = target

    for entry in source:
        target = resolved[entry["cite_key"]]
        for tag in sorted(set(entry["tags"]) - set(target["tags"])):
            ferref_json("tag", "--json", "--", target["cite_key"], tag)

    for path, members in collections.items():
        ferref_json("collection", "new", "--json", "--", path)
        for key in members:
            ferref_json("collection", "add", "--json", "--", path, resolved[key]["cite_key"])

    print(
        f'Imported {result["imported"]} entries, reused {result["skipped"]}, '
        f'restored tags and {len(collections)} collections.'
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("export", "import"))
    args = parser.parse_args()
    try:
        if args.action == "export":
            export_library()
        else:
            import_library()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Ferref {args.action} failed: {error}")


if __name__ == "__main__":
    main()
