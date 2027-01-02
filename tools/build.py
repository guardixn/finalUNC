"""Build finalUNC with darklua and StyLua, and check it with luau-lsp.

python tools/build.py                       check the definitions, write finalUNC.luau and update Documentation
python tools/build.py check [Category...]   check the definitions, their pages, the format and all types
python tools/build.py line 1234             show which source file owns a line of finalUNC.luau
python tools/build.py site                  write the page for result links to tools/.build/site, the branch gh-pages

The tools and their versions are in rokit.toml. Both commands write src/Definitions.luau and files in tools/.build.
"""
import html
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
DOCS = ROOT / "Documentation"
OUT = ROOT / "finalUNC.luau"
WORK = ROOT / "tools/.build"
LINES = WORK / "lines.txt"
SITE = WORK / "site"
PAGE = WORK / "page"
# Builds that run at the same time write to different files. Windows gives only multiples of 4
SLOT = os.getpid() // 4 % 16
TYPES = WORK / "globalTypes.d.luau"
TYPES_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau"
STORES = (Path.home() / ".rokit/tool-storage", Path.home() / ".aftman/tool-storage")
PINS = {tool: (owner, name, version) for tool, owner, name, version in
        re.findall(r'^([\w-]+) = "([^/]+)/([^@]+)@([^"]+)"', (ROOT / "rokit.toml").read_text(encoding="utf-8"), re.M)}
VERSION = re.search(r'"([^"]+)"', (SRC / "Version.luau").read_text(encoding="utf-8"))[1]
GROUPS = [(name, re.findall(r'"([^"]+)"', categories)) for name, categories in
          re.findall(r'Name = "([^"]+)",\s+Categories = \{([^}]+)\}', (SRC / "Shared/Categories.luau").read_text(encoding="utf-8"))]
CATEGORIES = [category for _, categories in GROUPS for category in categories]

TIERS = ("Standard", "Extra", "Security")
LEVELS = ("Core", "Strict")
SWITCHES = (None, "Crash", "Teleport", "Prompt")
FIELDS = {"Name", "Category", "Tier", "Purpose", "Signature", "Aliases", "Lane", "Timeout", "OptIn", "Virtual",
          "IsValue", "Blind", "Ordered", "Device", "Cases"}
CASE_FIELDS = {"Name", "Level", "Expect", "Fix", "Run", "OptIn", "Timeout"}
SECURITY_PAGE = ["What this protects", "Behavior", "How to build it", "What finalUNC checks"]
FUNCTION_PAGE = ["Syntax", "Example", "Behavior", "How to build it", "What finalUNC checks"]
START, END = "<!-- checks:start -->", "<!-- checks:end -->"
DELETES = re.compile(r'(Need|Has|Resolve|Find)\("(delfile|delfolder|deletefile|deletefolder)"')


# Files

def read(path):
    return path.read_text(encoding="utf-8")


def write(path, text):
    """Leaves an equal file alone, so a build does not touch pages that somebody edits."""
    if not path.exists() or path.read_bytes() != text.encode():
        path.write_text(text, encoding="utf-8", newline="\n")


def definitions():
    return [path for category in CATEGORIES
            for path in sorted((SRC / "Functions" / category).glob("*.luau"), key=lambda path: path.name.lower())]


def name_of(path):
    return path.relative_to(SRC).with_suffix("").as_posix()


def page_of(meta):
    name = re.sub(r"[^\w.\-]+", "-", meta["Name"]).strip("-")
    return DOCS / meta["Category"] / f"{name}.md"


# Tools

def tool(name):
    """Finds a program in the folders of TOOLS_BIN, in PATH, or in the store of Rokit or Aftman. The version in rokit.toml comes first."""
    owner, project, version = PINS[name]
    stored = [folder for store in STORES for folder in store.glob("*/*/*")
              if f"{folder.parts[-3]}/{folder.parts[-2]}".lower() == f"{owner}/{project}".lower()]
    stored.sort(key=lambda folder: (folder.name == version, folder.name), reverse=True)
    for folder in (os.environ.get("TOOLS_BIN"), os.environ.get("LUAU_BIN"), os.environ.get("PATH"), *map(str, stored)):
        program = folder and shutil.which(name, path=folder)
        if program:
            return program
    sys.exit(f"{name} is missing. Run 'rokit install' in {ROOT}, or get version {version} from "
             f"https://github.com/{owner}/{project}/releases and set TOOLS_BIN to its folder")


def run(name, *arguments, **options):
    return subprocess.run([tool(name), *map(str, arguments)], capture_output=True, text=True, encoding="utf-8", cwd=ROOT, **options)


# Bundle

