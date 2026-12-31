local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"require">

local Definition: Types.Definition = {
    Name = "require",
    Category = "Scripts",
    Tier = "Standard",
    Purpose = "Runs a ModuleScript once and returns its value, from executor code",
    Signature = "require(Module: ModuleScript): any",
    Cases = {
        {
            Name = "loads a game module",
            Level = "Core",
            Expect = "a ModuleScript of the game runs on the executor thread and gives its table",
            Fix = "The engine refuses game modules on a thread with the identity of a RobloxScript. Set the identity to 2 for the call, then restore it",
            Run = function(Test: Test)
                local Result = Test:Runs("require on a game module", Test.Target, Scripts.Fresh(Test))

                Test:Type(Result, "table", "the value of the module")
            end,
        },
        {
            Name = "gives the value of the module",
            Level = "Core",
            Expect = "a module that is a plain table gives this table with each number, text and boolean",
            Fix = "Return the value that the engine keeps for the module. If fields are missing, the module ran with a wrong environment or its error was hidden",
            Run = function(Test: Test)
                local Module = Lobby.NeedFixture(Test, "Shared", "Modules.Config", "a module with a known value")
                local _, Want = Scripts.Data(Test)
                local Result = Test:Runs("require on the module Config", Test.Target, Module)

                Test:Same(Result, Want, "the value of the module Config")
            end,
        },
        {
            Name = "gives the same value again",
            Level = "Core",
            Expect = "a second call gives the same table, because the module runs only once",
            Fix = "Call the require of the engine, which has a cache. Do not run the bytecode again for each call",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)
                local Result = Test:Runs("the first require", Test.Target, Module)
                local First = Test:Type(Result, "table", "the first value")

                Test:Equal(Test:Runs("the second require", Test.Target, Module), First, "the second value")
            end,
        },
        {
            Name = "keeps two copies apart",
            Level = "Core",
            Expect = "two copies of one module give two tables with the same fields",
            Fix = "Use the ModuleScript instance as the key of the cache, not its name, its path or its bytecode",
            Run = function(Test: Test)
                local Result = Test:Runs("require on the first copy", Test.Target, Scripts.Fresh(Test))
                local First = Test:Type(Result, "table", "the first value")
                local Second = Test:Runs("require on the second copy", Test.Target, Scripts.Fresh(Test))

                Scripts.Compare(Test, Second, First, "the second value")
                Test:Differs(Second, First, "the second value")
            end,
        },
        {
            Name = "shares the value between threads",
            Level = "Strict",
            Expect = "a new thread gets the same table as the first thread",
            Fix = "Keep one cache for the Luau state. Do not keep a cache for each thread or each environment",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)
                local Result = Test:Runs("the first require", Test.Target, Module)
                local First = Test:Type(Result, "table", "the first value")
                local Results: ExecutorTypes.Table? = nil

                task.spawn(function(): ()
                    Results = table.pack(pcall(Test.Target, Module))
                end)
                Test:Until(function(): boolean
                    return Results ~= nil
                end)

                local Other = Test:Type(Results, "table", "the results of require on the new thread")

                Test:True(Other[1], "require worked on the new thread")
                Test:Equal(Other[2], First, "the value on the new thread")
            end,
        },
        {
            Name = "shares the value with the game",
            Level = "Strict",
            Expect = "the executor and a game script get the same table for one module, so each sees the changes of the other",
            Fix = "Use the module cache of the game state. A copy that only the executor sees makes every change to a game module useless",
            Run = function(Test: Test)
                local Module, Other: unknown = Scripts.Fresh(Test), nil
                local Result = Test:Runs("require on a game module", Test.Target, Module)
                local Require = Witness.Game(Test).require

                Witness.Run(Test, function(): ()
                    Other = Require(Module)
                end)
                Test:Equal(
                    Other,
                    Test:Type(Result, "table", "the value of the module"),
                    "the value that a game script gets"
                )
            end,
        },
        {
            Name = "keeps the identity of the caller",
            Level = "Strict",
            Expect = "the thread identity is the same before and after the call, also when the call raises an error",
            Fix = "Restore the identity on each exit: after the result, after an error and after a yield",
            Run = function(Test: Test)
                local GetIdentity = Test:Need("getthreadidentity")
                local Before = GetIdentity()

                Test:Runs("require on a game module", Test.Target, Scripts.Fresh(Test))
                Test:Equal(GetIdentity(), Before, "the identity after the call")
                Test:Try(Test.Target, Test:Make("Folder"))
                Test:Equal(GetIdentity(), Before, "the identity after an error")
            end,
        },
        {
            Name = "rejects values that are not modules",
            Level = "Strict",
            Expect = "a Folder, a LocalScript and nil raise an error",
            Fix = "Accept only a ModuleScript. Give all other values to the require of the engine, which raises the error",
            Run = function(Test: Test)
                Test:Rejects("require(Folder)", Test.Target, Test:Make("Folder"))
                Test:Rejects("require(LocalScript)", Test.Target, Test:Make("LocalScript"))
                Test:Rejects("require(nil)", Test.Target, nil)
                Scripts.NeedModule(Test)
            end,
        },
        {
            Name = "reads a module that only the game has",
            Level = "Core",
            Expect = "a module of the finalUNC lobby without a parent gives the same table that the game script filled",
            Fix = "Take the cached result of the module when the game has already loaded it. A second run of the code gives an empty table",
            Run = function(Test: Test)
                local List = Test:Type(Test:Need("getloadedmodules")(), "table", "the result of getloadedmodules")

                for _, v: ModuleScript in List do
                    if v.Name == "TestbedCopy" and v.Parent == nil then
                        local Result =
                            Test:Type(Test:Runs("require of the module", Test.Target, v), "table", "the result")

                        Judge.CheckAnswer(
                            Test,
                            "Module",
                            rawget(Result, "Secret"),
                            "the text in the table of the module"
                        )
                        return
                    end
                end

                Test:Unproven("only the finalUNC lobby has a loaded module without a parent that this check knows")
            end,
        },
    },
}

return Definition
