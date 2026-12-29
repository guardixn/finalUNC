local Env: {[string]: any} = Import("Core/Env")
local Lobby: {[string]: any} = Import("Support/Lobby")

local Metamethods: {[string]: any} = {}

function Metamethods.NewMetamethod(Label: string): (...any) -> ...any
    local A: any, B: any, C: any, D: any, E: any, F: any = {}, {}, {}, {}, {}, {}

    return function(_: any, Value: any): any
        return A and B and C and D and E and F and `{Label}:{tostring(Value)}`
    end
end

function Metamethods.Hook(Test: any, Object: any, Metamethod: string, Action: (...any) -> ...any): any
    local Original: any = Test:Runs(`hookmetamethod on {Metamethod}`, Test.Target, Object, Metamethod, Action)

    Test:Type(Original, "function", `the return value for {Metamethod}`)
    Test:Defer(function()
        Test.Target(Object, Metamethod, Original)
    end)

    return Original
end

local function Trial(Test: any): ()
    local Object: any = newproxy(true)

    getmetatable(Object).__index = Metamethods.NewMetamethod("Original")

    local function Hook(): string
        return "Hooked"
    end

    local Original: any = Test:Runs("hookmetamethod on a private object", Test.Target, Object, "__index", Hook)

    Test:Type(Original, "function", "the return value for a private object, tested before the hook on game")
    Test:Equal(
        Original(Object, "Key"),
        "Original:Key",
        "the returned function for a private object, tested before the hook on game"
    )
    Test:Equal(Object.Key, "Hooked", "the field of a private object, tested before the hook on game")
    Test.Target(Object, "__index", Original)
    Test:Equal(Object.Key, "Original:Key", "the restored field of a private object, tested before the hook on game")
end

function Metamethods.HookGame(Test: any, Metamethod: string, Object: any, Action: (...any) -> ...any, Filter: any): () -> ()
    Trial(Test)

    local Original: any, Active: boolean = nil, true

    local function Restore(): ()
        if not Active then
            return
        end

        Active = false

        if type(Original) == "function" then
            Test.Target(game, Metamethod, Original)
            return
        end

        local Read: any, Undo: any = Env.Find("getrawmetatable"), Env.Find("restorefunction")

        if Read and Undo then
            pcall(Undo, Read(game)[Metamethod])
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

function Metamethods.SeenInGame(Test: any, Task: string, Metamethod: string, Action: (...any) -> ...any): boolean
    local Look: any, Ask: any = Lobby.Find("Shared", "Objects.Witness"), Lobby.Find("Shared", "Remotes.Judge")
    local Invoke: any = Look.Invoke
    local Restore: () -> () = Metamethods.HookGame(Test, Metamethod, nil, Action)

    pcall(Invoke, Look, Task)
    Restore()

    return Ask:InvokeServer("Seen", Task)
end

return Metamethods