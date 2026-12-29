"""Build finalUNC.

python tools/build.py                       check everything, write finalUNC.luau and update Documentation
python tools/build.py check [Category...]   only check the definitions and their pages
python tools/build.py part File Category... bundle some categories to another file, for local tests
python tools/build.py line 1234             show which source file owns a line of finalUNC.luau
"""
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

VERSION = "1.0.0"
ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
DOCS = ROOT / "Documentation"
OUT = ROOT / "finalUNC.luau"
GROUPS = [(name, re.findall(r'"([^"]+)"', categories)) for name, categories in
          re.findall(r'Name = "([^"]+)",\s+Categories = \{([^}]+)\}', (SRC / "Core/Categories.luau").read_text(encoding="utf-8"))]
CATEGORIES = [category for _, categories in GROUPS for category in categories]

TIERS = ("Standard", "Extended", "Security")
LEVELS = ("Core", "Strict")
SWITCHES = (None, "Crash", "Teleport", "Prompt")
FIELDS = {"Name", "Category", "Tier", "Purpose", "Signature", "Aliases", "Lane", "Timeout", "OptIn", "Virtual",
          "IsValue", "Blind", "Ordered", "Cases"}
CASE_FIELDS = {"Name", "Level", "Expect", "Fix", "Run", "OptIn", "Timeout"}
SECURITY_PAGE = ["What this protects", "Behavior", "Notes for executor developers", "What finalUNC checks"]
FUNCTION_PAGE = ["Syntax", "Parameters", "Returns", "Behavior", "Errors", "Example", "Notes for executor developers",
                 "What finalUNC checks"]
START, END = "<!-- checks:start -->", "<!-- checks:end -->"
DELETES = re.compile(r'(Need|Has|Resolve|Find)\("(delfile|delfolder|deletefile|deletefolder)"')


# Files

def read(path):
    return path.read_text(encoding="utf-8")


def write(path, text):
    """Leaves an equal file alone, so a build does not touch pages that somebody edits."""
    if not path.exists() or path.read_bytes() != text.encode():
        path.write_text(text, encoding="utf-8", newline="\n")


def modules():
    core = sorted((SRC / "Core").rglob("*.luau"))
    support = sorted((SRC / "Support").glob("*.luau"))
    found = [path for category in CATEGORIES
             for path in sorted((SRC / "Functions" / category).glob("*.luau"), key=lambda path: path.name.lower())]
    return core, support, found


def name_of(path):
    return path.relative_to(SRC).with_suffix("").as_posix()


def page_of(meta):
    name = re.sub(r"[^\w.\-]+", "-", meta["Name"]).strip("-")
    return DOCS / meta["Category"] / f"{name}.md"


# Luau

def tool(name):
    """Finds a Luau program in the folder LUAU_BIN, in PATH, or in the store of Aftman."""
    store = sorted((Path.home() / ".aftman/tool-storage/luau-lang/luau").glob("*"), reverse=True)
    for folder in (os.environ.get("LUAU_BIN"), os.environ.get("PATH"), *map(str, store)):
        program = folder and shutil.which(name, path=folder)
        if program:
            return program
    sys.exit(f"{name} is missing. Get it from https://github.com/luau-lang/luau/releases and set LUAU_BIN to its folder")


def wrap(name, text):
    return f'Modules["{name}"] = function(): any\n{text.rstrip()}\nend\n\n'


HEAD = """local Version: string = "%s"
local Modules: {[string]: () -> any} = {}
local Loaded: {[string]: any} = {}

local function Import(Name: string): any
    if Loaded[Name] == nil then
        Loaded[Name] = Modules[Name]()
    end

    return Loaded[Name]
end

"""

DEFINITIONS = """local List: {any}, Names: {string}, Problem: any = {}, {}, nil

for _, Name: string in {
%s
} do
    local Success: boolean, Result: any = pcall(function(): ()
        List[#List + 1] = Import(Name)
    end)

    if not Success then
        Problem = Problem or Result
        Names[#Names + 1] = Name
    end
end

if #Names > 0 then
    warn(`finalUNC could not load {#Names} of its functions, starting with {Names[1]}: {tostring(Problem)}`)
end

return List"""


