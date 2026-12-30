local Environment = require("@finalUNC/Support/Scripts/Environment")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getscriptclosure">
type Function = ExecutorTypes.Function
type Table = ExecutorTypes.Table

local function Read(Test: Test, Script: Scripts.CodeScript, What: string): Function
    return Test:Type(Test:Runs(`getscriptclosure on {What}`, Test.Target, Script), "function", `the closure of {What}`)
end

local function ReadConstants(Test: Test, Function: Function): { [number]: any }
    local Success: boolean, Constants = pcall(Test:Need("debug.getconstants"), Function)

    return Success and type(Constants) == "table" and Constants
        or Test:Skip("debug.getconstants does not work in this executor, see its own result")
end

local function ReadTexts(Test: Test, Script: Scripts.CodeScript): string
    local Texts: { string }, Closure: Function = {}, Read(Test, Script, "a script of the game")
    local Functions: { Function } = {}

    if Script:IsA("ModuleScript") then
        Functions = Scripts.Functions(Test:Runs("the function from getscriptclosure", Closure))
    end

    table.insert(Functions, Closure)

    for _, Function: Function in Functions do
        for _, v: any in next, ReadConstants(Test, Function) do
            table.insert(Texts, type(v) == "string" and v or nil)
        end
    end

    return table.concat(Texts, "\n")
end

