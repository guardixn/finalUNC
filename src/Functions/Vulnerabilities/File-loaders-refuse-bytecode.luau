local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Vulnerabilities")

local Fix: string =
    "Always send the text through Luau::compile and give only that result to luau_load. This text went to luau_load without the compiler. The VM trusts bytecode and does not check it, so only your own call of the compiler may make it"

local function NeedSource(Test: Types.Test, Name: string, Load: any): ()
    local Success: boolean, Chunk: any = pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), "return 1"))

    if not Success or type(Chunk) ~= "function" then
        Test:Skip(`{Name} does not load a file with normal source code, so this check proves nothing`)
    end
end

local function RawText(Test: Types.Test): (string, string)
    local Marker: string = Test:Random(16)

    return `\0{Marker}`, Marker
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
                local Load = Test:Need("loadstring")
                local Success: boolean, Chunk: any = pcall(Load, "return 1")

                if not Success or type(Chunk) ~= "function" then
                    Test:Skip("loadstring does not compile normal source code, so this check proves nothing")
                end

                local Text: string, Marker: string = RawText(Test)

                Test:False(
                    Vulnerabilities.IsRawLoad(Marker, pcall(Load, Text, "=finalUNC")),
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
                local Load = Test:Need("loadfile")

                NeedSource(Test, "loadfile", Load)

                local Text: string, Marker: string = RawText(Test)

                Test:False(
                    Vulnerabilities.IsRawLoad(Marker, pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), Text))),
                    "the direct load of the file by the Luau VM"
                )
            end,
        },
        {
            Name = "dofile compiles each file",
            Level = "Strict",
            Expect = "dofile treats a file that starts with a zero byte as source code and not as bytecode",
            Fix = `{Fix}. dofile and loadstring must share one function for this`,
            Run = function(Test: Types.Test)
                local Load = Test:Need("dofile")

                if pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), "local = 1")) then
                    Test:Skip(
                        "dofile does not report errors to its caller, so this check cannot see the answer of the Luau VM"
                    )
                end

                local Text: string, Marker: string = RawText(Test)

                Test:False(
                    Vulnerabilities.IsRawLoad(Marker, pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), Text))),
                    "the direct load of the file by the Luau VM"
                )
            end,
        },
        {
            Name = "loadfile refuses the bytecode of a function",
            Level = "Strict",
            Expect = "loadfile gives nil or an error for a file with the result of getfunctionbytecode",
            Fix = "Send each file through Luau::compile, also a file that looks like bytecode. The compiler then gives a syntax error for it. Remove each branch that looks at the first bytes and calls luau_load directly",
            Run = function(Test: Types.Test)
                local Load, GetBytecode = Test:Need("loadfile"), Test:Need("getfunctionbytecode")

                NeedSource(Test, "loadfile", Load)

                local Success: boolean, Bytecode: any = pcall(GetBytecode, function(): number
                    return 1
                end)

                if not Success or type(Bytecode) ~= "string" or Bytecode == "" then
                    Test:Skip("getfunctionbytecode gives no bytecode for a simple function")
                end

                local Loaded: boolean, Chunk: any =
                    pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), Bytecode))

                Test:False(Loaded and type(Chunk) == "function", "the load of the bytecode as a function")
            end,
        },
    },
}

return Definition