DEFINITIONS = """-- tools/build.py writes this file. Do not edit it.
local Types = require("@finalUNC/Types")

local Definitions: { Types.Definition } = {}
local Broken: { string }, Reason: unknown = {}, nil

local function Add(Name: string, Load: () -> Types.Definition): ()
    local Success: boolean, Result: Types.Definition = pcall(Load)

    if Success then
        Definitions[#Definitions + 1] = Result
        return
    end

    Broken[#Broken + 1] = Name
    Reason = Reason or Result
end

%s
if #Broken > 0 then
    warn(`finalUNC could not load {#Broken} of its functions, starting with {Broken[1]}: {tostring(Reason)}`)
end

return Definitions
"""

LOAD = """Add("%s", function(): Types.Definition
    return require("@finalUNC/%s")
end)
"""

MODULE = "do local function __modImpl()"
WORD = re.compile(r"\w+")


def write_definitions():
    names = [name_of(path) for path in definitions()]
    write(SRC / "Definitions.luau", DEFINITIONS % "".join(LOAD % (name, name) for name in names))


def bundle():
    """Runs darklua. Returns the lines of the bundle, the source of each line, and the name that darklua gave to each file.

    darklua keeps the lines of each file, and its log names the files in the order of the bundle.
    """
    target = WORK / f"bundle-{SLOT}.luau"
    done = run("darklua", "process", "-vv", "src/init.luau", target)
    files = [Path(name).as_posix() for name in re.findall(r"processed `(.+?)` into bundle", done.stdout + done.stderr)]
    if done.returncode:
        sys.exit("\n".join(line for line in (done.stdout + done.stderr).split("\n") if "ERROR" in line or line.startswith("->")))
    text = read(target)
    if text.count(MODULE) != len(files):
        sys.exit("The bundle of darklua has another form than before. Is it the version in rokit.toml?")
    lines, sources, left, owner, number = [], [], iter([*files, "src/init.luau"]), "", 0
    for line in text.rstrip().split("\n"):
        number += 1
        if MODULE in line:
            owner, number = next(left), 0
            before, after = line.split(MODULE)
            lines += [f"{before}do -- {owner}", f"local function __modImpl(){after}"]
            sources += [owner, owner]
            continue
        lines.append(line)
        sources.append(f"{owner}:{number}")
        if line.startswith("end function ") and line.endswith("end end end"):
            owner, number = next(left), 0
    return lines, sources, dict(zip(files, re.findall(r"end function __DARKLUA_BUNDLE_MODULES\.(\w+)\(\)", text)))


def pretty(lines, sources):
    """Formats the bundle. StyLua keeps the order of all words, so the source of a line is the source of its first word."""
    done = run("stylua", "--config-path", "stylua.toml", "--indent-type", "Tabs", "-", input="\n".join(lines) + "\n")
    if done.returncode:
        sys.exit(done.stderr)
    owners = [source for line, source in zip(lines, sources) for _ in WORD.findall(line)]
    result, at = [], 0
    for line in done.stdout.split("\n"):
        result.append(owners[min(at, len(owners) - 1)])
        at += len(WORD.findall(line))
    if at != len(owners):
        sys.exit("StyLua changed the words of the bundle")
    return done.stdout, result


def luau(lines, sources):
    """Runs a program in plain Luau. An error names the line of the source file."""
    path = WORK / f"program-{SLOT}.luau"
    write(path, "\n".join(lines))
    done = run("luau", path)
    if done.returncode == 0:
        return done.stdout
    name = re.escape(path.stem)
    sys.exit(re.sub(rf"\S*{name}\.luau:(\d+)", lambda found: sources[min(int(found[1]), len(sources)) - 1], done.stdout + done.stderr).strip())


PRINT_JSON = r"""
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
print("META " .. Encode(__DARKLUA_BUNDLE_MODULES.NAME()))
"""


def metadata(lines, sources, names):
    """Loads the definitions in plain Luau. A definition that touches Roblox at load time fails here."""
    end = sources.index("src/init.luau:1")
    first = f"warn = function(Text) error(`{{Text}}. A definition must not touch Roblox outside of a function`, 0) end {lines[0]}"
    load = PRINT_JSON.replace("NAME", names["src/Definitions.luau"])
    return json.loads(luau([first, *lines[1:end], load], sources[:end]).split("META ", 1)[1])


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
        yield "Tier must be Standard, Extra or Security"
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
    line = f"**{meta.get('Tier')}** | [{meta['Category']}](../README.md#{meta['Category'].lower()})"
    if line not in text:
        yield f"{where} has no line '{line}'"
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


