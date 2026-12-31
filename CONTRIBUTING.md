# Contributing

Got a wrong result? Press **Copy** on the check and put the text in an [issue](https://github.com/sevenv1/finalUNC/issues). Tell us why your executor is right, with a link to the docs if you have one.

Want to add a check or a function? Read on, the first one takes about five minutes. If you get stuck, ask on [Discord](https://discord.gg/nvvkcE4dfQ).

## Set up

You need Python 3.10 or newer and [Rokit](https://github.com/rojo-rbx/rokit), which gets the other tools in the right version:

```
rokit install
python tools/build.py check
```

<details>
<summary>What the tools do, and how to use your own</summary>

| Tool | What the build uses it for |
| --- | --- |
| [darklua](https://github.com/seaofvoices/darklua) | Puts all files of `src` into `finalUNC.luau` and removes the types |
| [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) | Checks the types |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | Formats the code |
| [luau](https://github.com/luau-lang/luau) | Loads each definition |

The versions are in [`rokit.toml`](rokit.toml). Without Rokit, put the programs in one folder and set `TOOLS_BIN` to it. The build also finds them in your `PATH` and in the store of Aftman. If one is missing, it tells you which one.

</details>

## Your first check

Each function has two files:

- `src/Functions/<Category>/<name>.luau` has the definition and its checks.
- `Documentation/<Category>/<name>.md` is the page.

1. Open the file in `src/Functions`. Copy an entry of `Cases` and change each field:

```lua
{
    Name = "true for Luau functions",
    Level = "Core",
    Expect = "true for a function of this script",
    Fix = "Read isC of the Closure and push the opposite with lua_pushboolean",
    Run = function(Test: Test)
        Test:True(Test.Target(Add), "the result for a Luau function")
    end,
},
```

2. Format it and look for mistakes. Name the category to see only your part:

```
stylua src
python tools/build.py check Closures
```

3. Build. This writes `finalUNC.luau` and the list of checks on the page:

```
python tools/build.py
```

4. Put the new `finalUNC.luau` in the workspace folder of your executor and run only your function:

```lua
shared.finalUNC = {Only = {"islclosure"}}

loadstring(readfile("finalUNC.luau"))()
```

For a new function, copy the two files of a similar one. The build tells you what is missing.

[Writing checks](Documentation/Writing-checks.md) has the details: all fields, everything that `Test` can do, and the helpers in `src/Support`.

> [!IMPORTANT]
> Don't edit `finalUNC.luau`, `src/Definitions.luau` or `Documentation/README.md` by hand. The build writes them.

## Commands

| Command | What it does |
| --- | --- |
| `stylua src` | Formats the code |
| `python tools/build.py` | Checks the definitions, the pages and the format, and builds |
| `python tools/build.py check` | Checks the same and all types. It doesn't write `finalUNC.luau` |
| `python tools/build.py check Closures` | Shows only the problems of this category |
| `python tools/build.py site` | Writes the page for result links to `tools/.build/page` |
| `python tools/docs.py serve` | Shows the docs website on your PC. It needs `pip install markdown-it-py pygments` |
| `python tools/build.py line 1234` | Shows which source file has line 1234 of `finalUNC.luau`, for an error from an executor |

An editor with luau-lsp shows the same type errors while you write. It reads `src/.luaurc`.

## How the code works

`src/init.luau` starts `src/Main.luau`. `Main` reads the settings, picks the functions and starts a session. Each folder has one job, and a folder with an `init.luau` is loaded by its own name: `require("@finalUNC/Runner")`.

```
src/
  Main.luau         starts a run
  Definitions.luau  the list of all functions, written by the build
  Types.luau        the types that all files share
  Settings/         reads shared.finalUNC and picks the functions
  Session/          one run: connects the runner, the window and the saved files
  Runner/           runs the checks and grades the functions
  Test/             the Test object that each check gets
  Report/           the score, the texts, the AI prompt and the result link
  Window/           the window
  Shared/           small tools for all of them
  Functions/        the checks, one file for each function
  Support/          helpers for the checks, sorted by topic
```

A run goes through these files, in this order:

| File | What it does |
| --- | --- |
| `Settings/init.luau` | Reads the settings and says what is wrong with them |
| `Settings/Selection.luau` | Turns the definitions into the jobs of this run |
| `Runner/SelfTest.luau` | Gives the runner checks that must pass, fail and skip, and two real definitions with a function that does nothing. If one result is wrong, there is no score |
| `Runner/Schedule.luau` | Puts the jobs in lanes and runs the lanes at the same time |
| `Runner/Functions.luau` | Tests one function: finds it, runs its checks, asks for its grade |
| `Runner/Checks.luau` | Runs the checks of one function in the right order |
| `Runner/Trial.luau` | Runs one check in its own thread, stops it when it hangs, and says how it ended |
| `Runner/Grading.luau` | Makes a status and a score from the results of the checks |
| `Report/Scores.luau` | Counts everything for the summary |
| `Session/Ending.luau` | Saves and prints the report |

Where to look for the rest:

| You want to change | File |
| --- | --- |
| What `Test:Equal` and the others do | `Test/Compare.luau`, `Test/Calls.luau` |
| `Test:Make`, `Test:Defer`, `Test:Path` | `Test/Lifetime.luau` |
| How a bad function is called without stopping the run | `Shared/Safe.luau` |
| How an executor function and its other names are found | `Shared/Env.luau` |
| Which test files get deleted | `Test/TestFiles.luau` |
| Which function crashed the last run | `Session/Flight.luau` |
| The text of the report | `Report/init.luau`, `Report/Wording.luau` |
| The prompt for an AI | `Report/FixPrompt.luau` |
| The result link | `Report/ShareLink.luau` and `Report/Packer.luau` pack it, [`site/unpack.js`](site/unpack.js) unpacks it. Both must do the same steps |
| The verified link | `Report/VerifiedLink.luau` asks the lobby, and [`place/src/server/Results.luau`](place/src/server/Results.luau) sends the result to the [server](SERVER.md) |
| The proof that a web call left the game | `Support/Network/WebProof.luau` |
| The docs website | [`tools/docs.py`](tools/docs.py) makes it from the pages in `Documentation`, with the files in [`site/docs`](site/docs) |
| The web page for a result | [`site/app.js`](site/app.js), [`site/style.css`](site/style.css), and [`site/score.js`](site/score.js) for the scores |
| The categories and their groups | `Shared/Categories.luau` |

The window works in the same way: `Window/init.luau` holds its state, and each part has a folder with `Build` (makes it), `Arrange` (gives it its place) and `Paint` (fills it).

| Folder | Part |
| --- | --- |
| `Window/Frame` | The title bar, moving, resizing and messages |
| `Window/Header` | The score, the buttons and the progress bar |
| `Window/List` | The list on the left with its search and tabs |
| `Window/Panel` | The overview, the details of a function and the guide |
| `Window/Widgets` | Buttons, text, icons and bars that all parts use |

`Runner`, `Test`, `Shared`, `Session` and `Settings` never give a definition, a job, a result or a `Test` object to a global function, because an executor can replace each of them. They use syntax (`List[#List + 1] = Value`, not `table.insert`), and `pcall` and `xpcall` only get a function without arguments. A check counts only when its code ran to the end, whatever `xpcall` says.

## Rules

What a check may say:

1. Test behavior that a source proves: the sUNC docs, the UNC docs, the executor docs, the Roblox docs or the Luau source. If good executors differ, accept each valid result with `OneOf`, or leave the check out.
2. A correct executor must pass every check. A stub must fail at least one Core check. A stub returns nothing, returns its first argument, returns a constant, or always raises an error. A wrapper in plain Luau must fail a Core check too, see [Proof from the game side](Documentation/Writing-checks.md#proof-from-the-game-side).
3. One case checks one idea. Do not put unrelated asserts in one case.
4. Do not check the exact text of an error. Check that there is an error.
5. Do not depend on a specific game. The finalUNC lobby has exact fixtures for scripts, modules, actors, signals and remotes (see [`place/TESTBED.md`](place/TESTBED.md)). Try a fixture first with `require("@finalUNC/Support/Proof/Lobby")`, then search in the current game, and skip only when both fail.

What a check may do:

6. Never touch Roblox at load time. No `game`, no `Instance.new` and no `task` outside a function. This includes files in `src/Support`.
7. Restore everything that you change, with `Test:Defer`, right after you change it. This includes hooks, metatables, identity, FPS cap, clipboard, files, fast flags and connections.
8. Never make a destructive call. Do not buy, send, post, kick or change account data. Do not send data about the user to a server.
9. No check calls `delfile` or `delfolder`, except in the Filesystem category. `Test.Clear` deletes a path that finalUNC made, after it proved that the executor deletes only that path. A file in a test folder needs a name that starts with the folder name, such as `{Folder}/{Folder}-a.txt`.
10. `Equal` and `Fail` show the values that they get. For private data (hardware id, clipboard text, account data, response headers) use `Test:True` with a comparison, so the value is never shown or saved.
11. A protection counts only when there is something to protect. A check in Security or Vulnerabilities first proves the danger: the thread can get rights or the files are real (`Security.NeedPower`), or the function works with an allowed value. If not, it is skipped. Ask for the rights in the thread that makes the call, because a check can change its identity. An executor that can do nothing gets no Security score, not 100 percent.

How a check runs:

12. Do not wait for a fixed time when `Test:Until` works. If several checks need the same slow action, do it one time with `Proof.Shared` or `Input.Shared`.
13. Each case runs in its own thread. The identity of that thread ends with it. `Test:Defer` actions run in the thread of the runner.
14. A check must work on the first run and on each later run in the same session.
15. Leave nothing behind. A thread that you start ends with the check: cancel it with `Test:Defer`. An error in a thread or in a listener is red text in the console of the user, so catch it with `pcall`. If the check needs such an error, its text says that finalUNC made it.

## Style

StyLua makes the layout: four spaces, double quotes, 120 columns, and the `require` lines sorted by name. Run `stylua src`. The build fails if a file has another format.

- PascalCase names. Backtick strings to join text.
- A file is a table with functions, and `return` gives this table. A function that only this file needs is a `local function`.
- Load a file with its full name: `local Env = require("@finalUNC/Shared/Env")`. All `require` lines are at the top. Only a file that touches Roblox when it loads, such as `Window/Theme`, is loaded inside a function.
- Guard clauses before nested blocks.
- No comments. Use a name that says it. Only the type files have some, where a name is not enough.
- No `if ... then ... else` expressions.
- The build must compile with Luau 0.610, because older executors use it. darklua removes the types and turns `const` into `local`. Do not use other new syntax.
- Only characters that are on a US keyboard, in code and in pages.
- One file has one job. If a file has more than about 300 lines, look for a part that can be its own file.
- A helper that more than one function needs goes in the file of `src/Support` that has this job, see [Find a helper](Documentation/Writing-checks.md#find-a-helper). Load it with `require("@finalUNC/Support/<Folder>/<File>")`, and give the variable the name of the file. A file in `Support` never loads a definition, and two files never load each other. darklua stops at such a circle.

## The documentation page

A reader looks for the call and an example first, so each page has this order:

1. `# name`, then one or two sentences: what it does and when a script needs it.
2. One line with the tier, the category and the other names: `**Standard** | [Closures](../README.md#closures) | Also named ...`
3. `## Syntax`, a `luau` code block.
4. `## Example`, a script that runs, with its output as comments.
5. `## Parameters`, `## Returns` and `## Errors`, tables. Leave out a section that has nothing to say.
6. `## Behavior`, a short list.
7. `## How to build it`, for people who make an executor: the way that works, and the mistakes to avoid.
8. `## What finalUNC checks`, only the two marker lines. The build writes the checks between them.
9. `## See also`, links to related pages.

```md
<!-- checks:start -->
<!-- checks:end -->
```

A page of a protection starts with `## What this protects` and has no syntax and no example.
