local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleinfo">

local Definition: Types.Definition = {
    Name = "rconsoleinfo",
    Category = "Console",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "consoleinfo" },
    Purpose = "Writes an information line to the console window of the executor",
    Signature = "rconsoleinfo(Text: string): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the console, so finalUNC cannot prove that this function works, and skips it",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
        {
            Name = "works while the console is closed",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the script continues",
            Fix = "Send the line through the same buffer as rconsoleprint, so that it waits for the window. Do not raise an error when there is no window",
            Run = Console.PrintClosed,
        },
        {
            Name = "works while the console is open",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the console stays open",
            Fix = "Write the label and the text as two separate writes, then return 0. Do not join them into a printf format",
            Run = Console.PrintOpen,
        },
        {
            Name = "accepts an empty string",
            Level = "Strict",
            Expect = "the call raises no error for an empty string and returns nothing",
            Fix = "Write only the label when the text is empty. Do not index the first character before you check the length",
            Run = Console.PrintEmpty,
        },
    }),
}

return Definition
