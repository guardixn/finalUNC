local Compile = require("@finalUNC/Support/Closures/Compile")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getgenv">

local Checked: { string } = {
    "isreadonly",
    "setreadonly",
    "iscclosure",
    "islclosure",
    "clonefunction",
    "getsenv",
    "isscriptable",
    "gethiddenproperty",
    "debug.getconstants",
    "debug.getupvalues",
    "debug.getprotos",
}

local Definition: Types.Definition = {
    Name = "getgenv",
    Category = "Environment",
    Tier = "Standard",
    Purpose = "Returns the global table that all scripts and threads of the executor share",
    Signature = "getgenv(): {[any]: any}",
    Cases = {
        {
            Name = "gives the same table in every thread",
            Level = "Core",
            Expect = "each call returns the same table, also in a coroutine and in a new task",
            Fix = "Keep one table in a registry reference and push that reference. Do not make or copy a table for each call, and do not push the globals of the calling thread",
            Run = function(Test: Test)
                local Shared = Test:Type(Test.Target(), "table", "the return value")
                local InCoroutine: unknown, InTask: unknown = nil, nil

                coroutine.wrap(function(): ()
                    InCoroutine = Test.Target()
                end)()
                task.spawn(function()
                    InTask = Test.Target()
                end)

                Test:Equal(Test.Target(), Shared, "the result of a second call")
                Test:Equal(InCoroutine, Shared, "the result in a coroutine")
                Test:Equal(InTask, Shared, "the result in a new task")
            end,
        },
        {
            Name = "a written value becomes a global",
            Level = "Core",
            Expect = "a value that a script writes to the table is a global of that script at once, and it is gone after the script writes nil",
            Fix = "Give the environment of each script a metatable with __index = the shared table. A copy of the shared table at the start of the script does not see later writes",
            Run = function(Test: Test)
                local Key: string, Value: string = Values.RandomName(), Test:Random()

                Test:Defer(function()
                    Test.Target()[Key] = nil
                end)

                Test.Target()[Key] = Value
                Test:Equal(getfenv()[Key], Value, "the global after the write")

                Test.Target()[Key] = nil
                Test:Equal(getfenv()[Key], nil, "the global after the value was set to nil")
            end,
        },
        {
            Name = "a loadstring chunk sees a written value",
            Level = "Core",
            Expect = "code from loadstring reads the shared value as a plain global",
            Fix = "Give the function that loadstring returns an environment that inherits from the shared table, not from the globals of the game",
            Run = function(Test: Test)
                local Key: string, Value: string = Values.RandomName(), Test:Random()

                Test:Defer(function()
                    Test.Target()[Key] = nil
                end)

                Test.Target()[Key] = Value
                Test:Equal(Compile.Need(Test, `return {Key}`)(), Value, "the global in the loadstring chunk")
            end,
        },
        {
            Name = "loaded code sees a changed value",
            Level = "Strict",
            Expect = "a function that was loaded while the global had an old value reads the new value after a change",
            Fix = "Clear the safeenv flag of each script environment (lua_setsafeenv with 0). With the flag on, luau_load resolves GETIMPORT when the code loads, so a loop such as `while Enabled do` never sees a change that another script makes",
            Run = function(Test: Test)
                local Key: string = Values.RandomName()

                Test:Defer(function()
                    Test.Target()[Key] = nil
                end)

                Test.Target()[Key] = "first"

                local Chunk = Compile.Need(Test, `return {Key}`)

                Test.Target()[Key] = "second"
                Test:Equal(Chunk(), "second", "the global that the loaded function reads")
            end,
        },
        {
            Name = "globals of a script stay out",
            Level = "Strict",
            Expect = "a global that a script sets for itself is not in the shared table",
            Fix = "Do not run scripts directly in the shared table. Call luaL_sandboxthread on each script thread, so the script writes to its own table and only reads fall through",
            Run = function(Test: Test)
                local Key: string = Values.RandomName()

                Test:Defer(function()
                    getfenv()[Key] = nil
                end)

                getfenv()[Key] = 1
                Test:Equal(Test.Target()[Key], nil, "the script global in the shared table")
            end,
        },
        {
            Name = "a script global hides the shared value",
            Level = "Strict",
            Expect = "the script reads its own value while it has one, and reads the shared value again after it removes its own",
            Fix = "Resolve globals in this order: the table of the script first, then __index to the shared table. Do not copy a shared value into the script table when the script reads it",
            Run = function(Test: Test)
                local Key: string = Values.RandomName()

                Test:Defer(function()
                    Test.Target()[Key], getfenv()[Key] = nil, nil
                end)

                Test.Target()[Key] = "shared"
                Test:Equal(getfenv()[Key], "shared", "the global before the script sets its own")

                getfenv()[Key] = "own"
                Test:Equal(getfenv()[Key], "own", "the global while the script has its own value")
                Test:Equal(Test.Target()[Key], "shared", "the shared value while the script has its own value")

                getfenv()[Key] = nil
                Test:Equal(getfenv()[Key], "shared", "the global after the script removed its own value")
            end,
        },
        {
            Name = "has the executor functions and the Roblox globals",
            Level = "Strict",
            Expect = "getgenv and game can both be read through the table",
            Fix = "Register the executor functions in the shared table, and give that table a metatable with __index = the globals of the game",
            Run = function(Test: Test)
                Test:Type(Test.Target()[Test.TargetName], "function", `{Test.TargetName} in the shared table`)
                Test:Equal(Test.Target().game, game, "game in the shared table")
            end,
        },
        {
            Name = "is a table that rawget and next can read",
            Level = "Strict",
            Expect = "rawget gives a written value, and a loop with next finds its key exactly one time",
            Fix = "Return the table that holds the values. An empty proxy with __index and __newindex works for normal reads, but script hubs also use rawget and next on the result",
            Run = function(Test: Test)
                local Key: string, Value: string = Values.RandomName(), Test:Random()
                local Shared = Test:Type(Test.Target(), "table", "the return value")
                local Count: number = 0

                Test:Defer(function()
                    Test.Target()[Key] = nil
                end)

                Shared[Key] = Value
                Test:Equal(rawget(Shared, Key), Value, "the result of rawget for the written key")

                for Name: unknown in next, Shared do
                    if Name == Key then
                        Count += 1
                    end
                end

                Test:Equal(Count, 1, "how often next gives the written key")

                if rawget(Shared, Test.TargetName) == nil then
                    Test:Note("rawget does not find the executor functions here, and some script hubs use it")
                end
            end,
        },
        {
            Name = "errors of its functions name the script",
            Level = "Strict",
            Expect = "if the error of an executor function starts with a position, it is the position of the script that made the wrong call",
            Fix = "Register C functions, so luaL_error adds the line of the caller. If a function is written in Luau, check the arguments and call error with level 2, because level 1 shows the file and the line of the executor",
            Run = function(Test: Test)
                local Code: string =
                    `local Action = ... local Result = Action("{Values.RandomName()}", "{Values.RandomName()}") return Result`
                local Call = Compile.Need(Test, Code, `={Values.RandomName()}`)
                local Wrong: { string }, Count: number = {}, 0

                for _, v: string in Checked do
                    local Action = Test:Has(v)
                    local Success: boolean, Problem: unknown = pcall(Call, Action)

                    if Action == nil or Success or type(Problem) ~= "string" then
                        continue
                    end

                    local Source: string? = string.match(Problem, "^([^\n]-):%d+: ")

                    Count += 1

                    if Source and Source ~= debug.info(Call, "s") then
                        table.insert(Wrong, `{v} ({Source})`)
                    end
                end

                if Count == 0 then
                    Test:Skip("no executor function raised a text error for a wrong argument")
                end

                Test:Equal(table.concat(Wrong, ", "), "", "the functions with an error position outside of the script")
            end,
        },
        {
            Name = "game scripts do not see a written value",
            Level = "Strict",
            Expect = "a value in the shared table is not a global of the game scripts",
            Fix = "Make a separate table for the executor. If getgenv returns the globals of the main state, each game script can see the values and can detect the executor",
            Run = function(Test: Test)
                local Game = Witness.Game(Test)
                local Key: string = Values.RandomName()

                Test:Defer(function()
                    Test.Target()[Key] = nil
                end)

                Test.Target()[Key] = 1
                Test:Equal(Game[Key], nil, "the shared value in the environment of a game script")
            end,
        },
    },
}

return Definition
