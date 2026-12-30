local Actors = require("@finalUNC/Support/Actors/Actors")
local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getcallbackvalue">
type Callback = () -> number

local ObjectCount: number = 8

local function NewCallback(): Callback
    local Number: number = Values.RandomNumber()

    return function(): number
        return Number
    end
end

local Definition: Types.Definition = {
    Name = "getcallbackvalue",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "getcallbackmember", "get_callback_value", "get_callback_member" },
    Purpose = "Reads the function that is assigned to a write-only callback property, such as OnInvoke",
    Signature = "getcallbackvalue(Object: Instance, Property: string): any?",
    Cases = {
        {
            Name = "returns the function of OnInvoke",
            Level = "Core",
            Expect = "the result is the same function (==) that was assigned to BindableFunction.OnInvoke",
            Fix = "Find the callback descriptor of the class, read the function ref that it stores in the object, and push it with lua_getref. Do not make a wrapper",
            Run = function(Test: Test)
                local Bindable, Callback = Test:Make("BindableFunction"), NewCallback()

                Bindable.OnInvoke = Callback

                local Result = Test:Runs("getcallbackvalue with OnInvoke", Test.Target, Bindable, "OnInvoke")

                Test:Equal(Result, Callback, "the return value")
            end,
        },
        {
            Name = "returns nil when nothing is assigned",
            Level = "Core",
            Expect = "nil and no error for a new BindableFunction, although another one has a callback",
            Fix = "If the stored ref is empty, call lua_pushnil and return 1. Do not raise an error, and do not search other objects",
            Run = function(Test: Test)
                local Empty, Filled, Callback =
                    Test:Make("BindableFunction"), Test:Make("BindableFunction"), NewCallback()

                Filled.OnInvoke = Callback

                local First = Test:Runs("getcallbackvalue with a callback", Test.Target, Filled, "OnInvoke")
                local Second = Test:Runs("getcallbackvalue without a callback", Test.Target, Empty, "OnInvoke")

                Test:Equal(First, Callback, "the callback of the other object")
                Test:Equal(Second, nil, "the callback of the new object")
            end,
        },
        {
            Name = "returns the function of OnClientInvoke",
            Level = "Core",
            Expect = "nil before the assignment, and the same function after it, for RemoteFunction.OnClientInvoke",
            Fix = "Get the member offset from the callback descriptor of the class. A fixed offset for OnInvoke does not work for RemoteFunction",
            Run = function(Test: Test)
                local Remote, Callback = Test:Make("RemoteFunction"), NewCallback()
                local Before = Test:Runs("getcallbackvalue before a write", Test.Target, Remote, "OnClientInvoke")

                Remote.OnClientInvoke = Callback

                local After = Test:Runs("getcallbackvalue after a write", Test.Target, Remote, "OnClientInvoke")

                Test:Equal(Before, nil, "the value before the assignment")
                Test:Equal(After, Callback, "the value after the assignment")
            end,
        },
        {
            Name = "reads a callback that only the server calls",
            Level = "Strict",
            Expect = "RemoteFunction.OnServerInvoke gives nil before the assignment and the same function after it, also on the client",
            Fix = "Read the member from its callback descriptor and do not ask if the client can call it. Roblox stores the function on both sides",
            Run = function(Test: Test)
                local Remote, Number: number = Test:Make("RemoteFunction"), Values.RandomNumber()
                local Before = Test:Runs("getcallbackvalue before a write", Test.Target, Remote, "OnServerInvoke")

                local function Callback(_: Player): number
                    return Number
                end

                Remote.OnServerInvoke = Callback

                local After = Test:Runs("getcallbackvalue after a write", Test.Target, Remote, "OnServerInvoke")

                Test:Equal(Before, nil, "the value before the assignment")
                Test:Equal(After, Callback, "the value after the assignment")
            end,
        },
        {
            Name = "reads the callback of a game script",
            Level = "Core",
            Expect = "in the lobby, the function that the script Vault gave to OnInvoke. It writes a secret into a table, and the server knows the secret. nil for Unset",
            Fix = "Read the function reference in the object, whoever assigned it. Do not hook __newindex to keep a list, because the game assigns callbacks before your executor starts",
            Run = function(Test: Test)
                local Sealed =
                    Lobby.NeedFixture(Test, "Shared", "Objects.Sealed", "a game script with a secret callback")
                local Unset =
                    Lobby.NeedFixture(Test, "Shared", "Objects.Unset", "a BindableFunction without a callback")
                local Callback, Box: { Secret: string? } =
                    Test:Runs("getcallbackvalue with Sealed", Test.Target, Sealed, "OnInvoke"), {}

                Test:Runs("the callback of Sealed", Test:Type(Callback, "function", "the callback of Sealed"), Box)
                Judge.CheckAnswer(Test, "Callback", Box.Secret, "the secret that the callback wrote")
                Test:Equal(Test.Target(Unset, "OnInvoke"), nil, "the callback of Unset")
            end,
        },
        {
            Name = "each object has its own value",
            Level = "Core",
            Expect = "eight BindableFunctions that get their callbacks in a random order each give their own function",
            Fix = "Read the ref from the object that you received. Do not search the garbage collector for a function that fits",
            Run = function(Test: Test)
                local Objects: { BindableFunction }, Callbacks: { [BindableFunction]: Callback } = {}, {}

                for Position = 1, ObjectCount do
                    Objects[Position] = Test:Make("BindableFunction")
                end

                for _, v: BindableFunction in Values.Shuffle(Objects) do
                    Callbacks[v] = NewCallback()
                    v.OnInvoke = Callbacks[v]
                end

                for Position: number, v: BindableFunction in Objects do
                    Test:Equal(Test.Target(v, "OnInvoke"), Callbacks[v], `the callback of object {Position}`)
                end
            end,
        },
        {
            Name = "follows a new assignment",
            Level = "Strict",
            Expect = "the second function after a second assignment, and nil after an assignment of nil",
            Fix = "Read the ref from the object on each call. Do not keep the first result in a table",
            Run = function(Test: Test)
                local Bindable, First, Second = Test:Make("BindableFunction"), NewCallback(), NewCallback()

                Bindable.OnInvoke = First
                Test:Equal(Test.Target(Bindable, "OnInvoke"), First, "the value after the first assignment")
                Bindable.OnInvoke = Second
                Test:Equal(Test.Target(Bindable, "OnInvoke"), Second, "the value after the second assignment")
                Env.NewIndex(Bindable, "OnInvoke", nil)
                Test:Equal(Test.Target(Bindable, "OnInvoke"), nil, "the value after an assignment of nil")
            end,
        },
        {
            Name = "does not call or remove the callback",
            Level = "Strict",
            Expect = "the callback does not run during the read, and Invoke still works after three reads",
            Fix = "Only push the function. Do not call it, and do not release its ref with lua_unref",
            Run = function(Test: Test)
                local Bindable = Test:Make("BindableFunction")
                local Calls: number = 0

                Bindable.OnInvoke = function(A: number, B: number): number
                    Calls += 1

                    return A + B
                end

                for _ = 1, 3 do
                    Test:Type(Test.Target(Bindable, "OnInvoke"), "function", "the return value")
                end

                Test:Equal(Calls, 0, "the number of calls during the reads")

                local Sum = Test:Runs("BindableFunction:Invoke after the reads", Bindable.Invoke, Bindable, 20, 22)

                Test:Equal(Sum, 42, "the result of Invoke")
            end,
        },
        {
            Name = "callback keeps its rights after a read",
            Level = "Strict",
            Expect = "after getcallbackvalue, OnInvoke of this script can still call GetDebugId when a thread with identity 2 calls Invoke",
            Fix = "Do not assign the callback again to read it. The new owner would be another thread, and the engine takes the identity and the capabilities from the owner",
            Run = function(Test: Test)
                local SetIdentity = Test:Need("setthreadidentity")
                local Bindable, Folder = Test:Make("BindableFunction"), Test:Make("Folder")
                local HasRight: unknown = nil

                Bindable.OnInvoke = Identity.CanReadId
                Test:Equal(Test.Target(Bindable, "OnInvoke"), Identity.CanReadId, "the return value")
                task.spawn(function()
                    SetIdentity(2)
                    HasRight = Bindable:Invoke(Folder)
                end)
                Test:Until(function()
                    return HasRight ~= nil
                end)
                Identity.CheckRights(Test, HasRight, "the callback of OnInvoke")
            end,
        },
        {
            Name = "gives no function of another Luau state",
            Level = "Strict",
            OptIn = "Crash",
            Timeout = 20,
            Expect = "nil or an error for a callback that code in an Actor assigned, if that Actor has its own Luau state",
            Fix = "Compare the global_State of the stored reference with the one of the caller before you call lua_getref. A function of another state corrupts the garbage collector",
            Run = function(Test: Test)
                local Bindable = Test:Make("BindableFunction", {
                    Name = Test:Random(),
                    Parent = workspace,
                })
                local Report = Actors.Run(Test, {
                    Hold = true,
                    Values = {
                        Bindable = Bindable.Name,
                    },
                    Body = [[workspace:WaitForChild(Report:GetAttribute("Bindable"), 5).OnInvoke = function() end
    Report:SetAttribute("State", tostring(string.format))]],
                })

                if Report:GetAttribute("State") == tostring(string.format) then
                    Test:Skip("the Actor uses the same Luau state as this check")
                end

                local Success: boolean, Result: any = pcall(Test.Target, Bindable, "OnInvoke")

                Test:Equal(Success and type(Result) or "nil", "nil", "the type of the callback from the Actor")
            end,
        },
        {
            Name = "returns a C function",
            Level = "Strict",
            Expect = "a callback from newcclosure comes back as the same function",
            Fix = "Push the object of the ref without a test of its kind. lua_isLfunction is false for a C closure",
            Run = function(Test: Test)
                local Bindable = Test:Make("BindableFunction")
                local Callback = Test:Need("newcclosure")(function() end)

                Bindable.OnInvoke = Callback
                Test:Equal(Test.Target(Bindable, "OnInvoke"), Callback, "the return value")
            end,
        },
        {
            Name = "does not read a normal property",
            Level = "Strict",
            Expect = "an error or nil for the property Name, which is not a callback",
            Fix = "Accept only a member whose descriptor is a callback. For each other member, raise an error or return nil",
            Run = function(Test: Test)
                local Bindable = Test:Make("BindableFunction")
                local Success: boolean, Result: any = pcall(Test.Target, Bindable, "Name")

                Test:Equal(Success and Result or nil, nil, "the result for the property Name")
            end,
        },
        {
            Name = "rejects wrong arguments",
            Level = "Strict",
            Expect = "an error for nil, a table or a string as the object, and for a missing property name",
            Fix = "Check the Instance tag of argument 1 and use luaL_checkstring for argument 2 before you read memory",
            Run = function(Test: Test)
                Test:Rejects("getcallbackvalue with nil as the object", Test.Target, nil, "OnInvoke")
                Test:Rejects("getcallbackvalue with a table as the object", Test.Target, {}, "OnInvoke")
                Test:Rejects("getcallbackvalue with a string as the object", Test.Target, "Part", "OnInvoke")
                Test:Rejects("getcallbackvalue without a property name", Test.Target, Test:Make("BindableFunction"))
            end,
        },
    },
}

return Definition
