local Env = require("@finalUNC/Shared/Env")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getcallbackthread">

local ObjectCount: number = 8

local function RunAndWait(Test: Test, Action: () -> ()): thread
    local Thread: thread = task.spawn(function(): ()
        Action()
        coroutine.yield()
    end)

    Test:Defer(function(): ()
        task.cancel(Thread)
    end)

    return Thread
end

local function CheckThread(Test: Test, Thread: unknown, What: string): ()
    Test:Type(Thread, "thread", What)
    Test:Differs(Thread, coroutine.running(), `{What}, compared with the thread that calls the function`)
end

local function CheckMixed(Test: Test): ()
    local Objects: { BindableFunction }, Owners: { [BindableFunction]: thread } = {}, {}
    local Calls: number, Known: number = 0, 0

    for Position = 1, ObjectCount do
        Objects[Position] = Test:Make("BindableFunction")
    end

    for Position: number, v: BindableFunction in Values.Shuffle(Objects) do
        if Position <= ObjectCount / 2 then
            Owners[v] = RunAndWait(Test, function(): ()
                v.OnInvoke = function(): ()
                    Calls += 1
                end
            end)
        end
    end

    for Position: number, v: BindableFunction in Objects do
        local Thread, What: string = Test.Target(v, "OnInvoke"), `the thread of object {Position}`

        if Owners[v] then
            CheckThread(Test, Thread, What)
            Known += Thread == Owners[v] and 1 or 0
        else
            Test:Equal(Thread, nil, `{What}, which has no callback`)
        end
    end

    Test:Equal(Calls, 0, "the number of calls of the callbacks")
    Test:Note(`{Known} of the {ObjectCount / 2} threads are the ones that assigned the callback`)
end

local Definition: Types.Definition = {
    Name = "getcallbackthread",
    Category = "Instances",
    Tier = "Optional",
    Aliases = { "get_callback_thread" },
    Purpose = "Returns the thread that owns the function of a callback property, such as OnInvoke",
    Signature = "getcallbackthread(Object: Instance, Property: string): thread?",
    Cases = {
        {
            Name = "returns the thread of a callback",
            Level = "Core",
            Expect = "four of eight BindableFunctions, picked at random, have a function in OnInvoke. Each of them gives a thread that is not the thread that asks, each other one gives nil, and no function runs",
            Fix = "The callback slot of the object holds a reference to the function and one to its thread. Push the second one with lua_getref. If the slot is empty, call lua_pushnil and return 1. Do not return the calling thread or the newest thread as a default",
            Run = CheckMixed,
        },
        {
            Name = "follows a new assignment",
            Level = "Strict",
            Expect = "a thread for RemoteFunction.OnClientInvoke, and nil after the RemoteFunction lost its callback",
            Fix = "Read the slot on each call, at the offset in the callback descriptor of the class. Do not keep the first result",
            Run = function(Test: Test)
                local Remote = Test:Make("RemoteFunction")

                RunAndWait(Test, function(): ()
                    Remote.OnClientInvoke = function(): () end
                end)
                CheckThread(Test, Test.Target(Remote, "OnClientInvoke"), "the thread of OnClientInvoke")
                Env.NewIndex(Remote, "OnClientInvoke", nil)
                Test:Equal(Test.Target(Remote, "OnClientInvoke"), nil, "the thread after an assignment of nil")
            end,
        },
        {
            Name = "returns the thread of a game script",
            Level = "Core",
            Expect = "in the lobby, a thread that runs a script of the game for the BindableFunction Caller, and nil for Unset",
            Fix = "Push the thread that assigned the callback, also when a script of the game did it. A new thread from lua_newthread has no stack, so it tells a script nothing",
            Run = function(Test: Test)
                local Caller = Lobby.NeedFixture(Test, "Shared", "Objects.Caller", "a game script with a callback")
                local Unset =
                    Lobby.NeedFixture(Test, "Shared", "Objects.Unset", "a BindableFunction without a callback")

                Test:Equal(Test.Target(Unset, "OnInvoke"), nil, "the thread of Unset")
                Instances.CheckGameThread(Test, Test.Target(Caller, "OnInvoke"), "the thread of Caller")
            end,
        },
        {
            Name = "rejects a value that is not an Instance",
            Level = "Strict",
            Expect = "nil, a table and a string as the object each raise an error",
            Fix = "Check the Instance tag of argument 1 before you read its pointer, and call luaL_argerror",
            Run = function(Test: Test)
                Test:Rejects("getcallbackthread with nil", Test.Target, nil, "OnInvoke")
                Test:Rejects("getcallbackthread with a table", Test.Target, {}, "OnInvoke")
                Test:Rejects("getcallbackthread with a string", Test.Target, "BindableFunction", "OnInvoke")
            end,
        },
    },
}

return Definition
