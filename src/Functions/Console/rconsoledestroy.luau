local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"rconsoledestroy">

local NeedWindow = Console.NeedWindow(function(Window: Console.Window, Destroy: () -> ()): boolean
    Window:Open()

    return Window:TookFocus() and pcall(Destroy) and Window:GaveFocusBack()
end)

local Definition: Types.Definition = {
    Name = "rconsoledestroy",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "consoledestroy", "rconsoleclose" },
    Purpose = "Closes the console window of the executor",
    Signature = "rconsoledestroy(): ()",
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
            Fix = "Hide the window before FreeConsole. If another process shares the console, the window stays open after FreeConsole",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:NeedReadable()
                Test:Runs("rconsoledestroy", Test.Target)
                Window:SeesWindow(false, "rconsoledestroy")

                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "closes the console window",
            Level = "Core",
            Expect = "rconsolehidden changes from false to true after the call",
            Fix = "Hide the window with ShowWindow(GetConsoleWindow(), SW_HIDE), or call FreeConsole. FreeConsole alone keeps the window open if another process shares it",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("rconsoledestroy", Test.Target)
                Window:ExpectHidden(true, "rconsoledestroy")
            end,
        },
        {
            Name = "closes a console that was opened again",
            Level = "Core",
            Expect = "the second rconsoledestroy also closes the window",
            Fix = "Get the window handle with GetConsoleWindow in each call. A handle from the first console is invalid after AllocConsole makes a new one",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                for Turn: number = 1, 2 do
                    Window:Open()
                    Test:Runs(`rconsoledestroy number {Turn}`, Test.Target)
                    Window:ExpectHidden(true, `rconsoledestroy number {Turn}`)
                end
            end,
        },
        {
            Name = "rconsoleprint works after it",
            Level = "Strict",
            Expect = "rconsoleprint raises no error while the console is closed again",
            Fix = "Close the CONOUT$ stream before FreeConsole and set the handle to null. A print to the old handle fails or crashes",
            Run = function(Test: Test)
                local Print = Test:Need("rconsoleprint")
                local Window = Console.New(Test)

                Window:Open()
                Test:Runs("rconsoledestroy", Test.Target)
                Window:ExpectHidden(true, "rconsoledestroy")

                Test:Runs("rconsoleprint after rconsoledestroy", Print, `{Values.RandomName()}\n`)
            end,
        },
        {
            Name = "returns nothing",
            Level = "Strict",
            Expect = "the call gives no value back",
            Fix = "Return 0 from the C function. Do not push the BOOL of FreeConsole or ShowWindow",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Open()
                Test:Equal(Test:Runs("rconsoledestroy", Test.Target), nil, "the return value")
            end,
        },
    }),
}

return Definition
