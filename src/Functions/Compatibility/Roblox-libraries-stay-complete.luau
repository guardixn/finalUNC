local Env = require("@finalUNC/Shared/Env")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

local Libraries: { string } =
    { "bit32", "buffer", "coroutine", "debug", "math", "os", "string", "table", "task", "utf8", "vector" }
local DebugNames: { string } = {
    "traceback",
    "info",
    "profilebegin",
    "profileend",
    "setmemorycategory",
    "resetmemorycategory",
}

local Definition: Types.Definition = {
    Name = "Roblox libraries stay complete",
    Category = "Compatibility",
    Tier = "Extended",
    Virtual = true,
    Purpose = "Makes sure that the executor adds functions to the Roblox libraries and does not lose the ones that were there",
    Signature = "debug.traceback(), debug.profilebegin(Name), table.clone(Table)",
    Cases = {
        {
            Name = "the debug library keeps the Roblox functions",
            Level = "Core",
            Expect = "traceback, info, profilebegin, profileend, setmemorycategory and resetmemorycategory work in a script of the executor",
            Fix = "Copy each entry of the debug table of the game first, then add getupvalue and your other functions to the copy. A new empty table loses the functions of Roblox",
            Run = function(Test: Types.Test)
                Test:Type(Test:Runs("debug.traceback", debug.traceback), "string", "the result of debug.traceback")
                Test:Type(Test:Runs("debug.info", debug.info, 1, "l"), "number", "the line from debug.info")
                Test:Runs("debug.profilebegin", debug.profilebegin, "finalUNC")
                Test:Runs("debug.profileend", debug.profileend)
                Test:Runs("debug.setmemorycategory", debug.setmemorycategory, "finalUNC")
                Test:Runs("debug.resetmemorycategory", debug.resetmemorycategory)
            end,
        },
        {
            Name = "no library lost a function",
            Level = "Strict",
            Expect = "each other function in a library of the game is also in the same library of the executor",
            Fix = "Make your copy of a library with table.clone when the executor starts, and do not keep a fixed list of names. Roblox adds functions with new versions of Luau",
            Run = function(Test: Types.Test)
                local Game, Lost: { string } = Witness.Game(Test), {}

                for _, Name: string in Libraries do
                    local Own: unknown = getfenv()[Name]

                    for Key: string, Value: unknown in next, Game[Name] or {} do
                        if type(Value) ~= "function" or Name == "debug" and table.find(DebugNames, Key) then
                            continue
                        end

                        if type(Env.Read(Own, Key)) ~= "function" then
                            table.insert(Lost, `{Name}.{Key}`)
                        end
                    end
                end

                table.sort(Lost)
                Test:Equal(table.concat(Lost, ", "), "", "the library functions that are gone")
            end,
        },
    },
}

return Definition
