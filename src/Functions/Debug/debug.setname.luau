local Debug = require("@finalUNC/Support/Closures/Debug")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"debug.setname">

local Definition: Types.Definition = {
    Name = "debug.setname",
    Category = "Debug",
    Tier = "Optional",
    Aliases = { "setname", "set_name" },
    Purpose = "Changes the name of a Luau function",
    Signature = "debug.setname(Target: (...any) -> ...any, Name: string): ()",
    Cases = {
        {
            Name = "debug.info gives the new name",
            Level = "Core",
            Expect = "the function has the new random name, and it still returns the same value",
            Fix = "Write a new TString to Proto.debugname and call luaC_objbarrier",
            Run = function(Test: Test)
                local Sample, Name: string = Debug.NewSample(1), Values.RandomName()

                Test.Target(Sample, Name)
                Test:Equal(debug.info(Sample, "n"), Name, "the name of the function")
                Test:Equal((Sample()), 1, "the return value of the function")
            end,
        },
        {
            Name = "the game sees the new name",
            Level = "Core",
            Expect = "debug.info of a game script gives the new name too",
            Fix = "Write a new TString to Proto.debugname. Each debug.info of the game reads this field, so a changed debug.info of your own is not enough",
            Run = function(Test: Test)
                local Sample, Name: string = Debug.NewSample(1), Values.RandomName()

                Test.Target(Sample, Name)
                Test:Equal(
                    Witness.Game(Test).debug.info(Sample, "n"),
                    Name,
                    "the name that debug.info of the game gives"
                )
            end,
        },
        {
            Name = "traceback shows the new name",
            Level = "Core",
            Expect = "debug.traceback of a game script contains the new name when the function calls it",
            Fix = "Change the Proto and not only the result of debug.info. The traceback reads debugname from the Proto",
            Run = function(Test: Test)
                local Sample, Name: string = Debug.NewSample(1), Values.RandomName()
                local ReadStack = Witness.Game(Test).debug.traceback

                Test.Target(Sample, Name)

                local _, Trace = Sample(ReadStack)

                Test:True(string.find(Trace, Name, 1, true) ~= nil, "the traceback contains the new name")
            end,
        },
        {
            Name = "C function is refused or keeps working",
            Level = "Strict",
            Expect = 'debug.setname(math.abs, "abs") raises an error, or math.abs has the name abs and still gives 5 for -5',
            Fix = "Check isC first. A C closure has no Proto, so raise an error or write the name to c.debugname. A write through l.p damages other memory",
            Run = function(Test: Test)
                local Success: boolean = pcall(Test.Target, math.abs, "abs")

                Test:Equal(debug.info(math.abs, "n"), "abs", "the name of math.abs after the call")
                Test:Equal(math.abs(-5), 5, "the result of math.abs(-5) after the call")

                if Success then
                    Test:Note("this executor can rename C functions. Most executors raise an error")
                end
            end,
        },
        {
            Name = "changes all closures of the function",
            Level = "Strict",
            Expect = "a second closure of the same source function has the new name too",
            Fix = "Write to the Proto that all closures share. Do not keep the new name in a table with the closure as key",
            Run = function(Test: Test)
                local First, Second, Name: string = Debug.NewSample(1), Debug.NewSample(2), Values.RandomName()

                Test.Target(First, Name)
                Test:Equal(debug.info(Second, "n"), Name, "the name of the second closure")
            end,
        },
        {
            Name = "other functions keep the same name",
            Level = "Strict",
            Expect = "of two functions with an equal name, only the one that gets a new name changes",
            Fix = "Point debugname to a new TString. Do not write into the bytes of the old one, because Luau uses it for all equal strings",
            Run = function(Test: Test)
                local First, Second = Debug.NewSample(1), Debug.NewTwin(2)
                local Old: string, New: string = Values.RandomName(), Values.RandomName()

                Test.Target(First, Old)
                Test.Target(Second, Old)
                Test.Target(First, New)
                Test:Equal(debug.info(First, "n"), New, "the name of the changed function")
                Test:Equal(debug.info(Second, "n"), Old, "the name of the other function")
            end,
        },
        {
            Name = "value that is not a function raises an error",
            Level = "Strict",
            Expect = "a table as target raises an error",
            Fix = "Check argument 1 with luaL_checktype before you read the closure",
            Run = function(Test: Test)
                Test:Rejects("a table as target", Test.Target, {}, "text")
            end,
        },
    },
}

return Definition
