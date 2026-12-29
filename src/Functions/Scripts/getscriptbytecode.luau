local Lobby = require("@finalUNC/Support/Lobby")
local Scripts = require("@finalUNC/Support/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getscriptbytecode">

local function Read(Test: Test, Script: any, What: string): string
    return Test:Type(Test:Runs(`getscriptbytecode on {What}`, Test.Target, Script), "string", `the bytecode of {What}`)
end

local function IsPlain(Code: string): boolean
    local Version: number? = string.byte(Code)

    return Version ~= nil and Version >= 3 and Version <= 31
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
                local Result: any = #Read(Test, Scripts.Client(Test), "a LocalScript") >= 32

                Test:True(Result, "the bytecode has at least 32 bytes")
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
            Expect = "a text from a function of the module is in the bytecode. In the finalUNC lobby these are ten words in an order that only the server knows. Wrapped bytecode is skipped, because its texts are not readable",
            Fix = "Return the bytes that the engine stores for this script. Do not make new bytecode from the value of the module, because that has the fields but not the code",
            Run = function(Test: Test)
                Scripts.CheckCode(Test, function(Module: any): string
                    local Code: string = Read(Test, Module, "a game module")

                    if not IsPlain(Code) then
                        Test:Skip("the result is not plain Luau bytecode, so its texts are not readable")
                    end

                    return Code
                end)
            end,
        },
        {
            Name = "keeps zero bytes",
            Level = "Core",
            Expect = "plain bytecode has zero bytes after its string table, and the result contains them",
            Fix = "Push the result with lua_pushlstring and the full size. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                local Module, Want = Scripts.Data(Test)
                local Code: string = Read(Test, Module, "a module")

                if not string.find(Code, Scripts.Words(Want)[1], 1, true) then
                    Test:Note(
                        "the result does not show the strings of the module, so it is the wrapped form that Roblox sends"
                    )
                    Test:Skip("the result is not plain Luau bytecode, so its layout is not known")
                end

                Test:True(string.find(Code, "\0", 1, true) ~= nil, "the bytecode contains a zero byte")
            end,
        },
        {
            Name = "depends only on the code",
            Level = "Strict",
            Expect = "two copies of a module with different names give equal strings",
            Fix = "Return the bytes of the script and nothing else. Do not add the name, the path or the pointer of the instance",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test), Scripts.Fresh(Test)
                local IsEqual: boolean = Read(Test, First, "the first copy") == Read(Test, Second, "the second copy")

                Test:True(IsEqual, "the two strings are equal")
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
                local Script = Lobby.Find("World", "ServerOnly")

                if not Script then
                    Test:Skip("only the finalUNC lobby has a script that surely runs on the server")
                end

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
