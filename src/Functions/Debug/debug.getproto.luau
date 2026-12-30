local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Protos = require("@finalUNC/Support/Closures/Protos")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getproto">
type Function = ExecutorTypes.Function

local function AskPage(Test: Test): (Page: ExecutorTypes.Function) -> unknown
    return function(Page: ExecutorTypes.Function): unknown
        local Closures = Test:Type(Test.Target(Page, 1, true), "table", "the active closures of a game function")

        for _, v: unknown in next, Closures do
            local Word: unknown = Page(v)

            if Word then
                return Word
            end
        end

        return nil
    end
end

local Definition: Types.Definition = {
    Name = "debug.getproto",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getproto" },
    Purpose = "Returns a function that is defined inside another function",
    Signature = "debug.getproto(Target: (...any) -> ...any | number, Index: number, Activated: boolean?): any",
    Cases = {
        {
            Name = "returns the inner function at the index",
            Level = "Core",
            Expect = "index 1 gives a function or a ProtoProxy",
            Fix = "Read p[index - 1] of the Proto and return it as an inactive closure or as a proxy userdata",
            Run = function(Test: Test)
                local Nest = Debug.New(Test, "Nest")
                local Proto = Test.Target(Nest, 1)

                Test:OneOf(type(Proto), { "function", "userdata" }, "the type of proto 1")
                Test:Differs(Proto, Nest, "proto 1")
            end,
        },
        {
            Name = "reads an inner function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, the names or the constants of proto 1 of ten game functions have the ten words that the server put there. In other games, the inner function of a default function of Roblox has its text",
            Fix = "Read p and sizep of a Proto that Roblox loaded. If the function has a lazy proto, build it first. Let debug.info and getconstants accept the value that you return",
            Run = function(Test: Test)
                Judge.CheckInnerText(Test, function(Page: ExecutorTypes.Function): unknown
                    return Protos.TextsOf(Test, Test.Target(Page, 1))
                end)
            end,
        },
        {
            Name = "active mode finds the closures of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, ten game functions each give their word when they get their own inner function, and the server knows the ten words",
            Fix = "Walk the whole heap, not only the closures of your scripts. Luau keeps the closure of an inner function that captures nothing in the constants of the outer Proto, and each call uses it again",
            Run = function(Test: Test)
                Judge.CheckPages(Test, Judge.PageFunctions(Test), AskPage(Test))
            end,
        },
        {
            Name = "active mode finds the living closure",
            Level = "Core",
            Expect = "with true as third argument, the result is a table that contains the closure that the script holds",
            Fix = "Walk all objects of the garbage collector and collect each Luau closure whose l.p is this Proto. Do not create a new closure",
            Run = function(Test: Test)
                local function Outer(Seed: number, ...: any): (ExecutorTypes.Function, ExecutorTypes.Function)
                    local function First(...: any): number
                        return Seed
                    end

                    local function Second(...: any): (number, ExecutorTypes.Function)
                        return Seed, First
                    end

                    return First, Second
                end

                local First, Second = Outer(Values.RandomNumber())

                Test:Contains(Test.Target(Outer, 1, true), First, "the active closures of proto 1")
                Test:Contains(Test.Target(Outer, 2, true), Second, "the active closures of proto 2")
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = "debug.getproto(math.abs, 1) raises an error",
            Fix = "Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs, 1)
            end,
        },
        {
            Name = "result has the constants of the inner function",
            Level = "Strict",
            Expect = "getconstants of proto 1 has the text of the first inner function, and getconstants of proto 2 does not",
            Fix = "Keep the order of Proto.p, which is the order in the source. Let getconstants accept the value that getproto returns",
            Run = function(Test: Test)
                local Constants = Test:Need("debug.getconstants")
                local Nest, Words = Debug.New(Test, "Nest")

                Test:Contains(Constants(Test.Target(Nest, 1)), Words.First, "the constants of proto 1")

                local Other = Constants(Test.Target(Nest, 2))

                Test:Lacks(Other, Words.First, "the constants of proto 2")
                Test:Lacks(Other, Words.Deep, "the constants of proto 2")
            end,
        },
        {
            Name = "inactive proto does not run",
            Level = "Strict",
            Expect = "the result is not the living closure, and a call raises an error or does not give the result of the inner function",
            Fix = "Return a closure with an empty body or a proxy. A working closure has no valid upvalues, so an assignment to one follows a wrong pointer",
            Run = function(Test: Test)
                local Shell, Words = Debug.New(Test, "Shell")
                local Real = Shell()
                local Proto = Test.Target(Shell, 1)

                Test:OneOf(type(Proto), { "function", "userdata" }, "the type of proto 1")
                Test:False(rawequal(Proto, Real), "the inactive proto is the living closure")

                local Success: boolean, Result: unknown = pcall(Proto)

                Test:False(Success and Result == Words.Text, "the call ran the inner function")
            end,
        },
        {
            Name = "false is the inactive mode",
            Level = "Strict",
            Expect = "with false as third argument, the result is one proto and not a list",
            Fix = "Read argument 3 with lua_toboolean. Do not test only if the argument is there",
            Run = function(Test: Test)
                Test:OneOf(
                    type(Test.Target((Debug.New(Test, "Nest")), 1, false)),
                    { "function", "userdata" },
                    "the type of the result"
                )
            end,
        },
        {
            Name = "active mode finds each closure",
            Level = "Strict",
            Expect = "two calls of the outer function give two closures, and the list contains both",
            Fix = "Do not stop at the first match when you walk the heap",
            Run = function(Test: Test)
                local Nest, Words = Debug.New(Test, "Nest")
                local Red, Blue = Nest(Words.First), Nest(Words.Deep)
                local List = Test.Target(Nest, 1, true)

                Test:Contains(List, Red, "the active closures")
                Test:Contains(List, Blue, "the active closures")
                Test:Equal((Red()), Words.First, "the return value of the first closure")
                Test:Equal((Blue()), Words.Deep, "the return value of the second closure")
            end,
        },
        {
            Name = "active mode gives only closures of the proto",
            Level = "Strict",
            Expect = "each entry is a function with the name of inner function 1, and inner function 2 is not in the list",
            Fix = "Compare the Proto pointers. Do not compare names, lines or bytecode",
            Run = function(Test: Test)
                local Nest = Debug.New(Test, "Nest")
                local First: ExecutorTypes.Function, Second: ExecutorTypes.Function = Nest(Values.RandomNumber())
                local Name: string, List = debug.info(First, "n"), Test.Target(Nest, 1, true)

                Test:Contains(List, First, "the active closures")
                Test:Lacks(List, Second, "the active closures")

                for Key: unknown, v: unknown in next, List do
                    local Closure = Test:Type(v, "function", `entry {tostring(Key)}`)

                    Test:Equal(debug.info(Closure, "n"), Name, `the name of entry {tostring(Key)}`)
                end
            end,
        },
        {
            Name = "an impossible index raises an error",
            Level = "Strict",
            Expect = "index 0 and 2^56 of a function without inner functions raise an error, with and without the active mode",
            Fix = "Check the index for both modes before you search. If the active mode only searches the heap and finds nothing, an empty table hides the mistake of the script",
            Run = function(Test: Test)
                local Reply = Debug.New(Test, "Reply")

                for _, Index: number in { 0, 2 ^ 56 } do
                    for _, Active: boolean in { false, true } do
                        Test:Rejects(`index {Index} with Active = {Active}`, Test.Target, Reply, Index, Active)
                    end
                end
            end,
        },
        {
            Name = "an inactive proto keeps its debug information",
            Level = "Strict",
            Expect = "debug.info gives the same source, line, name and parameters for the inactive proto as for the real inner function",
            Fix = "Make the inactive closure from the Proto itself with luaF_newLclosure. A new function that you compile in its place has its own source and line",
            Run = function(Test: Test)
                local function Outer(): Function
                    local function Inner(First: unknown, Second: unknown, ...: any): (unknown, unknown, ...any)
                        return First, Second, ...
                    end

                    return Inner
                end

                local Proto = Test:Type(Test.Target(Outer, 1), "function", "the inactive proto")

                Test:Same(
                    table.pack(debug.info(Proto, "slna")),
                    table.pack(debug.info(Outer(), "slna")),
                    "the debug information of the inactive proto"
                )
            end,
        },
        {
            Name = "index out of range raises an error",
            Level = "Strict",
            Expect = "index 3 of a function with 2 inner functions, and index 0, each raise an error, with and without the active mode",
            Fix = "Subtract 1, compare with sizep as unsigned numbers, and call luaL_argerror. Count only the direct children, not the functions inside them",
            Run = function(Test: Test)
                local Nest = Debug.New(Test, "Nest")

                for _, Index: number in { 3, 0 } do
                    Test:Rejects(`index {Index} of a function with 2 inner functions`, Test.Target, Nest, Index)
                    Test:Rejects(`index {Index} with Active = true`, Test.Target, Nest, Index, true)
                end
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 finds an inner function of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local function Current(Seed: number, ...: any): (unknown, ExecutorTypes.Function)
                    local function Inner(...: any): number
                        return Seed
                    end

                    local List = Test.Target(1, 1, true)

                    return List, Inner
                end

                local List, Inner = Current(Values.RandomNumber())

                Test:Contains(List, Inner, "the active closures of proto 1 at level 1")
            end,
        },
        {
            Name = "ProtoProxy has a stable CodeHash",
            Level = "Strict",
            Expect = "if the result is a ProtoProxy with a CodeHash, the hash is a whole number, equal for one proto and different for another",
            Fix = "Make the hash from the instructions of the Proto. Do not use an address or the index",
            Run = function(Test: Test)
                local Nest = Debug.New(Test, "Nest")
                local Proto = Test.Target(Nest, 1)

                if type(Proto) ~= "userdata" then
                    Test:Skip("this executor returns functions, and only a ProtoProxy has a CodeHash")
                end

                local Success: boolean, Hash: any = pcall(function(): unknown
                    return Proto.CodeHash
                end)

                if not Success or Hash == nil then
                    Test:Skip("the ProtoProxy of this executor has no CodeHash, which only some executors document")
                end

                Test:Type(Hash, "number", "the CodeHash")
                Test:Equal(Hash % 1, 0, "the fraction of the CodeHash")
                Test:Equal(Test.Target(Nest, 1).CodeHash, Hash, "the CodeHash of the same proto")
                Test:Differs(Test.Target(Nest, 2).CodeHash, Hash, "the CodeHash of the other proto")
            end,
        },
    },
}

return Definition
