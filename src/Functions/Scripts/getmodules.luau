local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getmodules">

local Definition: Types.Definition = {
    Name = "getmodules",
    Category = "Scripts",
    Tier = "Optional",
    Purpose = "Returns every ModuleScript that the client has, required or not",
    Signature = "getmodules(): {ModuleScript}",
    Cases = {
        {
            Name = "lists a module that nobody required",
            Level = "Core",
            Expect = "a new ModuleScript in ReplicatedStorage is in the list",
            Fix = "Do not return the list of getloadedmodules. Walk all instances and keep each ModuleScript, whatever its load state is",
            Run = function(Test: Test)
                local Blank = Test:Make("ModuleScript", {
                    Name = Test:Random(),
                    Parent = game:GetService("ReplicatedStorage"),
                })

                Test:Contains(Test:Runs("getmodules", Test.Target), Blank, "the list of modules")
            end,
        },
        {
            Name = "lists the modules of the game",
            Level = "Core",
            Expect = "a ModuleScript that came with the game is in the list",
            Fix = "Do not return only the modules that the executor made. Walk the instance cache in the registry, and add the descendants of the DataModel",
            Run = function(Test: Test)
                local Modules: { ModuleScript } = Scripts.Modules()
                local Unused: ModuleScript? = Lobby.Find("Shared", "Modules.NotLoaded")

                if #Modules == 0 then
                    Test:Skip("this game does not have the default Roblox modules that this check looks for")
                elseif Unused then
                    table.insert(Modules, Unused)
                end

                local List = Test:Runs("getmodules", Test.Target)

                for _, v: ModuleScript in Modules do
                    Test:Contains(List, v, "the list of modules")
                end
            end,
        },
        {
            Name = "lists only ModuleScripts",
            Level = "Core",
            Expect = "each entry is a ModuleScript, and a LocalScript is not in the list",
            Fix = "Do not return the list of getscripts. Filter by the class ModuleScript, not by LuaSourceContainer",
            Run = function(Test: Test)
                local Script = Test:Make("LocalScript", {
                    Parent = game:GetService("ReplicatedStorage"),
                })

                local Module = Test:Make("ModuleScript", {
                    Parent = game:GetService("ReplicatedStorage"),
                })

                local List = Test:Runs("getmodules", Test.Target)
                local Survey = Scripts.Survey(Test, List, "the list of modules")

                Test:Contains(List, Module, "the list of modules")
                Test:Lacks(List, Script, "the list of modules")
                Test:Equal(Survey.Strange or Survey.Other, nil, "the first entry that is not a ModuleScript")
            end,
        },
        {
            Name = "lists modules without a parent",
            Level = "Core",
            Expect = "a copy of a game module that has no parent is in the list. In the finalUNC lobby the list also has a module that only an upvalue of a game script holds",
            Fix = "game:GetDescendants() cannot see these modules, and Instance.new did not make them. Walk the instance cache in the registry, or the instance list of the engine",
            Run = function(Test: Test)
                local Copy = Scripts.Fresh(Test)
                local List = Test:Type(Test:Runs("getmodules", Test.Target), "table", "the list of modules")

                Test:Contains(List, Copy, "the list of modules, for a copy without a parent")

                if Lobby.Exists() then
                    Scripts.CheckHiddenModule(Test, List)
                end
            end,
        },
        {
            Name = "keeps a module after require",
            Level = "Strict",
            Expect = "a module is in the list before and after require",
            Fix = "Do not filter by load state. getmodules also contains the modules of getloadedmodules",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                Test:Contains(Test:Runs("getmodules", Test.Target), Module, "the list before require")
                GameModules.Need(Test, Module)
                Test:Contains(Test:Runs("getmodules", Test.Target), Module, "the list after require")
            end,
        },
        {
            Name = "lists each module once",
            Level = "Strict",
            Expect = "no module is in the list two times",
            Fix = "If you join several sources, such as the DataModel and the modules without a parent, keep a set of instance pointers",
            Run = function(Test: Test)
                local Blank = Test:Make("ModuleScript", {
                    Parent = game:GetService("ReplicatedStorage"),
                })

                local List = Test:Runs("getmodules", Test.Target)

                Test:Contains(List, Blank, "the list of modules")

                local Result = Scripts.Survey(Test, List, "the list of modules").Repeated

                Test:Equal(Result, nil, "the first module that is in the list again")
            end,
        },
    },
}

return Definition
