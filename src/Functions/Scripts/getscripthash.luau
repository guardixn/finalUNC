local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getscripthash">

local function Read(Test: Test, Script: Scripts.CodeScript, What: string): string
    return Test:Type(Test:Runs(`getscripthash on {What}`, Test.Target, Script), "string", `the hash of {What}`)
end

local Definition: Types.Definition = {
    Name = "getscripthash",
    Category = "Scripts",
    Tier = "Standard",
    Purpose = "Returns the SHA-384 hash of the bytecode of a script in hexadecimal",
    Signature = "getscripthash(Script: BaseScript | ModuleScript): string?",
    Cases = {
        {
            Name = "returns 96 hexadecimal characters",
            Level = "Core",
            Expect = "the hash of a module is a string of 96 characters from 0-9 and a-f, in lowercase or uppercase",
            Fix = "Use SHA-384 and write each of its 48 bytes as two hexadecimal characters. 48 characters is the raw digest, 64 is SHA-256 and 128 is SHA-512",
            Run = function(Test: Test)
                local Hash: string = Read(Test, Scripts.Fresh(Test), "a module")

                Test:Equal(#Hash, 96, "the length of the hash")
                Test:True(string.match(Hash, "^%x+$") ~= nil, "the hash has only hexadecimal characters")
            end,
        },
        {
            Name = "gives the same hash again",
            Level = "Core",
            Expect = "two calls on one script give equal hashes",
            Fix = "Start each hash with a new state, and hash only the bytecode. Do not add a pointer, a random value or a time",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)

                Test:Equal(Read(Test, Module, "the same module"), Read(Test, Module, "a module"), "the second hash")
            end,
        },
        {
            Name = "different code gives a different hash",
            Level = "Core",
            Expect = "two modules with different code give different hashes",
            Fix = "Hash all bytes of the bytecode with its real size. A hash of a C string stops at the first zero byte",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test, 1), Scripts.Fresh(Test, 2)
                local Result = Read(Test, Second, "the second module")

                Test:Differs(Result, Read(Test, First, "the first module"), "the second hash")
            end,
        },
        {
            Name = "knows the code and nothing else",
            Level = "Core",
            Expect = "copies of the default LocalScripts, all without a parent and with the same name: two copies of one script have the same hash, and copies of different scripts have different ones. In the finalUNC lobby these are modules that differ only in a text of an inner function",
            Fix = "Hash the bytecode that the engine stores for each script. A hash of the name, of the class or of the value that require gives cannot tell these copies apart",
            Run = function(Test: Test)
                Scripts.CheckSameCode(Test, function(Script: Scripts.CodeScript): string
                    return Read(Test, Script, `a copy named {Script.Name}`)
                end)
            end,
        },
        {
            Name = "hashes a LocalScript",
            Level = "Core",
            Expect = "a LocalScript with code gives a hash of 96 characters",
            Fix = "The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script",
            Run = function(Test: Test)
                Test:Equal(#Read(Test, Scripts.Client(Test), "a LocalScript"), 96, "the length of the hash")
            end,
        },
        {
            Name = "accepts a Script that runs on the client",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a Script with the RunContext Client gives a hash",
            Fix = "Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript",
            Run = function(Test: Test)
                local Script =
                    Lobby.NeedFixture(Test, "Shared", "Scripts.ClientContext", "a Script that runs on the client")

                Read(Test, Script, "a Script that runs on the client")
            end,
        },
        {
            Name = "depends only on the code",
            Level = "Core",
            Expect = "two copies of a module with different names give equal hashes",
            Fix = "Hash the bytecode and nothing else. Do not add the name, the path or the pointer of the instance",
            Run = function(Test: Test)
                local First, Second = Scripts.Fresh(Test), Scripts.Fresh(Test)
                local Result = Read(Test, Second, "the second copy")

                Test:Equal(Result, Read(Test, First, "the first copy"), "the hash of the second copy")
            end,
        },
        {
            Name = "shows a small change of the code",
            Level = "Strict",
            Expect = "two game modules with the same source give equal hashes, and one with another number gives another hash",
            Fix = "Hash all bytes of the bytecode. The number is stored after the string table, so a hash that ends at the first zero byte is the same for all three modules",
            Run = function(Test: Test)
                local One, Two, Changed = Scripts.Twins(Test)

                Test:Equal(Read(Test, Two, "TwinTwo"), Read(Test, One, "TwinOne"), "the hash of TwinTwo")
                Test:Differs(Read(Test, Changed, "TwinChanged"), Read(Test, One, "TwinOne"), "the hash of TwinChanged")
            end,
        },
        {
            Name = "stays the same after the module runs",
            Level = "Strict",
            Expect = "the hash of a module is equal before and after require",
            Fix = "Hash the bytecode that the script holds. Do not hash the loaded function or its proto, because they change when the code runs",
            Run = function(Test: Test)
                local Module = Scripts.Fresh(Test)
                local Before: string = Read(Test, Module, "a module that did not run")

                GameModules.Need(Test, Module)
                Test:Equal(Read(Test, Module, "a module that ran"), Before, "the hash after require")
            end,
        },
        {
            Name = "a script without code has no hash",
            Level = "Strict",
            Expect = "a new LocalScript and a new ModuleScript give nil",
            Fix = "If the script has no bytecode, return nil. Do not hash an empty string. That hash starts with 38b060a7",
            Run = function(Test: Test)
                local Script, Module = Test:Make("LocalScript"), Test:Make("ModuleScript")

                Test:Equal(
                    Test:Runs("getscripthash", Test.Target, Script),
                    nil,
                    "the hash of a LocalScript without code"
                )
                Test:Equal(
                    Test:Runs("getscripthash", Test.Target, Module),
                    nil,
                    "the hash of a ModuleScript without code"
                )
                Scripts.NeedModule(Test)
            end,
        },
        {
            Name = "an instance that is not a script has no hash",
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
                Test:Rejects("getscripthash(nil)", Test.Target, nil)
                Test:Rejects("getscripthash(5)", Test.Target, 5)
                Scripts.NeedModule(Test)
            end,
        },
        {
            Name = "finds the scripts with the same code",
            Level = "Core",
            Expect = "for twelve scripts of the finalUNC lobby, the hash is the same exactly when the code is the same",
            Fix = "Hash the bytecode of the script. The name, the position and the Instance itself must not change the hash",
            Run = function(Test: Test)
                Judge.CheckGroups(Test, "Twins", Judge.Twins(Test), Test.Target)
            end,
        },
    },
}

return Definition
