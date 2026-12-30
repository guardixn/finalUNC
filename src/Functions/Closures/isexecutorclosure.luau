local Closures = require("@finalUNC/Support/Closures/Closures")
local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"isexecutorclosure">
type Function = ExecutorTypes.Function

local MostLevels: number = 20

local function GameFunction(Test: Test): (any, string)
    local Info = Witness.Game(Test).debug.info
    local Found: any, Source: string = nil, ""

    Witness.Run(Test, function(): ()
        for Level = 2, MostLevels do
            Source = Info(Level, "s") or ""

            if Witness.IsGameSource(Source) then
                Found = Info(Level, "f")
                break
            end
        end
    end)

    return Found, Source
end

local function CandidateScripts(): { Instance }
    local Fixture, Folder = Lobby.Find("Scripts", "Waiting"), GameModules.PlayerScripts()

    if Fixture then
        return { Fixture }
    end

    return Folder and Folder:GetDescendants() or {}
end

local Definition: Types.Definition = {
    Name = "isexecutorclosure",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "checkclosure", "isourclosure", "isexploitfunction" },
    Purpose = "Tells whether the executor or one of its scripts made the function",
    Signature = "isexecutorclosure(Target: (...any) -> ...any): boolean",
    Cases = {
        {
            Name = "true for a function of the script",
            Level = "Core",
            Expect = "true for a Luau function that this script made",
            Fix = "Mark each proto when you load a script of the executor, and read the mark from l.p",
            Run = function(Test: Test)
                Test:True(Test.Target(Closures.Echo("value")), "the result for a Luau function of this script")
            end,
        },
        {
            Name = "true for newcclosure functions",
            Level = "Core",
            Expect = "true for a function that newcclosure returned",
            Fix = "A wrapper is a C closure without a proto. Look for it in the wrapper map, or compare c.f with your handler",
            Run = function(Test: Test)
                Test:True(Test.Target(Closures.Wrap(Test, Closures.Echo("value"))), "the result for a wrapper")
            end,
        },
        {
            Name = "true for executor functions",
            Level = "Core",
            Expect = "true for isexecutorclosure itself",
            Fix = "Put each native function that you register in the set of executor closures, or check that c.f points into your own module",
            Run = function(Test: Test)
                Test:True(Test.Target(Test.Target), "the result for isexecutorclosure itself")
            end,
        },
        {
            Name = "false for native functions",
            Level = "Core",
            Expect = "false for math.abs, string.len and the engine method game.GetService",
            Fix = "Return true only for closures that you know. If each unknown C closure counts as yours, engine methods give a wrong result",
            Run = function(Test: Test)
                Test:False(Test.Target(Closures.Natives.Absolute), "the result for math.abs")
                Test:False(Test.Target(string.len), "the result for string.len")
                Test:False(Test.Target(game.GetService), "the result for game.GetService")
            end,
        },
        {
            Name = "false for functions of the game",
            Level = "Core",
            Expect = "false for a Luau function that a script of the game made",
            Fix = "Do not return true for each Luau function. Read the mark of the proto that you set at load time",
            Run = function(Test: Test)
                local Found, Source: string = GameFunction(Test)

                Test:False(Test.Target(Found), `the result for a function of {Source}`)
            end,
        },
        {
            Name = "ignores the chunk name",
            Level = "Strict",
            Expect = "true for a loadstring function and for the functions inside it, although the chunk has the name of a game script. The function of that game script still gives false",
            Fix = "Mark the main proto and all child protos when you load the chunk. Do not compare source names, because a script can choose them",
            Run = function(Test: Test)
                local Found, Source: string = GameFunction(Test)
                local Chunk = Compile.Need(Test, "return function() return function() end end", `={Source}`)

                Test:True(Test.Target(Chunk), "the result for the function from loadstring")
                Test:True(Test.Target(Chunk()), "the result for a function that the chunk made")
                Test:True(Test.Target(Chunk()()), "the result for a function two levels deep")
                Test:False(Test.Target(Found), `the result for a function of {Source}`)
            end,
        },
        {
            Name = "true for getscriptclosure functions",
            Level = "Strict",
            Expect = "true for the function that getscriptclosure makes from a script of the game",
            Fix = "getscriptclosure loads the bytecode again, so the new protos belong to the executor. Mark them like the protos of loadstring",
            Run = function(Test: Test)
                local GetClosure = Test:Need("getscriptclosure")

                for _, v: Instance in CandidateScripts() do
                    if not v:IsA("LocalScript") and not v:IsA("ModuleScript") then
                        continue
                    end

                    local Success: boolean, Closure: any = pcall(GetClosure, v)

                    if Success and type(Closure) == "function" then
                        Test:True(Test.Target(Closure), "the result for a function from getscriptclosure")
                        return
                    end
                end

                Test:Skip("getscriptclosure gave no function for the scripts in PlayerScripts")
            end,
        },
        {
            Name = "ignores the environment",
            Level = "Strict",
            Expect = "true for a function of the script after setfenv gave it an empty environment. In the finalUNC lobby, false for a function of the game with an empty environment",
            Fix = "Do not compare getfenv(Target) with getgenv(). A script can change the environment of its functions",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                setfenv(Target, {})
                Test:True(Test.Target(Target), "the result for a function with an empty environment")

                if Lobby.Exists() then
                    Test:False(
                        Test.Target(Judge.Sealed(Test).Function),
                        "the result for a function of the game with an empty environment"
                    )
                end
            end,
        },
        {
            Name = "never true for other values",
            Level = "Strict",
            Expect = "false or an error for nil, a number, a string and a table",
            Fix = "Check the type before you read the closure. sUNC does not define the result, so luaL_checktype and a plain false are both correct",
            Run = function(Test: Test)
                Closures.NeverTrue(Test)
            end,
        },
    },
}

return Definition
