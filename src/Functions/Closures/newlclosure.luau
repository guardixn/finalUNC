local Closures = require("@finalUNC/Support/Closures")
local Hooks = require("@finalUNC/Support/Hooks")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"newlclosure">

local function Wrap(Test: Test, Body: (...any) -> ...any, What: string?): (...any) -> ...any
    return Test:Type(
        Test:Runs(`newlclosure with {What or "a Luau function"}`, Test.Target, Body),
        "function",
        "the return value of newlclosure"
    )
end

local Definition: Types.Definition = {
    Name = "newlclosure",
    Category = "Closures",
    Tier = "Extended",
    Aliases = { "new_l_closure", "newlc" },
    Purpose = "Wraps any function in a new Luau closure that calls it",
    Signature = "newlclosure<A..., R...>(Target: (A...) -> R..., Name: string?): (A...) -> R...",
    Cases = {
        {
            Name = "turns a C function into a Luau function",
            Level = "Core",
            Expect = "the wrapper of math.abs is a Luau function and gives the results of math.abs",
            Fix = "Build a real proto and a Luau closure for it. If you set isC to 0 on a copy of a C closure, the VM reads the C fields of the union as a Proto and crashes",
            Run = function(Test: Test)
                local Wrapped: (...any) -> ...any = Wrap(Test, Closures.Natives.Absolute, "math.abs")
                local IsLuau = Test:Find("islclosure")

                Test:Differs(debug.info(Wrapped, "s"), "[C]", "the source of the wrapper")
                Closures.Gives(Test, "the results of the wrapper for -5", table.pack(5), Wrapped, -5)

                if type(IsLuau) == "function" then
                    Test:True(IsLuau(Wrapped), "islclosure for the wrapper")
                end
            end,
        },
        {
            Name = "makes a new function",
            Level = "Core",
            Expect = "the wrapper of a Luau function is not the function itself",
            Fix = "Make a wrapper for Luau functions too. Scripts use it to get a function without upvalues, so do not return the input",
            Run = function(Test: Test)
                local Target: (...any) -> ...any = Closures.Echo("value")

                Test:Differs(Wrap(Test, Target), Target, "the wrapper of a Luau function")
            end,
        },
        {
            Name = "passes all values",
            Level = "Core",
            Expect = "each argument and each result goes through for a Luau function, a C function and a newcclosure function, with nil at the end and with no values",
            Fix = "The stub must be vararg: PREPVARARGS, LOADK, GETVARARGS, CALL and RETURN with open counts. A fixed number of parameters or results loses values",
            Run = function(Test: Test)
                for _, v: any in Closures.Kinds(Test) do
                    local Wrapped: (...any) -> ...any = Wrap(Test, v.Make(Test, Closures.Echo("value")), v.Name)

                    Closures.Gives(
                        Test,
                        `the results for (nil, 2, nil) from the wrapper of {v.Name}`,
                        table.pack("value", nil, 2, nil),
                        Wrapped,
                        nil,
                        2,
                        nil
                    )
                    Closures.Gives(
                        Test,
                        `the results without arguments from the wrapper of {v.Name}`,
                        table.pack("value"),
                        Wrapped
                    )
                end
            end,
        },
        {
            Name = "hides the upvalues of its target",
            Level = "Strict",
            Expect = "debug.getupvalues gives an empty table, or a table with only the wrapped function",
            Fix = "Put the target in the constant table of the stub proto and set nups to 0. A stub that captures the target is also correct. A clone of the target is not, because it shows all captured values",
            Run = function(Test: Test)
                local GetUpvalues = Test:Need("debug.getupvalues")
                local Target: (...any) -> ...any = Closures.Echo("value")
                local Found = Test:Runs("debug.getupvalues with the wrapper", GetUpvalues, Wrap(Test, Target))

                Test:Type(Found, "table", "the upvalues of the wrapper")

                for _, v: any in next, Found do
                    Test:Equal(v, Target, "an upvalue of the wrapper")
                end
            end,
        },
        {
            Name = "removes the upvalue limit of hookfunction",
            Level = "Strict",
            Expect = "a Luau function accepts the wrapper of a hook that has five upvalues",
            Fix = "Let the wrapper hold at most the target itself, so hookfunction does not count the upvalues of the function inside",
            Run = function(Test: Test)
                local Replace = Test:Need("hookfunction")
                local Target: (...any) -> ...any = Closures.Echo("old")
                local Probe: (...any) -> ...any = Closures.Echo("old")

                Hooks.Replace(Test, Probe, function(): string
                    return "new"
                end)
                Hooks.NeedResult(Test, Probe, 5, "new")
                Test:Defer(function()
                    Hooks.Restore(Target)
                end)
                Test:Runs(
                    "hookfunction with the wrapper as the hook",
                    Replace,
                    Target,
                    Wrap(Test, Closures.NewSum(1, 2, 4, 8, 16))
                )
                Closures.Gives(Test, "the sum of the five upvalues of the hook", table.pack(31), Target)
            end,
        },
        {
            Name = "a yield goes through",
            Level = "Strict",
            Expect = "a yield in the wrapped function stops the coroutine of the caller, and the resume gives the results",
            Fix = "Call the target with a normal CALL instruction. It adds no C boundary, so yields work without more code",
            Run = function(Test: Test)
                Closures.WaitsOnce(Test, Wrap(Test, Closures.NewWaiter()))
            end,
        },
        {
            Name = "error values stay the same",
            Level = "Strict",
            Expect = "a table that the wrapped function raises arrives as the same table",
            Fix = "Do not catch the error in the wrapper. A pcall and a new error change tables or add a position",
            Run = function(Test: Test)
                local Object: { any } = {}

                Test:Equal(
                    Test:Rejects(
                        "the wrapper of a function that raises a table",
                        Wrap(Test, function(): never
                            error(Object)
                        end)
                    ),
                    Object,
                    "the error value"
                )
            end,
        },
        {
            Name = "the wrapped function stays alive",
            Level = "Strict",
            Expect = "after a garbage collection, 200 wrappers still return the values of their own functions",
            Fix = "The collector marks functions in the constant table of a proto. Store the target there with a write barrier (luaC_objbarrier), and not as a raw pointer in the code",
            Run = function(Test: Test)
                Closures.KeepsFunctions(Test, Wrap)
            end,
        },
        {
            Name = "uses the given name",
            Level = "Strict",
            Expect = "debug.info shows the second argument as the name or the source of the wrapper. An executor without this argument skips the check",
            Fix = "Write the name to debugname of the stub proto as an interned string, with a write barrier. Give each wrapper its own proto, or all wrappers share the last name",
            Run = function(Test: Test)
                Closures.UsesName(Test, "newlclosure")
            end,
        },
        {
            Name = "rejects values that are not functions",
            Level = "Strict",
            Expect = "a number, a string, a table and nil raise an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION) when newlclosure runs, not at the first call of the wrapper",
            Run = function(Test: Test)
                Closures.RejectsValues(Test, "newlclosure")
            end,
        },
    },
}

return Definition
