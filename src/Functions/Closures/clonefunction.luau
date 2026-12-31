local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"clonefunction">
type Function = ExecutorTypes.Function

local Definition: Types.Definition = {
    Name = "clonefunction",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "clonefunc" },
    Purpose = "Makes a separate copy of a function, so a hook on one does not change the other",
    Signature = "clonefunction<A..., R...>(Target: (A...) -> R...): (A...) -> R...",
    Cases = {
        {
            Name = "copy gives the same results",
            Level = "Core",
            Expect = "the copy of a Luau function, a C function and a newcclosure function returns the same values as the original",
            Fix = "Make a new closure from the same proto (Luau) or the same C function (C), then copy each upvalue. A newcclosure function also needs an entry for the copy in the wrapper map",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Copy =
                        Test:Runs(`clonefunction for {v.Name}`, Test.Target, v.Make(Test, Closures.Echo("old")))

                    Test:Type(Copy, "function", `the copy of {v.Name}`)
                    Closures.Gives(
                        Test,
                        `the results of the copy of {v.Name}`,
                        table.pack("old", 21, nil, "hi", nil),
                        Copy,
                        21,
                        nil,
                        "hi",
                        nil
                    )
                end
            end,
        },
        {
            Name = "copy is a different function",
            Level = "Core",
            Expect = "the copy is not equal to the original, and two copies are not equal to each other",
            Fix = "Allocate a new closure object on each call. Do not return the closure that you received, and do not cache the copy",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Copy = Test.Target(Target)

                    Test:Differs(Copy, Target, `the copy of {v.Name}`)
                    Test:Differs(Test.Target(Target), Copy, `the second copy of {v.Name}`)
                end
            end,
        },
        {
            Name = "copy has the same type",
            Level = "Core",
            Expect = "a copy of a C function is a C function, and a copy of a Luau function is a Luau function",
            Fix = "Allocate the copy with luaF_newCclosure for a C function and with luaF_newLclosure for a Luau function. A Luau function that calls the original is not a copy",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Copy = Test:Type(Test.Target(Target), "function", `the copy of {v.Name}`)

                    Test:Equal(debug.info(Copy, "s"), debug.info(Target, "s"), `the source of the copy of {v.Name}`)
                end
            end,
        },
        {
            Name = "copy runs its own code",
            Level = "Core",
            Expect = "while the copy of a Luau function runs, debug.info of a game script gives the copy at level 1 and not the original",
            Fix = "Make a new closure from the same proto with luaF_newLclosure. If a wrapper calls the original, the original is at level 1 and the wrapper at level 2",
            Run = function(Test: Test)
                local Info = Witness.Game(Test).debug.info

                local function Target(): Function
                    local Running: Function = Info(1, "f")

                    return Running
                end

                local Copy = Test:Type(Test.Target(Target), "function", "the copy")

                Test:Equal(Copy(), Copy, "the function that runs during a call of the copy")
            end,
        },
        {
            Name = "copy of a native function is native",
            Level = "Core",
            Expect = "the copy of string.reverse gives the same results, also after an error, and debug.info of a game script shows a C function",
            Fix = "Make a new C closure and copy c.f, c.cont, c.debugname, nupvalues and c.upvals. A Luau function that calls the original is not a copy, because each script can see the difference",
            Run = function(Test: Test)
                local Copy = Test:Type(
                    Test:Runs("clonefunction for string.reverse", Test.Target, Hooks.Method),
                    "function",
                    "the copy of string.reverse"
                )

                Test:Differs(Copy, Hooks.Method, "the copy of string.reverse")
                Test:Rejects("the copy of string.reverse with a table", Copy, {})
                Closures.Gives(Test, "the result of the copy of string.reverse", table.pack("cba"), Copy, "abc")

                Test:True(
                    Witness.IsNative(Witness.Game(Test), Copy),
                    "whether the copy is a C function for a game script"
                )
            end,
        },
        {
            Name = "a hook on the original does not reach the copy",
            Level = "Core",
            Expect = "the copy keeps the old behavior after hookfunction on the original",
            Fix = "Copy the closure itself. If the copy calls the original, or if both share one entry in your hook map, the hook changes both",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Copy = Test:Type(Test.Target(Target), "function", `the copy of {v.Name}`)

                    Hooks.Replace(Test, Target, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, Target, 5, "new")
                    Closures.Gives(Test, `the results of the copy of {v.Name}`, table.pack("old", 5), Copy, 5)
                end
            end,
        },
        {
            Name = "copy keeps the environment",
            Level = "Core",
            Expect = "the copy reads globals from the environment of the original, also when setfenv changed it",
            Fix = "Copy cl->env to the new closure. The VM function lua_clonefunction uses the globals of the calling thread instead, so set env after that call",
            Run = function(Test: Test)
                local Target, Environment = Closures.NewReader(5)
                local Copy = Test:Type(Test.Target(Target), "function", "the copy")

                Closures.Gives(Test, "the global that the copy reads", table.pack(5), Copy)
                Test:Equal(getfenv(Copy), Environment, "the environment of the copy")
            end,
        },
        {
            Name = "a hook on the copy does not reach the original",
            Level = "Strict",
            Expect = "the original keeps its behavior after hookfunction on the copy",
            Fix = "Hook the closure and not the proto. The copy and the original share one proto, so a patch in Proto->code changes both",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local Copy = Test:Type(Test.Target(Target), "function", `the copy of {v.Name}`)

                    Test:Differs(Copy, Target, `the copy of {v.Name}`)
                    Hooks.Replace(Test, Copy, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, Copy, 5, "new")
                    Closures.Gives(Test, `the results of the original, {v.Name}`, table.pack("old", 5), Target, 5)
                end
            end,
        },
        {
            Name = "a later setfenv does not reach the copy",
            Level = "Strict",
            Expect = "the copy keeps its environment when setfenv gives the original a new one",
            Fix = "Store the environment in the new closure. A copy that asks the original for its environment changes with it",
            Run = function(Test: Test)
                local Target = Closures.NewReader(5)
                local Copy = Test:Type(Test.Target(Target), "function", "the copy")

                setfenv(Target, {
                    _VERSION = 6,
                })
                Test:Equal(Target(), 6, "the global that the original reads")
                Closures.Gives(Test, "the global that the copy reads", table.pack(5), Copy)
            end,
        },
        {
            Name = "copy has the same debug information",
            Level = "Strict",
            Expect = "debug.info gives the same source, line, name and parameters for the copy of a Luau function and for the copy of string.reverse",
            Fix = "Use the proto of a Luau function, and copy c.debugname of a C function. A wrapper has its own line, its own name and other parameters",
            Run = function(Test: Test)
                local Reads: number = 0

                local function Target(First: unknown, Second: unknown, ...: any): ...any
                    Reads += 1

                    return First, Second, ...
                end

                for _, v: Function in { Target, Hooks.Method } do
                    local Copy = Test:Type(Test.Target(v), "function", "the copy")

                    Test:Same(
                        table.pack(debug.info(Copy, "slna")),
                        table.pack(debug.info(v, "slna")),
                        `debug.info(Copy, "slna") for {Test.Describe(v)}`
                    )
                end
            end,
        },
        {
            Name = "copy shares the upvalues",
            Level = "Strict",
            Expect = "a counter is common to the original and the copy: 1, 2, 3",
            Fix = "Copy the entries of l.uprefs with their UpVal pointers. If you make new UpVal objects, each function counts alone",
            Run = function(Test: Test)
                local Target = Closures.NewCounter()
                local Copy = Test:Type(Test.Target(Target), "function", "the copy")

                Test:Equal(Target(), 1, "the first count, from the original")
                Closures.Gives(Test, "the second count, from the copy", table.pack(2), Copy)
                Test:Equal(Target(), 3, "the third count, from the original")
            end,
        },
        {
            Name = "copy of pcall can yield",
            Level = "Strict",
            Expect = "a yield inside a copy of pcall stops the coroutine, and the resume gives true and the results",
            Fix = "Copy c.cont together with c.f. pcall has a continuation, and without it a yield raises an error. Roblox keeps both fields encoded, so use the accessors of the client",
            Run = function(Test: Test)
                local Copy = Test:Type(Test.Target(pcall), "function", "the copy of pcall")
                local Thread: thread = coroutine.create(function(): ...any
                    return Copy(function(): unknown
                        return (coroutine.yield("a"))
                    end)
                end)

                Test:Same(table.pack(coroutine.resume(Thread)), table.pack(true, "a"), "the values of the yield")
                Test:Same(
                    table.pack(coroutine.resume(Thread, "b")),
                    table.pack(true, true, "b"),
                    "the results after the resume"
                )
            end,
        },
        {
            Name = "copy of a newcclosure function can yield",
            Level = "Strict",
            Expect = "a yield inside the copy stops the coroutine, and the resume gives the results",
            Fix = "Copy c.cont, and add the copy to the wrapper map that the entry function and the continuation read",
            Run = function(Test: Test)
                local Wrapper = Closures.Wrap(Test, Closures.NewWaiter())

                Closures.WaitsOnce(Test, Test:Type(Test.Target(Wrapper), "function", "the copy"))
            end,
        },
        {
            Name = "copy of a hooked function runs the hook",
            Level = "Strict",
            Expect = "a copy that is made while the original has a hook gives the results of the hook",
            Fix = "The copy must do what the original does at this moment. If your C handler finds the hook by the Closure pointer, give the new pointer its own entry in the hook map",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, Target, 5, "new")
                    Closures.Gives(
                        Test,
                        `the results of a copy of {v.Name} with a hook`,
                        table.pack("new", 5),
                        Test:Type(Test.Target(Target), "function", `the copy of {v.Name} with a hook`),
                        5
                    )
                end
            end,
        },
        {
            Name = "copy of a native function gives the same error",
            Level = "Strict",
            Expect = "string.rep and its copy give the same error text for a wrong argument",
            Fix = "Copy c.debugname too. The Luau library puts the name of the running function into the text of the error",
            Run = function(Test: Test)
                local Copy: any = Test:Type(Test.Target(string.rep), "function", "the copy of string.rep")
                local _, Want: unknown = pcall(string.rep :: any)
                local Success: boolean, Got: unknown = pcall(Copy)

                Test:False(Success, "the copy accepts a call without arguments")
                Test:Equal(Got, Want, "the error of the copy")
            end,
        },
        {
            Name = "copies a copy and a method of the engine",
            Level = "Strict",
            Expect = "a copy of a copy gives the results of the first function, and a copy of game.IsA works as the method",
            Fix = "Read what the closure is now and not what your list of copies says. A method of the engine is a C closure with a continuation, so copy c.cont too",
            Run = function(Test: Test)
                local Label: string = Test:Random()
                local First = Test:Type(Test.Target(Closures.Echo(Label)), "function", "the first copy")
                local Second = Test:Type(Test.Target(First), "function", "the copy of the copy")
                local IsA: any = Test:Type(Test.Target(game.IsA), "function", "the copy of game.IsA")

                Closures.Gives(Test, "the results of the copy of the copy", table.pack(Label, 5), Second, 5)
                Closures.Gives(Test, "the result of the copy of game.IsA", table.pack(true), IsA, game, "DataModel")
            end,
        },
        {
            Name = "copies a function of the executor",
            Level = "Strict",
            Expect = "a copy of isfolder gives false for a folder that does not exist",
            Fix = "Your own functions can have upvalues, such as a pointer to the workspace. Copy c.upvals and nupvalues of each C closure",
            Run = function(Test: Test)
                local IsFolder = Test:Need("isfolder")
                local Copy =
                    Test:Type(Test:Runs("clonefunction for isfolder", Test.Target, IsFolder), "function", "the copy")

                Closures.Gives(Test, "the result of the copy of isfolder", table.pack(false), Copy, Test:Random(20))
            end,
        },
        {
            Name = "rejects values that are not functions",
            Level = "Strict",
            Expect = "a number, a string, a table and nil raise an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION)",
            Run = function(Test: Test)
                Closures.RejectsValues(Test, "clonefunction")
            end,
        },
        {
            Name = "the copy passes 1000 values",
            Level = "Strict",
            Expect = "1000 arguments reach the copy of each kind of function, and all of them come back",
            Fix = "Copy maxstacksize of the proto, or use the same proto. For a copy of a C function, call lua_checkstack before you push the arguments",
            Run = function(Test: Test)
                local Numbers: { number } = table.create(1000, 0)

                for Index: number in Numbers do
                    Numbers[Index] = Index
                end

                for _, v in Closures.Kinds(Test) do
                    local Copy =
                        Test:Runs(`clonefunction for {v.Name}`, Test.Target, v.Make(Test, Closures.Echo("first")))
                    local Results = table.pack(
                        Test:Runs(`a call of the copy of {v.Name} with 1000 arguments`, Copy, table.unpack(Numbers))
                    )

                    Test:Equal(Results.n, 1001, `the number of results of the copy of {v.Name}`)
                    Test:Equal(Results[1001], 1000, `the last number from the copy of {v.Name}`)
                end
            end,
        },
    },
}

return Definition
