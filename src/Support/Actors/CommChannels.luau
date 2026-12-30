local Actors = require("@finalUNC/Support/Actors/Actors")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

export type Id = number | string
export type Message = { n: number, [number]: any }

local CommChannels = {}

local function Create(Test: Types.Test): (Id, any)
    local Success: boolean, Id: any, Channel: any = Test:Try(Test:Need("createcommchannel"))
    local IsId: boolean = type(Id) == "number" or type(Id) == "string"

    if Test.Definition.Name ~= "createcommchannel" and (not Success or not IsId or Channel == nil) then
        Test:Skip("createcommchannel did not give an id and a channel, so there is nothing to look for")
    elseif not Success then
        Test:Fail("a call with no argument", "no error", `the error "{tostring(Id)}"`)
    end

    Test:Defer(function(): ()
        if typeof(Channel) == "Instance" then
            local Object: Instance = Channel

            Object:Destroy()
        end
    end)
    Test:OneOf(Values.TypeOf(Id), { "number", "string" }, "the type of the first return value")
    Test:Differs(Channel, nil, "the second return value")

    return Id, Channel
end

function CommChannels.Open(Test: Types.Test, Listener: (() -> ())?): (Id, { Message })
    local Id: Id, Channel: any = Create(Test)
    local Received: { Message } = {}

    local Success: boolean, Problem: unknown = pcall(function(): ()
        Test:Connect(Channel.Event, function(...: any): ()
            table.insert(Received, table.pack(...))

            if Listener then
                Listener()
            end
        end)
    end)

    if not Success and Test.Definition.Name ~= "createcommchannel" then
        Test:Skip("the channel of createcommchannel accepts no listener, so no check can see a message")
    elseif not Success then
        Test:Fail("Channel.Event:Connect with a function", "no error", `the error "{tostring(Problem)}"`)
    end

    return Id, Received
end

function CommChannels.Receive(Test: Types.Test, Received: { Message }, Count: number): Message
    Test:Until(function(): boolean
        return #Received >= Count
    end, 4)

    if #Received < Count then
        Test:Fail("the number of messages that reached the listener", tostring(Count), tostring(#Received))
    end

    return Received[Count]
end

function CommChannels.SendFromActor(Test: Types.Test, Body: string, Fields: { [string]: any }?): Message
    Test:Need("getcommchannel")

    local Id: Id, Received: { Message } = CommChannels.Open(Test)

    Actors.Run(Test, {
        Channel = Id,
        Body = Body,
        Values = Fields,
    })

    return CommChannels.Receive(Test, Received, 1)
end

return CommChannels
