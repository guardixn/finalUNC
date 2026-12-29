local Closures = require("@finalUNC/Support/Closures")
local Hooks = require("@finalUNC/Support/Hooks")
local Memory = require("@finalUNC/Support/Memory")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isfunctionhooked">

local function DropHooked(Test: Test): ()
    local Replace = Hooks.Need(Test)

    for _ = 1, 200 do
        pcall(Replace, Closures.Echo("old"), Closures.NewHook("new"))
    end
end

local Definition: Types.Definition = {
    Name = "isfunctionhooked",
    Category = "Closures",
    Tier = "Extended",
    Lane = "Hooks",
    Purpose = "Tells whether a function has a hook at this moment",
    Signature = "isfunctionhooked(Target: (...any) -> ...any): boolean",
    Cases = Proof.BeforeEach(Hooks.Need, {
        {
            Name = "false for a function without a hook",
            Level = "Core",
            Expect = "false for a Luau function, a C function and a newcclosure function that never had a hook",
            Fix = "Look up the Closure pointer in the hook map and push a boolean. Do not return nil when there is no entry",
            Run = function(Test: Test)
                for _, v: any in Closures.Kinds(Test) do
                    Test:False(
                        Test.Target(v.Make(Test, Closures.Echo("old"))),
                        `the result for {v.Name} without a hook`
                    )
                end
            end,
        },
        {
            Name = "knows a hook that the VM runs",
            Level = "Core",
            Expect = "true for string.reverse while Text:reverse() gives the result of a hook, and false when restorefunction has removed the hook",
            Fix = "Read the same record that hookfunction and restorefunction change. A second list goes out of step with the real state of the Closure",
            Run = function(Test: Test)
                local Restore = Test:Need("restorefunction")
                local Trap = Hooks.SetTrap(Test)
                local During = Test.Target(Hooks.Method)

                if not pcall(Restore, Hooks.Method) or Trap.Read() ~= Trap.Plain then
                    Test:Skip("this check also needs a restorefunction that works")
                end

                Test:True(During, "the result for string.reverse with a hook")
                Test:False(Test.Target(Hooks.Method), "the result for string.reverse after the restore")
            end,
        },
        {
            Name = "true after a hook",
            Level = "Core",
            Expect = "true for each type of function after hookfunction",
            Fix = "Write to the same map in every path of hookfunction. The paths for Luau, C and newcclosure targets are often separate, and one of them does not register the hook",
            Run = function(Test: Test)
                for _, v: any in Closures.Kinds(Test) do
                    local Target: (...any) -> ...any = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, Target, 5, "new")
                    Test:True(Test.Target(Target), `the result for {v.Name} with a hook`)
                end
            end,
        },
        {
            Name = "false after a restore",
            Level = "Core",
            Expect = "false again after restorefunction, also when the function had two hooks",
            Fix = "Delete the complete entry of the target in restorefunction, not only the last hook of the chain",
            Run = function(Test: Test)
                local Restore = Test:Need("restorefunction")

                for _, v: any in Closures.Kinds(Test) do
                    local Target: (...any) -> ...any = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("hook 1"))
                    Hooks.Replace(Test, Target, Closures.NewHook("hook 2"))

                    if not pcall(Restore, Target) or (Target(5)) ~= "old" then
                        Test:Skip("this check also needs a restorefunction that works")
                    end

                    Test:False(Test.Target(Target), `the result for {v.Name} after the restore`)
                end
            end,
        },
        {
            Name = "true with two hooks",
            Level = "Strict",
            Expect = "true after a second hook on the same function",
            Fix = "Set the state on a hook, do not toggle it. If the second hook replaces the entry, keep it marked as hooked",
            Run = function(Test: Test)
                for _, v: any in Closures.Kinds(Test) do
                    local Target: (...any) -> ...any = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Target, Closures.NewHook("hook 1"))
                    Hooks.Replace(Test, Target, Closures.NewHook("hook 2"))
                    Hooks.NeedResult(Test, Target, 5, "hook 2")
                    Test:True(Test.Target(Target), `the result for {v.Name} with two hooks`)
                end
            end,
        },
        {
            Name = "only the target counts as hooked",
            Level = "Strict",
            Expect = "false for the hook function and for a second function from the same source line",
            Fix = "Use the Closure pointer as the key. A key from the proto or from the C function pointer marks all similar functions",
            Run = function(Test: Test)
                for _, v: any in Closures.Kinds(Test) do
                    local Target: (...any) -> ...any = v.Make(Test, Closures.Echo("old"))
                    local Sibling: (...any) -> ...any = v.Make(Test, Closures.Echo("sibling"))
                    local Hook: (...any) -> ...any = Closures.NewHook("new")

                    Hooks.Replace(Test, Target, Hook)
                    Hooks.NeedResult(Test, Target, 5, "new")
                    Test:False(Test.Target(Hook), "the result for the hook function")
                    Test:False(Test.Target(Sibling), `the result for a second function like {v.Name}`)
                end
            end,
        },
        {
            Name = "false after a hook that failed",
            Level = "Strict",
            Expect = "false when hookfunction raised an error because of a bad hook argument",
            Fix = "In hookfunction, check all arguments first and write to the hook map last",
            Run = function(Test: Test)
                local Target: (...any) -> ...any = Closures.Echo("old")

                if pcall(Hooks.Need(Test), Target, 1) then
                    Hooks.Restore(Target)
                    Test:Skip("this check needs a hookfunction that rejects a number as the hook")
                end

                Test:False(Test.Target(Target), "the result after the failed hook")
            end,
        },
        {
            Name = "new functions do not inherit a hook",
            Level = "Strict",
            Expect = "after 200 hooked functions are gone and their memory is free, none of 2000 new functions counts as hooked",
            Fix = "The allocator uses the address of a dead closure again. Remove the map entry when the collector frees the closure, or hold a reference to the target while it is hooked",
            Run = function(Test: Test)
                local Wrong: number = 0

                DropHooked(Test)
                Memory.Collect(Test)

                for _ = 1, 1000 do
                    for _, v: (...any) -> ...any in { Closures.Echo("free"), Closures.NewHook("free") } do
                        if Test.Target(v) ~= false then
                            Wrong += 1
                        end
                    end
                end

                Test:Equal(Wrong, 0, "the number of new functions that count as hooked")
            end,
        },
        {
            Name = "never true for other values",
            Level = "Strict",
            Expect = "false or an error for nil, a number, a string and a table",
            Fix = "Check the type with luaL_checktype(L, 1, LUA_TFUNCTION) before you look for an entry. Most executors raise the error. A plain false is also correct",
            Run = function(Test: Test)
                Closures.NeverTrue(Test)
            end,
        },
    }),
}

return Definition
