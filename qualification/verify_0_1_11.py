"""Verify the frozen two-tool update and, optionally, the disposable ReaPack receipt."""
import argparse
from collections import Counter
import hashlib
from pathlib import Path
import re
import sqlite3
import subprocess
import xml.etree.ElementTree as ET

import yaml

from verify_0_1_10 import DISPOSABLE, ROOT, SOURCE, check, git_blob

VERSION = "0.1.11"
PREVIOUS = "55b235ebe9afe82e53895d529e02cddb308f792f"
SOURCE_COMMIT = "1ed1a1b3453bcaab2f511e8a4a52756635ab1637"
CHANGED_LUA = {
    "scr/docx_import_tool.lua",
    "scr/elevenlabs_tool.lua",
    "scr/modules-neurocast/ReaperX_import_Dialogue.lua",
    "scr/modules-neurocast/docx_import_tool_languages.lua",
    "scr/modules-neurocast/elevenlabs_tool_languages.lua",
}
MANUALS = {
    "scr/manuals/2026-09-28_elevenlabs_tool_manual_ru.html": 31,
    "scr/manuals/2026-10-05_docx_import_tool_manual_ru.html": 11,
}
RAW_BASE = "https://raw.githubusercontent.com/Logutin/reaper-reapack-neurocast-tools/"


def validate_payload():
    manifest = yaml.safe_load((ROOT / "release-manifest.yml").read_bytes())
    original = yaml.safe_load(git_blob(ROOT, PREVIOUS, "release-manifest.yml"))
    lock = yaml.safe_load((ROOT / "release-source-lock.yml").read_bytes())
    check(manifest["package"]["version"] == lock["package"]["version"] == VERSION, "package version")
    check(manifest["source"]["commit"] == lock["tracked_lua"]["commit"] ==
          lock["tracked_assets"]["commit"] == SOURCE_COMMIT, "release source pins")
    check(set(lock["tracked_lua"]["byte_exact_changed_files"]) == CHANGED_LUA, "changed Lua list")
    check(manifest["entrypoints"] == original["entrypoints"] and len(manifest["entrypoints"]) == 14, "action roots")
    check(len(manifest["payload"]) == len(original["payload"]) == 79, "common package inventory")
    items_changed, counts = set(), Counter()
    for item, old in zip(manifest["payload"], original["payload"], strict=True):
        name = item["source"].removeprefix("auphonic-mt:")
        path = item.get("package_source", item["destination"])
        body = (ROOT / path).read_bytes()
        baseline = git_blob(ROOT, PREVIOUS, path)
        allowed = {"size_bytes", "sha256"} if name in MANUALS else set()
        check({k: v for k, v in old.items() if k not in allowed} ==
              {k: v for k, v in item.items() if k not in allowed}, "inventory: " + path)
        counts.update(item["platforms"])
        if body != baseline:
            items_changed.add(name)
        if name in CHANGED_LUA or name in MANUALS:
            check(body == git_blob(SOURCE, SOURCE_COMMIT, name), "exact new source: " + path)
        if name in MANUALS:
            check(len(body) == item["size_bytes"] and hashlib.sha256(body).hexdigest() == item["sha256"],
                  "manual checksum: " + path)
            artwork = rb'data:image/[^;]+;base64,([A-Za-z0-9+/=]+)'
            images = re.findall(artwork, body)
            check(len(images) == MANUALS[name] and images == re.findall(artwork, baseline), "original manual images")
        if path.endswith(".lua"):
            subprocess.run(["luac", "-p", str(ROOT / path)], check=True, capture_output=True)
    check(items_changed == CHANGED_LUA | MANUALS.keys(), "only seven owned files changed")
    for record in lock["tracked_assets"]["files"]:
        body = (ROOT / record["destination"]).read_bytes()
        check(body == git_blob(SOURCE, SOURCE_COMMIT, record["source_path"]) and len(body) == record["size_bytes"] and
              hashlib.sha256(body).hexdigest() == record["sha256"], "manual lock: " + record["source_path"])
    check(counts == {"win64": 77, "darwin64": 71, "darwin-arm64": 71}, "platform counts")
    metadata = "Neurocast_Tools/index.lua"
    new = (ROOT / metadata).read_text(encoding="utf-8")
    old = git_blob(ROOT, PREVIOUS, metadata).decode().replace("\r\n", "\n")
    check("-- @version " + VERSION + "\n" in new and new.split("-- @provides\n")[1] ==
          old.split("-- @provides\n")[1], "same registered files and actions")
    print("PASS 7 exact changed source files, 72 preserved payloads, manual images, Lua syntax and 219 platform records.")
    return manifest


