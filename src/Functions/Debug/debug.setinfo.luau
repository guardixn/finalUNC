local Debug = require("@finalUNC/Support/Debug")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"debug.setinfo">

local Definition: Types.Definition = {
    Name = "debug.setinfo",
    Category = "Debug",
    Tier = "Extended",
    Aliases = { "setinfo" },
    Purpose = "Changes the debug facts of a Luau function, such as its name and its source",
    Signature = "debug.setinfo(Target: (...any) -> ...any, Info: {[string]: any}): ()",
    Cases = {
        {
            Name = "changes the name",
            Level = "Core",
            Expect = "debug.info gives the new random name",
            Fix = "Write a new TString to Proto.debugname and call luaC_objbarrier. A change that only debug.getinfo shows is not enough",
            Run = function(Test: Test)
                local Sample, Name: string = Debug.NewPair(Test), Values.RandomName()

                Test.Target(Sample, {
                    name = Name,
                })
                Test:Equal(debug.info(Sample, "n"), Name, "the name of the function")
            end,
        },
        {
            Name = "the game sees the new name",
            Level = "Core",
            Expect = "debug.info of a game script gives the new name too",
            Fix = "Write a new TString to Proto.debugname. Each debug.info of the game reads this field, so a changed debug.info of your own is not enough",
            Run = function(Test: Test)
                local Info, Name: string = Witness.Game(Test).debug.info, Values.RandomName()

                local function Sample(...: any): any
                    return ...
                end

                Test.Target(Sample, {
                    name = Name,
                })
                Test:Equal(Info(Sample, "n"), Name, "the name that debug.info of the game gives")
            end,
        },
        {
            Name = "changes the source",
            Level = "Core",
            Expect = 'after source = "@Folder/File.luau", debug.info gives Folder/File.luau, and an error message of the function starts with it',
            Fix = "Write the full text with its @ or = mark to Proto.source. Luau makes the short source from it, for debug.info and for each error message",
            Run = function(Test: Test)
                local Sample = Debug.Compile(Test, "return function(Value) return Value + 1 end")
                local Source: string = `{Values.RandomName()}/{Values.RandomName()}.luau`

                Test.Target(Sample, {
                    source = `@{Source}`,
                })
                Test:Equal(debug.info(Sample, "s"), Source, "the short source")

                local _, Problem: any = pcall(Sample)

                Test:Equal(
                    string.sub(tostring(Problem), 1, #Source + 1),
                    `{Source}:`,
                    "the start of an error message from the function"
                )
            end,
        },
        {
            Name = "keeps the fields that are not given",
            Level = "Core",
            Expect = "after a change of the name, the source, the line and the result of the function are the same as before",
            Fix = "Write only the fields that are in the table. Do not clear a field because its key is missing",
            Run = function(Test: Test)
                local Sample, Name: string = Debug.NewPair(Test), Values.RandomName()
                local OldSource, OldLine = debug.info(Sample, "sl")

                Test.Target(Sample, {
                    name = Name,
                })

                local Facts = table.pack(debug.info(Sample, "nsl"))

                Test:Same(Facts, table.pack(Name, OldSource, OldLine), "the name, source and line")
                Test:Equal((Sample()), 1, "the first result of the function")
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = 'debug.setinfo(math.abs, {name = "abs"}) raises an error',
            Fix = "Check isC first and raise an error. A C closure has no Proto to change",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs, {
                    name = "abs",
                })
            end,
        },
        {
            Name = "source wins over short_src",
            Level = "Strict",
            Expect = "if both fields are given, the function gets the value of source",
            Fix = "Write short_src only if source is not in the table. A Proto has one source field for both",
            Run = function(Test: Test)
                local Sample, Full: string = Debug.NewPair(Test), Values.RandomName()

                Test.Target(Sample, {
                    source = `@{Full}`,
                    short_src = Values.RandomName(),
                })
                Test:Equal(debug.info(Sample, "s"), Full, "the short source")
            end,
        },
        {
            Name = "short_src changes the source",
            Level = "Strict",
            Expect = "with short_src alone, the short source contains the new text",
            Fix = "A Proto has no short source field. Write the text to Proto.source, with the = mark so that Luau shows it unchanged",
            Run = function(Test: Test)
                local Sample, Short: string = Debug.NewPair(Test), Values.RandomName()

                Test.Target(Sample, {
                    short_src = Short,
                })

                local Found: number? = string.find(debug.info(Sample, "s"), Short, 1, true)

                Test:Differs(Found, nil, "the position of the new text in the short source")
            end,
        },
        {
            Name = "changes the line of the definition",
            Level = "Strict",
            Expect = 'after a new currentline, or linedefined in some executors, debug.info(Function, "l") gives this number',
            Fix = "Write the field currentline to Proto.linedefined. Leave the line table of the instructions unchanged",
            Run = function(Test: Test)
                local Sample, Line: number = Debug.NewPair(Test), Values.RandomNumber(1000, 9999)

                for _, v: string in { "currentline", "linedefined" } do
                    if debug.info(Sample, "l") ~= Line then
                        pcall(Test.Target, Sample, { [v] = Line })
                    end
                end

                Test:Equal(debug.info(Sample, "l"), Line, "the line of the definition")
            end,
        },
        {
            Name = "changes all closures of the function",
            Level = "Strict",
            Expect = "a second closure of the same source function has the new name too",
            Fix = "Write to the Proto that all closures share. Do not keep the new facts in a table with the closure as key",
            Run = function(Test: Test)
                local First, Second = Debug.NewPair(Test)
                local Name: string = Values.RandomName()

                Test.Target(First, {
                    name = Name,
                })
                Test:Equal(debug.info(Second, "n"), Name, "the name of the second closure")
            end,
        },
        {
            Name = "other functions keep the same name",
            Level = "Strict",
            Expect = "a different function with an equal name keeps its name",
            Fix = "Point debugname to a new TString. Do not write into the bytes of the old one, because Luau uses it for all equal strings",
            Run = function(Test: Test)
                local First = Debug.NewPair(Test)
                local Second = Debug.NewPair(Test)
                local Name: string = Values.RandomName(6)
                local Old = debug.info(Second, "n")

                Test.Target(First, {
                    name = Name,
                })
                Test:Equal(debug.info(First, "n"), Name, "the name of the changed function")
                Test:Equal(debug.info(Second, "n"), Old, "the name of the other function")
            end,
        },
        {
            Name = "bad field changes nothing",
            Level = "Strict",
            Expect = "a table as source raises an error, and the name in the same call does not change",
            Fix = "Check the types of all fields before you write the first one",
            Run = function(Test: Test)
                local Sample = Debug.NewPair(Test)
                local Old = debug.info(Sample, "n")

                Test:Rejects("a table as source", Test.Target, Sample, {
                    name = Values.RandomName(),
                    source = {},
                })
                Test:Equal(debug.info(Sample, "n"), Old, "the name of the function")
            end,
        },
    },
}

return Definition
