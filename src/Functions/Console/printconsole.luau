local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"printconsole">

local function PrintInColor(Test: Test, Text: string): (boolean, unknown)
    local Success: boolean, Result: unknown = Test:Try(Test.Target, Text, 255, 200, 0)

    if Success then
        return true, Result
    end

    return Test:Try(Test.Target, Text, "Warning")
end

local function PrintText(Test: Test, Text: string): unknown
    local Success: boolean, Result: unknown = Test:Try(Test.Target, Text)

    if Success then
        return Result
    end

    Test:Note("printconsole needs a second argument here, so scripts that give only a text get an error")

    return (Test:Runs("printconsole with a text and the kind Output", Test.Target, Text, "Output"))
end

local NeedUser =
    Proof.Unseen("No script can read the interface of the executor, so nothing proves that this function works")

local Definition: Types.Definition = {
    Name = "printconsole",
    Category = "Console",
    Tier = "Extra",
    Purpose = "Writes a line to the output of the executor's own interface",
    Signature = "printconsole(Text: string, Red: number?, Green: number?, Blue: number?): ()",
    Lane = "Solo",
    Blind = "A script cannot read the interface of the executor, so finalUNC cannot prove that this function works, and skips it",
    Ordered = true,
    Cases = Proof.AfterEach(NeedUser, {
        {
            Name = "writes a text",
            Level = "Core",
            Expect = "printconsole with only a text raises no error and returns nothing",
            Fix = "Make the color optional, because scripts call it with only a text. Add the line to your output view and return 0",
            Run = function(Test: Test)
                Test:Equal(PrintText(Test, Values.RandomName()), nil, "the return value")
            end,
        },
        {
            Name = "writes a text in color",
            Level = "Strict",
            Expect = "printconsole accepts Red, Green and Blue from 0 to 255 after the text, or a kind such as Warning",
            Fix = "Read arguments 2 to 4 as whole numbers from 0 to 255. If you use kinds, accept Output, Info, Warning and Error",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = PrintInColor(Test, Values.RandomName())

                if not Success then
                    Test:Fail("printconsole with a color", "no error for three numbers or for a kind", tostring(Result))
                end

                Test:Equal(Result, nil, "the return value")
            end,
        },
    }),
}

return Definition