def validate_index(path, candidate):
    old_root = ET.fromstring(git_blob(ROOT, PREVIOUS, "index.xml"))
    root = ET.parse(path).getroot()
    packages = root.findall("./category/reapack")
    check(root.get("name") == old_root.get("name") and len(packages) == 1, "one named package")
    rows = packages[0].findall("version")
    by_name = {v.get("name"): v for v in rows}
    previous_versions = old_root.findall(".//version")
    check(len(by_name) == len(rows) == len(previous_versions) + 1 == 11, "11 unique versions")
    for old in previous_versions:
        current = by_name[old.get("name")]
        old.tail = current.tail = None
        check(ET.tostring(current) == ET.tostring(old), "historical version: " + str(old.get("name")))
    def records(version, commit):
        prefix = RAW_BASE + commit + "/"
        records = Counter()
        for row in version.findall("source"):
            url = row.text or ""
            check(url.startswith(prefix), "immutable source URL: " + str(row.get("file")))
            records[(tuple(sorted(row.attrib.items())), url.removeprefix(prefix))] += 1
        return records
    previous = by_name["0.1.10"]
    old_commit = previous.findtext("source").removeprefix(RAW_BASE).split("/", 1)[0]
    actual = records(by_name[VERSION], candidate)
    check(sum(actual.values()) == 219 and actual == records(previous, old_commit), "distribution URLs and roles")
    print("PASS candidate feed: 219 immutable source records; all 10 previous versions preserved.")


def validate_installed(manifest):
    expected = {}
    kb = (DISPOSABLE / "reaper-kb.ini").read_text(encoding="utf-8").replace("\\", "/").splitlines()
    for item in manifest["payload"]:
        if "win64" not in item["platforms"]:
            continue
        dest = item["destination"]
        path = dest if item["role"] == "extension" else "Scripts/Neurocast Tools/" + dest
        action = item["role"] == "main_action"
        expected[path] = action
        check((DISPOSABLE / path).read_bytes() == (ROOT / item.get("package_source", dest)).read_bytes(),
              "installed bytes: " + path)
        if action:
            rows = [line.split() for line in kb if line.startswith("SCR ") and path.removeprefix("Scripts/") in line]
            check(len(rows) == 1 and rows[0][2] == "0", "exactly-once Main action: " + path)
    database = (DISPOSABLE / "ReaPack/registry.db").as_uri() + "?mode=ro"
    with sqlite3.connect(database, uri=True) as db:
        packages = db.execute("SELECT id,version FROM entries WHERE remote='Neurocast Tools' AND category='Neurocast_Tools' AND package='index.lua'").fetchall()
        check(len(packages) == 1 and packages[0][1] == VERSION, "installed version")
        entries = db.execute("SELECT path,main FROM files WHERE entry=?", (packages[0][0],)).fetchall()
    check(len(entries) == 77 and {path: bool(main) for path, main in entries} == expected, "installed receipt files")
    print("PASS disposable 0.1.11 receipt, 77 exact installed files and 14 Main actions.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--index", type=Path)
    parser.add_argument("--candidate")
    parser.add_argument("--installed", action="store_true")
    args = parser.parse_args()
    manifest = validate_payload()
    if args.index:
        check(args.candidate and re.fullmatch(r"[a-f0-9]{40}", args.candidate), "full candidate commit required")
        validate_index(args.index, args.candidate)
    if args.installed:
        validate_installed(manifest)
