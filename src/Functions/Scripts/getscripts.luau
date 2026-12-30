local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getscripts">

local function NeedLobbyScript(Test: Test, Name: "Stopped" | "Disabled" | "Empty"): LocalScript
    return Lobby.NeedFixture(Test, "Scripts", Name, "a script that does not run")
end

local Definition: Types.Definition = {
    Name = "getscripts",
    Category = "Scripts",
    Tier = "Standard",
    Purpose = "Returns every LocalScript, Script and ModuleScript that the client has",
    Signature = "getscripts(): {BaseScript | ModuleScript}",
    Cases = {
        {
            Name = "lists a LocalScript that never ran",
            Level = "Core",
            Expect = "a LocalScript without code in ReplicatedStorage is in the list",
            Fix = "Do not filter by thread or by running state. Walk all instances and keep each LuaSourceContainer that is not a CoreScript",
            Run = function(Test: Test)
                local Blank = Test:Make("LocalScript", {
                    Name = Test:Random(),
                    Parent = game:GetService("ReplicatedStorage"),
                })

                Test:Contains(Test:Runs("getscripts", Test.Target), Blank, "the list of scripts")
            end,
        },
        {
            Name = "lists ModuleScripts",
            Level = "Core",
            Expect = "a ModuleScript that nobody required is in the list",
            Fix = "ModuleScript does not inherit from BaseScript. Filter by LuaSourceContainer, not by BaseScript or LocalScript",
            Run = function(Test: Test)
                local Blank = Test:Make("ModuleScript", {
                    Name = Test:Random(),
                    Parent = game:GetService("ReplicatedStorage"),
                })

                Test:Contains(Test:Runs("getscripts", Test.Target), Blank, "the list of scripts")
            end,
        },
        {
            Name = "lists the scripts of the game",
            Level = "Core",
            Expect = "a LocalScript that came with the game is in the list",
            Fix = "Do not return only the scripts that run now or that the executor made. Walk the instance cache in the registry, and add the descendants of the DataModel",
            Run = function(Test: Test)
                local Known: { LocalScript } = { Scripts.Client(Test) }

                if Lobby.Exists() then
                    table.insert(Known, NeedLobbyScript(Test, "Stopped"))
                    table.insert(Known, NeedLobbyScript(Test, "Disabled"))
                    table.insert(Known, NeedLobbyScript(Test, "Empty"))
                end

                local List = Test:Runs("getscripts", Test.Target)

                for _, v: LocalScript in Known do
                    Test:Contains(List, v, `the list of scripts, for the LocalScript {v.Name}`)
                end
            end,
        },
        {
            Name = "lists only scripts",
            Level = "Core",
            Expect = "the list has entries, and each entry is an Instance of a script class",
            Fix = "Check the class of each instance before you add it. Tables, functions and other instances do not belong in the list",
            Run = function(Test: Test)
                local Blank = Test:Make("LocalScript")
                local Survey = Scripts.Survey(Test, Test:Runs("getscripts", Test.Target), "the list of scripts")

                Test:Equal(Survey.Strange, nil, "the first entry that is not a script")
                Test:True(Survey.Count > 0, `the list has an entry, because {Blank.ClassName} exists`)
            end,
        },
        {
            Name = "lists scripts without a parent",
            Level = "Core",
            Expect = "a copy of a LocalScript that has no parent is in the list. In the finalUNC lobby the list also has a module that only an upvalue of a game script holds",
            Fix = "game:GetDescendants() cannot see these scripts, and Instance.new did not make them. Walk the instance cache in the registry, or the instance list of the engine",
            Run = function(Test: Test)
                local Copy = Scripts.FreshClient(Test)
                local List = Test:Type(Test:Runs("getscripts", Test.Target), "table", "the list of scripts")

                Test:Contains(List, Copy, "the list of scripts, for a copy without a parent")

                if Lobby.Exists() then
                    Scripts.CheckHiddenModule(Test, List)
                end
            end,
        },
        {
            Name = "lists a new script without code",
            Level = "Strict",
            Expect = "a new LocalScript and a new Script with the RunContext Client, both without a parent, are in the list",
            Fix = "Decide by the class and the RunContext. Do not ask for bytecode or a thread, because this list has every script and not only the ones that run",
            Run = function(Test: Test)
                local Client = Test:Make("Script", {
                    RunContext = Enum.RunContext.Client,
                })
                local Plain = Test:Make("LocalScript")
                local List = Test:Type(Test:Runs("getscripts", Test.Target), "table", "the list of scripts")

                Test:Contains(List, Plain, "the list of scripts, for a new LocalScript")
                Test:Contains(List, Client, "the list of scripts, for a new Script with the RunContext Client")
            end,
        },
        {
            Name = "leaves out CoreScripts",
            Level = "Strict",
            Expect = "no entry has the class CoreScript",
            Fix = "CoreScript inherits from BaseScript, so an IsA check accepts it. Remove the class CoreScript by its class name",
            Run = function(Test: Test)
                local Blank = Test:Make("LocalScript")
                local List = Test:Runs("getscripts", Test.Target)

                Test:Contains(List, Blank, "the list of scripts")

                local Result = Scripts.Survey(Test, List, "the list of scripts").Core

                Test:Equal(Result, nil, "the first CoreScript in the list")
            end,
        },
        {
            Name = "leaves out the modules of Roblox",
            Level = "Strict",
            Expect = "no entry is inside CoreGui or CorePackages. These places have hundreds of ModuleScripts that belong to the menu of Roblox",
            Fix = "The class CoreScript is not enough, because the interface of Roblox is made of ModuleScripts. Skip each script that is a descendant of CoreGui or CorePackages",
            Run = function(Test: Test)
                local Blank = Test:Make("LocalScript")
                local List = Test:Runs("getscripts", Test.Target)
                local Success: boolean, Found: Instance? = pcall(function(): Instance?
                    local Places: { Instance } = { game:GetService("CoreGui"), game:GetService("CorePackages") }

                    for _, v in List do
                        if v:IsDescendantOf(Places[1]) or v:IsDescendantOf(Places[2]) then
                            return v
                        end
                    end

                    return nil
                end)

                Test:Contains(List, Blank, "the list of scripts")

                if not Success then
                    Test:Skip("this thread cannot read CoreGui and CorePackages, see the result of getthreadidentity")
                end

                Test:Equal(Found, nil, "the first script of Roblox in the list")
            end,
        },
        {
            Name = "leaves out scripts of the server",
            Level = "Strict",
            Expect = "a Script with the RunContext Legacy is not in the list, because it never runs on the client. The same Script with the RunContext Client is",
            Fix = "For the class Script, read RunContext and keep only Client. A LocalScript and a ModuleScript have no such property that matters",
            Run = function(Test: Test)
                local Client = Test:Make("Script", {
                    RunContext = Enum.RunContext.Client,
                })
                local Legacy, Server =
                    Test:Make("Script"), Test:Make("Script", {
                        RunContext = Enum.RunContext.Server,
                    })
                local List = Test:Runs("getscripts", Test.Target)

                Test:Contains(List, Client, "the list of scripts, for a Script with the RunContext Client")
                Test:Lacks(List, Legacy, "the list of scripts, for a Script with the RunContext Legacy")
                Test:Lacks(List, Server, "the list of scripts, for a Script with the RunContext Server")
            end,
        },
        {
            Name = "lists each script once",
            Level = "Strict",
            Expect = "no script is in the list two times",
            Fix = "If you join several sources, such as the DataModel and the scripts without a parent, keep a set of instance pointers",
            Run = function(Test: Test)
                local Blank = Test:Make("LocalScript", {
                    Parent = game:GetService("ReplicatedStorage"),
                })

                local List = Test:Runs("getscripts", Test.Target)

                Test:Contains(List, Blank, "the list of scripts")

                local Result = Scripts.Survey(Test, List, "the list of scripts").Repeated

                Test:Equal(Result, nil, "the first script that is in the list again")
            end,
        },
        {
            Name = "lists every script of a large group",
            Level = "Strict",
            Expect = "200 new scripts are all in the next list",
            Fix = "Do not use a buffer of a fixed size, and do not reuse a list from an earlier call",
            Run = function(Test: Test)
                Test:Runs("the first call of getscripts", Test.Target)

                local Folder = Test:Make("Folder", {
                    Parent = game:GetService("ReplicatedStorage"),
                })

                for _ = 1, 200 do
                    Instance.new("LocalScript").Parent = Folder
                end

                local Added: { Instance } = Folder:GetChildren()
                local List = Test:Runs("the second call of getscripts", Test.Target)
                local Survey = Scripts.Survey(Test, List, "the second list")

                for _, v: Instance in Added do
                    if not Survey.Set[v] then
                        Test:Contains(List, v, "the second list")
                    end
                end
            end,
        },
        {
            Name = "gives a new table for each call",
            Level = "Strict",
            Expect = "a caller that clears its list does not change the next list",
            Fix = "Build a new table in each call. Do not keep the table in an upvalue or in the registry",
            Run = function(Test: Test)
                local Blank = Test:Make("LocalScript")
                local First = Test:Type(Test:Runs("getscripts", Test.Target), "table", "the first list")

                if not table.isfrozen(First) then
                    table.clear(First)
                end

                Test:Contains(Test.Target(), Blank, "the second list")
            end,
        },
    },
}

return Definition
