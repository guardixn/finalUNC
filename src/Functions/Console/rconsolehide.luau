local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsolehide">

local NeedWindow = Console.NeedWindow(function(Window: Console.Window, Hide: () -> ()): boolean
    Window:Open()

    return Window:TookFocus() and pcall(Hide) and Window:GaveFocusBack()
end)

local Definition: Types.Definition = {
    Name = "rconsolehide",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "consolehide" },
    Purpose = "Hides the console window and keeps its text",
    Signature = "rconsolehide(): ()",
    Lane = "Solo",
    Timeout = 20,
    Ordered = true,
    Cases = Proof.AfterEach(NeedWindow, {
        {
            Name = "you see that the window is gone",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 160,
            Expect = "you see the console window before the call, and you do not see it after the call",
            Fix = "Call ShowWindow with SW_HIDE. A smaller or a minimized window is not hidden",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:NeedReadable()
                Test:Runs("rconsolehide", Test.Target)
                Window:SeesWindow(false, "rconsolehide")

                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "hides the console window",
            Level = "Core",
            Expect = "rconsolehidden changes from false to true after the call",
            Fix = "Call ShowWindow with SW_HIDE on the window from GetConsoleWindow",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("rconsolehide", Test.Target)
                Window:ExpectHidden(true, "rconsolehide")
            end,
        },
        {
            Name = "rconsoleshow brings it back",
            Level = "Core",
            Expect = "rconsolehidden is false again after rconsolehide and then rconsoleshow",
            Fix = "Keep the console attached while it is hidden. In rconsoleshow, call ShowWindow with SW_SHOW on the same window",
            Run = function(Test: Test)
                local Show, Window = Test:Need("rconsolecreate"), Console.New(Test)

                Window:Open()
                Test:Runs("rconsolehide", Test.Target)
                Window:ExpectHidden(true, "rconsolehide")

                Test:Runs("rconsoleshow", Show)
                Window:ExpectHidden(false, "rconsoleshow")
            end,
        },
        {
            Name = "a second call keeps it hidden",
            Level = "Strict",
            Expect = "two calls in a row raise no error, and the console is still hidden",
            Fix = "Do not share the code of rconsoletoggle. SW_HIDE on a hidden window changes nothing, so no state of your own is needed",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("the first rconsolehide", Test.Target)
                Window:ExpectHidden(true, "the first call")

                Test:Equal(Test:Runs("the second rconsolehide", Test.Target), nil, "the return value")
                task.wait()
                Window:ExpectHidden(true, "the second call")
            end,
        },
        {
            Name = "the text is still there",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 160,
            Expect = "a code from before rconsolehide is in the console after rconsoleshow, and you choose it",
            Fix = "Only hide the window. FreeConsole deletes the screen buffer, and rconsoleshow then opens an empty console",
            Run = function(Test: Test)
                local Show, Window = Test:Need("rconsolecreate"), Console.New(Test)
                local Code: string = Question.NewCode()

                Window:NeedReadable()
                Window:Print(`{Code}\n`)
                Test:Runs("rconsolehide", Test.Target)
                task.wait(0.5)
                Test:Runs("rconsoleshow", Show)
                Window:ReadCode(Code, "the code that you read in the console")
            end,
        },
    }),
}

return Definition
