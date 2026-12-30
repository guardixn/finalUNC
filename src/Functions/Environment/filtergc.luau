local Compile = require("@finalUNC/Support/Closures/Compile")
local Environment = require("@finalUNC/Support/Scripts/Environment")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"filtergc">
type Function = ExecutorTypes.Function
type Table = ExecutorTypes.Table
type Kind = "function" | "table"
type Options = { [string]: any }

local IgnoreNames: { string } = { "IgnoreExecutor", "IgnoreSyn", "IgnoreVolcano" }
local FoundNames: { [Function]: string } = {}

local function Change(Options: Options, Key: string, Value: unknown): Options
    local Copy: Options = table.clone(Options)

    Copy[Key] = Value

    return Copy
end

local function TryFunctions(Test: Test, Options: Options): (boolean, any)
    return pcall(function(): unknown
        return Test.Target("function", Options)
    end)
end

local function FindIgnoreName(Test: Test, Probe: Function, Options: Options): string
    if FoundNames[Test.Target] then
        return FoundNames[Test.Target]
    end

    for _, v: string in IgnoreNames do
        local Success: boolean, List: any = TryFunctions(Test, Change(Options, v, false))

        if Success and type(List) == "table" and Values.Has(List, Probe) then
            FoundNames[Test.Target] = v

            return v
        end
    end

    return IgnoreNames[1]
end

local function IncludeOwn(Test: Test, Probe: Function, Options: Options): Options
    return Change(Options, FindIgnoreName(Test, Probe, Options), false)
end

local function MakeProbe(Test: Test): (Function, Options)
    local Secret: string = Test:Random()
    local function Reply(): string
        return Secret
    end

    return Reply,
        IncludeOwn(Test, Reply, {
            Name = Environment.CheckName(Test, Reply),
            Upvalues = { Secret },
        })
end

local function LoadPair(Test: Test): (Function, string, string)
    local Name: string, First: string, Second: string = Values.RandomName(), Values.RandomName(), Values.RandomName()
    local Code: string = `local function {Name}() return "{First}", "{Second}" end return {Name}`

    return Compile.Need(Test, Code)(), First, Second
end

local function CheckFound(Test: Test, Kind: Kind, Options: Options, Value: unknown, What: string): ()
    Test:True(Environment.Finds(Test, Kind, Options, Value), What)
end

local function CheckMissing(Test: Test, Kind: Kind, Options: Options, Value: unknown, What: string): ()
    Test:False(Environment.Finds(Test, Kind, Options, Value, 1), What)
end

local function CheckNoMatch(Test: Test, Kind: Kind, Options: Options): ()
    local Result = Test:Type(Test.Target(Kind, Options), "table", `the result for no matching {Kind}`)

    Test:Equal(next(Result), nil, `the first key in the list for no matching {Kind}`)
end

local function FindOne(Test: Test, Kind: Kind, Options: Options, Value: unknown): ()
    local Result: unknown = nil

    for Try = 1, 3 do
        if Try > 1 then
            task.wait()
        end

        Result = Test:Runs(`{Test.TargetName} with ReturnOne`, Test.Target, Kind, Options, true)

        if Result == Value then
            break
        end
    end

    Test:Equal(Result, Value, `the result for the only matching {Kind}`)
end

local function IsExecutorFunction(Test: Test, Function: Function): boolean
    local Ask = Test:Find("isexecutorclosure")

    if not Ask then
        return false
    end

    local Success: boolean, Result: boolean = pcall(Ask, Function)

    return Success and Result
end

