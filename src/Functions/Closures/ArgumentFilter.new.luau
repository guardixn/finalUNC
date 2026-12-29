local Filters = require("@finalUNC/Support/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"ArgumentFilter.new">

local Definition: Types.Definition = {
    Name = "ArgumentFilter.new",
    Category = "Closures",
    Tier = "Extended",
    Purpose = "Makes a call filter that matches when one argument is equal to a value",
    Signature = "ArgumentFilter.new(Index: number, Value: any): ArgumentFilter",
    Cases = {
        {
            Name = "matches the value",
            Level = "Core",
            Expect = 'a call with "a" goes to the hook, and a call with "b" goes to the original',
            Fix = "Compare the argument with the stored value by luaO_rawequalObj. Keep the value alive with lua_ref while the filter lives",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("ArgumentFilter.new", Test.Target, 1, "a"))

                Filters.Goes(Test, Route, "hook", "the string a", "a")
                Filters.Goes(Test, Route, "original", "the string b", "b")
            end,
        },
        {
            Name = "reads the argument at the index",
            Level = "Core",
            Expect = "with index 2, only the second argument counts",
            Fix = "Index 1 is the first argument, which is L->base in your C function. Read L->base + Index - 1",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("ArgumentFilter.new", Test.Target, 2, "a"))

                Filters.Goes(Test, Route, "hook", "the string a as argument 2", "b", "a")
                Filters.Goes(Test, Route, "original", "the string a as argument 1", "a", "b")
            end,
        },
        {
            Name = "ignores __eq",
            Level = "Strict",
            Expect = "the same table matches. A table that is only equal through __eq does not",
            Fix = "Do not use lua_equal, because it calls __eq. lua_rawequal compares tables by their address",
            Run = function(Test: Test)
                local Meta: { [string]: any } = {
                    __eq = function(): boolean
                        return true
                    end,
                }
                local Value: any, Other: any = setmetatable({}, Meta), setmetatable({}, Meta)
                local Route = Filters.Route(Test, Test:Runs("ArgumentFilter.new", Test.Target, 1, Value))

                Filters.Goes(Test, Route, "hook", "the table of the filter", Value)
                Filters.Goes(Test, Route, "original", "another table that __eq calls equal", Other)
            end,
        },
        {
            Name = "keeps types apart",
            Level = "Strict",
            Expect = '5 is not "5", and nil is not false',
            Fix = "Compare the type tags first. Do not convert the argument to a string and do not test it with lua_toboolean",
            Run = function(Test: Test)
                local Number = Filters.Route(Test, Test:Runs("ArgumentFilter.new", Test.Target, 1, 5))
                local Nothing = Filters.Route(Test, Test:Runs("ArgumentFilter.new", Test.Target, 1, nil))

                Filters.Goes(Test, Number, "hook", "the number 5", 5)
                Filters.Goes(Test, Number, "original", "the string 5", "5")
                Filters.Goes(Test, Nothing, "hook", "nil", nil)
                Filters.Goes(Test, Nothing, "original", "false", false)
            end,
        },
        {
            Name = "StripNull ignores what follows a zero byte",
            Level = "Strict",
            Expect = '"Kick\\0x" matches "Kick" only after StripNull = true',
            Fix = "The default is false: compare the full length of the TString. With StripNull, compare only the bytes before the first zero byte",
            Run = function(Test: Test)
                local Filter = Test:Runs("ArgumentFilter.new", Test.Target, 1, "Kick")
                local Route = Filters.Route(Test, Filter)

                Filters.Goes(Test, Route, "original", "a string with a zero byte, before StripNull", "Kick\0x")
                Filter.StripNull = true
                Filters.Goes(
                    Test,
                    Filters.Route(Test, Filter),
                    "hook",
                    "a string with a zero byte, with StripNull",
                    "Kick\0x"
                )
            end,
        },
        {
            Name = "shows its settings",
            Level = "Strict",
            Expect = "ArgumentIndex, Argument and StripNull give the values of the filter",
            Fix = "Answer these names in __index of the filter object",
            Run = function(Test: Test)
                local Filter = Test:Runs("ArgumentFilter.new", Test.Target, 2, "a")

                Test:Equal(Filter.ArgumentIndex, 2, "the property ArgumentIndex")
                Test:Equal(Filter.Argument, "a", "the property Argument")
                Test:Equal(Filter.StripNull, false, "the property StripNull")
            end,
        },
        {
            Name = "refuses the index 0",
            Level = "Strict",
            Expect = "an index below 1 raises an error",
            Fix = "Check that the index is a whole number above 0 when you make the filter. Index 0 would read the function slot",
            Run = function(Test: Test)
                Test:Rejects("ArgumentFilter.new with the index 0", Test.Target, 0, "a")
            end,
        },
    },
}

return Definition
