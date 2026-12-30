local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleerr">

local Definition: Types.Definition = {
    Name = "rconsoleerr",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "rconsoleerror", "consoleerr", "consoleerror" },
    Purpose = "Writes an error message to the console window of the executor",
    Signature = "rconsoleerr(Text: string): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the console, so this function has a result only with the Prompt setting. Then you read the console and answer a question",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
        {
            Name = "you can read the text",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 80,
            Expect = "the error message is in the console window, and you choose the code that it contains",
            Fix = "Open CONOUT$ again for stderr too after AllocConsole. Many versions do this only for stdout, so errors never appear",
            Run = Console.PrintAsk,
        },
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
