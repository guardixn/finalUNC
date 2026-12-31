local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local LiveScripts = require("@finalUNC/Support/Scripts/LiveScripts")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getrunningscripts">

local function NeedLobby(Test: Test): ()
    Lobby.Need(Test, "a script that ended, and only such a script shows that the list comes from the threads")
end

local function WaitFor(Test: Test, Fixture: LiveScripts.Fixture, Script: Instance): { Instance }
    local List: { Instance } = {}

    LiveScripts.Expect(Test, Fixture, function(): (boolean, string)
        List = Test:Type(Test:Runs("getrunningscripts", Test.Target), "table", "the list of running scripts")

        return table.find(List, Script) ~= nil, Test.Describe(List)
    end, "the list of running scripts", "a list that contains the LocalScript that waits")

    return List
end

local Definition: Types.Definition = {
    Name = "getrunningscripts",
    Category = "Scripts",
    Tier = "Standard",
    Timeout = 20,
    Purpose = "Returns the scripts that run now in the global state of the caller",
    Signature = "getrunningscripts(): {BaseScript | ModuleScript}",
    Cases = Proof.AfterEach(NeedLobby, {
        {
            Name = "lists a script that waits",
            Level = "Core",
            Expect = "a LocalScript whose thread waits is in the list",
            Fix = "Walk the threads of the global state and read the script reference in the data behind lua_State.userdata. A yielded thread counts as running",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)

                WaitFor(Test, Fixture, Fixture.Script)
            end,
        },
        {
            Name = "asks the threads and not the properties",
            Level = "Core",
            Expect = "in the finalUNC lobby, the enabled LocalScript Stopped is not in the list, because its code ended. A Script with RunContext Client that waits is in the list",
            Fix = "Walk the threads of the global state. The class, the parent and the property Enabled only say that a script could run",
            Run = function(Test: Test)
                local Stopped = Lobby.NeedFixture(Test, "Scripts", "Stopped", "a script that ended")
                local Client =
                    Lobby.NeedFixture(Test, "Shared", "Scripts.ClientContext", "a Script that runs on the client")

                Memory.Collect(Test)

                local List = Test:Runs("getrunningscripts", Test.Target)

                Test:Contains(List, Client, "the list of running scripts, for the Script ClientContext")
                Test:Lacks(List, Stopped, "the list of running scripts, for the LocalScript Stopped")
            end,
        },
        {
            Name = "leaves out a script without code",
            Level = "Core",
            Expect = "an enabled LocalScript that has no bytecode is not in the list",
            Fix = "The property Enabled does not say that a script runs. Add a script only if a thread belongs to it",
            Run = function(Test: Test)
                local Parent = GameModules.PlayerScripts()

                if not Parent then
                    Test:Skip("this game has no PlayerScripts")
                end

                local Blank = Test:Make("LocalScript", {
                    Parent = Parent,
                })

                local List = Test:Runs("getrunningscripts", Test.Target)

                Test:Lacks(List, Blank, "the list of running scripts")

                if next(List) == nil then
                    Test:Skip("the list is empty, so a missing script proves nothing")
                end
            end,
        },
        {
            Name = "leaves out a disabled script",
            Level = "Core",
            Expect = "a LocalScript with bytecode that never ran, because it is disabled, is not in the list",
            Fix = "Do not use bytecode or the parent as proof. Return a script only if a thread belongs to it",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Disabled = Fixture.GetDisabled()

                Test:Lacks(WaitFor(Test, Fixture, Fixture.Script), Disabled, "the list of running scripts")
            end,
        },
        {
            Name = "lists only scripts",
            Level = "Core",
            Expect = "each entry is an Instance of a script class",
            Fix = "Return the script instances, not their threads, environments or closures",
            Run = function(Test: Test)
                local Result = Test:Runs("getrunningscripts", Test.Target)
                local Survey = Scripts.Survey(Test, Result, "the list of running scripts")

                Test:Equal(Survey.Strange, nil, "the first entry that is not a script")

                if Survey.Count == 0 then
                    Test:Skip("the list is empty, so there is no entry to look at")
                end
            end,
        },
        {
            Name = "lists a running script without a parent",
            Level = "Strict",
            Expect = "a LocalScript that lost its parent while its thread waits is still in the list",
            Fix = "Start from the threads and not from the descendants of game. A script keeps running after its parent becomes nil",
            Run = function(Test: Test)
                LiveScripts.CheckHidden(Test, function(Script): boolean
                    return table.find(Test:Runs("getrunningscripts", Test.Target), Script) ~= nil
                end, "the script is in the list after it lost its parent")
            end,
        },
        {
            Name = "leaves out a script that finished",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a LocalScript whose code ended is not in the list, although a connection of it still lives. A module that returned is not in the list either",
            Fix = "A connection keeps the thread of its script in memory after the code ended. Skip each thread whose coroutine status is dead",
            Run = function(Test: Test)
                local Finished =
                    Lobby.NeedFixture(Test, "Scripts", "Connected", "a script that ended while its connection lives")
                local Module = Lobby.NeedFixture(Test, "Shared", "Modules.Loaded", "a module that returned")
                local List = Test:Runs("getrunningscripts", Test.Target)

                Test:Lacks(List, Finished, "the list of running scripts, for the LocalScript Connected")
                Test:Lacks(List, Module, "the list of running scripts, for the ModuleScript Loaded")
            end,
        },
        {
            Name = "leaves out a script of an Actor",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a LocalScript that runs in the Luau state of an Actor is not in the list",
            Fix = "Walk only the threads of the Luau state that calls the function. An Actor has its own state, and getactorthreads is the way to its scripts",
            Run = function(Test: Test)
                local Worker =
                    Lobby.NeedFixture(Test, "Scripts", "Actors.Parallel.Worker", "a script that runs in an Actor")

                Test:Lacks(Test:Runs("getrunningscripts", Test.Target), Worker, "the list of running scripts")
            end,
        },
        {
            Name = "does not read the script global",
            Level = "Strict",
            Expect = "a running script stays in the list after it sets its script global to nil",
            Fix = "Read the script reference that the engine keeps for each thread. The global script is a normal value that game code can change",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)

                WaitFor(Test, Fixture, Fixture.Script)

                local Result = LiveScripts.WithScript(Test, Fixture, nil, Test.Target)

                Test:Contains(Result, Fixture.Script, "the list while the script global is nil")
            end,
        },
        {
            Name = "lists each script once",
            Level = "Strict",
            Expect = "two running scripts are both in the list, and no script is there two times",
            Fix = "One script can own many threads. Keep a set of script pointers while you walk the threads",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Second = Fixture.GetSecond()

                WaitFor(Test, Fixture, Fixture.Script)

                local Value = WaitFor(Test, Fixture, Second)
                local Result = Scripts.Survey(Test, Value, "the list of running scripts").Repeated

                Test:Equal(Result, nil, "the first script that is in the list again")
            end,
        },
        {
            Name = "leaves out CoreScripts",
            Level = "Strict",
            Expect = "no entry has the class CoreScript",
            Fix = "CoreScripts run in another global state. Walk only the threads of the state of the caller, and skip the class CoreScript",
            Run = function(Test: Test)
                local Result = Test:Runs("getrunningscripts", Test.Target)
                local Survey = Scripts.Survey(Test, Result, "the list of running scripts")

                Test:Equal(Survey.Core, nil, "the first CoreScript in the list")

                if Survey.Count == 0 then
                    Test:Skip("the list is empty, so a missing CoreScript proves nothing")
                end
            end,
        },
        {
            Name = "knows which scripts of the game still run",
            Level = "Core",
            Expect = "of twelve scripts of the finalUNC lobby, the list has exactly those that still wait, and none that has finished",
            Fix = "Look at the threads of the VM and collect their scripts. The property Enabled is true for all twelve",
            Run = function(Test: Test)
                local List, Running: { string } = Test:Type(Test.Target(), "table", "the return value"), {}

                for Position: number, v: LocalScript in Judge.Twins(Test) do
                    Running[Position] = Values.Has(List, v) and "1" or "0"
                end

                Judge.CheckAnswer(Test, "Running", table.concat(Running, " "), "which of the twelve scripts still run")
            end,
        },
    }),
}

return Definition
