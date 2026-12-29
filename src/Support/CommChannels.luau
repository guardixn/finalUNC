local Actors = require("@finalUNC/Support/Actors")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local CommChannels = {}

function CommChannels.Open(Test: Types.Test, Listener: ((...any) -> ())?): (any, { any })
    local Create = Test:Need("createcommchannel")
    local IsOther: boolean = Test.Definition.Name ~= "createcommchannel"
    local Created: boolean, Id: any, Channel: any = pcall(Create)
    local Received: { any } = {}

    local IsId: boolean = type(Id) == "number" or type(Id) == "string"

    if IsOther and (not Created or not IsId or Channel == nil) then
        Test:Skip("createcommchannel did not give an id and a channel, so there is nothing to look for")
    end

    if not Created then
        Test:Fail("a call with no argument", "no error", `the error "{tostring(Id)}"`)
    end

    Test:Defer(function()
        if typeof(Channel) == "Instance" then
            Channel:Destroy()
        end
    end)
    Test:OneOf(Values.TypeOf(Id), { "number", "string" }, "the type of the first return value")
    Test:Differs(Channel, nil, "the second return value")

    local Connected: boolean, Problem: any = pcall(function()
        Test:Connect(Channel.Event, function(...: any)
            table.insert(Received, table.pack(...))

            if Listener then
                Listener(...)
            end
        end)
    end)

    if IsOther and not Connected then
        Test:Skip("the channel of createcommchannel accepts no listener, so no check can see a message")
    end

    if not Connected then
        Test:Fail("Channel.Event:Connect with a function", "no error", `the error "{tostring(Problem)}"`)
    end

    return Id, Received
end

function CommChannels.Receive(Test: Types.Test, Received: { any }, Count: number): any
    Test:Until(function()
        return #Received >= Count
    end, 4)

    if #Received < Count then
        Test:Fail("the number of messages that reached the listener", tostring(Count), tostring(#Received))
    end

    return Received[Count]
end

function CommChannels.SendFromActor(Test: Types.Test, Body: string): any
    Test:Need("getcommchannel")

    local Id, Received: { any } = CommChannels.Open(Test)

    Actors.Run(Test, {
        Channel = Id,
        Body = Body,
    })

    return CommChannels.Receive(Test, Received, 1)
end

return CommChannels
