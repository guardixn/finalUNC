local Actors = require("@finalUNC/Support/Actors/Actors")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"firesignal">

local Definition: Types.Definition = {
    Name = "firesignal",
    Category = "Signals",
    Tier = "Standard",
    Aliases = { "fire_signal" },
    Lane = "Listener",
    Purpose = "Runs all Luau functions that are connected to a signal, with the values that you give",
    Signature = "firesignal(Signal: RBXScriptSignal, ...: any): ()",
    Cases = {
        {
            Name = "runs each connected function once",
            Level = "Core",
            Expect = "Sound.DidLoop of a new Sound has three connected functions. Each one runs one time with the random text and the random number of the call",
            Fix = "Walk the whole slot list of the signal. Read the next pointer before each call, because the function can disconnect its own slot. BindableEvent:Fire and a write to a property cannot make this event",
            Run = function(Test: Test)
                Signals.CheckFire(Test, Test.Target)
            end,
        },
        {
            Name = "runs the function of a game script",
            Level = "Core",
            Expect = "in the lobby, a private function of the script Vault runs one time for each call. The check calls firesignal a random number of times",
            Fix = "Call each function that belongs to the Luau state of the caller, whoever connected it. Do not skip the connections of the game",
            Run = function(Test: Test)
                Signals.CheckListener(Test, Test.Target)
            end,
        },
        {
            Name = "runs a function in an Actor",
            Level = "Strict",
            OptIn = "Crash",
            Timeout = 20,
            Expect = "code in an Actor connects to the event. It gets the values of BindableEvent:Fire, and then the values of firesignal",
            Fix = "One signal holds the connections of all Luau states. For a slot of another state, copy each value to that state, make the thread there and resume it. Never push a function of one state on another one",
            Run = function(Test: Test)
                local First: string, Second: string = Test:Random(), Test:Random()
                local Bindable = Test:Make("BindableEvent", {
                    Name = Test:Random(),
                    Parent = workspace,
                })
                local Report = Actors.Run(Test, {
                    Hold = true,
                    Values = {
                        Bindable = Bindable.Name,
                    },
                    Body = [[workspace:WaitForChild(Report:GetAttribute("Bindable"), 5).Event:Connect(function(Text)
        Report:SetAttribute("Got", Text)
    end)]],
                })

                local function Arrives(Text: string): boolean
                    return Test:Until(function(): boolean
                        return Report:GetAttribute("Got") == Text
                    end)
                end

                Bindable:Fire(First)

                if not Arrives(First) then
                    Test:Skip("the function in the Actor does not run for BindableEvent:Fire either")
                end

                Test.Target(Bindable.Event, Second)
                Test:True(Arrives(Second), "the function in the Actor got the text of firesignal")
            end,
        },
        {
            Name = "runs a Once function one time",
            Level = "Strict",
            Expect = "of two firesignal calls, only the first one runs a function from Signal:Once(), with its 3 values",
            Fix = "A Once slot is a normal Luau slot with a flag. Call its function, and disconnect the slot before the call, as the engine does",
            Run = function(Test: Test)
                local Object = Test:Make("BindableEvent")
                local Single, Always = Signals.Recorder(), Signals.Recorder()

                Object.Event:Once(Single.Action)
                Object.Event:Connect(Always.Action)
                Test.Target(Object.Event, 1, nil, 3)
                Test.Target(Object.Event, 2)
                Test:Until(function(): boolean
                    return Always.Count > 1
                end)
                Signals.Settle(Test)

                Test:Equal(Always.Count, 2, "the number of calls of the function from Connect")
                Test:Equal(Single.Count, 1, "the number of calls of the function from Once")
                Test:Same(Single.Values, table.pack(1, nil, 3), "the values that the function from Once got")
            end,
        },
        {
            Name = "wakes a thread in Wait",
            Level = "Strict",
            Expect = "a thread in Signal:Wait() continues with the 3 values of firesignal",
            Fix = "A slot from Wait has a thread and no function. Resume that thread with the values. A loop over Connection.Function misses it",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()
                local Thread: thread = task.spawn(function(): ()
                    Record.Action(Object.Event:Wait())
                end)

                Test:Defer(function()
                    if coroutine.status(Thread) == "suspended" then
                        task.cancel(Thread)
                    end
                end)
                Test.Target(Object.Event, 1, nil, 3)
                Test:True(
                    Test:Until(function(): boolean
                        return Record.Count > 0
                    end),
                    "Wait returned in 3 seconds"
                )
                Test:Same(Record.Values, table.pack(1, nil, 3), "the values that Wait returned")
            end,
        },
        {
            Name = "runs the functions before it returns",
            Level = "Strict",
            Expect = "the function already ran on the line after firesignal, also in a game with deferred signals",
            Fix = "Resume each function at once and ignore Workspace.SignalBehavior. Do not send the call through the event queue of the engine",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()

                Object.Event:Connect(Record.Action)
                Test.Target(Object.Event)
                Test:Equal(Record.Count, 1, "the number of calls on the line after firesignal")
            end,
        },
        {
            Name = "keeps the number of values",
            Level = "Strict",
            Expect = "no values give 0 values, and nil values at any position are counted",
            Fix = "Take the count from lua_gettop minus the signal, or use table.pack with its n field. The # operator stops at a nil value",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()

                Object.Event:Connect(Record.Action)

                local function Check(...: number?): ()
                    local Before: number, Amount: number = Record.Count, select("#", ...)

                    Test.Target(Object.Event, ...)
                    Test:Until(function(): boolean
                        return Record.Count > Before
                    end)
                    Test:Equal(Record.Count, Before + 1, `the number of calls for a call with {Amount} values`)
                    Test:Same(Record.Values, table.pack(...), `the values of a call with {Amount} values`)
                end

                Check()
                Check(nil, 2)
                Check(1, nil)
                Check(nil, nil, nil)
            end,
        },
        {
            Name = "passes values by reference",
            Level = "Strict",
            Expect = "the function gets the same table and the same function that the caller gave",
            Fix = "Push the original values. If you convert them to engine values first, as BindableEvent:Fire does, the function gets copies",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()
                local Value: { [Instance]: boolean } = {
                    [Object] = true,
                }

                Object.Event:Connect(Record.Action)
                Test.Target(Object.Event, Value, Record.Action)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Test:True(rawequal(Record.Values[1], Value), "the table is the same object")
                Test:Equal(Record.Values[2], Record.Action, "the function value")
            end,
        },
        {
            Name = "accepts values of a different type",
            Level = "Strict",
            Expect = 'NumberValue.Changed gives the function the text "text" when the caller passes it',
            Fix = "Do not compare the values with the signature of the event. That check belongs to the engine event, and firesignal does not use the engine event",
            Run = function(Test: Test)
                local Object, Record = Test:Make("NumberValue"), Signals.Recorder()

                Object.Changed:Connect(Record.Action)
                Test:Runs("firesignal with a string for a number event", Test.Target, Object.Changed, "text")
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Test:Equal(Record.Values[1], "text", "the value that the function got")
            end,
        },
        {
            Name = "does not wait for a function that yields",
            Level = "Strict",
            Expect = "firesignal returns while a function waits, the other function runs, and the first one finishes later",
            Fix = "Give each function its own thread with lua_newthread, as task.spawn does. With lua_call or one shared thread, a yield stops the others",
            Run = function(Test: Test)
                local Object, Finished: boolean = Test:Make("BindableEvent"), false
                local Before, After = Signals.Recorder(), Signals.Recorder()

                Object.Event:Connect(Before.Action)
                Object.Event:Connect(function()
                    task.wait()
                    Finished = true
                end)
                Object.Event:Connect(After.Action)

                Test:Runs("firesignal with a function that yields", Test.Target, Object.Event)
                Test:False(Finished, "the function finished before firesignal returned")
                Test:True(
                    Test:Until(function(): boolean
                        return Finished
                    end),
                    "the function finished after its task.wait()"
                )
                Test:Equal(Before.Count, 1, "the number of calls of the function that was connected first")
                Test:Equal(After.Count, 1, "the number of calls of the function that was connected last")
            end,
        },
        {
            Name = "an error in one function does not stop the others",
            Level = "Strict",
            Expect = "firesignal raises no error, and the functions before and after the bad one run",
            Fix = "Run each function in its own thread. Send the error to the console, as task.spawn does, and continue with the next slot",
            Run = function(Test: Test)
                local Object = Test:Make("BindableEvent")
                local Before, After = Signals.Recorder(), Signals.Recorder()

                Object.Event:Connect(Before.Action)
                Object.Event:Connect(function()
                    error("finalUNC made this error to test firesignal. You can ignore it.", 0)
                end)
                Object.Event:Connect(After.Action)

                Test:Runs("firesignal with a function that raises an error", Test.Target, Object.Event)
                Test:Until(function(): boolean
                    return Before.Count > 0 and After.Count > 0
                end)
                Test:Equal(Before.Count, 1, "the number of calls of the function that was connected first")
                Test:Equal(After.Count, 1, "the number of calls of the function that was connected last")
            end,
        },
        {
            Name = "function keeps the rights of its script",
            Level = "Strict",
            Expect = "a function of this script can call Instance:GetDebugId() when firesignal runs it, as it can in a normal thread",
            Fix = "Copy the identity and the capabilities of the thread that connected the function to each new thread. lua_newthread alone does not do this",
            Run = function(Test: Test)
                local Object, HasRight: boolean? = Test:Make("BindableEvent"), nil

                Object.Event:Connect(function()
                    HasRight = Identity.CanReadId(Object)
                end)
                Test.Target(Object.Event)
                Test:Until(function(): boolean
                    return HasRight ~= nil
                end)
                Identity.CheckRights(Test, HasRight, "a function that firesignal runs")
            end,
        },
        {
            Name = "the function cannot reach your script",
            Level = "Strict",
            Expect = "a connected function has no caller, as with a real event",
            Fix = "Resume each function on its own thread, as the engine does. If you call it from the thread of your script, getfenv(3) gives a script of the game your global table with all executor functions",
            Run = function(Test: Test)
                Signals.HasNoCaller(Test, "firesignal", function(Signal): ()
                    Test:Runs("firesignal", Test.Target, Signal)
                end)
            end,
        },
        {
            Name = "a signal without connections is fine",
            Level = "Strict",
            Expect = "firesignal on a signal that nobody listens to raises no error",
            Fix = "The list of slots is empty then, and its first pointer is null. Test it before you walk the list",
            Run = function(Test: Test)
                Test:Runs(
                    "firesignal on a signal without connections",
                    Test.Target,
                    Test:Make("NumberValue").Changed,
                    1
                )
                Test:True(true, "the call returned")
            end,
        },
        {
            Name = "changes nothing else",
            Level = "Strict",
            Expect = "the property keeps its value, and the same event of a second instance does not fire",
            Fix = "Call the functions of this slot list only. Do not set the property, and do not fire the event descriptor, which all instances of the class share",
            Run = function(Test: Test)
                local First, Second = Test:Make("NumberValue"), Test:Make("NumberValue")
                local Record, Other = Signals.Recorder(), Signals.Recorder()

                First.Changed:Connect(Record.Action)
                Second.Changed:Connect(Other.Action)
                Test.Target(First.Changed, 42)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls on the given instance")
                Test:Equal(Other.Count, 0, "the number of calls on the second instance")
                Test:Equal(First.Value, 0, "NumberValue.Value after firesignal")
            end,
        },
        {
            Name = "does not trust the type name of a value",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "an Instance that claims to be an RBXScriptSignal raises an error",
            Fix = "Compare the userdata tag, or the pointer of the metatable. typeof reads the field __type, and a script can change it with setreadonly",
            Run = function(Test: Test)
                local Folder, SetReadOnly = Test:Make("Folder"), Test:Need("setreadonly")
                local Meta: any = Test:Need("getrawmetatable")(Folder)
                local Before: unknown, WasLocked: boolean = rawget(Meta, "__type"), table.isfrozen(Meta)

                local function PutBack(): ()
                    SetReadOnly(Meta, false)
                    Meta.__type = Before
                    SetReadOnly(Meta, WasLocked)
                end

                Test:Defer(PutBack)
                SetReadOnly(Meta, false)
                Meta.__type = "RBXScriptSignal"

                local Success: boolean = pcall(Test.Target :: ExecutorTypes.Function, Folder, 1)

                PutBack()
                Test:False(Success, "firesignal accepts an Instance with a changed type name")
            end,
        },
        {
            Name = "rejects a value that is not a signal",
            Level = "Strict",
            Expect = "a string and an Instance raise an error",
            Fix = "Check that the first argument is an RBXScriptSignal userdata before you read its pointer. Without this check, a wrong value can crash the client",
            Run = function(Test: Test)
                Test:Rejects("firesignal with a string", Test.Target, "text")
                Test:Rejects("firesignal with an Instance", Test.Target, Test:Make("Folder"))
            end,
        },
        {
            Name = "runs 200 functions",
            Level = "Strict",
            Expect = "a signal with 200 connected functions runs each of them one time",
            Fix = "Walk the whole list. An array with a fixed size, or a stack that you never clean up between the calls, stops or crashes after some functions",
            Run = function(Test: Test)
                local Signal, Count: number = Test:Make("Sound").DidLoop, 0

                for _ = 1, 200 do
                    Signal:Connect(function(): ()
                        Count += 1
                    end)
                end

                Test:Runs("firesignal for 200 functions", Test.Target, Signal, "", 1)
                Test:Until(function(): boolean
                    return Count >= 200
                end)
                Signals.Settle(Test)
                Test:Equal(Count, 200, "the number of functions that ran")
            end,
        },
    },
}

return Definition