def loader(core, support, found):
    names = ",\n".join(f'    "{name_of(path)}"' for path in found)
    parts = [wrap(name_of(path), read(path)) for path in core + support + found]
    return HEAD % VERSION + "".join(parts) + wrap("Definitions", DEFINITIONS % names)


def bundle(core, support, found):
    return loader(core, support, found) + wrap("Main", read(SRC / "Main.luau")) + 'Import("Main")()\n'


def owner(lines, number):
    for index in range(number - 1, -1, -1):
        found = re.match(r'Modules\["(.+)"\] = function', lines[index])
        if found:
            return f"src/{found.group(1)}.luau:{number - index - 1}"
    return "the loader"


PRINT_JSON = r'''
warn = function(Text: string): () error(Text, 0) end
local function Quote(Text: string): string
    return '"' .. string.gsub(Text, '[%c"\\\128-\255]', function(Byte: string)
        return string.format("\\u%04x", string.byte(Byte))
    end) .. '"'
end
local function Encode(Value: any): string
    if type(Value) == "table" then
        local Parts = {}
        if #Value > 0 or next(Value) == nil then
            for _, v in Value do table.insert(Parts, Encode(v)) end
            return "[" .. table.concat(Parts, ",") .. "]"
        end
        for k, v in Value do table.insert(Parts, Quote(tostring(k)) .. ":" .. Encode(v)) end
        return "{" .. table.concat(Parts, ",") .. "}"
    elseif type(Value) == "string" then return Quote(Value)
    elseif type(Value) == "function" then return '"<function>"' end
    return tostring(Value)
end
print("META " .. Encode(Import("Definitions")))
'''


def metadata(core, support, found):
    """Loads the definitions in plain Luau. A definition that touches Roblox at load time fails here."""
    source = loader(core, support, found) + PRINT_JSON
    path = ROOT / "tools/.build" / f"meta-{os.getpid() % 8}.luau"
    path.parent.mkdir(exist_ok=True)
    path.write_text(source, encoding="utf-8", newline="\n")
    done = subprocess.run([tool("luau"), str(path)], capture_output=True, text=True, encoding="utf-8")
    if done.returncode == 0 and "META " in done.stdout:
        return json.loads(done.stdout.split("META ", 1)[1])
    lines = source.split("\n")
    text = re.sub(r"\S*meta-\d+\.luau:(\d+)", lambda found: owner(lines, int(found.group(1))), done.stdout + done.stderr)
    sys.exit(f"{text.strip()}\n\nA definition does not load. It must not touch Roblox outside of a function")


# Checks of the source

def is_text(value, least=1):
    return isinstance(value, str) and len(value.strip()) >= least


def check_definition(meta, path):
    for key in ("Name", "Category", "Purpose", "Signature"):
        if not is_text(meta.get(key)):
            yield f"{key} is missing"
            return
    if meta["Category"] != path.parent.name:
        yield f"Category must be {path.parent.name}"
    if path.stem != page_of(meta).stem:
        yield f"the file must be named {page_of(meta).stem}.luau"
    if meta.get("Tier") not in TIERS:
        yield "Tier must be Standard, Extended or Security"
    if meta.get("OptIn") not in SWITCHES:
        yield "OptIn must be Crash, Teleport or Prompt"
    if set(meta) - FIELDS:
        yield f"unknown fields {sorted(set(meta) - FIELDS)}"
    yield from check_cases(meta.get("Cases") or [])
    yield from check_page(meta)


