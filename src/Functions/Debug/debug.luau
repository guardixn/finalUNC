local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

local Libraries: { string } =
    { "bit32", "buffer", "coroutine", "math", "os", "string", "table", "task", "utf8", "vector" }

local function NeedLibrary(Test: Types.Test): ExecutorTypes.Table
    return Test:Type(Test:Find("debug"), "table", "the global debug")
end

local function FindMissing(Original: ExecutorTypes.Table, Copy: ExecutorTypes.Table): string
    local Missing: { string } = {}

    for Name: unknown, v: unknown in next, Original do
        if type(v) == "function" and type(Copy[Name]) ~= "function" then
            table.insert(Missing, tostring(Name))
        end
    end

    table.sort(Missing)

    return table.concat(Missing, ", ")
end

local function NeedGame(Test: Types.Test): ExecutorTypes.Table
    local Success: boolean, Game: any = pcall(Test:Need("getrenv"))

    if not Success or type(Game) ~= "table" then
        Test:Skip("getrenv gives no table, so there is no original library to compare with")
    end

    return Game
end

local Definition: Types.Definition = {
    Name = "debug",
    Category = "Debug",
    Tier = "Standard",
    Purpose = "The debug library that scripts see. It must keep each function that Roblox has in it",
    Signature = "debug: {[string]: (...any) -> ...any}",
    Virtual = true,
    Cases = {
        {
            Name = "traceback and info still work",
            Level = "Core",
            Expect = 'debug.traceback() gives a string and debug.info(1, "l") gives a number',
            Fix = "Start your debug table with table.clone of the table of Roblox and then add your own functions. Script hubs print debug.traceback() in their error handlers",
            Run = function(Test: Types.Test)
                local Library = NeedLibrary(Test)

                Test:Type(
                    Test:Runs("debug.traceback()", Library.traceback),
                    "string",
                    "the result of debug.traceback()"
                )
                Test:Type(Library.info(1, "l"), "number", 'the result of debug.info(1, "l")')
            end,
        },
        {
            Name = "profiler labels work",
            Level = "Core",
            Expect = "debug.profilebegin and debug.profileend raise no error",
            Fix = "Copy both functions from the debug table of Roblox. A script that opens a label calls them on each frame, so a missing one stops the script",
            Run = function(Test: Types.Test)
                local Library = NeedLibrary(Test)

                Test:Runs("debug.profilebegin with a label", Library.profilebegin, "finalUNC")
                Test:Runs("debug.profileend", Library.profileend)
            end,
        },
        {
            Name = "memory categories work",
            Level = "Core",
            Expect = "debug.setmemorycategory and debug.resetmemorycategory raise no error",
            Fix = "Copy both functions from the debug table of Roblox. They work on the thread that calls, so do not run them in another thread",
            Run = function(Test: Types.Test)
                local Library = NeedLibrary(Test)

                Test:Defer(function()
                    pcall(Library.resetmemorycategory)
                end)
                Test:Runs("debug.setmemorycategory with a name", Library.setmemorycategory, "finalUNC")
                Test:Runs("debug.resetmemorycategory", Library.resetmemorycategory)
            end,
        },
        {
            Name = "keeps each function of the game library",
            Level = "Strict",
            Expect = "each function name in getrenv().debug is also a function in debug",
            Fix = "Copy the table with a loop and not from a list of names. Roblox adds functions, and a list becomes old",
            Run = function(Test: Types.Test)
                Test:Equal(
                    FindMissing(NeedGame(Test).debug, NeedLibrary(Test)),
                    "",
                    "the names that debug does not have"
                )
            end,
        },
        {
            Name = "the other libraries are complete too",
            Level = "Strict",
            Expect = "each function in the libraries of the game, such as buffer and task, is also there for executor scripts",
            Fix = "Let the executor globals inherit from the game globals. If you replace a library to add functions, start with a clone of the original table",
            Run = function(Test: Types.Test)
                local Game, Missing: { string } = NeedGame(Test), {}

                for _, v: string in Libraries do
                    local Original: any, Copy: any = Game[v], Test:Has(v)

                    if type(Original) ~= "table" then
                        continue
                    end

                    local Names: string = FindMissing(Original, type(Copy) == "table" and Copy or {})

                    if Names ~= "" then
                        table.insert(Missing, `{v}: {Names}`)
                    end
                end

                Test:Equal(table.concat(Missing, "; "), "", "the names that are missing")
            end,
        },
    },
}

return Definition
