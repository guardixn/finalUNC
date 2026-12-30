local Environment = require("@finalUNC/Support/Scripts/Environment")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local LiveScripts = require("@finalUNC/Support/Scripts/LiveScripts")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getsenv">

local function GetRunning(Test: Test): (LocalScript, ExecutorTypes.Table)
    local Script: LocalScript?, Result: ExecutorTypes.Table? = nil, nil

    Test:Until(function(): boolean
        Script, Result = Environment.Running(Test.Target)

        return Result ~= nil
    end, 2)

    if Script and Result then
        return Script, Result
    end

    local Known: LocalScript = Environment.KnownScript()
        or Test:Skip(
            "the character has no default Animate script, and no other LocalScript of the player has an environment"
        )
    local Name: string = `the running script {Known.Name}`

    return Known, Test:Type(Test:Runs(`the call with {Name}`, Test.Target, Known), "table", `the environment of {Name}`)
end

local Definition: Types.Definition = {
    Name = "getsenv",
    Category = "Environment",
    Tier = "Standard",
    Purpose = "Returns the global table of one running script",
    Signature = "getsenv(Script: LocalScript | ModuleScript | Script): {[any]: any}?",
    Cases = {
        {
            Name = "gives the environment of a running script",
            Level = "Core",
            Expect = "the result is a table, and its script global is the script that was passed",
            Fix = "Find the Luau thread that runs the script and return its gt table. Compare the Instance pointer and not the name, and do not return the environment of the caller",
            Run = function(Test: Test)
                local Script, Result = GetRunning(Test)

                Test:Equal(Result.script, Script, "the script global in the result")
            end,
        },
        {
            Name = "has the globals that the script made",
            Level = "Core",
            Expect = "in the finalUNC lobby, the global TestbedSecret of the script Vault has the text that only this script and the server know",
            Fix = "Return the table that the code of the script writes to. A new table with only a script field, or the game globals that it inherits from, does not have this global",
            Run = function(Test: Test)
                local Script =
                    Lobby.NeedFixture(Test, "Scripts", "Vault", "a script with a global that only the server knows")

                Judge.NeedSession(Test)

                local Result = Test:Type(
                    Test:Runs("the call with the script Vault", Test.Target, Script),
                    "table",
                    "the environment of the script Vault"
                )

                Judge.CheckAnswer(
                    Test,
                    "Environment",
                    rawget(Result, "TestbedSecret"),
                    "the text of the global TestbedSecret"
                )
            end,
        },
        {
            Name = "gives the same live table each time",
            Level = "Core",
            Expect = "two calls return the same table, and a value that is written to the first is in the second",
            Fix = "Push the existing gt or env table of the script. Do not build a new table and do not copy the globals",
            Run = function(Test: Test)
                local Script, Result = GetRunning(Test)
                local Key: string, Value: string = Values.RandomName(), Values.RandomName()

                Test:Defer(function(): ()
                    Result[Key] = nil
                end)

                Result[Key] = Value

                local Again = Test:Type(Test.Target(Script), "table", "the result of the second call")

                Test:Equal(Again[Key], Value, "the written value in the second result")
                Test:Equal(Again, Result, "the second result")
            end,
        },
        {
            Name = "gives the environment of module functions",
            Level = "Core",
            Expect = "for a loaded ModuleScript the result is the environment of the functions of the module. In the finalUNC lobby it has a global that the code of the module set",
            Fix = "The thread of a module ends when the module returns, so a search in the running threads does not find it. Use the env field of the closures of the module",
            Run = function(Test: Test)
                Environment.CheckModule(Test)
            end,
        },
        {
            Name = "inherits from the game and not from the executor",
            Level = "Strict",
            Expect = "the environment has the global game, and it does not have getgenv or hookfunction",
            Fix = "Return the table of the script itself, which has __index = the game globals. If executor functions are in it, they are registered in the globals of the game or the result is an executor table",
            Run = function(Test: Test)
                local _, Result = GetRunning(Test)

                Test:Equal(Result.game, game, "game in the environment")
                Test:Equal(Result.getgenv, nil, "getgenv in the environment")
                Test:Equal(Result.hookfunction, nil, "hookfunction in the environment")
            end,
        },
        {
            Name = "gives the environment of a running script without a parent",
            Level = "Strict",
            Expect = "a LocalScript that lost its parent while its thread waits still gives its environment",
            Fix = "Find the thread that belongs to the script, and do not ask if the script is in the game. A script keeps running after its parent becomes nil",
            Run = function(Test: Test)
                LiveScripts.CheckHidden(Test, function(Script): boolean
                    local Success: boolean, Space: any = pcall(Test.Target, Script)

                    return Success and type(Space) == "table" and rawget(Space, "script") == Script
                end, "the script gives its environment after it lost its parent")
            end,
        },
        {
            Name = "does not need the script global",
            Level = "Strict",
            Expect = "a running script gives its environment while its script global is nil",
            Fix = "Compare the script reference that the engine keeps for each thread. The global script is a normal value that game code can change",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Space: unknown, Found: unknown = Test.Target(Fixture.Script), nil

                Found = LiveScripts.WithScript(Test, Fixture, nil, function(): unknown
                    return Test.Target(Fixture.Script)
                end)
                Test:Type(Space, "table", "the environment of the script")
                Test:Equal(Found, Space, "the environment while the script global is nil")
            end,
        },
        {
            Name = "gives nothing for a script that never ran",
            Level = "Strict",
            Expect = "a new LocalScript has no environment, so the call raises an error or returns nil",
            Fix = "Raise an error (or return nil) if no thread or closure belongs to the script. Do not make a table with only a script field, and do not return the globals of the game",
            Run = function(Test: Test)
                Test:GivesNone("a LocalScript that never ran", Test.Target, Test:Make("LocalScript"))
                Environment.NeedAnswer(Test)
            end,
        },
        {
            Name = "gives nothing for a module that was never required",
            Level = "Strict",
            Expect = "a new ModuleScript and a copy of a game module have no environment, so the call raises an error or returns nil. The code of the module does not run",
            Fix = "Only look for an existing environment. Do not require the module and do not make a table for it",
            Run = function(Test: Test)
                Environment.CheckUnloaded(Test)
            end,
        },
        {
            Name = "gives nothing for an Instance that is not a script",
            Level = "Strict",
            Expect = "a Folder has no environment, so the call raises an error or returns nil",
            Fix = "Check the class of the Instance before you read script fields. A Folder has other data at the offsets of a script, so a missing check can also crash",
            Run = function(Test: Test)
                Test:GivesNone("a Folder", Test.Target, Test:Make("Folder"))
                Environment.NeedAnswer(Test)
            end,
        },
        {
            Name = "gives no table from the Luau state of an Actor",
            Level = "Strict",
            Expect = "for a script inside an Actor the call returns nil or raises an error",
            Fix = "Compare the global field of the script thread with the global field of the calling thread. If they differ, push nil. A table from another Luau state must not get into this one, because the two garbage collectors then damage each other",
            Run = function(Test: Test)
                local Script = Environment.LocalScripts(true)[1]

                if not Script then
                    Test:Skip("this game has no LocalScript inside an Actor")
                end

                Test:GivesNone("a LocalScript inside an Actor", Test.Target, Script)
                Environment.NeedAnswer(Test)
            end,
        },
        {
            Name = "runs no foreign code while it searches",
            Level = "Strict",
            Expect = "the search does not call metamethods of environments that it passes",
            Fix = "Read the script field of each candidate with lua_rawgetfield, and compare it only if it is an Instance. lua_getfield calls the __index function of a custom environment, and an error in it stops the search",
            Run = function(Test: Test)
                Environment.CheckRawSearch(Test)
            end,
        },
    },
}

return Definition
