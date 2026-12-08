#!/usr/bin/env python3
"""
Write the VCMI preset that activates the mod under test, its submods and its dependencies.

vcmiserver loads only what the preset lists, and a mod whose dependency is missing from it
is dropped without a word on stderr - so a preset holding just the mod itself makes the
dummy-run pass while validating nothing.

Usage: write_mod_preset.py <mod-id> [preset-path] [--root .]
"""

import argparse
import json
from pathlib import Path

from install_mod_dependencies import iter_depends_values
from mod_metadata_common import find_mods, load_jsonc, mod_json_path

DEFAULT_PRESET = Path.home() / ".config/vcmi/modSettings.json"


def dependency_ids(root: Path) -> set:
    """Every id referenced by a `depends` anywhere in the mod tree, submod ids included."""
    ids = set()
    for mod_dir, _ in find_mods(root):
        for value in iter_depends_values(load_jsonc(mod_json_path(mod_dir))):
            if isinstance(value, str):
                ids.add(value)
            elif isinstance(value, (list, dict)):
                ids.update(dep for dep in value if isinstance(dep, str))
    return ids


def build_preset(root: Path, mod_id: str, excluded=(), without_hota=False, without_courtyard=False) -> dict:
    # Explicit exclusions and hard HotA dependencies must be evaluated on the
    # same tree. Do not silently drop non-HotA content in a baseline test.
    manifests = {".".join(segments): load_jsonc(mod_json_path(mod_dir))
                 for mod_dir, segments in find_mods(root)}
    if "" not in manifests:
        raise ValueError("Missing root mod manifest")
    mod_id = mod_id.lower()
    excluded = {item.lower() for item in excluded}
    unknown = excluded - (manifests.keys() - {""})
    if unknown:
        raise ValueError(f"Unknown excluded submods: {sorted(unknown)}")

    def deps(manifest):
        result = set()
        for value in iter_depends_values(manifest):
            if isinstance(value, str):
                result.add(value.lower())
            elif isinstance(value, (list, dict)):
                result.update(dep.lower() for dep in value if isinstance(dep, str))
        return result

    requirements = {key: deps(data) for key, data in manifests.items()}
    def disabled(key):
        return bool(key) and any(key == item or key.startswith(item + ".") for item in excluded)

    excluded_roots = set()
    if without_hota:
        excluded_roots.add("hota")
    if without_courtyard:
        excluded_roots.add("courtyard")
    if excluded_roots:
        for key, required in requirements.items():
            if any(dep.partition(".")[0] in excluded_roots for dep in required):
                if not key:
                    raise ValueError("Root mod requires an excluded external mod; baseline impossible")
                excluded.add(key)
    # A local dependency on an excluded child is also unsatisfied. Close
    # over these dependencies and their descendants until stable.
    changed = True
    while changed:
        changed = False
        for key, required in requirements.items():
            if disabled(key):
                continue
            if any(dep.startswith(mod_id + ".") and disabled(dep[len(mod_id)+1:])
                   for dep in required):
                if not key:
                    raise ValueError("Root mod depends on excluded content")
                excluded.add(key)
                changed = True

    submods = {key: not disabled(key) for key in manifests if key}
    settings = {mod_id: submods} if submods else {}
    roots = set()
    for key, required in requirements.items():
        if disabled(key):
            continue
        for dep in required:
            dep_root, _, submod = dep.partition(".")
            if dep_root in (mod_id, "vcmi", "core"):
                continue
            roots.add(dep_root)
            if submod:
                settings.setdefault(dep_root, {})[submod] = True
    if excluded_roots & roots:
        raise ValueError("Unexpected excluded external dependency in baseline preset")
    mods = ["vcmi", "core", mod_id] + sorted(roots)
    return {"activePreset": "default", "presets": {"default": {"mods": mods, "settings": settings}}}


def main() -> None:
    parser = argparse.ArgumentParser(description="Write a VCMI mod preset for CI.")
    parser.add_argument("mod_id")
    parser.add_argument("preset", nargs="?", type=Path, default=DEFAULT_PRESET)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--exclude", action="append", default=[], help="Disable a submod by relative ID")
    parser.add_argument("--without-hota", action="store_true", help="Disable HotA-dependent content and omit HotA from the preset")
    parser.add_argument("--without-courtyard", action="store_true", help="Disable Courtyard-dependent content and omit Courtyard from the preset")
    args = parser.parse_args()

    preset = build_preset(args.root, args.mod_id.lower(), args.exclude, args.without_hota, args.without_courtyard)
    args.preset.parent.mkdir(parents=True, exist_ok=True)
    args.preset.write_text(json.dumps(preset, indent="\t") + "\n", encoding="utf-8")
    print(f"wrote {args.preset}: {', '.join(preset['presets']['default']['mods'])}")


if __name__ == "__main__":
    main()
