"""Offline access to the same chapter records consumed by DialogueCatalog."""
import json
from pathlib import Path
from functools import lru_cache
from copy import deepcopy

DATA = Path(__file__).resolve().parents[1] / "assets/data"


@lru_cache(maxsize=1)
def records():
    manifest = json.loads((DATA / "dialogue_catalog.json").read_text(encoding="utf8"))
    assert manifest["version"] == 2
    result = {}
    for path in manifest["chapters"]:
        chapter = json.loads((DATA.parent.parent / path.removeprefix("res://")).read_text(encoding="utf8"))
        assert chapter["version"] == 2
        for record in chapter["records"]:
            key = record["id"]
            assert key not in result, f"Duplicate dialogue record {key}"
            result[key] = record
    return result


def materialize(value):
    if isinstance(value, dict):
        if set(value) == {"$record"}:
            record = records()[value["$record"]]
            assert record["kind"] != "table"
            return deepcopy(record["data"])
        return {k: materialize(v) for k, v in value.items()}
    if isinstance(value, list):
        return [materialize(v) for v in value]
    return value


def document(key):
    return materialize(records()["table/" + key]["data"])


def read_data(key):
    """Read a registered dialogue table, or independent non-dialogue data."""
    if "table/" + key in records():
        return document(key)
    return json.loads((DATA / (key + ".json")).read_text(encoding="utf8"))


def active_tables():
    return [k.removeprefix("table/") for k, r in records().items()
            if r["kind"] == "table" and r["status"] == "active"]
