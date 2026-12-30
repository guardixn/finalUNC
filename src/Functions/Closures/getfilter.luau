local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Filters = require("@finalUNC/Support/Closures/Filters")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getfilter">
type Function = ExecutorTypes.Function

local function Join(Test: Test, Original: Function, Hook: Function): Function
    local Filter = Filters.Make(Test, "ArgumentFilter.new", 1, "a")

    return Test:Type(
        Test:Runs("getfilter", Test.Target, Filter, Original, Hook),
        "function",
        "the return value of getfilter"
    )
end

local Definition: Types.Definition = {
    Name = "getfilter",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a function that sends each call to one of two functions, as a call filter decides",
    Signature = "getfilter(Filter: Filter, Original: (...any) -> ...any, Hook: (...any) -> ...any): (...any) -> ...any",
    Cases = {
        {
            Name = "sends each call to the right function",
            Level = "Core",
            Expect = "a call that the filter matches runs the third argument, and each other call runs the second",
            Fix = "Make a C closure that evaluates the filter with the live arguments and then calls one of the two functions. The order is filter, original, hook",
            Run = function(Test: Test)
                local Route = Join(Test, Closures.Echo("original"), Closures.Echo("hook"))

                Closures.Gives(Test, "the results of a call that matches", table.pack("hook", "a"), Route, "a")
                Closures.Gives(
                    Test,
                    "the results of a call that does not match",
                    table.pack("original", "b"),
                    Route,
                    "b"
                )
                Closures.Gives(Test, "the results of a call without arguments", table.pack("original"), Route)
            end,
        },
        {
            Name = "keeps the number of values",
            Level = "Core",
            Expect = "nil in the middle and at the end stays, for the arguments and for the results, on both sides",
            Fix = "Forward lua_gettop(L) arguments and return LUA_MULTRET results. A count that stops at nil loses values",
            Run = function(Test: Test)
                local Route = Join(Test, Closures.Echo("original"), Closures.Echo("hook"))

                Closures.Gives(
                    Test,
                    "the results of the hook",
                    table.pack("hook", "a", nil, 3, nil),
                    Route,
                    "a",
                    nil,
                    3,
                    nil
                )
                Closures.Gives(
                    Test,
                    "the results of the original",
                    table.pack("original", nil, 2, nil),
                    Route,
                    nil,
                    2,
                    nil
                )
            end,
        },
        {
            Name = "both functions can wait",
            Level = "Strict",
            Expect = "task.wait works in the hook and in the original, and the results arrive after the wait",
            Fix = "Give the C closure a continuation that returns the results of the finished call. Without it, a yield raises an error",
            Run = function(Test: Test)
                local function Slow(Label: string): Function
                    return function(...: any): ...any
                        task.wait()

                        return Label, ...
                    end
                end

                local Route = Join(Test, Slow("original"), Slow("hook"))

                Closures.Gives(Test, "the results of a hook that waits", table.pack("hook", "a"), Route, "a")
                Closures.Gives(Test, "the results of an original that waits", table.pack("original", "b"), Route, "b")
            end,
        },
        {
            Name = "errors arrive unchanged",
            Level = "Strict",
            Expect = "a table that one of the functions raises arrives as the same table",
            Fix = "Do not catch the error. If you must, raise the same value again with lua_error and do not turn it into a string",
            Run = function(Test: Test)
                local Object: { unknown } = {}

                local function Raise(): never
                    error(Object)
                end

                local Route = Join(Test, Raise, Raise)

                Test:Equal(
                    Test:Rejects("a call of the hook that raises a table", Route, "a"),
                    Object,
                    "the error of the hook"
                )
                Test:Equal(
                    Test:Rejects("a call of the original that raises a table", Route, "b"),
                    Object,
                    "the error of the original"
                )
            end,
        },
        {
            Name = "keeps its functions alive",
            Level = "Strict",
            Expect = "after a garbage collection, the route still runs both functions, although the script holds only the route",
            Fix = "Hold the filter and both functions in upvalues of the C closure or in registry references. The collector does not see a raw pointer",
            Run = function(Test: Test)
                local Routes: { Function } = {}

                for _ = 1, 100 do
                    table.insert(Routes, Join(Test, Closures.Echo("original"), Closures.Echo("hook")))
                end

                Memory.Collect(Test)

                for _, v: Function in Routes do
                    Closures.Gives(Test, "the results of the hook after a collection", table.pack("hook", "a"), v, "a")
                    Closures.Gives(
                        Test,
                        "the results of the original after a collection",
                        table.pack("original", "b"),
                        v,
                        "b"
                    )
                end
            end,
        },
        {
            Name = "gives a function of the executor",
            Level = "Strict",
            Expect = "isexecutorclosure gives true for the result",
            Fix = "Register the C closure as your own function, as newcclosure does with its wrapper",
            Run = function(Test: Test)
                local IsOwn = Test:Need("isexecutorclosure")

                Test:True(
                    IsOwn(Join(Test, Closures.Echo("original"), Closures.Echo("hook"))),
                    "the result of isexecutorclosure"
                )
            end,
        },
        {
            Name = "refuses bad arguments",
            Level = "Strict",
            Expect = "a table as the filter and a missing hook raise an error",
            Fix = "Check all three arguments before you make the function. A mistake that shows only in the first call is hard to find",
            Run = function(Test: Test)
                local Filter = Filters.Make(Test, "ArgumentFilter.new", 1, "a")
                local Action = Closures.Echo("value")

                Test:Rejects("getfilter with a table as the filter", Test.Target, {}, Action, Action)
                Test:Rejects("getfilter without a hook", Test.Target, Filter, Action)
            end,
        },
    },
}

return Definition
