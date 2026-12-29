local Console = require("@finalUNC/Support/Console")
local Proof = require("@finalUNC/Support/Proof")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"rconsoletop">

local OrderQuestion: string =
    "Move the console window over a part of the Roblox window, then click the Roblox window. Is the console still in front of it?"

local Definition: Types.Definition = {
    Name = "rconsoletop",
    Category = "Console",
    Tier = "Extended",
    Aliases = { "consoletop" },
    Purpose = "Keeps the console window above other windows, or stops that",
    Signature = "rconsoletop(OnTop: boolean): ()",
    Lane = "Solo",
    Timeout = 20,
    Blind = "A script cannot see the order of windows, so this function has a result only with the Prompt setting. Then you look at the console and answer two questions",
    Ordered = true,
    Cases = Proof.AfterEach(
        Question.NeedUser("No script can see the order of windows, so only you can prove that this function works"),
        {
            {
                Name = "you see the console in front only after true",
                Level = "Core",
                OptIn = "Prompt",
                Timeout = 230,
                Expect = "after a click on the Roblox window, the console is in front of it for true and behind it for false",
                Fix = "Pass HWND_TOPMOST or HWND_NOTOPMOST to SetWindowPos for the console window. SetForegroundWindow brings it to the front only until the next click",
                Run = function(Test: Test)
                    local Window = Console.New(Test)

                    Test:Defer(function()
                        pcall(Test.Target, false)
                    end)
                    Window:NeedReadable()

                    for _, OnTop: boolean in Values.Shuffle({ true, false }) do
                        Test:Runs(`rconsoletop({OnTop})`, Test.Target, OnTop)

                        local Answer: string? = Question.Ask(Test, OrderQuestion, { "Yes", "No" })

                        Test:Equal(
                            Answer,
                            OnTop and "Yes" or "No",
                            `your answer, is the console in front after rconsoletop({OnTop})`
                        )
                    end

                    Question.Remember(Test.Target, true)
                end,
            },
            {
                Name = "true keeps the console open",
                Level = "Core",
                Expect = "the call raises no error, returns nothing, and an open console stays open",
                Fix = "Call SetWindowPos on GetConsoleWindow() with HWND_TOPMOST, SWP_NOMOVE and SWP_NOSIZE, then return 0",
                Run = function(Test: Test)
                    local Window = Console.New(Test)

                    Window:Open()
                    Test:Defer(function()
                        pcall(Test.Target, false)
                    end)
                    Test:Equal(Test:Runs("rconsoletop(true)", Test.Target, true), nil, "the return value")

                    Window:StaysOpen("rconsoletop(true)")
                end,
            },
            {
                Name = "false keeps the console open",
                Level = "Core",
                Expect = "rconsoletop(false) after rconsoletop(true) raises no error, returns nothing, and the console stays open",
                Fix = "Use HWND_NOTOPMOST for false. HWND_BOTTOM or SW_HIDE makes the console disappear behind the game",
                Run = function(Test: Test)
                    local Window = Console.New(Test)

                    Window:Open()
                    Test:Defer(function()
                        pcall(Test.Target, false)
                    end)
                    Test:Runs("rconsoletop(true)", Test.Target, true)
                    Test:Equal(Test:Runs("rconsoletop(false)", Test.Target, false), nil, "the return value")

                    Window:StaysOpen("rconsoletop(false)")
                end,
            },
        }
    ),
}

return Definition
