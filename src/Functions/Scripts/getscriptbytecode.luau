local Compression = require("@finalUNC/Support/Scripts/Compression")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getscriptbytecode">

local WrappedMagic: string, KeyStep: number, SizeOfHeader: number = "RSB1", 41, 8

local function Read(Test: Test, Script: Scripts.CodeScript, What: string): string
    return Test:Type(Test:Runs(`getscriptbytecode on {What}`, Test.Target, Script), "string", `the bytecode of {What}`)
end

local function Unwrap(Code: string): string?
    local Source: buffer, Key: { number } = buffer.fromstring(Code), {}

    if #Code <= SizeOfHeader then
        return nil
    end

    for Offset: number = 0, #WrappedMagic - 1 do
        local Letter: number = string.byte(WrappedMagic, Offset + 1)

        Key[Offset] = bit32.bxor(buffer.readu8(Source, Offset), Letter) - Offset * KeyStep
    end

    for Offset: number = 0, #Code - 1 do
        local Mask: number = (Key[Offset % #WrappedMagic] + Offset * KeyStep) % 256

        buffer.writeu8(Source, Offset, bit32.bxor(buffer.readu8(Source, Offset), Mask))
    end

    return Compression.FromZstandard(string.sub(buffer.tostring(Source), SizeOfHeader + 1))
end

local function NeedPlain(Test: Test, Code: string): string
    local Plain: string = Unwrap(Code) or Code
    local Version: number = string.byte(Plain) or 0

    if Version >= 3 and Version <= 31 then
        return Plain
    elseif not Lobby.Exists() then
        return Test:Unproven("the result has neither the form of Luau bytecode nor the wrapped form that Roblox sends")
    end

    return Test:Fail(
        "the form of the bytecode",
        "Luau bytecode, whose first byte is its version, or the wrapped form that Roblox sends",
        `another form that starts with the byte {Version}`
    )
end

local Definition: Types.Definition = {
    Name = "getscriptbytecode",
    Category = "Scripts",
    Tier = "Standard",
    Purpose = "Returns the compiled bytecode of a script as a binary string",
    Signature = "getscriptbytecode(Script: BaseScript | ModuleScript): string?",
    Cases = {
        {
            Name = "returns the bytecode of a module",
            Level = "Core",
            Expect = "a ModuleScript that nobody required gives a string of at least 32 bytes that is not source text",
            Fix = "Read the protected string of the ModuleScript and push it with its size. Do not wait until the module runs, because the engine has the bytecode before that. Do not return the text from decompile",
            Run = function(Test: Test)
                local Code: string = Read(Test, Scripts.Fresh(Test), "a module")

                Test:True(#Code >= 32, `the bytecode has at least 32 bytes (it has {#Code})`)
                Test:True(string.find(Code, "[^\t\n\r -~]") ~= nil, "the result has a byte that is not text")
            end,
        },
        {
            Name = "returns the bytecode of a LocalScript",
            Level = "Core",
            Expect = "a LocalScript with code gives a string of at least 32 bytes",
            Fix = "The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script",
            Run = function(Test: Test)
                Test:True(
                    #Read(Test, Scripts.Client(Test), "a LocalScript") >= 32,
                    "the bytecode has at least 32 bytes"
                )
            end,
        },
        {
            Name = "accepts a Script that runs on the client",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a Script with the RunContext Client gives a bytecode",
            Fix = "Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript",
            Run = function(Test: Test)
                local Script =
                    Lobby.NeedFixture(Test, "Shared", "Scripts.ClientContext", "a Script that runs on the client")

                Read(Test, Script, "a Script that runs on the client")
            end,
        },
        {
            Name = "is plain Luau bytecode",
            Level = "Strict",
            Expect = "the first byte is a version of Luau bytecode (3 to 31), and not the wrapped form that Roblox sends",
            Fix = "Roblox compresses bytecode with Zstandard and mixes it with a hash (RSB1). Undo both steps before you return it, because each decompiler expects the plain form",
            Run = function(Test: Test)
                local Version: number = string.byte(Read(Test, Scripts.Fresh(Test), "a module")) or 0

                Test:True(Version >= 3 and Version <= 31, `the first byte {Version} is a version of Luau bytecode`)
            end,
        },
        {
            Name = "gives the same bytes again",
            Level = "Core",
            Expect = "two calls on one script give equal strings",
            Fix = "Do not change the stored bytecode when you unwrap it, and do not add data that changes, such as a key or a time",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)
                local IsEqual: boolean = Read(Test, Module, "a module") == Read(Test, Module, "the same module")

                Test:True(IsEqual, "the two strings are equal")
            end,
        },
        {
            Name = "different code gives different bytes",
            Level = "Core",
            Expect = "two modules with different code give different strings",
            Fix = "Read the bytecode from the script in argument 1. Do not return a constant or the result of an earlier call",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test, 1), Scripts.Fresh(Test, 2)
                local IsEqual: boolean = Read(Test, First, "module 1") == Read(Test, Second, "module 2")

                Test:False(IsEqual, "the two strings are equal")
            end,
        },
        {
            Name = "has the texts of the code",
            Level = "Core",
            Expect = "copies of the default LocalScripts, all without a parent and with random names, give bytecode with the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows. The check also unpacks the wrapped form that Roblox sends",
            Fix = "Return the bytes that the engine stores for this script. Do not make new bytecode from the value of the module, because that has the fields but not the code",
            Run = function(Test: Test)
                Scripts.CheckCode(Test, function(Script: Scripts.CodeScript): string
                    return NeedPlain(Test, Read(Test, Script, "a script of the game"))
                end)
            end,
        },
        {
            Name = "keeps zero bytes",
            Level = "Core",
            Expect = "Luau bytecode has zero bytes after its string table, and the result contains them",
            Fix = "Push the result with lua_pushlstring and the full size. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                local Code: string = NeedPlain(Test, Read(Test, Scripts.Fresh(Test), "a module"))

                Test:True(string.find(Code, "\0", 1, true) ~= nil, "the bytecode contains a zero byte")
            end,
        },
        {
            Name = "depends only on the code",
            Level = "Core",
            Expect = "copies of the default LocalScripts, all without a parent and with the same name: two copies of one script give the same bytes, and copies of different scripts give different ones. In the finalUNC lobby these are modules that differ only in a text of an inner function",
            Fix = "Return the bytes that the engine stores for each script and nothing else. Do not add the name, the path or the pointer of the instance",
            Run = function(Test: Test)
                Scripts.CheckSameCode(Test, function(Script: Scripts.CodeScript): string
                    return Read(Test, Script, `a copy named {Script.Name}`)
                end)
            end,
        },
        {
            Name = "shows a small change of the code",
            Level = "Strict",
            Expect = "two game modules with the same source give equal strings, and one with another number gives another string",
            Fix = "Return all bytes of the script. The number is stored after the string table, so a string that ends at the first zero byte is the same for all three modules",
            Run = function(Test: Test)
                local One, Two, Changed = Scripts.Twins(Test)

                local Code: string = Read(Test, One, "TwinOne")

                Test:True(Read(Test, Two, "TwinTwo") == Code, "the strings of the two equal modules are equal")
                Test:False(Read(Test, Changed, "TwinChanged") == Code, "the strings are equal, but one number differs")
            end,
        },
        {
            Name = "a LocalScript without code gives no bytecode",
            Level = "Strict",
            Expect = "a new LocalScript gives nil. An error is also accepted",
            Fix = "If the script has no bytecode, or its size is 0, return nil. Do not return an empty string and do not compile an empty source",
            Run = function(Test: Test)
                Scripts.GivesNone(Test, "a LocalScript without code", Test:Make("LocalScript"))
            end,
        },
        {
            Name = "a ModuleScript without code gives no bytecode",
            Level = "Strict",
            Expect = "a new ModuleScript gives nil. An error is also accepted",
            Fix = "ModuleScript needs its own check, because its bytecode is in another field. Return nil when the size is 0",
            Run = function(Test: Test)
                Scripts.GivesNone(Test, "a ModuleScript without code", Test:Make("ModuleScript"))
            end,
        },
        {
            Name = "a server script gives no bytecode",
            Level = "Strict",
            Expect = "a Script that only the server runs gives nil. An error is also accepted",
            Fix = "Roblox sends such a script without its code. Check the size of the bytecode and return nil when it is 0",
            Run = function(Test: Test)
                local Script = Lobby.NeedFixture(Test, "World", "ServerOnly", "a script that surely runs on the server")

                Scripts.GivesNone(Test, "a server script", Script)
            end,
        },
        {
            Name = "does not run the script",
            Level = "Strict",
            Expect = "a module is not loaded after the call",
            Fix = "Read the stored bytecode. Do not call require to make the engine load the module",
            Run = function(Test: Test)
                local Loaded, Module = Test:Need("getloadedmodules"), Scripts.Fresh(Test)

                Read(Test, Module, "a module")
                Test:Lacks(Test:Runs("getloadedmodules", Loaded), Module, "the list of loaded modules after the call")
            end,
        },
        {
            Name = "an instance that is not a script gives no bytecode",
            Level = "Strict",
            Expect = "a Folder gives an error or nil",
            Fix = "Check the class before you read the bytecode field. In another class the same offset holds unrelated memory",
            Run = function(Test: Test)
                Scripts.GivesNone(Test, "a Folder", Test:Make("Folder"))
            end,
        },
        {
            Name = "rejects values that are not instances",
            Level = "Strict",
            Expect = "nil and a number raise an error",
            Fix = "Check that argument 1 is an Instance before you read its pointer. Without this check the client can crash",
            Run = function(Test: Test)
                Test:Rejects("getscriptbytecode(nil)", Test.Target, nil)
                Test:Rejects("getscriptbytecode(5)", Test.Target, 5)
                Scripts.NeedModule(Test)
            end,
        },
    },
}

return Definition
