local Closures = require("@finalUNC/Support/Closures")
local Judge = require("@finalUNC/Support/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getobjectreferences">

local MostTries: number = 5

local function Scan(Test: Test, Object: any): any
    local Success: boolean, Result: any = false, nil

    for _ = 1, MostTries do
        Success, Result = pcall(Test.Target, Object)

        if Success then
            return Test:Type(Result, "table", "the return value")
        end

        task.wait()
    end

    return Test:Fail(`one of {MostTries} calls`, "a table", `the error {tostring(Result)}`)
end

local Definition: Types.Definition = {
    Name = "getobjectreferences",
    Category = "Closures",
    Tier = "Extended",
    Aliases = { "get_object_references" },
    Purpose = "Returns every living table, function and thread that holds an object",
    Signature = "getobjectreferences(Object: any): {any}",
    Timeout = 30,
    Cases = {
        {
            Name = "finds the tables that hold the object",
            Level = "Core",
            Expect = "a table with the object as a value and a table with the object as a key are in the list, and a table without it is not",
            Fix = "Walk the heap with luaM_visitgco. For each table, compare the array part and both sides of each node with the pointer of the object",
            Run = function(Test: Test)
                local Object: { any } = {}
                local AsValue: { [string]: any }, AsKey: { [any]: any }, Other: { any } =
                    {
                        Object = Object,
                    }, {
                        [Object] = true,
                    }, { {} }
                local List = Scan(Test, Object)

                Test:Contains(List, AsValue, "the list for an object that is a value")
                Test:Contains(List, AsKey, "the list for an object that is a key")
                Test:Lacks(List, Other, "the list for an object that another table does not hold")
            end,
        },
        {
            Name = "finds a table of the game",
            Level = "Core",
            Expect = "the table that a script of the lobby returned is in the list for one of its entries",
            Fix = "Walk all pages of the heap. A list of the tables that your scripts made misses the tables of the game",
            Run = function(Test: Test)
                local Sealed = Judge.Sealed(Test)

                Test:Contains(Scan(Test, Sealed.Frozen), Sealed, "the list for the table Sealed.Frozen")
            end,
        },
        {
            Name = "finds a table through its metatable",
            Level = "Strict",
            Expect = "a table whose metatable is the object is in the list",
            Fix = "Compare the metatable field of each table too. It is not an entry of the table",
            Run = function(Test: Test)
                local Meta: { [string]: any } = {}
                local Holder: any = setmetatable({}, Meta)

                Test:Contains(Scan(Test, Meta), Holder, "the list for a metatable")
            end,
        },
        {
            Name = "finds a function that captured the object",
            Level = "Strict",
            Expect = "a Luau function with the object as an upvalue is in the list, and so is a function that has the object as its environment",
            Fix = "For each Luau closure, compare env and each entry of uprefs, and follow the v pointer if the slot holds an UpVal",
            Run = function(Test: Test)
                local Object: { any } = {}

                local function Holder(): any
                    return Object
                end

                local Reader: () -> any, Environment: { [string]: any } = Closures.NewReader(5)

                Test:Contains(Scan(Test, Object), Holder, "the list for an upvalue")
                Test:Contains(Scan(Test, Environment), Reader, "the list for an environment")
            end,
        },
        {
            Name = "finds a thread that holds the object",
            Level = "Strict",
            Expect = "a suspended coroutine with the object in a local is in the list",
            Fix = "For each thread, compare the values from stack up to top. A suspended thread keeps its locals there",
            Run = function(Test: Test)
                local Object: { any } = {}
                local Thread: thread = coroutine.create(function(Held: any): any
                    coroutine.yield()

                    return Held
                end)

                coroutine.resume(Thread, Object)
                Test:Defer(function()
                    coroutine.close(Thread)
                end)
                Test:Contains(Scan(Test, Object), Thread, "the list")
            end,
        },
        {
            Name = "refuses values that are not objects",
            Level = "Strict",
            Expect = "nil and a number raise an error",
            Fix = "Check that the argument is a value that the garbage collector knows (iscollectable) before you start the walk",
            Run = function(Test: Test)
                Test:Rejects("getobjectreferences without an argument", Test.Target)
                Test:Rejects("getobjectreferences with a number", Test.Target, 5)
            end,
        },
    },
}

return Definition