def check_cases(cases):
    names = [case.get("Name", "?") for case in cases]
    if not any(case.get("Level", "Core") == "Core" for case in cases):
        yield "at least one case must be Core"
    for case, name in zip(cases, names):
        for key in ("Name", "Expect", "Fix"):
            if not is_text(case.get(key), 4):
                yield f"case '{name}' has no {key}"
        if case.get("Run") != "<function>":
            yield f"case '{name}' has no Run function"
        if case.get("Level", "Core") not in LEVELS:
            yield f"case '{name}': Level must be Core or Strict"
        if case.get("OptIn") not in SWITCHES:
            yield f"case '{name}': OptIn must be Crash, Teleport or Prompt"
        if set(case) - CASE_FIELDS:
            yield f"case '{name}' has unknown fields {sorted(set(case) - CASE_FIELDS)}"
    for name in sorted({name for name in names if names.count(name) > 1}):
        yield f"case '{name}' is defined twice"


def check_page(meta):
    page = page_of(meta)
    where = page.relative_to(ROOT).as_posix()
    if not page.exists():
        yield f"{where} does not exist"
        return
    text = read(page)
    for section in SECURITY_PAGE if meta.get("Tier") == "Security" else FUNCTION_PAGE:
        if f"## {section}" not in text:
            yield f"{where} has no '## {section}' section"
    if START not in text or END not in text:
        yield f"{where} has no checks markers"


def check_links(page):
    where, text = page.relative_to(ROOT).as_posix(), read(page)
    for link in re.findall(r"\]\(([^)\s]+)\)", re.sub(r"```.*?```|`[^`\n]*`", "", text, flags=re.S)):
        target, _, anchor = link.partition("#")
        if ":" in link:
            continue
        other = page.parent / target if target else page
        if not other.exists():
            yield f"{where} links to {link}, which does not exist"
        elif anchor and other.suffix == ".md" and anchor not in anchors(read(other)):
            yield f"{where} links to {link}, but that page has no such heading"


def anchors(text):
    """The names that GitHub gives to the headings of a page."""
    headings = re.findall(r"^#+ (.+)$", re.sub(r"```.*?```", "", text, flags=re.S), re.M)
    return {re.sub(r"[^\w\- ]", "", heading.strip().lower()).replace(" ", "-") for heading in headings}


def check_text():
    for path in [*SRC.rglob("*.luau"), *ROOT.glob("*.md"), *DOCS.rglob("*.md")]:
        where = path.relative_to(ROOT).as_posix()
        may_delete = path.name == "TestFiles.luau" or "Filesystem" in where or path.suffix != ".luau"
        for number, line in enumerate(read(path).split("\n"), 1):
            if not line.isascii():
                yield f"{where}:{number}: has a character that is not ASCII"
            if not may_delete and DELETES.search(line):
                yield f"{where}:{number}: do not delete files here, use Test:Path and Test.Clear"


def check(metas, found):
    names = [meta.get("Name") for meta in metas]
    problems = [f"{name_of(path)}: {text}" for path, meta in zip(found, metas) for text in check_definition(meta, path)]
    problems += [f"the name {name} is defined twice" for name in sorted({n for n in names if n and names.count(n) > 1})]
    problems += [text for page in [*ROOT.glob("*.md"), *DOCS.rglob("*.md")] for text in check_links(page)]
    return problems + list(check_text())


# Documentation

def cell(text):
    return re.sub(r"\s+", " ", text).replace("|", "\\|").strip()


def table(*rows):
    head, *body = ["| " + " | ".join(row) + " |" for row in rows]
    return [head, "| " + " | ".join("---" for _ in rows[0]) + " |", *body]


def write_page(meta):
    path = page_of(meta)
    rows = [(cell(case["Name"]), case.get("Level", "Core"), cell(case["Expect"]), cell(case["Fix"])) for case in meta["Cases"]]
    checks = table(("Check", "Level", "Expected result", "How to fix a failure"), *rows)
    head, rest = read(path).split(START, 1)
    write(path, "\n".join([head + START, *checks, END + rest.split(END, 1)[1]]))


