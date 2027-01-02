local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"rconsolesettitle">

local Definition: Types.Definition = {
    Name = "rconsolesettitle",
    Category = "Console",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "rconsolename", "consolesettitle", "consolename" },
    Purpose = "Changes the title of the console window of the executor",
    Signature = "rconsolesettitle(Title: string): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot read the title of the console, so finalUNC cannot prove that this function works, and skips it",
    Ordered = true,
    Cases = Proof.AfterEach(Console.NeedText, {
        {
            Name = "works while the console is closed",
            Level = "Core",
            Expect = "the call raises no error and returns nothing before the console exists",
            Fix = "Save the title in your module and apply it after AllocConsole. SetConsoleTitle fails without a console, and then the title is lost",
            Run = function(Test: Test)
                Console.New(Test):Close()

                Test:Equal(
                    Test:Runs("rconsolesettitle with a closed console", Test.Target, Values.RandomName()),
                    nil,
                    "the return value"
                )
            end,
        },
        {
            Name = "works while the console is open",
            Level = "Core",
            Expect = "the call raises no error, returns nothing, and the console stays open",
            Fix = "Call SetConsoleTitleW on the open console and return 0. Do not create the window again to show a new title",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Equal(
                    Test:Runs("rconsolesettitle with an open console", Test.Target, Values.RandomName()),
                    nil,
                    "the return value"
                )

                Window:StaysOpen("rconsolesettitle")
            end,
        },
    }),
}

return Definition
