local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"newcclosure">
type Function = ExecutorTypes.Function

local MostLevels: number = 6

local function Wrap(Test: Test, Body: Function): Function
    return Test:Type(
        Test:Runs("newcclosure with a Luau function", Test.Target, Body),
        "function",
        "the return value of newcclosure"
    )
end

local Definition: Types.Definition = {
    Name = "newcclosure",
    Category = "Closures",
    Tier = "Standard",
    Purpose = "Wraps a Luau function in a C closure that behaves the same",
    Signature = "newcclosure<A..., R...>(Target: (A...) -> R..., Name: string?): (A...) -> R...",
    Cases = {
        {
            Name = "returns a C function",
            Level = "Core",
            Expect = "debug.info of a game script gives the source [C] for the wrapper, and a yield in the same wrapper stops the coroutine of the caller",
            Fix = "Create a native closure with lua_pushcclosurek. A Luau wrapper, or a list that only makes iscclosure lie, does not change isC. A function from coroutine.wrap is native, but it cannot pass on a yield",
            Run = function(Test: Test)
                local Waiter = Closures.NewWaiter()
                local Wrapped = Wrap(Test, Waiter)

                Test:Differs(Wrapped, Waiter, "the wrapper")
                Test:Equal(debug.info(Wrapped, "s"), "[C]", "the source of the wrapper")
                Closures.WaitsOnce(Test, Wrapped)
                Test:True(
                    Witness.IsNative(Witness.Game(Test), Wrapped),
                    "whether the wrapper is a C function for a game script"
                )
            end,
        },
        {
            Name = "passes all values",
            Level = "Core",
            Expect = "each argument and each result goes through, with nil in the middle and at the end, and also with no values",
            Fix = "Call the function with lua_gettop(L) - 1 arguments and LUA_MULTRET, then return the new stack size. A count that stops at nil loses values",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(...: any): ...any
                    return ...
                end)

                Closures.Gives(Test, "the results for (nil, 2, nil)", table.pack(nil, 2, nil), Wrapped, nil, 2, nil)
                Closures.Gives(Test, "the results without arguments", table.pack(), Wrapped)
            end,
        },
        {
            Name = "works for each call",
            Level = "Core",
            Expect = "the wrapped function runs on each of three calls: 1, 2, 3",
            Fix = "Do not return coroutine.wrap(Target). It works once, and the second call raises the error for a dead coroutine",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, (Closures.NewCounter()))

                for Index = 1, 3 do
                    Closures.Gives(Test, `the result of call {Index}`, table.pack(Index), Wrapped)
                end
            end,
        },
        {
            Name = "each wrapper runs its own function",
            Level = "Core",
            Expect = "three wrappers give the results of their own functions, in any order",
            Fix = "Find the wrapped function through the Closure of the running frame. One global slot for the wrapped function makes each wrapper run the newest function",
            Run = function(Test: Test)
                local Labels: { string } = { "first", "second", "third" }
                local Wrappers: { Function } = {}

                for Index: number, v: string in Labels do
                    Wrappers[Index] = Wrap(Test, Closures.Echo(v))
                end

                for Index: number, v: Function in Wrappers do
                    Closures.Gives(
                        Test,
                        `the results of the {Labels[Index]} wrapper`,
                        table.pack(Labels[Index], 5),
                        v,
                        5
                    )
                end
            end,
        },
        {
            Name = "coroutine.yield works inside",
            Level = "Core",
            Expect = "a yield in the wrapped function stops the coroutine of the caller, and the resume values reach the function",
            Fix = "Give the C closure a continuation that returns its results, and return -1 when lua_call comes back with a yield, as luaL_callyieldable does. Without a continuation the yield raises an error. With a new coroutine for each call the yield ends the call too early",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(First: number): (number, nil)
                    local Second: any = coroutine.yield(First + 1)

                    return Second * 2, nil
                end)

                local Thread: thread = coroutine.create(function(...: any): ...any
                    return Wrapped(...)
                end)

                Test:Same(table.pack(coroutine.resume(Thread, 1)), table.pack(true, 2), "the values of the yield")
                Test:Equal(coroutine.status(Thread), "suspended", "the state of the thread after the yield")
                Test:Same(
                    table.pack(coroutine.resume(Thread, 10)),
                    table.pack(true, 20, nil),
                    "the results after the resume"
                )
            end,
        },
        {
            Name = "task.wait works inside",
            Level = "Core",
            Expect = "a wrapped function that waits returns its results after the wait",
            Fix = "Let the scheduler resume the thread that called the wrapper. The continuation of the C closure then returns the results",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(Value: unknown): (unknown, string)
                    task.wait()

                    return Value, "after"
                end)

                Closures.Gives(Test, "the results after task.wait", table.pack(5, "after"), Wrapped, 5)
            end,
        },
        {
            Name = "runs on the thread of the caller",
            Level = "Strict",
            Expect = "coroutine.running() is the same inside and outside of the wrapper, and the wrapper is on the call stack of the function",
            Fix = "Call the function on the same lua_State. A wrapper with its own coroutine changes the thread, its identity and its call stack",
            Run = function(Test: Test)
                local Game, Callers: { [number]: unknown } = Witness.Game(Test), {}
                local Wrapped = Wrap(Test, function(): thread
                    for Level = 2, MostLevels do
                        Callers[Level] = Game.debug.info(Level, "f")
                    end

                    return Game.coroutine.running()
                end)

                Closures.Gives(
                    Test,
                    "the running thread inside the wrapper",
                    table.pack(Game.coroutine.running()),
                    Wrapped
                )
                Test:Contains(Callers, Wrapped, "the functions on the call stack inside the wrapper")
            end,
        },
        {
            Name = "an error has no Luau position",
            Level = "Strict",
            Expect = 'error("boom") in the wrapped function gives a message with "boom" and without a line number, when pcall calls the wrapper',
            Fix = 'A C function has no current line, so its errors have no position. Catch the error in the handler, remove the "source:line: " part that the wrapped function added, and raise it again',
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(): never
                    error("boom")
                end)
                local Text = Test:Rejects("the wrapper of a function that calls error", Wrapped)

                Test:Type(Text, "string", "the error")
                Test:True(string.find(Text, "boom", 1, true) ~= nil, "whether the error still contains its text")
                Test:Equal(string.match(Text, ":%d+:"), nil, "the line number in the error text")
            end,
        },
        {
            Name = "error values stay the same",
            Level = "Strict",
            Expect = "a table arrives as the same table, before and after a yield, and a string of 5000 bytes with a zero byte arrives in full",
            Fix = 'Raise the original value again with lua_error. luaL_error with "%s" turns tables into strings and stops at the first zero byte. In the continuation, check the status argument, because an error after a yield arrives there',
            Run = function(Test: Test)
                local Object: { unknown } = {}
                local Text: string = `{string.rep("a", 2500)}\0{string.rep("b", 2499)}`
                local Raise = Wrap(Test, function(Problem: unknown): never
                    error(Problem, 0)
                end)

                Test:Equal(Test:Rejects("a wrapper that raises a table", Raise, Object), Object, "the table error")
                Test:Equal(Test:Rejects("a wrapper that raises a long string", Raise, Text), Text, "the string error")
                Test:Equal(
                    Test:Rejects(
                        "a wrapper that raises a table after task.wait",
                        Wrap(Test, function(): never
                            task.wait()
                            error(Object)
                        end)
                    ),
                    Object,
                    "the table error after a yield"
                )
            end,
        },
        {
            Name = "can call itself",
            Level = "Strict",
            Expect = "a factorial that goes through the wrapper 20 times gives 20!",
            Fix = "Find the wrapped function through the closure of the running frame, L->ci->func. A global slot for the current function is wrong after the first inner call",
            Run = function(Test: Test)
                local Factorial: any, Want: number = nil, 1

                for Number = 1, 20 do
                    Want *= Number
                end

                Factorial = Wrap(Test, function(Number: number): number
                    if Number == 0 then
                        return 1
                    end

                    return Number * Factorial(Number - 1)
                end)
                Closures.Gives(Test, "the factorial of 20", table.pack(Want), Factorial, 20)
            end,
        },
        {
            Name = "two threads can wait inside",
            Level = "Strict",
            Expect = "each thread gets its own values back, also when the second thread ends first",
            Fix = "Keep all data of a call on the stack of its lua_State. Do not store the current call in a global or in the wrapper entry",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(Value: unknown): ...any
                    return Value, (coroutine.yield())
                end)

                local First: thread = coroutine.create(function(): ...any
                    return Wrapped("a")
                end)

                local Second: thread = coroutine.create(function(): ...any
                    return Wrapped("b")
                end)

                coroutine.resume(First)
                coroutine.resume(Second)
                Test:Same(
                    table.pack(coroutine.resume(Second, 2)),
                    table.pack(true, "b", 2),
                    "the results of the second thread"
                )
                Test:Same(
                    table.pack(coroutine.resume(First, 1)),
                    table.pack(true, "a", 1),
                    "the results of the first thread"
                )
            end,
        },
        {
            Name = "the wrapped function stays alive",
            Level = "Core",
            Expect = "after a garbage collection, 200 wrappers still return the values of their own functions",
            Fix = "Hold the wrapped function in a registry reference, and free it only when the collector frees the wrapper. A weak table or a raw pointer lets the function die",
            Run = function(Test: Test)
                Closures.KeepsFunctions(Test, Wrap)
            end,
        },
        {
            Name = "works as a callback of table.sort",
            Level = "Strict",
            Expect = "table.sort accepts a wrapped comparator, and a comparator that yields gives a normal error",
            Fix = "Use lua_call and let lua_yield refuse the yield. If the wrapper hides the C-call boundary, the VM leaves table.sort in the middle and its state is damaged",
            Run = function(Test: Test)
                local List: { number } = { 3, 1, 2 }
                local Compare = Wrap(Test, function(A: number, B: number): boolean
                    return A < B
                end)
                local CompareLater = Wrap(Test, function(A: number, B: number): boolean
                    coroutine.yield()

                    return A < B
                end)

                Test:Runs("table.sort with a wrapped comparator", table.sort, List, Compare)
                Test:Same(List, { 1, 2, 3 }, "the sorted list")
                Test:Rejects("table.sort with a comparator that yields", table.sort, { 3, 1, 2 }, CompareLater)
            end,
        },
        {
            Name = "stops when the thread is cancelled",
            Level = "Strict",
            Expect = "after task.cancel, a wrapped function that waits never goes on",
            Fix = "Let the wrapped function run on the thread of the caller. If it waits on a thread of its own, task.cancel closes only the outer thread, and the function goes on later",
            Run = function(Test: Test)
                local Began: boolean, WentOn: boolean = false, false
                local Thread: thread = task.spawn(Wrap(Test, function(): ()
                    Began = true
                    task.wait()
                    WentOn = true
                end))

                Test:True(Began, "the function starts")
                task.cancel(Thread)
                task.wait(0.1)
                Test:False(WentOn, "the function goes on after task.cancel")
            end,
        },
        {
            Name = "works as a metamethod and as a listener",
            Level = "Strict",
            Expect = "a wrapped function answers as __index of a table, and it gets the value of a BindableEvent",
            Fix = "Do not read the caller to find the wrapped function. The VM and the engine call the wrapper too, and then there is no Luau function below it",
            Run = function(Test: Test)
                local Word: string, Heard: unknown = Test:Random(), nil
                local Event = Test:Make("BindableEvent")
                local Object: any = setmetatable({}, {
                    __index = Wrap(Test, function(_: unknown, Key: unknown): string
                        return `{tostring(Key)} {Word}`
                    end),
                })

                Test:Connect(
                    Event.Event,
                    Wrap(Test, function(Value: unknown): ()
                        Heard = Value
                    end)
                )
                Event:Fire(Word)
                Test:Until(function(): boolean
                    return Heard ~= nil
                end)
                Test:Equal(Object.Name, `Name {Word}`, "the result of the wrapper as __index")
                Test:Equal(Heard, Word, "the value that the wrapper got from the event")
            end,
        },
        {
            Name = "works deep inside other coroutines",
            Level = "Strict",
            Expect = "a wrapper gives its results inside 100 coroutines that wait for each other",
            Fix = "Use lua_call on the thread of the caller. A new coroutine or a nested lua_pcall for each wrapper uses up the limit of nested C calls (LUAI_MAXCCALLS, 200)",
            Run = function(Test: Test)
                local Action: () -> ...any = Wrap(Test, function(): (string, nil, number)
                    return "deep", nil, 3
                end)

                for _ = 1, 100 do
                    local Inner: () -> ...any = Action

                    Action = function(): ...any
                        return coroutine.wrap(Inner)()
                    end
                end

                Test:Same(
                    table.pack(Test:Runs("the wrapper inside 100 coroutines", Action)),
                    table.pack("deep", nil, 3),
                    "the results of the wrapper"
                )
            end,
        },
        {
            Name = "shows no upvalues",
            Level = "Strict",
            Expect = "debug.getupvalues gives an empty table for the wrapper, or raises an error because it is a C function",
            Fix = "Do not keep the wrapped function in c.upvals, because scripts can read it there. Use a side map with the Closure pointer as the key",
            Run = function(Test: Test)
                local GetUpvalues = Test:Need("debug.getupvalues")
                local Success: boolean, Result: unknown = pcall(GetUpvalues, Wrap(Test, Closures.Echo("value")))

                Test:Same(Success and Result or {}, {}, "the upvalues of the wrapper")
            end,
        },
        {
            Name = "uses the given name",
            Level = "Strict",
            Expect = "debug.info shows the second argument as the name of the wrapper, also after a garbage collection. An executor without this argument skips the check",
            Fix = "Pass the name as the debugname of lua_pushcclosurek. Since release 0.732 the VM makes a Luau string from it. An older VM keeps only your pointer, so give it a copy that lives as long as the wrapper",
            Run = function(Test: Test)
                Closures.UsesName(Test, "newcclosure")
            end,
        },
        {
            Name = "wraps a native function",
            Level = "Strict",
            Expect = "a wrapper of string.rep gives its result, and a wrapper of error raises the given value",
            Fix = "Accept each function type. The wrapper only calls what it gets, so it makes no difference if that is Luau or C",
            Run = function(Test: Test)
                local Value: { string } = { Test:Random() }
                local Repeat: any, Raise: any = Test.Target(string.rep), Test.Target(error)
                local Success: boolean, Problem: unknown = pcall(Raise, Value)

                Test:Equal(Test:Runs("the wrapper of string.rep", Repeat, "ab", 2), "abab", "the result of the wrapper")
                Test:False(Success, "whether the wrapper of error returns")
                Test:Equal(Problem, Value, "the value that the wrapper of error raised")
            end,
        },
        {
            Name = "pcall works in the function",
            Level = "Strict",
            Expect = "a wrapped function catches an error with pcall, also after task.wait, and returns it",
            Fix = "Run the function with lua_call on the thread of the caller. Do not add an error guard of your own between the wrapper and the function",
            Run = function(Test: Test)
                local Catch: () -> ...any = Wrap(Test, function(): (unknown, unknown)
                    local _, First: unknown = pcall(error, "one", 0)

                    task.wait()

                    local _, Second: unknown = pcall(error, "two", 0)

                    return First, Second
                end)

                Test:Same(
                    table.pack(Test:Runs("the wrapper", Catch)),
                    table.pack("one", "two"),
                    "the errors that it caught"
                )
            end,
        },
        {
            Name = "wraps a wrapper",
            Level = "Strict",
            Expect = "a wrapper around a wrapper passes its values and can yield",
            Fix = "The function that you wrap can be a C closure of your own. Give each wrapper its own entry, and return -1 when the inner call yields",
            Run = function(Test: Test)
                local Outer: any = Wrap(
                    Test,
                    Wrap(Test, function(Value: unknown): (unknown, unknown)
                        return Value, coroutine.yield("waits")
                    end)
                )
                local Thread: thread = coroutine.create(Outer)

                Test:Same(table.pack(coroutine.resume(Thread, 1)), table.pack(true, "waits"), "the values of the yield")
                Test:Same(
                    table.pack(coroutine.resume(Thread, 2)),
                    table.pack(true, 1, 2),
                    "the results after the yield"
                )
            end,
        },
        {
            Name = "rejects values that are not functions",
            Level = "Strict",
            Expect = "a number, a string, a table and nil raise an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION) when newcclosure runs, not at the first call of the wrapper",
            Run = function(Test: Test)
                Closures.RejectsValues(Test, "newcclosure")
            end,
        },
        {
            Name = "passes 1000 values",
            Level = "Strict",
            Expect = "1000 arguments reach the function, and all of them come back",
            Fix = "Call lua_checkstack before you push the arguments and the results. A C function has only 20 free stack slots, and more values write past the end of the stack",
            Run = function(Test: Test)
                local Numbers: { number } = table.create(1000, 0)

                for Index: number in Numbers do
                    Numbers[Index] = Index
                end

                local Results = table.pack(
                    Test:Runs("a call with 1000 arguments", Wrap(Test, Closures.Echo("first")), table.unpack(Numbers))
                )

                Test:Equal(Results.n, 1001, "the number of results")
                Test:Equal(Results[2], 1, "the first number that came back")
                Test:Equal(Results[1001], 1000, "the last number that came back")
            end,
        },
        {
            Name = "can be the main function of a coroutine",
            Level = "Strict",
            Expect = "coroutine.wrap and coroutine.create start the wrapper, a yield in it gives its values, and the next resume goes on after the yield",
            Fix = "When the wrapper is the first function of a thread, there is no Luau caller below it. Read the arguments from L itself, and finish the call in the continuation",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(First: unknown): ...any
                    local Second: unknown = coroutine.yield("waiting", First)

                    return "done", Second
                end)
                local Resume = coroutine.wrap(Wrapped)
                local Thread: thread = coroutine.create(Wrapped)

                Test:Same(
                    table.pack(Test:Runs("the first resume with coroutine.wrap", Resume, 1)),
                    table.pack("waiting", 1),
                    "the values of the yield"
                )
                Test:Same(
                    table.pack(Test:Runs("the second resume with coroutine.wrap", Resume, 2)),
                    table.pack("done", 2),
                    "the results at the end"
                )
                Test:Same(
                    table.pack(coroutine.resume(Thread, 3)),
                    table.pack(true, "waiting", 3),
                    "the values of the yield with coroutine.create"
                )
                Test:Same(
                    table.pack(coroutine.resume(Thread, 4)),
                    table.pack(true, "done", 4),
                    "the results at the end with coroutine.create"
                )
                Test:Equal(coroutine.status(Thread), "dead", "the status of the finished thread")
            end,
        },
    },
}

return Definition