local Definition: Types.Definition = {
    Name = "filtergc",
    Category = "Environment",
    Tier = "Standard",
    Timeout = 30,
    Purpose = "Searches the live Luau heap for functions or tables that match each given condition",
    Signature = 'filtergc(FilterType: "function" | "table", Options: {[string]: any}, ReturnOne: boolean?): any',
    Cases = {
        {
            Name = "gives a list of matches",
            Level = "Core",
            Expect = "without ReturnOne the result is a list that has the matching function, and an empty list if nothing matches",
            Fix = "Make the result table before the search and return it in each case, also when it is empty. Skip an object only if isdead(g, o) is true, because a new object is white and still alive",
            Run = function(Test: Test)
                local Probe, Options = MakeProbe(Test)

                CheckFound(Test, "function", Options, Probe, "the list has the function")
                CheckNoMatch(Test, "function", Change(Options, "Upvalues", { Test:Random() }))
                CheckNoMatch(Test, "table", { Keys = { Test:Random() } })
            end,
        },
        {
            Name = "gives the match itself with ReturnOne",
            Level = "Core",
            Expect = "with true as the third argument the result is the matching function or table, or nil if nothing matches",
            Fix = "If ReturnOne is true, push the first match and stop the search. Do not put it into a list, and push nil if the search ends without a match",
            Run = function(Test: Test)
                local Probe, Options = MakeProbe(Test)
                local Key: string = Test:Random()
                local Object: { [string]: number } = {
                    [Key] = 1,
                }

                FindOne(Test, "function", Options, Probe)
                FindOne(Test, "table", {
                    Keys = { Key },
                }, Object)
                Test:Equal(
                    Test.Target("function", Change(Options, "Upvalues", { Test:Random() }), true),
                    nil,
                    "the result for no matching function"
                )
                Test:Equal(
                    Test.Target("table", {
                        Keys = { Test:Random() },
                    }, true),
                    nil,
                    "the result for no matching table"
                )
            end,
        },
        {
            Name = "each function condition must match",
            Level = "Core",
            Expect = "a function is a result only if its exact name and its upvalues match",
            Fix = "Reject the function at the first condition that fails. Compare the whole name, with upper and lower case. Do not accept a function because one of the conditions matches",
            Run = function(Test: Test)
                local Probe, Options = MakeProbe(Test)

                CheckFound(Test, "function", Options, Probe, "the list has the function when each condition matches")

                local Wrong: { [string]: Options } = {
                    ["a different name"] = Change(Options, "Name", Values.RandomName()),
                    ["a part of the name"] = Change(Options, "Name", string.sub(Options.Name, 1, -2)),
                    ["the name in lower case"] = Change(Options, "Name", string.lower(Options.Name)),
                    ["a different upvalue"] = Change(Options, "Upvalues", { Test:Random() }),
                }

                for What: string, v: Options in Wrong do
                    CheckMissing(Test, "function", v, Probe, `the list has the function for {What}`)
                end
            end,
        },
        {
            Name = "finds a function of the game",
            Level = "Core",
            Expect = "a search by name finds a function of a game script, without IgnoreExecutor. In the finalUNC lobby it is one that no global and no module leads to",
            Fix = "Search all objects of the Luau state, not only those that executor threads made. If the list is empty, check how you read the name of a Proto",
            Run = function(Test: Test)
                Environment.FindsGameFunction(Test, function(Options: Options): unknown
                    return Test.Target("function", Options)
                end)
            end,
        },
        {
            Name = "finds a table of the game",
            Level = "Core",
            Expect = "a search by key or by value finds a table that the executor did not see. In the finalUNC lobby only an upvalue of a game script holds it",
            Fix = "Walk the whole heap of the Luau state. A hook on setmetatable or on require sees only a few of the tables",
            Run = function(Test: Test)
                Environment.FindsGameTable(Test, function(Options: Options): unknown
                    return Test.Target("table", Options)
                end)
            end,
        },
        {
            Name = "each listed upvalue must match",
            Level = "Strict",
            Expect = "a function that has only one of two listed upvalues is not a result",
            Fix = "For each item of Upvalues search all slots of uprefs, and reject the function if one item is missing. Do not stop at the first item that matches",
            Run = function(Test: Test)
                local Probe, Options = MakeProbe(Test)

                CheckFound(Test, "function", Options, Probe, "the list has the function for its upvalue")
                CheckMissing(
                    Test,
                    "function",
                    Change(Options, "Upvalues", { Options.Upvalues[1], Test:Random() }),
                    Probe,
                    "the list has the function for one correct and one wrong upvalue"
                )
            end,
        },
        {
            Name = "skips executor functions by default",
            Level = "Strict",
            Expect = "a function of an executor script is a result only with IgnoreExecutor = false",
            Fix = "Read the option by the name IgnoreExecutor of sUNC. Treat a missing option as true, and use the same test as isexecutorclosure. lua_toboolean gives false for nil, so check for nil first",
            Run = function(Test: Test)
                local Secret: string = Test:Random()
                local function Reply(): string
                    return Secret
                end

                local Options: Options = {
                    Name = Environment.CheckName(Test, Reply),
                    Upvalues = { Secret },
                }

                CheckFound(
                    Test,
                    "function",
                    Change(Options, "IgnoreExecutor", false),
                    Reply,
                    "the list has the function with IgnoreExecutor = false"
                )
                CheckMissing(Test, "function", Options, Reply, "the list has the function without IgnoreExecutor")
                CheckMissing(
                    Test,
                    "function",
                    Change(Options, "IgnoreExecutor", true),
                    Reply,
                    "the list has the function with IgnoreExecutor = true"
                )
            end,
        },
        {
            Name = "finds functions of the engine",
            Level = "Strict",
            Expect = "a search for the name of math.noise finds that C function, without IgnoreExecutor",
            Fix = "For a C function read the name from c.debugname. A C function has no Proto, so do not read l.p, and do not skip all functions with isC",
            Run = function(Test: Test)
                local Name: string = Environment.CheckName(Test, math.noise)

                if IsExecutorFunction(Test, math.noise) then
                    Test:Skip("math.noise is a function of the executor here, so the default search leaves it out")
                end

                CheckFound(Test, "function", { Name = Name }, math.noise, "the list has math.noise")
            end,
        },
        {
            Name = "each table option finds a table",
            Level = "Core",
            Expect = "Keys, Values, KeyValuePairs and Metatable each find a table that matches",
            Fix = "Read each option by its documented name. For Values look in the array part and in the hash part of the LuaTable. For Metatable compare its metatable pointer",
            Run = function(Test: Test)
                local Key: string, Value: string = Test:Random(), Test:Random()
                local Meta: Table = {}
                local Object: Table = setmetatable({
                    [Key] = Value,
                }, Meta)
                local List: { string }, Missed: { string } = { Value }, {}

                local Matching: Options = {
                    Keys = { Key },
                    Values = { Value },
                    KeyValuePairs = {
                        [Key] = Value,
                    },
                    Metatable = Meta,
                }

                for Name: string, v: unknown in Matching do
                    if
                        not Environment.Finds(Test, "table", {
                            [Name] = v,
                        }, Object)
                    then
                        table.insert(Missed, Name)
                    end
                end

                if
                    not Environment.Finds(Test, "table", {
                        Values = { Value },
                    }, List)
                then
                    table.insert(Missed, "Values (array part)")
                end

                table.sort(Missed)
                Test:Equal(table.concat(Missed, ", "), "", "the options that did not find the table")
            end,
        },
        {
            Name = "each table condition must match",
            Level = "Core",
            Expect = "a table is a result only if it has all listed keys and values and matches each other option",
            Fix = "Reject the table at the first item or option that fails. Do not accept a table because one key or one option matches",
            Run = function(Test: Test)
                local First: string, Second: string = Test:Random(), Test:Random()
                local Both: { [string]: number }, Single: { [string]: number } =
                    {
                        [First] = 1,
                        [Second] = 1,
                    }, {
                        [First] = 1,
                    }

                CheckFound(Test, "table", { Keys = { First, Second } }, Both, "the list has the table with both keys")
                CheckMissing(
                    Test,
                    "table",
                    { Keys = { First, Second } },
                    Single,
                    "the list has the table with only one of two keys"
                )
                CheckMissing(
                    Test,
                    "table",
                    { KeyValuePairs = { [First] = 2 } },
                    Single,
                    "the list has a table with the right key and a different value"
                )
                CheckMissing(
                    Test,
                    "table",
                    { Keys = { First }, Metatable = {} },
                    Single,
                    "the list has a table with the right key and a different metatable"
                )
                CheckMissing(
                    Test,
                    "table",
                    { Keys = { First }, Values = { Test:Random() } },
                    Single,
                    "the list has a table with the right key and without the listed value"
                )
            end,
        },
        {
            Name = "reads the current upvalue",
            Level = "Strict",
            Expect = "if a captured variable changed, the new value matches and the old value does not",
            Fix = "A captured variable that can change is an UpVal object. If ttype of the slot in uprefs is LUA_TUPVAL, compare the value at upval->v",
            Run = function(Test: Test)
                local Old: string, New: string = Test:Random(), Test:Random()
                local Value: string = Old
                local function Current(): string
                    return Value
                end

                Value = New

                local Options: Options = IncludeOwn(Test, Current, {
                    Name = Environment.CheckName(Test, Current),
                    Upvalues = { New },
                })

                CheckFound(Test, "function", Options, Current, "the list has the function for the new value")
                CheckMissing(
                    Test,
                    "function",
                    Change(Options, "Upvalues", { Old }),
                    Current,
                    "the list has the function for the old value"
                )
            end,
        },
        {
            Name = "a key exists while its value is not nil",
            Level = "Strict",
            Expect = "a key with the value false matches, and a key that was set to nil does not",
            Fix = "A removed key stays in its LuaNode with a nil value until the next rehash. Require ttisnil to be false for the value, and do not use lua_toboolean because false is a value",
            Run = function(Test: Test)
                local Key: string = Test:Random()
                local Object: Table, Removed: Table =
                    {
                        [Key] = false,
                    }, {
                        [Key] = true,
                    }

                Removed[Key] = nil
                CheckFound(
                    Test,
                    "table",
                    { Keys = { Key } },
                    Object,
                    "the list for Keys has the table with the value false"
                )
                CheckFound(
                    Test,
                    "table",
                    { KeyValuePairs = { [Key] = false } },
                    Object,
                    "the list for KeyValuePairs has the table with the value false"
                )
                CheckMissing(
                    Test,
                    "table",
                    { Keys = { Key } },
                    Removed,
                    "the list for Keys has the table without the key"
                )
                CheckMissing(
                    Test,
                    "table",
                    { KeyValuePairs = { [Key] = false } },
                    Removed,
                    "the list for KeyValuePairs has the table without the key"
                )
            end,
        },
        {
            Name = "searches raw data without metamethods",
            Level = "Strict",
            Expect = "inherited keys do not match, objects are equal only by identity, and no metamethod runs",
            Fix = "Read with luaH_get and compare with luaO_rawequalObj. lua_getfield and lua_equal call __index and __eq of tables that belong to the game",
            Run = function(Test: Test)
                local Key: string = Test:Random()
                local Child: Table = setmetatable({}, {
                    __index = {
                        [Key] = 1,
                    },
                })
                local Calls: number = 0
                local Meta: Table = {
                    __index = function(): nil
                        Calls += 1

                        return nil
                    end,
                    __eq = function(): boolean
                        Calls += 1

                        return true
                    end,
                }
                local First: Table, Second: Table = setmetatable({}, Meta), setmetatable({}, Meta)
                local Holder: Table = {
                    [Key] = First,
                }

                CheckMissing(
                    Test,
                    "table",
                    { Keys = { Key } },
                    Child,
                    "the list has a table that only inherits the key"
                )
                CheckFound(
                    Test,
                    "table",
                    { KeyValuePairs = { [Key] = First } },
                    Holder,
                    "the list has the table for the same object"
                )
                CheckMissing(
                    Test,
                    "table",
                    { KeyValuePairs = { [Key] = Second } },
                    Holder,
                    "the list has the table for a different object with __eq"
                )
                Test:Equal(Calls, 0, "the number of metamethod calls")
            end,
        },
        {
            Name = "leaves out its own option tables",
            Level = "Strict",
            Expect = "the KeyValuePairs table of the call is not a result, although it has all pairs",
            Fix = "Skip the pointers of the options table and of the tables in it. If not, a search with ReturnOne can return the KeyValuePairs table that the script passed",
            Run = function(Test: Test)
                local Key: string, Value: string = Test:Random(), Test:Random()
                local Object: { [string]: string }, Pairs: { [string]: string } =
                    {
                        [Key] = Value,
                    }, {
                        [Key] = Value,
                    }
                local Options: Options = {
                    KeyValuePairs = Pairs,
                }

                CheckFound(Test, "table", Options, Object, "the list has the matching table")
                CheckMissing(Test, "table", Options, Pairs, "the list has the KeyValuePairs table of the call")
                FindOne(Test, "table", Options, Object)
            end,
        },
        {
            Name = "finds a table from a table literal",
            Level = "Strict",
            Expect = "with ReturnOne the result is a table that a script made, not the hidden template that the compiler stores for the literal",
            Fix = "Skip each table in the constants of a Proto (l.p->k). LOP_DUPTABLE copies such a template for each run of the literal, so a script that changes the template changes all later tables",
            Run = function(Test: Test)
                local Key: string, Owner: string = Values.RandomName(), Values.RandomName()
                local Make = Compile.Need(Test, `return \{{Key} = 5}`)
                local Copy: Table = Make()

                Copy[Owner] = true

                local Options: Options = {
                    Keys = { Key },
                }
                local Templates: number = 0

                CheckFound(Test, "table", Options, Copy, "the list has the table from the literal")

                for _, v: any in next, Test.Target("table", Options) do
                    if rawget(v, Owner) == nil then
                        Templates += 1
                    end
                end

                if Templates > 0 then
                    Test:Note(`the list also has {Templates} hidden table templates. Do not change them`)
                end

                local Result = Test:Type(Test.Target("table", Options, true), "table", "the result with ReturnOne")

                Test:Equal(rawget(Result, Owner), true, "the mark of the script in the result with ReturnOne")
                Test:Equal(Make()[Key], 5, "the value in a new table from the literal")
            end,
        },
        {
            Name = "finds a function by its constants",
            Level = "Strict",
            Expect = "all listed constants must be in the function, in any order, and the function can have more",
            Fix = "Search each item in l.p->k[0 .. sizek-1]. Do not compare positions and do not require the same number of constants",
            Run = function(Test: Test)
                local Pair, First: string, Second: string = LoadPair(Test)
                local Options: Options = IncludeOwn(Test, Pair, {
                    Name = Environment.CheckName(Test, Pair),
                    Constants = { First },
                })

                CheckFound(Test, "function", Options, Pair, "the list has the function for one of its two constants")
                CheckFound(
                    Test,
                    "function",
                    Change(Options, "Constants", { Second, First }),
                    Pair,
                    "the list has the function for both constants in another order"
                )
                CheckMissing(
                    Test,
                    "function",
                    Change(Options, "Constants", { First, Values.RandomName() }),
                    Pair,
                    "the list has the function for one correct and one wrong constant"
                )
            end,
        },
        {
            Name = "finds a function by its hash",
            Level = "Strict",
            Expect = "the hash from getfunctionhash finds the function, and a different hash does not",
            Fix = "Compute the hash of each Luau function with the same code as getfunctionhash, and compare the complete text",
            Run = function(Test: Test)
                local GetHash = Test:Need("getfunctionhash")
                local Pair = LoadPair(Test)
                local Success: boolean, Hash: string = pcall(GetHash, Pair)

                if not Success or type(Hash) ~= "string" then
                    Test:Skip("getfunctionhash gives no hash for a Luau function")
                end

                local Options: Options = IncludeOwn(Test, Pair, {
                    Name = Environment.CheckName(Test, Pair),
                    Hash = Hash,
                })

                CheckFound(Test, "function", Options, Pair, "the list has the function for its hash")
                CheckMissing(
                    Test,
                    "function",
                    Change(Options, "Hash", string.rep("0", #Hash)),
                    Pair,
                    "the list has the function for a different hash"
                )
            end,
        },
        {
            Name = "leaves out functions that do not exist yet",
            Level = "Strict",
            Expect = "a function inside a function that never ran is no match for its name. After the outer function ran, it is",
            Fix = "Search the closures in the heap. If you search each Proto and make a closure for a match, scripts get a function without upvalues that the game never made",
            Run = function(Test: Test)
                local Name: string, Outer: () -> Function = Environment.NewOuter(Test)
                local Options: Options = IncludeOwn(Test, Outer, {
                    Name = Name,
                })

                CheckNoMatch(Test, "function", Options)

                local Inner: Function = Outer()

                CheckFound(
                    Test,
                    "function",
                    Options,
                    Inner,
                    "the list has the inner function after the outer function ran"
                )
            end,
        },
        {
            Name = "an empty filter matches every function",
            Level = "Strict",
            Expect = "a call with an empty table gives a list that is not empty",
            Fix = "Start with a match and let each given option remove it. If no option is there, nothing removes it",
            Run = function(Test: Test)
                local List = Test:Type(Test.Target("function", {}), "table", "the result for an empty filter")

                Test:Differs(next(List), nil, "the first key of the list")
            end,
        },
        {
            Name = "finds a value that is not equal to itself",
            Level = "Strict",
            Expect = "a function with NaN as an upvalue, or as a constant, is found by Upvalues and Constants with NaN",
            Fix = "Compare numbers by their bits, or treat two NaN values as equal. luaO_rawequalObj uses ==, and NaN == NaN is false",
            Run = function(Test: Test)
                local Zero: number, Secret: string = Values.RandomNumber(0, 0), Test:Random()
                local Value: number = Zero / Zero
                local function Hold(): (number, string)
                    return Value, Secret
                end

                CheckFound(
                    Test,
                    "function",
                    IncludeOwn(Test, Hold, {
                        Name = Environment.CheckName(Test, Hold),
                        Upvalues = { Value, Secret },
                    }),
                    Hold,
                    "the list has the function with NaN as an upvalue"
                )

                local Name: string, Word: string = Values.RandomName(), Values.RandomName()
                local Chunk = Compile.Need(Test, `local function {Name}() return 0 / 0, "{Word}" end return {Name}`)()
                local GetConstants = Test:Find("debug.getconstants")
                local HasNaN: boolean = false

                for _, v: unknown in GetConstants and GetConstants(Chunk) or {} do
                    HasNaN = HasNaN or v ~= v
                end

                if HasNaN then
                    CheckFound(
                        Test,
                        "function",
                        IncludeOwn(Test, Chunk, {
                            Constants = { Value, Word },
                        }),
                        Chunk,
                        "the list has the function with NaN as a constant"
                    )
                end
            end,
        },
        {
            Name = "rejects wrong arguments",
            Level = "Strict",
            Expect = "an unknown filter type and options that are not a table raise an error",
            Fix = "Compare the first argument with the two valid names and call luaL_checktype(L, 2, LUA_TTABLE) before the search. An empty result hides a typing mistake from the script author",
            Run = function(Test: Test)
                Test:Rejects("a call with an unknown filter type", Test.Target, Values.RandomName(), {})
                Test:Rejects("a call with a number as the options", Test.Target, "table", 5)
            end,
        },
        {
            Name = "extra options filter too",
            Level = "Strict",
            Expect = "if the executor has UpvalueCount, ConstantCount, ProtoCount, ParameterCount, IsVariadic, IsCClosure, StartLine, Source or Environment, the correct value finds the function",
            Fix = 'Compare with isC, nupvalues and env of the closure, and with sizek, sizep, numparams, is_vararg, linedefined and the short source of its Proto. debug.info(Function, "sla") gives the correct source, start line and parameters',
            Run = function(Test: Test)
                local First: string, Second: string = Test:Random(), Test:Random()
                local function Shape(_: number): (string, string, string)
                    return First, Second, "third"
                end

                local Options: Options = IncludeOwn(Test, Shape, {
                    Name = Environment.CheckName(Test, Shape),
                    Upvalues = { First, Second },
                })

                local function Matches(Name: string, Value: unknown): (boolean, boolean)
                    local Success: boolean, List: any = TryFunctions(Test, Change(Options, Name, Value))

                    return Success, Success and type(List) == "table" and Values.Has(List, Shape)
                end

                local Accepted: boolean, Ignored: boolean = Matches(Values.RandomName(), 1)
                local Known: { string }, Missed: { string } = {}, {}

                if Accepted and not Ignored then
                    Test:Skip(
                        "an unknown option gives an empty result here, so the check cannot see which options exist"
                    )
                end

                local Extra: { [string]: { unknown } } = {
                    UpvalueCount = { 2, 200 },
                    ConstantCount = { 1, 100000 },
                    ProtoCount = { 0, 200 },
                    ParameterCount = { 1, 200 },
                    IsVariadic = { false, true },
                    IsCClosure = { false, true },
                    StartLine = { debug.info(Shape, "l"), 999999 },
                    Source = { debug.info(Shape, "s"), Test:Random() },
                    Environment = { getfenv(Shape), {} },
                }

                for Name: string, v: { unknown } in Extra do
                    local Success: boolean, Found: boolean = Matches(Name, v[2])

                    if not Success or Found then
                        continue
                    end

                    table.insert(Known, Name)

                    if not Environment.Finds(Test, "function", Change(Options, Name, v[1]), Shape) then
                        table.insert(Missed, Name)
                    end

                    task.wait()
                end

                if #Known == 0 then
                    Test:Skip("this executor has none of the options that this check knows")
                end

                table.sort(Known)
                table.sort(Missed)
                Test:Note(`options that this executor has: {table.concat(Known, ", ")}`)
                Test:Equal(
                    table.concat(Missed, ", "),
                    "",
                    "the options that did not find the function with the correct value"
                )
            end,
        },
    },
}

return Definition
