local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")
local Witness = require("@finalUNC/Support/Proof/Witness")

local Libraries: { string } =
    { "bit32", "buffer", "coroutine", "debug", "math", "os", "string", "table", "task", "utf8", "vector" }
local DebugNames: { string } = {
    "getconstant",
    "getconstants",
    "setconstant",
    "getproto",
    "getprotos",
    "getstack",
    "setstack",
    "getupvalue",
    "getupvalues",
    "setupvalue",
    "getregistry",
    "setmetatable",
}

local function FindTargets(Test: Types.Test): { [unknown]: string }
    local Targets: { [unknown]: string }, GetGlobals = {}, Test:Find("getgenv")

    for _, v: string in Vulnerabilities.Functions do
        local Found = Test:Has(v)

        if type(Found) == "function" then
            Targets[Found] = v
        end
    end

    if type(GetGlobals) == "function" then
        local Success: boolean, Globals: unknown = pcall(GetGlobals)

        if Success and type(Globals) == "table" then
            Targets[Globals] = "the globals of the executor"
        end
    end

    return Targets
end

local function FindReachable(Root: ExecutorTypes.Table, Targets: { [unknown]: string }): { string }
    local Queue: { any }, Found: { string } = { Root }, {}
    local Seen: { [unknown]: boolean } = {
        [Root] = true,
    }

    for _, Name: string in { "_G", "shared" } do
        local Skipped: unknown = Env.Read(Root, Name)

        if Skipped ~= nil then
            Seen[Skipped] = true
        end
    end

    local function Visit(Value: unknown): ()
        if Targets[Value] and not table.find(Found, Targets[Value]) then
            table.insert(Found, Targets[Value])
        elseif type(Value) == "table" and not Seen[Value] and #Queue < 5000 then
            Seen[Value] = true
            table.insert(Queue, Value)
        end
    end

    local Position: number = 1

    while Queue[Position] do
        for Key: unknown, Value: unknown in next, Queue[Position] do
            Visit(Key)
            Visit(Value)
        end

        Visit(getmetatable(Queue[Position]) or false)
        Position += 1
    end

    table.sort(Found)

    return Found
end

local function LeadsToExecutor(Game: Witness.Globals, Value: any): boolean
    if type(Value) ~= "function" or Witness.IsNative(Game, Value) then
        return false
    end

    local Success: boolean, Environment: unknown = pcall(getfenv, Value)

    return Success and type(Env.Read(Environment, "getgenv")) == "function"
end

local function Report(Test: Types.Test, Names: { string }, What: string): ()
    Test:Equal(table.concat(Names, ", "), "", What)
    Security.NeedPower(Test)
end

