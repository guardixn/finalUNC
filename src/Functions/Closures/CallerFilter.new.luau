local Closures = require("@finalUNC/Support/Closures/Closures")
local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"CallerFilter.new">

local Definition: Types.Definition = {
    Name = "CallerFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches calls of the executor, or calls of the game",
    Signature = "CallerFilter.new(Invert: boolean?): CallerFilter",
    Cases = {
        {
            Name = "knows your own calls",
            Level = "Core",
            Expect = "a call of your script goes to the hook with false, and to the original with true",
            Fix = "Ask the same question as checkcaller: does the thread that makes the call belong to the executor? Then compare the answer with Invert",
            Run = function(Test: Test)
                local Mine = Filters.Route(Test, Test:Runs("CallerFilter.new(false)", Test.Target, false))
                local Others = Filters.Route(Test, Test:Runs("CallerFilter.new(true)", Test.Target, true))

                Filters.Goes(Test, Mine, "hook", "your own call and Invert = false")
                Filters.Goes(Test, Others, "original", "your own call and Invert = true")
            end,
        },
        {
            Name = "knows calls of the game",
            Level = "Core",
            Expect = "a call of a game script goes to the original with false, and to the hook with true, also in a coroutine that the game script made",
            Fix = "Look at the thread and not at the function. The function that getfilter returns is always executor code",
            Run = function(Test: Test)
                local Mine = Filters.Route(Test, Test:Runs("CallerFilter.new(false)", Test.Target, false))
                local Others = Filters.Route(Test, Test:Runs("CallerFilter.new(true)", Test.Target, true))
                local Game, Globals = Witness.Game(Test), getfenv(0)

                Test:Equal(
                    (Witness.Run(Test, Mine)),
                    "original",
                    "the function that runs for a game call and Invert = false"
                )
                Test:Equal(
                    (Witness.Run(Test, Others)),
                    "hook",
                    "the function that runs for a game call and Invert = true"
                )
                Test:Equal(
                    Witness.Run(Test, function(): unknown
                        return Closures.AskInCoroutine(Game, Globals, Mine)
                    end),
                    "original",
                    "the function that runs for a call in a coroutine of the game and Invert = false"
                )
            end,
        },
        {
            Name = "works after a wait",
            Level = "Strict",
            Expect = "the thread of your script still counts as yours after task.wait",
            Fix = "Read the mark of the thread that calls. A global flag from the start of the script is wrong when the scheduler resumes the thread",
            Run = function(Test: Test)
                local Mine = Filters.Route(Test, Test:Runs("CallerFilter.new(false)", Test.Target, false))

                task.wait()
                Filters.Goes(Test, Mine, "hook", "your own call after task.wait")
            end,
        },
        {
            Name = "shows its setting",
            Level = "Strict",
            Expect = "Invert gives true or false",
            Fix = "Answer this name in __index of the filter object",
            Run = function(Test: Test)
                Test:True(Test:Runs("CallerFilter.new(true)", Test.Target, true).Invert, "the property Invert")
                Test:False(Test:Runs("CallerFilter.new(false)", Test.Target, false).Invert, "the property Invert")
            end,
        },
    },
}

return Definition
