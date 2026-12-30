local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

local Closures = {}

type Function = ExecutorTypes.Function
type Packed = { n: number, [number]: any }

export type Environment = { [string]: any }

export type Kind = {
    Name: string,
    Make: (Test: Types.Test, Body: Function) -> Function,
}

export type HookKind = {
    Name: string,
    Results: Packed,
    Make: (Test: Types.Test) -> Function,
}

local MostScans: number = 5
local NotFunctions: Packed = table.pack(1, "print", {}, nil)
local WorkingWraps: { [Function]: boolean } = {}

Closures.PairInput = -8
Closures.Natives = {
    Absolute = math.abs,
    Root = math.sqrt,
    Split = math.frexp,
}

function Closures.Echo(Label: string): Function
    local Calls: number = 0

    return function(...: any): ...any
        Calls += 1

        return Label, ...
    end
end

function Closures.NewHook(Label: string): Function
    local State: { Label: string } = {
        Label = Label,
    }

    return function(...: any): ...any
        return State.Label, ...
    end
end

function Closures.NewSum(A: number, B: number, C: number, D: number, E: number): () -> number
    return function(): number
        return A + B + C + D + E
    end
end

function Closures.NewReader(Marker: unknown): (() -> unknown, Environment)
    local Reads: number = 0
    local Environment: Environment = {
        _VERSION = Marker,
    }

    local function Read(): unknown
        Reads += 1

        return _VERSION
    end

    setfenv(Read, Environment)

    return Read, Environment
end

function Closures.NewWaiter(): Function
    return function(First: unknown): ...any
        return "done", (coroutine.yield(First))
    end
end

function Closures.NewCounter(): (() -> number, () -> number)
    local Count: number = 0

    return function(): number
        Count += 1

        return Count
    end, function(): number
        return Count
    end
end

function Closures.SourceOf(Target: Function): string
    return debug.info(Target, "s")
end

local function IsWrapper(Result: any): boolean
    return type(Result) == "function" and Closures.SourceOf(Result) == "[C]"
end

local function CanWrap(Wrap: Function): boolean
    local Wrapper: Function? = nil
    local Success: boolean, Result: any = pcall(Wrap, function(Depth: number): unknown
        if Depth == 0 or not Wrapper then
            return (coroutine.yield("inside"))
        end

        return Wrapper(Depth - 1)
    end)

    if not Success or not IsWrapper(Result) then
        return false
    end

    Wrapper = Result

    local Thread: thread = coroutine.create(function(): unknown
        return Result(1)
    end)
    local _, Place: unknown = coroutine.resume(Thread)
    local _, Answer: unknown = coroutine.resume(Thread, "answer")

    return Place == "inside" and Answer == "answer"
end

function Closures.Wrap(Test: Types.Test, Body: Function): Function
    local Wrap: Function = Test:Need("newcclosure")

    if WorkingWraps[Wrap] == nil then
        WorkingWraps[Wrap] = CanWrap(Wrap)
    end

    local Success: boolean, Result: any = pcall(Wrap, Body)

    if not WorkingWraps[Wrap] or not Success or not IsWrapper(Result) then
        Test:Skip("this check also needs a newcclosure that works, can yield and can call itself")
    end

    return Result
end

local function HasSameCode(First: Function, Second: Function): boolean
    local FirstSource: string, FirstLine: number = debug.info(First, "sl")
    local SecondSource: string, SecondLine: number = debug.info(Second, "sl")

    return FirstSource == SecondSource and FirstLine == SecondLine
end

function Closures.Copy(Test: Types.Test, Target: Function): Function
    local Success: boolean, Result: any = pcall(Test:Need("clonefunction"), Target)

    if not Success or type(Result) ~= "function" or Result == Target or not HasSameCode(Result, Target) then
        Test:Skip("this check also needs a clonefunction that works")
    end

    return Result
end

function Closures.AskInCoroutine(Game: Witness.Globals, Globals: Environment, Ask: Function): unknown
    return Game.coroutine.wrap(function(): unknown
        Game.setfenv(0, Globals)

        return (Ask())
    end)()
end

function Closures.NeedNative(Test: Types.Test): ()
    if not Witness.IsNative(Witness.Game(Test), Closures.Wrap(Test, Closures.Echo("value"))) then
        Test:Skip("newcclosure does not make a C function, so this check proves nothing. See its own result")
    end
end

function Closures.NewAnswer(Test: Types.Test, Text: string): Function
    return (Compile.Try(`return "{Text}"`)) or Closures.Wrap(Test, function(): string
        return Text
    end)
end

local Luau: Kind = {
    Name = "a Luau function",
    Make = function(_: Types.Test, Body: Function): Function
        return Body
    end,
}

local Native: Kind = {
    Name = "a C function",
    Make = function(_: Types.Test, Body: Function): Function
        return coroutine.wrap(function(...: any): ...any
            local Values: Packed = table.pack(...)

            while true do
                Values = table.pack(coroutine.yield(Body(table.unpack(Values, 1, Values.n))))
            end
        end)
    end,
}

local Wrapped: Kind = {
    Name = "a newcclosure function",
    Make = Closures.Wrap,
}

local LuauHook: HookKind = {
    Name = "a Luau hook",
    Results = table.pack("hook", Closures.PairInput),
    Make = function(_: Types.Test): Function
        return Closures.NewHook("hook")
    end,
}

