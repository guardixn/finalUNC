local Proof = require("@finalUNC/Support/Proof")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"printconsole">

local Lost: string = "I do not find it"

local function PrintInColor(Print: any, Text: string): (boolean, any)
    local Success: boolean, Result: any = pcall(Print, Text, 255, 200, 0)

    if Success then
        return true, Result
    end

    return pcall(Print, Text, "Warning")
end

local function PrintText(Test: Test, Text: string): any
    local Success: boolean, Result: any = pcall(Test.Target, Text)

    if Success then
        return Result
    end

    Test:Note("printconsole needs a second argument here, so scripts that give only a text get an error")

    return Test:Runs("printconsole with a text and the kind Output", Test.Target, Text, "Output")
end

local Definition: Types.Definition = {
    Name = "printconsole",
    Category = "Console",
    Tier = "Extended",
    Purpose = "Writes a line to the output of the executor's own interface",
    Signature = "printconsole(Text: string, Red: number?, Green: number?, Blue: number?): ()",
    Lane = "Solo",
    Blind = "A script cannot read the interface of the executor, so this function has a result only with the Prompt setting. Then you read the output of your executor and answer a question",
    Ordered = true,
    Cases = Proof.AfterEach(
        Question.NeedUser(
            "No script can read the interface of the executor, so only you can prove that this function works"
        ),
        {
            {
                Name = "you can read the text",
                Level = "Core",
                OptIn = "Prompt",
                Timeout = 80,
                Expect = "you choose the code that is the last line in the output of your executor",
                Fix = "Send the line to the output view of your interface, also when the view is not open. An alias of print writes to the console of Roblox, which is the wrong place",
                Run = function(Test: Test)
                    local Code: string, Text: string =
                        Question.NewCode(),
                        "Which code is the last line in the output view of your executor? This is not the F9 console of Roblox."
                    local Choices: { string } =
                        Values.Shuffle({ Code, Question.NewCode(), Question.NewCode(), Question.NewCode() })

                    table.insert(Choices, Question.None)
                    table.insert(Choices, Lost)
                    PrintText(Test, Code)

                    local Answer: string? = Question.Ask(Test, Text, Choices)

                    if Answer == Lost then
                        Test:Skip("you did not find the output view of your executor")
                    end

                    Test:Equal(Answer, Code, "the code that you read in the output of the executor")
                    Question.Remember(Test.Target, true)
                end,
            },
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
                    local Success: boolean, Result = PrintInColor(Test.Target, Values.RandomName())

                    if not Success then
                        Test:Fail(
                            "printconsole with a color",
                            "no error for three numbers or for a kind",
                            tostring(Result)
                        )
                    end

                    Test:Equal(Result, nil, "the return value")
                end,
            },
        }
    ),
}

return Definition