local Definition: Types.Definition = {
    Name = "getscriptclosure",
    Category = "Scripts",
    Tier = "Standard",
    Aliases = { "getscriptfunction" },
    Purpose = "Makes a new Luau function from the bytecode of a script, without running it",
    Signature = "getscriptclosure(Script: BaseScript | ModuleScript): ((...any) -> ...any)?",
    Cases = {
        {
            Name = "returns a Luau function",
            Level = "Core",
            Expect = "a module gives a function that is a Luau closure, not a C closure",
            Fix = "Give the bytecode of the engine to luau_load and return the closure that it pushes. Do not wrap it in newcclosure",
            Run = function(Test: Test)
                local Closure = Read(Test, Scripts.Fresh(Test), "a module")

                Test:Differs(debug.info(Closure, "s"), "[C]", "the source of the closure")
            end,
        },
        {
            Name = "the function returns what the module returns",
            Level = "Core",
            Expect = "a call of the function gives a table with the same content as require gives",
            Fix = "Load the bytecode with the opcode encoding and the version of the client VM, and set an environment that reaches the game globals",
            Run = function(Test: Test)
                local Module, Want = Scripts.Data(Test)
                local Result = Test:Runs("the function from getscriptclosure", Read(Test, Module, "a module"))

                Test:Same(Result, Want, "the value of the function")
            end,
        },
        {
            Name = "the function does not use require",
            Level = "Core",
            Expect = "a call of the function runs the code again, so its table is not the table that require gives",
            Fix = "Do not return a function that calls require. Load the bytecode of the script into a new closure",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)
                local Cached = GameModules.Need(Test, Module)
                local Closure = Read(Test, Module, "a module")
                local Result = Test:Runs("the first call of the function", Closure)
                local First = Test:Type(Result, "table", "the first value")

                Test:Differs(First, Cached, "the first value")
                Test:Differs(Test:Runs("the second call of the function", Closure), First, "the second value")
            end,
        },
        {
            Name = "the function has the constants of the script",
            Level = "Core",
            Expect = "for copies of the default LocalScripts, all without a parent and with random names, debug.getconstants shows the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows",
            Fix = "Return the main closure of the bytecode, not a wrapper around it. Tools read the constants of scripts through this function",
            Run = function(Test: Test)
                Scripts.CheckCode(Test, function(Script: Scripts.CodeScript): string
                    return ReadTexts(Test, Script)
                end)
            end,
        },
        {
            Name = "the code runs in the environment of the function",
            Level = "Core",
            Expect = "after setfenv with a new table, a call of the function makes all functions of the module in this table. In the finalUNC lobby the code also writes its global into it",
            Fix = "Return the main closure itself. A Luau function around it, or around require, runs the code in another environment",
            Run = function(Test: Test)
                local Game, Module = Witness.Game(Test), Scripts.FreshWithFunctions(Test)
                local Closure: Function = Read(Test, Module, "a module with functions")
                local Space: Table = setmetatable({}, { __index = getfenv(Closure) })

                Test:Runs("setfenv on the function from getscriptclosure", setfenv, Closure, Space)

                local Functions: { Function } =
                    Scripts.Functions(Test:Runs("the function from getscriptclosure", Closure))

                Test:Differs(Functions[1], nil, "the first function in the value of the module")

                for _, v: Function in Functions do
                    Test:Equal(Game.getfenv(v), Space, "the environment of a function that the code made")
                end

                if Lobby.Exists() then
                    Test:Equal(rawget(Space, "TestbedModule"), "loaded", "the global that the code of the module sets")
                end
            end,
        },
        {
            Name = "accepts a LocalScript",
            Level = "Core",
            Expect = "a LocalScript with code gives a function",
            Fix = "The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script",
            Run = function(Test: Test)
                Read(Test, Scripts.Client(Test), "a LocalScript")
            end,
        },
        {
            Name = "accepts a Script that runs on the client",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a Script with the RunContext Client gives a function",
            Fix = "Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript",
            Run = function(Test: Test)
                local Script =
                    Lobby.NeedFixture(Test, "Shared", "Scripts.ClientContext", "a Script that runs on the client")

                Read(Test, Script, "a Script that runs on the client")
            end,
        },
        {
            Name = "makes a new function for each call",
            Level = "Strict",
            Expect = "two calls on one script give two different functions",
            Fix = "Call luau_load each time. Do not cache the closure, and do not search the live closure in the garbage collector",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)
                local First = Read(Test, Module, "a module")

                Test:Differs(Read(Test, Module, "the same module"), First, "the second function")
            end,
        },
        {
            Name = "sets the script global",
            Level = "Strict",
            Expect = "in the environment of the function, script is the script from argument 1",
            Fix = "Make a new environment table for the closure and set its script field. A module that uses script.Parent fails without it",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test), Scripts.Fresh(Test)
                local A, B = Read(Test, First, "the first module"), Read(Test, Second, "the second module")

                Test:Equal(getfenv(A).script, First, "script in the first environment")
                Test:Equal(getfenv(B).script, Second, "script in the second environment")
            end,
        },
        {
            Name = "gives each function its own globals",
            Level = "Strict",
            Expect = "a global that one function sets is not visible in the function of another script",
            Fix = "Do not use the global table of the executor or of the game as the environment. Make a new table whose __index is the global table of the game",
            Run = function(Test: Test)
                local Name: string = Test:Random(16)
                local A = Read(Test, Scripts.Fresh(Test), "the first module")
                local B = Read(Test, Scripts.Fresh(Test), "the second module")

                Test:Defer(function(): ()
                    getfenv(A)[Name] = nil
                end)
                getfenv(A)[Name] = 1
                Test:Equal(getfenv(B)[Name], nil, "the global in the second environment")
                Test:Type(getfenv(B).workspace, "Instance", "the global workspace in the second environment")
            end,
        },
        {
            Name = "leaves the globals of the running script alone",
            Level = "Strict",
            Expect = "the environment of the function is not the environment of the module that the game loaded",
            Fix = "Do not reuse the environment that getsenv gives for the script. The new function runs the code again, and each global that it sets would change the running script",
            Run = function(Test: Test)
                local Loaded = Environment.Modules(Test, 1)[1]
                local Running = Witness.Game(Test).getfenv(Loaded.Function)
                local Closure = Read(Test, Loaded.Module, "a loaded module")

                Test:Differs(getfenv(Closure), Running, "the environment of the function")
            end,
        },
        {
            Name = "does not run the script",
            Level = "Strict",
            Expect = "a module is not loaded after the call",
            Fix = "Load the bytecode, but do not call the closure and do not call require",
            Run = function(Test: Test)
                local Loaded, Module = Test:Need("getloadedmodules"), Scripts.Fresh(Test)

                Read(Test, Module, "a module")
                Test:Lacks(Test:Runs("getloadedmodules", Loaded), Module, "the list of loaded modules after the call")
            end,
        },
        {
            Name = "a script without code gives no function",
            Level = "Strict",
            Expect = "a new LocalScript and a new ModuleScript give nil. An error is also accepted",
            Fix = "If the script has no bytecode, return nil. Do not return an empty function, because the caller thinks that it is the script",
            Run = function(Test: Test)
                Scripts.GivesNone(Test, "a LocalScript without code", Test:Make("LocalScript"))
                Scripts.GivesNone(Test, "a ModuleScript without code", Test:Make("ModuleScript"))
            end,
        },
        {
            Name = "rejects values that are not scripts",
            Level = "Strict",
            Expect = "nil raises an error, and a Folder gives an error or nil",
            Fix = "Check that argument 1 is an Instance of a script class before you read its bytecode field",
            Run = function(Test: Test)
                Test:Rejects("getscriptclosure(nil)", Test.Target, nil)
                Scripts.GivesNone(Test, "a Folder", Test:Make("Folder"))
            end,
        },
    },
}

return Definition
