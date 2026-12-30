local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getsignalwhitelist">
type Entry = { Parent: string, Event: string }

local Known: { string } = {
    "Kill",
    "MouseWheelForward",
    "MouseActionReplicated",
    "TriggeredActionReplicated",
    "MouseButton1Click",
    "OnServerEvent",
}

local Definition: Types.Definition = {
    Name = "getsignalwhitelist",
    Category = "Signals",
    Tier = "Standard",
    Aliases = { "get_signal_whitelist" },
    Lane = "Testbed",
    Purpose = "Returns the list of events that the client can send to the server",
    Signature = "getsignalwhitelist(): {{Parent: string, Event: string}}",
    Cases = {
        {
            Name = "returns a list with entries",
            Level = "Core",
            Expect = "an array with at least one entry",
            Fix = "Collect all event descriptors that allow client to server replication, and add them at the indexes 1, 2, 3. Do not use class names as keys",
            Run = function(Test: Test)
                local List = Test:Type(Test.Target(), "table", "the return value")

                Test:True(#List > 0, "the list has at least one entry")
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "each entry has Parent and Event",
            Level = "Core",
            Expect = "Parent and Event are strings with text in each entry",
            Fix = "Make a table with two fields for each event: Parent is the class that owns the event, and Event is its name. One text such as Player.Kill is wrong",
            Run = function(Test: Test)
                local List = Test:Type(Test.Target(), "table", "the return value")

                Test:True(#List > 0, "the list has at least one entry")

                for Index: number, v: Entry in List do
                    Test:Differs(
                        Test:Type(v.Parent, "string", `Parent of entry {Index}`),
                        "",
                        `Parent of entry {Index}`
                    )
                    Test:Differs(Test:Type(v.Event, "string", `Event of entry {Index}`), "", `Event of entry {Index}`)
                end

                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "has only events that can go to the server",
            Level = "Core",
            Expect = "at least one of Kill, MouseWheelForward, MouseActionReplicated, TriggeredActionReplicated, MouseButton1Click and OnServerEvent is in the list. ChildAdded and Heartbeat are not",
            Fix = "Read the replication flag of the event descriptors. Check the bit that you test, because a wrong bit gives a list of other events",
            Run = function(Test: Test)
                local Found: boolean, Events: { string } = false, {}

                for _, v: Entry in Test.Target() do
                    Found = Found or table.find(Known, v.Event) ~= nil
                    table.insert(Events, v.Event)
                end

                Test:True(Found, "the list has a known event")
                Test:Lacks(Events, "ChildAdded", "the Event fields")
                Test:Lacks(Events, "Heartbeat", "the Event fields")
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "agrees with cansignalreplicate",
            Level = "Strict",
            Expect = "if GuiObject.MouseWheelForward is in the list, cansignalreplicate gives true for it",
            Fix = "Use the same data in both functions",
            Run = function(Test: Test)
                local CanReplicate = Test:Need("cansignalreplicate")

                for _, v: Entry in Test.Target() do
                    if v.Event ~= "MouseWheelForward" then
                        continue
                    end

                    Test:True(CanReplicate(Signals.Wheel(Test)), "cansignalreplicate for an event in the list")
                    return
                end

                Test:Skip("the list of this executor does not have MouseWheelForward")
            end,
        },
    },
}

return Definition
