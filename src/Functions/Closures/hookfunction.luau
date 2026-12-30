local Closures = require("@finalUNC/Support/Closures/Closures")
local Compile = require("@finalUNC/Support/Closures/Compile")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Filters = require("@finalUNC/Support/Closures/Filters")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"hookfunction">
type Function = ExecutorTypes.Function

local WarmCalls: number = 200

local function CheckPair(Test: Test, Kind: Closures.Kind, Hook: Closures.HookKind): ()
    local Pair: string = `{Kind.Name} with {Hook.Name}`
    local Target = Kind.Make(Test, Closures.Echo("old"))
    local Original = Hooks.Replace(Test, Target, Hook.Make(Test), Pair)
    local Input: number = Closures.PairInput

    Closures.Gives(Test, `the results of {Pair}`, Hook.Results, Target, Input)
    Closures.Gives(Test, `the results of the returned original for {Pair}`, table.pack("old", Input), Original, Input)
end

local function Suspend(Test: Test): (thread, Function, { string })
    local Count: number = 10
    local Fixed: { string } = { "fixed" }

    local function Target(First: unknown): ...any
        local Second = coroutine.yield(First)

        Count += 1

        return Second, Count, Fixed, "constant", (function(): number
            return Count
        end)()
    end

    local Thread: thread = coroutine.create(Target)

    Test:Same(table.pack(coroutine.resume(Thread, 1)), table.pack(true, 1), "the first yield, before the hook")

    return Thread, Target, Fixed
end

local function HookIsLoaded(Test: Test, Word: string, Hook: Function): Function
    local IsLoaded: Function = game.IsLoaded
    local Known: boolean, WasHooked: unknown = pcall(Env.Find("isfunctionhooked"), IsLoaded)
    local Unused: boolean = Known and WasHooked == false
    local Original: any = nil

    local function IsActive(): boolean
        local Success: boolean, Result: unknown = pcall(IsLoaded, game)

        return Success and Result == Word
    end

    Test:Defer(function()
        if Unused then
            Hooks.Restore(IsLoaded)
        end

        if type(Original) == "function" and (not Unused or IsActive()) then
            Test:Try(Test.Target, IsLoaded, Original)
        end

        if IsActive() then
            Hooks.Restore(IsLoaded)
        end
    end)
    Original = Test:Runs("the hookfunction call for game.IsLoaded", Test.Target, IsLoaded, Hook)

    return Test:Type(Original, "function", "the return value of hookfunction for game.IsLoaded")
end

local function HookMany(Test: Test, Kind: Closures.Kind): { Function }
    local Targets: { Function } = {}

    for Index = 1, 40 do
        local Target = Kind.Make(Test, Closures.Echo("old"))
        local Value: { number } = { Index }

        Hooks.Replace(Test, Target, function(): { number }
            return Value
        end, Kind.Name)
        table.insert(Targets, Target)
    end

    return Targets
end

