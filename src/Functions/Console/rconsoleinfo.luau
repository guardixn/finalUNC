local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleinfo">

local Definition: Types.Definition = {
    Name = "rconsoleinfo",
    Category = "Console",
    Tier = "Extended",
    Aliases = { "consoleinfo" },
    Purpose = "Writes an information line to the console window of the executor",
    Signature = "rconsoleinfo(Text: string): ()",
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
            Expect = "the information line is in the console window, and you choose the code that it contains",
            Fix = "Use the same output handle as rconsoleprint. A handle of your own stays closed after the console opens for the second time",
            Run = Console.PrintAsk,
        },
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
