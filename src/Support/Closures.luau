local Compile = require("@finalUNC/Support/Compile")
local Hooks = require("@finalUNC/Support/Hooks")
local Memory = require("@finalUNC/Support/Memory")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

local Closures = {}

type Action = (...any) -> ...any

type Kind = {
    Name: string,
    Make: (Test: Types.Test, Body: Action) -> Action,
}

local NotFunctions: any = { 1, "print", {}, n = 4 }
local WorkingWraps: { [any]: boolean } = {}

Closures.PairInput = -8
Closures.Natives = {
    Absolute = math.abs,
    Root = math.sqrt,
    Split = math.frexp,
}

function Closures.Echo(Label: string): Action
    local Calls: number = 0

    return function(...: any): ...any
        Calls += 1

        return Label, ...
    end
end

function Closures.NewHook(Label: string): Action
    local State: { [string]: any } = {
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

function Closures.NewReader(Marker: any): (() -> any, { [string]: any })
    local Reads: number = 0
    local Environment: { [string]: any } = {
        FinalMarker = Marker,
    }

    local function Read(): any
        Reads += 1

        return FinalMarker
    end

    setfenv(Read, Environment)

    return Read, Environment
end

function Closures.NewWaiter(): Action
    return function(First: any): ...any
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

local function IsWrapper(Result: any): boolean
    return type(Result) == "function" and debug.info(Result, "s") == "[C]"
end

local function CanWrap(Wrap: any): boolean
    local State: { [string]: any } = {}
    local Success: boolean, Result: any = pcall(Wrap, function(Depth: number): any
        if Depth == 0 then
            return (coroutine.yield("inside"))
        end

        return State.Wrapper(Depth - 1)
    end)

    if not Success or not IsWrapper(Result) then
        return false
    end

    State.Wrapper = Result

    local Thread: thread = coroutine.create(function(): any
        return Result(1)
    end)
    local _, Place: any = coroutine.resume(Thread)
    local _, Answer: any = coroutine.resume(Thread, "answer")

    return Place == "inside" and Answer == "answer"
end

function Closures.Wrap(Test: Types.Test, Body: Action): Action
    local Wrap = Test:Need("newcclosure")

    if WorkingWraps[Wrap] == nil then
        WorkingWraps[Wrap] = CanWrap(Wrap)
    end

    local Success: boolean, Result: any = pcall(Wrap, Body)

    if not WorkingWraps[Wrap] or not Success or not IsWrapper(Result) then
        Test:Skip("this check also needs a newcclosure that works, can yield and can call itself")
    end

    return Result
end

local function HasSameCode(First: Action, Second: Action): boolean
    return debug.info(First, "s") == debug.info(Second, "s") and debug.info(First, "l") == debug.info(Second, "l")
end

function Closures.Copy(Test: Types.Test, Target: Action): Action
    local Success: boolean, Result: any = pcall(Test:Need("clonefunction"), Target)

    if not Success or type(Result) ~= "function" or Result == Target or not HasSameCode(Result, Target) then
        Test:Skip("this check also needs a clonefunction that works")
    end

    return Result
end

function Closures.AskInCoroutine(Game: any, Globals: any, Ask: () -> any): any
    return Game.coroutine.wrap(function(): any
        Game.setfenv(0, Globals)

        return (Ask())
    end)()
end

function Closures.NeedNative(Test: Types.Test): ()
    if not Witness.IsNative(Witness.Game(Test), Closures.Wrap(Test, Closures.Echo("value"))) then
        Test:Skip("newcclosure does not make a C function, so this check proves nothing. See its own result")
    end
end

function Closures.NewAnswer(Test: Types.Test, Text: string): Action
    return (Compile.Try(`return "{Text}"`)) or Closures.Wrap(Test, function(): string
        return Text
    end)
end

Closures.Luau = {
    Name = "a Luau function",
    Make = function(_: any, Body: Action): Action
        return Body
    end,
}

Closures.Native = {
    Name = "a C function",
    Make = function(_: any, Body: Action): Action
        return coroutine.wrap(function(...: any): ...any
            local Packed = table.pack(...)

            while true do
                Packed = table.pack(coroutine.yield(Body(table.unpack(Packed, 1, Packed.n))))
            end
        end)
    end,
}

Closures.Wrapped = {
    Name = "a newcclosure function",
    Make = Closures.Wrap,
}

Closures.LuauHook = {
    Name = "a Luau hook",
    Results = table.pack("hook", Closures.PairInput),
    Make = function(): Action
        return Closures.NewHook("hook")
    end,
}

Closures.NativeHook = {
    Name = "a C hook",
    Results = table.pack(math.abs(Closures.PairInput)),
    Make = function(): Action
        return Closures.Natives.Absolute
    end,
}

Closures.WrappedHook = {
    Name = "a newcclosure hook",
    Results = table.pack("hook", Closures.PairInput),
    Make = function(Test: Types.Test): Action
        return Closures.Wrap(Test, Closures.NewHook("hook"))
    end,
}

function Closures.Kinds(Test: Types.Test): { Kind }
    local Kinds: { Kind } = { Closures.Luau, Closures.Native }

    if type(Test:Find("newcclosure")) == "function" then
        table.insert(Kinds, Closures.Wrapped)
    else
        Test:Note("newcclosure is missing, so this check did not use a newcclosure function")
    end

    return Kinds
end

function Closures.Gives(Test: Types.Test, What: string, Want: any, Target: Action, ...: any): ()
    Test:Same(table.pack(Test:Runs(What, Target, ...)), Want, What)
end

function Closures.AgreesWithGame(Test: Types.Test, WantsNative: boolean): ()
    local Game = Witness.Game(Test)
    local Functions: { [string]: Action } = {
        ["math.abs"] = Closures.Natives.Absolute,
        ["string.reverse"] = Hooks.Method,
        ["typeof of a game script"] = Game.typeof,
        ["a coroutine.wrap function"] = Closures.Native.Make(Test, Closures.Echo("value")),
        ["a function of this script"] = Closures.Echo("value"),
    }

    local Success: boolean, Wrapper: any = pcall(Test:Find("newcclosure"), Closures.Echo("value"))

    if Success and type(Wrapper) == "function" then
        Functions["a function from newcclosure"] = Wrapper
    end

    for Name: string, v: Action in Functions do
        Test:Equal(Test.Target(v), Witness.IsNative(Game, v) == WantsNative, `the result for {Name}`)
    end
end

function Closures.KeepsFunctions(Test: Types.Test, Wrap: (Test: Types.Test, Body: Action) -> Action): ()
    local Wrappers: { Action } = {}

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

    for Index: number, v: any in Wrappers do
        Closures.Gives(Test, `the result of wrapper {Index}`, table.pack({ Index }), v)
    end
end

function Closures.WaitsOnce(Test: Types.Test, Waiter: Action): ()
    local Thread: thread = coroutine.create(function(...: any): ...any
        return Waiter(...)
    end)

    Test:Same(table.pack(coroutine.resume(Thread, 1)), table.pack(true, 1), "the values of the yield")
    Test:Same(table.pack(coroutine.resume(Thread, 2)), table.pack(true, "done", 2), "the results after the resume")
end

local function ReadNames(Target: Action): string
    return `{debug.info(Target, "n") or ""} {debug.info(Target, "s")}`
end

function Closures.UsesName(Test: Types.Test, Name: string): ()
    local Names: { string } = { `Final{Test:Random()}`, `Final{Test:Random()}` }
    local Unnamed: Action = Test:Runs(Name, Test.Target, Closures.Echo("unnamed"))
    local Wrappers: { Action } = {
        Test:Runs(`{Name} with a name`, Test.Target, Closures.Echo("first"), Names[1]),
        Test:Runs(`{Name} with a second name`, Test.Target, Closures.Echo("second"), Names[2]),
    }

    if ReadNames(Wrappers[1]) == ReadNames(Unnamed) then
        Test:Skip(`{Name} ignores its second argument here. The sUNC docs do not have this argument`)
    end

    Memory.Collect(Test)

    for Index: number, v: any in Wrappers do
        local HasName: boolean = string.find(ReadNames(v), Names[Index], 1, true) ~= nil

        Test:True(HasName, `whether debug.info shows the name {Names[Index]} for wrapper {Index}`)
    end
end

function Closures.RejectsValues(Test: Types.Test, Name: string, ...: any): ()
    for Position = 1, NotFunctions.n do
        local Value: any = NotFunctions[Position]

        Test:Rejects(`{Name} with a value of type {type(Value)}`, Test.Target, Value, ...)
    end
end

function Closures.NeverTrue(Test: Types.Test): ()
    for Position = 1, NotFunctions.n do
        local Value: any = NotFunctions[Position]
        local Success: boolean, Result: any = pcall(Test.Target, Value)

        Test:False(Success and Result, `the result for a value of type {type(Value)}`)
    end
end

return Closures
