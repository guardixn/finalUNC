local Debug: {[string]: any} = Import("Support/Debug")
local Values: {[string]: any} = Import("Core/Values")
local Witness: {[string]: any} = Import("Support/Witness")

return {
    Name = "debug.setname",
    Category = "Debug",
    Tier = "Extended",
    Aliases = {"setname", "set_name"},
    Purpose = "Changes the name of a Luau function",
    Signature = "debug.setname(Target: (...any) -> ...any, Name: string): ()",
    Cases = {
        {
            Name = "debug.info gives the new name",
            Level = "Core",
            Expect = "the function has the new random name, and it still returns the same value",
            Fix = "Write a new TString to Proto.debugname and call luaC_objbarrier",
            Run = function(Test: any)
                local Sample: any, Name: string = Debug.NewPair(Test), Values.RandomName()

                Test.Target(Sample, Name)
                Test:Equal(debug.info(Sample, "n"), Name, "the name of the function")
                Test:Equal((Sample()), 1, "the return value of the function")
            end
        },
        {
            Name = "the game sees the new name",
            Level = "Core",
            Expect = "debug.info of a game script gives the new name too",
            Fix = "Write a new TString to Proto.debugname. Each debug.info of the game reads this field, so a changed debug.info of your own is not enough",
            Run = function(Test: any)
                local Info: any, Name: string = Witness.Game(Test).debug.info, Values.RandomName()

                local function Sample(...: any): any
                    return ...
                end

                Test.Target(Sample, Name)
                Test:Equal(Info(Sample, "n"), Name, "the name that debug.info of the game gives")
            end
        },
        {
            Name = "C function is refused or keeps working",
            Level = "Strict",
            Expect = "debug.setname(math.abs, \"abs\") raises an error, or math.abs has the name abs and still gives 5 for -5",
            Fix = "Check isC first. A C closure has no Proto, so raise an error or write the name to c.debugname. A write through l.p damages other memory",
            Run = function(Test: any)
                local Success: boolean = pcall(Test.Target, math.abs, "abs")

                Test:Equal(debug.info(math.abs, "n"), "abs", "the name of math.abs after the call")
                Test:Equal(math.abs(-5), 5, "the result of math.abs(-5) after the call")

                if Success then
                    Test:Note("this executor can rename C functions. Most executors raise an error")
                end
            end
        },
        {
            Name = "traceback shows the new name",
            Level = "Strict",
            Expect = "debug.traceback inside the function contains the new name",
            Fix = "Change the Proto and not only the result of debug.info. The traceback reads debugname from the Proto",
            Run = function(Test: any)
                local Sample: any, Name: string = Debug.NewPair(Test), Values.RandomName()

                Test.Target(Sample, Name)

                local _, Trace: any = Sample()

                Test:True(string.find(Trace, Name, 1, true) ~= nil, "the traceback contains the new name")
            end
        },
        {
            Name = "changes all closures of the function",
            Level = "Strict",
            Expect = "a second closure of the same source function has the new name too",
            Fix = "Write to the Proto that all closures share. Do not keep the new name in a table with the closure as key",
            Run = function(Test: any)
                local First: any, Second: any = Debug.NewPair(Test)
                local Name: string = Values.RandomName()

                Test.Target(First, Name)
                Test:Equal(debug.info(Second, "n"), Name, "the name of the second closure")
            end
        },
        {
            Name = "other functions keep the same name",
            Level = "Strict",
            Expect = "a different function with an equal name keeps its name",
            Fix = "Point debugname to a new TString. Do not write into the bytes of the old one, because Luau uses it for all equal strings",
            Run = function(Test: any)
                local First: any = Debug.NewPair(Test)
                local Second: any = Debug.NewPair(Test)
                local Name: string = Values.RandomName(6)
                local Old: any = debug.info(Second, "n")

                Test.Target(First, Name)
                Test:Equal(debug.info(First, "n"), Name, "the name of the changed function")
                Test:Equal(debug.info(Second, "n"), Old, "the name of the other function")
            end
        },
        {
            Name = "value that is not a function raises an error",
            Level = "Strict",
            Expect = "a table as target raises an error",
            Fix = "Check argument 1 with luaL_checktype before you read the closure",
            Run = function(Test: any)
                Test:Rejects("a table as target", Test.Target, {}, "text")
            end
        }
    }
}