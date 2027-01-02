local Identity = require("@finalUNC/Support/Instances/Identity")
local Types = require("@finalUNC/Types")

local Platform = {}

local Phones: { string } = { "Android", "IOS" }
local Excuses: { [Types.Device]: string } = {
    Computer = "a phone or tablet cannot have this function, so it does not change the score",
    Windows = "only Windows can have this function, so it does not change the score",
}
local Known: string? = nil

function Platform.Read(): string?
    if Known then
        return Known
    end

    Identity.Attempt(function(): ()
        Known = game:GetService("UserInputService"):GetPlatform().Name
    end)

    return Known
end

function Platform.IsMac(): boolean
    return Platform.Read() == "OSX"
end

function Platform.IsPhone(): boolean
    local Name: string? = Platform.Read()

    return Name ~= nil and table.find(Phones, Name) ~= nil
end

-- Why no executor of this device can have a function, or nil
function Platform.Excuse(Device: Types.Device?): string?
    local Name: string? = Platform.Read()

    if not Device or not Name or Name == "Windows" or Name == "UWP" then
        return nil
    end

    return (Device == "Windows" or Platform.IsPhone()) and Excuses[Device] or nil
end

function Platform.Need(Test: Types.TestBase, Names: { string }, Reason: string): ()
    local Name: string? = Platform.Read()

    if Name and not table.find(Names, Name) then
        Test:Skip(Reason)
    end
end

return Platform
