local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Filters = require("@finalUNC/Support/Closures/Filters")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"oth.hook">

local Definition: Types.Definition = {
    Name = "oth.hook",
    Category = "Threads",
    Tier = "Extended",
    Lane = "Hooks",
    Purpose = "Hooks a C function so that the hook runs on its own thread and not on the thread of the caller",
    Signature = "oth.hook(Target: (...any) -> ...any, Hook: (...any) -> ...any, Filter: Filter?): (...any) -> ...any",
    Cases = {
        {
            Name = "the VM runs the hook",
            Level = "Core",
            Expect = "with a hook on string.reverse, Text:reverse() gives the result of the hook, and the original still reverses text",
            Fix = "For Text:reverse(), the VM reads the function from the metatable of strings, which no script can change. Only a change of c.f in the Closure object reaches this call",
            Run = function(Test: Test)
                local Trap, During, Result = Threads.TryOthTrap(Test)

                Test:Equal(During, Trap.Answer, "the result of Text:reverse() with the hook")

                local Original = Test:Type(Result, "function", "the return value of oth.hook")

                Test:Equal(
                    Test:Runs("a call of the original", Original, "abc"),
                    "cba",
                    "the result of the original for the text abc"
                )
            end,
        },
        {
            Name = "runs the hook",
            Level = "Core",
            Expect = "a call of the target gives its arguments to the hook and returns the results of the hook",
            Fix = "Replace c.f of the target. Make a thread with lua_newthread, move the arguments with lua_xmove, run the hook there and move the results back",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)

                Test:Same(table.pack(Target(1, 2)), table.pack("Original", 1, 2), "the results before the hook")
                Threads.OthHook(Test, Target, function(A: number, B: number): (string, number, number)
                    return "Hooked", B, A
                end)
                Test:Same(table.pack(Target(1, 2)), table.pack("Hooked", 2, 1), "the results after the hook")
            end,
        },
        {
            Name = "uses another thread",
            Level = "Core",
            Expect = "coroutine.running in the hook gives a thread that is not the caller",
            Fix = "Do not make oth.hook an alias of hookfunction. The hook must run on a thread from lua_newthread, so its frames are not on the stack of the caller",
            Run = function(Test: Test)
                local Seen = Threads.ReadInHook(Test, function(): thread
                    return coroutine.running()
                end)

                Test:Type(Seen, "thread", "the thread of the hook")
                Test:Differs(Seen, coroutine.running(), "the thread of the hook")
            end,
        },
        {
            Name = "returns the original",
            Level = "Core",
            Expect = "the returned function runs the unhooked function, also from inside the hook",
            Fix = "Copy c.f, c.cont and the upvalues of the target to a new C closure before you patch the target, and return the copy",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Original: ExecutorTypes.Function

                Original = Threads.OthHook(Test, Target, function(...: any): ...any
                    return "Hooked", Original(...)
                end)
                Test:Same(
                    table.pack(Target(1, 2)),
                    table.pack("Hooked", "Original", 1, 2),
                    "the results of a hook that calls the original"
                )
                Test:Same(
                    table.pack(Original(3, 4)),
                    table.pack("Original", 3, 4),
                    "the results of the original outside the hook"
                )
            end,
        },
        {
            Name = "keeps nil values",
            Level = "Strict",
            Expect = "nil arguments and nil results keep their place, and their number stays the same",
            Fix = "Move lua_gettop values to the hook thread, call with LUA_MULTRET, and move lua_gettop values back",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Seen: { n: number, [number]: any }? = nil

                Threads.OthHook(Test, Target, function(...: any): (nil, number, nil)
                    Seen = table.pack(...)

                    return nil, 2, nil
                end)

                local Results = table.pack(Target(1, nil, 3, nil))

                Test:Same(Seen, table.pack(1, nil, 3, nil), "the arguments of the hook")
                Test:Same(Results, table.pack(nil, 2, nil), "the results of the call")
            end,
        },
        {
            Name = "runs the newest hook first",
            Level = "Strict",
            Expect = "with two hooks, the original of the second hook is the first hook",
            Fix = "Keep a list of hooks for each target. The function that you return must continue with the next older hook, and only the last one runs the C function",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local First: ExecutorTypes.Function, Second: ExecutorTypes.Function

                First = Threads.OthHook(Test, Target, function(...: any): string
                    return `{First(...)}+1`
                end)
                Second = Threads.OthHook(Test, Target, function(...: any): string
                    return `{Second(...)}+2`
                end)
                Test:Equal(Target(), "Original+1+2", "the result with two hooks")
            end,
        },
        {
            Name = "gives an error of the hook to the caller",
            Level = "Strict",
            Expect = "an error in the hook reaches the pcall around the target, and the next call works",
            Fix = "Check the status of lua_resume. If it is an error, move the error value to the caller and call lua_error there",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Broken: boolean = true

                Threads.OthHook(Test, Target, function(): string
                    if Broken then
                        error("the lantern is out")
                    end

                    return "Hooked"
                end)
                Test:Rejects("the target with a hook that has an error", Target)
                Broken = false
                Test:Equal(Target(), "Hooked", "the result of the next call")
            end,
        },
        {
            Name = "keeps the answer of checkcaller",
            Level = "Strict",
            Expect = "checkcaller in the hook is true when a script of the executor calls the target",
            Fix = "Copy the extra space of the caller (identity, capabilities and the executor marker) to the hook thread before you start it",
            Run = function(Test: Test)
                local IsCaller = Test:Need("checkcaller")

                Test:True(
                    Threads.ReadInHook(Test, function(): unknown
                        return IsCaller()
                    end),
                    "the result of checkcaller in the hook"
                )
            end,
        },
        {
            Name = "keeps the rights of the script",
            Level = "Strict",
            Expect = "a call that a thread of your script may make, such as Folder:GetDebugId(), also works in the hook",
            Fix = "lua_newthread gives a thread without your identity. Copy the identity and the capabilities of the calling thread to it before you start the hook",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")

                Identity.CheckRights(
                    Test,
                    Threads.ReadInHook(Test, function(): boolean
                        return Identity.CanReadId(Folder)
                    end),
                    "the hook"
                )
            end,
        },
        {
            Name = "a call filter limits the hook",
            Level = "Strict",
            Expect = "with a filter as the third argument, only calls that match run the hook. An executor without this argument skips the check",
            Fix = "Evaluate the filter on the calling thread, before you make the hook thread. A call that does not match goes to the next older hook or to the original",
            Run = function(Test: Test)
                local Filter = Filters.Make(Test, "ArgumentFilter.new", 1, "a")
                local Target, Unhook = Threads.OthTarget(Test), Test:Need("oth.unhook")

                Test:Defer(function()
                    Test:Try(Unhook, Target)
                end)
                Test:Runs("oth.hook with a filter", Test.Target, Target, function(...: any): ...any
                    return "Hooked", ...
                end, Filter)
                Test:Same(
                    table.pack(Target("a", 2)),
                    table.pack("Hooked", "a", 2),
                    "the results of a call that matches"
                )

                local Results = table.pack(Target("b", 2))

                if Results[1] == "Hooked" then
                    Test:Skip("oth.hook ignores its third argument here. Only some executors document a filter for it")
                end

                Test:Same(Results, table.pack("Original", "b", 2), "the results of a call that does not match")
            end,
        },
    },
}

return Definition
