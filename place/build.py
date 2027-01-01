"""Build the lobby in the Roblox Studio that has finalUNC.rbxl open.

python build.py                         push the scripts, build all areas, check, save
python build.py Cabin                   build one area
python build.py Cabin.Roof Furniture    build one part of an area and one whole area
python build.py list                    show the areas and their parts
python build.py check                   only check the scene

Each part clears its own folder in the data model and builds the same result each time.
"""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from studio import Studio

BUILD = HERE / "build"
AREAS = {
    "Cabin": ["Bounds", "Walls", "Floor", "Fireplace", "Roof", "Windows", "Door", "Loft", "Stairs", "Porch"],
    "Outside": ["Terrain", "Lake", "Forest", "House", "Details", "Walk", "Hide", "Check"],
    "Furniture": ["Living", "Media", "Shelves", "Pictures", "Entry", "Bar", "Chess", "Loft", "Cottage"],
    "Christmas": ["Tree", "Presents", "Train", "Garlands", "Wreaths", "Stockings", "Candles", "Village"],
    "Effects": [],
    "Screens": ["Props", "Television", "Board"],
    "Testbed": [],
}


def module(name, arguments):
    return f"(function(...): any\n{(BUILD / f'{name}.luau').read_text(encoding='utf-8')}\nend)({arguments})"


def bundle(area, parts):
    """Join the shared modules and the builders of one area, because Studio runs one script at a time."""
    if not parts:
        return f"local Solids = {module('Solids', '')}\nreturn {module(area, 'Solids')}"

    code = f"local Solids = {module('Solids', '')}\nlocal Area, Report = {module(area, 'Solids')}, {{}}\n"
    for part in parts:
        code += (f"do\nlocal Clock = os.clock()\nlocal Result = {module(f'{area}/{part}', '')}(Area)\n"
                 f"table.insert(Report, string.format('  {part}: %s, %.1f s', tostring(Result or 'ok'), os.clock() - Clock))\n"
                 "task.wait()\nend\n")
    return code + "return '\\n' .. table.concat(Report, '\\n')"


def plan(names):
    """Turn names like Cabin or Cabin.Roof into a list of areas with the parts to build."""
    work = {}
    for name in names or AREAS:
        area, _, part = name.partition(".")
        if area not in AREAS or part and part not in AREAS[area]:
            raise SystemExit(f"There is no builder with the name {name}. Try: python build.py list")
        work.setdefault(area, []).extend([part] if part else AREAS[area])
    return work


def main(names):
    if names == ["list"]:
        return print("\n".join(f"{area}: {', '.join(parts) or 'one part'}" for area, parts in AREAS.items()))

    work = {} if names == ["check"] else plan(names)
    with Studio() as studio:
        if not names:
            print(f"Scripts: {studio.push()}", flush=True)
        for area, parts in work.items():
            print(f"{area}: {studio.run(bundle(area, parts))}", flush=True)
        print(f"Check: {studio.run((BUILD / 'Check.luau').read_text(encoding='utf-8'))}")
        if not names:
            print(studio.save())


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main(sys.argv[1:])
