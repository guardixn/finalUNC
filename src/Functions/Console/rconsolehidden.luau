local Console = require("@finalUNC/Support/Screen/Console")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsolehidden">

local NeedWindow = Console.NeedWindow(function(Window: Console.Window, IsHidden: () -> boolean): boolean
    Window:Open()

    if not Window:TookFocus() or IsHidden() ~= false then
        return false
    end

    Window:Close()

    return Window:GaveFocusBack() and IsHidden() == true
end)

local Definition: Types.Definition = {
    Name = "rconsolehidden",
    Category = "Console",
    Tier = "Extra",
    Aliases = { "consolehidden" },
    Purpose = "Tells whether the console window is hidden or closed",
    Signature = "rconsolehidden(): boolean",
    Lane = "Solo",
    Timeout = 20,
    Ordered = true,
    Cases = Proof.AfterEach(NeedWindow, {
        {
            Name = "false while the console is open",
            Level = "Core",
            Expect = "the result is false after rconsolecreate",
            Fix = "Return the opposite of IsWindowVisible(GetConsoleWindow()) as a boolean. Do not return a flag that only rconsolehide changes",
            Run = function(Test: Test)
                Test:Need("rconsolecreate")
                Console.New(Test):Open()

                Test:False(Test:Runs("rconsolehidden", Test.Target), "rconsolehidden after rconsolecreate")
            end,
        },
        {
            Name = "true after the console closes",
            Level = "Core",
            Expect = "the result is true after rconsoledestroy",
            Fix = "Treat a closed console like a hidden one. GetConsoleWindow gives NULL when there is no console, and then the answer is true",
            Run = function(Test: Test)
                Console.NeedClose(Test)

                local Window = Console.New(Test)

                Window:Open()
                Window:Close()

                Test:True(Test:Runs("rconsolehidden", Test.Target), "rconsolehidden after rconsoledestroy")
            end,
        },
        {
            Name = "a read does not change the window",
            Level = "Strict",
            Expect = "three reads in three frames give the same result",
            Fix = "Only read the state. A version that shares code with rconsoletoggle changes the window with each call",
            Run = function(Test: Test)
                Test:Need("rconsolecreate")
                Console.New(Test):Open()

                for Turn: number = 1, 3 do
                    Test:False(Test.Target(), `rconsolehidden in read number {Turn}`)
                    task.wait()
                end
            end,
        },
    }),
}

return Definition
