local Instances = require("@finalUNC/Support/Instances")
local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getallreplicatesignals">

local Definition: Types.Definition = {
    Name = "getallreplicatesignals",
    Category = "Signals",
    Tier = "Extended",
    Lane = "Testbed",
    Timeout = 60,
    Purpose = "Returns the signals of all instances in the game that can go to the server",
    Signature = "getallreplicatesignals(): {RBXScriptSignal}",
    Cases = {
        {
            Name = "returns a list of signals",
            Level = "Core",
            Expect = "a table with at least one entry, and each entry is an RBXScriptSignal",
            Fix = "Make a normal signal userdata for each instance and each event that replicates. Do not return names or event descriptors",
            Run = function(Test: Test)
                local List = Test:Type(Test.Target(), "table", "the return value")

                Test:True(next(List) ~= nil, "the list has at least one entry")

                for _, v: any in List do
                    if typeof(v) ~= "RBXScriptSignal" then
                        Test:Type(v, "RBXScriptSignal", "an entry of the list")
                    end
                end

                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "has the signal of a Frame",
            Level = "Core",
            Expect = "MouseWheelForward of a Frame in PlayerGui is in the list. In the lobby, this is the Frame of the server",
            Fix = "Walk all instances of the game, and search the base classes of each one. GuiObject owns this event, not Frame",
            Run = function(Test: Test)
                local Wheel = Test:Type(Signals.Wheel(Test), "RBXScriptSignal", "MouseWheelForward of the Frame")

                Test:Contains(Test.Target(), Wheel, "the list")
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "has no local signal",
            Level = "Strict",
            Expect = "ChildAdded of Workspace, of the local player and of a Frame in PlayerGui is not in the list, because it never goes to the server",
            Fix = "Read the replication flag of each event descriptor, as cansignalreplicate does. Do not add all events of an instance",
            Run = function(Test: Test)
                local Object = Signals.Frame(Test)
                local Wheel: any, HasWheel: boolean = Object.MouseWheelForward, false
                local Locals: { [string]: any } = {
                    ["Frame.ChildAdded"] = Object.ChildAdded,
                    ["Workspace.ChildAdded"] = workspace.ChildAdded,
                    ["LocalPlayer.ChildAdded"] = Instances.LocalPlayer(Test).ChildAdded,
                }

                for _, v: any in Test.Target() do
                    HasWheel = HasWheel or v == Wheel

                    for Name: string, Local: any in Locals do
                        if v == Local then
                            Test:Fail(`{Name} in the list`, "no local signal in the list", "a list that contains it")
                        end
                    end
                end

                if not HasWheel then
                    Test:Skip("the list does not have the Frame of this check, so it proves nothing")
                end

                Test:True(HasWheel, "Frame.MouseWheelForward is in the list")
            end,
        },
    },
}

return Definition
