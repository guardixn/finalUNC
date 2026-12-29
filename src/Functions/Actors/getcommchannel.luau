local Actors = require("@finalUNC/Support/Actors")
local CommChannels = require("@finalUNC/Support/CommChannels")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getcommchannel">

local Definition: Types.Definition = {
    Name = "getcommchannel",
    Category = "Actors",
    Tier = "Extended",
    Aliases = { "get_comm_channel", "actor.getcommchannel", "syn.get_comm_channel" },
    Purpose = "Finds a channel by its id, from any state, so that code can fire it",
    Signature = "getcommchannel(Id: number | string): CommChannel?",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "finds the channel in the main state",
            Level = "Core",
            Expect = "a Fire on the result reaches the listener of that id and no other listener",
            Fix = "Look up the id in the map that createcommchannel fills, and push the object of that entry. One signal for all channels sends each message to every listener",
            Run = function(Test: Test)
                local Id, Received: { any } = CommChannels.Open(Test)
                local _, OtherReceived: { any } = CommChannels.Open(Test)
                local Token: string = Test:Random()
                local Channel = Test.Target(Id)

                Test:Differs(Channel, nil, "the result for the id of a real channel")
                Test:Runs("Fire on the result", function()
                    Channel:Fire(Token)
                end)
                Test:Equal(CommChannels.Receive(Test, Received, 1)[1], Token, "the value on the channel of this id")
                Test:Equal(#OtherReceived, 0, "the number of messages on the other channel")
            end,
        },
        {
            Name = "finds the channel in an Actor",
            Level = "Core",
            Expect = "an Actor that gets the id as an argument can fire the channel, and the main state gets the value",
            Fix = "Keep the channels in a C++ map with a mutex, not in the Lua registry, because each VM has its own registry. Hold the shared pointer of the object in the map and push it on the state that calls",
            Run = function(Test: Test)
                local Id, Received: { any } = CommChannels.Open(Test)
                local Token: string = Test:Random()

                Actors.Run(Test, {
                    Uses = "getcommchannel",
                    Body = [[local Channel = Target((...))
    if Channel == nil then
        error("getcommchannel returned nil for the id of a real channel", 0)
    end
    Channel:Fire(Report:GetAttribute("Token"))]],
                    Values = {
                        Token = Token,
                    },
                }, Id)
                Test:Equal(CommChannels.Receive(Test, Received, 1)[1], Token, "the value that reached the listener")
            end,
        },
        {
            Name = "can find the same channel again",
            Level = "Strict",
            Expect = "two results for one id each send one message to the same listener",
            Fix = "Do not remove the entry from the map when a script reads it, and do not make a new forwarder for each call. Two forwarders give each message two times",
            Run = function(Test: Test)
                local Id, Received: { any } = CommChannels.Open(Test)
                local First, Second = Test.Target(Id), Test.Target(Id)

                Test:Differs(First, nil, "the first result")
                Test:Differs(Second, nil, "the second result")
                First:Fire("first")
                Second:Fire("second")
                CommChannels.Receive(Test, Received, 2)
                task.wait(0.1)

                local Values: { any } = {}

                for _, v: any in Received do
                    table.insert(Values, v[1])
                end

                Test:Equal(#Values, 2, "the number of messages after two calls of Fire")
                Test:Contains(Values, "first", "the messages")
                Test:Contains(Values, "second", "the messages")
            end,
        },
        {
            Name = "gives no channel for an unknown id",
            Level = "Strict",
            Expect = "nil or an error for the id -1. The docs of executors allow both",
            Fix = "Use find on the map and return nil when there is no entry. The [] operator of std::map makes an empty entry, and a script then gets a channel that nobody listens to",
            Run = function(Test: Test)
                local Success: boolean, Result: any = pcall(Test.Target, -1)

                if Success then
                    Test:Equal(Result, nil, "the result for an id that no channel has")
                    return
                end

                Test:False(Success, "the call with an id that no channel has")
            end,
        },
        {
            Name = "two Actors can use one channel",
            Level = "Strict",
            Expect = "the listener gets the message of each Actor",
            Fix = "Let each state push its own object for the same entry. A userdata that you keep from the first Actor belongs to the VM of that Actor",
            Run = function(Test: Test)
                local Id, Received: { any } = CommChannels.Open(Test)

                for Marker: string, NeedsNewActor: boolean in
                    {
                        first = true,
                        second = false,
                    }
                do
                    Actors.Run(Test, {
                        Script = NeedsNewActor,
                        Channel = Id,
                        Body = [[Channel:Fire(Report:GetAttribute("Marker"))]],
                        Values = {
                            Marker = Marker,
                        },
                    })
                end

                CommChannels.Receive(Test, Received, 2)

                local Values: { any } = { Received[1][1], Received[2][1] }

                Test:Contains(Values, "first", "the messages")
                Test:Contains(Values, "second", "the messages")
            end,
        },
    }),
}

return Definition
