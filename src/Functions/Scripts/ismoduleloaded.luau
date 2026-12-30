local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"ismoduleloaded">

local function IsLoaded(Test: Test, Module: ModuleScript): unknown
    return Test:Runs("ismoduleloaded on a module", Test.Target, Module)
end

local Definition: Types.Definition = {
    Name = "ismoduleloaded",
    Category = "Scripts",
    Tier = "Optional",
    Purpose = "Says if a ModuleScript ran through require",
    Signature = "ismoduleloaded(Module: ModuleScript): boolean",
    Cases = {
        {
            Name = "the result follows require",
            Level = "Core",
            Expect = "exactly false before require and exactly true after it",
            Fix = "Read the load state that the engine keeps for the ModuleScript, and push it with lua_pushboolean. If your require does not use the engine module cache, fix that first",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                Test:False(IsLoaded(Test, Module), "the result before require")
                GameModules.Need(Test, Module)
                Test:True(IsLoaded(Test, Module), "the result after require")
            end,
        },
        {
            Name = "the result follows a require of the game",
            Level = "Core",
            Expect = "exactly false before a game script requires a new module and exactly true after it",
            Fix = "Read the load state in the Luau state of the game. A list of the require calls of the executor does not have this module",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                Test:False(IsLoaded(Test, Module), "the result before the require")

                if not Scripts.LoadInGame(Test, Module) then
                    Test:Skip("a game script could not load a copy of a game module")
                end

                Test:True(IsLoaded(Test, Module), "the result after the require")
            end,
        },
        {
            Name = "a module that raised an error is not loaded",
            Level = "Strict",
            Expect = "a module whose code stopped with an error gives false",
            Fix = "The engine has two states for a module that ended: with a value and with an error. Return true only for the first one",
            Run = function(Test: Test)
                Test:False(IsLoaded(Test, Scripts.FailInGame(Test)), "the result for a module that raised an error")
            end,
        },
        {
            Name = "tells two copies apart",
            Level = "Strict",
            Expect = "if two modules have the same code and only one was required, the other one gives false",
            Fix = "Look up the instance itself. Do not compare names, bytecode or hashes",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test), Scripts.Fresh(Test)

                GameModules.Need(Test, First)
                Test:True(IsLoaded(Test, First), "the result for the required copy")
                Test:False(IsLoaded(Test, Second), "the result for the other copy")
            end,
        },
        {
            Name = "knows modules that the game loaded",
            Level = "Strict",
            Expect = "a module that a game script required gives true, although the executor never required it",
            Fix = "Do not keep a list of the require calls of the executor. Read the load state in the Luau state of the game",
            Run = function(Test: Test)
                Test:True(
                    Scripts.LoadedByGame(Test, function(Module: ModuleScript): boolean
                        return IsLoaded(Test, Module) == true
                    end),
                    "the result for a module that the game loaded"
                )
            end,
        },
        {
            Name = "agrees with getloadedmodules",
            Level = "Strict",
            Expect = "each of the first 50 modules in the list of getloadedmodules gives true",
            Fix = "Use one function for both. getloadedmodules is the list of the modules for which ismoduleloaded gives true",
            Run = function(Test: Test)
                GameModules.Need(Test, Scripts.Fresh(Test))

                local List = Test:Runs("getloadedmodules", Test:Need("getloadedmodules"))

                for Index: number, v: ModuleScript in Test:Type(List, "table", "the list of loaded modules") do
                    if Index > 50 then
                        break
                    end

                    Test:True(IsLoaded(Test, v), `the result for entry {Index} of getloadedmodules`)
                end
            end,
        },
        {
            Name = "a script that is not a module is not loaded",
            Level = "Strict",
            Expect = "a LocalScript gives false or an error",
            Fix = "Check the class before you read the load state. In a LocalScript the same offset holds other data",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = Test:Try(Test.Target, Test:Make("LocalScript"))

                Test:False(Success and Result, "the result for a LocalScript")
            end,
        },
    },
}

return Definition