def check_format():
    done = run("stylua", "--check", "--output-format=summary", "src")
    if done.returncode:
        yield f"{(done.stdout + done.stderr).strip()}\nRun: stylua src"


def check_types(categories):
    """Checks src in strict mode with the types of the newest Roblox version."""
    if not TYPES.exists() or time.time() - TYPES.stat().st_mtime > 86400:
        try:
            with urllib.request.urlopen(TYPES_URL, timeout=30) as answer:
                TYPES.write_bytes(answer.read())
        except OSError as problem:
            if not TYPES.exists():
                sys.exit(f"The types of Roblox are missing, and {TYPES_URL} did not answer: {problem}")
    folders = tuple(f"src/Functions/{category}" for category in categories) or ("src",)
    done = run("luau-lsp", "analyze", f"--definitions=@roblox={TYPES}", *folders)
    found = re.findall(r"^src/.+(?:\n(?!src/|\[INFO\]).*)*", done.stdout + done.stderr, re.M)
    if done.returncode and not found:
        sys.exit(done.stdout + done.stderr)
    return sorted({problem.rstrip() for problem in found if problem.startswith(folders)})


def check(metas, found):
    names = [meta.get("Name") for meta in metas]
    problems = [f"{name_of(path)}: {text}" for path, meta in zip(found, metas) for text in check_definition(meta, path)]
    problems += [f"the name {name} is defined twice" for name in sorted({n for n in names if n and names.count(n) > 1})]
    problems += [text for page in [*ROOT.glob("*.md"), *DOCS.rglob("*.md")] for text in check_links(page)]
    return problems + list(check_text()) + list(check_format())


# Documentation

def cell(text):
    return re.sub(r"\s+", " ", text).replace("|", "\\|").strip()


def table(*rows):
    head, *body = ["| " + " | ".join(row) + " |" for row in rows]
    return [head, "| " + " | ".join("---" for _ in rows[0]) + " |", *body]


def prose(text):
    """A sentence of a check as Markdown: signs outside of code keep their normal meaning."""
    parts = re.split(r"(`[^`]+`)", re.sub(r"\s+", " ", text).strip())
    return "".join(part if part.startswith("`") else re.sub(r"([*_<>\[\]])", r"\\\1", part) for part in parts)


def write_page(meta):
    """Each check folds, so a page with forty checks is still a short list."""
    path = page_of(meta)
    lines = ["Run only these checks:", "", "```lua", f'shared.finalUNC = {{Only = {{"{meta["Name"]}"}}}}', "```", ""]
    if meta.get("Device"):
        lines += [{"Computer": "A phone or tablet cannot have this function, so it does not count there when it is missing.",
                   "Windows": "Only Windows can have this function, so it does not count on other systems when it is missing."}[meta["Device"]], ""]
    for level, title in (("Core", "Core checks"), ("Strict", "Edge cases")):
        own = [case for case in meta["Cases"] if case.get("Level", "Core") == level]
        lines += [f"**{title} ({len(own)})**", ""] if own else []
        for case in own:
            lines += ["<details>", f"<summary>{html.escape(cell(case['Name']), quote=False)}</summary>", "",
                      f"**Expected:** {prose(case['Expect'])}", "", f"**How to fix:** {prose(case['Fix'])}", "", "</details>"]
        lines += [""] if own else []
    head, rest = read(path).split(START, 1)
    write(path, "\n".join([head + START, *lines[:-1], END + rest.split(END, 1)[1]]))


