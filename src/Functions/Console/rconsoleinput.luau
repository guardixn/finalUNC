local Console = require("@finalUNC/Support/Screen/Console")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleinput">

local Definition: Types.Definition = {
    Name = "rconsoleinput",
    Category = "Console",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "consoleinput", "rconsoleinputasync" },
    Purpose = "Waits until the user types a line in the console window, and returns the line",
    Signature = "rconsoleinput(): string",
    Lane = "Solo",
    OptIn = "Prompt",
    Cases = {
        {
            Name = "waits for a line",
            Level = "Core",
            Expect = "the calling thread still waits half a second after the call, and the game continues",
            Fix = "Return lua_yield from the C function, read the line with ReadConsoleW on a worker thread, and resume the thread of the script when the line is complete",
            Run = function(Test: Test)
                Console.New(Test):Prepare()

                local Call: Console.Call, Frames: number = Console.StartCall(Test), 0

                Test:Until(function()
                    Frames += 1

                    return Call.IsDone
                end, 0.5)

                Test:False(Call.IsDone, "the end of the call after half a second")
                Test:True(Frames >= 5, "at least 5 frames while rconsoleinput waits")
            end,
        },
    },
}

return Definition