INTRO = """# finalUNC documentation

One page for each of the {entries} functions and protections. A page has the syntax, the behavior, an example, notes for people who build an executor, and the checks that finalUNC runs ({checks} in total).

| Tier | Meaning |
| --- | --- |
| Standard | sUNC or UNC documents it |
| Extended | Only some executors have it, or no standard describes it |
| Security | A protection of the user, with its own score |

## Find a page
"""


def other_pages(category, own):
    """The pages that explain an object or a library and have no checks."""
    pages = sorted(set((DOCS / category).glob("*.md")) - {page_of(meta) for meta in own})
    links = [f"[{re.search('^# (.+)', read(page), re.M).group(1)}]({category}/{page.name})" for page in pages]
    return [f"More about this topic: {', '.join(links)}", ""] if links else []


def write_index(metas):
    """The groups are the same as in the window. tools/build.py makes this page, so do not edit it by hand."""
    lines = [INTRO.format(entries=len(metas), checks=sum(len(meta["Cases"]) for meta in metas))]
    sections = []
    for group, categories in GROUPS:
        jumps = []
        sections += [f"## {group}", ""]
        for category in categories:
            own = [meta for meta in metas if meta["Category"] == category]
            rows = [(f"[{cell(meta['Name'])}]({category}/{page_of(meta).name})", meta["Tier"], cell(meta["Purpose"])) for meta in own]
            jumps.append(f"[{category}](#{category.lower()}) ({len(own)})")
            sections += [f"### {category}", "", *table(("Name", "Tier", "What it does"), *rows), "", *other_pages(category, own)]
        lines.append(f"- **{group}**: {', '.join(jumps)}")
        sections += ["[Back to the list](#find-a-page)", ""]
    write(DOCS / "README.md", "\n".join([*lines, "", *sections]).rstrip() + "\n")


def write_counts(metas):
    text = f"**{len(metas)} functions and protections, {sum(len(meta['Cases']) for meta in metas)} checks**"
    readme = ROOT / "README.md"
    write(readme, re.sub(r"\*\*\d+ functions and protections, \d+ checks\*\*", text, read(readme)))


# Commands

def part(target, categories):
    """The bundle has only the Support files that these categories import."""
    core, support, found = modules()
    found = [path for path in found if path.parent.name in categories]
    used, new = set(), found
    while new:
        names = set(re.findall(r'Import\("Support/([^"]+)"\)', "".join(map(read, new)))) - used
        used |= names
        new = [SRC / "Support" / f"{name}.luau" for name in names]
    write(target, bundle(core, [path for path in support if path.stem in used], found))
    print(f"ok: {len(found)} definitions in {target}")


def build(only_check, categories):
    core, support, found = modules()
    if categories:
        found = [path for path in found if path.parent.name in categories]
    metas = metadata(core, support, found)
    problems = check(metas, found)
    if problems:
        sys.exit("\n".join([*problems, f"{len(problems)} problem(s)"]))
    size = ""
    if not only_check:
        write(OUT, bundle(core, support, found))
        done = subprocess.run([tool("luau-compile"), "--null", str(OUT)], capture_output=True, text=True)
        if done.returncode or "Error" in done.stdout + done.stderr:
            sys.exit(done.stdout + done.stderr)
        for meta in metas:
            write_page(meta)
        write_index(metas)
        write_counts(metas)
        size = f", {OUT.stat().st_size // 1024} KB"
    print(f"ok: {len(metas)} definitions, {sum(len(meta['Cases']) for meta in metas)} checks{size}")


def main():
    command, *rest = sys.argv[1:] or ["build"]
    unknown = [name for name in (rest if command == "check" else rest[1:]) if name not in CATEGORIES]
    if command in ("check", "part") and unknown:
        sys.exit(f"there is no category {', '.join(unknown)}. The categories are {', '.join(CATEGORIES)}")
    if command == "line" and len(rest) == 1:
        print(owner(read(OUT).split("\n"), int(rest[0])))
    elif command == "part" and len(rest) > 1:
        part(Path(rest[0]), rest[1:])
    elif command == "check" or command == "build" and not rest:
        build(command == "check", rest)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
