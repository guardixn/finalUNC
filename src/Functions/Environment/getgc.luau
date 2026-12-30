local Environment = require("@finalUNC/Support/Scripts/Environment")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getgc">

local HeapTypes: { [string]: boolean } = {
    buffer = true,
    class = true,
    ["function"] = true,
    object = true,
    string = true,
    table = true,
    thread = true,
    userdata = true,
    vector = true,
}

local function Finds(Test: Test, IncludeTables: boolean?, Value: unknown): boolean
    for Try = 1, 3 do
        if Try > 1 then
            task.wait()
        end

        local List = Test:Type(Test.Target(IncludeTables), "table", "the return value")

        if Values.Has(List, Value) then
            return true
        end
    end

    return false
end

local function IsWeak(List: ExecutorTypes.Table): boolean
    local Meta: any = getmetatable(List)

    return type(Meta) == "table" and type(rawget(Meta, "__mode")) == "string"
end

local Definition: Types.Definition = {
    Name = "getgc",
    Category = "Environment",
    Tier = "Standard",
    Aliases = { "get_gc_objects" },
    Timeout = 30,
    Purpose = "Returns a list of the live objects that the Luau garbage collector tracks",
    Signature = "getgc(IncludeTables: boolean?): {any}",
    Cases = {
        {
            Name = "finds a new function",
            Level = "Core",
            Expect = "a function that was made just before the call is in the list",
            Fix = "Walk the heap with luaM_visitgco and skip only objects for which isdead(g, o) is true. A new object is white, so a check with iswhite drops it",
            Run = function(Test: Test)
                local Secret: string = Test:Random()
                local function Fresh(): string
                    return Secret
                end

                Test:True(Finds(Test, nil, Fresh), "the new function is in the list")
            end,
        },
        {
            Name = "finds a new table with true",
            Level = "Core",
            Expect = "getgc(true) has a table that was made just before the call",
            Fix = "Read the first argument with luaL_optboolean(L, 1, 0), and add objects with tt == LUA_TTABLE when it is true",
            Run = function(Test: Test)
                local Fresh: { [string]: boolean } = {
                    [Test:Random()] = true,
                }

                Test:True(Finds(Test, true, Fresh), "the new table is in the list")
            end,
        },
        {
            Name = "finds a function of the game",
            Level = "Core",
            Expect = "a function of a game script is in the list. In the finalUNC lobby it is one that no global and no module leads to",
            Fix = "Walk the whole heap of the Luau state. A list of the functions that executor scripts made, or that a search from the globals finds, does not have it",
            Run = function(Test: Test)
                Environment.FindsGameFunction(Test, function(): unknown
                    return Test.Target()
                end)
            end,
        },
        {
            Name = "finds a table of the game",
            Level = "Core",
            Expect = "getgc(true) has a table that the executor did not see. In the finalUNC lobby only an upvalue of a game script holds it",
            Fix = "Walk the whole heap of the Luau state. A hook on setmetatable or on require sees only a few of the tables",
            Run = function(Test: Test)
                Environment.FindsGameTable(Test, function(): unknown
                    return Test.Target(true)
                end)
            end,
        },
        {
            Name = "keeps functions in the list with true",
            Level = "Core",
            Expect = "getgc(true) has functions and tables, not only tables",
            Fix = "The flag adds tables to the normal result. Do not use it to select one of the two types",
            Run = function(Test: Test)
                local Secret: string = Test:Random()
                local function Fresh(): string
                    return Secret
                end

                Test:True(Finds(Test, true, Fresh), "the new function is in the list of getgc(true)")
            end,
        },
        {
            Name = "leaves out tables by default",
            Level = "Core",
            Expect = "no entry is a table for getgc(), getgc(nil) and getgc(false)",
            Fix = "Treat a missing argument, nil and false in the same way, and skip objects with tt == LUA_TTABLE for all three",
            Run = function(Test: Test)
                local Calls: { [string]: () -> unknown } = {
                    ["getgc()"] = function(): unknown
                        return Test.Target()
                    end,
                    ["getgc(nil)"] = function(): unknown
                        return Test.Target(nil)
                    end,
                    ["getgc(false)"] = function(): unknown
                        return Test.Target(false)
                    end,
                }

                for Name: string, Call: () -> unknown in Calls do
                    local List, Tables: number = Test:Type(Call(), "table", `the return value of {Name}`), 0

                    for _, Object: unknown in next, List do
                        if type(Object) == "table" then
                            Tables += 1
                        end
                    end

                    Test:Equal(Tables, 0, `the number of tables in the list of {Name}`)
                end
            end,
        },
        {
            Name = "finds C functions",
            Level = "Strict",
            Expect = "the list has math.noise and a new function from coroutine.wrap",
            Fix = "Add each object with tt == LUA_TFUNCTION. Do not filter with isC, because C functions and Luau functions have the same type",
            Run = function(Test: Test)
                local Fresh = coroutine.wrap(function() end)

                Test:True(Finds(Test, nil, math.noise), "math.noise is in the list")
                Test:True(Finds(Test, nil, Fresh), "the new function from coroutine.wrap is in the list")
            end,
        },
        {
            Name = "finds userdata with true",
            Level = "Strict",
            Expect = "getgc(true) has an object that newproxy made just before the call",
            Fix = "Add objects with tt == LUA_TUSERDATA too. sUNC puts userdata into both forms of the list",
            Run = function(Test: Test)
                Test:True(Finds(Test, true, newproxy(false)), "the new userdata is in the list")
            end,
        },
        {
            Name = "has each object once",
            Level = "Strict",
            Expect = "no object is in the list two times",
            Fix = "Walk the heap one time with luaM_visitgco, and return false from the visitor. Do not walk references from the registry without a set of visited objects",
            Run = function(Test: Test)
                local List = Test:Type(Test.Target(), "table", "the return value")
                local Seen: { [unknown]: boolean } = {}
                local Count: number, Repeated: number = 0, 0

                for _, v: unknown in next, List do
                    Count += 1

                    if Seen[v] then
                        Repeated += 1
                    end

                    Seen[v] = true
                end

                Test:True(Count > 0, "the list has entries")
                Test:Equal(Repeated, 0, "the number of repeated objects")
            end,
        },
        {
            Name = "has only real Luau values",
            Level = "Strict",
            Expect = "each entry of getgc(true) has a type that a script can use, never an internal type",
            Fix = "The heap also holds Proto (LUA_TPROTO) and UpVal (LUA_TUPVAL) objects. Add an object only if its tt is a type that you return, and skip objects for which isdead(g, o) is true, because their memory becomes free while the script uses the list",
            Run = function(Test: Test)
                for Position = 1, 2000 do
                    table.create(1, Position)
                end

                local List = Test:Type(Test.Target(true), "table", "the return value")
                local Count: number, Wrong: string? = 0, nil

                for _, v: unknown in next, List do
                    Count += 1

                    if not HeapTypes[type(v)] then
                        Wrong = type(v)
                        break
                    end
                end

                Test:True(Count > 0, "the list has entries")
                Test:Equal(Wrong, nil, "the type of the first entry that is not a real value")
            end,
        },
        {
            Name = "gives a list without holes",
            Level = "Strict",
            Expect = "the length of the list is the number of its entries. A weak list may lose entries later",
            Fix = "Raise the index only when you store an object. If the index counts the skipped objects too, a loop over the list stops at the first hole",
            Run = function(Test: Test)
                local Length: number, Count: number, HasWeakEntries: boolean = 0, 0, false

                for Try = 1, 3 do
                    if Try > 1 then
                        task.wait()
                    end

                    local List = Test:Type(Test.Target(), "table", "the return value")

                    Length, Count, HasWeakEntries = #List, 0, IsWeak(List)

                    for _ in next, List do
                        Count += 1
                    end

                    if Length == Count and Count > 0 then
                        break
                    end
                end

                Test:True(Count > 0, "the list has entries")

                if HasWeakEntries then
                    Test:Note(
                        "this executor returns a weak list, so an entry can disappear while a script reads the list"
                    )
                    return
                end

                Test:Equal(Length, Count, "the length of the list")
            end,
        },
        {
            Name = "runs no metamethods",
            Level = "Strict",
            Expect = "the scan does not call metamethods of the objects that it finds",
            Fix = "Collect the object pointers in C++ and store them in the list with lua_rawseti. Do not index, compare or convert the objects while you walk",
            Run = function(Test: Test)
                local Meta, Calls: () -> number = Environment.Trap()
                local Trap: ExecutorTypes.Table = setmetatable({}, Meta)
                local Proxy: any = newproxy(true)

                for Key: string, Value: unknown in Meta do
                    getmetatable(Proxy)[Key] = Value
                end

                Test:Type(Test.Target(true), "table", "the return value")
                Test:Equal(Calls(), 0, "the number of metamethod calls")
                Test:Equal(type(Trap), "table", "the type of the trap table after the scan")
                Test:Equal(type(Proxy), "userdata", "the type of the trap userdata after the scan")
            end,
        },
        {
            Name = "leaves out functions that do not exist yet",
            Level = "Strict",
            Expect = "a function inside a function that never ran is not in the list. After the outer function ran, it is",
            Fix = "List the closures that are in the heap. If you make a closure for each Proto, scripts find functions without upvalues that the game never made",
            Run = function(Test: Test)
                local Name: string, Outer: () -> ExecutorTypes.Function = Environment.NewOuter(Test)

                local function Count(): number
                    local Total: number = 0

                    for _, v: unknown in Test:Type(Test.Target(), "table", "the return value") do
                        if type(v) == "function" and debug.info(v :: ExecutorTypes.Function, "n") == Name then
                            Total += 1
                        end
                    end

                    return Total
                end

                Test:Equal(Count(), 0, "the number of inner functions before the outer function ran")

                local Inner: ExecutorTypes.Function = Outer()

                Test:Equal(Count(), 1, "the number of inner functions after it ran one time")
                Test:Equal(debug.info(Inner, "n"), Name, "the name of the inner function")
            end,
        },
        {
            Name = "gives a new list for each call",
            Level = "Strict",
            Expect = "a second call does not return the table of the first call",
            Fix = "Make the result table for each call. If you keep one table and fill it again, a script loses its list when another script calls the function",
            Run = function(Test: Test)
                local First = Test:Type(Test.Target(), "table", "the first list")

                Test:Differs(Test.Target(), First, "the second list")
            end,
        },
        {
            Name = "keeps no object alive",
            Level = "Strict",
            Expect = "after the script drops the list, the garbage collector removes a table that nothing else uses",
            Fix = "Store the objects only in the result table. A saved list, or a lua_ref for each object, keeps all of them in memory",
            Run = function(Test: Test)
                local Alive: { [ExecutorTypes.Table]: boolean } = setmetatable({}, {
                    __mode = "k",
                })

                local function Scan(): ()
                    table.clear(Alive)
                    Alive[{}] = true
                    Test:Type(Test.Target(true), "table", "the return value")
                end

                for _ = 1, 4 do
                    Scan()
                    Memory.Collect(Test)

                    if next(Alive) == nil then
                        break
                    end
                end

                Test:Equal(next(Alive), nil, "the table that only the list held")
            end,
        },
    },
}

return Definition
