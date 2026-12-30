local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getconnections">

local GameCounts: { [string]: number } = {
    Three = 3,
    Disconnected = 0,
    None = 0,
}

local Definition: Types.Definition = {
    Name = "getconnections",
    Category = "Signals",
    Tier = "Standard",
    Aliases = { "get_signal_cons", "get_connections", "getsignals" },
    Purpose = "Returns an object for each connection of a signal, to inspect and control that connection",
    Signature = "getconnections(Signal: RBXScriptSignal): {Connection}",
    Cases = {
        {
            Name = "lists each connection once",
            Level = "Core",
            Expect = "a signal with two connections gives a table with two entries",
            Fix = "Walk the slot list of the signal and add one Connection object for each slot that is connected",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")

                Object.Changed:Connect(Signals.Recorder().Action)
                Object.Changed:Connect(Signals.Recorder().Action)
                Signals.List(Test, Test.Target, Object.Changed, 2, "the number of entries for two connections")
            end,
        },
        {
            Name = "lists only the given signal",
            Level = "Core",
            Expect = "connections of a second instance and of a second event are not in the list",
            Fix = "Find the slot list from the instance pointer and the event descriptor in the signal userdata, not from the event name or the class",
            Run = function(Test: Test)
                local First, Second = Test:Make("NumberValue"), Test:Make("NumberValue")
                local Record = Signals.Recorder()

                First.Changed:Connect(Record.Action)
                First.AncestryChanged:Connect(Signals.Recorder().Action)
                Second.Changed:Connect(Signals.Recorder().Action)
                Second.Changed:Connect(Signals.Recorder().Action)

                local Entry = Signals.Only(Test, Test.Target, First.Changed)

                Test:Equal(Entry.Function, Record.Action, "the function of the only entry")
            end,
        },
        {
            Name = "reads the connections of a game script",
            Level = "Core",
            Expect = "in the lobby, one entry whose Function belongs to the script Vault. It writes a secret into a table, and the server knows the secret. Three has 3 entries, Disconnected and None have none",
            Fix = "Push the function of each slot that belongs to the Luau state of the caller. Do not list only the connections that your own scripts made",
            Run = function(Test: Test)
                local Entry, Box: { Secret: string? } =
                    Signals.Only(Test, Test.Target, Signals.NeedGameSignal(Test, "Sealed")), {}
                local Action = Test:Type(Entry.Function, "function", "Connection.Function")

                Test:Runs("Connection.Function of the game script", Action, Box)
                Judge.CheckAnswer(Test, "Connection", Box.Secret, "the secret that the function wrote")

                for Name: string, Count: number in GameCounts do
                    local Signal = Signals.NeedGameSignal(Test, Name)

                    Signals.List(Test, Test.Target, Signal, Count, `the number of entries for {Name}`)
                end
            end,
        },
        {
            Name = "stops one connection of a game script",
            Level = "Core",
            Expect = "in the lobby, the signal Pair has two private functions of the script Vault. Disable on one entry stops only that function, and Enable starts it again. The server compares both counts",
            Fix = "Change the slot itself, whoever made the connection. A flag in your own object does not stop the function of another script",
            Run = function(Test: Test)
                local Pair = Lobby.NeedFixture(
                    Test,
                    "Shared",
                    "Objects.Signals.Pair",
                    "two private connections of a game script"
                )
                local Entry = Signals.List(Test, Test.Target, Pair.Event, 2, "the number of entries for Pair")[1]
                local Few: string?, Many: string? = string.match(Judge.Mark(Test, "SplitConnections"), "^(%d+) (%d+)$")
                local First: number, Second: number = tonumber(Few) or 0, tonumber(Many) or 0

                Test:Defer(function()
                    Entry:Enable()
                end)
                Entry:Disable()

                for Index: number = 1, Second do
                    if Index == Second - First + 1 then
                        Signals.Settle(Test)
                        Entry:Enable()
                    end

                    Pair:Fire()
                end

                Signals.Settle(Test)
                Test:True(
                    Judge.Seen(Test, "SplitConnections"),
                    `one function ran {First} times and the other one {Second} times`
                )
            end,
        },
        {
            Name = "gives an empty table for a signal without connections",
            Level = "Strict",
            Expect = "a table with no entries, not nil",
            Fix = "Create the result table before you read the slot list. A signal that nobody used has no slot list at all, so handle that null pointer",
            Run = function(Test: Test)
                local Signal: RBXScriptSignal = Test:Make("NumberValue").Changed

                Signals.List(Test, Test.Target, Signal, 0, "the number of entries for an unused signal")
            end,
        },
        {
            Name = "Function is the connected function",
            Level = "Core",
            Expect = "each entry has the same function object that the script gave to Connect",
            Fix = "Push the closure from the registry reference in the slot with lua_getref. A clone or a new C closure is not equal to the original",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local First, Second = Signals.Recorder(), Signals.Recorder()

                Object.Changed:Connect(First.Action)
                Object.Changed:Connect(Second.Action)

                local List = Signals.List(Test, Test.Target, Object.Changed, 2, "the number of entries")
                local Functions: { unknown } = { List[1].Function, List[2].Function }

                Test:Contains(Functions, First.Action, "the Function fields of both entries")
                Test:Contains(Functions, Second.Action, "the Function fields of both entries")
            end,
        },
        {
            Name = "Thread is a thread",
            Level = "Core",
            Expect = "the Thread field of a connection that this script made is a thread",
            Fix = "The Luau slot stores a reference to the thread that called Connect. Push it with lua_getref, and do not return the lua_State pointer as a number or userdata",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Test:Type(Link.Entry.Thread, "thread", "Connection.Thread")
            end,
        },
        {
            Name = "Thread is the thread that made the connection",
            Level = "Strict",
            Expect = "for each connection, Thread is the coroutine that called Connect, and not the thread that calls getconnections",
            Fix = "sUNC and UNC define Thread like this. Push the thread reference that the slot stores, and do not push the lua_State of the caller or the main thread",
            Run = function(Test: Test)
                for Owner: thread, v: Signals.OwnLink in Signals.LinksFromThreads(Test) do
                    local Thread: unknown = Signals.Only(Test, Test.Target, v.Object.Changed).Thread

                    Test:Differs(Thread, coroutine.running(), "Connection.Thread, compared with the thread that asks")
                    Test:Equal(Thread, Owner, "Connection.Thread")
                end
            end,
        },
        {
            Name = "LuaConnection is true for a script connection",
            Level = "Core",
            Expect = "LuaConnection is exactly true when a script called Connect",
            Fix = "Set the field from the C++ type of the slot: true for the slot type that calls Luau functions, false for engine slots",
            Run = function(Test: Test)
                Test:True(Signals.Pair(Test, Test.Target).Entry.LuaConnection, "Connection.LuaConnection")
            end,
        },
        {
            Name = "ForeignState is false for your own connection",
            Level = "Core",
            Expect = "ForeignState is exactly false for a connection that this script made",
            Fix = "Compare the global_State (L->global) of the slot with the global_State of the caller. Return true only if they differ or if there is no Luau state",
            Run = function(Test: Test)
                Test:False(Signals.Pair(Test, Test.Target).Entry.ForeignState, "Connection.ForeignState")
            end,
        },
        {
            Name = "handles a connected C function",
            Level = "Strict",
            Expect = "Connect(print) gives Function == print, LuaConnection == true and ForeignState == false",
            Fix = "LuaConnection tells who called Connect, not which kind of closure was connected. Do not fill it with isLfunction or iscclosure",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")

                Object.Changed:Connect(print)

                local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                Test:Equal(Entry.Function, print, "Connection.Function")
                Test:True(Entry.LuaConnection, "Connection.LuaConnection")
                Test:False(Entry.ForeignState, "Connection.ForeignState")
            end,
        },
        {
            Name = "Enabled follows Disable and Enable",
            Level = "Core",
            Expect = "Enabled is true for a new connection, false after Disable and true again after Enable",
            Fix = "Read the current state of the slot when a script indexes Enabled. A value that you copy into a table one time becomes wrong",
            Run = function(Test: Test)
                local Entry = Signals.Pair(Test, Test.Target).Entry

                Test:True(Entry.Enabled, "Enabled of a new connection")
                Entry:Disable()
                Test:False(Entry.Enabled, "Enabled after Disable")
                Entry:Enable()
                Test:True(Entry.Enabled, "Enabled after Enable")
            end,
        },
        {
            Name = "Fire calls only this connection",
            Level = "Core",
            Expect = "Fire with a random number runs the function of the entry one time with this number, and no other function of the signal",
            Fix = "Call the function of this one slot. Do not fire the signal, because that also runs all other connections",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                local Value: number = Values.RandomNumber()

                Link.Entry:Fire(Value)
                Test:Until(function(): boolean
                    return Link.First.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Link.First.Count, 1, "the number of calls of the function of this entry")
                Test:Equal(Link.First.Values[1], Value, "the first value that the function got")
                Test:Equal(Link.Second.Count, 0, "the number of calls of the other function")
            end,
        },
        {
            Name = "Fire runs the function before it returns",
            Level = "Strict",
            Expect = "the function already ran on the line after Fire, also in a game with deferred signals",
            Fix = "Resume the function at once, as task.spawn does. Do not send the call through the deferred event queue. Defer is the method that waits",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Fire(7)
                Test:Equal(Link.First.Count, 1, "the number of calls on the line after Fire")
            end,
        },
        {
            Name = "Fire keeps the number of values",
            Level = "Strict",
            Expect = 'Fire(7, nil, "x", nil) gives the function exactly 4 values',
            Fix = "Take the count from lua_gettop, or use table.pack with its n field. The # operator on a table with nil values gives a wrong count",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Fire(7, nil, "x", nil)
                Test:Until(function(): boolean
                    return Link.First.Count > 0
                end)
                Test:Same(Link.First.Values, table.pack(7, nil, "x", nil), "the values that the function got")
            end,
        },
        {
            Name = "Fire supports a function that yields",
            Level = "Strict",
            Expect = "a function that calls task.wait() continues after the wait and finishes",
            Fix = "Make a new thread with lua_newthread, move the function and the values to it with lua_xmove, then resume it. With lua_call the function cannot yield across the C call",
            Run = function(Test: Test)
                local Object, Finished: boolean = Test:Make("NumberValue"), false

                Object.Changed:Connect(function()
                    task.wait()
                    Finished = true
                end)

                local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                Test:Runs("Fire on a function that yields", function()
                    Entry:Fire(7)
                end)
                Test:True(
                    Test:Until(function(): boolean
                        return Finished
                    end),
                    "the function finished after its task.wait()"
                )
            end,
        },
        {
            Name = "Fire keeps the rights of the function",
            Level = "Strict",
            Expect = "a function of this script can call Instance:GetDebugId() when Fire runs it, as it can in a normal thread",
            Fix = "Copy the identity and the capabilities of the thread that connected the function to the new thread",
            Run = function(Test: Test)
                local Object, HasRight: boolean? = Test:Make("NumberValue"), nil

                Object.Changed:Connect(function()
                    HasRight = Identity.CanReadId(Object)
                end)
                Signals.Only(Test, Test.Target, Object.Changed):Fire(7)
                Test:Until(function(): boolean
                    return HasRight ~= nil
                end)
                Identity.CheckRights(Test, HasRight, "a function that Fire runs")
            end,
        },
        {
            Name = "Fire does not change the instance",
            Level = "Strict",
            Expect = "Fire(7) on NumberValue.Changed leaves Value at 0",
            Fix = "Call the connected function directly. Do not set the property to cause the event",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Fire(7)
                Test:Until(function(): boolean
                    return Link.First.Count > 0
                end)
                Test:Equal(Link.First.Count, 1, "the number of calls after Fire")
                Test:Equal(Link.Object.Value, 0, "NumberValue.Value after Fire")
            end,
        },
        {
            Name = "Defer calls the function with its values",
            Level = "Core",
            Expect = "Defer with a random number and a random text runs the function of the entry one time with both values",
            Fix = "Give the function and all values to task.defer. Keep a reference to them until the call, so that the garbage collector does not free them",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                local Number: number, Text: string = Values.RandomNumber(), Test:Random()

                Link.Entry:Defer(Number, Text)
                Test:Until(function(): boolean
                    return Link.First.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Link.First.Count, 1, "the number of calls of the function of this entry")
                Test:Same(Link.First.Values, table.pack(Number, Text), "the values that the function got")
                Test:Equal(Link.Second.Count, 0, "the number of calls of the other function")
            end,
        },
        {
            Name = "Defer waits for the current thread",
            Level = "Strict",
            Expect = "the function did not run yet on the line after Defer, and runs later",
            Fix = "Use the queue of task.defer. Defer must not be a second name for Fire",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Defer(11)
                Test:Equal(Link.First.Count, 0, "the number of calls on the line after Defer")
                Test:True(
                    Test:Until(function(): boolean
                        return Link.First.Count > 0
                    end),
                    "the function ran later"
                )
            end,
        },
        {
            Name = "Disable stops events for this connection",
            Level = "Core",
            Expect = "a real event does not run the disabled function, and still runs the other one",
            Fix = "Mark this one slot so that the signal skips its call, for example with a function pointer that does nothing. Do not change other slots",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Disable()
                Link.Object.Value = 1
                Signals.Settle(Test)

                Test:Equal(Link.First.Count, 0, "the number of calls of the disabled function")
                Test:Equal(Link.Second.Count, 1, "the number of calls of the other function")
            end,
        },
        {
            Name = "Enable starts events again",
            Level = "Core",
            Expect = "after Disable and Enable, one real event runs the function one time with the event value",
            Fix = "Save the original call pointer of the slot in Disable and write it back in Enable. Do not connect the function a second time",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Disable()
                Link.Object.Value = 1
                Signals.Settle(Test)

                local Before: number = Link.First.Count

                Link.Entry:Enable()
                Link.Object.Value = 2
                Signals.Settle(Test)

                Test:Equal(Link.First.Count - Before, 1, "the number of calls for one event after Enable")
                Test:Equal(Link.First.Values[1], 2, "the event value after Enable")
            end,
        },
        {
            Name = "one Enable undoes two Disable calls",
            Level = "Strict",
            Expect = "after Disable, Disable and Enable, a real event runs the function",
            Fix = "The state is a flag, not a counter. If Disable saves the original call pointer, it must not save the replacement on the second call",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Disable()
                Link.Entry:Disable()
                Link.Entry:Enable()
                Link.Object.Value = 1
                Signals.Settle(Test)

                Test:Equal(Link.First.Count, 1, "the number of calls for one event")
            end,
        },
        {
            Name = "a new list shows and controls the same state",
            Level = "Strict",
            Expect = "after Disable, a new getconnections call gives Enabled == false, and Enable on that new entry works",
            Fix = "Keep the state in the slot, or in one record for each slot pointer. Do not keep it in the Connection object, because each call can make a new object",
            Run = function(Test: Test)
                local Object, Record = Test:Make("NumberValue"), Signals.Recorder()

                Object.Changed:Connect(Record.Action)
                Signals.Only(Test, Test.Target, Object.Changed):Disable()

                local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                Test:False(Entry.Enabled, "Enabled in a new list after Disable")
                Entry:Enable()
                Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Record.Count, 1, "the number of calls after Enable on the new entry")
            end,
        },
        {
            Name = "Disable does not disconnect",
            Level = "Strict",
            Expect = "RBXScriptConnection.Connected stays true and the connection stays in the list",
            Fix = "Do not clear the connected flag of the slot and do not unlink the slot. Skip only its call",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local Native: RBXScriptConnection = Object.Changed:Connect(Signals.Recorder().Action)

                Signals.Only(Test, Test.Target, Object.Changed):Disable()
                Test:True(Native.Connected, "RBXScriptConnection.Connected after Disable")
                Signals.List(Test, Test.Target, Object.Changed, 1, "the number of entries after Disable")
            end,
        },
        {
            Name = "Disconnect removes the connection",
            Level = "Core",
            Expect = "the native connection is closed, the entry leaves the list and only the other function gets events",
            Fix = "Call the native disconnect of the slot, the same function that RBXScriptConnection:Disconnect() uses. It is not enough to forget the Connection object",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Entry:Disconnect()
                Test:False(Link.Native.Connected, "RBXScriptConnection.Connected after Disconnect")
                Signals.List(Test, Test.Target, Link.Object.Changed, 1, "the number of entries after Disconnect")

                Link.Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Link.First.Count, 0, "the number of calls of the disconnected function")
                Test:Equal(Link.Second.Count, 1, "the number of calls of the other function")
            end,
        },
        {
            Name = "forgets a natively disconnected connection",
            Level = "Core",
            Expect = "after RBXScriptConnection:Disconnect(), only the other connection is in the list",
            Fix = "Do not cache the list for a signal. Read the slots at each call, and skip each slot whose connected flag is clear",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Link.Native:Disconnect()

                local Entry = Signals.Only(Test, Test.Target, Link.Object.Changed)

                Test:Equal(Entry.Function, Link.Second.Action, "the function of the entry that is left")
            end,
        },
        {
            Name = "lists a Once connection until it fires",
            Level = "Strict",
            Expect = "one entry before the event and no entry after it",
            Fix = "Treat a Once slot as a normal slot. Roblox clears its connected flag when the event fires, so check the flag at each call",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()

                Object.Event:Once(Record.Action)
                Signals.List(Test, Test.Target, Object.Event, 1, "the number of entries before the event")
                Object:Fire()
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls of the Once function")
                Signals.List(Test, Test.Target, Object.Event, 0, "the number of entries after the event")
            end,
        },
        {
            Name = "the function cannot reach your script",
            Level = "Strict",
            Expect = "a function that Fire runs has no caller, as with a real event",
            Fix = "Resume the function on its own thread, as the engine does. If Fire calls it from the thread of your script, getfenv(3) gives a script of the game your global table with all executor functions",
            Run = function(Test: Test)
                Signals.HasNoCaller(Test, "Connection:Fire", function(Signal): ()
                    Signals.Only(Test, Test.Target, Signal):Fire()
                end)
            end,
        },
        {
            Name = "a connection that is gone is not enabled",
            Level = "Strict",
            Expect = "Enabled is false after Disconnect, and after the event of a Once connection and of a waiting thread",
            Fix = "Read the state of the slot each time a script asks for Enabled. If you copy the value into a table, it stays true",
            Run = function(Test: Test)
                local Pair = Signals.Pair(Test, Test.Target)

                Pair.Entry:Disconnect()
                Test:Equal(Pair.Entry.Enabled, false, "Enabled after Disconnect")

                for _, Method: string in { "Once", "Wait" } do
                    local Object: any = Test:Make("NumberValue")

                    task.spawn(function(): ()
                        Object.Changed[Method](Object.Changed, function(): () end)
                    end)

                    local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                    Object.Value = 1
                    Signals.Settle(Test)
                    Test:Equal(Entry.Enabled, false, `Enabled after the event of {Method}`)
                end
            end,
        },
        {
            Name = "Disable and Enable work on a thread that waits",
            Level = "Strict",
            Expect = "a thread in Signal:Wait() sleeps through an event while its connection is off, and the next event after Enable wakes it up",
            Fix = "Signal:Wait() uses its own slot type. Skip the slot while it is off, but keep its thread, because the slot is the only thing that can resume it",
            Run = function(Test: Test)
                local Object, Got: number? = Test:Make("NumberValue"), nil
                local Waiter: thread = task.spawn(function(): ()
                    Got = Object.Changed:Wait()
                end)
                local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                Test:Equal(Entry.Thread, Waiter, "Connection.Thread of the waiting thread")
                Entry:Disable()
                Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Got, nil, "the value that Wait returned while the connection was off")
                Entry:Enable()
                Object.Value = 2
                Signals.Settle(Test)
                Test:Equal(Got, 2, "the value that Wait returned after Enable")
            end,
        },
        {
            Name = "an Instance has no connections",
            Level = "Strict",
            Expect = "getconnections with a Folder in place of a signal raises an error or gives an empty table",
            Fix = "Check that argument 1 is an RBXScriptSignal by its userdata tag before you read its slots",
            Run = function(Test: Test)
                local Success: boolean, List: any = pcall(Test.Target :: ExecutorTypes.Function, Test:Make("Folder"))

                Test:Equal(Success and type(List) == "table" and next(List) or nil, nil, "the first key of the result")
                Test:True(
                    not Success or List == nil or type(List) == "table",
                    "the call gives a table, nil or an error"
                )
            end,
        },
        {
            Name = "lists a thread that waits",
            Level = "Strict",
            Expect = "a thread in Signal:Wait() is one entry, and it still wakes up with the event value",
            Fix = "Signal:Wait() uses its own slot type. Include that type in the walk, and do not change its thread",
            Run = function(Test: Test)
                local Object, Got: number? = Test:Make("NumberValue"), nil

                task.spawn(function()
                    Got = Object.Changed:Wait()
                end)

                local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                Test:Differs(Env.Read(Entry, "LuaWaitConnection"), false, "the optional field LuaWaitConnection")
                Object.Value = 3
                Signals.Settle(Test)
                Test:Equal(Got, 3, "the value that Wait returned")
                Signals.List(Test, Test.Target, Object.Changed, 0, "the number of entries after the wait")
            end,
        },
        {
            Name = "is empty after Destroy",
            Level = "Strict",
            Expect = "the saved signal of a destroyed instance has no entries",
            Fix = "Destroy clears the connected flag of each slot. Check that flag, and do not return slots from a cache",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local Signal: RBXScriptSignal = Object.Changed

                Signal:Connect(Signals.Recorder().Action)
                Signals.List(Test, Test.Target, Signal, 1, "the number of entries before Destroy")
                Object:Destroy()
                Signals.List(Test, Test.Target, Signal, 0, "the number of entries after Destroy")
            end,
        },
        {
            Name = "supports GetPropertyChangedSignal",
            Level = "Strict",
            Expect = "a second GetPropertyChangedSignal call for the same property gives the same connection",
            Fix = "Property signals live in a separate table of the instance and have no event descriptor. Read the slot list from the signal object itself",
            Run = function(Test: Test)
                local Object, Record = Test:Make("Folder"), Signals.Recorder()

                Object:GetPropertyChangedSignal("Name"):Connect(Record.Action)

                local Entry = Signals.Only(Test, Test.Target, Object:GetPropertyChangedSignal("Name"))

                Test:Equal(Entry.Function, Record.Action, "the function of the only entry")
            end,
        },
        {
            Name = "a hook on Function changes the event",
            Level = "Strict",
            Expect = "after hookfunction on the field Function, the next event runs the hook",
            Fix = "Push the closure that the slot holds. A copy or a wrapper is another function, so a hook on it never runs for a real event",
            Run = function(Test: Test)
                local Object, Heard: string? = Test:Make("NumberValue"), nil

                Object.Changed:Connect(function(): ()
                    Heard = "the old function"
                end)
                local Entry = Signals.Only(Test, Test.Target, Object.Changed)

                Hooks.Replace(Test, Test:Type(Entry.Function, "function", "Connection.Function"), function(): ()
                    Heard = "the hook"
                end)
                Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Heard, "the hook", "the function that ran for the event")
            end,
        },
        {
            Name = "has no small limit",
            Level = "Strict",
            Expect = "2500 connections give 2500 entries with 2500 different functions",
            Fix = "Do not collect the slots in a buffer with a fixed size, and do not stop the walk at a count. Stop at the end of the list",
            Run = function(Test: Test)
                local Signal: RBXScriptSignal, Total: number = Test:Make("BindableEvent").Event, 0
                local Seen: { [unknown]: boolean }, Count: number = {}, 0

                for Index: number = 1, 2500 do
                    Signal:Connect(function()
                        Total += Index
                    end)
                end

                for _, v: ExecutorTypes.Connection in
                    Signals.List(Test, Test.Target, Signal, 2500, "the number of entries")
                do
                    local Action = v.Function

                    if Action and not Seen[Action] then
                        Seen[Action] = true
                        Count += 1
                    end
                end

                Test:Equal(Count, 2500, "the number of different functions")
            end,
        },
        {
            Name = "the optional field Connected is correct",
            Level = "Strict",
            Expect = "if the object has Connected, it is true for a live or disabled connection and false after Disconnect",
            Fix = "Read the connected flag of the slot. Enabled and Connected are different states. You can also remove the field, because no standard has it",
            Run = function(Test: Test)
                local Link = Signals.Pair(Test, Test.Target)

                Test:Differs(Env.Read(Link.Entry, "Connected"), false, "Connected of a live connection")
                Link.Entry:Disable()
                Test:Differs(Env.Read(Link.Entry, "Connected"), false, "Connected of a disabled connection")
                Link.Entry:Disconnect()
                Test:Differs(Env.Read(Link.Entry, "Connected"), true, "Connected after Disconnect")
            end,
        },
        {
            Name = "reads engine connections",
            Level = "Strict",
            Expect = "each entry of an engine signal has a boolean in Enabled, ForeignState and LuaConnection",
            Fix = "Check the type of each slot before you read its Luau fields. An engine slot has no Luau reference, so that read uses random memory and can crash",
            Run = function(Test: Test)
                local Found = Signals.Engine(Test, Test.Target)

                if #Found == 0 then
                    Test:Skip("the engine signals of this game have no connections now")
                end

                for _, v: ExecutorTypes.Connection in Found do
                    for _, Key: string in { "Enabled", "ForeignState", "LuaConnection" } do
                        Test:Type(Env.Read(v, Key), "boolean", `Connection.{Key} of an engine signal`)
                    end
                end
            end,
        },
        {
            Name = "lists the connections of Roblox itself",
            Level = "Strict",
            Expect = "InputBegan, WindowFocused, Idled and DescendantAdded have at least one entry that no script of the game made",
            Fix = "Do not leave out a slot because its Luau state is another one or because it has no function. Add an object with ForeignState = true for it, because scripts disable such connections of Idled",
            Run = function(Test: Test)
                local Count: number = 0

                for _, v: ExecutorTypes.Connection in Signals.Engine(Test, Test.Target) do
                    local Action: ExecutorTypes.Function? = Env.Read(v, "Function")

                    if Action then
                        Count += string.find(debug.info(Action, "s"), "^Core") and 1 or 0
                    elseif Env.Read(v, "ForeignState") ~= false then
                        Count += 1
                    end
                end

                Test:True(Count > 0, `at least one of the entries is of Roblox itself (found: {Count})`)
            end,
        },
        {
            Name = "hides the values of foreign connections",
            Level = "Strict",
            Expect = "a CoreScript or C++ connection has ForeignState == true, and its Function and Thread are nil",
            Fix = "Compare the global_State of the slot with your own before you push a value. A closure of another Luau VM on your stack corrupts the garbage collector",
            Run = function(Test: Test)
                local Count: number = 0

                for _, v: ExecutorTypes.Connection in Signals.Engine(Test, Test.Target) do
                    if not v.LuaConnection then
                        Test:True(v.ForeignState, "ForeignState of a C++ connection")
                    end

                    if v.ForeignState then
                        Count += 1
                        Test:Equal(v.Function, nil, "Function of a foreign connection")
                        Test:Equal(v.Thread, nil, "Thread of a foreign connection")
                    end
                end

                if Count == 0 then
                    Test:Skip("the engine signals of this game have no foreign connections now")
                end
            end,
        },
    },
}

return Definition