local Definition: Types.Definition = {
    Name = "hookfunction",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "replaceclosure", "hookfunc", "detour_function", "detourfunction" },
    Lane = "Hooks",
    Purpose = "Replaces the behavior of a function for every caller, and returns a function that still runs the old behavior",
    Signature = "hookfunction<A1..., R1..., A2..., R2...>(Target: (A1...) -> R1..., Hook: (A2...) -> R2..., Filter: Filter?): (A1...) -> R1...",
    Cases = {
        {
            Name = "the VM runs the hook",
            Level = "Core",
            Expect = "with a hook on string.reverse, Text:reverse() and an old reference to the function both give the result of the hook. The original still reverses text, and hookfunction with the original undoes the hook",
            Fix = "For Text:reverse(), the VM reads the function from the metatable of strings, which no script can change. Only a change in the Closure object reaches this call. A new function in the global environment or in a table does not",
            Run = function(Test: Test)
                local Trap = Hooks.NewTrap()
                local Original = Hooks.Replace(Test, Hooks.Method, Trap.Hook, "string.reverse")

                Trap.SetOriginal(Original)

                local During = Trap.Read()
                local HasOld: boolean, Old: unknown = pcall(Original, "abc")
                local IsUndone: boolean = Test:Try(Test.Target, Hooks.Method, Original)
                local After = Trap.Read()

                Test:Equal(During, Trap.Answer, "the result of Text:reverse() with the hook")
                Test:Equal(HasOld and Old, "cba", "the result of the original for the text abc")
                Test:True(IsUndone, "whether hookfunction accepts the original as the hook")
                Test:Equal(After, Trap.Plain, "the result of Text:reverse() after the original is back")
            end,
        },
        {
            Name = "every old reference runs the hook",
            Level = "Core",
            Expect = "a table field and an upvalue that got the function before the hook both run the hook, also in code that called the function 200 times before",
            Fix = "Change the Closure object in place. If you only write a new function to a global or to a table field, all copies of the reference keep the old code",
            Run = function(Test: Test)
                local Target = Closures.Echo("old")
                local Saved: { Call: Function } = {
                    Call = Target,
                }

                local function Caller(...: any): ...any
                    return Target(...)
                end

                for _ = 1, WarmCalls do
                    Caller(5)
                end

                Hooks.Replace(Test, Target, Closures.NewHook("new"))
                Closures.Gives(Test, "the results through a table field", table.pack("new", 5), Saved.Call, 5)
                Closures.Gives(
                    Test,
                    "the results through an upvalue of another function",
                    table.pack("new", 5),
                    Caller,
                    5
                )
            end,
        },
        {
            Name = "the hook can call the original",
            Level = "Core",
            Expect = "the returned function is not the target, runs the old code, and does not enter the hook again",
            Fix = "Before you change the target, make a new closure with the old proto (Luau) or the old C function (C) and return it. If you return the target itself, a hook that calls the original never ends",
            Run = function(Test: Test)
                local Target = Closures.Echo("old")
                local State: { [string]: any } = {
                    Depth = 0,
                }

                State.Original = Hooks.Replace(Test, Target, function(...: any): ...any
                    State.Depth += 1

                    if State.Depth > 1 then
                        return "the original called the hook"
                    end

                    return "new", State.Original(...)
                end)
                Test:Differs(State.Original, Target, "the function that hookfunction returns")
                Closures.Gives(Test, "the results of the hooked function", table.pack("new", "old", 5), Target, 5)
                Test:Equal(State.Depth, 1, "how often the hook ran for one call")
            end,
        },
        {
            Name = "hooks a Luau function",
            Level = "Core",
            Expect = "a Luau target works with a Luau hook and with a C hook, and the original still works",
            Fix = "Point the target at a stub proto that calls the hook. A copy of l.p alone lets the hook read the upvalues of the target, and a C function pointer in l.p makes the VM read native code as a Proto",
            Run = function(Test: Test)
                CheckPair(Test, Closures.Luau, Closures.LuauHook)
                CheckPair(Test, Closures.Luau, Closures.NativeHook)
            end,
        },
        {
            Name = "hooks a C function",
            Level = "Core",
            Expect = "a C target that has an upvalue works with a Luau hook and with a C hook, and the original still works",
            Fix = "Set c.f to a generic handler that finds the hook by the Closure pointer. The original needs c.f, c.cont and each entry of c.upvals. Without the upvalues, functions such as the result of coroutine.wrap read a wrong value and can crash",
            Run = function(Test: Test)
                CheckPair(Test, Closures.Native, Closures.LuauHook)
                CheckPair(Test, Closures.Native, Closures.NativeHook)
            end,
        },
        {
            Name = "accepts a newcclosure hook",
            Level = "Core",
            Expect = "a Luau target and a C target both work with a hook that newcclosure made",
            Fix = "The generic newcclosure handler finds its Luau function by the Closure pointer. If you copy c.f to the target, add an entry for the target to that map too, or call the hook closure itself",
            Run = function(Test: Test)
                CheckPair(Test, Closures.Luau, Closures.WrappedHook)
                CheckPair(Test, Closures.Native, Closures.WrappedHook)
            end,
        },
        {
            Name = "hooks a newcclosure function",
            Level = "Core",
            Expect = "a newcclosure target works with a Luau hook, a C hook and a newcclosure hook, and the original runs the wrapped function",
            Fix = "Give the original its own entry in the wrapper map before you change the entry of the target. If both share one entry, the original runs the hook. If the old entry stays, the target ignores a C hook",
            Run = function(Test: Test)
                CheckPair(Test, Closures.Wrapped, Closures.LuauHook)
                CheckPair(Test, Closures.Wrapped, Closures.NativeHook)
                CheckPair(Test, Closures.Wrapped, Closures.WrappedHook)
            end,
        },
        {
            Name = "keeps the number of values",
            Level = "Core",
            Expect = "the hook gets each argument and the caller gets each result, with nil in the middle and at the end, and also with no values. A target without parameters still gives all arguments to the hook",
            Fix = "Use the real stack size (lua_gettop) for the arguments and LUA_MULTRET for the results. A fixed count, or a count that stops at nil, loses values. The stub of a Luau target must be vararg, whatever the target was",
            Run = function(Test: Test)
                local Bare = Closures.NewSum(1, 2, 3, 4, 5)

                Hooks.Replace(Test, Bare, Closures.NewHook("new"), "a Luau function without parameters")
                Closures.Gives(
                    Test,
                    "the results of a hooked function without parameters",
                    table.pack("new", 1, nil),
                    Bare,
                    1,
                    nil
                )

                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Silent = v.Make(Test, Closures.Echo("old"))
                    local Original = Hooks.Replace(Test, Target, function(...: any): ...any
                        return select("#", ...), ...
                    end, v.Name)

                    Hooks.Replace(Test, Silent, function(): () end, v.Name)
                    Closures.Gives(
                        Test,
                        `the results of {v.Name} for (nil, 2, nil)`,
                        table.pack(3, nil, 2, nil),
                        Target,
                        nil,
                        2,
                        nil
                    )
                    Closures.Gives(Test, `the results of {v.Name} without arguments`, table.pack(0), Target)
                    Closures.Gives(
                        Test,
                        `the results of {v.Name} with a hook that returns nothing`,
                        table.pack(),
                        Silent,
                        1
                    )
                    Closures.Gives(
                        Test,
                        `the results of the original of {v.Name} for (nil, 2, nil)`,
                        table.pack("old", nil, 2, nil),
                        Original,
                        nil,
                        2,
                        nil
                    )
                end
            end,
        },
        {
            Name = "a second hook goes on top of the first",
            Level = "Core",
            Expect = "the target runs the second hook, the second original runs the first hook, and the first original runs the real function",
            Fix = "On each hook, save the behavior that the target has at that moment. If you always save the first state, the second original skips the first hook",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Calls: number = 0
                    local State: { [string]: any } = {}
                    local Target = v.Make(Test, function(Value: string): string
                        Calls += 1

                        return `{Value}o`
                    end)

                    State.First = Hooks.Replace(Test, Target, function(Value: string): string
                        return `{State.First(`{Value}a`)}A`
                    end, v.Name)
                    State.Second = Hooks.Replace(Test, Target, function(Value: string): string
                        return `{State.Second(`{Value}b`)}B`
                    end, `{v.Name} that already has a hook`)

                    Test:Equal(
                        Test:Runs(`a call of {v.Name} with two hooks`, Target, "x"),
                        "xbaoAB",
                        `the result of {v.Name} with two hooks`
                    )
                    Test:Equal(
                        Test:Runs("a call of the second original", State.Second, "x"),
                        "xaoA",
                        `the result of the second original of {v.Name}`
                    )
                    Test:Equal(
                        Test:Runs("a call of the first original", State.First, "x"),
                        "xo",
                        `the result of the first original of {v.Name}`
                    )
                end
            end,
        },
        {
            Name = "a hook with the original puts the old behavior back",
            Level = "Core",
            Expect = "after hookfunction(Target, Original), the target gives its old results",
            Fix = "Accept the returned original as a hook. Look up what it runs when you store it. If the original only points at the target, the two call each other without an end",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Original = Hooks.Replace(Test, Target, Closures.NewHook("new"), v.Name)

                    Closures.Gives(Test, `the results of {v.Name} with the hook`, table.pack("new", 5), Target, 5)
                    Test:Runs(`the hookfunction call for {v.Name} and its original`, Test.Target, Target, Original)
                    Closures.Gives(
                        Test,
                        `the results of {v.Name} after its original was put back`,
                        table.pack("old", 5),
                        Target,
                        5
                    )
                end
            end,
        },
        {
            Name = "newcclosure removes the upvalue limit",
            Level = "Core",
            Expect = "a Luau target with two upvalues accepts a newcclosure hook whose function has five upvalues",
            Fix = "Count the upvalues of the wrapper, which are zero. Keep the wrapped function in a registry reference or a side map, so its upvalues never touch the target",
            Run = function(Test: Test)
                local Target = Closures.Echo("old")
                local Hook = Closures.Wrap(Test, Closures.NewSum(1, 2, 4, 8, 16))
                local Original = Hooks.Replace(Test, Target, Hook)

                Closures.Gives(Test, "the sum of the five upvalues of the hook", table.pack(31), Target)
                Closures.Gives(Test, "the results of the original", table.pack("old", 5), Original, 5)
            end,
        },
        {
            Name = "a C function takes a hook with five upvalues",
            Level = "Strict",
            Expect = "a C target accepts a Luau hook with more upvalues than the target has",
            Fix = "Do not apply the upvalue limit to C targets. Keep the hook closure in a side map and call it from the C handler, so nothing is copied into c.upvals",
            Run = function(Test: Test)
                local Target = Closures.Native.Make(Test, Closures.Echo("old"))
                local Original = Hooks.Replace(Test, Target, Closures.NewSum(1, 2, 4, 8, 16), Closures.Native.Name)

                Closures.Gives(Test, "the sum of the five upvalues of the hook", table.pack(31), Target)
                Closures.Gives(Test, "the results of the original", table.pack("old", 5), Original, 5)
            end,
        },
        {
            Name = "too many upvalues never break the target",
            Level = "Strict",
            Expect = "a Luau hook with more upvalues than its Luau target works fully, or hookfunction raises an error and the target stays as it was",
            Fix = "A closure is allocated for the upvalue count that it had at its creation. Never write more entries into uprefs and never change nupvalues. Use a stub proto that calls the hook, or check the count before you change anything",
            Run = function(Test: Test)
                local Target = Closures.Echo("old")
                local Success: boolean, Original: any = Test:Try(Test.Target, Target, Closures.NewSum(1, 2, 4, 8, 16))
                local IsHooked = Test:Find("isfunctionhooked")

                Test:Defer(function()
                    Hooks.Restore(Target)
                end)

                if Success then
                    Closures.Gives(Test, "the sum of the five upvalues of the hook", table.pack(31), Target)
                    Closures.Gives(Test, "the results of the original", table.pack("old", 5), Original, 5)
                    return
                end

                Closures.Gives(
                    Test,
                    "the results of the target after the refused hook",
                    table.pack("old", 5),
                    Target,
                    5
                )

                if type(IsHooked) == "function" then
                    Test:False(IsHooked(Target), "isfunctionhooked after the refused hook")
                end
            end,
        },
        {
            Name = "passes 1000 values",
            Level = "Strict",
            Expect = "1000 arguments reach the hook and the original, and all of them come back",
            Fix = "Call lua_checkstack before you push the arguments. A C function has only 20 free stack slots, and more values write past the end of the stack",
            Run = function(Test: Test)
                local Values: { number } = table.create(1000, 0)

                for Index: number in Values do
                    Values[Index] = Index
                end

                for _, v in Closures.Kinds(Test) do
                    local State: { [string]: any } = {}
                    local Target = v.Make(Test, Closures.Echo("old"))

                    State.Original = Hooks.Replace(Test, Target, function(...: any): ...any
                        return State.Original(...)
                    end, v.Name)

                    local Results =
                        table.pack(Test:Runs(`a call of {v.Name} with 1000 arguments`, Target, table.unpack(Values)))

                    Test:Equal(Results.n, 1001, `the number of results of {v.Name}`)
                    Test:Equal(Results[2], 1, `the first value from {v.Name}`)
                    Test:Equal(Results[1001], 1000, `the last value from {v.Name}`)
                end
            end,
        },
        {
            Name = "each level of a recursion enters the hook",
            Level = "Strict",
            Expect = "a function that calls itself runs the hook at each level, also when the original starts the recursion",
            Fix = "A recursive function reaches itself through an upvalue, which still holds the target. Hook the closure for all calls, and do not switch the hook off while it runs",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    if v == Closures.Native then
                        continue
                    end

                    local State: { [string]: any } = {
                        Runs = 0,
                    }

                    State.Sum = v.Make(Test, function(Number: number): number
                        if Number == 0 then
                            return 0
                        end

                        return Number + State.Sum(Number - 1)
                    end)
                    State.Original = Hooks.Replace(Test, State.Sum, function(Number: number): number
                        State.Runs += 1

                        return State.Original(Number)
                    end, v.Name)

                    Test:Equal(Test:Runs(`the recursion of {v.Name}`, State.Sum, 5), 15, `the sum from {v.Name}`)
                    Test:Equal(State.Runs, 6, `the hook runs for six calls of {v.Name}`)

                    State.Runs = 0

                    Test:Equal(
                        Test:Runs(`the recursion from the original of {v.Name}`, State.Original, 5),
                        15,
                        `the sum from the original of {v.Name}`
                    )
                    Test:Equal(State.Runs, 5, `the hook runs for the five inner calls of {v.Name}`)
                end
            end,
        },
        {
            Name = "a waiting call of a Luau function finishes with the old code",
            Level = "Strict",
            Expect = "a call that waits in the target during the hook ends with the old constants, upvalues and inner functions, and the next call runs the hook",
            Fix = "A running frame keeps its old proto, but it reads upvalues from the closure. Do not overwrite l.uprefs, nupvalues or env of the target. Change only the entry point, and keep the old proto alive while a frame uses it",
            Run = function(Test: Test)
                local Thread: thread, Target, Fixed = Suspend(Test)

                Hooks.Replace(Test, Target, Closures.Echo("new"))
                Closures.Gives(Test, "the results of a new call", table.pack("new", 5), Target, 5)
                Test:Same(
                    table.pack(coroutine.resume(Thread, 7)),
                    table.pack(true, 7, 11, Fixed, "constant", 11),
                    "the results of the call that waited"
                )
                Test:Equal(coroutine.status(Thread), "dead", "the state of the thread at the end")
            end,
        },
        {
            Name = "a function can hook itself",
            Level = "Strict",
            Expect = "the running call returns its old values, and the next call runs the hook",
            Fix = "Do not replace the code or the upvalues of a frame that runs now. Leave l.uprefs alone and let only new calls enter the hook",
            Run = function(Test: Test)
                local Count: number = 10
                local Fixed: { string } = { "fixed" }

                local function Target(): ...any
                    Hooks.Replace(Test, Target, Closures.Echo("new"))
                    Count += 1

                    return "old", Count, Fixed
                end

                Closures.Gives(
                    Test,
                    "the results of the call that hooks its own function",
                    table.pack("old", 11, Fixed),
                    Target
                )
                Closures.Gives(Test, "the results of the next call", table.pack("new", 5), Target, 5)
            end,
        },
        {
            Name = "a waiting call of a newcclosure function finishes",
            Level = "Strict",
            Expect = "a call that waits in the wrapper during the hook ends with its own results, and the next call runs the hook",
            Fix = "When a thread resumes a C frame, the VM reads c.cont from the closure at that moment. Use one continuation that finishes the frame that it gets, and do not free the old wrapper entry while a thread is inside",
            Run = function(Test: Test)
                local Target = Closures.Wrap(Test, function(First: unknown): ...any
                    return "old", (coroutine.yield(First))
                end)

                local Thread: thread = coroutine.create(function(...: any): ...any
                    return Target(...)
                end)

                Test:Same(
                    table.pack(coroutine.resume(Thread, 1)),
                    table.pack(true, 1),
                    "the first yield, before the hook"
                )
                Hooks.Replace(Test, Target, Closures.NewHook("new"), Closures.Wrapped.Name)
                Closures.Gives(Test, "the results of a new call", table.pack("new", 5), Target, 5)
                Test:Same(
                    table.pack(coroutine.resume(Thread, 2)),
                    table.pack(true, "old", 2),
                    "the results of the call that waited"
                )
            end,
        },
        {
            Name = "the hook can yield",
            Level = "Strict",
            Expect = "coroutine.yield and task.wait work in a hook, the hook gets the values of the resume, and its results reach the caller",
            Fix = "Give the C handler a continuation (c.cont) that returns the results of the finished call, and return -1 from the handler when lua_call comes back with a yield. Without the continuation, a yield raises the error for a yield across a C-call boundary",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local State: { [string]: any } = {}
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Thread: thread = coroutine.create(function(...: any): ...any
                        return Target(...)
                    end)

                    State.Original = Hooks.Replace(Test, Target, function(Value: unknown): ...any
                        if Value == "engine" then
                            task.wait()

                            return "waited", State.Original(Value)
                        end

                        return coroutine.yield("wait"), State.Original(Value)
                    end, v.Name)

                    Test:Same(
                        table.pack(coroutine.resume(Thread, 5)),
                        table.pack(true, "wait"),
                        `the yield in the hook of {v.Name}`
                    )
                    Test:Same(
                        table.pack(coroutine.resume(Thread, "go")),
                        table.pack(true, "go", "old", 5),
                        `the results of {v.Name} after the resume`
                    )
                    Closures.Gives(
                        Test,
                        `the results of {v.Name} after task.wait in the hook`,
                        table.pack("waited", "old", "engine"),
                        Target,
                        "engine"
                    )
                end
            end,
        },
        {
            Name = "the original can yield after the hook yields",
            Level = "Strict",
            Expect = "one call can wait in the hook and then in the original, and each resume reaches the right place",
            Fix = "The original needs the continuation of the old function. For a newcclosure target, copy c.cont and the wrapper entry together",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    if v == Closures.Native then
                        continue
                    end

                    local Calls: number = 0
                    local State: { [string]: any } = {}
                    local Target = v.Make(Test, function(Value: unknown): ...any
                        Calls += 1

                        return coroutine.yield("old", Value), Calls
                    end)

                    local Thread: thread = coroutine.create(function(...: any): ...any
                        return Target(...)
                    end)

                    State.Original = Hooks.Replace(Test, Target, function(...: any): ...any
                        local Answer = coroutine.yield("hook")

                        return Answer, State.Original(...)
                    end, v.Name)

                    Test:Same(
                        table.pack(coroutine.resume(Thread, 5)),
                        table.pack(true, "hook"),
                        `the yield in the hook of {v.Name}`
                    )
                    Test:Same(
                        table.pack(coroutine.resume(Thread, "a")),
                        table.pack(true, "old", 5),
                        `the yield in the original of {v.Name}`
                    )
                    Test:Same(
                        table.pack(coroutine.resume(Thread, "b")),
                        table.pack(true, "a", "b", 1),
                        `the results of {v.Name}`
                    )
                end
            end,
        },
        {
            Name = "a hook from another thread works everywhere",
            Level = "Strict",
            Expect = "a thread that waited before the hook runs the hook on its own thread, although the thread that made the hook has ended",
            Fix = "Store hooks for each Closure and not for each lua_State, and call the hook on the lua_State that called the target. A new thread for the hook gives a wrong coroutine.running() and breaks yields",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Thread: thread = coroutine.create(function(...: any): ...any
                        coroutine.yield()

                        return Target(4)
                    end)

                    coroutine.resume(Thread)
                    coroutine.wrap(pcall)(function(): ()
                        Hooks.Replace(Test, Target, function(...: any): ...any
                            return "hook", coroutine.running(), ...
                        end, v.Name)
                    end)
                    Test:Same(
                        table.pack(coroutine.resume(Thread)),
                        table.pack(true, "hook", Thread, 4),
                        `the results of {v.Name} on the old thread`
                    )
                end
            end,
        },
        {
            Name = "two threads can wait in the hook",
            Level = "Strict",
            Expect = "each thread keeps its own values, also when the second thread ends first",
            Fix = "Keep all state of a call on the stack of its lua_State. A single slot for the current target or the current hook mixes the two calls",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local First: thread = coroutine.create(function(): ...any
                        return Target("a")
                    end)

                    local Second: thread = coroutine.create(function(): ...any
                        return Target("b")
                    end)

                    Hooks.Replace(Test, Target, function(Value: unknown): ...any
                        return Value, (coroutine.yield())
                    end, v.Name)
                    coroutine.resume(First)
                    coroutine.resume(Second)
                    Test:Same(
                        table.pack(coroutine.resume(Second, 2)),
                        table.pack(true, "b", 2),
                        `the results of the second thread in {v.Name}`
                    )
                    Test:Same(
                        table.pack(coroutine.resume(First, 1)),
                        table.pack(true, "a", 1),
                        `the results of the first thread in {v.Name}`
                    )
                end
            end,
        },
        {
            Name = "a copied hook goes on and off",
            Level = "Strict",
            Expect = "three rounds of hookfunction with a clone of one newcclosure hook, and then with the original, run the hook three times",
            Fix = "Remote spies turn their hook on and off like this. Let the clone share the wrapped function of the newcclosure, and do not keep a layer when a script puts the original back",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Runs: number = 0
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Hook = Closures.Wrap(Test, function(...: any): ...any
                        Runs += 1

                        return "new", ...
                    end)

                    for Round = 1, 3 do
                        local Original = Hooks.Replace(Test, Target, Closures.Copy(Test, Hook), v.Name)

                        Closures.Gives(
                            Test,
                            `the results of {v.Name} with the hook of round {Round}`,
                            table.pack("new", 5),
                            Target,
                            5
                        )
                        Test:Runs(
                            `the hookfunction call with the original in round {Round}`,
                            Test.Target,
                            Target,
                            Original
                        )
                        Closures.Gives(
                            Test,
                            `the results of {v.Name} after round {Round}`,
                            table.pack("old", 5),
                            Target,
                            5
                        )
                    end

                    Test:Equal(Runs, 3, `the runs of the hook on {v.Name}`)
                end
            end,
        },
        {
            Name = "a game script runs the hook",
            Level = "Core",
            Expect = "a call on the thread of a game script gives the results of the hook",
            Fix = "Hook the closure itself, so the hook works for every thread of the Luau state and not only for the threads of the executor",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("new"), v.Name)

                    local Results = table.pack(Witness.Run(Test, Target, 5))

                    Test:Same(Results, table.pack("new", 5), `the results of {v.Name} in the game script`)
                end
            end,
        },
        {
            Name = "changes a function of the game",
            Level = "Core",
            Expect = "a script of the lobby calls its own hooked function and tells the server which text it got: the text of the hook, and the old text after hookfunction with the original",
            Fix = "A function of the game is not different from a function of your script. Look it up by its Closure pointer, and do not depend on code that you add when a script is compiled",
            Run = function(Test: Test)
                local Sealed, Text: string = Judge.Sealed(Test), Judge.Mark(Test, "HookFunction")
                local Hook = Closures.NewAnswer(Test, Text)
                local Original = Hooks.Replace(Test, Sealed.Function, Hook)

                Test:True(Judge.Seen(Test, "HookFunction"), "whether the game script got the text of the hook")
                Test:Runs("hookfunction with the original", Test.Target, Sealed.Function, Original)
                Test:False(Judge.Seen(Test, "HookFunction"), "whether the game script still gets the text of the hook")
            end,
        },
        {
            Name = "a call filter limits the hook",
            Level = "Strict",
            Expect = "with a filter as the third argument, only calls that match run the hook. An executor without filters skips the check",
            Fix = "Install the function that getfilter would make from the filter, the original and the hook. If you ignore the third argument, the hook gets every call",
            Run = function(Test: Test)
                local Filter = Filters.Make(Test, "ArgumentFilter.new", 1, "a")
                local Target = Closures.Native.Make(Test, Closures.Echo("old"))

                Test:Defer(function()
                    Hooks.Restore(Target)
                end)
                Test:Runs("hookfunction with a filter", Test.Target, Target, Closures.NewHook("new"), Filter)
                Closures.Gives(Test, "the results of a call that matches", table.pack("new", "a"), Target, "a")
                Closures.Gives(Test, "the results of a call that does not match", table.pack("old", "b"), Target, "b")
            end,
        },
        {
            Name = "a similar function keeps its behavior",
            Level = "Strict",
            Expect = "a hook on one of two functions from the same source line or from the same C function does not change the other one",
            Fix = "Use the Closure pointer as the key. A patch in Proto->code reaches each closure of that proto, and a detour of the native code at c.f reaches each closure of that C function",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Sibling = v.Make(Test, Closures.Echo("sibling"))

                    Hooks.Replace(Test, Target, Closures.NewHook("new"), v.Name)
                    Closures.Gives(Test, `the results of {v.Name} with the hook`, table.pack("new", 5), Target, 5)
                    Closures.Gives(
                        Test,
                        `the results of a second function like {v.Name}`,
                        table.pack("sibling", 5),
                        Sibling,
                        5
                    )
                end
            end,
        },
        {
            Name = "one hook can serve two targets",
            Level = "Strict",
            Expect = "both targets run the hook, each original runs its own function, and the hook function itself does not change",
            Fix = "Do not swap the contents of the target and the hook. Read the hook, leave it as it is, and make a new closure for each original",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local First = v.Make(Test, Closures.Echo("first"))
                    local Second = v.Make(Test, Closures.Echo("second"))
                    local Hook = Closures.NewHook("new")
                    local OldFirst = Hooks.Replace(Test, First, Hook, v.Name)
                    local OldSecond = Hooks.Replace(Test, Second, Hook, v.Name)

                    Closures.Gives(Test, `the results of the first target, {v.Name}`, table.pack("new", 5), First, 5)
                    Closures.Gives(Test, `the results of the second target, {v.Name}`, table.pack("new", 5), Second, 5)
                    Closures.Gives(Test, "the results of the first original", table.pack("first", 5), OldFirst, 5)
                    Closures.Gives(Test, "the results of the second original", table.pack("second", 5), OldSecond, 5)
                    Closures.Gives(Test, "the results of the hook function itself", table.pack("new", 5), Hook, 5)
                end
            end,
        },
        {
            Name = "the original shares the live upvalues",
            Level = "Strict",
            Expect = "a counter goes on from its last value when the original changes it, and other functions see the change",
            Fix = "Copy the entries of l.uprefs with their UpVal pointers. A copy of the values gives the original its own counter",
            Run = function(Test: Test)
                local Target, Read = Closures.NewCounter()

                Test:Equal(Target(), 1, "the count before the hook")

                local Original = Hooks.Replace(Test, Target, function(): string
                    return "new"
                end)

                Closures.Gives(Test, "the count from the original", table.pack(2), Original)
                Test:Equal(Read(), 2, "the count that another function reads")
            end,
        },
        {
            Name = "keeps both environments",
            Level = "Core",
            Expect = "the hook reads globals from its own environment, the original reads them from the environment of the target, and getfenv(Target) stays the same",
            Fix = "Each Closure has its own env field, and GETGLOBAL and GETIMPORT use it. Do not copy env between the target and the hook",
            Run = function(Test: Test)
                local Target, Environment = Closures.NewReader("target")
                local Hook = Closures.NewReader("hook")
                local Original = Hooks.Replace(Test, Target, Hook)

                Closures.Gives(Test, "the global that the hook reads", table.pack("hook"), Target)
                Closures.Gives(Test, "the global that the original reads", table.pack("target"), Original)
                Test:Equal(getfenv(Target), Environment, "the environment of the hooked function")
            end,
        },
        {
            Name = "errors from the hook arrive unchanged",
            Level = "Strict",
            Expect = "pcall gets the same table, and a string of 1200 bytes with zero bytes arrives in full",
            Fix = "Let the error go through, or pass the original value to lua_error. A trip through a C string or luaL_error turns tables into strings and cuts each string at its first zero byte",
            Run = function(Test: Test)
                local Object: { unknown } = {}
                local Text: string = string.rep("a\0b", 400)

                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, function(Problem: unknown): never
                        error(Problem, 0)
                    end, v.Name)
                    Test:Equal(
                        Test:Rejects(`a call of {v.Name} with a hook that raises a table`, Target, Object),
                        Object,
                        `the table error from {v.Name}`
                    )
                    Test:Equal(
                        Test:Rejects(`a call of {v.Name} with a hook that raises a string`, Target, Text),
                        Text,
                        `the string error from {v.Name}`
                    )
                end
            end,
        },
        {
            Name = "a hooked C function stays a C function",
            Level = "Strict",
            Expect = "debug.info gives the source [C] and iscclosure gives true while a Luau hook is on a C function",
            Fix = "Keep isC set and send the call through a C handler. If you turn the closure into a Luau closure, scripts see the change and running frames read the wrong union fields",
            Run = function(Test: Test)
                local IsC = Test:Find("iscclosure")

                for _, v in Closures.Kinds(Test) do
                    if v == Closures.Luau then
                        continue
                    end

                    local Target = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("new"), v.Name)
                    Test:Equal(debug.info(Target, "s"), "[C]", `the source of {v.Name} with a Luau hook`)

                    if type(IsC) == "function" then
                        Test:True(IsC(Target), `iscclosure for {v.Name} with a Luau hook`)
                    end
                end
            end,
        },
        {
            Name = "a native hook keeps its error text",
            Level = "Strict",
            Expect = "with string.rep as the hook, a call without arguments gives the error of string.rep, for a Luau target and for a C target",
            Fix = "Call the hook closure itself, so the VM finds the debugname of the hook. If you copy only c.f into the target, the error has the name of the target",
            Run = function(Test: Test)
                local _, Want: unknown = pcall(string.rep :: any)

                for _, v in { Closures.Luau, Closures.Native } do
                    local Target: any = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, string.rep)

                    local Success: boolean, Got: unknown = pcall(Target)

                    Test:False(Success, `whether {v.Name} with the hook string.rep accepts no arguments`)
                    Test:Equal(Got, Want, `the error of {v.Name} with the hook string.rep`)
                end
            end,
        },
        {
            Name = "rejects bad arguments",
            Level = "Strict",
            Expect = "a call without two functions raises an error, and the target keeps its behavior",
            Fix = "Check both arguments with luaL_checktype(L, Index, LUA_TFUNCTION) before the first change",
            Run = function(Test: Test)
                local Target = Closures.Echo("old")

                Test:Defer(function()
                    Hooks.Restore(Target)
                end)
                Test:Rejects("hookfunction without arguments", Test.Target)
                Test:Rejects("hookfunction without a hook", Test.Target, Target)
                Test:Rejects("hookfunction with nil as the hook", Test.Target, Target, nil)
                Test:Rejects("hookfunction with a number as the hook", Test.Target, Target, 1)
                Closures.RejectsValues(Test, "hookfunction", Target)
                Closures.Gives(Test, "the results of the target after the bad calls", table.pack("old", 5), Target, 5)
            end,
        },
        {
            Name = "the hook stays alive",
            Level = "Core",
            Expect = "after a garbage collection, 40 targets of each type still run their own hooks, although the script keeps only the targets",
            Fix = "Hold the hook in a registry reference (lua_ref), or in a table that the collector marks. A raw pointer in a C++ map does not keep a Luau object alive",
            Run = function(Test: Test)
                local Groups: { { Name: string, Targets: { Function } } } = {}

                for _, v in Closures.Kinds(Test) do
                    table.insert(Groups, {
                        Name = v.Name,
                        Targets = HookMany(Test, v),
                    })
                end

                Memory.Collect(Test)

                for _, Group in Groups do
                    for Index: number, Target: Function in Group.Targets do
                        Closures.Gives(
                            Test,
                            `the result of target {Index}, {Group.Name}`,
                            table.pack({ Index }),
                            Target
                        )
                    end
                end
            end,
        },
        {
            Name = "hooks an engine function",
            Level = "Strict",
            Expect = "a saved game.IsLoaded runs the hook with game as its argument, and the original still gives a boolean",
            Fix = "Engine methods are C closures with upvalues and a continuation, and Roblox keeps c.f and c.cont encoded in memory. Use the accessors of the client to read and write them",
            Run = function(Test: Test)
                local Word: string, Given: unknown = Test:Random(), nil
                local Original = HookIsLoaded(Test, Word, function(Object: unknown): string
                    Given = Object

                    return Word
                end)

                Closures.Gives(Test, "the result of the hooked game.IsLoaded", table.pack(Word), game.IsLoaded, game)
                Test:Equal(Given, game, "the argument that the hook got")
                Test:Type(
                    Test:Runs("a call of the original game.IsLoaded", Original, game),
                    "boolean",
                    "the result of the original"
                )
            end,
        },
        {
            Name = "changes what the server gets",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a hook on FireServer that changes the text of one call makes the server get only the new text, one time",
            Fix = "FireServer is one C closure for all remotes. Replace its handler, and send the arguments that the hook gives to the original. If the old call goes on too, the server gets both texts",
            Run = function(Test: Test)
                Judge.CheckServerText(
                    Test,
                    function(Echo: RemoteEvent, Swap: (Text: unknown) -> unknown, Old: string): ()
                        local FireServer: Function, Original: Function? = Echo.FireServer, nil

                        local function Hook(Self: Instance, Text: unknown, ...: any): ...any
                            if Original then
                                return Original(Self, Swap(Text), ...)
                            end
                        end

                        Original = Hooks.Replace(Test, FireServer, Hook)
                        FireServer(Echo, Old)
                        Hooks.Restore(FireServer)

                        if Original then
                            Test:Try(Test.Target, FireServer, Original)
                        end
                    end
                )
            end,
        },
        {
            Name = "a waiting call survives a garbage collection",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a call that waits in the target during the hook and a garbage collection still ends with its old values",
            Fix = "The collector marks the closures on a stack, but it does not mark ci->p. Keep a reference to the old proto or to the original until no CallInfo uses it. Freed code crashes the client",
            Run = function(Test: Test)
                local Thread: thread, Target, Fixed = Suspend(Test)

                Hooks.Replace(Test, Target, Closures.Echo("new"))
                Memory.Collect(Test)
                Test:Same(
                    table.pack(coroutine.resume(Thread, 7)),
                    table.pack(true, 7, 11, Fixed, "constant", 11),
                    "the results of the call that waited"
                )
            end,
        },
        {
            Name = "endless recursion ends in an error",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a hook that calls its own target raises an error that pcall can catch",
            Fix = "Enter the hook with lua_call or lua_pcall, so the VM counts the nested C calls and raises an error at its limit. A direct native call overflows the stack of the process",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local State: { [string]: any } = {
                        Target = v.Make(Test, Closures.Echo("old")),
                    }

                    State.Original = Hooks.Replace(Test, State.Target, function(...: any): ...any
                        return (State.Target(...))
                    end, v.Name)
                    Test:Rejects(`the endless recursion of {v.Name}`, State.Target, 5)
                    Closures.Gives(
                        Test,
                        `the results of the original of {v.Name} after the error`,
                        table.pack("old", 5),
                        State.Original,
                        5
                    )
                end
            end,
        },
        {
            Name = "the source line of a hooked function runs again",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "code that creates the same function again after the hook goes on without damage",
            Fix = "DUPCLOSURE uses nupvalues of the shared closure to skip the CAPTURE instructions. If the hook changed nupvalues, the VM continues at a wrong instruction. Never change that field",
            Run = function(Test: Test)
                local Source: string = [[
                    local A, B = {}, {}

                    return function()
                        local Made = function() return A, B end

                        return Made, "after"
                    end
                ]]
                local Make: Function = Compile.Need(Test, Source)()
                local Target: Function = Make()
                local Label: string = Test:Random()

                Hooks.Replace(Test, Target, function(): string
                    return Label
                end)

                local Second, After = Test:Runs("a new run of the source line", Make)

                Test:Type(Second, "function", "the new function")
                Test:Equal(After, "after", "the value after the function expression")
            end,
        },
    },
}

return Definition
