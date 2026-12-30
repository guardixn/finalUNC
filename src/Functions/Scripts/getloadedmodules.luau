local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getloadedmodules">

local Definition: Types.Definition = {
    Name = "getloadedmodules",
    Category = "Scripts",
    Tier = "Standard",
    Purpose = "Returns every ModuleScript whose code ran to its end through require",
    Signature = "getloadedmodules(): {ModuleScript}",
    Cases = {
        {
            Name = "the list follows require",
            Level = "Core",
            Expect = "a module is not in the list before require, and it is in the list after require",
            Fix = "Read the load state that the engine keeps for each ModuleScript. If your require does not use the engine module cache, fix that first",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                Test:Lacks(Test:Runs("getloadedmodules", Test.Target), Module, "the list before require")
                GameModules.Need(Test, Module)
                Test:Contains(Test:Runs("getloadedmodules", Test.Target), Module, "the list after require")
            end,
        },
        {
            Name = "the list follows a require of the game",
            Level = "Core",
            Expect = "a new module is not in the list before a game script requires it, and it is in the list after that",
            Fix = "Read the load state that the engine keeps for each ModuleScript in the Luau state of the game. A list of the require calls of the executor does not have this module",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                Test:Lacks(Test:Runs("getloadedmodules", Test.Target), Module, "the list before the require")

                if not Scripts.LoadInGame(Test, Module) then
                    Test:Skip("a game script could not load a copy of a game module")
                end

                Test:Contains(Test:Runs("getloadedmodules", Test.Target), Module, "the list after the require")
            end,
        },
        {
            Name = "lists only ModuleScripts",
            Level = "Core",
            Expect = "the list has entries, and each entry is a ModuleScript",
            Fix = "Return the ModuleScript instances, not the values that they return, and leave out LocalScripts",
            Run = function(Test: Test)
                GameModules.Need(Test, Scripts.Fresh(Test))

                local Result = Test:Runs("getloadedmodules", Test.Target)
                local Survey = Scripts.Survey(Test, Result, "the list of loaded modules")

                Test:True(Survey.Count > 0, "the list has an entry after require")
                Test:Equal(Survey.Strange or Survey.Other, nil, "the first entry that is not a ModuleScript")
            end,
        },
        {
            Name = "tells two copies apart",
            Level = "Strict",
            Expect = "if two modules have the same code and only one was required, only that one is in the list",
            Fix = "Compare instances. Do not find modules by name, by bytecode or by a shared proto",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test), Scripts.Fresh(Test)

                GameModules.Need(Test, First)

                local List = Test:Runs("getloadedmodules", Test.Target)

                Test:Contains(List, First, "the list of loaded modules")
                Test:Lacks(List, Second, "the list of loaded modules")
            end,
        },
        {
            Name = "does not search the script global of functions",
            Level = "Strict",
            Expect = "a module that nobody required is not in the list, although a function has it as its script global",
            Fix = "Do not scan the garbage collector for functions whose environment has a ModuleScript in script. Read the load state that the engine keeps for each module",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test), Scripts.Fresh(Test)
                local Decoy: any = setfenv(function(): () end, {
                    script = Second,
                })

                GameModules.Need(Test, First)

                local List = Test:Runs("getloadedmodules", Test.Target)

                Test:Contains(List, First, "the list of loaded modules")
                Test:Lacks(List, getfenv(Decoy).script, "the list of loaded modules")
            end,
        },
        {
            Name = "lists a module once",
            Level = "Strict",
            Expect = "a module that was required two times has one entry",
            Fix = "Add one entry for each ModuleScript, not one for each require call or for each closure of the module",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                GameModules.Need(Test, Module)
                GameModules.Need(Test, Module)

                local List = Test:Runs("getloadedmodules", Test.Target)

                Test:Contains(List, Module, "the list of loaded modules")

                local Result = Scripts.Survey(Test, List, "the list of loaded modules").Repeated

                Test:Equal(Result, nil, "the first module that is in the list again")
            end,
        },
        {
            Name = "lists modules that the game loaded",
            Level = "Strict",
            Expect = "a module that a script of the game required is in the list. In the finalUNC lobby it is one without a parent",
            Fix = "Do not track only the require calls of the executor, and do not search only the descendants of game. Read the load state of all modules in the game state",
            Run = function(Test: Test)
                local function ReadList(): { ModuleScript }
                    return Test:Type(Test:Runs("getloadedmodules", Test.Target), "table", "the list of loaded modules")
                end

                if Lobby.Exists() then
                    Scripts.CheckHiddenModule(Test, ReadList())
                    return
                end

                Test:True(
                    Scripts.LoadedByGame(Test, function(Module: ModuleScript): boolean
                        return table.find(ReadList(), Module) ~= nil
                    end),
                    "the list contains a module that the game loaded"
                )
            end,
        },
        {
            Name = "leaves out a module of the game that nobody required",
            Level = "Strict",
            Expect = "a game module whose code never ran is not in the list, next to a game module that ran",
            Fix = "Filter by the load state, not by the place in the game. Do not return the list of getmodules",
            Run = function(Test: Test)
                local Used = Lobby.NeedFixture(Test, "Shared", "Modules.Loaded", "a module that a game script loaded")
                local Unused =
                    Lobby.NeedFixture(Test, "Shared", "Modules.NotLoaded", "a module that shows if its code ran")

                if Unused:GetAttribute("Ran") then
                    Test:Skip("another function already ran the module NotLoaded of the lobby")
                end

                local List = Test:Runs("getloadedmodules", Test.Target)

                Test:Contains(List, Used, "the list of loaded modules")
                Test:Lacks(List, Unused, "the list of loaded modules")
            end,
        },
        {
            Name = "leaves out a module that raised an error",
            Level = "Strict",
            Expect = "a module whose code stopped with an error is not in the list",
            Fix = "The engine has two states for a module that ended: with a value and with an error. Add a module only for the first one",
            Run = function(Test: Test)
                local Failed = Scripts.FailInGame(Test)

                Test:Lacks(Test:Runs("getloadedmodules", Test.Target), Failed, "the list of loaded modules")
            end,
        },
        {
            Name = "gives a new table for each call",
            Level = "Strict",
            Expect = "a caller that clears its list does not change the next list",
            Fix = "Build a new table in each call. Do not keep the table in an upvalue or in the registry",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                GameModules.Need(Test, Module)

                local First = Test:Type(Test:Runs("getloadedmodules", Test.Target), "table", "the first list")

                if not table.isfrozen(First) then
                    table.clear(First)
                end

                Test:Contains(Test.Target(), Module, "the second list")
            end,
        },
    },
}

return Definition
