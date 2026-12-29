local GameModules = require("@finalUNC/Support/GameModules")
local Scripts = require("@finalUNC/Support/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"disassemble">

local function Compile(Test: Test, Expression: string): any
    local Source: string = `return function(First, Second) return {Expression} end`

    return Test:Runs("loadstring, which this check needs", Test:Need("loadstring"), Source, "=Sample")()
end

local function Read(Test: Test, Function: any): string
    local Success: boolean, Text: any = pcall(Test.Target, Function)
    local GetBytecode = Test:Find("getfunctionbytecode")

    if not Success and GetBytecode then
        local SuccessBytecode: boolean, Other: any = pcall(function()
            return Test.Target(GetBytecode(Function))
        end)

        Success, Text = SuccessBytecode, SuccessBytecode and Other or Text
    end

    if not Success then
        Test:Fail("disassemble on a Luau function and on its bytecode", "a text", `the error {tostring(Text)}`)
    end

    return Test:Type(Text, "string", "the disassembly")
end

local Definition: Types.Definition = {
    Name = "disassemble",
    Category = "Scripts",
    Tier = "Extended",
    Purpose = "Lists the bytecode instructions of a Luau function as text",
    Signature = "disassemble(Function: (...any) -> ...any, Options: any?): string",
    Cases = {
        {
            Name = "shows the constants of the function",
            Level = "Core",
            Expect = "the text contains a text constant of a game function. In the finalUNC lobby these are ten words in an order that only the server knows",
            Fix = "Decode the constant table of the Proto and print the value next to each LOADK instruction. If the text is empty, the decoder stopped at an opcode that it does not know",
            Run = function(Test: Test)
                Scripts.CheckCode(Test, function(Module: any): string
                    local Texts: { string } = {}

                    for _, v: any in Scripts.Functions(GameModules.Need(Test, Module)) do
                        table.insert(Texts, Read(Test, v))
                    end

                    return table.concat(Texts, "\n")
                end)
            end,
        },
        {
            Name = "does not run the function",
            Level = "Core",
            Expect = "a function that counts its calls has zero calls after disassemble",
            Fix = "Read the Proto of the closure. Do not call the function to see what it does",
            Run = function(Test: Test)
                local Calls: number = 0

                Read(Test, function(): number
                    Calls += 1

                    return Calls
                end)
                Test:Equal(Calls, 0, "the number of calls")
            end,
        },
        {
            Name = "shows the instructions of the function",
            Level = "Core",
            Expect = "a function that adds and one that subtracts give different texts, although their constants are equal",
            Fix = "Print the name of each opcode, not only the constants. Decode the opcodes first if the client stores them in an encoded form",
            Run = function(Test: Test)
                local Add, Subtract = Compile(Test, "First + Second"), Compile(Test, "First - Second")

                Test:False(Read(Test, Add) == Read(Test, Subtract), "the two texts are equal")
            end,
        },
        {
            Name = "refuses a C function",
            Level = "Strict",
            Expect = "print has no bytecode, so the call raises an error",
            Fix = "Check isC of the closure before you read its Proto. In a C closure the same place holds a function pointer, and to read it as a Proto crashes the client",
            Run = function(Test: Test)
                Test:Rejects("disassemble(print)", Test.Target, print)
            end,
        },
    },
}

return Definition
