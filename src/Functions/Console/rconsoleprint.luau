local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleprint">

local Definition: Types.Definition = {
    Name = "rconsoleprint",
    Category = "Console",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "consoleprint", "rconsolewrite", "consolewrite" },
    Purpose = "Writes text to the console window of the executor",
    Signature = "rconsoleprint(Text: string): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the console, so finalUNC cannot prove that this function works, and skips it",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
        {
            Name = "works while the console is closed",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the script continues",
            Fix = "Keep the text in a buffer while there is no window, and write it when the console opens. WriteConsole without a console fails, and that must not become a Luau error",
            Run = Console.PrintClosed,
        },
        {
            Name = "works while the console is open",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the console stays open",
            Fix = "Write with WriteConsoleW and the length of the text, then return 0 from the C function. Never pass the text to printf as the format",
            Run = Console.PrintOpen,
        },
        {
            Name = "accepts an empty string",
            Level = "Strict",
            Expect = "the call raises no error for an empty string and returns nothing",
            Fix = "Skip the write when the length is 0. A read of the last character of an empty string is out of bounds",
            Run = Console.PrintEmpty,
        },
    }),
}

return Definition
