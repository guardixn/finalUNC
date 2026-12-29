local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

local Expect: string = "loadstring accepts only source code, so real bytecode gives nil and a message, or an error"
local Fix: string =
    "Send each string through Luau::compile and give only that result to luau_load. The Luau VM does not check bytecode, so a changed bytecode string can read and write memory outside the sandbox"

local Fixtures: { [string]: { string } } = {
    LocalScript = { "Scripts", "Waiting" },
    ModuleScript = { "Shared", "Modules.Loaded" },
}

local function NeedLoader(Test: Types.Test): any
    local Load = Test:Need("loadstring")
    local Success: boolean, Result: any = pcall(Load, "return 1")

    if not Success or type(Result) ~= "function" then
        Test:Skip("loadstring does not compile normal source code, so this check proves nothing")
    end

    return Load
end

local function RefusesBytecode(Test: Types.Test, Load: any, Bytecode: string, What: string): ()
    local Success: boolean, Result: any = pcall(Load, Bytecode)

    Test:Equal(Success and type(Result) == "function" and "a loaded function" or "no function", "no function", What)
end

local function FindBytecode(Test: Types.Test, ClassName: string): string
    local GetBytecode = Test:Need("getscriptbytecode")
    local Fixture = Lobby.Find(table.unpack(Fixtures[ClassName]))
    local LocalPlayer, Tried: number = game:GetService("Players").LocalPlayer, 0
    local Lists: { any } = { Fixture and { Fixture } or {}, game:GetService("ReplicatedStorage"):GetDescendants() }

    if LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts") then
        table.insert(Lists, 2, LocalPlayer.PlayerScripts:GetDescendants())
    end

    for _, List: any in Lists do
        for _, v: any in List do
            if v.ClassName ~= ClassName then
                continue
            end

            local Success: boolean, Bytecode: any = pcall(GetBytecode, v)

            if Success and type(Bytecode) == "string" and #Bytecode > 0 then
                return Bytecode
            end

            Tried += 1

            if Tried >= 50 then
                break
            end
        end
    end

    return Test:Skip(`this game has no {ClassName} with bytecode in PlayerScripts or ReplicatedStorage`)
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
        {
            Name = "bytecode of a LocalScript does not load",
            Level = "Core",
            Expect = Expect,
            Fix = Fix,
            Run = function(Test: Types.Test)
                local Load = NeedLoader(Test)

                RefusesBytecode(
                    Test,
                    Load,
                    FindBytecode(Test, "LocalScript"),
                    "the result of loadstring with the bytecode of a LocalScript"
                )
            end,
        },
        {
            Name = "bytecode of a ModuleScript does not load",
            Level = "Core",
            Expect = Expect,
            Fix = Fix,
            Run = function(Test: Types.Test)
                local Load = NeedLoader(Test)

                RefusesBytecode(
                    Test,
                    Load,
                    FindBytecode(Test, "ModuleScript"),
                    "the result of loadstring with the bytecode of a ModuleScript"
                )
            end,
        },
        {
            Name = "bytecode of a function does not load",
            Level = "Strict",
            Expect = "loadstring gives no function for the result of getfunctionbytecode",
            Fix = "Send this string through Luau::compile too. Do not depend on a filter for the first byte: it is the version of the bytecode, and the versions 9, 10 and 13 look like a tab, a line feed and a carriage return",
            Run = function(Test: Types.Test)
                local Load, GetBytecode = NeedLoader(Test), Test:Need("getfunctionbytecode")
                local Success: boolean, Bytecode: any = pcall(GetBytecode, function(): number
                    return 1
                end)

                if not Success or type(Bytecode) ~= "string" or Bytecode == "" then
                    Test:Skip("getfunctionbytecode gives no bytecode for a simple function")
                end

                RefusesBytecode(Test, Load, Bytecode, "the result of loadstring with the bytecode of a function")
            end,
        },
    },
}

return Definition
