local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Fix: string =
    "Always send the text through Luau::compile and give only that result to luau_load. This text went to luau_load without the compiler. The VM trusts bytecode and does not check it, so only your own call of the compiler may make it"

local function WriteScript(Test: Types.Test, Text: string): string
    return Vulnerabilities.Write(Test, Test:Path(".lua"), Text)
end

local function CompilesFile(Test: Types.Test, Load: ExecutorTypes.Function): ()
    local Marker: string = Test:Random(16)

    Test:False(
        Vulnerabilities.IsRawLoad(Marker, pcall(Load, WriteScript(Test, `\0{Marker}`))),
        "the direct load of the file by the Luau VM"
    )
end

local Definition: Types.Definition = {
    Name = "File loaders refuse bytecode",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from sending raw bytecode to the Luau VM with loadfile, dofile or loadstring",
    Signature = "text that is not source code in loadstring, loadfile and dofile",
    Cases = {
        {
            Name = "loadstring compiles each text",
            Level = "Core",
            Expect = "loadstring treats a text that starts with a zero byte as source code and not as bytecode",
            Fix = Fix,
            Run = function(Test: Types.Test)
                local Load, Marker: string = Test:Need("loadstring"), Test:Random(16)

                Compile.Need(Test, "return 1")
                Test:False(
                    Vulnerabilities.IsRawLoad(Marker, pcall(Load, `\0{Marker}`, "=finalUNC")),
                    "the direct load of the text by the Luau VM"
                )
            end,
        },
        {
            Name = "loadfile compiles each file",
            Level = "Core",
            Expect = "loadfile treats a file that starts with a zero byte as source code and not as bytecode",
            Fix = `{Fix}. loadfile and loadstring must share one function for this`,
            Run = function(Test: Types.Test)
                Vulnerabilities.LoadFile(Test, "return 1")
                CompilesFile(Test, Test:Need("loadfile"))
            end,
        },
        {
            Name = "dofile compiles each file",
            Level = "Strict",
            Expect = "dofile treats a file that starts with a zero byte as source code and not as bytecode",
            Fix = `{Fix}. dofile and loadstring must share one function for this`,
            Run = function(Test: Types.Test)
                local Load = Test:Need("dofile")

                if pcall(Load, WriteScript(Test, "local = 1")) then
                    Test:Skip(
                        "dofile does not report errors to its caller, so this check cannot see the answer of the Luau VM"
                    )
                end

                CompilesFile(Test, Load)
            end,
        },
        {
            Name = "loadfile refuses the bytecode of a function",
            Level = "Strict",
            Expect = "loadfile gives nil or an error for a file with the result of getfunctionbytecode",
            Fix = "Send each file through Luau::compile, also a file that looks like bytecode. The compiler then gives a syntax error for it. Remove each branch that looks at the first bytes and calls luau_load directly",
            Run = function(Test: Types.Test)
                local Load: ExecutorTypes.Function = Test:Need("loadfile")

                Vulnerabilities.LoadFile(Test, "return 1")

                local Path: string = WriteScript(Test, Security.FunctionBytecode(Test))
                local Success: boolean, Chunk: unknown = pcall(Load, Path)

                Test:False(Success and type(Chunk) == "function", "the load of the bytecode as a function")
            end,
        },
    },
}

return Definition
