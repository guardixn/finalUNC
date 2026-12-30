# Writing checks

[Documentation](README.md) | [Guide](Guide.md) | [Settings](Settings.md) | [How to contribute](../CONTRIBUTING.md)

This is the reference for people who add or change a check. For your first one, start with [CONTRIBUTING.md](../CONTRIBUTING.md#your-first-check).

- [The definition](#the-definition): the fields of a function and of a check, and [lanes](#lanes)
- [The Test object](#the-test-object): compare, find, make and clean
- [Proof from the game side](#proof-from-the-game-side): checks that a fake can't pass
- [Find a helper](#find-a-helper): what `src/Support` already has
- [Types](#types): how to write them, and what the common errors mean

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
| `Category` | The folder of the file. A new category also needs a place in `src/Shared/Categories.luau` and in `src/Types.luau`. |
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

finalUNC tests many functions at the same time. Two checks must not touch the same thing at the same time: the same hook target, the same effect of [the judge](../place/TESTBED.md#the-judge), the same object of the lobby, the same setting of the game. Put them in one lane. A new lane also needs its name in `src/Types.luau`.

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

`require("@finalUNC/Support/Proof/Witness")` has the tools for this. Each one proves first that its answer is real.

| Function | Use |
| --- | --- |
| `Witness.Game(Test)` | The globals of a game script: `Game.typeof`, `Game.debug.info`, `Game.setmetatable`, `Game.string` and all others. They are the functions of Roblox, not those of the executor. |
| `Witness.IsNative(Game, Function)` | True for a real C function, such as the result of `newcclosure`. It reads the line too, because `loadstring(Code, "=[C]")` makes a Luau function with the source `[C]`. This does not prove what the function does: `coroutine.wrap` gives a C function to everybody. |
| `Witness.Stack(Game, Thread?)` | The source of each function on the stack, the nearest one first. `[C]` is always a real C function. Without a thread it reads the stack of the caller. A wrapper in plain Luau shows itself here. |
| `Witness.StartsInGame(Stack)`, `Witness.IsGameSource(Source)` | True if the thread belongs to a game script, and if this source is one |
| `Witness.Run(Test, Function, ...)` | A game script calls the function and returns its results. Outside of the lobby the default camera script does it, so the function must not wait there. |
| `Witness.Index(Test, Object, Key)` | A game script reads a member. Only the lobby has it. |
| `Witness.Listen(Test)` | Returns `Mark` and `WasHeard`. Call `Mark()` in a hook. `WasHeard(Seconds?)` is true if the hook ran for a game script. Use it where the lobby is missing. |

`require("@finalUNC/Support/Proof/Judge")` asks the server of the lobby. It knows secrets that the game hides where only a real function can find them, and it sees the effect of a change.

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

Some proofs are the same for each check of a function. For example, a file is real only if Roblox can load it. Write the proof one time and put it around the cases with `require("@finalUNC/Support/Proof/Proof")`:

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

If no script can see the effect, only the user can. Then a check with `OptIn = "Prompt"` asks a question with `require("@finalUNC/Support/Proof/Question")` and saves the answer with `Question.Remember(Test.Target, true)`. The other checks use `Proof.AfterEach(Question.NeedUser(Reason), Cases)`: they always run, a failure counts, and a pass counts only after the user answered. If the user saw another function than `Test.Target`, call `Question.NeedAnswer(Test, Function, Reason)` in your own proof. The report counts these functions in one line.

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

- Take names, numbers and orders from `require("@finalUNC/Shared/Values")`: `Values.RandomName(Length?)`, `Values.RandomNumber(First?, Last?)` and `Values.Shuffle(List)`. Do not use a fixed text such as `finalUNC` as a value, because a fixed value is easy to recognize. Paths from `Test:Path` keep their prefix, because the cleanup deletes only names with that prefix.
- Never give `Test` to a global function, such as `pcall(Action, Test)`. Write `pcall(function() Action(Test) end)`.

The end of this road: the executor compiles the test, so it can always change it, and it can change the text that `print` shows. A result that matters needs a second look from outside.

## Find a helper

A helper that more than one function needs is in `src/Support`, in a folder for its topic: `require("@finalUNC/Support/Closures/Hooks")`. Do not write a helper before you looked here.

**For all categories**

| File | What it does |
| --- | --- |
| `Proof/Witness` | Asks a game script: its globals, its stack, a call from the game |
| `Proof/Judge` | Asks the server of the lobby, and gives the game functions with known content |
| `Proof/Lobby` | Finds the objects of the lobby. `Lobby.Need` and `Lobby.NeedFixture` skip the check in other games |
| `Proof/Proof` | Puts a proof around many checks, and shares a slow try between them |
| `Proof/Question` | Asks the user, and remembers what the user saw |
| `Closures/Hooks` | A `hookfunction` that is proven to work, for checks that need a hook |
| `Closures/Compile` | Makes a function from source text with `loadstring` |
| `Scripts/GameModules` | Loads and finds the ModuleScripts and scripts of the game |
| `Instances/Identity` | Reads and changes the identity of a thread, and tells which rights it has |
| `Closures/Memory` | Waits until the garbage collector ran |
| `Files/Bytes` | Hex, Base64, random bytes, and a comparison that names the first wrong byte |
| `Scripts/Compression` | Unpacks LZ4 and Zstandard data without the functions of the executor |
| `Files/Assets` | Proves with images and sounds that Roblox can load a file. `Assets.NeedDisk` is the proof for all files |

**For one category**

| Category | File | What it does |
| --- | --- | --- |
| Actors | `Actors/Actors` | Runs code in an Actor and reads its report |
| | `Actors/ActorStates` | Checks the lists of states and threads, and the events for new Actors |
| | `Actors/CommChannels` | Opens a channel and collects its messages |
| Closures | `Closures/Closures` | Sample functions of each kind (Luau, C, newcclosure) and the checks that several functions share |
| | `Closures/Filters` | Makes filters and sends calls through them |
| | `Closures/Metamethods` | Hooks a metamethod of `game` safely, for hookmetamethod |
| | `Closures/Protos` | Nested functions: `debug.getproto`, `hookproto` and the ones of the game |
| Compatibility | `Client/Compatibility` | Compares two names of one function, and runs a library as a hub does |
| Console | `Screen/Console` | Opens, closes and reads the console window |
| Crypt | `Files/Crypt` | The published test vectors of AES and the cipher calls |
| Debug | `Closures/Debug` | Makes functions with random constants, upvalues and nested functions |
| Drawing | `Screen/Drawing` | Makes drawing objects and checks their properties |
| | `Screen/DrawnShapes` | Asks the user which number the shapes form |
| Environment | `Scripts/Environment` | Finds the environments of scripts, and the search checks of getgc and filtergc |
| Filesystem | `Files/Filesystem` | Paths, safe deletes, and the checks that load, move and write functions share |
| | `Files/FileDialogs` | The windows that choose a file |
| | `Files/FileWatcher` | Counts the events of a DirectoryWatcher |
| Input | `Input/Input` | Runs a check while the mouse and the keyboard are quiet. `Input.Shared` lets many checks read one try |
| | `Input/InputSession` | The state of this try: the events, the cursor, the focus |
| | `Input/InputCases` | The cases of all click, press and release functions |
| Instances, Cache | `Instances/Instances` | Test objects, a second reference to an Instance, and event logs |
| Metatable | `Closures/Metatable` | The metatable of `game`, and objects with `__namecall` |
| Miscellaneous | `Input/Clipboard` | Reads, writes and restores the clipboard, and pastes into a TextBox |
| | `Client/FastFlags` | Finds a fast flag and reads it from the engine |
| | `Client/FrameRate` | Measures the frame rate and restores the cap |
| | `Client/Teleport` | Saves the teleport queue, and rejoins the game for the checks after a teleport |
| Network | `Network/EchoServers` | Sends a request to a public server, and finds out who is guilty if it fails |
| | `Network/Network` | The checks that all HTTP functions share |
| | `Network/WebSockets` | Opens a socket to an echo server and waits for messages |
| RakNet | `Network/PacketRecorder` | Adds a packet callback and saves what it gets |
| | `Network/RakNet` | Watches the traffic one time, and proves that a packet is real |
| | `Network/PacketChecks` | The checks that all packet functions share |
| Reflection | `Instances/Reflection` | Hides and shows properties, and picks random members |
| Regex | `Files/Regex` | Reads the match objects of different executors |
| Scripts | `Scripts/Scripts` | Copies modules of the game and checks lists of scripts |
| | `Scripts/LiveScripts` | A game script that runs and waits |
| | `Scripts/ModelFiles` | Reads and writes Roblox model files, for saveinstance |
| Security | `Security/Security` | Calls a protected method without its arguments, so nothing can happen, and sees who refused it |
| | `Security/Vulnerabilities` | Tries paths and addresses that must stay closed |
| Signals | `Instances/Signals` | Makes connections, and proves that getconnections and hooksignal work |
| Threads | `Closures/Threads` | Hooks of `oth`, threads for runonthread, and the end of a thread |

`require("@finalUNC/Shared/Values")` compares values and makes random ones. `require("@finalUNC/Shared/Env")` finds executor functions: `Env.Find(Name)` knows all aliases, `Env.Read(Object, Key)` gives nil if the read raises an error.

## Types

All files are in strict mode, see [`src/.luaurc`](../src/.luaurc). `python tools/build.py check` uses the types of the newest Roblox version.

| File | Types |
| --- | --- |
| `src/Types.luau` | `Definition`, `Case`, `Test`, `Record` and the others that all files share |
| `src/ExecutorTypes.luau` | The type of each executor function and of the objects that they return |
| `src/Window/Types.luau` | The parts of the window |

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
