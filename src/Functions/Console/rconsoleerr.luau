local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleerr">

local Definition: Types.Definition = {
    Name = "rconsoleerr",
    Category = "Console",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "rconsoleerror", "consoleerr", "consoleerror" },
    Purpose = "Writes an error message to the console window of the executor",
    Signature = "rconsoleerr(Text: string): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the console, so finalUNC cannot prove that this function works, and skips it",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
        {
            Name = "works while the console is closed",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the script continues",
            Fix = "This function reports an error but must not raise one. Do not use luaL_error or an alias of error, and buffer the line until the window opens",
            Run = Console.PrintClosed,
        },
        {
            Name = "works while the console is open",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the console stays open",
            Fix = "Write to the console and return 0. An alias of error stops the script at this line",
            Run = Console.PrintOpen,
        },
        {
            Name = "accepts an empty string",
            Level = "Strict",
            Expect = "the call raises no error for an empty string and returns nothing",
            Fix = "Accept a text of length 0 and print only the label. An empty message is not a mistake of the script",
            Run = Console.PrintEmpty,
        },
    }),
}

return Definition
