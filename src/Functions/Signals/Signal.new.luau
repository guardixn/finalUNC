local Env = require("@finalUNC/Core/Env")
local Identity = require("@finalUNC/Support/Identity")
local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"Signal.new">

local Definition: Types.Definition = {
    Name = "Signal.new",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "VoltSignal.new", "PsmSignal.new", "MadiumSignal.new", "SynSignal.new" },
    Purpose = "Makes a signal that scripts can connect to and fire, without an Instance",
    Signature = "Signal.new(): Signal",
    Cases = {
        {
            Name = "Fire runs each connected function",
            Level = "Core",
            Expect = 'Fire(7, "x") runs both connected functions one time with 7 and "x"',
            Fix = "Keep a list of registry references in the signal object. Fire calls each function in the list with all values",
            Run = function(Test: Test)
                local Object, First, Second = Test.Target(), Signals.Recorder(), Signals.Recorder()

                Object:Connect(First.Action)
                Object:Connect(Second.Action)
                Object:Fire(7, "x")
                Test:Until(function(): boolean
                    return First.Count > 0 and Second.Count > 0
                end)
                Signals.Settle(Test)

                for Name: string, v: any in { first = First, second = Second } do
                    Test:Equal(v.Count, 1, `the number of calls of the {Name} function`)
                    Test:Same(v.Values, table.pack(7, "x"), `the values that the {Name} function got`)
                end
            end,
        },
        {
            Name = "Disconnect stops one function",
            Level = "Core",
            Expect = "after Disconnect, Fire runs only the other function",
            Fix = "Disconnect removes the entry of its own connection from the list of the signal. Do not clear the whole list",
            Run = function(Test: Test)
                local Object, First, Second = Test.Target(), Signals.Recorder(), Signals.Recorder()
                local Connection = Object:Connect(First.Action)

                Object:Connect(Second.Action)
                Connection:Disconnect()
                Object:Fire(7)
                Test:Until(function(): boolean
                    return Second.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(First.Count, 0, "the number of calls of the disconnected function")
                Test:Equal(Second.Count, 1, "the number of calls of the other function")
            end,
        },
        {
            Name = "Once runs one time",
            Level = "Core",
            Expect = "two Fire calls run the Once function one time, with the values of the first call",
            Fix = "Remove the connection from the list when its function runs for the first time",
            Run = function(Test: Test)
                local Object, Single, Always = Test.Target(), Signals.Recorder(), Signals.Recorder()

                if Test.TargetName == "SynSignal.new" and Env.Read(Object, "Once") == nil then
                    Test:Skip("SynSignal has no Once method in its documentation")
                end

                Object:Connect(Always.Action)
                Object:Once(Single.Action)

                for Index: number = 1, 2 do
                    Object:Fire(Index)
                    Test:Until(function(): boolean
                        return Always.Count >= Index
                    end)
                    Signals.Settle(Test)
                end

                Test:Equal(Always.Count, 2, "the number of calls of the function from Connect")
                Test:Equal(Single.Count, 1, "the number of calls of the function from Once")
                Test:Equal(Single.Values[1], 1, "the value that the function from Once got")
            end,
        },
        {
            Name = "Wait returns all values of the next Fire",
            Level = "Core",
            Expect = 'a thread in Wait() continues after Fire(1, "two", 3) with these three values',
            Fix = "Yield the thread and keep a registry reference to it. In Fire, move all values with lua_xmove and resume the thread with the full count",
            Run = function(Test: Test)
                local Object, Values: any = Test.Target(), nil

                task.spawn(function()
                    Values = table.pack(pcall(function(): ...any
                        return Object:Wait()
                    end))
                end)
                Test:Equal(Values, nil, "the result of Wait before Fire")

                Object:Fire(1, "two", 3)
                Test:Until(function(): boolean
                    return Values ~= nil
                end)
                Test:Same(Values, table.pack(true, 1, "two", 3), "the success and the values of Wait")
            end,
        },
        {
            Name = "Fire keeps the number of values",
            Level = "Strict",
            Expect = "Fire(nil, 2, nil) gives the function exactly 3 values",
            Fix = "Take the count from lua_gettop, or use table.pack with its n field. The # operator gives a wrong count when a value is nil",
            Run = function(Test: Test)
                local Object, Record = Test.Target(), Signals.Recorder()

                Object:Connect(Record.Action)
                Object:Fire(nil, 2, nil)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Test:Same(Record.Values, table.pack(nil, 2, nil), "the values that the function got")
            end,
        },
        {
            Name = "function keeps the rights of its script",
            Level = "Strict",
            Expect = "a function that Fire runs can call Instance:GetDebugId(), as it can in a normal thread",
            Fix = "Give each new thread the identity and the capabilities of the thread that called Connect. A signal thread from lua_newthread starts without them",
            Run = function(Test: Test)
                local Object, Folder, HasRight: any = Test.Target(), Test:Make("Folder"), nil

                Object:Connect(function()
                    HasRight = Identity.CanReadId(Folder)
                end)
                Object:Fire()
                Test:Until(function(): boolean
                    return HasRight ~= nil
                end)
                Identity.CheckRights(Test, HasRight, "a function that Fire runs")
            end,
        },
        {
            Name = "two signals are independent",
            Level = "Strict",
            Expect = "Fire on one signal does not run a function of a second signal",
            Fix = "Store the connection list in each signal object. Do not share one list in the metatable or in a global",
            Run = function(Test: Test)
                local First, Second = Test.Target(), Test.Target()
                local Record, Other = Signals.Recorder(), Signals.Recorder()

                First:Connect(Record.Action)
                Second:Connect(Other.Action)
                First:Fire(7)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls on the signal that fired")
                Test:Equal(Other.Count, 0, "the number of calls on the second signal")
            end,
        },
        {
            Name = "Fire works without connections",
            Level = "Strict",
            Expect = "Fire on a new signal raises no error",
            Fix = "Handle an empty list in Fire. A new signal must have a list, not a null pointer",
            Run = function(Test: Test)
                local Object = Test.Target()

                Test:Runs("Fire on a signal without connections", function()
                    Object:Fire(7)
                end)
            end,
        },
        {
            Name = "the optional field Connected is correct",
            Level = "Strict",
            Expect = "if the connection has Connected, it is true for a live connection and false after Disconnect",
            Fix = "Read the state of the connection at each index. You can also remove the field, because only some executors have it",
            Run = function(Test: Test)
                local Connection = Test.Target():Connect(Signals.Recorder().Action)

                Test:Differs(Env.Read(Connection, "Connected"), false, "Connected of a live connection")
                Connection:Disconnect()
                Test:Differs(Env.Read(Connection, "Connected"), true, "Connected after Disconnect")
            end,
        },
    },
}

return Definition
