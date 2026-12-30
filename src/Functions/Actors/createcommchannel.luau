local Actors = require("@finalUNC/Support/Actors/Actors")
local CommChannels = require("@finalUNC/Support/Actors/CommChannels")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"createcommchannel">

local function CountEach(Received: { CommChannels.Message }): { [unknown]: number }
    local Counts: { [unknown]: number } = {}

    for _, v: CommChannels.Message in Received do
        local Text: unknown = v[1] or "a message without a value"

        Counts[Text] = (Counts[Text] or 0) + 1
    end

    return Counts
end

local Definition: Types.Definition = {
    Name = "createcommchannel",
    Category = "Actors",
    Tier = "Standard",
    Aliases = { "create_comm_channel", "actor.createcommchannel", "syn.create_comm_channel" },
    Purpose = "Makes a channel that carries values from an Actor to the main state",
    Signature = "createcommchannel(): (number | string, CommChannel)",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives an id and a channel",
            Level = "Core",
            Expect = "two values: a number or a string, and an object with an Event that has Connect",
            Fix = "Push the id and then the channel object, and return 2. The easy channel object is a BindableEvent, because it already has Event and Fire",
            Run = function(Test: Test)
                CommChannels.Open(Test)
            end,
        },
        {
            Name = "each channel has its own id",
            Level = "Core",
            Expect = "two calls give two different ids",
            Fix = "Take the id from a counter that only grows. The size of the list plus 1 repeats an id after a channel is removed",
            Run = function(Test: Test)
                local First = CommChannels.Open(Test)
                local Second = CommChannels.Open(Test)

                Test:Differs(Second, First, "the id of the second channel")
            end,
        },
        {
            Name = "carries values from an Actor",
            Level = "Core",
            Expect = "a listener on the main state gets the string, the number and the boolean that the Actor fired",
            Fix = "Keep the shared pointer of the channel object in a C++ map that all states can read. In the state of the sender, push the object again. In the state of the listener, push each value again before you call it",
            Run = function(Test: Test)
                local Token: string = Test:Random()
                local Body: string = [[Channel:Fire(Report:GetAttribute("Token"), 12.5, true)]]
                local Message = CommChannels.SendFromActor(Test, Body, {
                    Token = Token,
                })

                Test:Equal(Message[1], Token, "the first value")
                Test:Equal(Message[2], 12.5, "the second value")
                Test:Equal(Message[3], true, "the third value")
            end,
        },
        {
            Name = "keeps two channels separate",
            Level = "Core",
            Expect = "each message reaches the listener of its own channel exactly one time",
            Fix = "Give each channel its own signal object. If each message arrives two times, you forward it in both directions, so mark the source state and do not send a message back to it",
            Run = function(Test: Test)
                Test:Need("getcommchannel")

                local First, FirstReceived = CommChannels.Open(Test)
                local Second, SecondReceived = CommChannels.Open(Test)

                Actors.Run(Test, {
                    Channel = First,
                    Body = [[local Other = Target(Report:GetAttribute("Second"))
    Channel:Fire("one")
    Channel:Fire("two")
    Other:Fire("three")
    Channel:Fire("end")
    Other:Fire("end")]],
                    Values = {
                        Second = Second,
                    },
                })

                Test:Until(function()
                    return CountEach(FirstReceived)["end"] and CountEach(SecondReceived)["end"]
                end, 4)
                task.wait(0.1)
                Test:Same(CountEach(FirstReceived), {
                    ["one"] = 1,
                    ["two"] = 1,
                    ["end"] = 1,
                }, "how many times each message reached the first channel")
                Test:Same(CountEach(SecondReceived), {
                    ["three"] = 1,
                    ["end"] = 1,
                }, "how many times each message reached the second channel")
            end,
        },
        {
            Name = "reaches a listener in the Actor",
            Level = "Strict",
            Expect = "code in the Actor connects to the channel, and it gets a text that the main state fires",
            Fix = "Keep a list of listeners for each Luau state. When a state fires, copy the values to every other state and run the listeners there, not only the ones of the state that made the channel",
            Run = function(Test: Test)
                Test:Need("getcommchannel")

                local Id, Channel = Test:Runs("createcommchannel", Test.Target)
                local Text: string = Test:Random()
                local Report = Actors.Run(Test, {
                    Channel = Id,
                    Body = [[Channel.Event:Connect(function(Value)
            Report:SetAttribute("Heard", Value)
        end)
        Report:SetAttribute("Ready", true)]],
                })

                Test:True(Report:GetAttribute("Ready"), "the Actor connected its listener")
                Channel:Fire(Text)
                Test:Until(function(): boolean
                    return Report:GetAttribute("Heard") ~= nil
                end, 4)
                Test:Equal(Report:GetAttribute("Heard"), Text, "the text that the listener in the Actor got")
            end,
        },
        {
            Name = "carries an Instance and a nil",
            Level = "Strict",
            Expect = "workspace arrives as the same Instance, and a nil after it keeps its position",
            Fix = "Push the Instance with pushInstance in the state of the listener, and keep the number of values with the message. A list that ends at the first nil loses the values after it",
            Run = function(Test: Test)
                local Message = CommChannels.SendFromActor(Test, [[Channel:Fire(workspace, nil, "last")]])

                Test:Equal(Message[1], workspace, "the first value")
                Test:Equal(Message[2], nil, "the second value")
                Test:Equal(Message[3], "last", "the third value")
            end,
        },
        {
            Name = "keeps every byte of a string",
            Level = "Strict",
            Expect = "a string with a zero byte arrives with the same length and bytes",
            Fix = "Store strings with their length, for example in a std::string, and push them with lua_pushlstring. strlen stops at the first zero byte",
            Run = function(Test: Test)
                local Message = CommChannels.SendFromActor(Test, [[Channel:Fire("a\0b\255\128")]])

                Test:Equal(Message[1], "a\0b\255\128", "the string that arrived")
            end,
        },
        {
            Name = "carries a Vector3",
            Level = "Strict",
            Expect = "Vector3.new(1, 2, 3) arrives as an equal Vector3",
            Fix = "Handle LUA_TVECTOR, which holds its numbers in the value itself. Other Roblox types can go through a BindableEvent with no extra work",
            Run = function(Test: Test)
                local Message = CommChannels.SendFromActor(Test, [[Channel:Fire(Vector3.new(1, 2, 3))]])

                Test:Equal(Message[1], Vector3.new(1, 2, 3), "the value that arrived")
            end,
        },
        {
            Name = "carries a nested table",
            Level = "Strict",
            Expect = "a table with a table in it arrives as a copy with equal content",
            Fix = "Copy tables with a recursive function on the state of the listener. A nil in place of the table means that your copy function handles only simple values",
            Run = function(Test: Test)
                local Message = CommChannels.SendFromActor(
                    Test,
                    [[Channel:Fire({
        Name = "outer",
        Inner = {
            Value = 5
        }
    })]]
                )

                Test:Same(Message[1], {
                    Name = "outer",
                    Inner = {
                        Value = 5,
                    },
                }, "the table that arrived")
            end,
        },
        {
            Name = "works in a parallel phase",
            Level = "Strict",
            Expect = "a BindableEvent channel can fire after task.desynchronize, and the message arrives",
            Fix = "Do not wrap Fire in a function that touches unsafe members. BindableEvent.Fire is safe in parallel, so give the Actor the plain Instance, and put a lock around your own channel map",
            Run = function(Test: Test)
                Test:Need("getcommchannel")

                local Id, Received = CommChannels.Open(Test)
                local Report = Actors.Run(Test, {
                    Channel = Id,
                    Body = [[Report:SetAttribute("Type", typeof(Channel))
    if typeof(Channel) ~= "Instance" then
        return
    end
    EnterParallel()
    Channel:Fire("parallel")]],
                })

                if Report:GetAttribute("Type") ~= "Instance" then
                    Test:Skip("the channel is not a BindableEvent, so it does not have to work in parallel")
                end

                Test:Equal(CommChannels.Receive(Test, Received, 1)[1], "parallel", "the value that arrived")
            end,
        },
        {
            Name = "the listener runs on the main state",
            Level = "Strict",
            Expect = "the listener is not in an Actor, so task.desynchronize raises an error in it",
            Fix = "Do not call the listener from the thread that fires. Put the message in a queue, and let the scheduler of the state that connected call the listener. Two VMs that touch the same closure at the same time crash the client",
            Run = function(Test: Test)
                Test:Need("getcommchannel")

                local Moved: boolean? = nil
                local Id, Received = CommChannels.Open(Test, function(): ()
                    Moved = pcall(task.desynchronize)
                    pcall(task.synchronize)
                end)

                Actors.Run(Test, {
                    Channel = Id,
                    Body = [[Channel:Fire("message")]],
                })
                CommChannels.Receive(Test, Received, 1)
                Test:Until(function()
                    return Moved ~= nil
                end)
                Test:False(Moved, "task.desynchronize works in the listener")
            end,
        },
    }),
}

return Definition
