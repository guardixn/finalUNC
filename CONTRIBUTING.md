# How to add or change a check

[Your first check](#your-first-check) | [The definition](#the-definition) | [The Test object](#the-test-object) | [Proof from the game side](#proof-from-the-game-side) | [Find a helper](#find-a-helper) | [Rules](#rules) | [Style](#style) | [Types](#types) | [The documentation page](#the-documentation-page) | [The code](#the-code)

Questions? Ask on [Discord](https://discord.gg/nvvkcE4dfQ).

## Your first check

You need Python 3.10 or newer and four tools of the Luau community. [Rokit](https://github.com/rojo-rbx/rokit) gets all of them in the right version:

```
rokit install
```

| Tool | What the build uses it for |
| --- | --- |
| [darklua](https://github.com/seaofvoices/darklua) | Puts all files of `src` into `finalUNC.luau` and removes the types |
| [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) | Checks the types |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | Formats the code |
| [luau](https://github.com/luau-lang/luau) | Loads each definition |

The versions are in [`rokit.toml`](rokit.toml). Without Rokit, put the programs in one folder and set `TOOLS_BIN` to it. The build also finds them in your `PATH` and in the store of Aftman. If one is missing, it tells you which one.

Each function has two files:

- `src/Functions/<Category>/<name>.luau` holds the definition and its checks.
- `Documentation/<Category>/<name>.md` holds the page.

To add a check to a function:

1. Open its file in `src/Functions` and add an entry to `Cases`. Copy the entry above it and change each field.
2. Run `stylua src` and `python tools/build.py check Closures` with your category. The second command shows each problem and each type error with its file and line.
3. Run `python tools/build.py`. It writes `finalUNC.luau` and updates the check table in the page.
4. Put the new `finalUNC.luau` in the workspace folder of your executor and run only this function:

```lua
shared.finalUNC = {
    Only = {"islclosure"}
}

loadstring(readfile("finalUNC.luau"))()
```

To add a function, copy the two files of a similar function. The build tells you what is missing. Do not edit `finalUNC.luau`, `src/Definitions.luau` or `Documentation/README.md` by hand, because the build writes them.

| Command | What it does |
| --- | --- |
| `stylua src` | Formats the code |
| `python tools/build.py` | Checks the definitions, the pages and the format, and builds |
| `python tools/build.py check` | Checks the same and all types. It does not write `finalUNC.luau` |
| `python tools/build.py check Closures` | Shows only the problems of this category |
| `python tools/build.py line 1234` | Shows which source file has line 1234 of the `finalUNC.luau` that you built last, for an error from an executor |

An editor with luau-lsp shows the same type errors while you write. It reads `src/.luaurc`.

## The definition

A short version of `src/Functions/Closures/islclosure.luau`:

```lua
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"islclosure">

local function Add(First: number, Second: number): number
    return First + Second
end

local Definition: Types.Definition = {
    Name = "islclosure",
    Category = "Closures",
    Tier = "Standard",
    Purpose = "Tells whether a function is Luau code",
    Signature = "islclosure(Target: (...any) -> ...any): boolean",
    Cases = {
        {
            Name = "true for Luau functions",
            Level = "Core",
            Expect = "true for a function of this script",
            Fix = "Read isC of the Closure and push the opposite with lua_pushboolean",
            Run = function(Test: Test)
                Test:True(Test.Target(Add), "the result for a Luau function")
            end,
        },
    },
}

return Definition
```

`TestOf` gives `Test.Target` the type of the function in `src/ExecutorTypes.luau`. A security check has no such function, so it uses `Types.Test`.

| Field | Meaning |
| --- | --- |
| `Name` | The global path, such as `debug.getinfo`. The runner finds it and gives it to each check as `Test.Target`. |
| `Category` | The folder of the file. A new category also needs a place in `src/Core/Categories.luau` and in `src/Types.luau`. |
| `Tier` | `Standard`: sUNC or UNC documents it. `Extended`: no standard describes it, but at least half of the executors that we compared have it. `Optional`: fewer executors have it, so it never changes the score. A function that is new or that few scripts use starts here. `Security`: a protection, with its own score. |
| `Purpose` | One sentence that says what the function does. The user sees it when the function is missing. |
| `Signature` | The call with its types. |
| `Cases` | The checks, the most important one first. The report keeps this order. The run does not: first the questions for the user (`OptIn = "Prompt"`), then the Core cases in a random order, then the Strict cases. |

These fields are optional:

| Field | Meaning |
| --- | --- |
| `Aliases` | A list of other names for the same function. This is the only place for them: `Test:Need`, `Test:Find` and `Env.Find` read this list. |
| `Lane` | Functions in the same lane never run at the same time. Without a lane, a function runs next to all others. See [Lanes](#lanes). |
| `Timeout` | Seconds for each check. The default is 10. |
| `Ordered` | True when a case needs the result of a case before it. Then the cases run in the order of the file. Use it only if you cannot split the cases. A question to the user comes first anyway. |
| `OptIn` | `Crash`, `Teleport` or `Prompt` (needs a click from the user). The checks run only if the user turns that setting on. |
| `Virtual` | True when there is no global to find, such as a security check. |
| `IsValue` | True when the global is a table or a value, not a function. |
| `Blind` | One sentence. Use it only when no script can see if the function works, such as text in an external console. It says what the checks cannot prove. The page says the same. |

### Lanes

finalUNC tests many functions at the same time. Two checks must not touch the same thing at the same time: the same hook target, the same effect of [the judge](place/TESTBED.md#the-judge), the same object of the lobby, the same setting of the game. Put them in one lane. A new lane also needs its name in `src/Types.luau`.

| Lane | What its functions share |
| --- | --- |
| `Actors` | The Actor that runs the test code |
| `Drawing` | The list of all drawings, because `cleardrawcache` empties it |
| `FastFlags`, `Properties`, `Simulation`, `Teleport` | The fast flags, the scriptable state of a property, the simulation radius, the teleport queue |
| `Hooks` | `string.reverse`, the metatable of `game` and the nested functions of the game |
| `Input` | The cursor, the keys, the focus of the window and the clipboard |
| `Listener`, `Testbed` | A signal and a ClickDetector of the lobby |
| `PacketsSent`, `PacketsReceived`, `RakNet` | The packet hooks of one direction, the switch of the library |
| `Request`, `HttpGet`, `HttpPost`, `WebSocket` | The public echo servers. Each lane sends one request after the other, so the servers do not refuse them |
| `Solo` | Everything. These functions run alone, after all others, because they take the focus of the window, ask the executor for something that can open a window, or change the frame rate or the identity |

When the user turns `Prompt` on, each function with a question runs in `Solo`, so there is only one question at a time.

Each case has these fields, and can have its own `Timeout` and `OptIn`:

| Field | Meaning |
| --- | --- |
| `Name` | What the check proves, in a few words. |
| `Level` | `Core`: the function is not usable without this, so a failure marks it as Broken. `Strict`: an edge case, so a failure marks it as Partial. A function is in the score only if a Core check has a result. |
| `Expect` | The correct result in one plain sentence. |
| `Fix` | What the executor developer must change. Name the Luau structure, the Roblox API or the usual mistake. |
| `Run` | The check. It gets the `Test` object. |

## The Test object

`What` names the thing that you compare, such as "the return value of the hooked function".

| Compare | Use |
| --- | --- |
| `Test:Equal(Got, Want, What)` | Equal values. NaN equals NaN. |
| `Test:Differs(Got, Other, What)` | Different values |
| `Test:True(Got, What)`, `Test:False(Got, What)` | Exactly `true` or exactly `false` |
| `Test:Type(Got, "string", What)` | Checks the type and returns the value, and the type checker then knows its type. It asks the Luau VM, so an object from `newproxy` cannot pass as an Instance. |
| `Test:OneOf(Got, {A, B}, What)` | One of several values |
| `Test:Near(Got, Want, Tolerance, What)` | A number in a range |
| `Test:Same(Got, Want, What)` | Deep table comparison. It names the first path that differs. |
| `Test:Contains(List, Value, What)`, `Test:Lacks(List, Value, What)` | List membership, compared inside the VM and not with `rawequal`. `Contains` returns the key. |
| `Test:Rejects(What, Function, ...)` | The call must raise an error. Returns the error. |
| `Test:Runs(What, Function, ...)` | The call must not raise an error. Returns all results. |
| `Test:GivesNone(What, Function, ...)` | The call must give nil or raise an error |
| `Test:Try(Function, ...)` | An error and a result are both correct. Returns the same as `pcall`. |
| `Test:Fail(What, Expected, Got)` | Fails with your own text |

| Find | Use |
| --- | --- |
| `Test.Target`, `Test.TargetName` | The function under test and the name that it was found under |
| `Test:Need(Name)` | Gets another executor function, under each of its names. Skips the check if it is missing. The result has the type from `src/ExecutorTypes.luau`. |
| `Test:Find(Name)` | The same, but it gives nil if the function is missing |
| `Test:Has(Path)` | Gets the global with exactly this name, or nil |
| `Test:Skip(Reason)` | The game or the device cannot run this check. Never use it to hide a wrong result. |
| `Test:Unproven(Reason)` | The same as `Skip`, for a proof that only the finalUNC lobby can give. The report counts these functions in one line. |
| `Test:Note(Text)` | Adds information to the report |
| `Test.Describe(Value)` | The text that the report shows for a value |

| Make and clean | Use |
| --- | --- |
| `Test:Defer(Function)` | Cleanup. It always runs, in reverse order. |
| `Test:Connect(Signal, Function)` | Connects the function until the check ends. Returns the connection. |
| `Test:Make(ClassName, Properties?)` | An Instance that is destroyed after the check. The result has the type of its class, see `Classes` in `src/Types.luau`. The check fails if `Instance.new` gives an imitation. |
| `Test:Path(Extension?)` | A unique workspace path. The file or folder there is deleted after the check. |
| `Test.Clear(Path)` | Deletes a path from `Test:Path`, or a file in such a folder, right now |
| `Test:Random(Length?)` | A random string of lowercase letters and digits. The default length is 12. |
| `Test:Until(Function, Seconds?)` | Waits until the function returns a true value, for at most 3 seconds by default. Returns true or false, and does not fail by itself. |

## Proof from the game side

A script can imitate an executor. It puts wrappers in plain Luau around `game`, `typeof`, `debug.info` and all other globals, and each question that a check asks goes to these wrappers.

The rule: **a Core check must fail for a wrapper in plain Luau.** So do not ask the executor if its function works. Ask somebody that it does not control:

1. The Luau VM, through syntax: `("i4"):packsize()`, a table key, the error text of a wrong operation.
2. A script or an object of the game.
3. The engine, for example a file that loads or a size on the screen.
4. A server.

`require("@finalUNC/Support/Witness")` has the tools for this. Each one proves first that its answer is real.

| Function | Use |
| --- | --- |
| `Witness.Game(Test)` | The globals of a game script: `Game.typeof`, `Game.debug.info`, `Game.setmetatable`, `Game.string` and all others. They are the functions of Roblox, not those of the executor. |
| `Witness.IsNative(Game, Function)` | True for a real C function, such as the result of `newcclosure`. It reads the line too, because `loadstring(Code, "=[C]")` makes a Luau function with the source `[C]`. This does not prove what the function does: `coroutine.wrap` gives a C function to everybody. |
| `Witness.Stack(Game, Thread?)` | The source of each function on the stack, the nearest one first. `[C]` is always a real C function. Without a thread it reads the stack of the caller. A wrapper in plain Luau shows itself here. |
| `Witness.StartsInGame(Stack)`, `Witness.IsGameSource(Source)` | True if the thread belongs to a game script, and if this source is one |
| `Witness.Run(Test, Function, ...)` | A game script calls the function and returns its results. Outside of the lobby the default camera script does it, so the function must not wait there. |
| `Witness.Index(Test, Object, Key)` | A game script reads a member. Only the lobby has it. |
| `Witness.Listen(Test)` | Returns `Mark` and `WasHeard`. Call `Mark()` in a hook. `WasHeard(Seconds?)` is true if the hook ran for a game script. Use it where the lobby is missing. |

`require("@finalUNC/Support/Judge")` asks the server of the lobby. It knows secrets that the game hides where only a real function can find them, and it sees the effect of a change.

| Function | Use |
| --- | --- |
| `Judge.CheckAnswer(Test, Task, Value, What)` | The server says if the value is right |
| `Judge.CheckEffect(Test, Task, Change, Undo?)` | `Change` gets a random mark and puts it into the game. A game script must see it. |
| `Judge.Reaches(Test, Counter, Action)` | True if the server gets the event after `Action` |
| `Judge.Sealed(Test)` | The game functions that hold the secrets |
| `Judge.CheckGameText(Test, Read)`, `Judge.CheckInnerText(Test, Read)` | `Read` gets a function of the game and gives its constants or its bytecode. They must have a text that only the game knows. Works in most games. |
| `Judge.NeedDefault(Test, Module, Parent, Name)` | A function of a default Roblox module, such as `BaseOcclusion.new`. Use it for the proof outside of the lobby. |

If a proof is not possible in this game, these functions skip the check with `Test:Unproven`. In the lobby a proof is always possible, so a wrong answer there fails the check. A second function that is missing is no reason to skip a proof there: a fake leaves out the function that would expose it.

The judge also asks the server about a wrong value and about a change that nobody made. The answer must be `false`, so a hook that always says `true` fails.

### One proof for many checks

Some proofs are the same for each check of a function. For example, a file is real only if Roblox can load it. Write the proof one time and put it around the cases with `require("@finalUNC/Support/Proof")`:

```lua
Cases = Proof.AfterEach(Assets.NeedDisk, {
    {
        Name = "reads the text",
        ...
    }
})
```

| Function | Use |
| --- | --- |
| `Proof.AfterEach(Prove, Cases)` | Each check runs, then the proof. So a failure always counts, and a pass counts only with the proof. Use this one if a fake could pass the check. |
| `Proof.BeforeEach(Prove, Cases)` | First the proof, then the check. Use it if the check is wrong without it, for example when it needs another function that works. |
| `Proof.Once(FindDoubt)` | Makes a proof that runs one time for all functions. `FindDoubt` returns nil, or a text that says what is not proven. |
| `Proof.Shared(Perform)` | The same for any result: one slow try, and many checks read what it found |

These proofs exist: `Actors.NeedActor` (the code runs in a real Actor), `Assets.NeedDisk` (the files are on the disk), `Network.NewWebProof()` (a picture came from the web), `FastFlags.NeedEngine` (Roblox shows the value of a flag), `RakNet.NeedPackets` (a packet had the data of a remote), `Hooks.Prove` (hookfunction changes a function for the VM), `Threads.ProveOthHook`, `Protos.Prove`, `DrawnShapes.NeedProof`, `Console.NeedText` and `Console.NeedWindow`.

If no script can see the effect, only the user can. Then a check with `OptIn = "Prompt"` asks a question with `require("@finalUNC/Support/Question")` and saves the answer with `Question.Remember(Test.Target, true)`. The other checks use `Proof.AfterEach(Question.NeedUser(Reason), Cases)`: they always run, a failure counts, and a pass counts only after the user answered. If the user saw another function than `Test.Target`, call `Question.NeedAnswer(Test, Function, Reason)` in your own proof. The report counts these functions in one line.

A bad check. The executor made both functions, so a Luau table between them is enough to pass:

```lua
Run = function(Test: Test)
    local List: { string } = {}

    Test.Target(List, true)
    Test:True(Test:Need("isreadonly")(List), "isreadonly after setreadonly")
end
```

A good check. The game reads the flag, and the VM refuses the write:

```lua
Run = function(Test: Test)
    local Game, List: { string } = Witness.Game(Test), {}

    Test.Target(List, true)
    Test:True(Game.table.isfrozen(List), "table.isfrozen of a game script after setreadonly")
    Test:Rejects("a write to the table", function()
        List[1] = Values.RandomName()
    end)
end
```

Two more habits stop a script that knows this test:

- Take names, numbers and orders from `require("@finalUNC/Core/Values")`: `Values.RandomName(Length?)`, `Values.RandomNumber(First?, Last?)` and `Values.Shuffle(List)`. Do not use a fixed text such as `finalUNC` as a value, because a fixed value is easy to recognize. Paths from `Test:Path` keep their prefix, because the cleanup deletes only names with that prefix.
- Never give `Test` to a global function, such as `pcall(Action, Test)`. Write `pcall(function() Action(Test) end)`.

The end of this road: the executor compiles the test, so it can always change it, and it can change the text that `print` shows. A result that matters needs a second look from outside.

## Find a helper

A helper that more than one function needs is in `src/Support`. The files of one category have its name or the name of a part of it. Do not write a helper before you looked here.

**For all categories**

| File | What it does |
| --- | --- |
| `Witness` | Asks a game script: its globals, its stack, a call from the game |
| `Judge` | Asks the server of the lobby, and gives the game functions with known content |
| `Lobby` | Finds the objects of the lobby. `Lobby.Need` and `Lobby.NeedFixture` skip the check in other games |
| `Proof` | Puts a proof around many checks, and shares a slow try between them |
| `Question` | Asks the user, and remembers what the user saw |
| `Hooks` | A `hookfunction` that is proven to work, for checks that need a hook |
| `Compile` | Makes a function from source text with `loadstring` |
| `GameModules` | Loads and finds the ModuleScripts and scripts of the game |
| `Identity` | Reads and changes the identity of a thread, and tells which rights it has |
| `Memory` | Waits until the garbage collector ran |
| `Bytes` | Hex, Base64, random bytes, and a comparison that names the first wrong byte |
| `Compression` | Unpacks LZ4 and Zstandard data without the functions of the executor |
| `Assets` | Proves with images and sounds that Roblox can load a file. `Assets.NeedDisk` is the proof for all files |

**For one category**

| Category | File | What it does |
| --- | --- | --- |
| Actors | `Actors` | Runs code in an Actor and reads its report |
| | `ActorStates` | Checks the lists of states and threads, and the events for new Actors |
| | `CommChannels` | Opens a channel and collects its messages |
| Closures | `Closures` | Sample functions of each kind (Luau, C, newcclosure) and the checks that several functions share |
| | `Filters` | Makes filters and sends calls through them |
| | `Metamethods` | Hooks a metamethod of `game` safely, for hookmetamethod |
| | `Protos` | Nested functions: `debug.getproto`, `hookproto` and the ones of the game |
| Compatibility | `Compatibility` | Compares two names of one function, and runs a library as a hub does |
| Console | `Console` | Opens, closes and reads the console window |
| Crypt | `Crypt` | The published test vectors of AES and the cipher calls |
| Debug | `Debug` | Makes functions with random constants, upvalues and nested functions |
| Drawing | `Drawing` | Makes drawing objects and checks their properties |
| | `DrawnShapes` | Asks the user which number the shapes form |
| Environment | `Environment` | Finds the environments of scripts, and the search checks of getgc and filtergc |
| Filesystem | `Filesystem` | Paths, safe deletes, and the checks that load, move and write functions share |
| | `FileDialogs` | The windows that choose a file |
| | `FileWatcher` | Counts the events of a DirectoryWatcher |
| Input | `Input` | Runs a check while the mouse and the keyboard are quiet. `Input.Shared` lets many checks read one try |
| | `InputSession` | The state of this try: the events, the cursor, the focus |
| | `InputCases` | The cases of all click, press and release functions |
| Instances, Cache | `Instances` | Test objects, a second reference to an Instance, and event logs |
| Metatable | `Metatable` | The metatable of `game`, and objects with `__namecall` |
| Miscellaneous | `Clipboard` | Reads, writes and restores the clipboard, and pastes into a TextBox |
| | `FastFlags` | Finds a fast flag and reads it from the engine |
| | `FrameRate` | Measures the frame rate and restores the cap |
| | `Teleport` | Saves the teleport queue, and rejoins the game for the checks after a teleport |
| Network | `EchoServers` | Sends a request to a public server, and finds out who is guilty if it fails |
| | `Network` | The checks that all HTTP functions share |
| | `WebSockets` | Opens a socket to an echo server and waits for messages |
| RakNet | `PacketRecorder` | Adds a packet callback and saves what it gets |
| | `RakNet` | Watches the traffic one time, and proves that a packet is real |
| | `PacketChecks` | The checks that all packet functions share |
| Reflection | `Reflection` | Hides and shows properties, and picks random members |
| Regex | `Regex` | Reads the match objects of different executors |
| Scripts | `Scripts` | Copies modules of the game and checks lists of scripts |
| | `LiveScripts` | A game script that runs and waits |
| | `ModelFiles` | Reads and writes Roblox model files, for saveinstance |
| Security | `Security` | Calls a protected method without its arguments, so nothing can happen, and sees who refused it |
| | `Vulnerabilities` | Tries paths and addresses that must stay closed |
| Signals | `Signals` | Makes connections, and proves that getconnections and hooksignal work |
| Threads | `Threads` | Hooks of `oth`, threads for runonthread, and the end of a thread |

`require("@finalUNC/Core/Values")` compares values and makes random ones. `require("@finalUNC/Core/Env")` finds executor functions: `Env.Find(Name)` knows all aliases, `Env.Read(Object, Key)` gives nil if the read raises an error.

## Rules

What a check may say:

1. Test behavior that a source proves: the sUNC docs, the UNC docs, the executor docs, the Roblox docs or the Luau source. If good executors differ, accept each valid result with `OneOf`, or leave the check out.
2. A correct executor must pass every check. A stub must fail at least one Core check. A stub returns nothing, returns its first argument, returns a constant, or always raises an error. A wrapper in plain Luau must fail a Core check too, see [Proof from the game side](#proof-from-the-game-side).
3. One case checks one idea. Do not put unrelated asserts in one case.
4. Do not check the exact text of an error. Check that there is an error.
5. Do not depend on a specific game. The finalUNC lobby has exact fixtures for scripts, modules, actors, signals and remotes (see [`place/TESTBED.md`](place/TESTBED.md)). Try a fixture first with `require("@finalUNC/Support/Lobby")`, then search in the current game, and skip only when both fail.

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
- Load a file with its full name: `local Env = require("@finalUNC/Core/Env")`. All `require` lines are at the top. Only a file that touches Roblox when it loads, such as `Core/Window/Theme`, is loaded inside a function.
- Guard clauses before nested blocks.
- No comments. Use a name that says it. Only the type files have some, where a name is not enough.
- No `if ... then ... else` expressions.
- The build must compile with Luau 0.610, because older executors use it. darklua removes the types and turns `const` into `local`. Do not use other new syntax.
- Only characters that are on a US keyboard, in code and in pages.
- A helper that more than one function needs goes in the file of `src/Support` that has this job, see [Find a helper](#find-a-helper). Load it with `require("@finalUNC/Support/<File>")`, and give the variable the name of the file. A file in `Support` never loads a definition, and two files never load each other. darklua stops at such a circle.

## Types

All files are in strict mode, see [`src/.luaurc`](src/.luaurc). `python tools/build.py check` uses the types of the newest Roblox version.

| File | Types |
| --- | --- |
| `src/Types.luau` | `Definition`, `Case`, `Test`, `Record` and the others that all files share |
| `src/ExecutorTypes.luau` | The type of each executor function and of the objects that they return |
| `src/Core/Window/Types.luau` | The parts of the window |

1. No `any` where a type is known. A type that the checker finds alone needs no annotation: write `local Part = Test:Make("Part")`, not `local Part: any = Test:Make("Part")`.
2. Never hide an error with `any` or with a `::` cast. An error often shows a real mistake, such as a value that can be nil.
3. Parameters and results always have a type. A local has one when it starts empty, such as `local Names: { string } = {}`.
4. `any` is right for a value that only the executor knows, such as the result of `Test:Has`. Use `unknown` for a value that you only compare or show.
5. A new function needs its type in `Functions` in `src/ExecutorTypes.luau`. Take it from the `Signature`. The names there are the only ones that `Test:Need` and `Test:Find` accept, so a typing mistake in a name is an error. `Test:Make` and `Test:Type` know the common names, and take any other string too: then you get an `Instance` or `unknown`.
6. For one of these types alone, write `ExecutorTypes.Of<"hookfunction">`.

Some errors have a known reason:

| Error | What to do |
| --- | --- |
| `Argument count mismatch` for `pcall(Test.Target, Value)` | The checker does not leave out optional arguments here. Write `pcall(function() Test.Target(Value) end)` or use `Test:Try` |
| `None of the overloads for function` for `debug.info(Value, "s")` | `Value` is `any`. Give it the type `ExecutorTypes.Function` first |
| `Property 'string' does not exist on type 'Functions'` | The name is a variable. Give it the type of the names that it can have, such as `"getgc" \| "filtergc"` |
| `Expected this to be '"a" \| "b"', but got 'string'` | `X and "a" or "b"` gives a string. Use `if`, or two locals with the right type |
| `Type function instance ... depends on generic function parameters` | A parameter has no type. Write `function Input.Send(self: Session, ...)`, not `function Input:Send(...)` |

## The documentation page

Each page has the same order, so a reader finds everything fast:

1. `# name`, then one or two sentences: what it does and when a script needs it.
2. One line with the tier, the category and the aliases.
3. `## Syntax`, a `luau` code block.
4. `## Parameters` and `## Returns`, tables with name, type and description.
5. `## Behavior`, a short list. `## Errors`, a table.
6. `## Example`, a script that runs, with its output as comments.
7. `## Notes for executor developers`, how to build it and which mistakes to avoid.
8. `## What finalUNC checks`, only the two marker lines. The build writes the table between them.
9. `## See also`, links to related pages.

```md
<!-- checks:start -->
<!-- checks:end -->
```

A security page has `## What this protects`, `## Behavior`, `## Notes for executor developers` and `## What finalUNC checks`.

## The code

`src/init.luau` calls `Main.Start()` in `src/Main.luau`, and this starts the run. `src/Definitions.luau` is the list of all definitions, and the build writes it. The other files are in `src/Core`:

| File | What it does |
| --- | --- |
| `Settings.luau` | Reads `shared.finalUNC` and picks the functions to test |
| `Session.luau` | One run: it connects the runner, the window and the saved report |
| `Runner.luau` | Runs the checks, stops the ones that hang, and gives each function its status |
| `SelfTest.luau` | Runs before the first check. It gives the runner checks that must pass, fail and skip, and two real definitions with a function that does nothing. If one result is wrong, there is no score. |
| `Check.luau` | The `Test` object |
| `Values.luau` | Compares values and turns them into text |
| `Env.luau` | Finds executor functions, and calls them so that a bad one cannot stop the run |
| `TestFiles.luau` | Names and deletes the files that the checks make |
| `Flight.luau` | The flight recorder. It writes down which function runs, so the next run can name the one that crashed the game |
| `Report.luau` | The score and the text of the report |
| `Categories.luau` | The categories and their groups, for the window and the documentation |
| `Window/` | The window. `Window.luau` holds its state, and the other files draw its parts |

`Runner`, `Check`, `Env`, `Session` and `Settings` never give a definition, a job, a result or a `Test` object to a global function, because an executor can replace each of them. They use syntax (`List[#List + 1] = Value`, not `table.insert`), and `pcall` and `xpcall` only get a function without arguments. A check counts only when its code ran to the end, whatever `xpcall` says.
