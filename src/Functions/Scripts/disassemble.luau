local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"disassemble">
type Function = ExecutorTypes.Function

local function NewFunction(Test: Test, Expression: string): Function
    return Compile.Need(Test, `return function(First, Second) return {Expression} end`)()
end

local function Read(Test: Test, Function: Function): string
    local Success: boolean, Text: unknown = pcall(function(): unknown
        return Test.Target(Function)
    end)
    local GetBytecode = Test:Find("getfunctionbytecode")

    if not Success and GetBytecode then
        local SuccessBytecode: boolean, Other: unknown = Test:Try(function(): unknown
            local Call: Function = Test.Target

            return Call(GetBytecode(Function))
        end)

        Success, Text = SuccessBytecode, SuccessBytecode and Other or Text
    end

    if not Success then
        Test:Fail("disassemble on a Luau function and on its bytecode", "a text", `the error {tostring(Text)}`)
    end

    return Test:Type(Text, "string", "the disassembly")
end

local function CheckDefaultModule(Test: Test): ()
    local Function, Class = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "GetOcclusionMode")

    for _, v: Function in Scripts.Functions(Class) do
        Test:Equal(
            string.find(Read(Test, v), "BaseOcclusion Get", 1, true) ~= nil,
            v == Function,
            `whether the text of the function {debug.info(v, "n")} has a text of GetOcclusionMode`
        )
    end
end

local Definition: Types.Definition = {
    Name = "disassemble",
    Category = "Scripts",
    Tier = "Optional",
    Purpose = "Lists the bytecode instructions of a Luau function as text",
    Signature = "disassemble(Function: (...any) -> ...any, Options: any?): string",
    Cases = {
        {
            Name = "shows the constants of the function",
            Level = "Core",
            Expect = "of the functions of the default module BaseOcclusion, only GetOcclusionMode gives a text with its warning. In the finalUNC lobby these are ten functions, whose words are in an order that only the server knows",
            Fix = "Decode the constant table of the Proto and print the value next to each LOADK instruction. If the text is empty, the decoder stopped at an opcode that it does not know",
            Run = function(Test: Test)
                if not Lobby.Exists() then
                    CheckDefaultModule(Test)
                    return
                end

                Judge.CheckPages(Test, Judge.PageFunctions(Test), function(Function: Function): string
                    return Read(Test, Function)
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
                local Add, Subtract = NewFunction(Test, "First + Second"), NewFunction(Test, "First - Second")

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
