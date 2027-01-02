local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"rconsoleclear">

local Definition: Types.Definition = {
    Name = "rconsoleclear",
    Category = "Console",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "consoleclear" },
    Purpose = "Removes all text from the console window of the executor",
    Signature = "rconsoleclear(): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the console, so finalUNC cannot prove that this function works, and skips it",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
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
