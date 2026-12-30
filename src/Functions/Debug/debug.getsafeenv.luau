local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getsafeenv">

local Definition: Types.Definition = {
    Name = "debug.getsafeenv",
    Category = "Debug",
    Tier = "Optional",
    Aliases = { "debug.issafeenv", "debug.isuntouched", "isuntouched" },
    Purpose = "Tells if Luau may use its fast access to globals for an environment table",
    Signature = "debug.getsafeenv(Target: {[any]: any} | (...any) -> ...any | thread): boolean",
    Cases = {
        {
            Name = "tells what Luau does with the table",
            Level = "Core",
            Expect = "the result is true while a function with this environment calls the built-in math.abs, and false while it looks up math.abs in the environment",
            Fix = "Return the safeenv field of the Luau table with lua_pushboolean. The VM reads this byte before it uses a built-in function without a lookup. Do not return a constant or a value from a list of your own",
            Run = function(Test: Test)
                local Read, Write = Debug.FlagReader(Test), Test:Need("debug.setsafeenv")
                local _, Space, UsesBuiltin = Debug.NewEnvironment(Test)
                local Seen: { [boolean]: boolean } = {}

                for _, State: boolean in Values.Shuffle({ true, false, true, false }) do
                    Write(Space, State)

                    local Real: boolean = UsesBuiltin()

                    Seen[Real] = true
                    Test:Equal(Read(Space), Real, `the flag after debug.setsafeenv with {State}`)
                end

                if not Seen[true] or not Seen[false] then
                    Test:Skip("debug.setsafeenv does not change the flag. See its own result")
                end
            end,
        },
        {
            Name = "knows the states that Luau gives",
            Level = "Core",
            Expect = "exactly false for a new table, and exactly true for a function from a module of the game that just loaded",
            Fix = "Push the safeenv field with lua_pushboolean, because it is a byte. Luau makes each table with 0 and turns the flag on for the globals of each new script, until something calls getfenv or setfenv",
            Run = function(Test: Test)
                local Read = Debug.FlagReader(Test)

                Test:False(Read({}), "the flag of a new table")

                local _, Fresh = Debug.GameTwins(Test)
                local Success: boolean, State: unknown = pcall(Read, Fresh)

                if not Success and string.find(Test.TargetName, "untouched", 1, true) then
                    return
                end

                Test:True(State, "the flag of the environment of a new game function")
            end,
        },
        {
            Name = "each table has its own flag",
            Level = "Strict",
            Expect = "a table with true and a table with false keep their own values",
            Fix = "Read the flag of the table in argument 1. Do not read L->gt, the environment of the script that makes the call",
            Run = function(Test: Test)
                local Read, Write = Debug.FlagReader(Test), Test:Need("debug.setsafeenv")
                local Red: ExecutorTypes.Table, Blue: ExecutorTypes.Table = {}, {}

                Write(Red, true)
                Write(Blue, false)
                Test:Equal(Read(Red), true, "the flag of the first table")
                Test:Equal(Read(Blue), false, "the flag of the second table")
            end,
        },
        {
            Name = "function stands for its environment",
            Level = "Strict",
            Expect = "for a function, the result is the flag of its environment table",
            Fix = "If argument 1 is a function, read safeenv of cl->env",
            Run = function(Test: Test)
                local Read, Write = Debug.FlagReader(Test), Test:Need("debug.setsafeenv")
                local Sample, Space = Debug.NewEnvironment(Test)

                Write(Space, true)

                local Success: boolean, State: unknown = pcall(Read, Sample)

                if not Success and string.find(Test.TargetName, "untouched", 1, true) then
                    Test:Skip("this function accepts only tables, and some executors document it in this way")
                end

                Test:Equal(State, true, "the flag after true")
                Write(Space, false)
                Test:Equal(Read(Sample), false, "the flag after false")
            end,
        },
    },
}

return Definition