INTRO = """# Documentation

How should `hookfunction` really behave? What does a script expect from `getgc`? Each of the {entries} functions that finalUNC tests has a page here, with an example that runs, how to build it, and all of its checks ({checks} in total) with the fix for each.

New here? The [guide](Guide.md) shows how to run the test, read the result and fix what fails. All options are in the [settings](Settings.md). To add your own checks, read [writing checks](Writing-checks.md).

## I want to...

| Goal | Functions |
| --- | --- |
| Change what a function does | [hookfunction](Closures/hookfunction.md), [newcclosure](Closures/newcclosure.md), [restorefunction](Closures/restorefunction.md) |
| See or change calls of the game, such as `:FireServer()` | [hookmetamethod](Closures/hookmetamethod.md), [getnamecallmethod](Metatable/getnamecallmethod.md), [checkcaller](Closures/checkcaller.md) |
| Find a function or a table in memory | [filtergc](Environment/filtergc.md), [getgc](Environment/getgc.md) |
| Read or change the inside of a function | [debug.getupvalues](Debug/debug.getupvalues.md), [debug.setupvalue](Debug/debug.setupvalue.md), [debug.getconstants](Debug/debug.getconstants.md), [debug.getprotos](Debug/debug.getprotos.md) |
| Read the code of a script | [decompile](Scripts/decompile.md), [getscriptbytecode](Scripts/getscriptbytecode.md), [getscriptclosure](Scripts/getscriptclosure.md) |
| Read the globals of a script | [getsenv](Environment/getsenv.md), [getrenv](Environment/getrenv.md), [getgenv](Environment/getgenv.md) |
| Save and load files | [writefile](Filesystem/writefile.md), [readfile](Filesystem/readfile.md), [listfiles](Filesystem/listfiles.md), [makefolder](Filesystem/makefolder.md) |
| Show my own image or sound | [getcustomasset](Filesystem/getcustomasset.md) |
| Send a web request or open a socket | [request](Network/request.md), [WebSocket.connect](Network/WebSocket.connect.md) |
| Fire an event or press a prompt | [firesignal](Signals/firesignal.md), [fireproximityprompt](Instances/fireproximityprompt.md), [fireclickdetector](Instances/fireclickdetector.md), [firetouchinterest](Instances/firetouchinterest.md) |
| Look at the connections of a signal | [getconnections](Signals/getconnections.md) |
| Read hidden properties | [gethiddenproperty](Reflection/gethiddenproperty.md), [setscriptable](Reflection/setscriptable.md) |
| Hide my interface from the game | [gethui](Instances/gethui.md), [cloneref](Instances/cloneref.md) |
| Draw on the screen | [Drawing.new](Drawing/Drawing.new.md) |
| Run code after a teleport | [queueonteleport](Miscellaneous/queueonteleport.md) |
| Protect the user | [Security](#security), [Vulnerabilities](#vulnerabilities) |

## All functions

| Tier | Meaning |
| --- | --- |
| Standard | sUNC, UNC, ThoroughTest or Myriad tests it, or nearly every executor has it. These functions are the score |
| Extra | Fewer executors have it. finalUNC tests it when it is there, and it never changes the score |
| Security | A protection of the user, with its own score |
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
        sections += ["[Back to the top](#documentation)", ""]
    write(DOCS / "README.md", "\n".join([*lines, "", *sections]).rstrip() + "\n")


def write_counts(metas):
    text = f"**{len(metas)} functions and protections, {sum(len(meta['Cases']) for meta in metas)} checks**"
    readme = ROOT / "README.md"
    write(readme, re.sub(r"\*\*\d+ functions and protections, \d+ checks\*\*", text, read(readme)))


# The page for result links

def number_of(metas):
    """The same number as NumberOf in src/Report/ShareLink.luau. A link starts with it, so the page finds the names for the rest."""
    number, known, texts = 0, hints(), [VERSION]
    for meta in metas:
        popularity, letters = known.get(meta["Name"], ("2", ""))
        texts += [f"{meta['Name']} {meta['Tier']} {popularity}",
                  *(f"{case['Name']} {letter}{case.get('Level', 'Core')[0]}" for case, letter in zip(meta["Cases"], classes(meta, letters)))]
    for text in texts:
        for byte in [*text.encode(), 10]:
            number = (number * 31 + byte) % 4294967291
    return number % 2 ** 18


def hints():
    return {name: (popularity, letters) for name, popularity, letters in
            re.findall(r"^(.+) (\d)([A-Z]*)$", read(SRC / "Report/ShareHints.luau"), re.M)}


def classes(meta, letters):
    """One letter for each check, as ClassOf in src/Report/ShareLink.luau makes it."""
    return "".join((case.get("OptIn") or meta.get("OptIn") or letters[i:i + 1] or "S")[0] for i, case in enumerate(meta["Cases"]))


FORWARD = """<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>finalUNC</title>
<script>location.replace("https://finalunc.cloud/" + location.hash)</script>
<p>finalUNC moved to <a href="https://finalunc.cloud">finalunc.cloud</a>. Your link works there too.</p>
"""


def write_site(folder, metas):
    """Old files in data stay, so old links keep working. The branch gh-pages keeps all of them."""
    folder.mkdir(exist_ok=True)
    shutil.copytree(SITE / "data", folder / "data", dirs_exist_ok=True)
    logos = {"favicon/favicon.svg": "favicon.svg", "wordmark/wordmark-transparent-for-dark.svg": "logo.svg", "icon-round/icon-round-blue.svg": "avatar.svg"}
    for source, name in [*((path, path.name) for path in (ROOT / "site").iterdir() if path.is_file()),
                         *((ROOT / "logo-assets/svg" / path, name) for path, name in logos.items()),
                         (ROOT / "logo-assets/banners/github-social-preview.png", "preview.png")]:
        shutil.copyfile(source, folder / name)
    write(folder / "index.html", read(folder / "index.html").replace('<html lang="en">', f'<html lang="en" data-version="{VERSION}">', 1))
    known, number = hints(), number_of(metas)
    names = {"version": VERSION, "categories": CATEGORIES, "functions": [
        [meta["Name"], meta["Category"], meta["Tier"], "".join(case.get("Level", "Core")[0] for case in meta["Cases"]),
         [case["Name"] for case in meta["Cases"]], classes(meta, known.get(meta["Name"], ("2", ""))[1]), known.get(meta["Name"], ("2", ""))[0]]
        for meta in metas]}
    texts = {meta["Name"]: {"p": meta["Purpose"], "s": meta["Signature"], "f": page_of(meta).stem,
                            "c": {case["Name"]: [case["Expect"], case["Fix"]] for case in meta["Cases"]}} for meta in metas}
    target, text = SITE / f"data/{number}.json", json.dumps(names, separators=(",", ":"))
    if target.exists() and [[*row[:1], *row[2:]] for row in json.loads(read(target))["functions"]] != [[*row[:1], *row[2:]] for row in names["functions"]]:
        sys.exit(f"{target} belongs to another version with the same number. Raise the version in src/Version.luau")
    write(target, text)
    write(folder / f"data/{number}.json", text)
    write(folder / "_headers", "/*\n  X-Content-Type-Options: nosniff\n  X-Frame-Options: DENY\n  Cache-Control: public, max-age=300, no-transform\n"
                               "/script\n  ! Cache-Control\n  Cache-Control: public, max-age=60\n  Content-Type: text/plain; charset=utf-8\n")
    shutil.copyfile(OUT, folder / "script")
    write(folder / "data/texts.json", json.dumps(texts, separators=(",", ":")))


def git(*arguments):
    return subprocess.run(["git", *map(str, arguments)], capture_output=True, text=True, encoding="utf-8", cwd=ROOT)


def site(metas):
    if not (SITE / ".git").exists():
        git("fetch", "origin", "gh-pages")
        known = git("rev-parse", "--verify", "origin/gh-pages").returncode == 0
        made = git("worktree", "add", *(["-B", "gh-pages", SITE, "origin/gh-pages"] if known else ["--orphan", "-b", "gh-pages", SITE]))
        if made.returncode:
            sys.exit(made.stderr)
    write_site(PAGE, metas)
    write(SITE / "index.html", FORWARD)
    folder = SITE.relative_to(ROOT).as_posix()
    print(f"ok: {folder} has the page for {number_of(metas)}. Publish it when you push finalUNC.luau:\n"
          f"git -C {folder} add -A && git -C {folder} commit -m \"Update the page\" && git -C {folder} push origin gh-pages")


# Commands

def build(only_check, categories, wants_site=False):
    WORK.mkdir(exist_ok=True)
    write_definitions()
    lines, sources, names = bundle()
    pairs = [pair for pair in zip(metadata(lines, sources, names), definitions()) if not categories or pair[1].parent.name in categories]
    metas, found = [meta for meta, _ in pairs], [path for _, path in pairs]
    problems = check(metas, found)
    if only_check:
        problems += check_types(categories)
    if problems:
        sys.exit("\n".join([*problems, f"{len(problems)} problem(s)"]))
    if wants_site:
        site(metas)
        return
    size = ""
    if not only_check:
        text, sources = pretty(lines, sources)
        luau(["do return end " + text], sources)
        write(OUT, text)
        write(LINES, "\n".join(sources))
        for meta in metas:
            write_page(meta)
        write_index(metas)
        write_counts(metas)
        size = f", {OUT.stat().st_size // 1024} KB"
    print(f"ok: {len(metas)} definitions, {sum(len(meta['Cases']) for meta in metas)} checks{size}")


def owner(number):
    """The source of a line of finalUNC.luau, from the last build."""
    if not LINES.exists():
        sys.exit("Run python tools/build.py first")
    sources = read(LINES).split("\n")
    return sources[number - 1] if 0 < number <= len(sources) else f"finalUNC.luau has only {len(sources)} lines"


def main():
    command, *rest = sys.argv[1:] or ["build"]
    unknown = [name for name in rest if name not in CATEGORIES]
    if command == "check" and unknown:
        sys.exit(f"there is no category {', '.join(unknown)}. The categories are {', '.join(CATEGORIES)}")
    if command == "line" and len(rest) == 1:
        print(owner(int(rest[0])))
    elif command == "site" and not rest:
        build(True, [], True)
    elif command == "check" or command == "build" and not rest:
        build(command == "check", rest)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
