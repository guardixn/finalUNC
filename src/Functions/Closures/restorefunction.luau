local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"restorefunction">
type Function = ExecutorTypes.Function

local function CheckPair(Test: Test, Kind: Closures.Kind, Hook: Closures.HookKind): ()
    local Pair: string = `{Kind.Name} with {Hook.Name}`
    local Target = Kind.Make(Test, Closures.Echo("old"))
    local Input: number = Closures.PairInput

    Hooks.Replace(Test, Target, Hook.Make(Test))
    Hooks.NeedResult(Test, Target, Input, Hook.Results[1])
    Test:Runs(`restorefunction for {Pair}`, Test.Target, Target)
    Closures.Gives(Test, `the results of {Pair} after the restore`, table.pack("old", Input), Target, Input)
end

local Definition: Types.Definition = {
    Name = "restorefunction",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "restorefunc", "restoreclosure" },
    Lane = "Hooks",
    Purpose = "Removes every hook from a function, so it runs its first original code again",
    Signature = "restorefunction(Target: (...any) -> ...any): ()",
    Cases = Proof.BeforeEach(Hooks.Prove, {
        {
            Name = "the VM runs the original again",
            Level = "Core",
            Expect = "Text:reverse() gives the reversed text again after a hook on string.reverse and a restore",
            Fix = "Write the old c.f and c.cont back into the Closure object. For Text:reverse(), the VM reads the function from the metatable of strings, so a new function in a table does not reach this call",
            Run = function(Test: Test)
                local Trap = Hooks.SetTrap(Test)

                Test:Runs("restorefunction for string.reverse", Test.Target, Hooks.Method)
                Test:Equal(Trap.Read(), Trap.Plain, "the result of Text:reverse() after the restore")
            end,
        },
        {
            Name = "removes a hook",
            Level = "Core",
            Expect = "a Luau function and a C function give their old results again, after a Luau hook and after a C hook",
            Fix = "Write back the entry point that the target had before the first hook. For a C function, put c.f and c.cont back together and leave c.upvals alone",
            Run = function(Test: Test)
                for _, v in { Closures.Luau, Closures.Native } do
                    CheckPair(Test, v, Closures.LuauHook)
                    CheckPair(Test, v, Closures.NativeHook)
                end
            end,
        },
        {
            Name = "works with newcclosure functions",
            Level = "Core",
            Expect = "a newcclosure target runs its wrapped function again, and each type of target loses a newcclosure hook",
            Fix = "Put the old entry back in the wrapper map, not only c.f. Without its entry, the generic newcclosure handler runs the hook or finds nothing",
            Run = function(Test: Test)
                CheckPair(Test, Closures.Luau, Closures.WrappedHook)
                CheckPair(Test, Closures.Native, Closures.WrappedHook)
                CheckPair(Test, Closures.Wrapped, Closures.LuauHook)
                CheckPair(Test, Closures.Wrapped, Closures.NativeHook)
                CheckPair(Test, Closures.Wrapped, Closures.WrappedHook)
            end,
        },
        {
            Name = "removes all hooks at once",
            Level = "Core",
            Expect = "one call after three hooks brings back the first original function",
            Fix = "Save the state of the target only when it has no entry in the hook map yet. If each hook overwrites the saved state, one restore goes back only one step",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    for Index = 1, 3 do
                        Hooks.Replace(Test, Target, Closures.NewHook(`hook {Index}`))
                        Hooks.NeedResult(Test, Target, 5, `hook {Index}`)
                    end

                    Test:Runs(`restorefunction for {v.Name} with three hooks`, Test.Target, Target)
                    Closures.Gives(Test, `the results of {v.Name} after one restore`, table.pack("old", 5), Target, 5)
                end
            end,
        },
        {
            Name = "works again and again",
            Level = "Core",
            Expect = "ten rounds of hook and restore on one function give the right result each time",
            Fix = "Delete the entry of the target from the hook map on each restore. An entry that stays makes the next hook save a wrong original",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    for Round = 1, 10 do
                        Hooks.Replace(Test, Target, Closures.NewHook("new"))

                        if Round == 1 then
                            Hooks.NeedResult(Test, Target, 5, "new")
                        end

                        Closures.Gives(
                            Test,
                            `the results of {v.Name} with the hook of round {Round}`,
                            table.pack("new", 5),
                            Target,
                            5
                        )
                        Test:Runs(`restorefunction for {v.Name} in round {Round}`, Test.Target, Target)
                        Closures.Gives(
                            Test,
                            `the results of {v.Name} after the restore of round {Round}`,
                            table.pack("old", 5),
                            Target,
                            5
                        )
                    end
                end
            end,
        },
        {
            Name = "restores only the given function",
            Level = "Core",
            Expect = "a second function with the same hook stays hooked",
            Fix = "Use the Closure pointer of the target as the key of the hook map. A key that comes from the hook, the proto or the C function removes other hooks too",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local First = v.Make(Test, Closures.Echo("first"))
                    local Second = v.Make(Test, Closures.Echo("second"))
                    local Hook = Closures.NewHook("new")

                    Hooks.Replace(Test, First, Hook)
                    Hooks.Replace(Test, Second, Hook)
                    Hooks.NeedResult(Test, First, 5, "new")
                    Hooks.NeedResult(Test, Second, 5, "new")
                    Test:Runs(`restorefunction for {v.Name}`, Test.Target, First)
                    Closures.Gives(
                        Test,
                        `the results of the restored target, {v.Name}`,
                        table.pack("first", 5),
                        First,
                        5
                    )
                    Closures.Gives(
                        Test,
                        `the results of the target that is still hooked, {v.Name}`,
                        table.pack("new", 5),
                        Second,
                        5
                    )
                end
            end,
        },
        {
            Name = "raises an error without a hook",
            Level = "Strict",
            Expect = "a function that never had a hook gives an error, as the sUNC docs say, and the function still works",
            Fix = "Look up the target in the hook map first and call luaL_error when it has no entry. A silent return hides mistakes in scripts",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    Test:Rejects(`restorefunction for {v.Name} that never had a hook`, Test.Target, Target)
                    Closures.Gives(Test, `the results of {v.Name} after the error`, table.pack("old", 5), Target, 5)
                end
            end,
        },
        {
            Name = "a second restore changes nothing",
            Level = "Strict",
            Expect = "a second restore acts like a restore of a function that never had a hook, and the target keeps its old behavior",
            Fix = "Remove the map entry on a restore. If you restore with a hook to the original, the entry stays and the target keeps an extra layer",
            Run = function(Test: Test)
                local HasNoError: boolean = pcall(Test.Target, Closures.Echo("never hooked"))

                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, Target, 5, "new")
                    Test:Runs(`the first restorefunction for {v.Name}`, Test.Target, Target)
                    Test:Equal(
                        (pcall(Test.Target, Target)),
                        HasNoError,
                        `whether the second restorefunction for {v.Name} works`
                    )
                    Closures.Gives(Test, `the results of {v.Name} after both calls`, table.pack("old", 5), Target, 5)
                end
            end,
        },
        {
            Name = "keeps the live upvalues",
            Level = "Strict",
            Expect = "a counter that the original changed during the hook goes on from its last value",
            Fix = "Do not save and write back upvalue values. Leave the UpVal pointers in the target, so all functions that share them see one value",
            Run = function(Test: Test)
                local Target, Read = Closures.NewCounter()

                Test:Equal(Target(), 1, "the count before the hook")

                local Original = Hooks.Replace(Test, Target, function(): string
                    return "new"
                end)

                Hooks.NeedResult(Test, Target, nil, "new")
                Hooks.NeedResult(Test, Original, nil, 2)
                Test:Runs("restorefunction for the counter", Test.Target, Target)
                Closures.Gives(Test, "the count from the restored function", table.pack(3), Target)
                Test:Equal(Read(), 3, "the count that another function reads")
            end,
        },
        {
            Name = "brings back the debug information",
            Level = "Strict",
            Expect = 'debug.info(Target, "slna") gives the same values as before the hook',
            Fix = "Restore the proto of a Luau target, or c.debugname and isC of a C target. Save these fields once, before the first hook",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local function Target(First: unknown, ...: any): ...any
                        return v, First, ...
                    end

                    local Function = v.Make(Test, Target)
                    local Before = table.pack(debug.info(Function, "slna"))

                    Hooks.Replace(Test, Function, Closures.Natives.Absolute)
                    Hooks.Replace(Test, Function, function(): string
                        return "new"
                    end)

                    Hooks.NeedResult(Test, Function, 5, "new")
                    Test:Runs(`restorefunction for {v.Name}`, Test.Target, Function)
                    Test:Same(
                        table.pack(debug.info(Function, "slna")),
                        Before,
                        `debug.info of {v.Name} after the restore`
                    )
                end
            end,
        },
        {
            Name = "every original still works",
            Level = "Strict",
            Expect = "after the restore, the first original runs the real function and the second original runs the first hook",
            Fix = "Do not free the saved closures on a restore. Scripts can keep the originals, so let the garbage collector decide",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local First = Hooks.Replace(Test, Target, Closures.NewHook("hook 1"))
                    local Second = Hooks.Replace(Test, Target, Closures.NewHook("hook 2"))

                    Hooks.NeedResult(Test, First, 5, "old")
                    Hooks.NeedResult(Test, Second, 5, "hook 1")
                    Test:Runs(`restorefunction for {v.Name}`, Test.Target, Target)
                    Closures.Gives(
                        Test,
                        `the results of the first original of {v.Name}`,
                        table.pack("old", 5),
                        First,
                        5
                    )
                    Closures.Gives(
                        Test,
                        `the results of the second original of {v.Name}`,
                        table.pack("hook 1", 5),
                        Second,
                        5
                    )
                end
            end,
        },
        {
            Name = "works from inside the hook",
            Level = "Strict",
            Expect = "a hook that restores its own target still returns its values, and the next call runs the original",
            Fix = "The hook is on the call stack at this moment. Do not free the hook, its stub or its map entry data while a CallInfo uses it, and do not touch its upvalues",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target, Fixed: { string } = v.Make(Test, Closures.Echo("old")), { "fixed" }
                    local State = {
                        Restore = Test.Target,
                        Target = Target,
                        Fixed = Fixed,
                        HasRun = false,
                    }

                    Hooks.Replace(Test, Target, function(): ...any
                        State.HasRun = true
                        State.Restore(State.Target)

                        return State.Fixed, "tail"
                    end)

                    local Results = table.pack(Test:Runs(`the call of the hook that restores {v.Name}`, Target))

                    if not State.HasRun then
                        Test:Skip("this check also needs a hookfunction that works")
                    end

                    Test:Same(Results, table.pack(Fixed, "tail"), `the results of the hook that restores {v.Name}`)
                    Closures.Gives(Test, `the results of {v.Name} in the next call`, table.pack("old", 5), Target, 5)
                end
            end,
        },
        {
            Name = "a waiting hook can finish",
            Level = "Strict",
            Expect = "a thread that waits in the hook during the restore gets its results when it goes on",
            Fix = "On a resume, the VM calls the c.cont that the closure has at that moment. Keep a continuation that can finish the old frame, and keep the hook alive until the frame ends",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Target = v.Make(Test, Closures.Echo("old"))
                    local State: { [string]: any } = {
                        Fixed = { "fixed" },
                    }

                    local Thread: thread = coroutine.create(function(): ...any
                        return Target()
                    end)

                    State.Original = Hooks.Replace(Test, Target, function(): ...any
                        local Answer = coroutine.yield("in the hook")

                        return State.Fixed, Answer, State.Original()
                    end)

                    local Success: boolean, Place = coroutine.resume(Thread)

                    if not Success or Place ~= "in the hook" then
                        Test:Skip("this check also needs a hookfunction that works with hooks that yield")
                    end

                    Test:Runs(`restorefunction for {v.Name} while a thread waits in the hook`, Test.Target, Target)
                    Closures.Gives(Test, `the results of a new call of {v.Name}`, table.pack("old", 5), Target, 5)
                    Test:Same(
                        table.pack(coroutine.resume(Thread, 9)),
                        table.pack(true, State.Fixed, 9, "old"),
                        `the results of the thread that waited in the hook of {v.Name}`
                    )
                end
            end,
        },
        {
            Name = "a builtin is native again",
            Level = "Strict",
            Expect = "a copy of math.frexp gives its own results and its own error text again",
            Fix = "Put c.f, c.cont and c.debugname of the target back. luaL_argerror reads the name in the error text from c.debugname of the running closure",
            Run = function(Test: Test)
                local Split = Closures.Copy(Test, Closures.Natives.Split)
                local Works: boolean, Before: unknown = pcall(Split, {})

                if Works or not pcall(Split, 8) then
                    Test:Skip("this check also needs a clonefunction that works with C functions")
                end

                Hooks.Replace(Test, Split, Closures.NewHook("new"))
                Hooks.NeedResult(Test, Split, 8, "new")
                Test:Runs("restorefunction for the copy of math.frexp", Test.Target, Split)
                Closures.Gives(Test, "the results of the copy of math.frexp for 8", table.pack(0.5, 4), Split, 8)
                Test:Equal(
                    Test:Rejects("the copy of math.frexp with a table", Split, {}),
                    Before,
                    "the error text of the copy of math.frexp"
                )
            end,
        },
        {
            Name = "two functions that hook each other go back",
            Level = "Strict",
            Expect = "after A gets the hook B and B gets the hook A, a restore of both gives each one its own result",
            Fix = "Save the first code of each closure at its first hook. If the second hook reads the code of A at that moment, it saves the hook as the original of B",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local First, Second = v.Make(Test, Closures.Echo("first")), v.Make(Test, Closures.Echo("second"))

                    for _, Pair in { { First, Second }, { Second, First }, { Second, First } } do
                        Hooks.Replace(Test, Pair[1], Pair[2])
                    end

                    Test:Runs(`restorefunction for the first function, {v.Name}`, Test.Target, First)
                    Test:Runs(`restorefunction for the second function, {v.Name}`, Test.Target, Second)
                    Closures.Gives(
                        Test,
                        `the results of the first function, {v.Name}`,
                        table.pack("first", 1),
                        First,
                        1
                    )
                    Closures.Gives(
                        Test,
                        `the results of the second function, {v.Name}`,
                        table.pack("second", 1),
                        Second,
                        1
                    )
                end
            end,
        },
        {
            Name = "rejects values that are not functions",
            Level = "Strict",
            Expect = "a number, a string, a table and nil raise an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION)",
            Run = function(Test: Test)
                Closures.RejectsValues(Test, "restorefunction")
            end,
        },
        {
            Name = "a game script gets the old result back",
            Level = "Core",
            Expect = "a game script calls its own function and gets the text of the hook, and after restorefunction the old text",
            Fix = "Undo the change in the Closure object itself. Then every script that holds the function runs the original again",
            Run = function(Test: Test)
                local Sealed, Text: string = Judge.Sealed(Test), Judge.Mark(Test, "HookFunction")

                Hooks.Replace(Test, Sealed.Function, Closures.NewAnswer(Test, Text))
                Test:True(Judge.Seen(Test, "HookFunction"), "whether the game script gets the text of the hook")
                Test:Runs("restorefunction", Test.Target, Sealed.Function)
                Test:False(Judge.Seen(Test, "HookFunction"), "whether the game script still gets the text of the hook")
            end,
        },
    }),
}

return Definition
