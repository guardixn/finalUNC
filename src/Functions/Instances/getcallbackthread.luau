local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"getcallbackthread">

local function Assign(Test: Test, Object: any, Property: string): (thread, () -> number)
    local Calls: number = 0
    local Thread: thread = task.spawn(function()
        Object[Property] = function(): ()
            Calls += 1
        end
        coroutine.yield()
    end)

    Test:Defer(function()
        task.cancel(Thread)
    end)

    return Thread, function(): number
        return Calls
    end
end

local function CheckThread(Test: Test, Thread: any, What: string): ()
    Test:Type(Thread, "thread", What)
    Test:Differs(Thread, coroutine.running(), `{What}, compared with the thread that calls the function`)
end

local Definition: Types.Definition = {
    Name = "getcallbackthread",
    Category = "Instances",
    Tier = "Extended",
    Aliases = { "get_callback_thread" },
    Purpose = "Returns the thread that owns the function of a callback property, such as OnInvoke",
    Signature = "getcallbackthread(Object: Instance, Property: string): thread?",
    Cases = {
        {
            Name = "returns the thread of a callback",
            Level = "Core",
            Expect = "a thread for a BindableFunction whose OnInvoke has a function. It is not the thread that asks, and the function does not run",
            Fix = "The callback slot of the object holds a reference to the function and one to its thread. Push the second one with lua_getref",
            Run = function(Test: Test)
                local Bindable = Test:Make("BindableFunction")
                local Owner: thread, CountCalls: () -> number = Assign(Test, Bindable, "OnInvoke")
                local Thread = Test.Target(Bindable, "OnInvoke")

                CheckThread(Test, Thread, "the thread of OnInvoke")
                Test:Equal(CountCalls(), 0, "the number of calls of the callback")
                Test:Note(`This {Thread == Owner and "is" or "is not"} the thread that assigned the callback`)
            end,
        },
        {
            Name = "returns nil without a callback",
            Level = "Core",
            Expect = "nil for a new BindableFunction, although another one has a callback",
            Fix = "If the slot is empty, call lua_pushnil and return 1. Do not return the calling thread as a default",
            Run = function(Test: Test)
                local Empty, Filled = Test:Make("BindableFunction"), Test:Make("BindableFunction")
                local _, CountCalls: () -> number = Assign(Test, Filled, "OnInvoke")

                CheckThread(Test, Test.Target(Filled, "OnInvoke"), "the thread of the object with a callback")
                Test:Equal(CountCalls(), 0, "the number of calls of the callback")
                Test:Equal(Test.Target(Empty, "OnInvoke"), nil, "the thread of the object without a callback")
            end,
        },
        {
            Name = "follows a new assignment",
            Level = "Strict",
            Expect = "a thread for RemoteFunction.OnClientInvoke, and nil after OnClientInvoke = nil",
            Fix = "Read the slot on each call, at the offset in the callback descriptor of the class. Do not keep the first result",
            Run = function(Test: Test)
                local Remote = Test:Make("RemoteFunction")

                Assign(Test, Remote, "OnClientInvoke")
                CheckThread(Test, Test.Target(Remote, "OnClientInvoke"), "the thread of OnClientInvoke")
                Remote.OnClientInvoke = nil
                Test:Equal(Test.Target(Remote, "OnClientInvoke"), nil, "the thread after an assignment of nil")
            end,
        },
        {
            Name = "returns the thread of a game script",
            Level = "Strict",
            Expect = "in the lobby, a thread for the BindableFunction Caller that runs no code of another script, and nil for Unset",
            Fix = "Push the thread that assigned the callback, also when a script of the game did it",
            Run = function(Test: Test)
                local Caller = Lobby.NeedFixture(Test, "Shared", "Objects.Caller", "a game script with a callback")
                local Unset =
                    Lobby.NeedFixture(Test, "Shared", "Objects.Unset", "a BindableFunction without a callback")
                local Thread = Test.Target(Caller, "OnInvoke")

                CheckThread(Test, Thread, "the thread of Caller")

                local Stack: { string } = Witness.Stack(Witness.Game(Test), Thread)

                Test:True(
                    #Stack == 0 or Witness.StartsInGame(Stack),
                    `the thread runs a game script (its stack: {table.concat(Stack, ", ")})`
                )
                Test:Equal(Test.Target(Unset, "OnInvoke"), nil, "the thread of Unset")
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
