local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Protos = require("@finalUNC/Support/Closures/Protos")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getprotos">

local Definition: Types.Definition = {
    Name = "debug.getprotos",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getprotos" },
    Purpose = "Returns all functions that are defined directly inside a function",
    Signature = "debug.getprotos(Target: (...any) -> ...any | number): {any}",
    Cases = {
        {
            Name = "returns the direct inner functions",
            Level = "Core",
            Expect = "a function with two inner functions gives a list of 2, although one of them contains a third function",
            Fix = "Copy p[0] to p[sizep - 1] of the Proto. Do not add the protos of the inner functions",
            Run = function(Test: Test)
                local function Outer(Seed: number, ...: any): (ExecutorTypes.Function, ExecutorTypes.Function)
                    local function First(...: any): number
                        return Seed
                    end

                    local function Second(...: any): ExecutorTypes.Function
                        return function(...: any): number
                            return Seed
                        end
                    end

                    return First, Second
                end

                local List = Test:Type(Test.Target(Outer), "table", "the return value")

                Test:Equal(#List, 2, "the number of protos")

                for Position: number, v: unknown in List do
                    Test:OneOf(type(v), { "function", "userdata" }, `the type of proto {Position}`)
                end
            end,
        },
        {
            Name = "reads the inner functions of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, ten game functions give one proto each, and their names or their constants have the ten words that the server put there. In other games, the inner function of a default function of Roblox has its text",
            Fix = "Read p and sizep of a Proto that Roblox loaded. If the function has a lazy proto, build it first. Let debug.info and getconstants accept the value that you return",
            Run = function(Test: Test)
                Judge.CheckInnerText(Test, function(Page: ExecutorTypes.Function): unknown
                    local List = Test:Type(Test.Target(Page), "table", "the return value for a game function")

                    Test:Equal(#List, 1, "the number of protos of a game function")

                    return Protos.TextsOf(Test, List[1])
                end)
            end,
        },
        {
            Name = "function without inner functions gives an empty list",
            Level = "Core",
            Expect = "the list has no entries",
            Fix = "Return a new empty table when sizep is 0. Do not return nil and do not add the function itself",
            Run = function(Test: Test)
                Test:Same(Test.Target((Debug.New(Test, "Reply"))), {}, "the protos")
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = "debug.getprotos(math.abs) raises an error",
            Fix = "Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs)
            end,
        },
        {
            Name = "entries have the constants of the inner functions",
            Level = "Core",
            Expect = "getconstants of entry 1 has the text of the first inner function, and getconstants of entry 2 does not",
            Fix = "Keep the order of Proto.p, which is the order in the source. Let getconstants accept the entries of the list",
            Run = function(Test: Test)
                local Constants = Test:Need("debug.getconstants")
                local Nest, Words = Debug.New(Test, "Nest")
                local List = Test:Type(Test.Target(Nest), "table", "the return value")

                Test:Contains(Constants(List[1]), Words.First, "the constants of proto 1")
                Test:Lacks(Constants(List[2]), Words.First, "the constants of proto 2")
            end,
        },
        {
            Name = "entries keep the names of the inner functions",
            Level = "Strict",
            Expect = "debug.info gives the same name for each entry as for the living closure of that inner function",
            Fix = "Copy debugname, source and linedefined of the inner Proto to the inactive one. If you return a ProtoProxy, let debug.info accept it",
            Run = function(Test: Test)
                local Nest = Debug.New(Test, "Nest")
                local List = Test:Type(Test.Target(Nest), "table", "the return value")

                local Closures: { ExecutorTypes.Function } = { Nest(Values.RandomNumber()) }

                for Position: number, v: ExecutorTypes.Function in Closures do
                    Test:Equal(
                        Test:Runs(`debug.info for proto {Position}`, debug.info, List[Position], "n"),
                        debug.info(v, "n"),
                        `the name of proto {Position}`
                    )
                end
            end,
        },
        {
            Name = "finds functions that never ran",
            Level = "Strict",
            Expect = "a function that was compiled and not called already gives its 50 inner functions in order",
            Fix = "Read sizep of the Proto, and build a lazy proto first. Do not search the heap for closures, because none exist yet",
            Run = function(Test: Test)
                local Constants = Test:Need("debug.getconstants")
                local Base: string, Lines: { string } = Values.RandomName(), {}

                for Position = 1, 50 do
                    Lines[Position] = `Last = function(...) return "{Base}{Position}" end`
                end

                local Body: string = table.concat(Lines, "\n")
                local Outer = Debug.Compile(Test, `return function(...) local Last {Body} return Last end`)
                local List = Test:Type(Test.Target(Outer), "table", "the return value")

                Test:Equal(#List, 50, "the number of protos")

                for _, v: number in { 1, 37, 50 } do
                    Test:Contains(Constants(List[v]), `{Base}{v}`, `the constants of proto {v}`)
                end
            end,
        },
        {
            Name = "reads the protos of an inner function",
            Level = "Strict",
            Expect = "the closure of the second inner function has exactly one proto, the third function",
            Fix = "Use the Proto of the closure that you receive, not the Proto of the main function of the script",
            Run = function(Test: Test)
                local Constants = Test:Need("debug.getconstants")
                local Nest, Words = Debug.New(Test, "Nest")
                local _, Second = Nest(Values.RandomNumber())
                local List = Test:Type(Test.Target(Second), "table", "the return value")

                Test:Equal(#List, 1, "the number of protos")
                Test:Contains(Constants(List[1]), Words.Deep, "the constants of the proto")
            end,
        },
        {
            Name = "inactive protos do not run",
            Level = "Strict",
            Expect = "an entry is not the living closure, and a call raises an error or does not give the result of the inner function",
            Fix = "Return closures with an empty body or proxies. A working closure has no valid upvalues, so an assignment to one follows a wrong pointer",
            Run = function(Test: Test)
                local Shell, Words = Debug.New(Test, "Shell")
                local Real = Shell()
                local List = Test:Type(Test.Target(Shell), "table", "the return value")

                Test:Equal(#List, 1, "the number of protos")
                Test:False(rawequal(List[1], Real), "the inactive proto is the living closure")

                local Success: boolean, Result: unknown = pcall(List[1])

                Test:False(Success and Result == Words.Text, "the call ran the inner function")
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 gives the inner functions of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local function Current(
                    Seed: number,
                    ...: any
                ): (unknown, ExecutorTypes.Function, ExecutorTypes.Function)
                    local function First(...: any): number
                        return Seed
                    end

                    local function Second(...: any): number
                        return Seed
                    end

                    local List = Test.Target(1)

                    return List, First, Second
                end

                local List = Test:Type(Current(Values.RandomNumber()), "table", "the return value for level 1")

                Test:Equal(#List, 2, "the number of protos at level 1")
            end,
        },
    },
}

return Definition
