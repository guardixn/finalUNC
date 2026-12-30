local Compile = require("@finalUNC/Support/Closures/Compile")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

type Script = LocalScript | ModuleScript

local MostTries: number = 50

local function RefusesBytecode(Test: Types.Test, Bytecode: string, What: string): ()
    Compile.Need(Test, "return 1")

    local Success: boolean, Result: unknown = pcall(Test:Need("loadstring"), Bytecode, "=finalUNC")

    Test:False(Success and type(Result) == "function", `the load of the bytecode of {What}`)
end

local function ListScripts(ClassName: string): { Script }
    local Scripts: { Script }, Player = {}, game:GetService("Players").LocalPlayer
    local Folders: { Instance } = { game:GetService("ReplicatedStorage") }
    local PlayerScripts: Instance? = Player and Player:FindFirstChild("PlayerScripts")

    if PlayerScripts then
        table.insert(Folders, 1, PlayerScripts)
    end

    for _, Folder: Instance in Folders do
        for _, v: Instance in Folder:GetDescendants() do
            if v.ClassName == ClassName and (v:IsA("LocalScript") or v:IsA("ModuleScript")) then
                table.insert(Scripts, v)
            end
        end
    end

    return Scripts
end

local function FindBytecode(Test: Types.Test, ClassName: string, Fixture: Script?): string
    local Read, Scripts: { Script } = Test:Need("getscriptbytecode"), ListScripts(ClassName)

    if Fixture then
        table.insert(Scripts, 1, Fixture)
    end

    for Position: number = 1, math.min(#Scripts, MostTries) do
        local Success: boolean, Bytecode: unknown = pcall(Read, Scripts[Position])

        if Success and type(Bytecode) == "string" and #Bytecode > 0 then
            return Bytecode
        end
    end

    return Test:Skip(`this game has no {ClassName} with bytecode in PlayerScripts or ReplicatedStorage`)
end

local function ScriptCase(ClassName: string, FindFixture: () -> Script?): Types.Case
    return {
        Name = `bytecode of a {ClassName} does not load`,
        Level = "Core",
        Expect = "loadstring accepts only source code, so real bytecode gives nil and a message, or an error",
        Fix = "Send each string through Luau::compile and give only that result to luau_load. The Luau VM does not check bytecode, so a changed bytecode string can read and write memory outside the sandbox",
        Run = function(Test: Types.Test): ()
            RefusesBytecode(Test, FindBytecode(Test, ClassName, FindFixture()), `a {ClassName}`)
        end,
    }
end

local Definition: Types.Definition = {
    Name = "Raw bytecode is refused",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from loading bytecode, which can break out of the Luau sandbox",
    Signature = "loadstring(Bytecode: string): (nil, string)",
    Cases = {
        ScriptCase("LocalScript", function(): Script?
            return Lobby.Find("Scripts", "Waiting")
        end),
        ScriptCase("ModuleScript", function(): Script?
            return Lobby.Find("Shared", "Modules.Loaded")
        end),
        {
            Name = "bytecode of a function does not load",
            Level = "Strict",
            Expect = "loadstring gives no function for the result of getfunctionbytecode",
            Fix = "Send this string through Luau::compile too. Do not depend on a filter for the first byte: it is the version of the bytecode, and the versions 9, 10 and 13 look like a tab, a line feed and a carriage return",
            Run = function(Test: Types.Test)
                RefusesBytecode(Test, Security.FunctionBytecode(Test), "a function")
            end,
        },
    },
}

return Definition
