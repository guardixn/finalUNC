local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"TypeFilter.new">

local Definition: Types.Definition = {
    Name = "TypeFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches when one argument has a given type",
    Signature = "TypeFilter.new(Index: number, Type: string): TypeFilter",
    Cases = {
        {
            Name = "matches the type",
            Level = "Core",
            Expect = 'with "string", a string goes to the hook, and a number goes to the original',
            Fix = "Compare the type name of the argument with the stored name. Read the type of the value and do not convert it: lua_isstring is also true for numbers",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("TypeFilter.new", Test.Target, 1, "string"))

                Filters.Goes(Test, Route, "hook", "a string", "x")
                Filters.Goes(Test, Route, "original", "a number", 1)
            end,
        },
        {
            Name = "reads the argument at the index",
            Level = "Core",
            Expect = "with index 2, only the second argument counts",
            Fix = "Index 1 is the first argument, which is L->base in your C function. Read L->base + Index - 1",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("TypeFilter.new", Test.Target, 2, "number"))

                Filters.Goes(Test, Route, "hook", "a number as argument 2", "x", 1)
                Filters.Goes(Test, Route, "original", "a number as argument 1", 1, "x")
            end,
        },
        {
            Name = "knows the basic types",
            Level = "Strict",
            Expect = "boolean, function, number, string, table and nil each match only their own type",
            Fix = "Take the name from the VM: lua_typename(L, lua_type(L, Index)) is type, and luaL_typename(L, Index) is typeof. Then you need no list of your own",
            Run = function(Test: Test)
                local Values: { [string]: unknown } = {
                    boolean = false,
                    ["function"] = print,
                    number = 0,
                    string = "",
                    table = {},
                }

                for Kind: string, Value: unknown in Values do
                    local Route = Filters.Route(Test, Test:Runs("TypeFilter.new", Test.Target, 1, Kind))

                    Filters.Goes(Test, Route, "hook", `a {Kind} for the type {Kind}`, Value)
                    Filters.Goes(Test, Route, "original", `nil for the type {Kind}`, nil)
                end

                local Nothing = Filters.Route(Test, Test:Runs("TypeFilter.new", Test.Target, 1, "nil"))

                Filters.Goes(Test, Nothing, "hook", "nil for the type nil", nil)
                Filters.Goes(Test, Nothing, "original", "false for the type nil", false)
            end,
        },
        {
            Name = "does not match a missing argument",
            Level = "Strict",
            Expect = 'a call without arguments goes to the original when the type is "string"',
            Fix = "Compare the index with lua_gettop before you read the slot. A slot above the top holds a value of an earlier call",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("TypeFilter.new", Test.Target, 1, "string"))

                Filters.Goes(Test, Route, "original", "no arguments")
            end,
        },
        {
            Name = "shows its settings",
            Level = "Strict",
            Expect = "ArgumentIndex and ArgumentType give the values of the filter",
            Fix = "Answer these names in __index of the filter object",
            Run = function(Test: Test)
                local Filter = Test:Runs("TypeFilter.new", Test.Target, 2, "string")

                Test:Equal(Filter.ArgumentIndex, 2, "the property ArgumentIndex")
                Test:Equal(Filter.ArgumentType, "string", "the property ArgumentType")
            end,
        },
        {
            Name = "refuses bad settings",
            Level = "Strict",
            Expect = "the index 0 and a table as the type raise an error",
            Fix = "Check both arguments when you make the filter, not when a call arrives",
            Run = function(Test: Test)
                Test:Rejects("TypeFilter.new with the index 0", Test.Target, 0, "string")
                Test:Rejects("TypeFilter.new with a table as the type", Test.Target, 1, {})
            end,
        },
    },
}

return Definition
