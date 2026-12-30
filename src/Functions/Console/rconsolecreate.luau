local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsolecreate">

local NeedWindow = Console.NeedWindow(function(Window: Console.Window, Create: () -> ()): boolean
    Window:Close()

    return Window:GaveFocusBack() and pcall(Create) and Window:TookFocus()
end)

local Definition: Types.Definition = {
    Name = "rconsolecreate",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "consolecreate", "rconsoleshow", "consoleshow" },
    Purpose = "Opens the console window of the executor",
    Signature = "rconsolecreate(): ()",
    Lane = "Solo",
    Timeout = 20,
    Ordered = true,
    Cases = Proof.AfterEach(NeedWindow, {
        {
            Name = "you can see the window",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 160,
            Expect = "you see no console window before the call, and you see it after the call",
            Fix = "Call AllocConsole in the process that has a desktop. If a console exists, bring its window back with ShowWindow and SW_SHOW",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:NeedGone()
                Test:Runs("rconsolecreate", Test.Target)
                Window:SeesWindow(true, "rconsolecreate")

                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "opens the console window",
            Level = "Core",
            Expect = "rconsolehidden changes from true to false after the call",
            Fix = "Call AllocConsole, or ShowWindow with SW_SHOW if the process has a console already. AllocConsole gives 0 in that case, which is not an error",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Close()
                Test:Runs("rconsolecreate", Test.Target)
                Window:ExpectHidden(false, "rconsolecreate")
            end,
        },
        {
            Name = "opens again after rconsoledestroy",
            Level = "Core",
            Expect = "the console is visible after create, destroy and create",
            Fix = "Set your window state back in rconsoledestroy. A flag such as Created that stays true makes the second call do nothing",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Close()
                Test:Runs("the first rconsolecreate", Test.Target)
                Window:ExpectHidden(false, "the first rconsolecreate")
                Window:Close()
                Window:ExpectHidden(true, "rconsoledestroy")

                Test:Runs("the second rconsolecreate", Test.Target)
                Window:ExpectHidden(false, "the second rconsolecreate")
            end,
        },
        {
            Name = "two calls make one console",
            Level = "Strict",
            Expect = "a second call raises no error, and one rconsoledestroy closes the console",
            Fix = "Return early when the window is visible. Do not count the calls, because scripts call rconsoledestroy only once",
            Run = function(Test: Test)
                local Window = Console.New(Test)

                Window:Close()
                Test:Runs("the first rconsolecreate", Test.Target)
                Window:ExpectHidden(false, "the first rconsolecreate")
                Test:Runs("the second rconsolecreate", Test.Target)
                Window:StaysOpen("the second rconsolecreate")

                Window:Close()
                Window:ExpectHidden(true, "one rconsoledestroy")
            end,
        },
        {
            Name = "returns nothing",
            Level = "Strict",
            Expect = "the call gives no value back",
            Fix = "Return 0 from the C function. Do not push the BOOL of AllocConsole, because it is 0 when the console exists already",
            Run = function(Test: Test)
                Console.New(Test)
                Test:Equal(Test:Runs("rconsolecreate", Test.Target), nil, "the return value")
            end,
        },
    }),
}

return Definition
