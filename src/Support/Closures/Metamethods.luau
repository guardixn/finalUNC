local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Function = ExecutorTypes.Function

local Metamethods = {}

local LobbyPart: string = "a script that reports what the hook gave to it"

function Metamethods.NewMetamethod(Label: string): (unknown, unknown) -> string
    local A: any, B: any, C: any, D: any, E: any, F: any = {}, {}, {}, {}, {}, {}

    return function(_: unknown, Value: unknown): string
        return A and B and C and D and E and F and `{Label}:{tostring(Value)}`
    end
end

function Metamethods.Hook(Test: Types.Test, Object: any, Metamethod: string, Action: Function): Function
    local Original = Test:Runs(`hookmetamethod on {Metamethod}`, Test.Target, Object, Metamethod, Action)

    Test:Defer(function(): ()
        Test.Target(Object, Metamethod, Original)
    end)

    return Test:Type(Original, "function", `the return value for {Metamethod}`)
end

local function TryPrivateObject(Test: Types.Test): ()
    local Object: any = newproxy(true)

    getmetatable(Object).__index = Metamethods.NewMetamethod("Original")

    local Result = Test:Runs("hookmetamethod on a private object", Test.Target, Object, "__index", function(): string
        return "Hooked"
    end)
    local Original =
        Test:Type(Result, "function", "the return value for a private object, tested before the hook on game")

    Test:Equal(
        Original(Object, "Key"),
        "Original:Key",
        "the returned function for a private object, tested before the hook on game"
    )
    Test:Equal(Object.Key, "Hooked", "the field of a private object, tested before the hook on game")
    Test.Target(Object, "__index", Original)
    Test:Equal(Object.Key, "Original:Key", "the restored field of a private object, tested before the hook on game")
end

local function ForceRestore(Metamethod: string): ()
    local Read: any, Undo: any = Env.Find("getrawmetatable"), Env.Find("restorefunction")

    pcall(function(): ()
        Undo(Read(game)[Metamethod])
    end)
end

function Metamethods.HookGame(
    Test: Types.Test,
    Metamethod: string,
    Object: Instance?,
    Action: Function,
    Filter: ExecutorTypes.Filter?
): () -> ()
    TryPrivateObject(Test)

    local Original: any, IsActive: boolean = nil, true

    local function Restore(): ()
        if not IsActive then
            return
        end

        IsActive = false

        if type(Original) == "function" then
            Test.Target(game, Metamethod, Original)
        else
            ForceRestore(Metamethod)
        end
    end

    Test:Defer(Restore)

    local function Hook(...: any): ...any
        if Object == nil or rawequal((...), Object) then
            return Action(Original, ...)
        end

        return Original(...)
    end

    if Filter then
        Original = Test:Runs("hookmetamethod with a filter", Test.Target, game, Metamethod, Hook, true, Filter)
    else
        Original = Test:Runs(`hookmetamethod on {Metamethod} of game`, Test.Target, game, Metamethod, Hook)
    end

    if type(Original) ~= "function" then
        Restore()
        Test:Type(Original, "function", `the return value for {Metamethod} of game`)
    end

    return Restore
end

function Metamethods.SeenInGame(Test: Types.Test, Task: string, Metamethod: string, Action: Function): boolean
    local Look = Lobby.NeedFixture(Test, "Shared", "Objects.Witness", LobbyPart)
    local Ask = Lobby.NeedFixture(Test, "Shared", "Remotes.Judge", LobbyPart)
    local Invoke = Look.Invoke
    local Restore: () -> () = Metamethods.HookGame(Test, Metamethod, nil, Action)

    pcall(Invoke, Look, Task)
    Restore()

    return Ask:InvokeServer("Seen", Task)
end

return Metamethods
