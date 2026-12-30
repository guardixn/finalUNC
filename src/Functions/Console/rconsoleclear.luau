local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"rconsoleclear">

local Definition: Types.Definition = {
    Name = "rconsoleclear",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "consoleclear" },
    Purpose = "Removes all text from the console window of the executor",
    Signature = "rconsoleclear(): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the console, so this function has a result only with the Prompt setting. Then you read the console and answer a question",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
        {
            Name = "you see only the new text",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 160,
            Expect = "you choose the code that was printed after the call. The code from before the call is not in the console",
            Fix = "Clear the whole screen buffer, not only the visible part, and empty the text that waits for the window",
            Run = function(Test: Test)
                local Window = Console.New(Test)
                local Old: string, New: string = Question.NewCode(), Question.NewCode()

                Window:NeedReadable()
                Window:Print(`{Old}\n`)
                Test:Runs("rconsoleclear", Test.Target)
                Window:Print(`{New}\n`)

                local Text: string = "Which codes does the console window of your executor show now?"
                local Choices: { string } = Values.Shuffle({ New, Old, `{Old} and {New}` })

                table.insert(Choices, Question.None)

                Test:Equal(Question.Ask(Test, Text, Choices), New, "the codes that you read in the console")
                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "clears and keeps the console open",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and rconsolehidden stays false",
            Fix = "Fill the screen buffer with FillConsoleOutputCharacter, then move the cursor to 0, 0. Do not close the window and open a new one",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Window:Print(`{Values.RandomName()}\n`)
                Test:Equal(Test:Runs("rconsoleclear with an open console", Test.Target), nil, "the return value")

                Window:StaysOpen("rconsoleclear")
            end,
        },
        {
            Name = "an empty console can be cleared",
            Level = "Strict",
            Expect = "a second call directly after the first raises no error",
            Fix = "Do not treat a buffer with no text as a failure. FillConsoleOutputCharacter writes to all cells, so it does not depend on the text",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("the first rconsoleclear", Test.Target)
                Test:Equal(Test:Runs("the second rconsoleclear", Test.Target), nil, "the return value")
            end,
        },
    }),
}

return Definition