local NativeHook: HookKind = {
    Name = "a C hook",
    Results = table.pack(math.abs(Closures.PairInput)),
    Make = function(_: Types.Test): Function
        return Closures.Natives.Absolute
    end,
}

local WrappedHook: HookKind = {
    Name = "a newcclosure hook",
    Results = table.pack("hook", Closures.PairInput),
    Make = function(Test: Types.Test): Function
        return Closures.Wrap(Test, Closures.NewHook("hook"))
    end,
}

Closures.Luau, Closures.Native, Closures.Wrapped = Luau, Native, Wrapped
Closures.LuauHook, Closures.NativeHook, Closures.WrappedHook = LuauHook, NativeHook, WrappedHook

function Closures.Kinds(Test: Types.Test): { Kind }
    local Kinds: { Kind } = { Luau, Native }

    if type(Test:Find("newcclosure")) == "function" then
        table.insert(Kinds, Wrapped)
    else
        Test:Note("newcclosure is missing, so this check did not use a newcclosure function")
    end

    return Kinds
end

function Closures.Gives(Test: Types.Test, What: string, Want: Packed, Target: Function, ...: any): ()
    Test:Same(table.pack(Test:Runs(What, Target, ...)), Want, What)
end

function Closures.AgreesWithGame(Test: Types.Test, WantsNative: boolean): ()
    local Game, Wrap = Witness.Game(Test), Test:Find("newcclosure")
    local Functions: { [string]: Function } = {
        ["math.abs"] = Closures.Natives.Absolute,
        ["string.reverse"] = Hooks.Method,
        ["typeof of a game script"] = Game.typeof,
        ["a coroutine.wrap function"] = Native.Make(Test, Closures.Echo("value")),
        ["a function of this script"] = Closures.Echo("value"),
    }

    if Wrap then
        local Success: boolean, Wrapper: any = Test:Try(Wrap, Closures.Echo("value"))

        if Success and type(Wrapper) == "function" then
            Functions["a function from newcclosure"] = Wrapper
        end
    end

    for Name: string, v: Function in Functions do
        Test:Equal(Test.Target(v), Witness.IsNative(Game, v) == WantsNative, `the result for {Name}`)
    end
end

function Closures.KeepsFunctions(Test: Types.Test, Wrap: (Test: Types.Test, Body: Function) -> Function): ()
    local Wrappers: { Function } = {}

    for Index = 1, 200 do
        local Value: { number } = { Index }

        table.insert(
            Wrappers,
            Wrap(Test, function(): { number }
                return Value
            end)
        )
    end

    Memory.Collect(Test)

    for Index: number, v: Function in Wrappers do
        Closures.Gives(Test, `the result of wrapper {Index}`, table.pack({ Index }), v)
    end
end

function Closures.WaitsOnce(Test: Types.Test, Waiter: Function): ()
    local Thread: thread = coroutine.create(function(...: any): ...any
        return Waiter(...)
    end)

    Test:Same(table.pack(coroutine.resume(Thread, 1)), table.pack(true, 1), "the values of the yield")
    Test:Same(table.pack(coroutine.resume(Thread, 2)), table.pack(true, "done", 2), "the results after the resume")
end

local function ReadNames(Target: Function): string
    return `{debug.info(Target, "n") or ""} {Closures.SourceOf(Target)}`
end

function Closures.UsesName(Test: Types.Test, Name: string): ()
    local Names: { string } = { `Final{Test:Random()}`, `Final{Test:Random()}` }
    local Unnamed = Test:Runs(Name, Test.Target, Closures.Echo("unnamed"))
    local Wrappers: { Function } = {
        Test:Runs(`{Name} with a name`, Test.Target, Closures.Echo("first"), Names[1]),
        Test:Runs(`{Name} with a second name`, Test.Target, Closures.Echo("second"), Names[2]),
    }

    if ReadNames(Wrappers[1]) == ReadNames(Unnamed) then
        Test:Skip(`{Name} ignores its second argument here. The sUNC docs do not have this argument`)
    end

    Memory.Collect(Test)

    for Index: number, v: Function in Wrappers do
        local HasName: boolean = string.find(ReadNames(v), Names[Index], 1, true) ~= nil

        Test:True(HasName, `whether debug.info shows the name {Names[Index]} for wrapper {Index}`)
    end
end

function Closures.FindHolders(Test: Types.Test, Value: unknown): { any }
    local Success: boolean, Result: unknown = false, nil

    for _ = 1, MostScans do
        Success, Result = pcall(Test.Target, Value)

        if Success then
            return Test:Type(Result, "table", "the return value")
        end

        task.wait()
    end

    return Test:Fail(`one of {MostScans} calls`, "a table", `the error {tostring(Result)}`)
end

function Closures.RejectsValues(Test: Types.Test, Name: string, ...: any): ()
    for Position = 1, NotFunctions.n do
        local Value: unknown = NotFunctions[Position]

        Test:Rejects(`{Name} with a value of type {type(Value)}`, Test.Target, Value, ...)
    end
end

function Closures.NeverTrue(Test: Types.Test): ()
    for Position = 1, NotFunctions.n do
        local Value: unknown = NotFunctions[Position]
        local Success: boolean, Result: unknown = pcall(Test.Target, Value)

        Test:False(Success and Result, `the result for a value of type {type(Value)}`)
    end
end

return Closures