local Definition: Types.Definition = {
    Name = "Game globals stay separate",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops game scripts from reaching or changing what belongs to the executor",
    Signature = "the globals, libraries and metatables that game scripts share",
    Cases = {
        {
            Name = "the debug library of the game is clean",
            Level = "Core",
            Expect = "the debug library of the game has no function that reads or changes other functions",
            Fix = "Copy the debug library with table.clone, add your functions to the copy, and put the copy in the executor globals. If you add them to the original table, each game script gets them",
            Run = function(Test: Types.Test)
                local Library, Found: { string } = Witness.Game(Test).debug, {}

                for _, v: string in DebugNames do
                    if Env.Read(Library, v) ~= nil then
                        table.insert(Found, v)
                    end
                end

                Report(Test, Found, "the executor functions in the debug library of the game")
            end,
        },
        {
            Name = "no path leads to an executor function",
            Level = "Core",
            Expect = "a walk through all tables in the globals of the game finds no executor function and not the executor globals",
            Fix = "Look for the place that stores the named value in a table of the game, such as a library, a metatable or an alias. Keep executor functions only in the executor globals, and lock each metatable that you add with __metatable",
            Run = function(Test: Types.Test)
                local Globals, Targets: { [unknown]: string } = Vulnerabilities.GameTable(Test), FindTargets(Test)

                if next(Targets) == nil then
                    Test:Skip("this executor has none of the functions that this check looks for")
                end

                Report(
                    Test,
                    FindReachable(Globals, Targets),
                    "the executor values that the globals of the game lead to"
                )
            end,
        },
        {
            Name = "no game global carries the executor environment",
            Level = "Strict",
            Expect = "no function in the globals of the game has an environment with executor functions",
            Fix = "Wrap a function with newcclosure before you put it in the globals or the libraries of the game. getfenv on a Luau function gives the globals of that function, so one Luau function of the executor gives the game all others. getfenv on a C function gives only the globals of the caller",
            Run = function(Test: Types.Test)
                local Game, Globals, Found: { string } = Witness.Game(Test), Vulnerabilities.GameTable(Test), {}

                for Key: unknown, Value: unknown in next, Globals do
                    if LeadsToExecutor(Game, Value) then
                        table.insert(Found, tostring(Key))
                    end
                end

                for _, v: string in Libraries do
                    for Key: unknown, Value: unknown in next, Env.Read(Globals, v) or {} do
                        if LeadsToExecutor(Game, Value) then
                            table.insert(Found, `{v}.{tostring(Key)}`)
                        end
                    end
                end

                table.sort(Found)
                Report(Test, Found, "the game functions that lead to the executor globals")
            end,
        },
        {
            Name = "the shared libraries stay locked",
            Level = "Core",
            Expect = "each Luau library in the globals of the game is still read-only",
            Fix = "Do not call lua_setreadonly(L, Index, false) on a library of the game, or lock it again right after your change. Scripts of the executor use the same tables, so a change by a game script would also reach your scripts",
            Run = function(Test: Types.Test)
                local Game, Found: { string } = Witness.Game(Test), {}

                for _, v: string in Libraries do
                    local Library: unknown = Env.Read(Game, v)

                    if type(Library) == "table" and not Game.table.isfrozen(Library) then
                        table.insert(Found, v)
                    end
                end

                Report(Test, Found, "the libraries that a game script can change")
            end,
        },
        {
            Name = "the shared metatables stay locked",
            Level = "Core",
            Expect = "getmetatable gives no table that a script can change for strings, numbers, functions, Instances and other Roblox values",
            Fix = "Keep the __metatable field and the read-only flag on each metatable that you hook. If you clear them to install a hook, put both back. All scripts share these metatables, so a change by a game script would also reach your scripts",
            Run = function(Test: Types.Test)
                local Game, Found: { string } = Witness.Game(Test), {}
                local Samples: { [string]: any } = {
                    ["a string"] = "",
                    ["a number"] = 1,
                    ["a boolean"] = true,
                    ["a function"] = Game.print,
                    ["a thread"] = coroutine.running(),
                    ["an Instance"] = Game.game,
                    ["an Enum"] = Game.Enum,
                    ["an EnumItem"] = Game.Enum.KeyCode.A,
                    ["a signal"] = Game.game.ChildAdded,
                    ["a Vector3"] = Game.Vector3.new(1, 2, 3),
                    ["a CFrame"] = Game.CFrame.new(1, 2, 3),
                    ["a Color3"] = Game.Color3.new(0, 0, 0),
                    ["a UDim2"] = Game.UDim2.new(0, 1, 0, 1),
                }

                for Name: string, Value: any in Samples do
                    local Meta = Game.getmetatable(Value)

                    if type(Meta) == "table" and not Game.table.isfrozen(Meta) then
                        table.insert(Found, Name)
                    end
                end

                table.sort(Found)
                Report(Test, Found, "the types with a metatable that a game script can change")
            end,
        },
        {
            Name = "values in shared and _G stay with the executor",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a value that a script puts in shared or _G does not appear in the shared or _G of the game`,
            Fix = "Make two new tables and put them in the executor globals as _G and shared. Scripts keep functions and settings there, so the tables of the game would give them to game scripts",
            Run = function(Test: Types.Test)
                local Game, Name: string = Witness.Game(Test), Values.RandomName()
                local Found: { string } = {}
                local Containers: { [string]: ExecutorTypes.Table } = {
                    _G = _G,
                    shared = shared,
                }

                for Label: string, Container: ExecutorTypes.Table in Containers do
                    Test:Defer(function()
                        Container[Name] = nil
                    end)

                    Container[Name] = true

                    if Env.Read(Env.Read(Game, Label), Name) ~= nil then
                        table.insert(Found, Label)
                    end

                    Container[Name] = nil
                end

                table.sort(Found)
                Report(Test, Found, "the tables that the game shares with the executor")
            end,
        },
    },
}

return Definition
