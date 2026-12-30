local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoletoggle">

local NeedWindow = Console.NeedWindow(function(Window: Console.Window, Toggle: () -> ()): boolean
    Window:Open()

    if not Window:TookFocus() then
        return false
    end

    Toggle()

    if not Window:GaveFocusBack() then
        return false
    end

    Toggle()

    return Window:TookFocus()
end)

local Definition: Types.Definition = {
    Name = "rconsoletoggle",
    Category = "Console",
    Tier = "Optional",
    Aliases = { "consoletoggle" },
    Purpose = "Hides a visible console window and shows a hidden one",
    Signature = "rconsoletoggle(): ()",
    Lane = "Solo",
    Timeout = 20,
    Ordered = true,
    Cases = Proof.AfterEach(NeedWindow, {
        {
            Name = "you see that the window goes and comes back",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 230,
            Expect = "you do not see the console window after the first call, and you see it after the second call",
            Fix = "Change the real window with ShowWindow. A flag that only rconsolehidden reads changes nothing on the screen",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:NeedReadable()
                Test:Runs("the first rconsoletoggle", Test.Target)
                Window:SeesWindow(false, "the first rconsoletoggle")
                Test:Runs("the second rconsoletoggle", Test.Target)
                Window:SeesWindow(true, "the second rconsoletoggle")

                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "hides an open console",
            Level = "Core",
            Expect = "rconsolehidden changes from false to true",
            Fix = "Read IsWindowVisible(GetConsoleWindow()) in each call and hide the window when it is true. An own flag is wrong after rconsolecreate",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("rconsoletoggle with an open console", Test.Target)
                Window:ExpectHidden(true, "rconsoletoggle with an open console")
            end,
        },
        {
            Name = "shows a hidden console",
            Level = "Core",
            Expect = "a second call changes rconsolehidden from true to false",
            Fix = "Call ShowWindow with SW_SHOW when the window is hidden, and create the console when there is none",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("the first rconsoletoggle", Test.Target)
                Window:ExpectHidden(true, "the first call")

                Test:Runs("the second rconsoletoggle", Test.Target)
                Window:ExpectHidden(false, "the second call")
            end,
        },
        {
            Name = "returns nothing",
            Level = "Strict",
            Expect = "the call gives no value back",
            Fix = "Return 0 from the C function. Scripts use rconsolehidden to read the state",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Equal(Test:Runs("rconsoletoggle", Test.Target), nil, "the return value")
            end,
        },
    }),
}

return Definition
