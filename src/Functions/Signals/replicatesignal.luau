local Env = require("@finalUNC/Shared/Env")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"replicatesignal">

local Definition: Types.Definition = {
    Name = "replicatesignal",
    Category = "Signals",
    Tier = "Standard",
    Aliases = { "replicate_signal", "replicateevent" },
    Lane = "Testbed",
    Purpose = "Sends a signal and its values to the server, as the engine does for real input",
    Signature = "replicatesignal(Signal: RBXScriptSignal, ...: any): ()",
    Cases = {
        {
            Name = "accepts a signal that replicates",
            Level = "Core",
            Expect = "Frame.MouseWheelForward with two whole numbers raises no error. Outside the lobby, an error about the Frame is allowed, because the server does not know it",
            Fix = "Read the replication flag from the event descriptor. GuiObject owns this event, so a lookup with the class name Frame does not find it. Do not raise the same error for each call",
            Run = function(Test: Test)
                local Success: boolean, Problem: unknown =
                    pcall(Test.Target, Signals.Wheel(Test), Values.RandomNumber(1, 500), Values.RandomNumber(1, 500))
                local _, Other: unknown = Test:Try(Test.Target)

                if Success or Lobby.Exists() or tostring(Problem) == tostring(Other) then
                    Test:Equal(Success and "no error" or tostring(Problem), "no error", "the result of two numbers")
                    Signals.NeedReplication(Test)
                    return
                end

                Test:Skip(`the server does not know this Frame, so the error can be right: {tostring(Problem)}`)
            end,
        },
        {
            Name = "values reach the server",
            Level = "Core",
            Expect = "in the lobby, the server gets MouseWheelForward of its own Frame with the two numbers that it picked",
            Fix = "Send the event with the replicator of the client, as the engine does for real input. A local call of the event stays on the client",
            Run = function(Test: Test)
                Lobby.NeedFixture(Test, "Gui", "Wheel", "a server that gets this event")
                Test:True(Signals.SendsWheel(Test, Test.Target), "the server got both numbers in 3 seconds")
            end,
        },
        {
            Name = "clicks a ClickDetector of the server",
            Level = "Strict",
            Expect = "in the lobby, MouseActionReplicated with (LocalPlayer, 0) gives the server one more MouseClick",
            Fix = "Accept hidden events too, and convert a Player to a shared pointer to the instance before you send it",
            Run = function(Test: Test)
                local Detector =
                    Lobby.NeedFixture(Test, "World", "Objects.ClickNear.Detector", "a server that counts clicks")
                local Signal: unknown = Env.Read(Detector, "MouseActionReplicated")

                if typeof(Signal) ~= "RBXScriptSignal" then
                    Test:Skip("the identity of this check cannot read ClickDetector.MouseActionReplicated")
                end

                Test:True(
                    Judge.Reaches(Test, "ClickNearClicks", function()
                        Test:Runs("replicatesignal with a click", Test.Target, Signal, Instances.LocalPlayer(Test), 0)
                    end),
                    "the server counted a click on ClickNear in 3 seconds"
                )
            end,
        },
        {
            Name = "rejects a signal that cannot replicate",
            Level = "Core",
            Expect = "Folder.ChildAdded with a correct value raises an error",
            Fix = "Raise an error when the event descriptor does not allow client to server replication. Do not run the local functions instead",
            Run = function(Test: Test)
                local Object = Test:Make("Folder")

                Test:Rejects("replicatesignal with Folder.ChildAdded", Test.Target, Object.ChildAdded, Object)
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "rejects missing values",
            Level = "Core",
            Expect = "Frame.MouseWheelForward raises an error with no value and with one value, because it needs two",
            Fix = "Compare lua_gettop minus one with the parameter count of the event signature before you convert the values",
            Run = function(Test: Test)
                local Wheel = Signals.Wheel(Test)

                Test:Rejects("replicatesignal without values", Test.Target, Wheel)
                Test:Rejects("replicatesignal with one value of two", Test.Target, Wheel, 121)
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "rejects values of a wrong type",
            Level = "Strict",
            Expect = "a word and a table raise an error for an event that needs two numbers",
            Fix = "Convert each value to the type in the event signature, and raise an error if the conversion fails. Do not send a default value such as 0",
            Run = function(Test: Test)
                Test:Rejects("replicatesignal with a string and a table", Test.Target, Signals.Wheel(Test), "text", {})
            end,
        },
        {
            Name = "rejects an event with free values",
            Level = "Strict",
            Expect = "BindableEvent.Event raises an error, because it never goes to the server",
            Fix = "Check the replication flag for each event, also for events that accept any values",
            Run = function(Test: Test)
                Test:Rejects("replicatesignal with BindableEvent.Event", Test.Target, Test:Make("BindableEvent").Event)
            end,
        },
        {
            Name = "survives too many values",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "five values for an event that needs two raise an error or lose the last three. The client does not crash, and the next call is checked again",
            Fix = "Raise an error if the value count is not the parameter count, or stop at the parameter count. If you copy more values than the signature has, you write past the argument array",
            Run = function(Test: Test)
                local Wheel = Signals.Wheel(Test)
                local Success: boolean = pcall(Test.Target, Wheel, 121, 214, 5, 6, 7)

                task.wait()
                Test:Rejects("a later call with one value of two", Test.Target, Wheel, 121)
                Test:Note(Success and "The extra values are dropped" or "The extra values raise an error")
            end,
        },
    },
}

return Definition
