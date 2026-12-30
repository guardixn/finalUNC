local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.setsafeenv">

local Definition: Types.Definition = {
    Name = "debug.setsafeenv",
    Category = "Debug",
    Tier = "Optional",
    Aliases = { "debug.setuntouched", "setuntouched" },
    Purpose = "Turns the fast access to globals on or off for an environment table",
    Signature = "debug.setsafeenv(Target: {[any]: any} | (...any) -> ...any | thread, Enabled: boolean): ()",
    Cases = {
        {
            Name = "changes what Luau does with the table",
            Level = "Core",
            Expect = "after true, a function with this environment calls the built-in math.abs, and after false it looks up math.abs in the environment",
            Fix = "Write argument 2 to the safeenv field of the Luau table, for example with lua_setsafeenv. The VM reads this byte before it uses a built-in function without a lookup",
            Run = function(Test: Test)
                local _, Space, UsesBuiltin = Debug.NewEnvironment(Test)

                for _, State: boolean in Values.Shuffle({ true, false, true, false }) do
                    Test.Target(Space, State)
                    Test:Equal(UsesBuiltin(), State, `whether Luau uses its own math.abs after {State}`)
                end
            end,
        },
        {
            Name = "debug.getsafeenv gives the new state",
            Level = "Strict",
            Expect = "debug.getsafeenv gives true after true, and false after false",
            Fix = "Read and write the same byte in both functions",
            Run = function(Test: Test)
                local Read, Space: ExecutorTypes.Table = Debug.FlagReader(Test), {}

                Test.Target(Space, true)
                Test:Equal(Read(Space), true, "the flag after true")
                Test.Target(Space, false)
                Test:Equal(Read(Space), false, "the flag after false")
            end,
        },
        {
            Name = "each table has its own flag",
            Level = "Strict",
            Expect = "a change of one table does not change another table",
            Fix = "Write the flag of the table in argument 1. Do not write the flag of the global table",
            Run = function(Test: Test)
                local Read = Debug.FlagReader(Test)
                local Red: ExecutorTypes.Table, Blue: ExecutorTypes.Table = {}, {}

                Test.Target(Red, true)
                Test.Target(Blue, false)
                Test:Equal(Read(Red), true, "the flag of the first table")
                Test:Equal(Read(Blue), false, "the flag of the second table")
            end,
        },
        {
            Name = "function stands for its environment",
            Level = "Strict",
            Expect = "a change through a function changes the flag of its environment table",
            Fix = "If argument 1 is a function, write safeenv of cl->env. A closure has no flag of its own",
            Run = function(Test: Test)
                local Read = Debug.FlagReader(Test)
                local Sample, Space = Debug.NewEnvironment(Test)
                local Success: boolean, Problem: unknown = pcall(Test.Target, Sample, true)

                if not Success and string.find(Test.TargetName, "untouched", 1, true) then
                    Test:Skip("this function accepts only tables, and some executors document it in this way")
                end

                Test:Equal(Success or Problem, true, "whether the call with a function finished without an error")
                Test:Equal(Read(Space), true, "the flag of the environment after true")
                Test.Target(Sample, false)
                Test:Equal(Read(Space), false, "the flag of the environment after false")
            end,
        },
        {
            Name = "flag is the one that Luau uses",
            Level = "Strict",
            Expect = "after debug.setsafeenv(Table, true), setfenv with that table turns the flag off again",
            Fix = "Read and write the safeenv byte of the real table. Do not keep the flags in a list of your own",
            Run = function(Test: Test)
                local Read = Debug.FlagReader(Test)
                local Sample, Space = Debug.NewEnvironment(Test)

                Test.Target(Space, true)
                setfenv(Sample, Space)
                Test:Equal(Read(Space), false, "the flag after setfenv")
            end,
        },
        {
            Name = "value that is not a boolean raises an error",
            Level = "Strict",
            Expect = 'the text "yes" as argument 2 raises an error',
            Fix = "Check argument 2 with luaL_checktype(L, 2, LUA_TBOOLEAN)",
            Run = function(Test: Test)
                Test:Rejects("a string as argument 2", Test.Target, {}, "yes")
            end,
        },
    },
}

return Definition
