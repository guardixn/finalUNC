local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsolewarn">

local Definition: Types.Definition = {
    Name = "rconsolewarn",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "consolewarn" },
    Purpose = "Writes a warning to the console window of the executor",
    Signature = "rconsolewarn(Text: string): ()",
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
            Expect = "the warning is in the console window, and you choose the code that it contains",
            Fix = "Write to the console window and not to the log of Roblox. An alias of warn prints to the wrong place",
            Run = Console.PrintAsk,
        },
        {
            Name = "works while the console is closed",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the script continues",
            Fix = "Keep the line and its color together in the buffer until the window opens. SetConsoleTextAttribute without a window fails, so ignore that result",
            Run = Console.PrintClosed,
        },
        {
            Name = "works while the console is open",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the console stays open",
            Fix = "Set the color, write the text, set the old color again, and return 0. Do not call warn, because the game can read the developer console",
            Run = Console.PrintOpen,
        },
        {
            Name = "accepts an empty string",
            Level = "Strict",
            Expect = "the call raises no error for an empty string and returns nothing",
            Fix = "Accept a text of length 0. length - 1 of an unsigned 0 is a very large number, so a loop with that limit reads out of bounds",
            Run = Console.PrintEmpty,
        },
    }),
}

return Definition
