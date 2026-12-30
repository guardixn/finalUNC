local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"DecompilerOptions.new">

local Switches: { string } = {
    "SmartVariableRenamer",
    "FunctionDeclarations",
    "ConstantFolding",
    "ConditionSimplifier",
    "Inliner",
    "RecoverInlinedCalls",
    "TypeInference",
    "StringInterpolation",
    "KnownConstants",
}

local function CountSemicolons(Test: Test, Options: ExecutorTypes.DecompilerOptions, Value: boolean): number
    local Decompile = Test:Need("decompile")

    Env.NewIndex(Options.Formatter, "AppendSemicolons", Value)

    local Success: boolean, Text: any = pcall(Decompile, Scripts.Fresh(Test), Options)

    if not Success or type(Text) ~= "string" then
        Test:Skip("decompile does not work with these options, see the result of decompile")
    end

    return select(2, string.gsub(Text, ";", ""))
end

local Definition: Types.Definition = {
    Name = "DecompilerOptions.new",
    Category = "Scripts",
    Tier = "Optional",
    Timeout = 60,
    Purpose = "Makes an object with the current settings for decompile",
    Signature = "DecompilerOptions.new(): DecompilerOptions",
    Cases = {
        {
            Name = "has the documented fields",
            Level = "Core",
            Expect = "each switch is a boolean, and Formatter has a number in IndentWidth",
            Fix = "Copy every switch of the current settings into the new object, and make a DecompilerFormatter for the field Formatter",
            Run = function(Test: Test)
                local Options = Test:Runs("DecompilerOptions.new", Test.Target)

                Test:Differs(Options, nil, "the options object")

                for _, v: string in Switches do
                    Test:Type(Env.Read(Options, v), "boolean", v)
                end

                Test:Differs(Options.Formatter, nil, "Formatter")
                Test:Type(Options.Formatter.IndentWidth, "number", "Formatter.IndentWidth")
            end,
        },
        {
            Name = "keeps the values that you set",
            Level = "Core",
            Expect = "each switch gives the opposite value after you write the opposite value",
            Fix = "Store each written switch under its own name in the object. A write must not go to another switch",
            Run = function(Test: Test)
                local Options = Test:Runs("DecompilerOptions.new", Test.Target)

                Test:Differs(Options, nil, "the options object")

                for _, v: string in Switches do
                    local Value: boolean = not Env.Read(Options, v)

                    Test:Runs(`a write to {v}`, Env.NewIndex, Options, v, Value)
                    Test:Equal(Env.Read(Options, v), Value, v)
                end
            end,
        },
        {
            Name = "makes separate objects",
            Level = "Strict",
            Expect = "a change to one object changes neither another object nor the settings for the next object",
            Fix = "Copy the settings in each call, with a new Formatter too. Do not give a reference to the settings of the user",
            Run = function(Test: Test)
                local First = Test:Runs("the first DecompilerOptions.new", Test.Target)
                local Second = Test:Runs("the second DecompilerOptions.new", Test.Target)
                local Old: boolean, Width: number = First.Inliner, First.Formatter.IndentWidth

                Test:Defer(function(): ()
                    First.Inliner, First.Formatter.IndentWidth = Old, Width
                end)
                Test:Runs("a write to Inliner", Env.NewIndex, First, "Inliner", not Old)
                Test:Runs("a write to IndentWidth", Env.NewIndex, First.Formatter, "IndentWidth", Width + 1)
                Test:Equal(Second.Inliner, Old, "Inliner of the second object")
                Test:Equal(Second.Formatter.IndentWidth, Width, "Formatter.IndentWidth of the second object")
                Test:Equal(Test.Target().Inliner, Old, "Inliner of a third object")
            end,
        },
        {
            Name = "decompile uses the options",
            Level = "Strict",
            Expect = "the text has more semicolons when Formatter.AppendSemicolons is true",
            Fix = "Read the options object in argument 2 of decompile. Do not use only the settings of the user",
            Run = function(Test: Test)
                local Options = Test:Runs("DecompilerOptions.new", Test.Target)
                local With: number = CountSemicolons(Test, Options, true)
                local Without: number = CountSemicolons(Test, Options, false)

                Test:True(With > Without, `more semicolons with the option ({With}) than without it ({Without})`)
            end,
        },
    },
}

return Definition
