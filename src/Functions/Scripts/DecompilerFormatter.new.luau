local Env = require("@finalUNC/Shared/Env")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"DecompilerFormatter.new">

local Definition: Types.Definition = {
    Name = "DecompilerFormatter.new",
    Category = "Scripts",
    Tier = "Optional",
    Purpose = "Makes an object with the current format settings for decompile",
    Signature = "DecompilerFormatter.new(): DecompilerFormatter",
    Cases = {
        {
            Name = "has the documented fields",
            Level = "Core",
            Expect = "IndentWidth and ColumnLimit are numbers, AppendSemicolons and EmitParameterTypes are booleans",
            Fix = "Copy every format setting into the new object with its type. Numbers must not arrive as strings",
            Run = function(Test: Test)
                local Formatter = Test:Runs("DecompilerFormatter.new", Test.Target)

                Test:Differs(Formatter, nil, "the formatter object")
                Test:Type(Formatter.IndentWidth, "number", "IndentWidth")
                Test:Type(Formatter.ColumnLimit, "number", "ColumnLimit")
                Test:Type(Formatter.AppendSemicolons, "boolean", "AppendSemicolons")
                Test:Type(Formatter.EmitParameterTypes, "boolean", "EmitParameterTypes")
            end,
        },
        {
            Name = "keeps the values that you set",
            Level = "Core",
            Expect = "IndentWidth and AppendSemicolons give the values that were written to them",
            Fix = "Store each written field in the object. decompile reads the same storage later",
            Run = function(Test: Test)
                local Formatter = Test:Runs("DecompilerFormatter.new", Test.Target)

                Test:Differs(Formatter, nil, "the formatter object")

                local Width: number = Formatter.IndentWidth == 2 and 3 or 2
                local Value: boolean = not Formatter.AppendSemicolons

                Test:Runs("a write to IndentWidth", Env.NewIndex, Formatter, "IndentWidth", Width)
                Test:Runs("a write to AppendSemicolons", Env.NewIndex, Formatter, "AppendSemicolons", Value)
                Test:Equal(Formatter.IndentWidth, Width, "IndentWidth")
                Test:Equal(Formatter.AppendSemicolons, Value, "AppendSemicolons")
            end,
        },
        {
            Name = "makes separate objects",
            Level = "Strict",
            Expect = "a change to one object changes neither another object nor the settings for the next object",
            Fix = "Copy the settings in each call. Do not give a reference to the settings of the user",
            Run = function(Test: Test)
                local First = Test:Runs("the first DecompilerFormatter.new", Test.Target)
                local Second = Test:Runs("the second DecompilerFormatter.new", Test.Target)
                local Old: number = First.IndentWidth

                Test:Defer(function()
                    First.IndentWidth = Old
                end)
                Test:Runs("a write to IndentWidth", Env.NewIndex, First, "IndentWidth", Old + 1)
                Test:Equal(Second.IndentWidth, Old, "IndentWidth of the second object")
                Test:Equal(Test.Target().IndentWidth, Old, "IndentWidth of a third object")
            end,
        },
        {
            Name = "works as the Formatter of the options",
            Level = "Strict",
            Expect = "a DecompilerOptions object takes the formatter and gives its values back",
            Fix = "Accept a DecompilerFormatter in the field Formatter and copy its values, or keep a reference to it",
            Run = function(Test: Test)
                local Options = Test:Runs("DecompilerOptions.new", Test:Need("DecompilerOptions.new"))
                local Formatter = Test:Runs("DecompilerFormatter.new", Test.Target)
                local Width: number = Formatter.IndentWidth == 2 and 3 or 2

                Test:Runs("a write to IndentWidth", Env.NewIndex, Formatter, "IndentWidth", Width)
                Test:Runs("a write to Formatter", Env.NewIndex, Options, "Formatter", Formatter)
                Test:Equal(Options.Formatter.IndentWidth, Width, "Formatter.IndentWidth of the options")
            end,
        },
    },
}

return Definition
